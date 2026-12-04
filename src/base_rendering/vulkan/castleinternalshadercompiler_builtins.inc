{%MainUnit castleinternalshadercompiler.pas}
{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Built-in SPIR-V fallback dispatcher for TCastleShaderCompiler.
  SPIR-V binary words live in src/base_rendering/vulkan/spirv/*.spv and are
  packed at build time into generated-pascal/castleinternalvulkanspirv_blobs.inc
  by tools/internal/generate_vulkan_spirv/spv2pas.dpr (or loaded directly from
  disk when CASTLE_VULKAN_SPIRV_DIR points to a directory of *.spv files). }

{$I generated-pascal/castleinternalvulkanspirv_blobs.inc}

function TryLoadExternalBuiltInSPIRV(const AModuleName: String;
  out ASPIRV: TSPIRVBytecode): Boolean;
var
  OverrideDir, SpvFile: String;
  Stream: TFileStream;
  FirstWord: UInt32;
begin
  Result := False;
  ASPIRV := nil;
  OverrideDir := Trim(GetEnvironmentVariable('CASTLE_VULKAN_SPIRV_DIR'));
  if OverrideDir = '' then
    Exit;
  SpvFile := InclPathDelim(OverrideDir) + AModuleName + '.spv';
  if not RegularFileExists(SpvFile) then
    Exit;
  Stream := TFileStream.Create(SpvFile, fmOpenRead or fmShareDenyWrite);
  try
    if (Stream.Size < 20) or ((Stream.Size mod 4) <> 0) then
      Exit;
    SetLength(ASPIRV, Stream.Size);
    Stream.ReadBuffer(ASPIRV[0], Stream.Size);
    Move(ASPIRV[0], FirstWord, SizeOf(UInt32));
    if FirstWord <> SPIRV_MAGIC_NUMBER then
    begin
      ASPIRV := nil;
      Exit;
    end;
    Result := True;
  finally
    FreeAndNil(Stream);
  end;
end;

function CopyBuiltInModuleWords(const AModuleName: String;
  const AWords: array of UInt32; out ASPIRV: TSPIRVBytecode): Boolean;
var
  ByteSize: PtrInt;
begin
  ASPIRV := nil;
  if TryLoadExternalBuiltInSPIRV(AModuleName, ASPIRV) then
    Exit(True);
  ByteSize := Length(AWords) * SizeOf(UInt32);
  SetLength(ASPIRV, ByteSize);
  if ByteSize > 0 then
    Move(AWords[0], ASPIRV[0], ByteSize);
  Result := ByteSize > 0;
end;

function DebugNameIn(const ADebugName: String; const ANames: array of String): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(ANames) do
    if ADebugName = ANames[I] then
      Exit(True);
  Result := False;
end;

function SourceHas(const ASource, AToken: String): Boolean; inline;
begin
  Result := Pos(AToken, ASource) > 0;
end;

function SourceHasAll(const ASource: String; const ATokens: array of String): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(ATokens) do
    if Pos(ATokens[I], ASource) = 0 then
      Exit(False);
  Result := Length(ATokens) > 0;
end;

{ Classic X3D 3.0 Phong materials (TMaterialNode -> castle_specular_color) evaluate
  unnormalized Lambertian diffuse (diffuseColor * NdotL) rather than glTF 2.0 PBR's
  energy-normalized (0.96 * baseColor / PI) * NdotL, and omit sRGB pow(2.2)/pow(1/2.2)
  conversion unless CASTLE_GAMMA_CORRECTION is active. When falling back to
  BuiltIn3DPBRShadowFragSPIRV without a runtime GLSL compiler, patch those constants
  in-place while preserving PI (%25) in the GGX specular NDF denominator. }
procedure PatchPhongLambertianDiffuseIfNeeded(const AGLSLSource: String;
  var ASPIRV: TSPIRVBytecode);
const
  SpvWordOpFMul5    = $00050085; { (5 shl 16) or OpFMul(133) }
  SpvWordOpFDiv5    = $00050088; { (5 shl 16) or OpFDiv(136) }
  SpvWordOpExtInst7 = $0007000C; { (7 shl 16) or OpExtInst(12) }
  GlslStd450SetId   = $00000001;
  GlslStd450OpPow   = $0000001A; { Pow = 26 }
  TypeFloatId       = $00000004;
  TypeVec3FloatId   = $00000006;
  ConstFloatOneId   = $0000001C;
  ConstFloat096Id   = $00000020;
  ConstFloatPiId    = $00000025;
  ConstVec3OneId    = $0000002C;
  ConstVec3GammaId  = $0000002E;
  ConstVec3InvGamId = $0000002F;
var
  Words: PUInt32;
  WordCount, W: PtrInt;
  DisableGamma: Boolean;
begin
  if (not SourceHas(AGLSLSource, 'castle_specular_color')) or (Length(ASPIRV) < 28) then
    Exit;
  DisableGamma := not SourceHas(AGLSLSource, '#define CASTLE_GAMMA_CORRECTION 1');
  Words := PUInt32(@ASPIRV[0]);
  WordCount := Length(ASPIRV) div SizeOf(UInt32);
  for W := 5 to WordCount - 7 do
  begin
    { %A5 = OpFMul %float %20 (0.96) %A4 -> %1C (1.0) }
    if (Words[W] = SpvWordOpFMul5) and (Words[W + 1] = TypeFloatId) and
       (Words[W + 2] = $000000A5) and (Words[W + 3] = ConstFloat096Id) then
      Words[W + 3] := ConstFloatOneId
    else
    { %A7 = OpFDiv %float %1C (1.0) %25 (PI) -> %1C (1.0) }
    if (Words[W] = SpvWordOpFDiv5) and (Words[W + 1] = TypeFloatId) and
       (Words[W + 2] = $000000A7) and (Words[W + 3] = ConstFloatOneId) and
       (Words[W + 4] = ConstFloatPiId) then
      Words[W + 4] := ConstFloatOneId
    else
    { %6B / %70 / %244 = OpExtInst %v3float %id %1 Pow(26) %val %2E/%2F -> %2C (vec3(1.0)) }
    if DisableGamma and (Words[W] = SpvWordOpExtInst7) and (Words[W + 1] = TypeVec3FloatId) and
       (Words[W + 3] = GlslStd450SetId) and (Words[W + 4] = GlslStd450OpPow) and
       ((Words[W + 2] = $0000006B) or (Words[W + 2] = $00000070) or (Words[W + 2] = $00000244)) and
       ((Words[W + 6] = ConstVec3GammaId) or (Words[W + 6] = ConstVec3InvGamId)) then
      Words[W + 6] := ConstVec3OneId;
  end;
end;

function TCastleShaderCompiler.TryGetBuiltInSPIRV(const AStage: TRHIShaderStage;
  const AGLSLSource, ADebugName: String; out ASPIRV: TSPIRVBytecode): Boolean;
var
  MainPos: Integer;
begin
  ASPIRV := nil;
  Result := False;

  case AStage of
    ssVertex:
      begin
        if DebugNameIn(ADebugName, ['MeshletFallbackVS', 'MeshletFallback_VS']) then
          Exit(CopyBuiltInModuleWords('BuiltInMeshletFallbackVertSPIRV', BuiltInMeshletFallbackVertSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['ParticleBillboardVS', 'ParticleBillboard_VS']) or
           SourceHasAll(AGLSLSource, ['CastleParticleDrawPushConstants', 'u_AliveParticleIndices']) then
          Exit(CopyBuiltInModuleWords('BuiltInParticleBillboardVertSPIRV', BuiltInParticleBillboardVertSPIRV, ASPIRV));
        if (ADebugName = 'Primitive2D_VS') or SourceHasAll(AGLSLSource, ['viewport_size', 'point_size']) then
          Exit(CopyBuiltInModuleWords('BuiltInPrimitive2DVertSPIRV', BuiltInPrimitive2DVertSPIRV, ASPIRV));
        if (ADebugName = 'UnlitMesh_VS') or SourceHasAll(AGLSLSource, ['u_MVP', 'castle_Vertex']) then
          Exit(CopyBuiltInModuleWords('BuiltInUnlitMeshVertSPIRV', BuiltInUnlitMeshVertSPIRV, ASPIRV));
        if (ADebugName = 'CastleBatch2D.vert') or SourceHas(AGLSLSource, 'CastleDraw.u_ModelViewMatrix[0].xy') then
          Exit(CopyBuiltInModuleWords('BuiltInBatch2DVertSPIRV', BuiltInBatch2DVertSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['ScreenDefaultVS', 'ScreenEffectVS']) or
           SourceHas(AGLSLSource, 'v_tex_coord = tex_coord') then
          Exit(CopyBuiltInModuleWords('BuiltInScreenEffectVertSPIRV', BuiltInScreenEffectVertSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['HDRCompositeVS', 'HDRComposite_VS']) or
           SourceHas(AGLSLSource, 'HDRCompositeVS') then
          Exit(CopyBuiltInModuleWords('BuiltInHDRCompositeVertSPIRV', BuiltInHDRCompositeVertSPIRV, ASPIRV));
        if (ADebugName = 'CastleBindlessIndirectVS') or
           SourceHasAll(AGLSLSource, ['InstancesSSBO', 'gl_InstanceIndex']) then
          Exit(CopyBuiltInModuleWords('BuiltInBindlessIndirectVertSPIRV', BuiltInBindlessIndirectVertSPIRV, ASPIRV));
        if (ADebugName = 'CastleSkinned3DVert') or SourceHas(AGLSLSource, 'CastleSkinning.u_JointMatrices[') then
          Exit(CopyBuiltInModuleWords('BuiltIn3DSkinnedVertSPIRV', BuiltIn3DSkinnedVertSPIRV, ASPIRV));
        if (ADebugName = 'CastleColorPerVertex3DVert') or SourceHas(AGLSLSource, 'CASTLE_PERM_COLOR_PER_VERTEX') then
          Exit(CopyBuiltInModuleWords('BuiltIn3DColorPerVertexVertSPIRV', BuiltIn3DColorPerVertexVertSPIRV, ASPIRV));
        if (ADebugName = 'CastleMultiTex3DVert') or SourceHas(AGLSLSource, 'CASTLE_PERM_MULTITEX_UV1') then
          Exit(CopyBuiltInModuleWords('BuiltIn3DMultiTexVertSPIRV', BuiltIn3DMultiTexVertSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['CastleDefault3DVert', 'CastleVSMCasterVert']) or
           (Pos('CastleShapeVert', ADebugName) = 1) or
           SourceHasAll(AGLSLSource, ['CastleSceneBlock', 'CastlePushConstants']) then
          Exit(CopyBuiltInModuleWords('BuiltIn3DPosNormUVVertSPIRV', BuiltIn3DPosNormUVVertSPIRV, ASPIRV));
      end;

    ssFragment:
      begin
        if DebugNameIn(ADebugName, ['MeshletFS', 'Meshlet_FS']) then
          Exit(CopyBuiltInModuleWords('BuiltInMeshletFragSPIRV', BuiltInMeshletFragSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['ParticleBillboardFS', 'ParticleBillboard_FS']) or
           SourceHas(AGLSLSource, 'v_LocalUVAndSoftness') then
          Exit(CopyBuiltInModuleWords('BuiltInParticleBillboardFragSPIRV', BuiltInParticleBillboardFragSPIRV, ASPIRV));
        if (ADebugName = 'Primitive2D_FS') or SourceHasAll(AGLSLSource, ['viewport_size', 'out_Color = pc.color']) then
          Exit(CopyBuiltInModuleWords('BuiltInPrimitive2DFragSPIRV', BuiltInPrimitive2DFragSPIRV, ASPIRV));
        if (ADebugName = 'UnlitMesh_FS') or SourceHasAll(AGLSLSource, ['u_MVP', 'out_Color = pc.u_Color']) then
          Exit(CopyBuiltInModuleWords('BuiltInUnlitMeshFragSPIRV', BuiltInUnlitMeshFragSPIRV, ASPIRV));
        if (ADebugName = 'CastleBatch2D.frag') or (Pos('.RHI2D.frag', ADebugName) > 0) or
           SourceHasAll(AGLSLSource, ['u_SpriteTexture', 'CastleDraw.u_ModelViewMatrix[1]']) then
          Exit(CopyBuiltInModuleWords('BuiltInBatch2DFragSPIRV', BuiltInBatch2DFragSPIRV, ASPIRV));
        if (ADebugName = 'CastleVSMCasterFrag') or SourceHas(AGLSLSource, 'out_Moments = vec4(depth, moment2') then
          Exit(CopyBuiltInModuleWords('BuiltInVSMCasterFragSPIRV', BuiltInVSMCasterFragSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['HDRCompositeFS', 'HDRComposite_FS']) or
           SourceHasAll(AGLSLSource, ['u_HDRSceneTexture', 'u_BloomTexture']) then
          Exit(CopyBuiltInModuleWords('BuiltInHDRCompositeFragSPIRV', BuiltInHDRCompositeFragSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['ScreenDefaultFS', 'ScreenEffectFS']) or
           SourceHas(AGLSLSource, 'sampler2D screen') then
        begin
          if SourceHas(AGLSLSource, '1.0 -') or SourceHas(LowerCase(AGLSLSource), 'invert') then
            Exit(CopyBuiltInModuleWords('BuiltInScreenEffectInvertFragSPIRV', BuiltInScreenEffectInvertFragSPIRV, ASPIRV))
          else
            Exit(CopyBuiltInModuleWords('BuiltInScreenEffectPassthroughFragSPIRV', BuiltInScreenEffectPassthroughFragSPIRV, ASPIRV));
        end;
        if (ADebugName = 'CastleBindlessIndirectFS') or
           SourceHasAll(AGLSLSource, ['CastleBindlessMaterialsBlock', 'castle_BindlessTextures']) then
          Exit(CopyBuiltInModuleWords('BuiltInBindlessIndirectFragSPIRV', BuiltInBindlessIndirectFragSPIRV, ASPIRV));

        if DebugNameIn(ADebugName, [
             'CastleDefault3DFrag', 'CastlePBR3DFrag', 'CastleColorPerVertex3DFrag',
             'CastleMultiTex3DFrag', 'CastleMultiTexAdd3DFrag', 'CastleCubeTex3DFrag',
             'CastleTex3DFrag', 'CastlePBRIBL3DFrag']) or
           (Pos('CastleShapeFrag', ADebugName) = 1) or
           SourceHasAll(AGLSLSource, ['CastleMaterialBlock', 'CastleLightsBlock']) then
        begin
          MainPos := Max(1, Pos('void main()', AGLSLSource));
          if SourceHas(AGLSLSource, 'castle_sample_vsm_slot') then
            Result := CopyBuiltInModuleWords('BuiltIn3DPBRVSMFragSPIRV', BuiltIn3DPBRVSMFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastleColorPerVertex3DFrag') or
                  (Pos('castle_color_per_vertex', Copy(AGLSLSource, MainPos, MaxInt)) > 0) then
            Result := CopyBuiltInModuleWords('BuiltIn3DColorPerVertexFragSPIRV', BuiltIn3DColorPerVertexFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastleMultiTexAdd3DFrag') or
                  SourceHasAll(AGLSLSource, ['uniform sampler2D castle_multi_texture_1;', '+= multiTex1.rgb']) then
            Result := CopyBuiltInModuleWords('BuiltIn3DMultiTexAddFragSPIRV', BuiltIn3DMultiTexAddFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastleMultiTex3DFrag') or
                  SourceHas(AGLSLSource, 'uniform sampler2D castle_multi_texture_1;') then
            Result := CopyBuiltInModuleWords('BuiltIn3DMultiTexModulateFragSPIRV', BuiltIn3DMultiTexModulateFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastleCubeTex3DFrag') or
                  SourceHas(AGLSLSource, 'samplerCube castle_base_color_texture') then
            Result := CopyBuiltInModuleWords('BuiltIn3DCubeTexFragSPIRV', BuiltIn3DCubeTexFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastleTex3DFrag') or
                  SourceHas(AGLSLSource, 'sampler3D castle_base_color_texture') then
            Result := CopyBuiltInModuleWords('BuiltIn3DTex3DFragSPIRV', BuiltIn3DTex3DFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastlePBRIBL3DFrag') or
                  SourceHas(AGLSLSource, '  Lo += EvaluateIBLCookTorranceGGX(') then
            Result := CopyBuiltInModuleWords('BuiltIn3DPBRIBLFragSPIRV', BuiltIn3DPBRIBLFragSPIRV, ASPIRV)
          else if (ADebugName = 'CastlePBR3DFrag') or
                  (Pos('CastleShapeFrag_Perm', ADebugName) = 1) or
                  SourceHas(AGLSLSource, 'castle_sample_shadow_slot') or
                  ((ADebugName <> 'CastleDefault3DFrag') and
                   SourceHas(AGLSLSource, '  Lo += EvaluateDirectCookTorranceGGX(') and
                   (not SourceHas(AGLSLSource, 'castle_specular_color'))) then
          begin
            Result := CopyBuiltInModuleWords('BuiltIn3DPBRShadowFragSPIRV', BuiltIn3DPBRShadowFragSPIRV, ASPIRV);
            PatchPhongLambertianDiffuseIfNeeded(AGLSLSource, ASPIRV);
          end
          else if SourceHas(AGLSLSource, 'texture(castle_base_color_texture,') then
            Result := CopyBuiltInModuleWords('BuiltIn3DForwardTexturedFragSPIRV', BuiltIn3DForwardTexturedFragSPIRV, ASPIRV)
          else
            Result := CopyBuiltInModuleWords('BuiltIn3DForwardFragSPIRV', BuiltIn3DForwardFragSPIRV, ASPIRV);
          Exit;
        end;
      end;

    ssCompute:
      begin
        if DebugNameIn(ADebugName, ['IBLBrdfLutComputeCS', 'IBLBrdfLut_CS']) or
           SourceHasAll(AGLSLSource, ['RadicalInverse_VdC(', 'IntegrateBRDF(']) then
          Exit(CopyBuiltInModuleWords('BuiltInIBLBrdfLutCompSPIRV', BuiltInIBLBrdfLutCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['IBLPrefilterEnvComputeCS', 'IBLPrefilter_CS']) or
           SourceHas(AGLSLSource, 'IBLPrefilterEnvCompute') then
          Exit(CopyBuiltInModuleWords('BuiltInIBLPrefilterCubemapCompSPIRV', BuiltInIBLPrefilterCubemapCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['IBLIrradianceEnvComputeCS', 'IBLIrradiance_CS']) or
           SourceHas(AGLSLSource, 'IBLIrradianceEnvCompute') then
          Exit(CopyBuiltInModuleWords('BuiltInIBLIrradianceCubemapCompSPIRV', BuiltInIBLIrradianceCubemapCompSPIRV, ASPIRV));
        if (ADebugName = 'GpuCullingCS') or
           SourceHasAll(AGLSLSource, ['GpuCullingUniformBlock', 'GpuCullingIndirectOutSSBO']) then
          Exit(CopyBuiltInModuleWords('BuiltInGpuCullingCompSPIRV', BuiltInGpuCullingCompSPIRV, ASPIRV));
        if (ADebugName = 'HiZDownsampleCS') or
           SourceHasAll(AGLSLSource, ['u_SrcMip', 'u_DstMip', 'r32f']) then
          Exit(CopyBuiltInModuleWords('BuiltInHiZDownsampleCompSPIRV', BuiltInHiZDownsampleCompSPIRV, ASPIRV));
        if (ADebugName = 'MaterialBinHistogramCS') or
           SourceHasAll(AGLSLSource, ['MaterialIDsSSBO', 'atomicAdd(BinCounts[']) then
          Exit(CopyBuiltInModuleWords('BuiltInMaterialBinHistCompSPIRV', BuiltInMaterialBinHistCompSPIRV, ASPIRV));
        if (ADebugName = 'MaterialBinPrefixSumCS') or
           SourceHasAll(AGLSLSource, ['BinOffsets[', 'RunningSum']) then
          Exit(CopyBuiltInModuleWords('BuiltInMaterialBinScanCompSPIRV', BuiltInMaterialBinScanCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['BloomDownsampleCS', 'BloomDown_CS']) or
           SourceHasAll(AGLSLSource, ['KarisWeight', 'SoftThreshold']) then
          Exit(CopyBuiltInModuleWords('BuiltInBloomDownsampleCompSPIRV', BuiltInBloomDownsampleCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['BloomUpsampleCS', 'BloomUp_CS']) or
           (SourceHasAll(AGLSLSource, ['u_SrcMip', 'FilterRadius']) and (not SourceHas(AGLSLSource, 'KarisWeight'))) then
          Exit(CopyBuiltInModuleWords('BuiltInBloomUpsampleCompSPIRV', BuiltInBloomUpsampleCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['LuminanceHistogramCS', 'LumHist_CS']) or
           SourceHasAll(AGLSLSource, ['HistogramBins', 'AutoExposureParams']) then
          Exit(CopyBuiltInModuleWords('BuiltInLuminanceHistogramCompSPIRV', BuiltInLuminanceHistogramCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['GTAOHorizon_CS', 'GTAO_CS']) or
           SourceHasAll(AGLSLSource, ['u_OutGTAO', 'IntegrateHorizonSlice']) then
          Exit(CopyBuiltInModuleWords('BuiltInGTAOHorizonCompSPIRV', BuiltInGTAOHorizonCompSPIRV, ASPIRV));
        if (ADebugName = 'GTAODenoise_CS') or SourceHasAll(AGLSLSource, ['u_RawGTAO', 'u_DenoisedGTAO']) then
          Exit(CopyBuiltInModuleWords('BuiltInGTAODenoiseCompSPIRV', BuiltInGTAODenoiseCompSPIRV, ASPIRV));
        if (ADebugName = 'HiZSSR_CS') or SourceHasAll(AGLSLSource, ['u_HiZPyramid', 'u_SSRReflectionOut']) then
          Exit(CopyBuiltInModuleWords('BuiltInHiZSSRCompSPIRV', BuiltInHiZSSRCompSPIRV, ASPIRV));
        if (ADebugName = 'PostProcessModulateCS') or
           SourceHasAll(AGLSLSource, ['u_OutModulatedHDR', 'PostProcessModulatePC']) then
          Exit(CopyBuiltInModuleWords('BuiltInPostProcessModulateCompSPIRV', BuiltInPostProcessModulateCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['RayQueryCS', 'RayQuery_CS']) or SourceHas(AGLSLSource, 'rayQueryInitializeEXT') then
          Exit(CopyBuiltInModuleWords('BuiltInRayQueryCompSPIRV', BuiltInRayQueryCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['SoftwareLBVHRayTraceCS', 'SoftwareLBVH_CS']) or SourceHas(AGLSLSource, 'LBVHNodes') then
          Exit(CopyBuiltInModuleWords('BuiltInSoftwareLBVHRayTraceCompSPIRV', BuiltInSoftwareLBVHRayTraceCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['MeshletCullCS', 'MeshletSoftwareCullCS']) or SourceHas(AGLSLSource, 'OutExpandedVertices') then
          Exit(CopyBuiltInModuleWords('BuiltInMeshletCullCompSPIRV', BuiltInMeshletCullCompSPIRV, ASPIRV));
        if DebugNameIn(ADebugName, ['ParticleSimulationCS', 'ParticleSimulation_CS']) or
           SourceHasAll(AGLSLSource, ['CastleParticlePoolBuffer', 'SimulateParticleStep']) then
          Exit(CopyBuiltInModuleWords('BuiltInParticleSimCompSPIRV', BuiltInParticleSimCompSPIRV, ASPIRV));
      end;

    ssTask:
      if DebugNameIn(ADebugName, ['MeshletTaskEXT', 'MeshletTask']) or SourceHas(AGLSLSource, 'EmitMeshTasksEXT') then
        Exit(CopyBuiltInModuleWords('BuiltInMeshletTaskSPIRV', BuiltInMeshletTaskSPIRV, ASPIRV));

    ssMesh:
      if DebugNameIn(ADebugName, ['MeshletMeshEXT', 'MeshletMesh']) or SourceHas(AGLSLSource, 'SetMeshOutputsEXT') then
        Exit(CopyBuiltInModuleWords('BuiltInMeshletMeshSPIRV', BuiltInMeshletMeshSPIRV, ASPIRV));

    ssRayGen:
      if DebugNameIn(ADebugName, ['RayTraceRGen', 'RayGen']) or SourceHas(AGLSLSource, 'traceRayEXT') then
        Exit(CopyBuiltInModuleWords('BuiltInRayTraceGenSPIRV', BuiltInRayTraceGenSPIRV, ASPIRV));

    ssMiss:
      if DebugNameIn(ADebugName, ['RayTraceRMiss', 'RayMiss']) then
        Exit(CopyBuiltInModuleWords('BuiltInRayTraceMissSPIRV', BuiltInRayTraceMissSPIRV, ASPIRV));

    ssClosestHit:
      if DebugNameIn(ADebugName, ['RayTraceRChit', 'RayClosestHit']) then
        Exit(CopyBuiltInModuleWords('BuiltInRayTraceClosestHitSPIRV', BuiltInRayTraceClosestHitSPIRV, ASPIRV));
  end;
end;

function TCastleShaderCompiler.GetMinimalValidSPIRVFallback(
  const AStage: TRHIShaderStage): TSPIRVBytecode;
begin
  Result := nil;
  case AStage of
    ssFragment:
      CopyBuiltInModuleWords('MinimalFragWords', MinimalFragWords, Result);
    ssCompute:
      CopyBuiltInModuleWords('MinimalCompWords', MinimalCompWords, Result);
    ssGeometry:
      CopyBuiltInModuleWords('MinimalGeomWords', MinimalGeomWords, Result);
    ssTask:
      CopyBuiltInModuleWords('BuiltInMeshletTaskSPIRV', BuiltInMeshletTaskSPIRV, Result);
    ssMesh:
      CopyBuiltInModuleWords('BuiltInMeshletMeshSPIRV', BuiltInMeshletMeshSPIRV, Result);
    ssRayGen:
      CopyBuiltInModuleWords('BuiltInRayTraceGenSPIRV', BuiltInRayTraceGenSPIRV, Result);
    ssClosestHit:
      CopyBuiltInModuleWords('BuiltInRayTraceClosestHitSPIRV', BuiltInRayTraceClosestHitSPIRV, Result);
    ssMiss, ssAnyHit, ssIntersection, ssCallable:
      CopyBuiltInModuleWords('BuiltInRayTraceMissSPIRV', BuiltInRayTraceMissSPIRV, Result);
  else
    CopyBuiltInModuleWords('MinimalVertWords', MinimalVertWords, Result);
  end;
end;

{%MainUnit castleinternalrhi_vulkan.pas}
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

{$ifdef read_implementation}
{ ---------------------------------------------------------------------------- }
{ TCastleVulkanMaterialBinner (Phase 43.3)                                     }
{ ---------------------------------------------------------------------------- }

constructor TCastleVulkanMaterialBinner.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FMaxMaterialBins := 256;
  FMaxElements := 4096;
end;

destructor TCastleVulkanMaterialBinner.Destroy;
begin
  SetLength(FUploadedMaterialIDs, 0);
  FreeAndNil(FBinDescriptorSet);
  FreeAndNil(FBinDescriptorLayout);
  FreeAndNil(FHistogramShader);
  FreeAndNil(FPrefixSumShader);
  FHistogramPipeline := nil; // Owned by FDevice.FComputePipelineMap
  FPrefixSumPipeline := nil; // Owned by FDevice.FComputePipelineMap
  FreeAndNil(FMaterialIDsBuffer);
  FreeAndNil(FBinCountsBuffer);
  FreeAndNil(FBinOffsetsBuffer);
  inherited;
end;

class procedure TCastleVulkanMaterialBinner.EvaluateMaterialBinRanges(
  const AMaterialIDs: array of Cardinal;
  const ABinCount: Cardinal;
  out AOutBinCounts: TCardinalDynamicArray;
  out AOutBinOffsets: TCardinalDynamicArray);
var
  SafeBins, I, MatID, RunningOffset: Cardinal;
begin
  SafeBins := Max(Cardinal(1), ABinCount);
  SetLength(AOutBinCounts, SafeBins);
  SetLength(AOutBinOffsets, SafeBins);
  for I := 0 to SafeBins - 1 do
  begin
    AOutBinCounts[I] := 0;
    AOutBinOffsets[I] := 0;
  end;

  if Length(AMaterialIDs) > 0 then
  begin
    for I := 0 to Cardinal(High(AMaterialIDs)) do
    begin
      MatID := AMaterialIDs[I] mod SafeBins;
      Inc(AOutBinCounts[MatID]);
    end;
  end;

  RunningOffset := 0;
  for I := 0 to SafeBins - 1 do
  begin
    AOutBinOffsets[I] := RunningOffset;
    Inc(RunningOffset, AOutBinCounts[I]);
  end;
end;

procedure TCastleVulkanMaterialBinner.EnsureBinningBuffers;
var
  Bins: Cardinal;
  BufDesc: TRHIBufferDesc;
begin
  if FDevice = nil then
    Exit;
  Bins := Max(Cardinal(16), FMaxMaterialBins);
  FMaxMaterialBins := Bins;

  if (FBinCountsBuffer = nil) or (FBinCountsBuffer.Desc.Size < PtrUInt(Bins) * SizeOf(Cardinal)) then
  begin
    FreeAndNil(FBinCountsBuffer);
    FreeAndNil(FBinOffsetsBuffer);

    BufDesc := TRHIBufferDesc.Create(PtrUInt(Bins) * SizeOf(Cardinal),
      [buStorage, buIndirect, buTransferSrc, buTransferDst], muCpuToGpu, 'MaterialBinCountsSSBO');
    FBinCountsBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;

    BufDesc := TRHIBufferDesc.Create(PtrUInt(Bins) * SizeOf(Cardinal),
      [buStorage, buIndirect, buTransferSrc, buTransferDst], muCpuToGpu, 'MaterialBinOffsetsSSBO');
    FBinOffsetsBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;

    if (FBinDescriptorSet <> nil) and (FMaterialIDsBuffer <> nil) then
    begin
      FBinDescriptorSet.BindStorageBuffer(0, FMaterialIDsBuffer, 0, FMaterialIDsBuffer.Desc.Size);
      FBinDescriptorSet.BindStorageBuffer(1, FBinCountsBuffer, 0, FBinCountsBuffer.Desc.Size);
      FBinDescriptorSet.BindStorageBuffer(2, FBinOffsetsBuffer, 0, FBinOffsetsBuffer.Desc.Size);
      FBinDescriptorSet.Update;
    end;
  end;
end;

procedure TCastleVulkanMaterialBinner.EnsureStreamBinningPipelines;
const
  HistGLSL =
    '#version 450' + LineEnding +
    'layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;' + LineEnding +
    'layout(std430, set = 0, binding = 0) readonly buffer MaterialIDsSSBO { uint MaterialIDs[]; };' + LineEnding +
    'layout(std430, set = 0, binding = 1) buffer BinCountsSSBO { uint BinCounts[]; };' + LineEnding +
    'layout(std430, set = 0, binding = 2) buffer BinOffsetsSSBO { uint BinOffsets[]; };' + LineEnding +
    'layout(push_constant) uniform PushData { uint u_ElementCount; uint u_BinCount; };' + LineEnding +
    'void main() {' + LineEnding +
    '  uint idx = gl_GlobalInvocationID.x;' + LineEnding +
    '  if (idx < u_ElementCount && u_BinCount > 0u) {' + LineEnding +
    '    uint binIdx = MaterialIDs[idx] % u_BinCount;' + LineEnding +
    '    atomicAdd(BinCounts[binIdx], 1u);' + LineEnding +
    '  }' + LineEnding +
    '}';
  ScanGLSL =
    '#version 450' + LineEnding +
    'layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;' + LineEnding +
    'layout(std430, set = 0, binding = 0) readonly buffer MaterialIDsSSBO { uint MaterialIDs[]; };' + LineEnding +
    'layout(std430, set = 0, binding = 1) readonly buffer BinCountsSSBO { uint BinCounts[]; };' + LineEnding +
    'layout(std430, set = 0, binding = 2) buffer BinOffsetsSSBO { uint BinOffsets[]; };' + LineEnding +
    'layout(push_constant) uniform PushData { uint u_ElementCount; uint u_BinCount; };' + LineEnding +
    'void main() {' + LineEnding +
    '  uint RunningSum = 0u;' + LineEnding +
    '  for (uint i = 0u; i < u_BinCount; ++i) {' + LineEnding +
    '    BinOffsets[i] = RunningSum;' + LineEnding +
    '    RunningSum += BinCounts[i];' + LineEnding +
    '  }' + LineEnding +
    '}';
var
  Bindings: array[0..2] of TRHIDescriptorBindingDesc;
  BuiltInSPIRV: TSPIRVBytecode;
  PipeDesc: TRHIComputePipelineDesc;
  ElemCap: Cardinal;
begin
  if FDevice = nil then
    Exit;
  EnsureBinningBuffers;

  ElemCap := Max(Cardinal(64), FMaxElements);
  FMaxElements := ElemCap;
  if (FMaterialIDsBuffer = nil) or (FMaterialIDsBuffer.Desc.Size < PtrUInt(ElemCap) * SizeOf(Cardinal)) then
  begin
    FreeAndNil(FMaterialIDsBuffer);
    FMaterialIDsBuffer := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(PtrUInt(ElemCap) * SizeOf(Cardinal),
        [buStorage, buTransferDst], muCpuToGpu, 'MaterialIDsStreamSSBO')) as TVulkanRHIBuffer;
  end;

  if FBinDescriptorLayout = nil then
  begin
    FillChar(Bindings, SizeOf(Bindings), 0);
    Bindings[0].Binding := 0;
    Bindings[0].DescriptorType := dtStorageBuffer;
    Bindings[0].Count := 1;
    Bindings[0].StageFlags := [ssCompute];
    Bindings[1].Binding := 1;
    Bindings[1].DescriptorType := dtStorageBuffer;
    Bindings[1].Count := 1;
    Bindings[1].StageFlags := [ssCompute];
    Bindings[2].Binding := 2;
    Bindings[2].DescriptorType := dtStorageBuffer;
    Bindings[2].Count := 1;
    Bindings[2].StageFlags := [ssCompute];
    FBinDescriptorLayout := FDevice.CreateDescriptorSetLayout(Bindings);
  end;

  if FBinDescriptorSet = nil then
    FBinDescriptorSet := FDevice.CreateDescriptorSet(FBinDescriptorLayout);

  FBinDescriptorSet.BindStorageBuffer(0, FMaterialIDsBuffer, 0, FMaterialIDsBuffer.Desc.Size);
  FBinDescriptorSet.BindStorageBuffer(1, FBinCountsBuffer, 0, FBinCountsBuffer.Desc.Size);
  FBinDescriptorSet.BindStorageBuffer(2, FBinOffsetsBuffer, 0, FBinOffsetsBuffer.Desc.Size);
  FBinDescriptorSet.Update;

  if FHistogramPipeline = nil then
  begin
    if TCastleShaderCompiler.Instance.IsRuntimeCompilationAvailable then
      FHistogramShader := FDevice.CreateShaderModuleFromGLSL(ssCompute, HistGLSL, 'MaterialBinHistogramCS')
    else
    if TCastleShaderCompiler.Instance.TryGetBuiltInSPIRV(ssCompute, HistGLSL, 'MaterialBinHistogramCS', BuiltInSPIRV) and
       (Length(BuiltInSPIRV) > 0) then
      FHistogramShader := FDevice.CreateShaderModuleFromSPIRV(ssCompute,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'MaterialBinHistogramCS')
    else
    begin
      BuiltInSPIRV := TCastleShaderCompiler.Instance.GetMinimalValidSPIRVFallback(ssCompute);
      FHistogramShader := FDevice.CreateShaderModuleFromSPIRV(ssCompute,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'MaterialBinHistogramCS');
    end;

    PipeDesc := Default(TRHIComputePipelineDesc);
    PipeDesc.ComputeShader := FHistogramShader;
    SetLength(PipeDesc.DescriptorSetLayouts, 1);
    PipeDesc.DescriptorSetLayouts[0] := FBinDescriptorLayout;
    PipeDesc.PushConstantSize := 8;
    PipeDesc.PushConstantStages := [ssCompute];
    PipeDesc.DebugName := 'MaterialBinHistogramPSO';
    FHistogramPipeline := FDevice.GetOrCreateComputePipeline(PipeDesc) as TVulkanRHIComputePipeline;
  end;

  if FPrefixSumPipeline = nil then
  begin
    if TCastleShaderCompiler.Instance.IsRuntimeCompilationAvailable then
      FPrefixSumShader := FDevice.CreateShaderModuleFromGLSL(ssCompute, ScanGLSL, 'MaterialBinPrefixSumCS')
    else
    if TCastleShaderCompiler.Instance.TryGetBuiltInSPIRV(ssCompute, ScanGLSL, 'MaterialBinPrefixSumCS', BuiltInSPIRV) and
       (Length(BuiltInSPIRV) > 0) then
      FPrefixSumShader := FDevice.CreateShaderModuleFromSPIRV(ssCompute,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'MaterialBinPrefixSumCS')
    else
    begin
      BuiltInSPIRV := TCastleShaderCompiler.Instance.GetMinimalValidSPIRVFallback(ssCompute);
      FPrefixSumShader := FDevice.CreateShaderModuleFromSPIRV(ssCompute,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'MaterialBinPrefixSumCS');
    end;

    PipeDesc := Default(TRHIComputePipelineDesc);
    PipeDesc.ComputeShader := FPrefixSumShader;
    SetLength(PipeDesc.DescriptorSetLayouts, 1);
    PipeDesc.DescriptorSetLayouts[0] := FBinDescriptorLayout;
    PipeDesc.PushConstantSize := 8;
    PipeDesc.PushConstantStages := [ssCompute];
    PipeDesc.DebugName := 'MaterialBinPrefixSumPSO';
    FPrefixSumPipeline := FDevice.GetOrCreateComputePipeline(PipeDesc) as TVulkanRHIComputePipeline;
  end;
end;

procedure TCastleVulkanMaterialBinner.DispatchMaterialBinning(
  const ACommandList: TVulkanRHICommandList;
  const AScreenWidth, AScreenHeight: Cardinal;
  const AComputePipeline: TVulkanRHIComputePipeline;
  const ADescriptorSet: TVulkanRHIDescriptorSet);
var
  ActivePipe: TVulkanRHIComputePipeline;
  GroupsX, GroupsY: Cardinal;
begin
  if (ACommandList = nil) or (AScreenWidth = 0) or (AScreenHeight = 0) then
    Exit;
  EnsureBinningBuffers;

  if AComputePipeline <> nil then
    ActivePipe := AComputePipeline
  else
    ActivePipe := FBinningComputePipeline;
  if ActivePipe <> nil then
    ACommandList.BindComputePipeline(ActivePipe);
  if ADescriptorSet <> nil then
    ACommandList.BindComputeDescriptorSet(0, ADescriptorSet, []);

  GroupsX := (AScreenWidth + 7) div 8;
  GroupsY := (AScreenHeight + 7) div 8;
  ACommandList.Dispatch(GroupsX, GroupsY, 1);
  Inc(FBinningDispatchCount);
end;

procedure TCastleVulkanMaterialBinner.UploadMaterialIDs(
  const AMaterialIDs: array of Cardinal);
var
  Count, I: Cardinal;
begin
  Count := Cardinal(Length(AMaterialIDs));
  FLastUploadedElementCount := Count;
  SetLength(FUploadedMaterialIDs, Count);
  for I := 0 to Integer(Count) - 1 do
    FUploadedMaterialIDs[I] := AMaterialIDs[I];

  if Count > FMaxElements then
    FMaxElements := Cardinal(Max(UInt64(Count), UInt64(FMaxElements) * UInt64(2)));

  EnsureStreamBinningPipelines;
  if (Count > 0) and (FMaterialIDsBuffer <> nil) then
    FMaterialIDsBuffer.UploadData(FUploadedMaterialIDs[0], PtrUInt(Count) * SizeOf(Cardinal), 0);
end;

function TCastleVulkanMaterialBinner.DispatchStreamBinning(
  const ACommandList: TVulkanRHICommandList;
  const ABinCount: Cardinal): Cardinal;
type
  TBinPushConsts = packed record
    ElementCount: Cardinal;
    BinCount: Cardinal;
  end;
var
  EffectiveBins, GroupsX: Cardinal;
  PushConsts: TBinPushConsts;
  ZeroArray, CpuCounts, CpuOffsets: TCardinalDynamicArray;
  ExecuteOnRealGpu: Boolean;
begin
  if FDevice = nil then
    Exit(0);
  if ABinCount > FMaxMaterialBins then
    FMaxMaterialBins := ABinCount;
  EnsureStreamBinningPipelines;

  if ABinCount > 0 then
    EffectiveBins := Min(FMaxMaterialBins, ABinCount)
  else
    EffectiveBins := FMaxMaterialBins;
  EffectiveBins := Max(Cardinal(1), EffectiveBins);

  ExecuteOnRealGpu := (FDevice.Handle <> nil) and (ACommandList <> nil) and
    (ACommandList.Handle <> nil) and (FHistogramPipeline <> nil) and (FPrefixSumPipeline <> nil);

  if ExecuteOnRealGpu then
  begin
    SetLength(ZeroArray, EffectiveBins);
    FillChar(ZeroArray[0], PtrUInt(EffectiveBins) * SizeOf(Cardinal), 0);
    FBinCountsBuffer.UploadData(ZeroArray[0], PtrUInt(EffectiveBins) * SizeOf(Cardinal), 0);
    FBinOffsetsBuffer.UploadData(ZeroArray[0], PtrUInt(EffectiveBins) * SizeOf(Cardinal), 0);
  end else
  begin
    EvaluateMaterialBinRanges(FUploadedMaterialIDs, EffectiveBins, CpuCounts, CpuOffsets);
    FBinCountsBuffer.UploadData(CpuCounts[0], PtrUInt(EffectiveBins) * SizeOf(Cardinal), 0);
    FBinOffsetsBuffer.UploadData(CpuOffsets[0], PtrUInt(EffectiveBins) * SizeOf(Cardinal), 0);
  end;

  if ACommandList <> nil then
  begin
    PushConsts.ElementCount := FLastUploadedElementCount;
    PushConsts.BinCount := EffectiveBins;
    GroupsX := Max(Cardinal(1), (FLastUploadedElementCount + 63) div 64);

    if FHistogramPipeline <> nil then
    begin
      ACommandList.BindComputePipeline(FHistogramPipeline);
      ACommandList.BindComputeDescriptorSet(0, FBinDescriptorSet, []);
      ACommandList.PushConstants([ssCompute], 0, SizeOf(PushConsts), PushConsts);
      ACommandList.Dispatch(GroupsX, 1, 1);
    end;

    ACommandList.TransitionBuffer(FBinCountsBuffer, rsUnorderedAccess, rsUnorderedAccess);

    if FPrefixSumPipeline <> nil then
    begin
      ACommandList.BindComputePipeline(FPrefixSumPipeline);
      ACommandList.BindComputeDescriptorSet(0, FBinDescriptorSet, []);
      ACommandList.PushConstants([ssCompute], 0, SizeOf(PushConsts), PushConsts);
      ACommandList.Dispatch(1, 1, 1);
    end;

    ACommandList.TransitionBuffer(FBinOffsetsBuffer, rsUnorderedAccess, rsIndirectRead);
  end;

  Inc(FBinningDispatchCount);
  Result := EffectiveBins;
end;

procedure TCastleVulkanMaterialBinner.ReadBackBinRanges(const ABinCount: Cardinal;
  out AOutBinCounts, AOutBinOffsets: TCardinalDynamicArray);
var
  SafeBins: Cardinal;
  MappedPtr: Pointer;
begin
  EnsureBinningBuffers;
  SafeBins := Max(Cardinal(1), Min(FMaxMaterialBins, ABinCount));
  SetLength(AOutBinCounts, SafeBins);
  SetLength(AOutBinOffsets, SafeBins);
  FillChar(AOutBinCounts[0], PtrUInt(SafeBins) * SizeOf(Cardinal), 0);
  FillChar(AOutBinOffsets[0], PtrUInt(SafeBins) * SizeOf(Cardinal), 0);

  if (FDevice <> nil) and (FDevice.Handle <> nil) then
  begin
    FDevice.WaitIdle;
    if FDevice.MemoryAllocator <> nil then
    begin
      if FBinCountsBuffer <> nil then
        FDevice.MemoryAllocator.InvalidateAllocation(FBinCountsBuffer.Allocation, 0,
          PtrUInt(SafeBins) * SizeOf(Cardinal));
      if FBinOffsetsBuffer <> nil then
        FDevice.MemoryAllocator.InvalidateAllocation(FBinOffsetsBuffer.Allocation, 0,
          PtrUInt(SafeBins) * SizeOf(Cardinal));
    end;
  end;

  if FBinCountsBuffer <> nil then
  begin
    MappedPtr := FBinCountsBuffer.Map;
    try
      if MappedPtr <> nil then
        Move(MappedPtr^, AOutBinCounts[0], PtrUInt(SafeBins) * SizeOf(Cardinal));
    finally
      FBinCountsBuffer.Unmap;
    end;
  end;

  if FBinOffsetsBuffer <> nil then
  begin
    MappedPtr := FBinOffsetsBuffer.Map;
    try
      if MappedPtr <> nil then
        Move(MappedPtr^, AOutBinOffsets[0], PtrUInt(SafeBins) * SizeOf(Cardinal));
    finally
      FBinOffsetsBuffer.Unmap;
    end;
  end;
end;

{ ---------------------------------------------------------------------------- }
{ TCastleVulkanBindlessIndirectBatch (Phase 110.3)                             }
{ ---------------------------------------------------------------------------- }

class function TCastleBindlessIndirectInstanceDesc.CreateSimple(
  const AModelMatrix: TMatrix4; const ABoundingSphere: TVector4;
  const AMaterialIndex, AFlags, AIndexCount: Cardinal;
  const AFirstIndex: Cardinal; const AVertexOffset: Integer): TCastleBindlessIndirectInstanceDesc;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ModelMatrix := AModelMatrix;
  Result.BoundingSphere := ABoundingSphere;
  Result.MaterialIndex := AMaterialIndex;
  Result.Flags := AFlags;
  Result.IndexCount := AIndexCount;
  Result.FirstIndex := AFirstIndex;
  Result.VertexOffset := AVertexOffset;
end;

constructor TCastleVulkanBindlessIndirectBatch.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FMaxInstanceCapacity := 256;
  FCameraUniforms.ViewProjMatrix := TMatrix4.Identity;
  FCameraUniforms.LightDirAndAmbient := Vector4(0.0, 0.0, 1.0, 0.25);
end;

destructor TCastleVulkanBindlessIndirectBatch.Destroy;
begin
  FreeAndNil(FSceneDescriptorSet);
  FreeAndNil(FSceneLayout);
  FreeAndNil(FVertShader);
  FreeAndNil(FFragShader);
  FreeAndNil(FDirectIndirectBuffer);
  FreeAndNil(FInstancesSSBO);
  FreeAndNil(FCameraUBO);
  FreeAndNil(FIndexBuffer);
  FreeAndNil(FVertexBuffer);
  inherited;
end;

procedure TCastleVulkanBindlessIndirectBatch.EnsureBatchResources(
  const ARequiredInstances: Cardinal);
const
  VertGLSL =
    '#version 450' + LineEnding +
    'layout(location = 0) in vec3 inPos;' + LineEnding +
    'layout(location = 1) in vec3 inNormal;' + LineEnding +
    'layout(location = 2) in vec2 inUV;' + LineEnding +
    'layout(std140, set = 0, binding = 0) uniform CameraUBO { mat4 u_ViewProj; vec4 u_LightDirAndAmbient; };' + LineEnding +
    'struct InstanceData { mat4 ModelMatrix; uint MaterialIndex; uint Flags; vec2 CustomParams; };' + LineEnding +
    'layout(std430, set = 0, binding = 1) readonly buffer InstancesSSBO { InstanceData Instances[]; };' + LineEnding +
    'layout(location = 0) out vec3 vWorldNormal;' + LineEnding +
    'layout(location = 1) out vec2 vUV;' + LineEnding +
    'layout(location = 2) flat out uint vMatIdx;' + LineEnding +
    'layout(location = 3) flat out uint vFlags;' + LineEnding +
    'void main() {' + LineEnding +
    '  InstanceData inst = Instances[gl_InstanceIndex];' + LineEnding +
    '  vec4 clip = u_ViewProj * (inst.ModelMatrix * vec4(inPos, 1.0));' + LineEnding +
    '  clip.z = (clip.z + clip.w) * 0.5;' + LineEnding +
    '  gl_Position = clip;' + LineEnding +
    '  vWorldNormal = (inst.ModelMatrix * vec4(inNormal, 0.0)).xyz;' + LineEnding +
    '  vUV = inUV;' + LineEnding +
    '  vMatIdx = inst.MaterialIndex;' + LineEnding +
    '  vFlags = inst.Flags;' + LineEnding +
    '}';
  FragGLSL =
    '#version 450' + LineEnding +
    '#extension GL_EXT_nonuniform_qualifier : require' + LineEnding +
    'layout(location = 0) in vec3 vWorldNormal;' + LineEnding +
    'layout(location = 1) in vec2 vUV;' + LineEnding +
    'layout(location = 2) flat in uint vMatIdx;' + LineEnding +
    'layout(location = 3) flat in uint vFlags;' + LineEnding +
    'layout(location = 0) out vec4 outColor;' + LineEnding +
    'layout(std140, set = 0, binding = 0) uniform CameraUBO { mat4 u_ViewProj; vec4 u_LightDirAndAmbient; };' + LineEnding +
    'layout(set = 1, binding = 0) uniform sampler2D castle_BindlessTextures[];' + LineEnding +
    'struct CastleBindlessMaterial { vec4 BaseColor; vec4 SpecularColor; vec4 EmissiveColor; vec4 PBRParams; ' +
    'uint BaseColorTexIndex; uint NormalTexIndex; uint MetallicRoughnessTexIndex; uint EmissiveTexIndex; };' + LineEnding +
    'layout(std430, set = 1, binding = 1) readonly buffer CastleBindlessMaterialsBlock { CastleBindlessMaterial u_Materials[]; };' + LineEnding +
    'void main() {' + LineEnding +
    '  CastleBindlessMaterial m = u_Materials[vMatIdx];' + LineEnding +
    '  vec4 col = m.BaseColor;' + LineEnding +
    '  if ((vFlags & 1u) != 0u) col *= texture(castle_BindlessTextures[nonuniformEXT(m.BaseColorTexIndex)], vUV);' + LineEnding +
    '  if (((vFlags & 4u) != 0u) && (col.a < m.PBRParams.w)) discard;' + LineEnding +
    '  vec3 rgb = col.rgb;' + LineEnding +
    '  if ((vFlags & 2u) != 0u) {' + LineEnding +
    '    float ndotl = max(dot(normalize(vWorldNormal), normalize(u_LightDirAndAmbient.xyz)), 0.0);' + LineEnding +
    '    float shade = clamp(u_LightDirAndAmbient.w + (1.0 - u_LightDirAndAmbient.w) * ndotl, 0.0, 1.0);' + LineEnding +
    '    rgb *= shade;' + LineEnding +
    '  }' + LineEnding +
    '  outColor = vec4(rgb + m.EmissiveColor.rgb, col.a);' + LineEnding +
    '}';
var
  Bindings: array[0..1] of TRHIDescriptorBindingDesc;
  BuiltInSPIRV: TSPIRVBytecode;
  Cap: Cardinal;
  NeedRebind: Boolean;
begin
  if FDevice = nil then
    Exit;

  Cap := Max(FMaxInstanceCapacity, ARequiredInstances);
  Cap := Max(Cardinal(16), Cap);
  NeedRebind := False;

  if FCameraUBO = nil then
  begin
    FCameraUBO := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(SizeOf(TCastleBindlessIndirectCameraUniforms),
        [buUniform], muCpuToGpu, 'BindlessBatchCameraUBO'),
      @FCameraUniforms);
    NeedRebind := True;
  end;

  if (FInstancesSSBO = nil) or
     (FInstancesSSBO.Desc.Size < PtrUInt(Cap) * SizeOf(TCastleBindlessIndirectInstanceShaderData)) then
  begin
    FMaxInstanceCapacity := Cap;
    FreeAndNil(FInstancesSSBO);
    FreeAndNil(FDirectIndirectBuffer);
    FInstancesSSBO := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(PtrUInt(Cap) * SizeOf(TCastleBindlessIndirectInstanceShaderData),
        [buStorage, buTransferDst], muCpuToGpu, 'BindlessBatchInstancesSSBO'));
    FDirectIndirectBuffer := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(PtrUInt(Cap) * SizeOf(TRHIDrawIndexedIndirectCommand),
        [buIndirect, buStorage, buTransferDst], muCpuToGpu, 'BindlessBatchDirectIndirectBuf'));
    NeedRebind := True;
  end;

  if FSceneLayout = nil then
  begin
    FillChar(Bindings, SizeOf(Bindings), 0);
    Bindings[0].Binding := 0;
    Bindings[0].DescriptorType := dtUniformBuffer;
    Bindings[0].Count := 1;
    Bindings[0].StageFlags := [ssVertex, ssFragment];
    Bindings[1].Binding := 1;
    Bindings[1].DescriptorType := dtStorageBuffer;
    Bindings[1].Count := 1;
    Bindings[1].StageFlags := [ssVertex];
    FSceneLayout := FDevice.CreateDescriptorSetLayout(Bindings);
  end;

  if FSceneDescriptorSet = nil then
  begin
    FSceneDescriptorSet := FDevice.CreateDescriptorSet(FSceneLayout);
    NeedRebind := True;
  end;

  if NeedRebind then
  begin
    FSceneDescriptorSet.BindUniformBuffer(0, FCameraUBO, 0, SizeOf(TCastleBindlessIndirectCameraUniforms));
    FSceneDescriptorSet.BindStorageBuffer(1, FInstancesSSBO, 0, FInstancesSSBO.Desc.Size);
    FSceneDescriptorSet.Update;
  end;

  if FVertShader = nil then
  begin
    if TCastleShaderCompiler.Instance.IsRuntimeCompilationAvailable then
      FVertShader := FDevice.CreateShaderModuleFromGLSL(ssVertex, VertGLSL, 'CastleBindlessIndirectVS')
    else
    if TCastleShaderCompiler.Instance.TryGetBuiltInSPIRV(ssVertex, VertGLSL, 'CastleBindlessIndirectVS', BuiltInSPIRV) and
       (Length(BuiltInSPIRV) > 0) then
      FVertShader := FDevice.CreateShaderModuleFromSPIRV(ssVertex,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'CastleBindlessIndirectVS')
    else
    begin
      BuiltInSPIRV := TCastleShaderCompiler.Instance.GetMinimalValidSPIRVFallback(ssVertex);
      FVertShader := FDevice.CreateShaderModuleFromSPIRV(ssVertex,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'CastleBindlessIndirectVS');
    end;
  end;

  if FFragShader = nil then
  begin
    if TCastleShaderCompiler.Instance.IsRuntimeCompilationAvailable then
      FFragShader := FDevice.CreateShaderModuleFromGLSL(ssFragment, FragGLSL, 'CastleBindlessIndirectFS')
    else
    if TCastleShaderCompiler.Instance.TryGetBuiltInSPIRV(ssFragment, FragGLSL, 'CastleBindlessIndirectFS', BuiltInSPIRV) and
       (Length(BuiltInSPIRV) > 0) then
      FFragShader := FDevice.CreateShaderModuleFromSPIRV(ssFragment,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'CastleBindlessIndirectFS')
    else
    begin
      BuiltInSPIRV := TCastleShaderCompiler.Instance.GetMinimalValidSPIRVFallback(ssFragment);
      FFragShader := FDevice.CreateShaderModuleFromSPIRV(ssFragment,
        @BuiltInSPIRV[0], Length(BuiltInSPIRV), 'CastleBindlessIndirectFS');
    end;
  end;
end;

procedure TCastleVulkanBindlessIndirectBatch.UploadSharedMesh(
  const AVertices: array of TCastleBindlessIndirectVertex;
  const AIndices: array of UInt32);
var
  VBytes, IBytes: PtrUInt;
begin
  if (FDevice = nil) or (Length(AVertices) = 0) or (Length(AIndices) = 0) then
    Exit;

  FVertexCount := Cardinal(Length(AVertices));
  FIndexCount := Cardinal(Length(AIndices));
  VBytes := PtrUInt(FVertexCount) * SizeOf(TCastleBindlessIndirectVertex);
  IBytes := PtrUInt(FIndexCount) * SizeOf(UInt32);

  if (FVertexBuffer = nil) or (FVertexBuffer.Desc.Size < VBytes) then
  begin
    FreeAndNil(FVertexBuffer);
    FVertexBuffer := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(VBytes, [buVertex], muCpuToGpu, 'BindlessBatchVB'),
      @AVertices[0]);
  end else
    FVertexBuffer.UploadData(AVertices[0], VBytes, 0);

  if (FIndexBuffer = nil) or (FIndexBuffer.Desc.Size < IBytes) then
  begin
    FreeAndNil(FIndexBuffer);
    FIndexBuffer := FDevice.CreateBuffer(
      TRHIBufferDesc.Create(IBytes, [buIndex], muCpuToGpu, 'BindlessBatchIB'),
      @AIndices[0]);
  end else
    FIndexBuffer.UploadData(AIndices[0], IBytes, 0);
end;

procedure TCastleVulkanBindlessIndirectBatch.SetCamera(
  const AViewProjMatrix: TMatrix4; const ALightDirWorld: TVector3;
  const AAmbientFactor: Single);
var
  SafeDir: TVector3;
begin
  if ALightDirWorld.LengthSqr > 1e-8 then
    SafeDir := ALightDirWorld.Normalize
  else
    SafeDir := Vector3(0.0, 0.0, 1.0);

  FCameraUniforms.ViewProjMatrix := AViewProjMatrix;
  FCameraUniforms.LightDirAndAmbient := Vector4(SafeDir.X, SafeDir.Y, SafeDir.Z,
    EnsureRange(AAmbientFactor, 0.0, 1.0));

  EnsureBatchResources(Max(Cardinal(16), FInstanceCount));
  if FCameraUBO <> nil then
    FCameraUBO.UploadData(FCameraUniforms, SizeOf(FCameraUniforms), 0);
end;

procedure TCastleVulkanBindlessIndirectBatch.UploadInstances(
  const AInstances: array of TCastleBindlessIndirectInstanceDesc;
  const AAlsoUploadToComputeCuller: Boolean);
var
  ShaderInsts: array of TCastleBindlessIndirectInstanceShaderData;
  DirectCmds: array of TRHIDrawIndexedIndirectCommand;
  CullerInsts: array of TCastleGpuCullingInstance;
  Count, I: Integer;
  EffIdxCount: Cardinal;
begin
  Count := Length(AInstances);
  FInstanceCount := Cardinal(Count);
  if (FDevice = nil) or (Count = 0) then
    Exit;

  EnsureBatchResources(Cardinal(Count));

  SetLength(ShaderInsts, Count);
  SetLength(DirectCmds, Count);
  SetLength(CullerInsts, Count);

  for I := 0 to Count - 1 do
  begin
    FillChar(ShaderInsts[I], SizeOf(TCastleBindlessIndirectInstanceShaderData), 0);
    ShaderInsts[I].ModelMatrix := AInstances[I].ModelMatrix;
    ShaderInsts[I].MaterialIndex := AInstances[I].MaterialIndex;
    ShaderInsts[I].Flags := AInstances[I].Flags;
    ShaderInsts[I].CustomParams := AInstances[I].CustomParams;

    if AInstances[I].IndexCount > 0 then
      EffIdxCount := AInstances[I].IndexCount
    else
      EffIdxCount := FIndexCount;

    FillChar(DirectCmds[I], SizeOf(TRHIDrawIndexedIndirectCommand), 0);
    DirectCmds[I].IndexCount := EffIdxCount;
    DirectCmds[I].InstanceCount := 1;
    DirectCmds[I].FirstIndex := AInstances[I].FirstIndex;
    DirectCmds[I].VertexOffset := AInstances[I].VertexOffset;
    DirectCmds[I].FirstInstance := Cardinal(I);

    FillChar(CullerInsts[I], SizeOf(TCastleGpuCullingInstance), 0);
    CullerInsts[I].BoundingSphere := AInstances[I].BoundingSphere;
    CullerInsts[I].IndexCount := EffIdxCount;
    CullerInsts[I].FirstIndex := AInstances[I].FirstIndex;
    CullerInsts[I].VertexOffset := AInstances[I].VertexOffset;
    CullerInsts[I].FirstInstance := Cardinal(I);
    CullerInsts[I].InstanceCount := 1;
    CullerInsts[I].MaterialIndex := AInstances[I].MaterialIndex;
  end;

  FInstancesSSBO.UploadData(ShaderInsts[0],
    PtrUInt(Count) * SizeOf(TCastleBindlessIndirectInstanceShaderData), 0);
  FDirectIndirectBuffer.UploadData(DirectCmds[0],
    PtrUInt(Count) * SizeOf(TRHIDrawIndexedIndirectCommand), 0);

  if AAlsoUploadToComputeCuller then
  begin
    if Cardinal(Count) > FDevice.ComputeCuller.FMaxInstances then
      FDevice.ComputeCuller.FMaxInstances := Cardinal(Count) * 2;
    FDevice.ComputeCuller.UploadInstances(CullerInsts);
  end;
end;

function TCastleVulkanBindlessIndirectBatch.GetOrCreatePipelineForPass(
  const AColorFormat: TRHIPixelFormat; const ADepthFormat: TRHIPixelFormat;
  const ASampleCount: Cardinal; const ACullMode: TRHICullMode): TRHIPipeline;
var
  PipeDesc: TRHIGraphicsPipelineDesc;
  BindlessMgr: TCastleVulkanBindlessTextureManager;
begin
  Result := nil;
  if FDevice = nil then
    Exit;

  EnsureBatchResources(Max(Cardinal(16), FInstanceCount));
  BindlessMgr := FDevice.BindlessTextureManager;
  if BindlessMgr = nil then
    Exit;
  BindlessMgr.EnsureDescriptorSetCreated;

  PipeDesc := Default(TRHIGraphicsPipelineDesc);
  PipeDesc.VertexShader := FVertShader;
  PipeDesc.FragmentShader := FFragShader;
  PipeDesc.Topology := ptTriangleList;
  PipeDesc.Rasterizer := TRHIRasterizerStateDesc.DefaultCullBack;
  PipeDesc.Rasterizer.CullMode := ACullMode;
  if ADepthFormat <> pfUndefined then
    PipeDesc.DepthStencil := TRHIDepthStencilStateDesc.DefaultDepthTestWrite
  else
    PipeDesc.DepthStencil := TRHIDepthStencilStateDesc.DefaultDisabled;
  PipeDesc.BlendState := TRHIBlendStateDesc.DefaultOpaque;
  SetLength(PipeDesc.ColorAttachmentFormats, 1);
  PipeDesc.ColorAttachmentFormats[0] := AColorFormat;
  PipeDesc.DepthAttachmentFormat := ADepthFormat;
  PipeDesc.SampleCount := Max(Cardinal(1), ASampleCount);

  SetLength(PipeDesc.VertexInput.Bindings, 1);
  PipeDesc.VertexInput.Bindings[0].Binding := 0;
  PipeDesc.VertexInput.Bindings[0].Stride := SizeOf(TCastleBindlessIndirectVertex);
  PipeDesc.VertexInput.Bindings[0].PerInstance := False;

  SetLength(PipeDesc.VertexInput.Attributes, 3);
  PipeDesc.VertexInput.Attributes[0].Location := 0;
  PipeDesc.VertexInput.Attributes[0].Binding := 0;
  PipeDesc.VertexInput.Attributes[0].Format := vafVector3;
  PipeDesc.VertexInput.Attributes[0].Offset := 0;
  PipeDesc.VertexInput.Attributes[0].AttributeName := 'inPos';
  PipeDesc.VertexInput.Attributes[1].Location := 1;
  PipeDesc.VertexInput.Attributes[1].Binding := 0;
  PipeDesc.VertexInput.Attributes[1].Format := vafVector3;
  PipeDesc.VertexInput.Attributes[1].Offset := 12;
  PipeDesc.VertexInput.Attributes[1].AttributeName := 'inNormal';
  PipeDesc.VertexInput.Attributes[2].Location := 2;
  PipeDesc.VertexInput.Attributes[2].Binding := 0;
  PipeDesc.VertexInput.Attributes[2].Format := vafVector2;
  PipeDesc.VertexInput.Attributes[2].Offset := 24;
  PipeDesc.VertexInput.Attributes[2].AttributeName := 'inUV';

  SetLength(PipeDesc.DescriptorSetLayouts, 2);
  PipeDesc.DescriptorSetLayouts[0] := FSceneLayout;
  PipeDesc.DescriptorSetLayouts[1] := BindlessMgr.Layout;
  PipeDesc.DebugName := 'CastleBindlessIndirectBatchPSO';

  Result := FDevice.GetOrCreatePipeline(PipeDesc);
end;

function TCastleVulkanBindlessIndirectBatch.RecordComputeCullingPass(
  const ACmd: TRHICommandList; const ACompactDraws: Boolean): Cardinal;
begin
  if (FDevice = nil) or (ACmd = nil) or (FInstanceCount = 0) then
    Exit(0);
  if ACmd is TVulkanRHICommandList then
    FDevice.FlushStagingUploads(TVulkanRHICommandList(ACmd));
  FDevice.GetBindlessDescriptorSet;
  Result := FDevice.ComputeCuller.DispatchCulling(ACmd, FInstanceCount, ACompactDraws);
end;

function TCastleVulkanBindlessIndirectBatch.RecordBindlessIndirectDraws(
  const ACmd: TRHICommandList; const AColorFormat: TRHIPixelFormat;
  const ADepthFormat: TRHIPixelFormat; const ASampleCount: Cardinal;
  const AUseComputeCullerOutput: Boolean; const ACullMode: TRHICullMode): Cardinal;
var
  Pipe: TRHIPipeline;
  BindlessSet: TRHIDescriptorSet;
begin
  if (FDevice = nil) or (ACmd = nil) or (FInstanceCount = 0) or
     (FVertexBuffer = nil) or (FIndexBuffer = nil) then
    Exit(0);

  EnsureBatchResources(FInstanceCount);
  BindlessSet := FDevice.GetBindlessDescriptorSet;
  if BindlessSet = nil then
    Exit(0);

  Pipe := GetOrCreatePipelineForPass(AColorFormat, ADepthFormat, ASampleCount, ACullMode);
  if Pipe = nil then
    Exit(0);

  ACmd.BindPipeline(Pipe);
  ACmd.BindDescriptorSet(0, FSceneDescriptorSet, []);
  ACmd.BindDescriptorSet(1, BindlessSet, []);
  ACmd.BindVertexBuffers(0, [FVertexBuffer], [0]);
  ACmd.BindIndexBuffer(FIndexBuffer, 0, itUInt32);

  if AUseComputeCullerOutput then
    Result := FDevice.ComputeCuller.RecordIndirectDraw(ACmd, FInstanceCount)
  else
  begin
    ACmd.DrawIndexedIndirect(FDirectIndirectBuffer, 0, FInstanceCount,
      SizeOf(TRHIDrawIndexedIndirectCommand));
    Result := FInstanceCount;
  end;

  Inc(FTotalBatchExecutions);
end;

{ ---------------------------------------------------------------------------- }
{ TCastleVulkanHiZPyramidGenerator                                             }
{ ---------------------------------------------------------------------------- }

constructor TCastleVulkanHiZPyramidGenerator.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FHiZPyramidTexture := nil;
  FMipLevelCount := 0;
  FBuildDispatchCount := 0;
  FDownsampleComputePipeline := nil;
end;

destructor TCastleVulkanHiZPyramidGenerator.Destroy;
begin
  FreeAndNil(FHiZPyramidTexture);
  inherited;
end;

class procedure TCastleVulkanHiZPyramidGenerator.EvaluateConservativeDepthDownsample2x2(
  const AD00, AD10, AD01, AD11: Single;
  out AMinDepth, AMaxDepth: Single);
begin
  AMinDepth := Min(Min(AD00, AD10), Min(AD01, AD11));
  AMaxDepth := Max(Max(AD00, AD10), Max(AD01, AD11));
end;

procedure TCastleVulkanHiZPyramidGenerator.EnsureHiZPyramidResources(
  const ABaseWidth, ABaseHeight: Cardinal);
var
  W, H, Mips, MaxDim: Cardinal;
  TexDesc: TRHITextureDesc;
begin
  if FDevice = nil then
    Exit;
  W := Max(Cardinal(1), ABaseWidth);
  H := Max(Cardinal(1), ABaseHeight);
  MaxDim := Max(W, H);
  Mips := 1;
  while MaxDim > 1 do
  begin
    MaxDim := MaxDim shr 1;
    Inc(Mips);
  end;
  FMipLevelCount := Mips;

  if (FHiZPyramidTexture = nil) or
     (FHiZPyramidTexture.Desc.Width <> W) or
     (FHiZPyramidTexture.Desc.Height <> H) or
     (FHiZPyramidTexture.Desc.MipLevels <> Mips) then
  begin
    FreeAndNil(FHiZPyramidTexture);
    TexDesc := TRHITextureDesc.Create2D(W, H, pfRG16_Float,
      [tuSampled, tuStorage], Mips, 1);
    TexDesc.DebugName := 'HiZConservativeDepthPyramid';
    FHiZPyramidTexture := FDevice.CreateTexture(TexDesc) as TVulkanRHITexture;
  end;
end;

procedure TCastleVulkanHiZPyramidGenerator.DispatchHiZPyramidBuild(
  const ACommandList: TVulkanRHICommandList;
  const ABaseWidth, ABaseHeight: Cardinal;
  const AComputePipeline: TVulkanRHIComputePipeline;
  const ADescriptorSet: TVulkanRHIDescriptorSet);
var
  ActivePipeline: TVulkanRHIComputePipeline;
  MipIdx, MipW, MipH, GroupsX, GroupsY: Cardinal;
begin
  if ACommandList = nil then
    Exit;
  EnsureHiZPyramidResources(ABaseWidth, ABaseHeight);

  if AComputePipeline <> nil then
    ActivePipeline := AComputePipeline
  else
    ActivePipeline := FDownsampleComputePipeline;

  if ActivePipeline <> nil then
    ACommandList.BindComputePipeline(ActivePipeline);
  if ADescriptorSet <> nil then
    ACommandList.BindComputeDescriptorSet(0, ADescriptorSet, []);

  MipW := Max(Cardinal(1), ABaseWidth);
  MipH := Max(Cardinal(1), ABaseHeight);
  for MipIdx := 0 to FMipLevelCount - 1 do
  begin
    GroupsX := (MipW + 7) div 8;
    GroupsY := (MipH + 7) div 8;
    ACommandList.Dispatch(Max(Cardinal(1), GroupsX), Max(Cardinal(1), GroupsY), 1);
    MipW := Max(Cardinal(1), MipW shr 1);
    MipH := Max(Cardinal(1), MipH shr 1);
  end;
  Inc(FBuildDispatchCount);
end;

{ ---------------------------------------------------------------------------- }
{ TCastleVulkanAutoExposureHistogram                                           }
{ ---------------------------------------------------------------------------- }

constructor TCastleVulkanAutoExposureHistogram.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FHistogramBuffer := nil;
  FAdaptedExposureBuffer := nil;
  FCurrentAdaptedEV := 0.0;
  FDispatchCount := 0;
  FHistogramComputePipeline := nil;
end;

destructor TCastleVulkanAutoExposureHistogram.Destroy;
begin
  FreeAndNil(FAdaptedExposureBuffer);
  FreeAndNil(FHistogramBuffer);
  inherited;
end;

class function TCastleVulkanAutoExposureHistogram.EvaluateTrimmedHistogramAverageEV(
  const ABins: array of Cardinal;
  const AMinLogLum, AMaxLogLum, ALowPercentile, AHighPercentile: Single): Single;
var
  I, BinCount: Integer;
  TotalPixels, LowCut, HighCut, RunningSum, NextSum, ValidCount, OverlapStart, OverlapEnd: Double;
  BinNorm, BinEV, WeightedSum, TotalWeight: Double;
begin
  BinCount := Length(ABins);
  if BinCount = 0 then
    Exit(AMinLogLum);

  TotalPixels := 0.0;
  for I := 0 to BinCount - 1 do
    TotalPixels := TotalPixels + ABins[I];

  if TotalPixels <= 0.0 then
    Exit(AMinLogLum);

  LowCut := TotalPixels * EnsureRange(ALowPercentile, 0.0, 0.99);
  HighCut := TotalPixels * EnsureRange(AHighPercentile, ALowPercentile + 0.01, 1.0);

  RunningSum := 0.0;
  WeightedSum := 0.0;
  TotalWeight := 0.0;
  for I := 0 to BinCount - 1 do
  begin
    NextSum := RunningSum + ABins[I];
    OverlapStart := Max(RunningSum, LowCut);
    OverlapEnd := Min(NextSum, HighCut);
    if OverlapEnd > OverlapStart then
    begin
      ValidCount := OverlapEnd - OverlapStart;
      if BinCount > 1 then
        BinNorm := I / (BinCount - 1)
      else
        BinNorm := 0.5;
      BinEV := AMinLogLum + BinNorm * (AMaxLogLum - AMinLogLum);
      WeightedSum := WeightedSum + ValidCount * BinEV;
      TotalWeight := TotalWeight + ValidCount;
    end;
    RunningSum := NextSum;
  end;

  if TotalWeight > 0.0 then
    Result := Single(WeightedSum / TotalWeight)
  else
    Result := AMinLogLum;
end;

procedure TCastleVulkanAutoExposureHistogram.EnsureHistogramResources;
var
  BufDesc: TRHIBufferDesc;
begin
  if FDevice = nil then
    Exit;
  if FHistogramBuffer = nil then
  begin
    BufDesc := TRHIBufferDesc.Create(64 * SizeOf(Cardinal), [buStorage, buTransferDst],
      muGpuOnly, 'LuminanceHistogram64BinsSSBO');
    FHistogramBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;
  end;
  if FAdaptedExposureBuffer = nil then
  begin
    BufDesc := TRHIBufferDesc.Create(16, [buStorage, buUniform],
      muCpuToGpu, 'AdaptedExposureStateSSBO');
    FAdaptedExposureBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;
  end;
end;

procedure TCastleVulkanAutoExposureHistogram.DispatchHistogramAutoExposure(
  const ACommandList: TVulkanRHICommandList;
  const AViewportWidth, AViewportHeight: Cardinal;
  const ATargetEV, ADeltaTimeSeconds, AAdaptationSpeed: Single;
  const AComputePipeline: TVulkanRHIComputePipeline;
  const ADescriptorSet: TVulkanRHIDescriptorSet);
var
  ActivePipeline: TVulkanRHIComputePipeline;
  GroupsX, GroupsY: Cardinal;
  Alpha: Single;
begin
  if ACommandList = nil then
    Exit;
  EnsureHistogramResources;

  Alpha := 1.0 - Exp(-Max(0.0, ADeltaTimeSeconds) * Max(0.0, AAdaptationSpeed));
  FCurrentAdaptedEV := FCurrentAdaptedEV + (ATargetEV - FCurrentAdaptedEV) * EnsureRange(Alpha, 0.0, 1.0);

  if AComputePipeline <> nil then
    ActivePipeline := AComputePipeline
  else
    ActivePipeline := FHistogramComputePipeline;

  if ActivePipeline <> nil then
    ACommandList.BindComputePipeline(ActivePipeline);
  if ADescriptorSet <> nil then
    ACommandList.BindComputeDescriptorSet(0, ADescriptorSet, []);

  GroupsX := (Max(Cardinal(1), AViewportWidth) + 15) div 16;
  GroupsY := (Max(Cardinal(1), AViewportHeight) + 15) div 16;
  ACommandList.Dispatch(GroupsX, GroupsY, 1);
  Inc(FDispatchCount);
end;

{ ---------------------------------------------------------------------------- }
{ TCastleVulkanFramePacer                                                      }
{ ---------------------------------------------------------------------------- }

constructor TCastleVulkanFramePacer.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FTargetRefreshHz := 60.0;
  FLastFrameDurationMilliseconds := 0.0;
  FSmoothedFrameMilliseconds := 16.6667;
  FLastWaitMicroseconds := 0;
  FPacedFrameCount := 0;
end;

class function TCastleVulkanFramePacer.EvaluateFramePacingWaitMicroseconds(
  const ATargetRefreshHz, AElapsedFrameMilliseconds,
  ASafetyMarginMicroseconds: Single): Int64;
var
  TargetPeriodUs, ElapsedUs, RemainingUs: Double;
begin
  if ATargetRefreshHz <= 0.0 then
    Exit(0);
  TargetPeriodUs := 1000000.0 / ATargetRefreshHz;
  ElapsedUs := Max(0.0, AElapsedFrameMilliseconds) * 1000.0;
  RemainingUs := TargetPeriodUs - ElapsedUs - Max(0.0, ASafetyMarginMicroseconds);
  if RemainingUs > 0.0 then
    Result := Round(RemainingUs)
  else
    Result := 0;
end;

procedure TCastleVulkanFramePacer.RecordFramePresentTiming(
  const AElapsedFrameMilliseconds: Single;
  const ASafetyMarginMicroseconds: Single);
begin
  if FDevice = nil then;
  FLastFrameDurationMilliseconds := Max(0.0, AElapsedFrameMilliseconds);
  if FPacedFrameCount = 0 then
    FSmoothedFrameMilliseconds := FLastFrameDurationMilliseconds
  else
    FSmoothedFrameMilliseconds := FSmoothedFrameMilliseconds * 0.9 + FLastFrameDurationMilliseconds * 0.1;
  FLastWaitMicroseconds := EvaluateFramePacingWaitMicroseconds(
    FTargetRefreshHz, FLastFrameDurationMilliseconds, ASafetyMarginMicroseconds);
  Inc(FPacedFrameCount);
end;

{ ---------------------------------------------------------------------------- }
{ TCastleVulkanComputeParticles (Phase 126: Core GPU Compute Particles)        }
{ ---------------------------------------------------------------------------- }

constructor TCastleVulkanComputeParticles.Create(const ADevice: TVulkanRHIDevice);
begin
  inherited Create;
  FDevice := ADevice;
  FMaxParticles := 0;
  FSpawnCursor := 0;
  FPendingSpawnCount := 0;
  FPendingClearPool := False;
  FSimulationDispatchedOnce := False;
  FGravity := Vector3(0.0, -9.81, 0.0);
  FDrag := 0.25;
  FGroundPlaneY := 0.0;
  FRestitution := 0.5;
  FTotalSimulationDispatches := 0;
  FTotalRenderDraws := 0;
end;

destructor TCastleVulkanComputeParticles.Destroy;
begin
  SetLength(FPendingSpawns, 0);
  FSimulationPipeline := nil; // Owned by FDevice.FComputePipelineMap
  FreeAndNil(FBillboardFragShader);
  FreeAndNil(FBillboardVertShader);
  FreeAndNil(FSimComputeShader);
  FreeAndNil(FParticleDescriptorSet);
  FreeAndNil(FParticleDescriptorLayout);
  FreeAndNil(FParticleBuffer);
  FreeAndNil(FAliveIndexBuffer);
  FreeAndNil(FIndirectDrawBuffer);
  inherited;
end;

function TCastleVulkanComputeParticles.GetHasPendingWork: Boolean;
begin
  Result := (FPendingSpawnCount > 0) or FPendingClearPool or (not FSimulationDispatchedOnce);
end;

procedure TCastleVulkanComputeParticles.RebindDescriptorBuffers;
begin
  if (FParticleDescriptorSet = nil) or (FParticleBuffer = nil) or
     (FAliveIndexBuffer = nil) or (FIndirectDrawBuffer = nil) then
    Exit;
  FParticleDescriptorSet.BindStorageBuffer(0, FParticleBuffer, 0, FParticleBuffer.Desc.Size);
  FParticleDescriptorSet.BindStorageBuffer(1, FAliveIndexBuffer, 0, FAliveIndexBuffer.Desc.Size);
  FParticleDescriptorSet.BindStorageBuffer(2, FIndirectDrawBuffer, 0, FIndirectDrawBuffer.Desc.Size);
  FParticleDescriptorSet.Update;
end;

procedure TCastleVulkanComputeParticles.EnsureDescriptorSetAndShaders;
var
  Bindings: array[0..2] of TRHIDescriptorBindingDesc;
  Gen: TCastleShaderGeneratorRHI;
begin
  if FDevice = nil then
    Exit;

  if FParticleDescriptorLayout = nil then
  begin
    FillChar(Bindings, SizeOf(Bindings), 0);
    Bindings[0].Binding := 0;
    Bindings[0].DescriptorType := dtStorageBuffer;
    Bindings[0].Count := 1;
    Bindings[0].StageFlags := [ssCompute, ssVertex];
    Bindings[1].Binding := 1;
    Bindings[1].DescriptorType := dtStorageBuffer;
    Bindings[1].Count := 1;
    Bindings[1].StageFlags := [ssCompute, ssVertex];
    Bindings[2].Binding := 2;
    Bindings[2].DescriptorType := dtStorageBuffer;
    Bindings[2].Count := 1;
    Bindings[2].StageFlags := [ssCompute, ssVertex];
    FParticleDescriptorLayout := FDevice.CreateDescriptorSetLayout(Bindings);
  end;

  if FParticleDescriptorSet = nil then
  begin
    FParticleDescriptorSet := FDevice.CreateDescriptorSet(FParticleDescriptorLayout);
    RebindDescriptorBuffers;
  end;

  if (FSimComputeShader = nil) or (FBillboardVertShader = nil) or (FBillboardFragShader = nil) then
  begin
    Gen := TCastleShaderGeneratorRHI.Create(rbVulkan);
    try
      if FSimComputeShader = nil then
        FSimComputeShader := FDevice.CreateShaderModuleFromGLSL(
          ssCompute, Gen.GenerateParticleSimulationComputeShader(64), 'ParticleSimulationCS');
      if FBillboardVertShader = nil then
        FBillboardVertShader := FDevice.CreateShaderModuleFromGLSL(
          ssVertex, Gen.GenerateParticleBillboardVertexShader, 'ParticleBillboardVS');
      if FBillboardFragShader = nil then
        FBillboardFragShader := FDevice.CreateShaderModuleFromGLSL(
          ssFragment, Gen.GenerateParticleBillboardFragmentShader, 'ParticleBillboardFS');
    finally
      FreeAndNil(Gen);
    end;
  end;
end;

type
  TVulkanSavedRenderingPassState = record
    WasRendering: Boolean;
    Info: TRHIRenderingInfo;
    Viewport: TFloatRectangle;
    MinDepth: Single;
    MaxDepth: Single;
    Scissor: TRectangle;
  end;

procedure WriteMappedVulkanBuffer(const ADevice: TVulkanRHIDevice;
  const ABuffer: TVulkanRHIBuffer; const ASourceData: Pointer;
  const AByteSize: PtrUInt; const AFlushDevice: Boolean);
var
  MappedPtr: Pointer;
begin
  if (ABuffer = nil) or (AByteSize = 0) then
    Exit;
  MappedPtr := ABuffer.Map;
  if MappedPtr = nil then
    Exit;
  if ASourceData <> nil then
    Move(ASourceData^, MappedPtr^, AByteSize)
  else
    FillChar(MappedPtr^, AByteSize, 0);
  ABuffer.Unmap;
  if AFlushDevice and (ADevice <> nil) and ABuffer.Allocation.IsValid and
     (ADevice.MemoryAllocator <> nil) then
    ADevice.MemoryAllocator.FlushAllocation(ABuffer.Allocation, 0, AByteSize);
end;

function MakeParticleIndirectDrawCmd(const AInstanceCount: Cardinal): TRHIDrawIndirectCommand; inline;
begin
  Result.VertexCount := 6;
  Result.InstanceCount := AInstanceCount;
  Result.FirstVertex := 0;
  Result.FirstInstance := 0;
end;

function CopyToBufferViaFrameRing(const AVkCmd: TVulkanRHICommandList;
  const ARingBuf: TCastleVulkanFrameRingBuffer;
  const ADstBuffer: TVulkanRHIBuffer; const ADstOffset: VkDeviceSize;
  const ASourceData: Pointer; const AByteSize: VkDeviceSize): Boolean;
var
  RingSlice: TVulkanTransientAllocation;
  CopyRegion: VkBufferCopy;
begin
  Result := False;
  if (AVkCmd = nil) or (ARingBuf = nil) or (ADstBuffer = nil) or (AByteSize = 0) then
    Exit;
  RingSlice := ARingBuf.Allocate(AByteSize, 16);
  if (RingSlice.Buffer = VK_NULL_HANDLE) or (RingSlice.MappedPtr = nil) then
    Exit;
  if ASourceData <> nil then
    Move(ASourceData^, RingSlice.MappedPtr^, AByteSize)
  else
    FillChar(RingSlice.MappedPtr^, AByteSize, 0);
  FillChar(CopyRegion, SizeOf(CopyRegion), 0);
  CopyRegion.srcOffset := RingSlice.Offset;
  CopyRegion.dstOffset := ADstOffset;
  CopyRegion.size := AByteSize;
  vkCmdCopyBuffer(AVkCmd.Handle, RingSlice.Buffer, ADstBuffer.Handle, 1, @CopyRegion);
  Result := True;
end;

procedure SuspendActiveRenderingPass(const AVkCmd: TVulkanRHICommandList;
  out ASaved: TVulkanSavedRenderingPassState);
begin
  ASaved.WasRendering := AVkCmd.IsRendering;
  if not ASaved.WasRendering then
    Exit;
  ASaved.Info := AVkCmd.ActiveRenderingInfo;
  ASaved.Info.ColorAttachments := Copy(AVkCmd.ActiveRenderingInfo.ColorAttachments);
  ASaved.Viewport := AVkCmd.DynamicViewportRect;
  ASaved.MinDepth := AVkCmd.DynamicMinDepth;
  ASaved.MaxDepth := AVkCmd.DynamicMaxDepth;
  ASaved.Scissor := AVkCmd.DynamicScissorRect;
  AVkCmd.EndRendering;
end;

procedure ResumeActiveRenderingPass(const AVkCmd: TVulkanRHICommandList;
  const ASaved: TVulkanSavedRenderingPassState);
var
  ResumeInfo: TRHIRenderingInfo;
  I: Integer;
begin
  if not ASaved.WasRendering then
    Exit;
  ResumeInfo := ASaved.Info;
  ResumeInfo.ColorAttachments := Copy(ASaved.Info.ColorAttachments);
  for I := 0 to High(ResumeInfo.ColorAttachments) do
    ResumeInfo.ColorAttachments[I].LoadOp := loLoad;
  if ResumeInfo.HasDepthAttachment then
    ResumeInfo.DepthAttachment.LoadOp := loLoad;
  ResumeInfo.ContentsSecondaryCommandBuffers := False;
  AVkCmd.BeginRendering(ResumeInfo);
  AVkCmd.SetViewport(ASaved.Viewport, ASaved.MinDepth, ASaved.MaxDepth);
  AVkCmd.SetScissor(ASaved.Scissor);
end;

function ExtractNormalizedViewAxis(const AViewMatrix: TMatrix4;
  const ARow: Integer; const AFallback: TVector3): TVector3;
begin
  Result := Vector3(
    AViewMatrix.Data[0, ARow],
    AViewMatrix.Data[1, ARow],
    AViewMatrix.Data[2, ARow]);
  if Result.LengthSqr > 1e-8 then
    Result := Result.Normalize
  else
    Result := AFallback;
end;

procedure TCastleVulkanComputeParticles.EnsureParticleBuffers(const AMaxParticles: Cardinal);
var
  EffectiveMax: Cardinal;
  BufDesc: TRHIBufferDesc;
  IndirectCmd: TRHIDrawIndirectCommand;
begin
  if FDevice = nil then
    Exit;
  EffectiveMax := Max(Cardinal(64), AMaxParticles);
  if (FMaxParticles = EffectiveMax) and (FParticleBuffer <> nil) and
     (FAliveIndexBuffer <> nil) and (FIndirectDrawBuffer <> nil) then
    Exit;

  if FDevice.Handle <> nil then
    FDevice.WaitIdle;

  FreeAndNil(FParticleBuffer);
  FreeAndNil(FAliveIndexBuffer);
  FreeAndNil(FIndirectDrawBuffer);
  FMaxParticles := EffectiveMax;
  FSpawnCursor := 0;
  FPendingSpawnCount := 0;
  FPendingClearPool := True;
  FSimulationDispatchedOnce := False;

  BufDesc := TRHIBufferDesc.Create(
    PtrUInt(FMaxParticles) * SizeOf(TCastleGPUParticle),
    [buStorage, buTransferDst, buTransferSrc],
    muCpuToGpu,
    'ComputeParticlesPoolBuffer');
  FParticleBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;
  WriteMappedVulkanBuffer(FDevice, FParticleBuffer, nil, FParticleBuffer.Desc.Size, True);

  BufDesc := TRHIBufferDesc.Create(
    PtrUInt(FMaxParticles) * SizeOf(Cardinal),
    [buStorage, buVertex, buTransferDst],
    muGpuOnly,
    'ComputeParticlesAliveIndicesBuffer');
  FAliveIndexBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;

  BufDesc := TRHIBufferDesc.Create(
    SizeOf(TRHIDrawIndirectCommand),
    [buStorage, buIndirect, buTransferDst, buTransferSrc],
    muCpuToGpu,
    'ComputeParticlesIndirectDrawBuffer');
  FIndirectDrawBuffer := FDevice.CreateBuffer(BufDesc) as TVulkanRHIBuffer;

  IndirectCmd := MakeParticleIndirectDrawCmd(0);
  WriteMappedVulkanBuffer(FDevice, FIndirectDrawBuffer, @IndirectCmd, SizeOf(IndirectCmd), True);

  if FParticleDescriptorSet <> nil then
    RebindDescriptorBuffers;
end;

procedure TCastleVulkanComputeParticles.ClearParticles;
var
  IndirectCmd: TRHIDrawIndirectCommand;
begin
  FPendingSpawnCount := 0;
  FSpawnCursor := 0;
  FPendingClearPool := True;
  if (FDevice <> nil) and (FDevice.Handle = nil) then
  begin
    if FParticleBuffer <> nil then
      WriteMappedVulkanBuffer(FDevice, FParticleBuffer, nil, FParticleBuffer.Desc.Size, False);
    if FIndirectDrawBuffer <> nil then
    begin
      IndirectCmd := MakeParticleIndirectDrawCmd(0);
      WriteMappedVulkanBuffer(FDevice, FIndirectDrawBuffer, @IndirectCmd, SizeOf(IndirectCmd), False);
    end;
  end;
end;

function TCastleVulkanComputeParticles.EmitParticle(
  const APosition, AVelocity, AColor: TVector3;
  const ASize, AMaxLifetime: Single): Cardinal;
var
  P: TCastleGPUParticle;
  Cap: Cardinal;
begin
  if FMaxParticles = 0 then
    EnsureParticleBuffers(CASTLE_DEFAULT_MAX_PARTICLES);
  if FMaxParticles = 0 then
    Exit(0);

  Result := FSpawnCursor mod FMaxParticles;
  FSpawnCursor := (Result + 1) mod FMaxParticles;

  P.PositionAndAge := Vector4(APosition.X, APosition.Y, APosition.Z, 0.0);
  P.VelocityAndMaxLife := Vector4(AVelocity.X, AVelocity.Y, AVelocity.Z, Max(1e-3, AMaxLifetime));
  P.ColorAndSize := Vector4(Max(0.0, AColor.X), Max(0.0, AColor.Y), Max(0.0, AColor.Z), Max(1e-3, ASize));

  if FPendingSpawnCount >= Cardinal(Length(FPendingSpawns)) then
  begin
    Cap := Max(Cardinal(64), Cardinal(Length(FPendingSpawns)) * 2);
    SetLength(FPendingSpawns, Cap);
  end;
  FPendingSpawns[FPendingSpawnCount].SlotIndex := Result;
  FPendingSpawns[FPendingSpawnCount].Particle := P;
  Inc(FPendingSpawnCount);
end;

class procedure TCastleVulkanComputeParticles.GenerateBurstSample(
  const AOrigin, AInitialVelocity, AVelocitySpread: TVector3;
  const ASize, AMaxLifetime: Single;
  var ARngSeed: Cardinal;
  out ASpawnPos, ASpawnVel: TVector3;
  out ASpawnLife: Single);

  function NextSignedUnit(var ASeed: Cardinal): Single; inline;
  begin
    if ASeed = 0 then
      ASeed := $9E3779B9;
    ASeed := ASeed xor (ASeed shl 13);
    ASeed := ASeed xor (ASeed shr 17);
    ASeed := ASeed xor (ASeed shl 5);
    Result := (Single(ASeed and $00FFFFFF) / Single($007FFFFF)) - 1.0;
  end;

begin
  ASpawnVel := Vector3(
    AInitialVelocity.X + NextSignedUnit(ARngSeed) * AVelocitySpread.X,
    AInitialVelocity.Y + NextSignedUnit(ARngSeed) * AVelocitySpread.Y,
    AInitialVelocity.Z + NextSignedUnit(ARngSeed) * AVelocitySpread.Z);
  ASpawnPos := Vector3(
    AOrigin.X + NextSignedUnit(ARngSeed) * ASize * 0.15,
    AOrigin.Y + NextSignedUnit(ARngSeed) * ASize * 0.15,
    AOrigin.Z + NextSignedUnit(ARngSeed) * ASize * 0.15);
  ASpawnLife := Max(0.05,
    AMaxLifetime * (0.85 + 0.30 * ((NextSignedUnit(ARngSeed) + 1.0) * 0.5)));
end;

procedure TCastleVulkanComputeParticles.EmitBurst(const ACount: Cardinal;
  const AOrigin, AInitialVelocity, AVelocitySpread, AColor: TVector3;
  const ASize, AMaxLifetime: Single;
  var ARngSeed: Cardinal);
var
  I: Cardinal;
  Vel, JitterPos: TVector3;
  LifeJitter: Single;
begin
  if ACount = 0 then
    Exit;
  if FMaxParticles = 0 then
    EnsureParticleBuffers(CASTLE_DEFAULT_MAX_PARTICLES);
  for I := 0 to ACount - 1 do
  begin
    GenerateBurstSample(AOrigin, AInitialVelocity, AVelocitySpread,
      ASize, AMaxLifetime, ARngSeed, JitterPos, Vel, LifeJitter);
    EmitParticle(JitterPos, Vel, AColor, ASize, LifeJitter);
  end;
end;

procedure TCastleVulkanComputeParticles.UploadParticles(
  const AParticles: array of TCastleGPUParticle);
var
  Count, I: Cardinal;
begin
  if Length(AParticles) = 0 then
    Exit;
  if FMaxParticles < Cardinal(Length(AParticles)) then
    EnsureParticleBuffers(Max(Cardinal(64), Cardinal(Length(AParticles))));
  FPendingClearPool := True;
  FPendingSpawnCount := 0;
  FSpawnCursor := Cardinal(Length(AParticles)) mod FMaxParticles;
  Count := Min(FMaxParticles, Cardinal(Length(AParticles)));
  if Cardinal(Length(FPendingSpawns)) < Count then
    SetLength(FPendingSpawns, Count);
  for I := 0 to Count - 1 do
  begin
    FPendingSpawns[I].SlotIndex := I;
    FPendingSpawns[I].Particle := AParticles[I];
  end;
  FPendingSpawnCount := Count;
end;

procedure TCastleVulkanComputeParticles.EnsureSimulationPipeline;
var
  PipeDesc: TRHIComputePipelineDesc;
begin
  EnsureDescriptorSetAndShaders;
  if (FSimulationPipeline <> nil) or (FSimComputeShader = nil) then
    Exit;

  PipeDesc := Default(TRHIComputePipelineDesc);
  PipeDesc.ComputeShader := FSimComputeShader;
  SetLength(PipeDesc.DescriptorSetLayouts, 1);
  PipeDesc.DescriptorSetLayouts[0] := FParticleDescriptorLayout;
  PipeDesc.PushConstantSize := SizeOf(TCastleParticleSimPushConstants);
  PipeDesc.PushConstantStages := [ssCompute];
  PipeDesc.DebugName := 'ParticleSimulationPipeline';
  FSimulationPipeline := FDevice.GetOrCreateComputePipeline(PipeDesc);
end;

function TCastleVulkanComputeParticles.DispatchParticleSimulation(
  const ACmd: TRHICommandList; const ADeltaTime: Single): Cardinal;
var
  VkCmd: TVulkanRHICommandList;
  SavedPass: TVulkanSavedRenderingPassState;
  RingBuf: TCastleVulkanFrameRingBuffer;
  RingSlice: TVulkanTransientAllocation;
  CopyRegion: VkBufferCopy;
  Idx, RunStartSlot, RunLen, AttIdx, AliveCount, GroupsX: Cardinal;
  Push: TCastleParticleSimPushConstants;
  MappedPool: Pointer;
  PoolArr: PCastleGPUParticle;
  IndirectCmd: TRHIDrawIndirectCommand;
begin
  if FMaxParticles = 0 then
    EnsureParticleBuffers(CASTLE_DEFAULT_MAX_PARTICLES);
  if (ACmd = nil) or (FParticleBuffer = nil) or (FIndirectDrawBuffer = nil) then
    Exit(0);

  EnsureSimulationPipeline;
  VkCmd := ACmd as TVulkanRHICommandList;
  SuspendActiveRenderingPass(VkCmd, SavedPass);

  try
    if (VkCmd.Handle <> nil) and (FDevice <> nil) and (FDevice.MemoryAllocator <> nil) and
       Assigned(vkCmdCopyBuffer) then
    begin
      RingBuf := FDevice.MemoryAllocator.GetFrameRingBuffer(FDevice.FrameIndex);
      if FPendingClearPool then
      begin
        if CopyToBufferViaFrameRing(VkCmd, RingBuf, FParticleBuffer, 0, nil, FParticleBuffer.Desc.Size) then
          VkCmd.TransitionBuffer(FParticleBuffer, rsTransferDst, rsTransferDst)
        else
        begin
          FDevice.WaitIdle;
          WriteMappedVulkanBuffer(FDevice, FParticleBuffer, nil, FParticleBuffer.Desc.Size, True);
        end;
        FPendingClearPool := False;
      end;

      if FPendingSpawnCount > 0 then
      begin
        Idx := 0;
        while Idx < FPendingSpawnCount do
        begin
          RunStartSlot := FPendingSpawns[Idx].SlotIndex;
          RunLen := 1;
          while (Idx + RunLen < FPendingSpawnCount) and
                (FPendingSpawns[Idx + RunLen].SlotIndex = RunStartSlot + RunLen) do
            Inc(RunLen);

          RingSlice := RingBuf.Allocate(VkDeviceSize(RunLen) * SizeOf(TCastleGPUParticle), 16);
          if (RingSlice.Buffer <> VK_NULL_HANDLE) and (RingSlice.MappedPtr <> nil) then
          begin
            PoolArr := PCastleGPUParticle(RingSlice.MappedPtr);
            for AttIdx := 0 to RunLen - 1 do
              PoolArr[AttIdx] := FPendingSpawns[Idx + AttIdx].Particle;
            FillChar(CopyRegion, SizeOf(CopyRegion), 0);
            CopyRegion.srcOffset := RingSlice.Offset;
            CopyRegion.dstOffset := VkDeviceSize(RunStartSlot) * SizeOf(TCastleGPUParticle);
            CopyRegion.size := VkDeviceSize(RunLen) * SizeOf(TCastleGPUParticle);
            vkCmdCopyBuffer(VkCmd.Handle, RingSlice.Buffer, FParticleBuffer.Handle, 1, @CopyRegion);
          end;
          Inc(Idx, RunLen);
        end;
        FPendingSpawnCount := 0;
      end;

      IndirectCmd := MakeParticleIndirectDrawCmd(0);
      CopyToBufferViaFrameRing(VkCmd, RingBuf, FIndirectDrawBuffer, 0, @IndirectCmd, SizeOf(IndirectCmd));
      VkCmd.TransitionBuffer(FParticleBuffer, rsTransferDst, rsUnorderedAccess);
      VkCmd.TransitionBuffer(FIndirectDrawBuffer, rsTransferDst, rsUnorderedAccess);
      VkCmd.TransitionBuffer(FAliveIndexBuffer, rsUndefined, rsUnorderedAccess);
    end else
    begin
      { Headless / simulated CPU execution mirror }
      MappedPool := FParticleBuffer.Map;
      if MappedPool <> nil then
      begin
        PoolArr := PCastleGPUParticle(MappedPool);
        if FPendingClearPool then
        begin
          FillChar(PoolArr^, PtrUInt(FMaxParticles) * SizeOf(TCastleGPUParticle), 0);
          FPendingClearPool := False;
        end;
        if FPendingSpawnCount > 0 then
        begin
          for Idx := 0 to FPendingSpawnCount - 1 do
            if FPendingSpawns[Idx].SlotIndex < FMaxParticles then
              PoolArr[FPendingSpawns[Idx].SlotIndex] := FPendingSpawns[Idx].Particle;
          FPendingSpawnCount := 0;
        end;
        AliveCount := 0;
        for Idx := 0 to FMaxParticles - 1 do
          if SimulateParticleStep(PoolArr[Idx], FGravity, FDrag, FGroundPlaneY, FRestitution, ADeltaTime) then
            Inc(AliveCount);
        FParticleBuffer.Unmap;

        IndirectCmd := MakeParticleIndirectDrawCmd(AliveCount);
        WriteMappedVulkanBuffer(FDevice, FIndirectDrawBuffer, @IndirectCmd, SizeOf(IndirectCmd), False);
      end;
    end;

    FillChar(Push, SizeOf(Push), 0);
    Push.GravityAndDeltaTime := Vector4(FGravity.X, FGravity.Y, FGravity.Z, Max(0.0, ADeltaTime));
    Push.EmitterOriginAndDrag := Vector4(0.0, 0.0, 0.0, Max(0.0, FDrag));
    Push.GroundPlaneY := FGroundPlaneY;
    Push.Restitution := EnsureRange(FRestitution, 0.0, 1.0);
    Push.MaxParticles := FMaxParticles;
    Push.SpawnSeed := FTotalSimulationDispatches + 1;

    GroupsX := (FMaxParticles + 63) div 64;
    VkCmd.BindComputePipeline(FSimulationPipeline);
    if FParticleDescriptorSet <> nil then
      VkCmd.BindComputeDescriptorSet(0, FParticleDescriptorSet, []);
    VkCmd.PushConstants([ssCompute], 0, SizeOf(Push), Push);
    VkCmd.Dispatch(GroupsX, 1, 1);

    if VkCmd.Handle <> nil then
    begin
      VkCmd.TransitionBuffer(FParticleBuffer, rsUnorderedAccess, rsShaderRead);
      VkCmd.TransitionBuffer(FAliveIndexBuffer, rsUnorderedAccess, rsShaderRead);
      VkCmd.TransitionBuffer(FIndirectDrawBuffer, rsUnorderedAccess, rsIndirectRead);
    end;

    FSimulationDispatchedOnce := True;
    Inc(FTotalSimulationDispatches);
    Result := GroupsX;
  finally
    ResumeActiveRenderingPass(VkCmd, SavedPass);
  end;
end;

procedure TCastleVulkanComputeParticles.RenderParticles(
  const ACmd: TRHICommandList;
  const AViewMatrix, AProjectionMatrix: TMatrix4;
  const AAdditiveBlending: Boolean;
  const ASoftness: Single;
  const AIntensity: Single);
var
  VkCmd: TVulkanRHICommandList;
  ColorFmt, DepthFmt: TRHIPixelFormat;
  Samples: Cardinal;
  PipeDesc: TRHIGraphicsPipelineDesc;
  Pipeline: TRHIPipeline;
  CamRight, CamUp: TVector3;
  DrawPush: TCastleParticleDrawPushConstants;
begin
  if (ACmd = nil) or (FDevice = nil) or (FIndirectDrawBuffer = nil) or
     (not FSimulationDispatchedOnce) then
    Exit;

  VkCmd := ACmd as TVulkanRHICommandList;
  if not VkCmd.IsRendering then
    Exit;

  EnsureDescriptorSetAndShaders;
  if (FBillboardVertShader = nil) or (FBillboardFragShader = nil) or
     (FParticleDescriptorLayout = nil) or (FParticleDescriptorSet = nil) then
    Exit;

  ColorFmt := VkCmd.FActiveRenderingColorFormat;
  if ColorFmt = pfUndefined then
  begin
    ColorFmt := FDevice.SwapchainFormat;
    if ColorFmt = pfUndefined then
      ColorFmt := pfBGRA8_UNorm;
  end;
  DepthFmt := VkCmd.FActiveRenderingDepthFormat;
  Samples := Max(Cardinal(1), VkCmd.FActiveRenderingSampleCount);

  PipeDesc := Default(TRHIGraphicsPipelineDesc);
  PipeDesc.VertexShader := FBillboardVertShader;
  PipeDesc.FragmentShader := FBillboardFragShader;
  PipeDesc.Topology := ptTriangleList;
  PipeDesc.Rasterizer.PolygonMode := pmFill;
  PipeDesc.Rasterizer.CullMode := cmNone;
  PipeDesc.Rasterizer.FrontFace := ffCounterClockwise;
  PipeDesc.DepthStencil.DepthTestEnable := DepthFmt <> pfUndefined;
  PipeDesc.DepthStencil.DepthWriteEnable := False;
  PipeDesc.DepthStencil.DepthCompareOp := coLessOrEqual;
  PipeDesc.BlendState.BlendEnable := True;
  PipeDesc.BlendState.SrcColorBlendFactor := bfSrcAlpha;
  if AAdditiveBlending then
    PipeDesc.BlendState.DstColorBlendFactor := bfOne
  else
    PipeDesc.BlendState.DstColorBlendFactor := bfOneMinusSrcAlpha;
  PipeDesc.BlendState.ColorBlendOp := boAdd;
  PipeDesc.BlendState.SrcAlphaBlendFactor := bfOne;
  PipeDesc.BlendState.DstAlphaBlendFactor := bfOneMinusSrcAlpha;
  PipeDesc.BlendState.AlphaBlendOp := boAdd;
  PipeDesc.BlendState.ColorWriteMask := $0F;
  SetLength(PipeDesc.DescriptorSetLayouts, 1);
  PipeDesc.DescriptorSetLayouts[0] := FParticleDescriptorLayout;
  PipeDesc.PushConstantSize := SizeOf(TCastleParticleDrawPushConstants);
  PipeDesc.PushConstantStages := [ssVertex];
  SetLength(PipeDesc.ColorAttachmentFormats, 1);
  PipeDesc.ColorAttachmentFormats[0] := ColorFmt;
  PipeDesc.DepthAttachmentFormat := DepthFmt;
  PipeDesc.SampleCount := Samples;
  PipeDesc.DebugName := 'ParticleBillboardPSO';

  Pipeline := FDevice.GetOrCreatePipeline(PipeDesc);
  if Pipeline = nil then
    Exit;

  CamRight := ExtractNormalizedViewAxis(AViewMatrix, 0, Vector3(1.0, 0.0, 0.0));
  CamUp := ExtractNormalizedViewAxis(AViewMatrix, 1, Vector3(0.0, 1.0, 0.0));

  FillChar(DrawPush, SizeOf(DrawPush), 0);
  DrawPush.ViewProjectionMatrix := AProjectionMatrix * AViewMatrix;
  DrawPush.CameraRightAndSoftness := Vector4(CamRight.X, CamRight.Y, CamRight.Z, Max(0.25, ASoftness));
  DrawPush.CameraUpAndIntensity := Vector4(CamUp.X, CamUp.Y, CamUp.Z, Max(0.0, AIntensity));

  VkCmd.BindPipeline(Pipeline);
  VkCmd.SetPrimitiveTopology(ptTriangleList);
  VkCmd.SetCullMode(cmNone);
  VkCmd.SetFrontFace(ffCounterClockwise);
  VkCmd.SetDepthTestEnable(DepthFmt <> pfUndefined);
  VkCmd.SetDepthWriteEnable(False);
  VkCmd.SetDepthCompareOp(coLessOrEqual);
  VkCmd.BindDescriptorSet(0, FParticleDescriptorSet, []);
  VkCmd.PushConstants([ssVertex], 0, SizeOf(DrawPush), DrawPush);
  VkCmd.DrawIndirect(FIndirectDrawBuffer, 0, 1, SizeOf(TRHIDrawIndirectCommand));
  Inc(FTotalRenderDraws);
end;

function TCastleVulkanComputeParticles.ReadbackAliveCount: Cardinal;
var
  MappedPtr: Pointer;
  Cmd: TRHIDrawIndirectCommand;
begin
  Result := 0;
  if (FDevice = nil) or (FIndirectDrawBuffer = nil) then
    Exit;
  if FDevice.Handle <> nil then
  begin
    FDevice.WaitIdle;
    if FIndirectDrawBuffer.Allocation.IsValid and (FDevice.MemoryAllocator <> nil) then
      FDevice.MemoryAllocator.InvalidateAllocation(
        FIndirectDrawBuffer.Allocation, 0, SizeOf(TRHIDrawIndirectCommand));
  end;
  MappedPtr := FIndirectDrawBuffer.Map;
  if MappedPtr <> nil then
  begin
    Move(MappedPtr^, Cmd, SizeOf(Cmd));
    FIndirectDrawBuffer.Unmap;
    Result := Cmd.InstanceCount;
  end;
end;

class function TCastleVulkanComputeParticles.SimulateParticleStep(
  var AParticle: TCastleGPUParticle;
  const AGravity: TVector3; const ADrag, AGroundY, ARestitution, ADeltaTime: Single): Boolean;
var
  Pos, Vel: TVector3;
  Age, MaxLife, Damp: Single;
begin
  MaxLife := AParticle.VelocityAndMaxLife.W;
  if MaxLife <= 0.0 then
    Exit(False);

  Pos := Vector3(AParticle.PositionAndAge.X, AParticle.PositionAndAge.Y, AParticle.PositionAndAge.Z);
  Age := AParticle.PositionAndAge.W + Max(0.0, ADeltaTime);
  Vel := Vector3(AParticle.VelocityAndMaxLife.X, AParticle.VelocityAndMaxLife.Y, AParticle.VelocityAndMaxLife.Z);

  if Age >= MaxLife then
  begin
    AParticle.PositionAndAge.W := Age;
    AParticle.VelocityAndMaxLife.W := 0.0;
    Exit(False);
  end;

  Vel := Vel + AGravity * ADeltaTime;
  Damp := Max(0.0, 1.0 - Max(0.0, ADrag) * ADeltaTime);
  Vel := Vel * Damp;
  Pos := Pos + Vel * ADeltaTime;

  if Pos.Y < AGroundY then
  begin
    Pos.Y := AGroundY;
    if Vel.Y < 0.0 then
      Vel.Y := -Vel.Y * EnsureRange(ARestitution, 0.0, 1.0);
  end;

  AParticle.PositionAndAge := Vector4(Pos.X, Pos.Y, Pos.Z, Age);
  AParticle.VelocityAndMaxLife := Vector4(Vel.X, Vel.Y, Vel.Z, MaxLife);
  Result := True;
end;

{$endif read_implementation}

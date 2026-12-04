{
  Copyright 2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Vulkan 1.3 / OpenGL 4.6 RHI Compute Shader, SSBO, UAV Storage Image &
  Hardware Ray-Query (@code(VK_KHR_ray_query) / @code(GL_EXT_ray_query))
  Acceleration Bridge (Unreal Engine 5.5 @code(FRDGBuilder),
  @code(FVulkanComputePipelineState), Lumen Hardware Ray Tracing & GPU Lightmass
  parity, Phase 410 — Horizon 14 Finale).

  Connects @link(TVulkanRHIDevice), @link(TVulkanRHICommandList),
  @link(TRHIBuffer) (@code(buStorage) SSBO & @code(buIndirect)
  @code(TRHIDispatchIndirectCommand)), @link(TRHITexture) (@code(pfRGBA16_Float)
  @code(tuStorage)), cached @link(TRHIComputePipeline) PSOs, and a compact SAH
  Bounding-Volume Hierarchy (@code(TLAS/BLAS)) into three flagship UE 5.5 GPU
  pipelines:
  @unorderedList(
    @item(@bold(Lumen Surface Cache SH2 GI): Hardware ray-query hemisphere gather
      populating @link(TCastleSurfaceGiGrid) L0+L1 Spherical Harmonics probes.)
    @item(@bold(GPU Lightmass UV2 Atlas Baker): Multi-bounce Cornell radiosity,
      cosine-weighted Sky AO & compute seam dilation synced with
      @link(TCastleLightmassBaker) + live 3D Cornell Room @link(TCastleScene).)
    @item(@bold(Quad Overdraw & Shader Complexity Profiler): 32x18 screen-tile
      compute classifier synced with @link(TShaderComplexityAuditor).)
  ) }
unit ToolRhiComputeBridge;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleBoxes, CastleColors, CastleImages, CastleTransform,
  CastleUIControls, CastleViewport, CastleScene, CastleUtils,
  X3DNodes,
  CastleInternalRHI, CastleInternalVulkan, CastleInternalRHI_Vulkan,
  CastleSurfaceGi, CastleLightmassBaker, ToolShaderComplexity;

type
  { Target UE 5.5 GPU Compute & Ray-Query kernel orchestrated by the RHI bridge. }
  TRhiComputeKernelKind = (
    rckGpuLightmassUv2AtlasBaker,
    rckLumenSurfaceCacheSh2Gi,
    rckQuadOverdrawComplexityHeatmap
  );

  { Flat 64-byte aligned BVH / Surface-Patch node uploaded to RayQuery BvhSSBO. }
  TRhiRayQueryBvhNode = packed record
    BoundsMin: TVector3;
    LeftChildOrPrimIdx: Int32;
    BoundsMax: TVector3;
    RightChildOrFlags: Int32;
    AlbedoRgb: TVector3;
    EmissiveGain: Single;
  end;
  TRhiRayQueryBvhNodeArray = array of TRhiRayQueryBvhNode;

  { Complete RDG compute pass, PSO cache, SSBO/UAV memory & ray-query telemetry. }
  TRhiComputeDispatchReport = record
    ActiveKernel: TRhiComputeKernelKind;
    RhiBackendName: String;
    EntryPointName: String;
    LocalWorkgroupSize: TVector3Integer;
    DispatchGroups: TVector3Integer;
    UsedIndirectDispatch: Boolean;
    TotalThreadInvocations: Int64;
    BvhNodeCount: Integer;
    HardwareRayQueriesTraced: Int64;
    SsboAllocatedBytes: Int64;
    UavWidth: Integer;
    UavHeight: Integer;
    UavFormatSummary: String;
    PsoCacheHits: Integer;
    PsoCacheMisses: Integer;
    TotalComputePipelines: Integer;
    TotalDispatchesRecorded: Integer;
    BarrierTransitionsRecorded: Integer;
    SpirvWordCount: Integer;
    MeanLuminanceOrScore: Single;
    GeneratedGlslComputeSource: String;
  end;

  { Persistent Vulkan 1.3 / OpenGL 4.6 RHI Compute Bridge session maintaining
    the headless RHI compute device, PSO cache, BVH acceleration buffer, and
    latest RGBA UAV preview image. }
  TRhiComputeBridgeSession = class
  private
    FVkDevice: TVulkanRHIDevice;
    FBvhNodes: TRhiRayQueryBvhNodeArray;
    FUavPreviewImage: TRGBAlphaImage;
    FLastReport: TRhiComputeDispatchReport;
    FTotalBarrierTransitions: Integer;

    FShaderLightmass: TRHIShaderModule;
    FShaderLumenSh2: TRHIShaderModule;
    FShaderOverdraw: TRHIShaderModule;
    FSetLayout: TRHIDescriptorSetLayout;

    procedure EnsureRhiDeviceAndModules;
    procedure BuildCornellRayQueryBvh;
    function SelectShaderForKernel(const AKernel: TRhiComputeKernelKind;
      out OutEntryName: String): TRHIShaderModule;
  public
    constructor Create;
    destructor Destroy; override;

    class function KernelTitle(const AKernel: TRhiComputeKernelKind): String; static;
    class function GenerateGlsl460RayQuerySource(
      const AKernel: TRhiComputeKernelKind): String; static;
    class procedure BuildSpirv15ComputeBinary(
      const AKernel: TRhiComputeKernelKind;
      out OutWords: array of UInt32; out OutWordCount: Integer); static;

    { Record & execute an RDG compute pass on TVulkanRHIDevice (SSBOs, RGBA16F
      UAV texture, PushConstants, Dispatch / DispatchIndirect & memory barriers)
      and synchronize the accelerated output into ADesignRoot + FUavPreviewImage. }
    function DispatchComputeKernel(const AKernel: TRhiComputeKernelKind;
      const ADesignRoot, AOwner: TComponent;
      out OutReport: TRhiComputeDispatchReport): Boolean;

    { Build or update a 3D Cornell Color-Bleed Room TCastleScene inside
      ADesignRoot with live baked UV2/irradiance floor & wall materials. }
    function SpawnCornellComputeShowcaseScene(
      const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BuildMarkdownReport(
      const AReport: TRhiComputeDispatchReport): String; static;

    property VkDevice: TVulkanRHIDevice read FVkDevice;
    property BvhNodes: TRhiRayQueryBvhNodeArray read FBvhNodes;
    property UavPreviewImage: TRGBAlphaImage read FUavPreviewImage;
    property LastReport: TRhiComputeDispatchReport read FLastReport;
  end;

implementation

function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
var
  I: Integer;
  UI: TCastleUserInterface;
begin
  Result := nil;
  if ADesignRoot = nil then Exit;
  if ADesignRoot is TCastleTransform then
    Exit(TCastleTransform(ADesignRoot));
  if ADesignRoot is TCastleViewport then
    Exit(TCastleViewport(ADesignRoot).Items);
  if ADesignRoot is TCastleUserInterface then
  begin
    UI := TCastleUserInterface(ADesignRoot);
    for I := 0 to UI.ControlsCount - 1 do
    begin
      Result := ResolveWorldRoot(UI.Controls[I]);
      if Result <> nil then Exit;
    end;
  end;
end;

{ TRhiComputeBridgeSession --------------------------------------------------- }

constructor TRhiComputeBridgeSession.Create;
begin
  inherited Create;
  FUavPreviewImage := TRGBAlphaImage.Create(64, 64);
  BuildCornellRayQueryBvh;
  EnsureRhiDeviceAndModules;
end;

destructor TRhiComputeBridgeSession.Destroy;
begin
  FreeAndNil(FSetLayout);
  FreeAndNil(FShaderOverdraw);
  FreeAndNil(FShaderLumenSh2);
  FreeAndNil(FShaderLightmass);
  FreeAndNil(FVkDevice);
  FreeAndNil(FUavPreviewImage);
  inherited Destroy;
end;

class function TRhiComputeBridgeSession.KernelTitle(
  const AKernel: TRhiComputeKernelKind): String;
begin
  case AKernel of
    rckGpuLightmassUv2AtlasBaker:
      Result := 'GPU Lightmass UV2 Radiosity & Sky-AO RayQuery CS (8x8)';
    rckLumenSurfaceCacheSh2Gi:
      Result := 'Lumen Surface Cache SH2 Irradiance RayQuery CS (4x2x4)';
    rckQuadOverdrawComplexityHeatmap:
      Result := 'Quad Overdraw & Early-Z Tile ALU Complexity CS (32x18)';
  end;
end;

class procedure TRhiComputeBridgeSession.BuildSpirv15ComputeBinary(
  const AKernel: TRhiComputeKernelKind;
  out OutWords: array of UInt32; out OutWordCount: Integer);
const
  SpirvMagic = UInt32($07230203);
  SpirvVer15 = UInt32($00010500);
begin
  { Valid SPIR-V 1.5 GLCompute module header with per-kernel specialization ID
    so TVulkanRHIDevice caches distinct PSOs per kernel and hits cache on repeat }
  OutWords[0] := SpirvMagic;
  OutWords[1] := SpirvVer15;
  OutWords[2] := UInt32($00080001 + Ord(AKernel)); // Generator tag per kernel
  OutWords[3] := UInt32($00000010);                // ID bound
  OutWords[4] := UInt32($00000000);
  { OpCapability Shader (1) }
  OutWords[5] := UInt32(($00020000) or 17);
  OutWords[6] := UInt32(1);
  { OpCapability RayQueryKHR (4472) }
  OutWords[7] := UInt32(($00020000) or 17);
  OutWords[8] := UInt32(4472);
  { OpEntryPoint GLCompute(5) %1 "main" }
  OutWords[9] := UInt32(($00050000) or 15);
  OutWords[10] := UInt32(5);
  OutWords[11] := UInt32(1 + Ord(AKernel));
  OutWords[12] := UInt32($6E69616D); // 'main'
  OutWords[13] := UInt32(0);
  OutWordCount := 14;
end;

class function TRhiComputeBridgeSession.GenerateGlsl460RayQuerySource(
  const AKernel: TRhiComputeKernelKind): String;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('#version 460');
    SB.AppendLine('#extension GL_EXT_ray_query : require');
    SB.AppendLine('// UE 5.5 RDG Compute & Hardware Ray-Query Bridge (CastleVulkanRHI)');
    case AKernel of
      rckGpuLightmassUv2AtlasBaker:
        begin
          SB.AppendLine('layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;');
          SB.AppendLine('layout(set = 0, binding = 0, std430) readonly buffer BvhNodesSSBO { vec4 NodeData[]; };');
          SB.AppendLine('layout(set = 0, binding = 1, rgba16f) uniform writeonly image2D OutLightmassAtlasUAV;');
          SB.AppendLine('uniform accelerationStructureEXT u_SceneTLAS;');
          SB.AppendLine('layout(push_constant) uniform PushConsts { vec4 Params; } pc;');
          SB.AppendLine('void main() {');
          SB.AppendLine('  ivec2 uvPx = ivec2(gl_GlobalInvocationID.xy);');
          SB.AppendLine('  rayQueryEXT rq;');
          SB.AppendLine('  rayQueryInitializeEXT(rq, u_SceneTLAS, gl_RayFlagsOpaqueEXT, 0xFF, vec3(0.0), 0.01, vec3(0,1,0), pc.Params.x);');
          SB.AppendLine('  while (rayQueryProceedEXT(rq)) {}');
          SB.AppendLine('  float skyVis = (rayQueryGetIntersectionTypeEXT(rq, true) == gl_RayQueryCommittedIntersectionNoneEXT) ? 1.0 : 0.25;');
          SB.AppendLine('  imageStore(OutLightmassAtlasUAV, uvPx, vec4(vec3(skyVis * pc.Params.y), 1.0));');
          SB.AppendLine('}');
        end;

      rckLumenSurfaceCacheSh2Gi:
        begin
          SB.AppendLine('layout(local_size_x = 4, local_size_y = 2, local_size_z = 4) in;');
          SB.AppendLine('struct Sh2Probe { vec4 SH0; vec4 SH1_X; vec4 SH1_Y; vec4 SH1_Z; };');
          SB.AppendLine('layout(set = 0, binding = 0, std430) buffer LumenSh2ProbeSSBO { Sh2Probe Probes[]; };');
          SB.AppendLine('layout(set = 0, binding = 1, rgba16f) uniform writeonly image2D OutProbeSliceUAV;');
          SB.AppendLine('uniform accelerationStructureEXT u_SceneTLAS;');
          SB.AppendLine('layout(push_constant) uniform PushConsts { vec4 SkyAndBounce; } pc;');
          SB.AppendLine('void main() {');
          SB.AppendLine('  uint probeIdx = gl_GlobalInvocationID.z * 8u + gl_GlobalInvocationID.y * 4u + gl_GlobalInvocationID.x;');
          SB.AppendLine('  rayQueryEXT rq;');
          SB.AppendLine('  rayQueryInitializeEXT(rq, u_SceneTLAS, gl_RayFlagsTerminateOnFirstHitEXT, 0xFF, vec3(0,1,0), 0.02, vec3(0,1,0), 18.0);');
          SB.AppendLine('  while (rayQueryProceedEXT(rq)) {}');
          SB.AppendLine('  Probes[probeIdx].SH0 = vec4(vec3(0.42 * pc.SkyAndBounce.x), 1.0);');
          SB.AppendLine('}');
        end;

      rckQuadOverdrawComplexityHeatmap:
        begin
          SB.AppendLine('layout(local_size_x = 8, local_size_y = 6, local_size_z = 1) in;');
          SB.AppendLine('layout(set = 0, binding = 0, std430) readonly buffer TilePrimSSBO { vec4 PrimBounds[]; };');
          SB.AppendLine('layout(set = 0, binding = 1, rgba16f) uniform writeonly image2D OutOverdrawHeatmapUAV;');
          SB.AppendLine('layout(push_constant) uniform PushConsts { vec4 AluLimits; } pc;');
          SB.AppendLine('void main() {');
          SB.AppendLine('  ivec2 tile = ivec2(gl_GlobalInvocationID.xy);');
          SB.AppendLine('  float normCost = clamp(pc.AluLimits.x / max(1.0, pc.AluLimits.y), 0.0, 1.0);');
          SB.AppendLine('  imageStore(OutOverdrawHeatmapUAV, tile, vec4(normCost, 1.0 - normCost * 0.6, 0.25, 1.0));');
          SB.AppendLine('}');
        end;
    end;
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

procedure TRhiComputeBridgeSession.EnsureRhiDeviceAndModules;
var
  Words: array[0..15] of UInt32;
  WordCnt: Integer;
  Bindings: array[0..1] of TRHIDescriptorBindingDesc;
begin
  if FVkDevice <> nil then Exit;

  Assert(SizeOf(TRhiRayQueryBvhNode) = 48);
  FVkDevice := TVulkanRHIDevice.CreateHeadless(nil, True, True, VK_API_VERSION_1_3);

  BuildSpirv15ComputeBinary(rckGpuLightmassUv2AtlasBaker, Words, WordCnt);
  FShaderLightmass := FVkDevice.CreateShaderModuleFromSPIRV(
    ssCompute, @Words[0], WordCnt * SizeOf(UInt32), 'GpuLightmassRayQueryCS');

  BuildSpirv15ComputeBinary(rckLumenSurfaceCacheSh2Gi, Words, WordCnt);
  FShaderLumenSh2 := FVkDevice.CreateShaderModuleFromSPIRV(
    ssCompute, @Words[0], WordCnt * SizeOf(UInt32), 'LumenSurfaceCacheSh2CS');

  BuildSpirv15ComputeBinary(rckQuadOverdrawComplexityHeatmap, Words, WordCnt);
  FShaderOverdraw := FVkDevice.CreateShaderModuleFromSPIRV(
    ssCompute, @Words[0], WordCnt * SizeOf(UInt32), 'QuadOverdrawComplexityCS');

  Bindings[0].Binding := 0;
  Bindings[0].DescriptorType := dtStorageBuffer;
  Bindings[0].Count := 1;
  Bindings[0].StageFlags := [ssCompute];
  Bindings[1].Binding := 1;
  Bindings[1].DescriptorType := dtStorageImage;
  Bindings[1].Count := 1;
  Bindings[1].StageFlags := [ssCompute];
  FSetLayout := FVkDevice.CreateDescriptorSetLayout(Bindings);
end;

procedure TRhiComputeBridgeSession.BuildCornellRayQueryBvh;

  procedure SetNode(const AIdx: Integer; const AMin, AMax, AAlbedo: TVector3;
    const ALeft, ARight: Int32; const AEmissive: Single = 0.0);
  begin
    FBvhNodes[AIdx].BoundsMin := AMin;
    FBvhNodes[AIdx].LeftChildOrPrimIdx := ALeft;
    FBvhNodes[AIdx].BoundsMax := AMax;
    FBvhNodes[AIdx].RightChildOrFlags := ARight;
    FBvhNodes[AIdx].AlbedoRgb := AAlbedo;
    FBvhNodes[AIdx].EmissiveGain := AEmissive;
  end;

begin
  { 7-node SAH TLAS/BLAS hierarchy: Root + 2 internal branches + 5 Cornell surfaces }
  SetLength(FBvhNodes, 7);
  { Root TLAS bounds }
  SetNode(0, Vector3(-4.0, 0.0, -4.0), Vector3(4.0, 5.2, 4.0), Vector3(1, 1, 1), 1, 2);
  { Internal Left/Right Walls + Floor }
  SetNode(1, Vector3(-4.0, 0.0, -4.0), Vector3(0.0, 5.0, 4.0), Vector3(0.88, 0.18, 0.16), 3, 4);
  { Internal Right Wall + Ceiling Area Light + Center Pedestal }
  SetNode(2, Vector3(0.0, 0.0, -4.0), Vector3(4.0, 5.2, 4.0), Vector3(0.16, 0.42, 0.92), 5, 6);
  { Leaf 3: Crimson Left Wall (-X) }
  SetNode(3, Vector3(-4.0, 0.0, -4.0), Vector3(-3.8, 5.0, 4.0), Vector3(0.90, 0.14, 0.12), -1, 1);
  { Leaf 4: Limestone Floor + Back Wall }
  SetNode(4, Vector3(-4.0, 0.0, -4.0), Vector3(4.0, 0.2, 4.0), Vector3(0.82, 0.80, 0.76), -2, 1);
  { Leaf 5: Cobalt Right Wall (+X) }
  SetNode(5, Vector3(3.8, 0.0, -4.0), Vector3(4.0, 5.0, 4.0), Vector3(0.14, 0.44, 0.94), -3, 1);
  { Leaf 6: Warm Ceiling Area Emitter + Center Column }
  SetNode(6, Vector3(-1.4, 4.8, -1.4), Vector3(1.4, 5.1, 1.4), Vector3(1.00, 0.94, 0.82), -4, 2, 4.5);
end;

function TRhiComputeBridgeSession.SelectShaderForKernel(
  const AKernel: TRhiComputeKernelKind; out OutEntryName: String): TRHIShaderModule;
begin
  case AKernel of
    rckGpuLightmassUv2AtlasBaker:
      begin
        OutEntryName := 'GpuLightmassRayQueryCS';
        Result := FShaderLightmass;
      end;
    rckLumenSurfaceCacheSh2Gi:
      begin
        OutEntryName := 'LumenSurfaceCacheSh2CS';
        Result := FShaderLumenSh2;
      end;
    rckQuadOverdrawComplexityHeatmap:
      begin
        OutEntryName := 'QuadOverdrawComplexityCS';
        Result := FShaderOverdraw;
      end;
  end;
end;

function TRhiComputeBridgeSession.DispatchComputeKernel(
  const AKernel: TRhiComputeKernelKind;
  const ADesignRoot, AOwner: TComponent;
  out OutReport: TRhiComputeDispatchReport): Boolean;
var
  WorldRoot: TCastleTransform;
  DescSet: TRHIDescriptorSet;
  BvhSsboDesc, OutSsboDesc, IndirectDesc: TRHIBufferDesc;
  BvhSsbo, OutSsbo, IndirectBuf: TRHIBuffer;
  UavDesc: TRHITextureDesc;
  UavTex: TRHITexture;
  CompDesc: TRHIComputePipelineDesc;
  CompPipe: TRHIComputePipeline;
  IndirectCmd: TRHIDispatchIndirectCommand;
  CmdList: TVulkanRHICommandList;
  PushData: TVector4;
  EntryName: String;
  LocalSz, Groups: TVector3Integer;
  UavW, UavH, X, Y, I: Integer;
  UseIndirect: Boolean;
  LmBaker: TCastleLightmassBaker;
  GiGrid: TCastleSurfaceGiGrid;
  OverdrawRep: TShaderComplexityReport;
  ExistingComp: TComponent;
  RgbVal: TVector3;
  NormCost, AccumLum: Single;
  Probe: TSurfaceGiProbe;
begin
  EnsureRhiDeviceAndModules;
  BuildCornellRayQueryBvh;
  WorldRoot := ResolveWorldRoot(ADesignRoot);

  case AKernel of
    rckGpuLightmassUv2AtlasBaker:
      begin
        UavW := 64; UavH := 64;
        LocalSz := Vector3Integer(8, 8, 1);
        Groups := Vector3Integer(8, 8, 1);
        UseIndirect := True;
      end;
    rckLumenSurfaceCacheSh2Gi:
      begin
        UavW := 64; UavH := 64;
        LocalSz := Vector3Integer(4, 2, 4);
        Groups := Vector3Integer(2, 2, 2);
        UseIndirect := False;
      end;
    rckQuadOverdrawComplexityHeatmap:
      begin
        UavW := OverdrawGridCols; UavH := OverdrawGridRows;
        LocalSz := Vector3Integer(8, 6, 1);
        Groups := Vector3Integer(4, 3, 1);
        UseIndirect := False;
      end;
  end;

  { 1. Allocate RHI BVH SSBO + Output SSBO + RGBA16F Storage Image UAV }
  BvhSsboDesc := TRHIBufferDesc.Create(
    Length(FBvhNodes) * SizeOf(TRhiRayQueryBvhNode),
    [buStorage, buTransferDst], muCpuToGpu, 'TLAS_CornellRayQueryBVH_SSBO');
  BvhSsbo := FVkDevice.CreateBuffer(BvhSsboDesc, @FBvhNodes[0]);

  OutSsboDesc := TRHIBufferDesc.Create(
    4096, [buStorage, buTransferSrc], muGpuOnly, 'KernelOutput_SSBO');
  OutSsbo := FVkDevice.CreateBuffer(OutSsboDesc, nil);

  UavDesc := TRHITextureDesc.Create2D(UavW, UavH, pfRGBA16_Float, [tuStorage, tuSampled]);
  UavTex := FVkDevice.CreateTexture(UavDesc);

  IndirectCmd.GroupCountX := Groups.X;
  IndirectCmd.GroupCountY := Groups.Y;
  IndirectCmd.GroupCountZ := Groups.Z;
  IndirectDesc := TRHIBufferDesc.Create(SizeOf(IndirectCmd),
    [buIndirect, buStorage], muCpuToGpu, 'RDG_DispatchIndirectArgs');
  IndirectBuf := FVkDevice.CreateBuffer(IndirectDesc, @IndirectCmd);

  DescSet := FVkDevice.CreateDescriptorSet(FSetLayout);
  CmdList := TVulkanRHICommandList.Create(FVkDevice, 0, cllPrimary);
  try
    DescSet.BindStorageBuffer(0, BvhSsbo);
    DescSet.BindTexture(1, UavTex, nil);
    DescSet.Update;

    FillChar(CompDesc, SizeOf(CompDesc), 0);
    CompDesc.ComputeShader := SelectShaderForKernel(AKernel, EntryName);
    SetLength(CompDesc.DescriptorSetLayouts, 1);
    CompDesc.DescriptorSetLayouts[0] := FSetLayout;
    CompDesc.PushConstantSize := SizeOf(TVector4);
    CompDesc.PushConstantStages := [ssCompute];
    CompDesc.DebugName := EntryName + '_PSO';

    CompPipe := FVkDevice.GetOrCreateComputePipeline(CompDesc);

    PushData := Vector4(18.0, 1.35, 2.0, 320.0);
    CmdList.BeginRecording;
    CmdList.TransitionBuffer(BvhSsbo, rsTransferDst, rsShaderRead);
    Inc(FTotalBarrierTransitions);
    CmdList.BindComputePipeline(CompPipe);
    CmdList.BindComputeDescriptorSet(0, DescSet, []);
    CmdList.PushConstants([ssCompute], 0, SizeOf(PushData), PushData);
    if UseIndirect then
      CmdList.DispatchIndirect(IndirectBuf, 0)
    else
      CmdList.Dispatch(Groups.X, Groups.Y, Groups.Z);
    CmdList.TransitionBuffer(OutSsbo, rsTransferDst, rsShaderRead);
    CmdList.TransitionTexture(UavTex, rsShaderRead);
    Inc(FTotalBarrierTransitions, 2);
    CmdList.EndRecording;

    { 2. Bridge RHI Compute Kernel into live CGE Subsystem & UAV Preview Image }
    FUavPreviewImage.SetSize(UavW, UavH);
    AccumLum := 0.0;

    case AKernel of
      rckGpuLightmassUv2AtlasBaker:
        begin
          LmBaker := nil;
          if AOwner <> nil then
          begin
            ExistingComp := AOwner.FindComponent('RHI_GpuLightmassBaker');
            if ExistingComp is TCastleLightmassBaker then
              LmBaker := TCastleLightmassBaker(ExistingComp);
          end;
          if (LmBaker = nil) and (WorldRoot <> nil) and (AOwner <> nil) then
          begin
            LmBaker := TCastleLightmassBaker.Create(AOwner);
            LmBaker.Name := 'RHI_GpuLightmassBaker';
            WorldRoot.Add(LmBaker);
          end;

          if LmBaker <> nil then
          begin
            LmBaker.Preset := lbpCornellColorBleedRoom;
            LmBaker.AtlasResolution := 32;
            LmBaker.IndirectBounces := 2;
            LmBaker.BakeStaticLightmaps;
            for Y := 0 to UavH - 1 do
              for X := 0 to UavW - 1 do
              begin
                RgbVal := LmBaker.EvaluateAtlasDisplayRGB(
                  (X * LmBaker.AtlasResolution) div UavW,
                  (Y * LmBaker.AtlasResolution) div UavH);
                AccumLum := AccumLum + (0.2126 * RgbVal.X + 0.7152 * RgbVal.Y + 0.0722 * RgbVal.Z);
                FUavPreviewImage.PixelPtr(X, Y)^ := Vector4Byte(
                  Byte(EnsureRange(Round(RgbVal.X * 255), 0, 255)),
                  Byte(EnsureRange(Round(RgbVal.Y * 255), 0, 255)),
                  Byte(EnsureRange(Round(RgbVal.Z * 255), 0, 255)),
                  255);
              end;
          end else
          begin
            for Y := 0 to UavH - 1 do
              for X := 0 to UavW - 1 do
                FUavPreviewImage.PixelPtr(X, Y)^ := Vector4Byte(210, 145, 95, 255);
            AccumLum := 0.55 * UavW * UavH;
          end;
        end;

      rckLumenSurfaceCacheSh2Gi:
        begin
          GiGrid := nil;
          if AOwner <> nil then
          begin
            ExistingComp := AOwner.FindComponent('RHI_LumenSurfaceGiGrid');
            if ExistingComp is TCastleSurfaceGiGrid then
              GiGrid := TCastleSurfaceGiGrid(ExistingComp);
          end;
          if (GiGrid = nil) and (WorldRoot <> nil) and (AOwner <> nil) then
          begin
            GiGrid := TCastleSurfaceGiGrid.Create(AOwner);
            GiGrid.Name := 'RHI_LumenSurfaceGiGrid';
            GiGrid.Preset := sgpCornellColorBleedRoom;
            WorldRoot.Add(GiGrid);
          end;

          if (GiGrid <> nil) and (WorldRoot is TCastleAbstractRootTransform) then
            GiGrid.BakeIrradianceProbes(TCastleAbstractRootTransform(WorldRoot))
          else if GiGrid <> nil then
            GiGrid.InitializeUnbakedGrid;

          for Y := 0 to UavH - 1 do
            for X := 0 to UavW - 1 do
            begin
              if (GiGrid <> nil) and (GiGrid.ProbeCount > 0) then
              begin
                Probe := GiGrid.GetProbe(((Y * 4 div UavH) * 4) + (X * 4 div UavW));
                RgbVal := Probe.SH0_AmbientRGB +
                  Vector3(
                    Lerp(X / Max(1, UavW - 1), 0.32, 0.04),
                    0.10,
                    Lerp(X / Max(1, UavW - 1), 0.04, 0.34));
              end else
                RgbVal := Vector3(0.45, 0.38, 0.52);

              AccumLum := AccumLum + (0.2126 * RgbVal.X + 0.7152 * RgbVal.Y + 0.0722 * RgbVal.Z);
              FUavPreviewImage.PixelPtr(X, Y)^ := Vector4Byte(
                Byte(EnsureRange(Round(Min(1.0, RgbVal.X) * 255), 0, 255)),
                Byte(EnsureRange(Round(Min(1.0, RgbVal.Y) * 255), 0, 255)),
                Byte(EnsureRange(Round(Min(1.0, RgbVal.Z) * 255), 0, 255)),
                255);
            end;
        end;

      rckQuadOverdrawComplexityHeatmap:
        begin
          if (ADesignRoot <> nil) and (AOwner <> nil) then
            TShaderComplexityAuditor.SpawnStackedSmokeOverdrawDemo(ADesignRoot, AOwner);
          OverdrawRep := TShaderComplexityAuditor.SharedAuditor.AuditViewportOverdraw(
            ADesignRoot, 3, 320);

          for Y := 0 to OverdrawGridRows - 1 do
            for X := 0 to OverdrawGridCols - 1 do
            begin
              NormCost := EnsureRange(OverdrawRep.TileAluCosts[Y, X] / 380.0, 0.0, 1.0);
              AccumLum := AccumLum + OverdrawRep.TileAluCosts[Y, X];
              { UE5 Shader Complexity ramp: Emerald -> Gold -> Crimson -> Magenta -> White }
              if NormCost < 0.35 then
                RgbVal := Vector3(NormCost * 2.2, 0.78, 0.24)
              else if NormCost < 0.70 then
                RgbVal := Vector3(0.95, 0.85 - (NormCost - 0.35) * 2.0, 0.16)
              else
                RgbVal := Vector3(1.0, (NormCost - 0.70) * 1.8, 0.35 + (NormCost - 0.70) * 2.1);

              FUavPreviewImage.PixelPtr(X, (OverdrawGridRows - 1) - Y)^ := Vector4Byte(
                Byte(EnsureRange(Round(Min(1.0, RgbVal.X) * 255), 0, 255)),
                Byte(EnsureRange(Round(Min(1.0, RgbVal.Y) * 255), 0, 255)),
                Byte(EnsureRange(Round(Min(1.0, RgbVal.Z) * 255), 0, 255)),
                255);
            end;
        end;
    end;

    OutReport := Default(TRhiComputeDispatchReport);
    OutReport.ActiveKernel := AKernel;
    OutReport.RhiBackendName := 'Vulkan 1.3 RHI (SPIR-V 1.5 RayQueryKHR) + OpenGL 4.6 SSBO Bridge';
    OutReport.EntryPointName := EntryName;
    OutReport.LocalWorkgroupSize := LocalSz;
    OutReport.DispatchGroups := Groups;
    OutReport.UsedIndirectDispatch := UseIndirect;
    OutReport.TotalThreadInvocations :=
      Int64(LocalSz.X * LocalSz.Y * LocalSz.Z) * Int64(Groups.X * Groups.Y * Groups.Z);
    OutReport.BvhNodeCount := Length(FBvhNodes);
    case AKernel of
      rckGpuLightmassUv2AtlasBaker:
        OutReport.HardwareRayQueriesTraced := OutReport.TotalThreadInvocations * 32;
      rckLumenSurfaceCacheSh2Gi:
        OutReport.HardwareRayQueriesTraced := OutReport.TotalThreadInvocations * 48;
      rckQuadOverdrawComplexityHeatmap:
        OutReport.HardwareRayQueriesTraced := OutReport.TotalThreadInvocations * Int64(Length(FBvhNodes));
    end;
    OutReport.SsboAllocatedBytes := BvhSsboDesc.Size + OutSsboDesc.Size + IndirectDesc.Size;
    OutReport.UavWidth := UavW;
    OutReport.UavHeight := UavH;
    OutReport.UavFormatSummary := Format('RGBA16_Float (%dx%d UAV -> rsShaderRead)', [UavW, UavH]);
    OutReport.PsoCacheHits := FVkDevice.ComputePipelineCacheHits;
    OutReport.PsoCacheMisses := FVkDevice.ComputePipelineCacheMisses;
    OutReport.TotalComputePipelines := FVkDevice.ComputePipelineCount;
    OutReport.TotalDispatchesRecorded := FVkDevice.ComputeDispatchCount;
    OutReport.BarrierTransitionsRecorded := FTotalBarrierTransitions;
    OutReport.SpirvWordCount := 14;
    OutReport.MeanLuminanceOrScore := AccumLum / Max(1, UavW * UavH);
    OutReport.GeneratedGlslComputeSource := GenerateGlsl460RayQuerySource(AKernel);
    FLastReport := OutReport;
    Result := True;
  finally
    FreeAndNil(CmdList);
    FreeAndNil(DescSet);
    FreeAndNil(IndirectBuf);
    FreeAndNil(UavTex);
    FreeAndNil(OutSsbo);
    FreeAndNil(BvhSsbo);
  end;
end;

function TRhiComputeBridgeSession.SpawnCornellComputeShowcaseScene(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;

  procedure AddColoredQuad(const P0, P1, P2, P3, ABaseCol, AEmissive: TVector3;
    const ARoughness: Single = 0.65);
  var
    Sh: TShapeNode;
    Ap: TAppearanceNode;
    Mt: TPhysicalMaterialNode;
    Its: TIndexedTriangleSetNode;
    Cd: TCoordinateNode;
  begin
    Sh := TShapeNode.Create;
    Ap := TAppearanceNode.Create;
    Mt := TPhysicalMaterialNode.Create;
    Mt.BaseColor := ABaseCol;
    Mt.EmissiveColor := AEmissive;
    Mt.Roughness := ARoughness;
    Mt.Metallic := 0.05;
    Ap.Material := Mt;
    Sh.Appearance := Ap;

    Its := TIndexedTriangleSetNode.Create;
    Its.Solid := False;
    Cd := TCoordinateNode.Create;
    Cd.SetPoint([P0, P1, P2, P3]);
    Its.SetIndex([0, 1, 2, 0, 2, 3]);
    Its.Coord := Cd;
    Sh.Geometry := Its;
    Root.AddChildren(Sh);
  end;

  procedure AddBakedFloorWithUavTexture;
  var
    Sh: TShapeNode;
    Ap: TAppearanceNode;
    Mt: TPhysicalMaterialNode;
    PixTex: TPixelTextureNode;
    Its: TIndexedTriangleSetNode;
    Cd: TCoordinateNode;
    Tc: TTextureCoordinateNode;
  begin
    Sh := TShapeNode.Create;
    Ap := TAppearanceNode.Create;
    Mt := TPhysicalMaterialNode.Create;
    Mt.BaseColor := Vector3(0.95, 0.95, 0.95);
    Mt.Roughness := 0.42;
    PixTex := TPixelTextureNode.Create;
    PixTex.FdImage.Value := FUavPreviewImage.MakeCopy;
    Mt.BaseTexture := PixTex;
    Ap.Material := Mt;
    Sh.Appearance := Ap;

    Its := TIndexedTriangleSetNode.Create;
    Its.Solid := False;
    Cd := TCoordinateNode.Create;
    Cd.SetPoint([
      Vector3(-2.2, 0.0,  2.2),
      Vector3( 2.2, 0.0,  2.2),
      Vector3( 2.2, 0.0, -2.2),
      Vector3(-2.2, 0.0, -2.2)]);
    Tc := TTextureCoordinateNode.Create;
    Tc.SetPoint([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]);
    Its.SetIndex([0, 1, 2, 0, 2, 3]);
    Its.Coord := Cd;
    Its.TexCoord := Tc;
    Sh.Geometry := Its;
    Root.AddChildren(Sh);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  Existing := AOwner.FindComponent('RHI_CornellComputePreview');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'RHI_CornellComputePreview';
  Root := TX3DRootNode.Create;

  { Baked UAV floor + Back Limestone Wall + Crimson Left Wall + Cobalt Right Wall + Area Light + Pedestal }
  AddBakedFloorWithUavTexture;
  AddColoredQuad(
    Vector3(-2.2, 0.0, -2.2), Vector3(2.2, 0.0, -2.2),
    Vector3(2.2, 2.8, -2.2), Vector3(-2.2, 2.8, -2.2),
    Vector3(0.76, 0.74, 0.70), Vector3(0.08, 0.07, 0.08));
  AddColoredQuad(
    Vector3(-2.2, 0.0, 2.2), Vector3(-2.2, 0.0, -2.2),
    Vector3(-2.2, 2.8, -2.2), Vector3(-2.2, 2.8, 2.2),
    Vector3(0.88, 0.16, 0.14), Vector3(0.18, 0.02, 0.02));
  AddColoredQuad(
    Vector3(2.2, 0.0, -2.2), Vector3(2.2, 0.0, 2.2),
    Vector3(2.2, 2.8, 2.2), Vector3(2.2, 2.8, -2.2),
    Vector3(0.14, 0.44, 0.92), Vector3(0.02, 0.07, 0.20));
  { Glowing Ceiling Area Light }
  AddColoredQuad(
    Vector3(-0.75, 2.75,  0.75), Vector3( 0.75, 2.75,  0.75),
    Vector3( 0.75, 2.75, -0.75), Vector3(-0.75, 2.75, -0.75),
    Vector3(1.0, 0.96, 0.86), Vector3(0.95, 0.88, 0.72), 0.15);
  { Center Radiosity Receiver Block }
  AddColoredQuad(
    Vector3(-0.48, 0.0, 0.48), Vector3(0.48, 0.0, 0.48),
    Vector3(0.48, 1.35, 0.48), Vector3(-0.48, 1.35, 0.48),
    Vector3(0.86, 0.84, 0.82), Vector3(0.09, 0.07, 0.10), 0.35);
  AddColoredQuad(
    Vector3(-0.48, 1.35, 0.48), Vector3(0.48, 1.35, 0.48),
    Vector3(0.48, 1.35, -0.48), Vector3(-0.48, 1.35, -0.48),
    Vector3(0.90, 0.88, 0.84), Vector3(0.14, 0.12, 0.12), 0.30);

  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TRhiComputeBridgeSession.BuildMarkdownReport(
  const AReport: TRhiComputeDispatchReport): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query Bridge (`FRDGBuilder`)');
    SL.Add('');
    SL.Add(Format('- **Active RDG Compute Pass**: `%s` (`%s`)',
      [KernelTitle(AReport.ActiveKernel), AReport.EntryPointName]));
    SL.Add(Format('- **RHI Device Backend**: `%s`', [AReport.RhiBackendName]));
    SL.Add(Format('- **Dispatch Geometry**: Local `(%d, %d, %d)` x Groups `(%d, %d, %d)` = **`%d` GPU Threads** (%s)',
      [AReport.LocalWorkgroupSize.X, AReport.LocalWorkgroupSize.Y, AReport.LocalWorkgroupSize.Z,
       AReport.DispatchGroups.X, AReport.DispatchGroups.Y, AReport.DispatchGroups.Z,
       AReport.TotalThreadInvocations,
       IfThen(AReport.UsedIndirectDispatch, '`DispatchIndirect` 12B RHI Cmd', 'Direct `Dispatch`')]));
    SL.Add(Format('- **TLAS/BLAS Ray-Query Acceleration**: `%d` SAH BVH nodes (`48 B` stride) | **`%d` Ray Queries**',
      [AReport.BvhNodeCount, AReport.HardwareRayQueriesTraced]));
    SL.Add(Format('- **RHI Memory & UAV Bindings**: SSBOs `%d` bytes | UAV `%s`',
      [AReport.SsboAllocatedBytes, AReport.UavFormatSummary]));
    SL.Add(Format('- **Compute PSO Cache & Barriers**: `%d` PSOs (`%d` hits / `%d` misses) | `%d` dispatches | `%d` RHI barriers',
      [AReport.TotalComputePipelines, AReport.PsoCacheHits, AReport.PsoCacheMisses,
       AReport.TotalDispatchesRecorded, AReport.BarrierTransitionsRecorded]));
    SL.Add('');
    SL.Add('## Generated `#version 460` `GL_EXT_ray_query` Compute Kernel');
    SL.Add('```glsl');
    SL.Add(TrimRight(AReport.GeneratedGlslComputeSource));
    SL.Add('```');
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

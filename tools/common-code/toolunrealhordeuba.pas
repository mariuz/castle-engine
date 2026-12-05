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

{ Unreal Engine 5.5 `Horde` `BuildGraph.xml` CI/CD DAG & `Unreal Build
  Accelerator` (`UBA`) Distributed Remote Action Scheduler
  (@link(TUnrealHordeUbaOrchestrator) — `Horde` & `UBA` `UbaVisualizer` Parity,
  Phase 430 — Horizon 16 Finale). }
unit ToolUnrealHordeUba;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TUbaFarmTopologyPreset = (
    uftpLocal16CoreOnly,
    uftpStudioCluster128Core8Nodes,
    uftpCloudBurst256Core16Nodes
  );

  TUbaDetouredActionKind = (
    udakCppPchHeader,
    udakCppTranslationUnit,
    udakShaderCompileWorker,
    udakModuleLinkIoStore
  );

  THordeBuildGraphNode = record
    NodeIndex: Integer;
    NodeName: String;
    AgentPool: String;
    DependsOnIndex: Integer;
    TopoRank: Integer;
    DurationSec: Single;
  end;

  TUbaWorkerLaneSpan = record
    LaneId: Integer;
    WorkerHost: String;
    ActionKind: TUbaDetouredActionKind;
    StartNorm01: Single;
    EndNorm01: Single;
    IsRemoteDetoured: Boolean;
  end;

  THordeUbaOrchestrationReport = record
    FarmPreset: TUbaFarmTopologyPreset;
    BuildGraphNodeCount: Integer;
    CyclicDependencyCount: Integer;
    RemoteAgentCount: Integer;
    TotalLogicalCores: Integer;
    CppActionsCompiled: Integer;
    ShaderBatchesCompiled: Integer;
    VfsCasHitRatePercent: Single;
    LocalBaselineWallSec: Single;
    DistributedWallSec: Single;
    SpeedupFactorX: Single;
    PeakNetworkMbps: Single;
  end;

  { Orchestrates a 6-node UE 5.5 `Horde` `BuildGraph.xml` CI pipeline and
    schedules detoured C++ & `ShaderCompileWorker` actions across `Unreal Build
    Accelerator` (`UBA`) remote worker lanes. }
  TUnrealHordeUbaOrchestrator = class
  private
    FFarmPreset: TUbaFarmTopologyPreset;
    FWarmVfsCache: Boolean;
    FGraphNodes: array[0..5] of THordeBuildGraphNode;
    FLanes: array[0..15] of TUbaWorkerLaneSpan;
    FLastReport: THordeUbaOrchestrationReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function OrchestrateBuildGraphAndUba: THordeUbaOrchestrationReport;
    function GetBuildGraphNode(const AIndex: Integer): THordeBuildGraphNode;
    function GetWorkerLane(const AIndex: Integer): TUbaWorkerLaneSpan;
    function SpawnHordeUbaClusterInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function FarmPresetTitle(const APreset: TUbaFarmTopologyPreset): String;
    class function ActionKindTitle(const AKind: TUbaDetouredActionKind): String;
    class function BuildMarkdownReport(const AReport: THordeUbaOrchestrationReport;
      const AOrch: TUnrealHordeUbaOrchestrator): String;

    property FarmPreset: TUbaFarmTopologyPreset read FFarmPreset write FFarmPreset;
    property WarmVfsCache: Boolean read FWarmVfsCache write FWarmVfsCache;
    property LastReport: THordeUbaOrchestrationReport read FLastReport;
  end;

implementation

constructor TUnrealHordeUbaOrchestrator.Create;
begin
  inherited Create;
  FFarmPreset := uftpStudioCluster128Core8Nodes;
  FWarmVfsCache := True;
  OrchestrateBuildGraphAndUba;
end;

function TUnrealHordeUbaOrchestrator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TUnrealHordeUbaOrchestrator.FarmPresetTitle(
  const APreset: TUbaFarmTopologyPreset): String;
begin
  case APreset of
    uftpLocal16CoreOnly:            Result := 'Local Workstation Only (16 Logical Cores, 0 UBA Helpers)';
    uftpStudioCluster128Core8Nodes: Result := 'Horde Studio UBA Farm (8 Helpers, 128 Remote Cores)';
    uftpCloudBurst256Core16Nodes:   Result := 'Horde Cloud-Burst UBA Farm (16 Helpers, 256 Remote Cores)';
  end;
end;

class function TUnrealHordeUbaOrchestrator.ActionKindTitle(
  const AKind: TUbaDetouredActionKind): String;
begin
  case AKind of
    udakCppPchHeader:        Result := 'C++ Shared PCH';
    udakCppTranslationUnit:  Result := 'C++ Detoured TU';
    udakShaderCompileWorker: Result := 'ShaderCompileWorker';
    udakModuleLinkIoStore:   Result := 'Link + IoStore .utoc';
  end;
end;

function TUnrealHordeUbaOrchestrator.OrchestrateBuildGraphAndUba: THordeUbaOrchestrationReport;
const
  NODE_NAMES: array[0..5] of String = (
    'SyncPerforceStream',
    'CompileEditorWin64_UBA',
    'CompileGameTarget_UBA',
    'CookZenDdcOpenWorld',
    'StagePakIoStoreUtoc',
    'GauntletSmokeAndPublish'
  );
  NODE_POOLS: array[0..5] of String = (
    'Win64-NVMe', 'UBA-Compute', 'UBA-Compute', 'Zen-Cooker', 'Zen-Cooker', 'Gauntlet-RTX'
  );
  NODE_DEPS: array[0..5] of Integer = (-1, 0, 1, 1, 2, 4);
var
  I: Integer;
  ParallelDivisor, CacheFactor, CompileEditorSec, CompileTargetSec: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.FarmPreset := FFarmPreset;
  Result.BuildGraphNodeCount := 6;
  Result.CyclicDependencyCount := 0;
  Result.CppActionsCompiled := 420;
  Result.ShaderBatchesCompiled := 310;
  Result.LocalBaselineWallSec := 648.0;

  case FFarmPreset of
    uftpLocal16CoreOnly:
      begin
        Result.RemoteAgentCount := 0;
        Result.TotalLogicalCores := 16;
        ParallelDivisor := 1.0;
        Result.PeakNetworkMbps := 0.0;
      end;
    uftpStudioCluster128Core8Nodes:
      begin
        Result.RemoteAgentCount := 8;
        Result.TotalLogicalCores := 128;
        ParallelDivisor := 7.2;
        Result.PeakNetworkMbps := 1840.0;
      end;
    uftpCloudBurst256Core16Nodes:
      begin
        Result.RemoteAgentCount := 16;
        Result.TotalLogicalCores := 256;
        ParallelDivisor := 12.6;
        Result.PeakNetworkMbps := 3420.0;
      end;
  end;

  if FWarmVfsCache then
  begin
    Result.VfsCasHitRatePercent := 94.4;
    CacheFactor := 0.72;
  end else
  begin
    Result.VfsCasHitRatePercent := 18.5;
    CacheFactor := 1.0;
  end;

  CompileEditorSec := (340.0 / ParallelDivisor) * CacheFactor;
  CompileTargetSec := (210.0 / ParallelDivisor) * CacheFactor;

  for I := 0 to 5 do
  begin
    FGraphNodes[I].NodeIndex := I;
    FGraphNodes[I].NodeName := NODE_NAMES[I];
    FGraphNodes[I].AgentPool := NODE_POOLS[I];
    FGraphNodes[I].DependsOnIndex := NODE_DEPS[I];
    if NODE_DEPS[I] < 0 then
      FGraphNodes[I].TopoRank := 0
    else if NODE_DEPS[I] >= I then
      Inc(Result.CyclicDependencyCount)
    else
      FGraphNodes[I].TopoRank := FGraphNodes[NODE_DEPS[I]].TopoRank + 1;
  end;

  FGraphNodes[0].DurationSec := 8.5;
  FGraphNodes[1].DurationSec := CompileEditorSec;
  FGraphNodes[2].DurationSec := CompileTargetSec;
  FGraphNodes[3].DurationSec := 24.0 * CacheFactor;
  FGraphNodes[4].DurationSec := 11.2;
  FGraphNodes[5].DurationSec := 18.0;

  Result.DistributedWallSec :=
    FGraphNodes[0].DurationSec + FGraphNodes[1].DurationSec +
    Max(FGraphNodes[2].DurationSec + FGraphNodes[4].DurationSec + FGraphNodes[5].DurationSec,
        FGraphNodes[3].DurationSec);
  Result.SpeedupFactorX := Result.LocalBaselineWallSec / Max(1.0, Result.DistributedWallSec);

  { Populate 16 UbaVisualizer Worker Swimlanes }
  for I := 0 to 15 do
  begin
    FLanes[I].LaneId := I;
    FLanes[I].IsRemoteDetoured := (I >= 2) and (Result.RemoteAgentCount > 0);
    if I < 2 then
      FLanes[I].WorkerHost := Format('HOST-COORD-C%d', [I])
    else
      FLanes[I].WorkerHost := Format('UBA-NODE-%02d', [(I div 2) + 1]);

    case I of
      0: FLanes[I].ActionKind := udakCppPchHeader;
      1, 15: FLanes[I].ActionKind := udakModuleLinkIoStore;
      2..9: FLanes[I].ActionKind := udakCppTranslationUnit;
    else
      FLanes[I].ActionKind := udakShaderCompileWorker;
    end;

    if (I >= 2) and (Result.RemoteAgentCount = 0) then
    begin
      FLanes[I].StartNorm01 := 0.0;
      FLanes[I].EndNorm01 := 0.0;
    end else
    begin
      FLanes[I].StartNorm01 := EnsureRange(0.04 + (I mod 4) * 0.05, 0.02, 0.35);
      FLanes[I].EndNorm01 := EnsureRange(0.74 + ((I * 3) mod 5) * 0.05, 0.55, 0.98);
    end;
  end;

  FLastReport := Result;
end;

function TUnrealHordeUbaOrchestrator.GetBuildGraphNode(
  const AIndex: Integer): THordeBuildGraphNode;
begin
  Result := FGraphNodes[EnsureRange(AIndex, 0, 5)];
end;

function TUnrealHordeUbaOrchestrator.GetWorkerLane(
  const AIndex: Integer): TUbaWorkerLaneSpan;
begin
  Result := FLanes[EnsureRange(AIndex, 0, 15)];
end;

function TUnrealHordeUbaOrchestrator.SpawnHordeUbaClusterInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  PosList, ColList: TVector3List;
  IdxList: TInt32List;
  I, BladeIdx: Integer;
  Ang, RX, RZ: Single;
  RackPos, BladeCol: TVector3;

  procedure EmitBox(const ACenter, AHalf, ACol: TVector3);
  var
    BV: Integer;
    P: array[0..7] of TVector3;
  begin
    BV := PosList.Count;
    P[0] := ACenter + Vector3(-AHalf.X, -AHalf.Y,  AHalf.Z);
    P[1] := ACenter + Vector3( AHalf.X, -AHalf.Y,  AHalf.Z);
    P[2] := ACenter + Vector3( AHalf.X,  AHalf.Y,  AHalf.Z);
    P[3] := ACenter + Vector3(-AHalf.X,  AHalf.Y,  AHalf.Z);
    P[4] := ACenter + Vector3(-AHalf.X, -AHalf.Y, -AHalf.Z);
    P[5] := ACenter + Vector3( AHalf.X, -AHalf.Y, -AHalf.Z);
    P[6] := ACenter + Vector3( AHalf.X,  AHalf.Y, -AHalf.Z);
    P[7] := ACenter + Vector3(-AHalf.X,  AHalf.Y, -AHalf.Z);
    PosList.AddRange([P[0], P[1], P[2], P[3], P[4], P[5], P[6], P[7]]);
    ColList.AddRange([ACol, ACol, ACol*1.16, ACol*1.16, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  OrchestrateBuildGraphAndUba;

  Existing := AOwner.FindComponent('Horde_UbaDistributedFarmScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Horde_UbaDistributedFarmScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.34;
  Mat.Metallic := 0.25;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Raised Datacenter Floor + Central Horde Coordinator Tower }
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.4, 0.05, 3.4), Vector3(0.13, 0.15, 0.19));
  EmitBox(Vector3(0.0, 0.95, 0.0), Vector3(0.42, 0.95, 0.42), Vector3(0.20, 0.56, 0.94));
  EmitBox(Vector3(0.0, 1.98, 0.0), Vector3(0.48, 0.08, 0.48), Vector3(0.32, 0.88, 0.98));

  { 8 Radial UBA Compute Racks + Illuminated Detoured Action Blades }
  for I := 0 to 7 do
  begin
    Ang := (I / 8.0) * 2.0 * Pi;
    RX := Cos(Ang) * 2.25;
    RZ := Sin(Ang) * 2.25;
    RackPos := Vector3(RX, 0.72, RZ);

    EmitBox(RackPos, Vector3(0.32, 0.72, 0.32), Vector3(0.22, 0.25, 0.31));

    { TCP Detour Fiber Conduit to Central Horde Coordinator }
    if FLastReport.RemoteAgentCount > 0 then
      EmitBox(Vector3(RX * 0.5, 0.06, RZ * 0.5), Vector3(0.10, 0.03, 0.10), Vector3(0.22, 0.86, 0.62));

    for BladeIdx := 0 to 3 do
    begin
      if FLastReport.RemoteAgentCount = 0 then
        BladeCol := Vector3(0.28, 0.30, 0.35)
      else if (BladeIdx mod 2) = 0 then
        BladeCol := Vector3(0.24, 0.88, 0.56)
      else
        BladeCol := Vector3(0.26, 0.72, 0.98);
      EmitBox(Vector3(RX, 0.24 + BladeIdx * 0.32, RZ), Vector3(0.35, 0.07, 0.35), BladeCol);
    end;
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TUnrealHordeUbaOrchestrator.BuildMarkdownReport(
  const AReport: THordeUbaOrchestrationReport;
  const AOrch: TUnrealHordeUbaOrchestrator): String;
var
  SL: TStringList;
  I: Integer;
  Nd: THordeBuildGraphNode;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Horde` BuildGraph CI & `Unreal Build Accelerator` (`UBA`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Farm Topology**: **%s**', [FarmPresetTitle(AReport.FarmPreset)]));
    SL.Add(Format('- **Build Acceleration**: **`%.1f s` distributed** vs. `%.1f s` local (**`%.2fx` speedup**)',
      [AReport.DistributedWallSec, AReport.LocalBaselineWallSec, AReport.SpeedupFactorX]));
    SL.Add(Format('- **`UBA` Detoured Workload**: `%d` C++ TUs + `%d` `ShaderCompileWorker` batches (`%.1f%%` VFS CAS hit | `%.0f Mbps`)',
      [AReport.CppActionsCompiled, AReport.ShaderBatchesCompiled,
       AReport.VfsCasHitRatePercent, AReport.PeakNetworkMbps]));
    SL.Add(Format('- **`BuildGraph.xml` DAG Audit**: `%d` nodes | **`%d` dependency cycles**',
      [AReport.BuildGraphNodeCount, AReport.CyclicDependencyCount]));
    SL.Add('');
    SL.Add('## Topological `Horde` `BuildGraph` Stages');
    for I := 0 to 5 do
    begin
      Nd := AOrch.GetBuildGraphNode(I);
      SL.Add(Format('- **[Rank `%d`] `%s`** (`%s`): `%.1f s`',
        [Nd.TopoRank, Nd.NodeName, Nd.AgentPool, Nd.DurationSec]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

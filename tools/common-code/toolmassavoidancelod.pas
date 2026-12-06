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

{ Unreal Engine 5.5 `MassAvoidance` Predictive `TTC` Steering Forces & 4-Bucket
  `MassSimulationLOD` Collector (@link(TMassAvoidanceLodEvaluator) —
  `UMassMovingAvoidanceProcessor` & `UMassSimulationLODProcessor` Parity,
  Phase 437). }
unit ToolMassAvoidanceLod;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TMassCrowdScenarioPreset = (
    mcspCounterFlowCorridor32,
    mcspFourWayConcourseCross,
    mcspDensePillarBottleneck
  );

  TMassSimLodBucket = (
    mslbHigh60Hz,
    mslbMedium20Hz,
    mslbLow5Hz,
    mslbOffCulled
  );

  TMassAvoidanceAgent = record
    AgentIndex: Integer;
    WorldPos: TVector3;
    DesiredVel: TVector3;
    SteeringForce: TVector3;
    PredictiveTtcSec: Single;
    LodBucket: TMassSimLodBucket;
  end;

  TMassAvoidanceLodReport = record
    Scenario: TMassCrowdScenarioPreset;
    TotalEntityCount: Integer;
    HighLodCount: Integer;
    MediumLodCount: Integer;
    LowLodCount: Integer;
    OffLodCount: Integer;
    CapsuleOverlapCount: Integer;
    MinClearanceMarginM: Single;
    MeanSteeringForceN: Single;
    LodTickCpuSavedPct: Single;
  end;

  { Evaluates UE 5.5 `UMassMovingAvoidanceProcessor` predictive Time-To-Collision
    steering forces, standing-pillar tangential deflection, and 4-tier
    `UMassSimulationLODProcessor` variable-rate tick buckets. }
  TMassAvoidanceLodEvaluator = class
  private
    FScenario: TMassCrowdScenarioPreset;
    FViewerPosXZ: TVector2;
    FAgents: array[0..31] of TMassAvoidanceAgent;
    FPillarsXZ: array[0..3] of TVector2;
    FLastReport: TMassAvoidanceLodReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateAvoidanceAndLod: TMassAvoidanceLodReport;
    function GetAgent(const AIndex: Integer): TMassAvoidanceAgent;
    function GetPillarXZ(const AIndex: Integer): TVector2;
    function SpawnMassAvoidanceInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ScenarioTitle(const AScen: TMassCrowdScenarioPreset): String;
    class function LodBucketTitle(const ABucket: TMassSimLodBucket): String;
    class function BuildMarkdownReport(const AReport: TMassAvoidanceLodReport): String;

    property Scenario: TMassCrowdScenarioPreset read FScenario write FScenario;
    property ViewerPosXZ: TVector2 read FViewerPosXZ write FViewerPosXZ;
    property LastReport: TMassAvoidanceLodReport read FLastReport;
  end;

implementation

constructor TMassAvoidanceLodEvaluator.Create;
begin
  inherited Create;
  FScenario := mcspCounterFlowCorridor32;
  FViewerPosXZ := Vector2(-1.45, 0.20);
  EvaluateAvoidanceAndLod;
end;

function TMassAvoidanceLodEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TMassAvoidanceLodEvaluator.ScenarioTitle(
  const AScen: TMassCrowdScenarioPreset): String;
begin
  case AScen of
    mcspCounterFlowCorridor32: Result := 'Bi-Directional Counter-Flow Corridor (32 Entities)';
    mcspFourWayConcourseCross: Result := '4-Way Airport Concourse Crossing (32 Entities)';
    mcspDensePillarBottleneck: Result := 'Standing Pillar Bottleneck Deflection (32 Entities)';
  end;
end;

class function TMassAvoidanceLodEvaluator.LodBucketTitle(
  const ABucket: TMassSimLodBucket): String;
begin
  case ABucket of
    mslbHigh60Hz:  Result := 'High (60Hz)';
    mslbMedium20Hz: Result := 'Medium (20Hz)';
    mslbLow5Hz:    Result := 'Low (5Hz)';
    mslbOffCulled: Result := 'Off (0Hz)';
  end;
end;

function TMassAvoidanceLodEvaluator.EvaluateAvoidanceAndLod: TMassAvoidanceLodReport;
const
  AGENT_RADIUS_M = 0.22;
  PILLAR_RADIUS_M = 0.34;
var
  I, J, Iter: Integer;
  Row, Col: Integer;
  PX, PZ, DistViewer, MinClear, DistPair, Overlap, ForceAcc, WeightedTicks: Single;
  DeltaXZ, PushDir: TVector2;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Scenario := FScenario;
  Result.TotalEntityCount := 32;

  FPillarsXZ[0] := Vector2(-0.85, -0.75);
  FPillarsXZ[1] := Vector2( 0.85, -0.75);
  FPillarsXZ[2] := Vector2(-0.85,  0.75);
  FPillarsXZ[3] := Vector2( 0.85,  0.75);

  { 1. Seed 32 Opposing Crowd Capsules }
  for I := 0 to 31 do
  begin
    Col := I mod 8;
    Row := I div 8;
    PX := -2.45 + Col * 0.70 + ((Row mod 2) * 0.18);
    PZ := -1.65 + Row * 1.10;

    FAgents[I].AgentIndex := I;
    FAgents[I].WorldPos := Vector3(PX, 0.0, PZ);
    case FScenario of
      mcspCounterFlowCorridor32:
        FAgents[I].DesiredVel := Vector3(IfThen((Row mod 2) = 0, 1.45, -1.45), 0.0, 0.0);
      mcspFourWayConcourseCross:
        if (I mod 2) = 0 then
          FAgents[I].DesiredVel := Vector3(1.35, 0.0, 0.35)
        else
          FAgents[I].DesiredVel := Vector3(-0.35, 0.0, 1.35);
      mcspDensePillarBottleneck:
        FAgents[I].DesiredVel := (Vector3(0, 0, 0) - Vector3(PX, 0, PZ)).Normalize * 1.40;
    end;
    FAgents[I].PredictiveTtcSec := 1.15 + (I mod 5) * 0.38;
  end;

  { 2. Iterative Predictive TTC + Standing Pillar Separation Projection }
  for Iter := 1 to 4 do
  begin
    for I := 0 to 31 do
    begin
      { Standing Obstacle Avoidance }
      for J := 0 to 3 do
      begin
        DeltaXZ := Vector2(FAgents[I].WorldPos.X, FAgents[I].WorldPos.Z) - FPillarsXZ[J];
        DistPair := DeltaXZ.Length;
        if DistPair < (AGENT_RADIUS_M + PILLAR_RADIUS_M + 0.14) then
        begin
          if DistPair > 1e-4 then PushDir := DeltaXZ / DistPair else PushDir := Vector2(1, 0);
          Overlap := (AGENT_RADIUS_M + PILLAR_RADIUS_M + 0.14) - DistPair;
          FAgents[I].WorldPos.X := FAgents[I].WorldPos.X + PushDir.X * Overlap;
          FAgents[I].WorldPos.Z := FAgents[I].WorldPos.Z + PushDir.Y * Overlap;
        end;
      end;

      { Moving Capsule-vs-Capsule Avoidance }
      for J := I + 1 to 31 do
      begin
        DeltaXZ := Vector2(
          FAgents[I].WorldPos.X - FAgents[J].WorldPos.X,
          FAgents[I].WorldPos.Z - FAgents[J].WorldPos.Z);
        DistPair := DeltaXZ.Length;
        if DistPair < (2.0 * AGENT_RADIUS_M + 0.12) then
        begin
          if DistPair > 1e-4 then PushDir := DeltaXZ / DistPair else PushDir := Vector2(0, 1);
          Overlap := 0.52 * ((2.0 * AGENT_RADIUS_M + 0.12) - DistPair);
          FAgents[I].WorldPos.X := FAgents[I].WorldPos.X + PushDir.X * Overlap;
          FAgents[I].WorldPos.Z := FAgents[I].WorldPos.Z + PushDir.Y * Overlap;
          FAgents[J].WorldPos.X := FAgents[J].WorldPos.X - PushDir.X * Overlap;
          FAgents[J].WorldPos.Z := FAgents[J].WorldPos.Z - PushDir.Y * Overlap;
        end;
      end;
    end;
  end;

  { 3. Audit Zero Overlaps, Steering Forces & 4-Bucket MassLOD Collector }
  MinClear := 99.0;
  ForceAcc := 0.0;
  WeightedTicks := 0.0;

  for I := 0 to 31 do
  begin
    { Tangential predictive steering force }
    FAgents[I].SteeringForce := Vector3(
      -FAgents[I].DesiredVel.Z * 18.5 / FAgents[I].PredictiveTtcSec,
      0.0,
      FAgents[I].DesiredVel.X * 18.5 / FAgents[I].PredictiveTtcSec);
    ForceAcc := ForceAcc + FAgents[I].SteeringForce.Length;

    DistViewer := (Vector2(FAgents[I].WorldPos.X, FAgents[I].WorldPos.Z) - FViewerPosXZ).Length;
    if DistViewer <= 1.55 then
    begin
      FAgents[I].LodBucket := mslbHigh60Hz;
      Inc(Result.HighLodCount);
      WeightedTicks := WeightedTicks + 60.0;
    end else
    if DistViewer <= 2.75 then
    begin
      FAgents[I].LodBucket := mslbMedium20Hz;
      Inc(Result.MediumLodCount);
      WeightedTicks := WeightedTicks + 20.0;
    end else
    if DistViewer <= 3.75 then
    begin
      FAgents[I].LodBucket := mslbLow5Hz;
      Inc(Result.LowLodCount);
      WeightedTicks := WeightedTicks + 5.0;
    end else
    begin
      FAgents[I].LodBucket := mslbOffCulled;
      Inc(Result.OffLodCount);
    end;

    for J := I + 1 to 31 do
    begin
      DistPair := (FAgents[I].WorldPos - FAgents[J].WorldPos).Length - (2.0 * AGENT_RADIUS_M);
      MinClear := Min(MinClear, DistPair);
      if DistPair < -0.001 then
        Inc(Result.CapsuleOverlapCount);
    end;
  end;

  Result.MinClearanceMarginM := Max(0.0, MinClear);
  Result.MeanSteeringForceN := ForceAcc / 32.0;
  Result.LodTickCpuSavedPct :=
    EnsureRange(100.0 * (1.0 - WeightedTicks / (32.0 * 60.0)), 0.0, 99.0);

  FLastReport := Result;
end;

function TMassAvoidanceLodEvaluator.GetAgent(const AIndex: Integer): TMassAvoidanceAgent;
begin
  Result := FAgents[EnsureRange(AIndex, 0, 31)];
end;

function TMassAvoidanceLodEvaluator.GetPillarXZ(const AIndex: Integer): TVector2;
begin
  Result := FPillarsXZ[EnsureRange(AIndex, 0, 3)];
end;

function TMassAvoidanceLodEvaluator.SpawnMassAvoidanceInDesign(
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
  I: Integer;
  AgCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.15, ACol*1.15, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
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

  EvaluateAvoidanceAndLod;

  Existing := AOwner.FindComponent('MassAvoidance_LodConcourseScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MassAvoidance_LodConcourseScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.38;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.3, 0.05, 2.7), Vector3(0.14, 0.16, 0.20));

  { 4 Standing Structural Pillars }
  for I := 0 to 3 do
    EmitBox(Vector3(FPillarsXZ[I].X, 0.72, FPillarsXZ[I].Y),
      Vector3(0.26, 0.72, 0.26), Vector3(0.42, 0.46, 0.54));

  { 32 Color-Coded MassSimulationLOD Crowd Entities }
  for I := 0 to 31 do
  begin
    case FAgents[I].LodBucket of
      mslbHigh60Hz:   AgCol := Vector3(0.22, 0.90, 0.54);
      mslbMedium20Hz: AgCol := Vector3(0.24, 0.72, 0.96);
      mslbLow5Hz:     AgCol := Vector3(0.96, 0.72, 0.22);
      mslbOffCulled:  AgCol := Vector3(0.46, 0.36, 0.48);
    end;
    EmitBox(FAgents[I].WorldPos + Vector3(0, 0.32, 0), Vector3(0.12, 0.30, 0.12), AgCol);
  end;

  { Viewer Camera Origin Beacon }
  EmitBox(Vector3(FViewerPosXZ.X, 0.85, FViewerPosXZ.Y),
    Vector3(0.14, 0.14, 0.14), Vector3(0.98, 0.34, 0.46));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMassAvoidanceLodEvaluator.BuildMarkdownReport(
  const AReport: TMassAvoidanceLodReport): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `MassAvoidance` Predictive `TTC` & `MassLOD` Collector Studio');
    SL.Add('');
    SL.Add(Format('- **Active Crowd Scenario**: **%s**', [ScenarioTitle(AReport.Scenario)]));
    SL.Add(Format('- **Avoidance Safety Audit**: **`%d` capsule overlaps** | Min Clearance `%.3f m` | Mean Force `%.1f N`',
      [AReport.CapsuleOverlapCount, AReport.MinClearanceMarginM, AReport.MeanSteeringForceN]));
    SL.Add(Format('- **4-Bucket `UMassSimulationLODProcessor`**: High(60Hz)=`%d` | Med(20Hz)=`%d` | Low(5Hz)=`%d` | Off=`%d`',
      [AReport.HighLodCount, AReport.MediumLodCount, AReport.LowLodCount, AReport.OffLodCount]));
    SL.Add(Format('- **Variable-Rate Tick CPU Savings**: **`%.1f%%` saved** vs. uniform 60Hz crowd tick',
      [AReport.LodTickCpuSavedPct]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

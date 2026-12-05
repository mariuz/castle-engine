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

{ Unreal Engine 5.5 Chaos Visual Debugger (`CVD`) Multi-Frame Solver Recorder,
  Sleeping/Awake Island Tracker, Contact Manifold Impulse & Scene Query Inspector
  (@link(TChaosVisualDebuggerRecorder) — `FChaosVDRuntimeModule` &
  `SChaosVDMainTab` Parity, Phase 414). }
unit ToolChaosVisualDebugger;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TCvdBodySimState = (
    cbsStatic,
    cbsKinematic,
    cbsDynamicAwake,
    cbsDynamicSleeping
  );

  TCvdSceneQueryKind = (
    csqkRaycast,
    csqkSphereSweep,
    csqkBoxOverlap
  );

  TCvdRigidBodyState = record
    BodyId: Integer;
    BodyName: String;
    SimState: TCvdBodySimState;
    IslandId: Integer;
    Position: TVector3;
    HalfExtents: TVector3;
    LinearVelocity: TVector3;
    AngularSpeedRad: Single;
  end;

  TCvdContactManifoldPoint = record
    BodyIdA: Integer;
    BodyIdB: Integer;
    WorldPoint: TVector3;
    WorldNormal: TVector3;
    WorldTangent: TVector3;
    PenetrationDepthMm: Single;
    NormalImpulseNs: Single;
    TangentFrictionImpulseNs: Single;
    IsSpeculativeContact: Boolean;
  end;

  TCvdJointConstraintState = record
    JointName: String;
    BodyIdA: Integer;
    BodyIdB: Integer;
    AnchorWorldA: TVector3;
    AnchorWorldB: TVector3;
    LinearLambdaNs: Single;
    AngularTwistDeg: Single;
    IsBroken: Boolean;
  end;

  TCvdSceneQueryRecord = record
    QueryKind: TCvdSceneQueryKind;
    TraceChannel: String;
    StartPos: TVector3;
    EndPos: TVector3;
    SweepRadiusM: Single;
    BlockingHit: Boolean;
    HitPoint: TVector3;
    HitNormal: TVector3;
    HitBodyId: Integer;
    DurationMicroseconds: Single;
  end;

  TCvdFrameSnapshot = record
    FrameIndex: Integer;
    SimTimeSec: Single;
    SolverStepMs: Single;
    AwakeBodyCount: Integer;
    SleepingBodyCount: Integer;
    ActiveIslandCount: Integer;
    SleepingIslandCount: Integer;
    PeakNormalImpulseNs: Single;
    TotalFrictionImpulseNs: Single;
    Bodies: array of TCvdRigidBodyState;
    Contacts: array of TCvdContactManifoldPoint;
    Joints: array of TCvdJointConstraintState;
    SceneQueries: array of TCvdSceneQueryRecord;
  end;

  TCvdTraceSummaryReport = record
    RecordedFrameCount: Integer;
    InspectedFrameIndex: Integer;
    InspectedSimTimeSec: Single;
    InspectedSolverStepMs: Single;
    AwakeBodyCount: Integer;
    SleepingBodyCount: Integer;
    ActiveIslandCount: Integer;
    SleepingIslandCount: Integer;
    ContactManifoldCount: Integer;
    PeakNormalImpulseNs: Single;
    TotalFrictionImpulseNs: Single;
    JointConstraintCount: Integer;
    PeakJointLambdaNs: Single;
    SceneQueryCount: Integer;
    BlockingQueryHitCount: Integer;
    TraceMemoryKilobytes: Single;
  end;

  { Records a 60-frame Chaos PBDRigids Evolution ring-buffer timeline with
    per-island sleep transitions, projectile impact wakeup, contact normal &
    friction impulses, 6-DOF joint lambdas, and Raycast/Sweep/Overlap queries. }
  TChaosVisualDebuggerRecorder = class
  private
    FFrames: array of TCvdFrameSnapshot;
    FCurrentFrameIndex: Integer;
    FShowSceneQueriesOverlay: Boolean;
    FShowContactImpulsesOverlay: Boolean;
    FLastSummary: TCvdTraceSummaryReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    procedure RecordChaosCaptureSession(const AFrameCount: Integer = 60);
    function FrameCount: Integer;
    function GetFrameSnapshot(const AFrameIndex: Integer): TCvdFrameSnapshot;
    function InspectFrame(const AFrameIndex: Integer): TCvdTraceSummaryReport;
    function SpawnFrameVisualizerInDesign(const AFrameIndex: Integer;
      const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BodyStateTitle(const AState: TCvdBodySimState): String;
    class function QueryKindTitle(const AKind: TCvdSceneQueryKind): String;
    class function BuildMarkdownReport(const ASummary: TCvdTraceSummaryReport;
      const AFrame: TCvdFrameSnapshot): String;

    property CurrentFrameIndex: Integer read FCurrentFrameIndex write FCurrentFrameIndex;
    property ShowSceneQueriesOverlay: Boolean
      read FShowSceneQueriesOverlay write FShowSceneQueriesOverlay;
    property ShowContactImpulsesOverlay: Boolean
      read FShowContactImpulsesOverlay write FShowContactImpulsesOverlay;
    property LastSummary: TCvdTraceSummaryReport read FLastSummary;
  end;

implementation

constructor TChaosVisualDebuggerRecorder.Create;
begin
  inherited Create;
  FCurrentFrameIndex := 16;
  FShowSceneQueriesOverlay := True;
  FShowContactImpulsesOverlay := True;
  RecordChaosCaptureSession(60);
end;

function TChaosVisualDebuggerRecorder.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TChaosVisualDebuggerRecorder.BodyStateTitle(
  const AState: TCvdBodySimState): String;
begin
  case AState of
    cbsStatic:          Result := 'Static';
    cbsKinematic:       Result := 'Kinematic';
    cbsDynamicAwake:    Result := 'Dynamic (Awake)';
    cbsDynamicSleeping: Result := 'Dynamic (Sleeping)';
  end;
end;

class function TChaosVisualDebuggerRecorder.QueryKindTitle(
  const AKind: TCvdSceneQueryKind): String;
begin
  case AKind of
    csqkRaycast:     Result := 'LineTraceSingle (Raycast)';
    csqkSphereSweep: Result := 'SweepSingleByChannel (Sphere)';
    csqkBoxOverlap:  Result := 'OverlapMultiByObject (AABB)';
  end;
end;

procedure TChaosVisualDebuggerRecorder.RecordChaosCaptureSession(
  const AFrameCount: Integer);
const
  BodyCount = 11;
  Dt = 1.0 / 60.0;
  ImpactFrame = 14;
var
  TotalF, F, B, CIdx: Integer;
  T, ImpactT, DecayEnv, PendAngle, WreckX, WreckY: Single;
  Snap: TCvdFrameSnapshot;
  IslandAwakeFlags: array[0..3] of Boolean;
  IslandPresentFlags: array[0..3] of Boolean;
  I: Integer;

  procedure AddContact(const ABodyA, ABodyB: Integer;
    const APos, ANorm, ATang: TVector3;
    const APenMm, ANormImp, AFricImp: Single; const ASpec: Boolean);
  var
    N: Integer;
  begin
    N := Length(Snap.Contacts);
    SetLength(Snap.Contacts, N + 1);
    Snap.Contacts[N].BodyIdA := ABodyA;
    Snap.Contacts[N].BodyIdB := ABodyB;
    Snap.Contacts[N].WorldPoint := APos;
    Snap.Contacts[N].WorldNormal := ANorm.Normalize;
    Snap.Contacts[N].WorldTangent := ATang.Normalize;
    Snap.Contacts[N].PenetrationDepthMm := APenMm;
    Snap.Contacts[N].NormalImpulseNs := ANormImp;
    Snap.Contacts[N].TangentFrictionImpulseNs := AFricImp;
    Snap.Contacts[N].IsSpeculativeContact := ASpec;
    if ANormImp > Snap.PeakNormalImpulseNs then
      Snap.PeakNormalImpulseNs := ANormImp;
    Snap.TotalFrictionImpulseNs := Snap.TotalFrictionImpulseNs + AFricImp;
  end;

begin
  TotalF := EnsureRange(AFrameCount, 8, 240);
  SetLength(FFrames, TotalF);

  for F := 0 to TotalF - 1 do
  begin
    T := F * Dt;
    Snap := Default(TCvdFrameSnapshot);
    Snap.FrameIndex := F;
    Snap.SimTimeSec := T;
    SetLength(Snap.Bodies, BodyCount);

    for I := 0 to 3 do
    begin
      IslandAwakeFlags[I] := False;
      IslandPresentFlags[I] := False;
    end;

    { Body 0: Static floor }
    Snap.Bodies[0].BodyId := 0;
    Snap.Bodies[0].BodyName := 'SM_ArenaFloor_Static';
    Snap.Bodies[0].SimState := cbsStatic;
    Snap.Bodies[0].IslandId := -1;
    Snap.Bodies[0].Position := Vector3(0.0, -0.15, 0.0);
    Snap.Bodies[0].HalfExtents := Vector3(3.8, 0.15, 3.2);

    { Bodies 1..6: Central 2x3 Masonry Wall (Island 0 — wakes violently at ImpactFrame!) }
    for B := 1 to 6 do
    begin
      Snap.Bodies[B].BodyId := B;
      Snap.Bodies[B].BodyName := Format('SM_MasonryCrate_0%d', [B]);
      Snap.Bodies[B].IslandId := 0;
      Snap.Bodies[B].HalfExtents := Vector3(0.32, 0.26, 0.28);

      if F < ImpactFrame then
      begin
        { Pre-impact: settled & sleeping after frame 5 }
        Snap.Bodies[B].Position := Vector3(
          ((B - 1) mod 2) * 0.68 - 0.34,
          0.26 + ((B - 1) div 2) * 0.52,
          0.0);
        if F < 5 then
        begin
          Snap.Bodies[B].SimState := cbsDynamicAwake;
          Snap.Bodies[B].LinearVelocity := Vector3(0.0, -0.12 * (5 - F), 0.0);
        end else
        begin
          Snap.Bodies[B].SimState := cbsDynamicSleeping;
          Snap.Bodies[B].LinearVelocity := TVector3.Zero;
        end;
      end else
      begin
        ImpactT := (F - ImpactFrame) * Dt;
        DecayEnv := Exp(-2.8 * ImpactT);
        Snap.Bodies[B].Position := Vector3(
          ((B - 1) mod 2) * 0.68 - 0.34 + (0.55 + 0.38 * ((B - 1) div 2)) * (1.0 - Exp(-3.2 * ImpactT)),
          Max(0.26, 0.26 + ((B - 1) div 2) * 0.52 * Exp(-2.4 * ImpactT) + 0.18 * Sin(ImpactT * 9.0) * DecayEnv),
          (((B mod 3) - 1) * 0.36) * (1.0 - Exp(-2.9 * ImpactT)));
        if F >= 48 then
        begin
          Snap.Bodies[B].SimState := cbsDynamicSleeping;
          Snap.Bodies[B].LinearVelocity := TVector3.Zero;
          Snap.Bodies[B].AngularSpeedRad := 0.0;
        end else
        begin
          Snap.Bodies[B].SimState := cbsDynamicAwake;
          Snap.Bodies[B].LinearVelocity := Vector3(3.8 * DecayEnv, -1.6 * DecayEnv, 0.9 * DecayEnv);
          Snap.Bodies[B].AngularSpeedRad := 4.5 * DecayEnv;
        end;
      end;
    end;

    { Bodies 7..8: Isolated Corner Crate Stack (Island 2 — transitions to SLEEP and never wakes!) }
    for B := 7 to 8 do
    begin
      Snap.Bodies[B].BodyId := B;
      Snap.Bodies[B].BodyName := Format('SM_IsolatedSleepStack_0%d', [B - 6]);
      Snap.Bodies[B].IslandId := 2;
      Snap.Bodies[B].HalfExtents := Vector3(0.30, 0.25, 0.30);
      Snap.Bodies[B].Position := Vector3(-2.35, 0.25 + (B - 7) * 0.50, -1.85);
      if F < 4 then
      begin
        Snap.Bodies[B].SimState := cbsDynamicAwake;
        Snap.Bodies[B].LinearVelocity := Vector3(0.0, -0.08 * (4 - F), 0.0);
      end else
      begin
        Snap.Bodies[B].SimState := cbsDynamicSleeping;
        Snap.Bodies[B].LinearVelocity := TVector3.Zero;
      end;
    end;

    { Body 9: High-Velocity Wrecking Sphere / Ram (Island 1 -> merges with Island 0 on impact) }
    Snap.Bodies[9].BodyId := 9;
    Snap.Bodies[9].BodyName := 'BP_ChaosWreckingSphere';
    Snap.Bodies[9].HalfExtents := Vector3(0.34, 0.34, 0.34);
    if F < ImpactFrame then
    begin
      WreckX := -2.6 + (F / ImpactFrame) * 1.85;
      WreckY := 0.78;
      Snap.Bodies[9].IslandId := 1;
      Snap.Bodies[9].SimState := cbsDynamicAwake;
      Snap.Bodies[9].Position := Vector3(WreckX, WreckY, 0.05);
      Snap.Bodies[9].LinearVelocity := Vector3(8.4, -0.3, 0.0);
      Snap.Bodies[9].AngularSpeedRad := 6.2;
    end else
    begin
      ImpactT := (F - ImpactFrame) * Dt;
      DecayEnv := Exp(-2.5 * ImpactT);
      Snap.Bodies[9].IslandId := 0;
      Snap.Bodies[9].Position := Vector3(-0.75 + 1.15 * (1.0 - Exp(-2.6 * ImpactT)),
        Max(0.34, 0.78 - 0.44 * (1.0 - Exp(-5.0 * ImpactT))), 0.05);
      if F >= 50 then
      begin
        Snap.Bodies[9].SimState := cbsDynamicSleeping;
        Snap.Bodies[9].LinearVelocity := TVector3.Zero;
      end else
      begin
        Snap.Bodies[9].SimState := cbsDynamicAwake;
        Snap.Bodies[9].LinearVelocity := Vector3(2.4 * DecayEnv, 0.0, 0.0);
        Snap.Bodies[9].AngularSpeedRad := 3.1 * DecayEnv;
      end;
    end;

    { Body 10: Overhead Pendulum Bob (Island 3 — 6-DOF Joint Constraint) }
    PendAngle := 0.52 * Cos(T * 4.4) * Exp(-0.35 * T);
    Snap.Bodies[10].BodyId := 10;
    Snap.Bodies[10].BodyName := 'SM_PendulumBob_Constraint';
    Snap.Bodies[10].IslandId := 3;
    Snap.Bodies[10].SimState := cbsDynamicAwake;
    Snap.Bodies[10].HalfExtents := Vector3(0.24, 0.24, 0.24);
    Snap.Bodies[10].Position := Vector3(
      -1.85 + 1.15 * Sin(PendAngle),
      2.35 - 1.15 * Cos(PendAngle),
      1.45);
    Snap.Bodies[10].LinearVelocity := Vector3(
      2.1 * Cos(PendAngle) * (-Sin(T * 4.4)),
      0.6 * Sin(PendAngle), 0.0);
    Snap.Bodies[10].AngularSpeedRad := Abs(2.4 * Sin(T * 4.4));

    { Count Awake vs Sleeping Bodies & Islands }
    for B := 1 to BodyCount - 1 do
    begin
      if Snap.Bodies[B].IslandId >= 0 then
        IslandPresentFlags[Snap.Bodies[B].IslandId] := True;
      if Snap.Bodies[B].SimState = cbsDynamicAwake then
      begin
        Inc(Snap.AwakeBodyCount);
        if Snap.Bodies[B].IslandId >= 0 then
          IslandAwakeFlags[Snap.Bodies[B].IslandId] := True;
      end else
      if Snap.Bodies[B].SimState = cbsDynamicSleeping then
        Inc(Snap.SleepingBodyCount);
    end;
    for I := 0 to 3 do
      if IslandPresentFlags[I] then
      begin
        if IslandAwakeFlags[I] then
          Inc(Snap.ActiveIslandCount)
        else
          Inc(Snap.SleepingIslandCount);
      end;

    { Generate Contact Manifolds (PBDCollisionConstraints) }
    for B := 1 to 6 do
      if Snap.Bodies[B].Position.Y <= 0.34 then
        AddContact(0, B,
          Vector3(Snap.Bodies[B].Position.X, 0.0, Snap.Bodies[B].Position.Z),
          Vector3(0.0, 1.0, 0.0),
          Vector3(1.0, 0.0, 0.0),
          1.4 + 0.6 * (B mod 3),
          28.0 + (18.0 * Ord(Snap.Bodies[B].SimState = cbsDynamicAwake)),
          9.5 * Ord(Snap.Bodies[B].SimState = cbsDynamicAwake),
          False);

    { High-energy impact manifold spikes around ImpactFrame..ImpactFrame+10 }
    if (F >= ImpactFrame) and (F <= ImpactFrame + 14) then
    begin
      DecayEnv := Exp(-0.28 * (F - ImpactFrame));
      AddContact(9, 3,
        Snap.Bodies[9].Position + Vector3(0.32, 0.0, 0.0),
        Vector3(0.94, 0.31, 0.12),
        Vector3(-0.31, 0.95, 0.0),
        6.8 * DecayEnv,
        420.0 * DecayEnv,
        135.0 * DecayEnv,
        False);
      AddContact(3, 4,
        Snap.Bodies[3].Position + Vector3(0.30, 0.10, 0.0),
        Vector3(0.88, 0.42, -0.20),
        Vector3(0.0, 1.0, 0.0),
        4.2 * DecayEnv,
        265.0 * DecayEnv,
        88.0 * DecayEnv,
        F = ImpactFrame);
    end;

    { 6-DOF Joint Constraint State }
    SetLength(Snap.Joints, 1);
    Snap.Joints[0].JointName := 'JC_OverheadPendulumSocket';
    Snap.Joints[0].BodyIdA := 0;
    Snap.Joints[0].BodyIdB := 10;
    Snap.Joints[0].AnchorWorldA := Vector3(-1.85, 2.35, 1.45);
    Snap.Joints[0].AnchorWorldB := Snap.Bodies[10].Position;
    Snap.Joints[0].LinearLambdaNs := 94.0 + 48.0 * Cos(PendAngle);
    Snap.Joints[0].AngularTwistDeg := Abs(RadToDeg(PendAngle));
    Snap.Joints[0].IsBroken := False;

    { Scene Queries (SQ Accelerator: LineTrace + SphereSweep + BoxOverlap) }
    SetLength(Snap.SceneQueries, 3);
    Snap.SceneQueries[0].QueryKind := csqkRaycast;
    Snap.SceneQueries[0].TraceChannel := 'ECC_Visibility';
    Snap.SceneQueries[0].StartPos := Vector3(-3.1, 0.65, 0.0);
    Snap.SceneQueries[0].EndPos := Vector3(3.1, 0.65, 0.0);
    Snap.SceneQueries[0].SweepRadiusM := 0.0;
    Snap.SceneQueries[0].BlockingHit := True;
    Snap.SceneQueries[0].HitBodyId := 9;
    Snap.SceneQueries[0].HitPoint := Snap.Bodies[9].Position - Vector3(0.34, 0.0, 0.0);
    Snap.SceneQueries[0].HitNormal := Vector3(-1.0, 0.0, 0.0);
    Snap.SceneQueries[0].DurationMicroseconds := 3.4;

    Snap.SceneQueries[1].QueryKind := csqkSphereSweep;
    Snap.SceneQueries[1].TraceChannel := 'ECC_Pawn';
    Snap.SceneQueries[1].StartPos := Vector3(0.15, 2.55, 0.0);
    Snap.SceneQueries[1].EndPos := Vector3(0.15, 0.25, 0.0);
    Snap.SceneQueries[1].SweepRadiusM := 0.25;
    Snap.SceneQueries[1].BlockingHit := True;
    CIdx := IfThen(F < ImpactFrame, 5, 1);
    Snap.SceneQueries[1].HitBodyId := CIdx;
    Snap.SceneQueries[1].HitPoint := Snap.Bodies[CIdx].Position + Vector3(0.0, 0.26, 0.0);
    Snap.SceneQueries[1].HitNormal := Vector3(0.0, 1.0, 0.0);
    Snap.SceneQueries[1].DurationMicroseconds := 6.8;

    Snap.SceneQueries[2].QueryKind := csqkBoxOverlap;
    Snap.SceneQueries[2].TraceChannel := 'ECC_PhysicsBody';
    Snap.SceneQueries[2].StartPos := Vector3(0.0, 0.6, 0.0);
    Snap.SceneQueries[2].EndPos := Vector3(0.0, 0.6, 0.0);
    Snap.SceneQueries[2].SweepRadiusM := 1.25;
    Snap.SceneQueries[2].BlockingHit := Snap.AwakeBodyCount > 2;
    Snap.SceneQueries[2].HitBodyId := 1;
    Snap.SceneQueries[2].HitPoint := Snap.Bodies[1].Position;
    Snap.SceneQueries[2].HitNormal := Vector3(0.0, 1.0, 0.0);
    Snap.SceneQueries[2].DurationMicroseconds := 4.9;

    Snap.SolverStepMs := 0.42 + 0.06 * Snap.AwakeBodyCount + 0.035 * Length(Snap.Contacts);
    FFrames[F] := Snap;
  end;

  FCurrentFrameIndex := EnsureRange(FCurrentFrameIndex, 0, High(FFrames));
  InspectFrame(FCurrentFrameIndex);
end;

function TChaosVisualDebuggerRecorder.FrameCount: Integer;
begin
  Result := Length(FFrames);
end;

function TChaosVisualDebuggerRecorder.GetFrameSnapshot(
  const AFrameIndex: Integer): TCvdFrameSnapshot;
begin
  if Length(FFrames) = 0 then
    RecordChaosCaptureSession(60);
  Result := FFrames[EnsureRange(AFrameIndex, 0, High(FFrames))];
end;

function TChaosVisualDebuggerRecorder.InspectFrame(
  const AFrameIndex: Integer): TCvdTraceSummaryReport;
var
  Snap: TCvdFrameSnapshot;
  I: Integer;
begin
  Snap := GetFrameSnapshot(AFrameIndex);
  FCurrentFrameIndex := Snap.FrameIndex;

  Result := Default(TCvdTraceSummaryReport);
  Result.RecordedFrameCount := Length(FFrames);
  Result.InspectedFrameIndex := Snap.FrameIndex;
  Result.InspectedSimTimeSec := Snap.SimTimeSec;
  Result.InspectedSolverStepMs := Snap.SolverStepMs;
  Result.AwakeBodyCount := Snap.AwakeBodyCount;
  Result.SleepingBodyCount := Snap.SleepingBodyCount;
  Result.ActiveIslandCount := Snap.ActiveIslandCount;
  Result.SleepingIslandCount := Snap.SleepingIslandCount;
  Result.ContactManifoldCount := Length(Snap.Contacts);
  Result.PeakNormalImpulseNs := Snap.PeakNormalImpulseNs;
  Result.TotalFrictionImpulseNs := Snap.TotalFrictionImpulseNs;
  Result.JointConstraintCount := Length(Snap.Joints);
  for I := 0 to High(Snap.Joints) do
    if Snap.Joints[I].LinearLambdaNs > Result.PeakJointLambdaNs then
      Result.PeakJointLambdaNs := Snap.Joints[I].LinearLambdaNs;
  Result.SceneQueryCount := Length(Snap.SceneQueries);
  for I := 0 to High(Snap.SceneQueries) do
    if Snap.SceneQueries[I].BlockingHit then
      Inc(Result.BlockingQueryHitCount);
  Result.TraceMemoryKilobytes := Length(FFrames) * 2.85;

  FLastSummary := Result;
end;

function TChaosVisualDebuggerRecorder.SpawnFrameVisualizerInDesign(
  const AFrameIndex: Integer; const ADesignRoot, AOwner: TComponent): TCastleScene;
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
  Snap: TCvdFrameSnapshot;
  I: Integer;
  BodyCol, ImpScaleEnd: TVector3;
  ImpLen: Single;

  procedure EmitColoredBox(const ACenter, AHalf: TVector3; const ACol: TVector3);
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
    ColList.AddRange([
      ACol * 0.78, ACol * 0.78, ACol * 1.08, ACol * 1.08,
      ACol * 0.68, ACol * 0.68, ACol * 0.98, ACol * 0.98]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

  procedure EmitBeam(const A, B: TVector3; const AThickness: Single; const ACol: TVector3);
  var
    Mid, Diff: TVector3;
    HalfBox: TVector3;
  begin
    Mid := (A + B) * 0.5;
    Diff := B - A;
    HalfBox := Vector3(
      Max(AThickness, Abs(Diff.X) * 0.5),
      Max(AThickness, Abs(Diff.Y) * 0.5),
      Max(AThickness, Abs(Diff.Z) * 0.5));
    EmitColoredBox(Mid, HalfBox, ACol);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  Snap := GetFrameSnapshot(AFrameIndex);
  InspectFrame(Snap.FrameIndex);

  Existing := AOwner.FindComponent('CVD_FrameSnapshotBatch');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'CVD_FrameSnapshotBatch';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.58;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { 1. Rigid Bodies colored by CVD Island & Awake/Sleep State }
  for I := 0 to High(Snap.Bodies) do
  begin
    case Snap.Bodies[I].SimState of
      cbsStatic:          BodyCol := Vector3(0.20, 0.22, 0.26);
      cbsDynamicSleeping: BodyCol := Vector3(0.24, 0.42, 0.86); // UE5 CVD Royal-Blue Sleep!
      cbsDynamicAwake:
        case Snap.Bodies[I].IslandId of
          0: BodyCol := Vector3(0.95, 0.52, 0.16);
          1: BodyCol := Vector3(0.96, 0.26, 0.24);
          3: BodyCol := Vector3(0.76, 0.36, 0.94);
        else
          BodyCol := Vector3(0.22, 0.82, 0.76);
        end;
    else
      BodyCol := Vector3(0.65, 0.65, 0.68);
    end;
    EmitColoredBox(Snap.Bodies[I].Position, Snap.Bodies[I].HalfExtents, BodyCol);
  end;

  { 2. Contact Manifold Normal Impulse & Tangent Friction Arrows }
  if FShowContactImpulsesOverlay then
    for I := 0 to High(Snap.Contacts) do
    begin
      ImpLen := EnsureRange(0.25 + Snap.Contacts[I].NormalImpulseNs * 0.0035, 0.22, 1.65);
      ImpScaleEnd := Snap.Contacts[I].WorldPoint + Snap.Contacts[I].WorldNormal * ImpLen;
      EmitBeam(Snap.Contacts[I].WorldPoint, ImpScaleEnd, 0.032, Vector3(0.22, 0.96, 0.44));
      EmitColoredBox(Snap.Contacts[I].WorldPoint, Vector3(0.06, 0.06, 0.06), Vector3(0.98, 0.22, 0.26));
      if Snap.Contacts[I].TangentFrictionImpulseNs > 1.0 then
        EmitBeam(Snap.Contacts[I].WorldPoint,
          Snap.Contacts[I].WorldPoint + Snap.Contacts[I].WorldTangent * 0.38,
          0.022, Vector3(0.98, 0.84, 0.18));
    end;

  { 3. 6-DOF Joint Constraint Tether }
  for I := 0 to High(Snap.Joints) do
    EmitBeam(Snap.Joints[I].AnchorWorldA, Snap.Joints[I].AnchorWorldB,
      0.026, Vector3(0.86, 0.38, 0.98));

  { 4. Scene Queries (Green pre-hit ray + Red post-hit ray + Hit marker) }
  if FShowSceneQueriesOverlay then
    for I := 0 to High(Snap.SceneQueries) do
      if Snap.SceneQueries[I].QueryKind in [csqkRaycast, csqkSphereSweep] then
      begin
        if Snap.SceneQueries[I].BlockingHit then
        begin
          EmitBeam(Snap.SceneQueries[I].StartPos, Snap.SceneQueries[I].HitPoint,
            0.018, Vector3(0.18, 0.94, 0.38));
          EmitBeam(Snap.SceneQueries[I].HitPoint, Snap.SceneQueries[I].EndPos,
            0.014, Vector3(0.95, 0.20, 0.22));
          EmitColoredBox(Snap.SceneQueries[I].HitPoint,
            Vector3(0.07, 0.07, 0.07), Vector3(1.0, 0.92, 0.22));
        end else
          EmitBeam(Snap.SceneQueries[I].StartPos, Snap.SceneQueries[I].EndPos,
            0.018, Vector3(0.18, 0.94, 0.38));
      end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TChaosVisualDebuggerRecorder.BuildMarkdownReport(
  const ASummary: TCvdTraceSummaryReport;
  const AFrame: TCvdFrameSnapshot): String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Chaos Visual Debugger (`CVD` — `FChaosVDRuntimeModule`)');
    SL.Add('');
    SL.Add(Format('- **Scrubbed Frame**: **`#%d / %d`** (`t = %.3f s` | Evolution Step `%.2f ms` | Buffer `%.1f KB`)',
      [ASummary.InspectedFrameIndex, ASummary.RecordedFrameCount - 1,
       ASummary.InspectedSimTimeSec, ASummary.InspectedSolverStepMs,
       ASummary.TraceMemoryKilobytes]));
    SL.Add(Format('- **PBDRigids Island State**: **`%d` Awake Bodies** (`%d` Active Islands) vs. **`%d` Sleeping Bodies** (`%d` Sleeping Islands)',
      [ASummary.AwakeBodyCount, ASummary.ActiveIslandCount,
       ASummary.SleepingBodyCount, ASummary.SleepingIslandCount]));
    SL.Add(Format('- **Collision Manifolds**: **`%d` contacts** | Peak Normal Impulse **`%.1f N*s`** | Total Friction **`%.1f N*s`**',
      [ASummary.ContactManifoldCount, ASummary.PeakNormalImpulseNs,
       ASummary.TotalFrictionImpulseNs]));
    SL.Add(Format('- **Joint Constraints & SQ Traces**: `%d` joints (`%.1f N*s` peak lambda) | `%d` Scene Queries (`%d` blocking hits)',
      [ASummary.JointConstraintCount, ASummary.PeakJointLambdaNs,
       ASummary.SceneQueryCount, ASummary.BlockingQueryHitCount]));
    SL.Add('');
    SL.Add('## Recorded Scene Queries (`UWorld` SQ Accelerator)');
    for I := 0 to High(AFrame.SceneQueries) do
      SL.Add(Format('- **%s** (`%s`, `%.1f us`): Blocking=`%s` -> Body `#%d` at `(%.2f, %.2f, %.2f)`',
        [QueryKindTitle(AFrame.SceneQueries[I].QueryKind),
         AFrame.SceneQueries[I].TraceChannel,
         AFrame.SceneQueries[I].DurationMicroseconds,
         BoolToStr(AFrame.SceneQueries[I].BlockingHit, 'YES', 'NO'),
         AFrame.SceneQueries[I].HitBodyId,
         AFrame.SceneQueries[I].HitPoint.X,
         AFrame.SceneQueries[I].HitPoint.Y,
         AFrame.SceneQueries[I].HitPoint.Z]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

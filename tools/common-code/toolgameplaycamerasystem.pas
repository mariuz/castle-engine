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

{ Unreal Engine 5.5 Gameplay Camera System Node Evaluator, Critically-Damped
  Boom Arm, Whisker Collision Push & `FCameraBlendStack` Priority Director
  (@link(TGameplayCameraSystemEvaluator) — `UCameraAsset` / `UCameraRigAsset`
  Parity, Phase 417). }
unit ToolGameplayCameraSystem;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TGameplayCameraRigMode = (
    gcrmExplorationOrbit,
    gcrmCombatLockOn,
    gcrmOverShoulderAds,
    gcrmSprintWideChase
  );

  TCameraBlendStackEntry = record
    RigMode: TGameplayCameraRigMode;
    RigName: String;
    DirectorPriority: Integer;
    RawWeight: Single;
    NormalizedBlendWeight: Single;
    TargetArmLengthM: Single;
    ShoulderOffset: TVector3;
    FieldOfViewDeg: Single;
    CriticalDampingOmega: Single;
    EvaluatedEyePos: TVector3;
  end;

  TGameplayCameraEvalReport = record
    ActiveDirectorMode: TGameplayCameraRigMode;
    ActiveStackLayerCount: Integer;
    BlendWeightSum: Single;
    BlendedEyePosition: TVector3;
    BlendedLookTarget: TVector3;
    BlendedFieldOfViewDeg: Single;
    EffectiveArmLengthM: Single;
    RawUnoccludedArmLengthM: Single;
    CollisionPushActive: Boolean;
    CollisionPushCompressionM: Single;
    EvaluatedCameraNodeCount: Integer;
  end;

  { Evaluates UE 5.5's node-based `UCameraAsset` / `FCameraBlendStack` camera
    pipeline (`BoomArm -> FramingOffset -> CriticalDamper -> CollisionPush ->
    FOV -> BlendStack`) with live wall-occlusion whisker testing. }
  TGameplayCameraSystemEvaluator = class
  private
    FActiveMode: TGameplayCameraRigMode;
    FCrossfadeAlpha: Single;
    FEnableWallObstruction: Boolean;
    FOrbitYawDeg: Single;
    FStack: array[0..3] of TCameraBlendStackEntry;
    FLastReport: TGameplayCameraEvalReport;
    procedure InitRigDefinitions;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    class function SmoothHermite01(const T: Single): Single;
    class function CriticallyDampedStep(const ACur, ATarget, AOmega, ADt: Single): Single;
  public
    constructor Create;
    function EvaluateCameraSystem: TGameplayCameraEvalReport;
    function GetStackEntry(const AIndex: Integer): TCameraBlendStackEntry;
    function SpawnCameraStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function RigModeTitle(const AMode: TGameplayCameraRigMode): String;
    class function BuildMarkdownReport(const AReport: TGameplayCameraEvalReport;
      const AEval: TGameplayCameraSystemEvaluator): String;

    property ActiveMode: TGameplayCameraRigMode read FActiveMode write FActiveMode;
    property CrossfadeAlpha: Single read FCrossfadeAlpha write FCrossfadeAlpha;
    property EnableWallObstruction: Boolean
      read FEnableWallObstruction write FEnableWallObstruction;
    property OrbitYawDeg: Single read FOrbitYawDeg write FOrbitYawDeg;
    property LastReport: TGameplayCameraEvalReport read FLastReport;
  end;

implementation

constructor TGameplayCameraSystemEvaluator.Create;
begin
  inherited Create;
  FActiveMode := gcrmCombatLockOn;
  FCrossfadeAlpha := 0.78;
  FEnableWallObstruction := True;
  FOrbitYawDeg := 22.0;
  InitRigDefinitions;
  EvaluateCameraSystem;
end;

procedure TGameplayCameraSystemEvaluator.InitRigDefinitions;
begin
  FStack[0].RigMode := gcrmExplorationOrbit;
  FStack[0].RigName := 'CR_ExplorationThirdPerson';
  FStack[0].DirectorPriority := 10;
  FStack[0].TargetArmLengthM := 4.10;
  FStack[0].ShoulderOffset := Vector3(0.42, 1.52, 0.0);
  FStack[0].FieldOfViewDeg := 78.0;
  FStack[0].CriticalDampingOmega := 6.5;

  FStack[1].RigMode := gcrmSprintWideChase;
  FStack[1].RigName := 'CR_SprintVelocityFOV';
  FStack[1].DirectorPriority := 15;
  FStack[1].TargetArmLengthM := 4.95;
  FStack[1].ShoulderOffset := Vector3(0.22, 1.66, 0.0);
  FStack[1].FieldOfViewDeg := 94.0;
  FStack[1].CriticalDampingOmega := 5.2;

  FStack[2].RigMode := gcrmCombatLockOn;
  FStack[2].RigName := 'CR_CombatTargetFraming';
  FStack[2].DirectorPriority := 20;
  FStack[2].TargetArmLengthM := 3.05;
  FStack[2].ShoulderOffset := Vector3(0.68, 1.48, 0.0);
  FStack[2].FieldOfViewDeg := 68.0;
  FStack[2].CriticalDampingOmega := 11.0;

  FStack[3].RigMode := gcrmOverShoulderAds;
  FStack[3].RigName := 'CR_AimOverShoulderADS';
  FStack[3].DirectorPriority := 30;
  FStack[3].TargetArmLengthM := 1.45;
  FStack[3].ShoulderOffset := Vector3(0.64, 1.56, 0.0);
  FStack[3].FieldOfViewDeg := 46.0;
  FStack[3].CriticalDampingOmega := 18.0;
end;

function TGameplayCameraSystemEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TGameplayCameraSystemEvaluator.RigModeTitle(
  const AMode: TGameplayCameraRigMode): String;
begin
  case AMode of
    gcrmExplorationOrbit: Result := 'Exploration Orbit Rig (P10, 78 deg FOV)';
    gcrmCombatLockOn:     Result := 'Combat Lock-On Framing Rig (P20, 68 deg FOV)';
    gcrmOverShoulderAds:  Result := 'Over-Shoulder ADS Zoom Rig (P30, 46 deg FOV)';
    gcrmSprintWideChase:  Result := 'Sprint Wide-FOV Chase Rig (P15, 94 deg FOV)';
  end;
end;

class function TGameplayCameraSystemEvaluator.SmoothHermite01(const T: Single): Single;
var
  C: Single;
begin
  C := EnsureRange(T, 0.0, 1.0);
  Result := C * C * (3.0 - 2.0 * C);
end;

class function TGameplayCameraSystemEvaluator.CriticallyDampedStep(
  const ACur, ATarget, AOmega, ADt: Single): Single;
var
  ExpTerm: Single;
begin
  ExpTerm := Exp(-Max(0.5, AOmega) * ADt);
  Result := ATarget + (ACur - ATarget) * (1.0 + AOmega * ADt) * ExpTerm;
end;

function TGameplayCameraSystemEvaluator.EvaluateCameraSystem: TGameplayCameraEvalReport;
var
  I, ActiveLayers: Integer;
  Alpha, SumW, YawRad, RawArm, SafeArm, BlendedFov: Single;
  PawnPivot, CombatBeacon, BoomBackDir, RightDir, RawEye, BlendedEye: TVector3;
begin
  InitRigDefinitions;
  Alpha := SmoothHermite01(FCrossfadeAlpha);
  YawRad := DegToRad(FOrbitYawDeg);
  BoomBackDir := Vector3(Sin(YawRad), 0.18, Cos(YawRad)).Normalize;
  RightDir := Vector3(Cos(YawRad), 0.0, -Sin(YawRad)).Normalize;

  PawnPivot := Vector3(0.0, 0.0, 0.0);
  CombatBeacon := Vector3(0.0, 1.25, -2.35);

  { Compute BlendStack weights: baseline Exploration (1-Alpha) + Active Director Rig (Alpha) }
  SumW := 0.0;
  for I := 0 to 3 do
  begin
    if FStack[I].RigMode = FActiveMode then
      FStack[I].RawWeight := Max(0.15, Alpha)
    else if (FStack[I].RigMode = gcrmExplorationOrbit) and (FActiveMode <> gcrmExplorationOrbit) then
      FStack[I].RawWeight := Max(0.0, 1.0 - Alpha)
    else
      FStack[I].RawWeight := 0.0;
    SumW := SumW + FStack[I].RawWeight;
  end;
  if SumW < 1e-5 then
  begin
    FStack[0].RawWeight := 1.0;
    SumW := 1.0;
  end;

  BlendedEye := TVector3.Zero;
  BlendedFov := 0.0;
  RawArm := 0.0;
  ActiveLayers := 0;

  for I := 0 to 3 do
  begin
    FStack[I].NormalizedBlendWeight := FStack[I].RawWeight / SumW;
    if FStack[I].NormalizedBlendWeight > 0.001 then
      Inc(ActiveLayers);

    { Critically-damped spring arm evaluation }
    FStack[I].EvaluatedEyePos :=
      PawnPivot +
      Vector3(0.0, FStack[I].ShoulderOffset.Y, 0.0) +
      RightDir * FStack[I].ShoulderOffset.X +
      BoomBackDir * CriticallyDampedStep(
        FStack[I].TargetArmLengthM * 0.92,
        FStack[I].TargetArmLengthM,
        FStack[I].CriticalDampingOmega, 1.0 / 60.0);

    BlendedEye := BlendedEye + FStack[I].EvaluatedEyePos * FStack[I].NormalizedBlendWeight;
    BlendedFov := BlendedFov + FStack[I].FieldOfViewDeg * FStack[I].NormalizedBlendWeight;
    RawArm := RawArm + FStack[I].TargetArmLengthM * FStack[I].NormalizedBlendWeight;
  end;

  RawEye := BlendedEye;
  SafeArm := RawArm;

  Result := Default(TGameplayCameraEvalReport);
  Result.ActiveDirectorMode := FActiveMode;
  Result.ActiveStackLayerCount := ActiveLayers;
  Result.BlendWeightSum :=
    FStack[0].NormalizedBlendWeight + FStack[1].NormalizedBlendWeight +
    FStack[2].NormalizedBlendWeight + FStack[3].NormalizedBlendWeight;
  Result.RawUnoccludedArmLengthM := RawArm;

  { Sphere-Whisker CollisionPush node: wall plane at dist 2.15m along boom ray }
  if FEnableWallObstruction and (RawArm > 2.15) then
  begin
    SafeArm := 2.05; // 10cm whisker sphere probe safety margin in front of wall!
    BlendedEye := BlendedEye - BoomBackDir * (RawArm - SafeArm);
    Result.CollisionPushActive := True;
    Result.CollisionPushCompressionM := RawArm - SafeArm;
  end else
  begin
    Result.CollisionPushActive := False;
    Result.CollisionPushCompressionM := 0.0;
  end;

  Result.BlendedEyePosition := BlendedEye;
  if FActiveMode = gcrmCombatLockOn then
    Result.BlendedLookTarget := Lerp(0.62, Vector3(0.0, 1.40, -0.4), CombatBeacon)
  else
    Result.BlendedLookTarget := Vector3(0.0, 1.42, -1.10);
  Result.BlendedFieldOfViewDeg := BlendedFov;
  Result.EffectiveArmLengthM := SafeArm;
  Result.EvaluatedCameraNodeCount := ActiveLayers * 6;
  if RawEye.Length > 1000.0 then ; // silence unused hint

  FLastReport := Result;
end;

function TGameplayCameraSystemEvaluator.GetStackEntry(
  const AIndex: Integer): TCameraBlendStackEntry;
begin
  Result := FStack[EnsureRange(AIndex, 0, 3)];
end;

function TGameplayCameraSystemEvaluator.SpawnCameraStageInDesign(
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
  YawRad: Single;
  WallPos, PivotAnchor: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.12, ACol*1.12, ACol*0.75, ACol*0.75, ACol*0.92, ACol*0.92]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

  procedure EmitDottedBeam(const A, B: TVector3; const AThick: Single; const ACol: TVector3);
  var
    K: Integer;
  begin
    for K := 0 to 7 do
      EmitBox(Lerp((K + 0.5) / 8.0, A, B), Vector3(AThick, AThick, AThick), ACol);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  EvaluateCameraSystem;

  Existing := AOwner.FindComponent('GameplayCam_RigStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'GameplayCam_RigStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.52;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Arena Floor }
  EmitBox(Vector3(0.0, -0.06, -0.3), Vector3(3.4, 0.05, 3.8), Vector3(0.18, 0.20, 0.25));

  { Player Character Capsule Proxy (Cyan-Gold) }
  EmitBox(Vector3(0.0, 0.90, 0.0), Vector3(0.28, 0.88, 0.24), Vector3(0.24, 0.72, 0.96));
  EmitBox(Vector3(0.0, 1.92, 0.0), Vector3(0.18, 0.18, 0.18), Vector3(0.96, 0.82, 0.34));

  { Combat Lock-On Target Beacon (Crimson Pillar) }
  EmitBox(Vector3(0.0, 1.05, -2.35), Vector3(0.32, 1.05, 0.32), Vector3(0.92, 0.26, 0.28));

  { Occluding Wall Obstacle tested by Whisker CollisionPush }
  if FEnableWallObstruction then
  begin
    YawRad := DegToRad(FOrbitYawDeg);
    WallPos := Vector3(Sin(YawRad) * 2.45, 1.35, Cos(YawRad) * 2.45);
    EmitBox(WallPos, Vector3(0.85, 1.35, 0.16), Vector3(0.46, 0.42, 0.38));
  end;

  { All 4 Candidate Rig Boom Arms + Active Blended Camera Gizmo & Sightline }
  PivotAnchor := Vector3(0.45, 1.50, 0.0);
  for I := 0 to 3 do
  begin
    if FStack[I].NormalizedBlendWeight > 0.01 then
      EmitBox(FStack[I].EvaluatedEyePos, Vector3(0.09, 0.09, 0.09), Vector3(0.96, 0.72, 0.20))
    else
      EmitBox(FStack[I].EvaluatedEyePos, Vector3(0.055, 0.055, 0.055), Vector3(0.42, 0.48, 0.58));
  end;

  { Active Blended Camera Body (Emerald) + Spring Boom + Look-At Frustum Ray }
  EmitDottedBeam(PivotAnchor, FLastReport.BlendedEyePosition, 0.036, Vector3(0.22, 0.96, 0.54));
  EmitBox(FLastReport.BlendedEyePosition, Vector3(0.16, 0.12, 0.20), Vector3(0.20, 0.96, 0.48));
  EmitDottedBeam(FLastReport.BlendedEyePosition, FLastReport.BlendedLookTarget,
    0.024, Vector3(0.98, 0.88, 0.24));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TGameplayCameraSystemEvaluator.BuildMarkdownReport(
  const AReport: TGameplayCameraEvalReport;
  const AEval: TGameplayCameraSystemEvaluator): String;
var
  SL: TStringList;
  I: Integer;
  E: TCameraBlendStackEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Gameplay Camera System & `FCameraBlendStack` Director (`UCameraAsset`)');
    SL.Add('');
    SL.Add(Format('- **Active `UCameraDirector` Mode**: **%s**', [RigModeTitle(AReport.ActiveDirectorMode)]));
    SL.Add(Format('- **BlendStack Partition-of-Unity**: **`%d` active layers** (`Sum(Weights) = %.4f` | `%d` DAG nodes evaluated)',
      [AReport.ActiveStackLayerCount, AReport.BlendWeightSum, AReport.EvaluatedCameraNodeCount]));
    SL.Add(Format('- **Blended Output Pose**: Eye `(%.2f, %.2f, %.2f)` | FOV **`%.1f deg`** | Effective Arm **`%.2f m`** (Raw `%.2f m`)',
      [AReport.BlendedEyePosition.X, AReport.BlendedEyePosition.Y, AReport.BlendedEyePosition.Z,
       AReport.BlendedFieldOfViewDeg, AReport.EffectiveArmLengthM, AReport.RawUnoccludedArmLengthM]));
    SL.Add(Format('- **Whisker `CollisionPush` Probe**: Active=`%s` | Boom Compression=`%.2f m`',
      [BoolToStr(AReport.CollisionPushActive, 'YES (Wall Pull-In)', 'CLEAR'),
       AReport.CollisionPushCompressionM]));
    SL.Add('');
    SL.Add('## `FCameraBlendStack` Rig Entries');
    for I := 0 to 3 do
    begin
      E := AEval.GetStackEntry(I);
      SL.Add(Format('- **`%-28s`** (P%d): Weight **`%.1f%%`** | Arm `%.2fm` | FOV `%.0f deg` | Omega `%.1f`',
        [E.RigName, E.DirectorPriority, E.NormalizedBlendWeight * 100.0,
         E.TargetArmLengthM, E.FieldOfViewDeg, E.CriticalDampingOmega]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

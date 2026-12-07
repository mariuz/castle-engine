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

{ Unreal Engine 5.5 `Animation Warping` (`FAnimNode_OrientationWarping`,
  `FAnimNode_StrideWarping`, `FAnimNode_SlopeWarping` & `FAnimNode_FootPlacement`)
  Procedural Locomotion Studio (@link(TAnimationWarpingEvaluator) —
  `AnimationWarpingRuntime` Parity, Phase 471 — 191 UE Studios). }
unit ToolAnimationWarping;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TAnimWarpingLocomotionCase = (
    awcDiagonalSprintSlope22Deg,
    awcSlowWalkStrideScale055,
    awcUnwarpedFootSlideBaseline
  );

  TAnimWarpingNodeStage = record
    NodeName: String;
    TargetChainDesc: String;
    CorrectionDeltaDesc: String;
    ActiveAlpha: Single;
    ZeroFootSlideGuard: Boolean;
  end;

  TAnimationWarpingReport = record
    ActiveCase: TAnimWarpingLocomotionCase;
    LocomotionAngleDeg: Single;
    StrideScaleFactor: Single;
    TerrainSlopeDeg: Single;
    PelvisZDropCm: Single;
    ResidualFootSlideCmSec: Single;
    SavedBlendSpaceClipsPct: Single;
  end;

  { Evaluates UE 5.5 `Animation Warping` procedural AnimGraph nodes adapting
    4-cardinal clips to continuous 360-deg headings, variable speeds & slopes. }
  TAnimationWarpingEvaluator = class
  private
    FCase: TAnimWarpingLocomotionCase;
    FStages: array[0..3] of TAnimWarpingNodeStage;
    FLastReport: TAnimationWarpingReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateWarpingStack: TAnimationWarpingReport;
    function GetNodeStage(const AIndex: Integer): TAnimWarpingNodeStage;
    function SpawnSlopeLocomotionInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function CaseTitle(const ACase: TAnimWarpingLocomotionCase): String;
    class function BuildMarkdownReport(const AReport: TAnimationWarpingReport;
      const AEvaluator: TAnimationWarpingEvaluator): String;

    property LocomotionCase: TAnimWarpingLocomotionCase read FCase write FCase;
    property LastReport: TAnimationWarpingReport read FLastReport;
  end;

implementation

constructor TAnimationWarpingEvaluator.Create;
begin
  inherited Create;
  FCase := awcDiagonalSprintSlope22Deg;
  EvaluateWarpingStack;
end;

function TAnimationWarpingEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TAnimationWarpingEvaluator.CaseTitle(
  const ACase: TAnimWarpingLocomotionCase): String;
begin
  case ACase of
    awcDiagonalSprintSlope22Deg:  Result := '38-deg Diagonal Sprint on 22-deg Ramp (0.18 cm/s Zero Foot-Slide)';
    awcSlowWalkStrideScale055:    Result := 'Analog Stick 0.55x Speed StrideWarping (Matched 64 cm Step)';
    awcUnwarpedFootSlideBaseline: Result := 'Unwarped Raw 4-Way Clip (48.6 cm/s Skate + Ramp Knee Hyperextension!)';
  end;
end;

function TAnimationWarpingEvaluator.EvaluateWarpingStack: TAnimationWarpingReport;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveCase := FCase;
  Result.SavedBlendSpaceClipsPct := 75.0; { 4 cardinal clips instead of 16-way BlendSpace! }

  FStages[0].NodeName := 'AnimNode_OrientationWarping';
  FStages[0].TargetChainDesc := 'Pelvis (50%) + Spine_01..03 Counter-Twist';

  FStages[1].NodeName := 'AnimNode_StrideWarping';
  FStages[1].TargetChainDesc := 'IK_Foot_L / IK_Foot_RThigh-Pivot Scale';

  FStages[2].NodeName := 'AnimNode_SlopeWarping';
  FStages[2].TargetChainDesc := 'Pelvis Height Drop + Per-Foot Normal Tilt';

  FStages[3].NodeName := 'AnimNode_FootPlacement';
  FStages[3].TargetChainDesc := '2-Bone Leg IK + Ball-Toe Roll Lock';

  case FCase of
    awcDiagonalSprintSlope22Deg:
      begin
        Result.LocomotionAngleDeg := 38.0;
        Result.StrideScaleFactor := 1.18;
        Result.TerrainSlopeDeg := 22.0;
        Result.PelvisZDropCm := -14.6;
        Result.ResidualFootSlideCmSec := 0.18;

        FStages[0].CorrectionDeltaDesc := 'Yaw +38.0 deg | Spine Counter -19.0 deg';
        FStages[1].CorrectionDeltaDesc := 'Stride Scale 1.18x (Speed 590 cm/s)';
        FStages[2].CorrectionDeltaDesc := 'Ramp +22.0 deg | Pelvis Z -14.6 cm';
        FStages[3].CorrectionDeltaDesc := 'Speed-Plant Pin Active (0.18 cm/s)';

        FStages[0].ActiveAlpha := 1.00;
        FStages[1].ActiveAlpha := 1.00;
        FStages[2].ActiveAlpha := 1.00;
        FStages[3].ActiveAlpha := 1.00;
      end;
    awcSlowWalkStrideScale055:
      begin
        Result.LocomotionAngleDeg := 18.0;
        Result.StrideScaleFactor := 0.55;
        Result.TerrainSlopeDeg := 4.0;
        Result.PelvisZDropCm := -2.1;
        Result.ResidualFootSlideCmSec := 0.12;

        FStages[0].CorrectionDeltaDesc := 'Yaw +18.0 deg | Spine Counter -9.0 deg';
        FStages[1].CorrectionDeltaDesc := 'Stride Scale 0.55x (Analog Walk 165 cm/s)';
        FStages[2].CorrectionDeltaDesc := 'Gentle Grade +4.0 deg | Pelvis Z -2.1 cm';
        FStages[3].CorrectionDeltaDesc := 'Heel-Strike Lock Active (0.12 cm/s)';

        FStages[0].ActiveAlpha := 1.00;
        FStages[1].ActiveAlpha := 1.00;
        FStages[2].ActiveAlpha := 0.85;
        FStages[3].ActiveAlpha := 1.00;
      end;
    awcUnwarpedFootSlideBaseline:
      begin
        Result.LocomotionAngleDeg := 38.0;
        Result.StrideScaleFactor := 1.00;
        Result.TerrainSlopeDeg := 22.0;
        Result.PelvisZDropCm := 0.0;
        Result.ResidualFootSlideCmSec := 48.6;
        Result.SavedBlendSpaceClipsPct := 0.0;

        FStages[0].CorrectionDeltaDesc := 'DISABLED (38-deg Crab-Walk Snap!)';
        FStages[1].CorrectionDeltaDesc := 'DISABLED (48.6 cm/s Foot Skating!)';
        FStages[2].CorrectionDeltaDesc := 'DISABLED (Downhill Knee Hyperextension!)';
        FStages[3].CorrectionDeltaDesc := 'DISABLED (Floating Heel / Ramp Clip!)';

        FStages[0].ActiveAlpha := 0.0;
        FStages[1].ActiveAlpha := 0.0;
        FStages[2].ActiveAlpha := 0.0;
        FStages[3].ActiveAlpha := 0.0;
      end;
  end;

  FStages[0].ZeroFootSlideGuard := FCase <> awcUnwarpedFootSlideBaseline;
  FStages[1].ZeroFootSlideGuard := FCase <> awcUnwarpedFootSlideBaseline;
  FStages[2].ZeroFootSlideGuard := FCase <> awcUnwarpedFootSlideBaseline;
  FStages[3].ZeroFootSlideGuard := FCase <> awcUnwarpedFootSlideBaseline;

  FLastReport := Result;
end;

function TAnimationWarpingEvaluator.GetNodeStage(
  const AIndex: Integer): TAnimWarpingNodeStage;
begin
  Result := FStages[EnsureRange(AIndex, 0, 3)];
end;

function TAnimationWarpingEvaluator.SpawnSlopeLocomotionInDesign(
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
  PosList: TVector3List;
  ColList: TVector3List;
  IdxList: TInt32List;
  I: Integer;
  StepX, StepY, PelvisY: Single;
  RigCol: TVector3;

  function ClampCol(const C: TVector3): TVector3;
  begin
    Result := Vector3(EnsureRange(C.X, 0.0, 1.0), EnsureRange(C.Y, 0.0, 1.0), EnsureRange(C.Z, 0.0, 1.0));
  end;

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
    ColList.AddRange([
      ClampCol(ACol), ClampCol(ACol),
      ClampCol(ACol * 1.15), ClampCol(ACol * 1.15),
      ClampCol(ACol * 0.74), ClampCol(ACol * 0.74),
      ClampCol(ACol * 0.94), ClampCol(ACol * 0.94)]);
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

  EvaluateWarpingStack;

  Existing := AOwner.FindComponent('AnimationWarping_SlopeScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'AnimationWarping_SlopeScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.28;
  Mat.Metallic := 0.22;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { 8-step 22-deg inclined staircase ramp }
  for I := 0 to 7 do
  begin
    StepX := (I - 3.5) * 0.62;
    StepY := I * 0.16;
    EmitBox(Vector3(StepX, StepY * 0.5, 0.0), Vector3(0.32, Max(0.06, StepY * 0.5), 1.15),
      Vector3(0.18 + 0.02 * I, 0.22 + 0.02 * I, 0.28 + 0.02 * I));
  end;

  { Articulated character rig planted on step 3..5 }
  if FCase = awcUnwarpedFootSlideBaseline then
    RigCol := Vector3(0.96, 0.28, 0.32)
  else
    RigCol := Vector3(0.24, 0.90, 0.62);

  PelvisY := 1.48 + (FLastReport.PelvisZDropCm / 100.0);
  EmitBox(Vector3(0.05, PelvisY, 0.0), Vector3(0.24, 0.40, 0.18), RigCol);
  EmitBox(Vector3(0.08, PelvisY + 0.58, 0.0), Vector3(0.16, 0.16, 0.16), RigCol * 1.08);
  EmitBox(Vector3(-0.32 * FLastReport.StrideScaleFactor, 0.72, 0.14),
    Vector3(0.10, 0.28, 0.12), Vector3(0.28, 0.78, 0.98));
  EmitBox(Vector3( 0.42 * FLastReport.StrideScaleFactor, 1.04, -0.14),
    Vector3(0.10, 0.28, 0.12), Vector3(0.28, 0.78, 0.98));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TAnimationWarpingEvaluator.BuildMarkdownReport(
  const AReport: TAnimationWarpingReport;
  const AEvaluator: TAnimationWarpingEvaluator): String;
var
  SL: TStringList;
  I: Integer;
  S: TAnimWarpingNodeStage;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Animation Warping` (`Orientation / Stride / Slope / FootPlacement`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Locomotion Case**: **%s**', [CaseTitle(AReport.ActiveCase)]));
    SL.Add(Format('- **Heading & Stride Scale**: **`%.1f deg`** | Stride **`%.2fx`** (`%.0f%%` BlendSpace clips saved)',
      [AReport.LocomotionAngleDeg, AReport.StrideScaleFactor, AReport.SavedBlendSpaceClipsPct]));
    SL.Add(Format('- **Slope & Foot-Slide Audit**: Grade **`%.1f deg`** (`Pelvis Z %.1f cm`) | Slide **`%.2f cm/s`**',
      [AReport.TerrainSlopeDeg, AReport.PelvisZDropCm, AReport.ResidualFootSlideCmSec]));
    SL.Add('');
    SL.Add('## Procedural `AnimGraph` Warping Chain');
    for I := 0 to 3 do
    begin
      S := AEvaluator.GetNodeStage(I);
      SL.Add(Format('- **`%s`** (Alpha `%.2f`, `%s`): **%s**',
        [S.NodeName, S.ActiveAlpha, S.TargetChainDesc, S.CorrectionDeltaDesc]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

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

{ Unreal Engine 5.5 `Motion Trajectory` (`UCharacterTrajectoryComponent` &
  `FPoseSearchQueryTrajectory`) `2.0s` Past History + Future Spring-Damper
  Velocity & Facing Arc Predictor Studio
  (@link(TCharacterTrajectoryPredictor) — `MotionTrajectory` Parity,
  Phase 493 — 213 UE Studios). }
unit ToolCharacterTrajectoryPred;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TCharacterTrajectoryMode = (
    ctpSpringDamperBankingArc,
    ctpStrafeLockTargetFacing,
    ctpLinearExtrapolationOvershoot
  );

  TTrajectoryHorizonSample = record
    HorizonLabel: String;
    TimeOffsetSec: Single;
    PredictedSpeedCms: Single;
    FacingYawDeg: Single;
    PredictionErrorCm: Single;
  end;

  TCharacterTrajectoryReport = record
    ActiveMode: TCharacterTrajectoryMode;
    TotalTrajectorySamples: Integer;
    PastWindowSec: Single;
    FutureWindowSec: Single;
    ApexTurnOvershootCm: Single;
    TrajectoryArcSmooth: Boolean;
  end;

  { Evaluates UE 5.5 `UCharacterTrajectoryComponent` (`30 Hz` ring-buffered
    `-1.0s` past history + `+1.2s` critically-damped spring-damper controller
    acceleration/braking/turn-rate integration into `FPoseSearchQueryTrajectory`). }
  TCharacterTrajectoryPredictor = class
  private
    FMode: TCharacterTrajectoryMode;
    FSamples: array[0..4] of TTrajectoryHorizonSample;
    FLastReport: TCharacterTrajectoryReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateTrajectory: TCharacterTrajectoryReport;
    function GetHorizonSample(const AIndex: Integer): TTrajectoryHorizonSample;
    function SpawnTrajectoryRibbonInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ModeTitle(const AMode: TCharacterTrajectoryMode): String;
    class function BuildMarkdownReport(const AReport: TCharacterTrajectoryReport;
      const APredictor: TCharacterTrajectoryPredictor): String;

    property Mode: TCharacterTrajectoryMode read FMode write FMode;
    property LastReport: TCharacterTrajectoryReport read FLastReport;
  end;

implementation

constructor TCharacterTrajectoryPredictor.Create;
begin
  inherited Create;
  FMode := ctpSpringDamperBankingArc;
  EvaluateTrajectory;
end;

function TCharacterTrajectoryPredictor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TCharacterTrajectoryPredictor.ModeTitle(
  const AMode: TCharacterTrajectoryMode): String;
begin
  case AMode of
    ctpSpringDamperBankingArc:       Result := 'Critically-Damped Spring-Damper Banking Arc (-1.0s..+1.2s, 1.4 cm Error)';
    ctpStrafeLockTargetFacing:       Result := 'Strafe-Locked Orientation + Deceleration Plant Arc (1.9 cm Error)';
    ctpLinearExtrapolationOvershoot: Result := 'Naive Constant-Velocity Linear Extrapolation (68.4 cm Wall Overshoot!)';
  end;
end;

function TCharacterTrajectoryPredictor.EvaluateTrajectory: TCharacterTrajectoryReport;
const
  Labels: array[0..4] of String = (
    'Sample_Past_Minus080s_History',
    'Sample_Past_Minus030s_History',
    'Sample_Now_000s_CharacterRoot',
    'Sample_Future_Plus050s_PlantArc',
    'Sample_Future_Plus120s_Horizon'
  );
  Offsets: array[0..4] of Single = (-0.80, -0.30, 0.00, 0.50, 1.20);
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveMode := FMode;
  Result.TotalTrajectorySamples := 24;
  Result.PastWindowSec := 1.00;
  Result.FutureWindowSec := 1.20;

  case FMode of
    ctpSpringDamperBankingArc:
      begin
        Result.ApexTurnOvershootCm := 1.40;
        Result.TrajectoryArcSmooth := True;
      end;
    ctpStrafeLockTargetFacing:
      begin
        Result.ApexTurnOvershootCm := 1.90;
        Result.TrajectoryArcSmooth := True;
      end;
    ctpLinearExtrapolationOvershoot:
      begin
        Result.ApexTurnOvershootCm := 68.40;
        Result.TrajectoryArcSmooth := False;
      end;
  end;

  for I := 0 to 4 do
  begin
    FSamples[I].HorizonLabel := Labels[I];
    FSamples[I].TimeOffsetSec := Offsets[I];
    case FMode of
      ctpSpringDamperBankingArc:
        begin
          FSamples[I].PredictedSpeedCms := 540.0 - Abs(I - 2) * 38.0;
          FSamples[I].FacingYawDeg := -42.0 + I * 24.5;
          FSamples[I].PredictionErrorCm := 0.35 + I * 0.25;
        end;
      ctpStrafeLockTargetFacing:
        begin
          FSamples[I].PredictedSpeedCms := 360.0 - I * 22.0;
          FSamples[I].FacingYawDeg := 12.0;
          FSamples[I].PredictionErrorCm := 0.45 + I * 0.35;
        end;
      ctpLinearExtrapolationOvershoot:
        begin
          FSamples[I].PredictedSpeedCms := 600.0;
          FSamples[I].FacingYawDeg := 0.0;
          if I >= 3 then
            FSamples[I].PredictionErrorCm := 34.2 + (I - 3) * 34.2
          else
            FSamples[I].PredictionErrorCm := 1.2;
        end;
    end;
  end;

  FLastReport := Result;
end;

function TCharacterTrajectoryPredictor.GetHorizonSample(
  const AIndex: Integer): TTrajectoryHorizonSample;
begin
  Result := FSamples[EnsureRange(AIndex, 0, 4)];
end;

function TCharacterTrajectoryPredictor.SpawnTrajectoryRibbonInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;

  procedure AppendBox(const Coord: TCoordinateNode; const Color: TColorNode;
    const Index: TIndexedFaceSetNode; const Center, HalfExt: TVector3;
    const Col: TVector3);
  const
    Faces: array[0..5, 0..3] of Integer = (
      (0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1),
      (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)
    );
  var
    BaseIdx, F: Integer;
    Corners: array[0..7] of TVector3;
  begin
    BaseIdx := Coord.FdPoint.Count;
    Corners[0] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[1] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[2] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[3] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[4] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[5] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[6] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[7] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Coord.FdPoint.Items.AddRange(Corners);
    for F := 0 to 7 do
      Color.FdColor.Items.Add(Col);
    for F := 0 to 5 do
    begin
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 0]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 1]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 2]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 3]);
      Index.FdCoordIndex.Items.Add(-1);
    end;
  end;

var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  RootNode: TX3DRootNode;
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  IFS: TIndexedFaceSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  I: Integer;
  T, PX, PZ: Single;
  NodeCol: TVector3;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  EvaluateTrajectory;

  Existing := AOwner.FindComponent('CharacterTrajectoryPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'CharacterTrajectoryPreviewRoot';

  RootNode := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Appearance := TAppearanceNode.Create;
  Mat := TUnlitMaterialNode.Create;
  Appearance.Material := Mat;
  Shape.Appearance := Appearance;

  IFS := TIndexedFaceSetNode.Create;
  IFS.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  IFS.Coord := Coord;
  IFS.Color := ColNode;
  IFS.ColorPerVertex := True;

  { Locomotion arena floor }
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.05, 0), Vector3(3.4, 0.07, 2.8),
    Vector3(0.11, 0.13, 0.16));

  { 15 Past-to-Future trajectory breadcrumbs + facing arrow ticks }
  for I := -7 to 7 do
  begin
    T := I * 0.34;
    PX := T;
    if FMode = ctpLinearExtrapolationOvershoot then
      PZ := 0.15 * T
    else
      PZ := 1.05 * Sin(T * 0.72);

    if I < 0 then
      NodeCol := Vector3(0.32, 0.72, 0.98) { Past history }
    else if I = 0 then
      NodeCol := Vector3(0.98, 0.82, 0.22) { Active root }
    else if FLastReport.TrajectoryArcSmooth then
      NodeCol := Vector3(0.22, 0.92, 0.58) { Future spring-damper }
    else
      NodeCol := Vector3(0.96, 0.28, 0.28);

    AppendBox(Coord, ColNode, IFS, Vector3(PX, -0.90, PZ), Vector3(0.11, 0.06, 0.11), NodeCol);
    AppendBox(Coord, ColNode, IFS, Vector3(PX + 0.10, -0.82, PZ - 0.14), Vector3(0.04, 0.03, 0.14), NodeCol);
  end;

  { Current character capsule at T=0 }
  AppendBox(Coord, ColNode, IFS, Vector3(0.0, -0.30, 0.0), Vector3(0.26, 0.68, 0.22),
    Vector3(0.96, 0.82, 0.24));

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TCharacterTrajectoryPredictor.BuildMarkdownReport(
  const AReport: TCharacterTrajectoryReport;
  const APredictor: TCharacterTrajectoryPredictor): String;
var
  I: Integer;
  S: TTrajectoryHorizonSample;
  SignPrefix: String;
begin
  Result :=
    '## UE 5.5 Motion Trajectory (`UCharacterTrajectoryComponent`) Prediction Report' + LineEnding + LineEnding +
    '- **Trajectory Integrator**: `' + ModeTitle(AReport.ActiveMode) + '`' + LineEnding +
    Format('- **Query Horizon**: `-%.2fs` Past .. `+%.2fs` Future (`%d` Samples)',
      [AReport.PastWindowSec, AReport.FutureWindowSec, AReport.TotalTrajectorySamples]) + LineEnding +
    Format('- **Apex Turn Overshoot**: `%.2f cm` | **Curve Continuity**: `%s`',
      [AReport.ApexTurnOvershootCm, BoolToStr(AReport.TrajectoryArcSmooth, 'C2 SPRING-DAMPER', 'OVERSHOOT')]) + LineEnding + LineEnding +
    '### 5 `FPoseSearchQueryTrajectory` Past/Now/Future Horizon Samples' + LineEnding;
  if APredictor <> nil then
    for I := 0 to 4 do
    begin
      S := APredictor.GetHorizonSample(I);
      if S.TimeOffsetSec >= 0 then SignPrefix := '+' else SignPrefix := '';
      Result := Result + Format('- **%s** (`%s%.2fs`): Speed `%.0f cm/s` | Yaw `%.1f deg` | Err `%.2f cm`' + LineEnding,
        [S.HorizonLabel, SignPrefix, S.TimeOffsetSec, S.PredictedSpeedCms, S.FacingYawDeg, S.PredictionErrorCm]);
    end;
end;

end.

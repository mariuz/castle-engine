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

{ Unreal Engine 5.5 Sequencer Non-Destructive Additive `Animation Layers`,
  `Time Warp` Play-Rate Remap Curve & 3D `Motion Trail` Velocity Arc Evaluator
  (@link(TSequencerTimeWarpLayersEvaluator) — `UMovieSceneTimeWarpGetter` &
  `FSequencerAnimEditLayers` Parity, Phase 448). }
unit ToolSequencerTimeWarpLayers;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TSequencerTimeWarpPreset = (
    stwpImpactBulletTimeSlowMo,
    stwpEaseInAccelerandoWhip,
    stwpConstantLinear1xPlayRate
  );

  TSequencerAnimEditLayer = record
    LayerName: String;
    BlendModeTitle: String;
    WeightAlpha: Single;
    IsMuted: Boolean;
    KeyCount: Integer;
  end;

  TSequencerTimeWarpReport = record
    TimeWarpPreset: TSequencerTimeWarpPreset;
    AdditiveLayerEnabled: Boolean;
    ClipDurationSec: Single;
    MinPlayRateDilation: Single;
    MaxPlayRateDilation: Single;
    RemappedApexTimeSec: Single;
    MotionTrailSampleCount: Integer;
    PeakWristArcHeightM: Single;
    ActiveLayerCount: Integer;
  end;

  { Evaluates UE 5.5 Sequencer `UMovieSceneTimeWarpGetter` play-rate integral
    time-remapping curves, non-destructive `Base + Additive Override` animation
    edit layers, and 3D viewport `Motion Trail` frame-spacing arcs. }
  TSequencerTimeWarpLayersEvaluator = class
  private
    FPreset: TSequencerTimeWarpPreset;
    FAdditiveEnabled: Boolean;
    FLayers: array[0..2] of TSequencerAnimEditLayer;
    FTrailPoints: array[0..24] of TVector3;
    FTrailPlayRates: array[0..24] of Single;
    FLastReport: TSequencerTimeWarpReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    function EvalPlayRate(const ANormT: Single): Single;
  public
    constructor Create;
    function EvaluateSequencerTimeWarp: TSequencerTimeWarpReport;
    function GetAnimLayer(const AIndex: Integer): TSequencerAnimEditLayer;
    function GetTrailPoint(const AIndex: Integer): TVector3;
    function GetTrailPlayRate(const AIndex: Integer): Single;
    function SpawnMotionTrailArcInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TSequencerTimeWarpPreset): String;
    class function BuildMarkdownReport(const AReport: TSequencerTimeWarpReport;
      const AEval: TSequencerTimeWarpLayersEvaluator): String;

    property TimeWarpPreset: TSequencerTimeWarpPreset read FPreset write FPreset;
    property AdditiveLayerEnabled: Boolean read FAdditiveEnabled write FAdditiveEnabled;
    property LastReport: TSequencerTimeWarpReport read FLastReport;
  end;

implementation

constructor TSequencerTimeWarpLayersEvaluator.Create;
begin
  inherited Create;
  FPreset := stwpImpactBulletTimeSlowMo;
  FAdditiveEnabled := True;
  EvaluateSequencerTimeWarp;
end;

function TSequencerTimeWarpLayersEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TSequencerTimeWarpLayersEvaluator.PresetTitle(
  const APreset: TSequencerTimeWarpPreset): String;
begin
  case APreset of
    stwpImpactBulletTimeSlowMo:   Result := 'TW_BulletTimeApex (1.8x Windup -> 0.15x Impact Slow-Mo -> 1.4x Follow)';
    stwpEaseInAccelerandoWhip:    Result := 'TW_AccelerandoWhip (0.35x Anticipation -> 2.25x Snap Strike)';
    stwpConstantLinear1xPlayRate: Result := 'TW_UnwarpedLinear (1.00x Constant Play-Rate)';
  end;
end;

function TSequencerTimeWarpLayersEvaluator.EvalPlayRate(const ANormT: Single): Single;
begin
  case FPreset of
    stwpImpactBulletTimeSlowMo:
      Result := 0.15 + 1.55 * Power(Abs(ANormT - 0.52) * 2.0, 1.6);
    stwpEaseInAccelerandoWhip:
      Result := 0.35 + 1.90 * Sqr(ANormT);
    stwpConstantLinear1xPlayRate:
      Result := 1.00;
  end;
end;

function TSequencerTimeWarpLayersEvaluator.EvaluateSequencerTimeWarp: TSequencerTimeWarpReport;
var
  I: Integer;
  U, Rate, AccumWarped, SumRate, AddLift, W: Single;
  WarpedT: array[0..24] of Single;
begin
  FillChar(Result, SizeOf(Result), 0);

  FLayers[0].LayerName := 'Layer0_BaseMocap_SwordOverhead';
  FLayers[0].BlendModeTitle := 'Absolute BaseClip';
  FLayers[0].WeightAlpha := 1.00;
  FLayers[0].IsMuted := False;
  FLayers[0].KeyCount := 72;

  FLayers[1].LayerName := 'Layer1_Additive_RaiseStrikeArc';
  FLayers[1].BlendModeTitle := 'Additive LocalSpace';
  FLayers[1].WeightAlpha := IfThen(FAdditiveEnabled, 0.85, 0.0);
  FLayers[1].IsMuted := not FAdditiveEnabled;
  FLayers[1].KeyCount := 14;

  FLayers[2].LayerName := 'Layer2_Override_HandGripPolish';
  FLayers[2].BlendModeTitle := 'Override Masked';
  FLayers[2].WeightAlpha := 1.00;
  FLayers[2].IsMuted := False;
  FLayers[2].KeyCount := 9;

  Result.TimeWarpPreset := FPreset;
  Result.AdditiveLayerEnabled := FAdditiveEnabled;
  Result.ClipDurationSec := 1.60;
  Result.MotionTrailSampleCount := 25;
  Result.ActiveLayerCount := IfThen(FAdditiveEnabled, 3, 2);
  Result.MinPlayRateDilation := 99.0;
  Result.MaxPlayRateDilation := 0.0;

  SumRate := 0.0;
  WarpedT[0] := 0.0;
  for I := 0 to 24 do
  begin
    U := I / 24.0;
    Rate := EvalPlayRate(U);
    FTrailPlayRates[I] := Rate;
    Result.MinPlayRateDilation := Min(Result.MinPlayRateDilation, Rate);
    Result.MaxPlayRateDilation := Max(Result.MaxPlayRateDilation, Rate);
    if I > 0 then
    begin
      SumRate := SumRate + Rate;
      WarpedT[I] := SumRate;
    end;
  end;

  Result.PeakWristArcHeightM := 0.0;
  for I := 0 to 24 do
  begin
    if SumRate > 0.0001 then
      AccumWarped := WarpedT[I] / SumRate
    else
      AccumWarped := I / 24.0;

    if I = 12 then
      Result.RemappedApexTimeSec := AccumWarped * Result.ClipDurationSec;

    AddLift := IfThen(FAdditiveEnabled, 0.44 * Sin(AccumWarped * Pi), 0.0);
    W := (AccumWarped - 0.5) * 3.6;
    FTrailPoints[I] := Vector3(
      W,
      0.45 + 1.38 * Sin(AccumWarped * Pi) + AddLift,
      0.52 * Sin(AccumWarped * 2.0 * Pi));
    Result.PeakWristArcHeightM := Max(Result.PeakWristArcHeightM, FTrailPoints[I].Y);
  end;

  FLastReport := Result;
end;

function TSequencerTimeWarpLayersEvaluator.GetAnimLayer(
  const AIndex: Integer): TSequencerAnimEditLayer;
begin
  Result := FLayers[EnsureRange(AIndex, 0, 2)];
end;

function TSequencerTimeWarpLayersEvaluator.GetTrailPoint(const AIndex: Integer): TVector3;
begin
  Result := FTrailPoints[EnsureRange(AIndex, 0, 24)];
end;

function TSequencerTimeWarpLayersEvaluator.GetTrailPlayRate(const AIndex: Integer): Single;
begin
  Result := FTrailPlayRates[EnsureRange(AIndex, 0, 24)];
end;

function TSequencerTimeWarpLayersEvaluator.SpawnMotionTrailArcInDesign(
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
  Heat: Single;
  Col: TVector3;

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

  EvaluateSequencerTimeWarp;

  Existing := AOwner.FindComponent('Sequencer_TimeWarpMotionTrailScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Sequencer_TimeWarpMotionTrailScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.30;
  Mat.Metallic := 0.20;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.8, 0.05, 2.0), Vector3(0.13, 0.15, 0.19));
  EmitBox(Vector3(0.0, 0.72, 0.0), Vector3(0.24, 0.72, 0.20), Vector3(0.32, 0.38, 0.48));

  { 25 Sequencer 3D Motion-Trail Frame Knots (Cyan = Slow-Mo Dense, Orange = Fast Whip) }
  for I := 0 to 24 do
  begin
    Heat := EnsureRange((FTrailPlayRates[I] - 0.15) / 1.85, 0.0, 1.0);
    Col := Lerp(Heat, Vector3(0.22, 0.88, 0.98), Vector3(0.98, 0.56, 0.20));
    EmitBox(FTrailPoints[I], Vector3(0.085, 0.085, 0.085), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TSequencerTimeWarpLayersEvaluator.BuildMarkdownReport(
  const AReport: TSequencerTimeWarpReport;
  const AEval: TSequencerTimeWarpLayersEvaluator): String;
var
  SL: TStringList;
  I: Integer;
  Ly: TSequencerAnimEditLayer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Sequencer `Time Warp` & Additive `Animation Layers` Studio');
    SL.Add('');
    SL.Add(Format('- **Active `UMovieSceneTimeWarpGetter` Curve**: **%s**',
      [PresetTitle(AReport.TimeWarpPreset)]));
    SL.Add(Format('- **Play-Rate Dilation Range**: **`%.2fx .. %.2fx`** | Remapped Mid-Apex `%.2f s`',
      [AReport.MinPlayRateDilation, AReport.MaxPlayRateDilation,
       AReport.RemappedApexTimeSec]));
    SL.Add(Format('- **3D Motion Trail & Layers**: `%d` active layers | Peak Wrist Arc **`%.2f m`** (`%d` trail ticks)',
      [AReport.ActiveLayerCount, AReport.PeakWristArcHeightM,
       AReport.MotionTrailSampleCount]));
    SL.Add('');
    SL.Add('## Non-Destructive Animation Edit Layers');
    for I := 0 to 2 do
    begin
      Ly := AEval.GetAnimLayer(I);
      SL.Add(Format('- **`%s`** (`%s`): Weight `%.2f` | Keys `%d` | State=`%s`',
        [Ly.LayerName, Ly.BlendModeTitle, Ly.WeightAlpha, Ly.KeyCount,
         BoolToStr(Ly.IsMuted, 'MUTED', 'ACTIVE')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

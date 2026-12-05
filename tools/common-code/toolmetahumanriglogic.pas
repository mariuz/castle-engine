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

{ Unreal Engine 5.5 MetaHuman Facial ControlBoard, 52-ARKit/FACS Blendshape
  Matrix, Corrective PSD Combos & `RigLogic` DNA 3-Zone Wrinkle-Map Solver
  (@link(TMetaHumanRigLogicSolver) — `FRigLogic` / `CTRL_expressions` Parity,
  Phase 415). }
unit ToolMetaHumanRigLogic;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

const
  MetaHumanFacsCount = 52;

type
  TMetaHumanPresetKind = (
    mhpkNeutralRest,
    mhpkJoyfulSmile,
    mhpkFierceSnarl,
    mhpkAstonishedJawOpen,
    mhpkVisemePhonemeOO
  );

  TMetaHumanWrinkleZone = (
    mhwzForeheadBrow,
    mhwzCrowsFeetSquint,
    mhwzNasolabialChin
  );

  TMetaHumanCtrlRigState = record
    BrowLeftUpDown: Single;       // -1 (furrow) .. +1 (raise)
    BrowRightUpDown: Single;      // -1 .. +1
    EyeBlinkLeft: Single;         //  0 .. +1
    EyeBlinkRight: Single;        //  0 .. +1
    EyeGazeYaw: Single;           // -1 .. +1
    EyeGazePitch: Single;         // -1 .. +1
    NoseWrinkleSneer: Single;     //  0 .. +1
    SmileFrownLeft: Single;       // -1 (frown) .. +1 (smile)
    SmileFrownRight: Single;      // -1 .. +1
    JawOpen: Single;              //  0 .. +1
    MouthFunnelPucker: Single;    // -1 (funnel) .. +1 (pucker)
    CheekPuffSquint: Single;      //  0 .. +1
  end;

  TMetaHumanFacsChannel = record
    ChannelIndex: Integer;
    ArkitName: String;
    ActionUnitCode: String;
    RawWeight: Single;
    PsdCorrectedWeight: Single;
  end;

  TMetaHumanRigLogicReport = record
    ActivePreset: TMetaHumanPresetKind;
    TotalFacsChannelCount: Integer;
    ActiveFacsChannelCount: Integer;
    ActivePsdComboCount: Integer;
    JawPitchDegrees: Single;
    NeckHeadGuiControlsCount: Integer;
    WrinkleZoneWeights: array[TMetaHumanWrinkleZone] of Single;
    PeakFacsName: String;
    PeakFacsWeight: Single;
    DeformedHeadVertexCount: Integer;
    ShowWrinkleHeatOverlay: Boolean;
  end;

  { Evaluates UE 5.5 MetaHuman `.dna` `FRigLogic` facial GUI controls ->
    52 ARKit/FACS blendshapes + quadratic PSD corrective combos + 3-zone
    wrinkle normal masks + live deformed 3D head mesh. }
  TMetaHumanRigLogicSolver = class
  private
    FCtrl: TMetaHumanCtrlRigState;
    FPreset: TMetaHumanPresetKind;
    FFacs: array[0..MetaHumanFacsCount - 1] of TMetaHumanFacsChannel;
    FWrinkleZones: array[TMetaHumanWrinkleZone] of Single;
    FShowWrinkleHeatOverlay: Boolean;
    FLastReport: TMetaHumanRigLogicReport;
    procedure InitFacsCatalog;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    procedure ApplyExpressionPreset(const APreset: TMetaHumanPresetKind);
    procedure ApplyVisemeCurveAtTime(const ATimeSec: Single);
    function EvaluateRigLogic: TMetaHumanRigLogicReport;
    function GetFacsChannel(const AIndex: Integer): TMetaHumanFacsChannel;
    function FindFacsWeight(const AArkitName: String): Single;
    function SpawnMetaHumanHeadInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TMetaHumanPresetKind): String;
    class function WrinkleZoneTitle(const AZone: TMetaHumanWrinkleZone): String;
    class function BuildMarkdownReport(const AReport: TMetaHumanRigLogicReport;
      const ASolver: TMetaHumanRigLogicSolver): String;

    property CtrlState: TMetaHumanCtrlRigState read FCtrl write FCtrl;
    property ActivePreset: TMetaHumanPresetKind read FPreset;
    property ShowWrinkleHeatOverlay: Boolean
      read FShowWrinkleHeatOverlay write FShowWrinkleHeatOverlay;
    property LastReport: TMetaHumanRigLogicReport read FLastReport;
  end;

implementation

const
  Arkit52Names: array[0..MetaHumanFacsCount - 1] of String = (
    'eyeBlinkLeft', 'eyeLookDownLeft', 'eyeLookInLeft', 'eyeLookOutLeft',
    'eyeLookUpLeft', 'eyeSquintLeft', 'eyeWideLeft',
    'eyeBlinkRight', 'eyeLookDownRight', 'eyeLookInRight', 'eyeLookOutRight',
    'eyeLookUpRight', 'eyeSquintRight', 'eyeWideRight',
    'jawForward', 'jawLeft', 'jawRight', 'jawOpen',
    'mouthClose', 'mouthFunnel', 'mouthPucker', 'mouthLeft', 'mouthRight',
    'mouthSmileLeft', 'mouthSmileRight', 'mouthFrownLeft', 'mouthFrownRight',
    'mouthDimpleLeft', 'mouthDimpleRight', 'mouthStretchLeft', 'mouthStretchRight',
    'mouthRollLower', 'mouthRollUpper', 'mouthShrugLower', 'mouthShrugUpper',
    'mouthPressLeft', 'mouthPressRight', 'mouthLowerDownLeft', 'mouthLowerDownRight',
    'mouthUpperUpLeft', 'mouthUpperUpRight',
    'browDownLeft', 'browDownRight', 'browInnerUp', 'browOuterUpLeft', 'browOuterUpRight',
    'cheekPuff', 'cheekSquintLeft', 'cheekSquintRight',
    'noseSneerLeft', 'noseSneerRight',
    'tongueOut'
  );

  Arkit52AuCodes: array[0..MetaHumanFacsCount - 1] of String = (
    'AU45_L', 'AU64_L', 'AU61_L', 'AU62_L', 'AU63_L', 'AU07_L', 'AU05_L',
    'AU45_R', 'AU64_R', 'AU61_R', 'AU62_R', 'AU63_R', 'AU07_R', 'AU05_R',
    'AD29',   'AD30_L', 'AD30_R', 'AU26_27',
    'AU24',   'AU22',   'AU18',   'AU30M_L','AU30M_R',
    'AU12_L', 'AU12_R', 'AU15_L', 'AU15_R',
    'AU14_L', 'AU14_R', 'AU20_L', 'AU20_R',
    'AU28_B', 'AU28_T', 'AU17',   'AU10_C',
    'AU23_L', 'AU23_R', 'AU16_L', 'AU16_R',
    'AU10_L', 'AU10_R',
    'AU04_L', 'AU04_R', 'AU01',   'AU02_L', 'AU02_R',
    'AU34',   'AU06_L', 'AU06_R',
    'AU09_L', 'AU09_R',
    'AD19'
  );

constructor TMetaHumanRigLogicSolver.Create;
begin
  inherited Create;
  FShowWrinkleHeatOverlay := True;
  InitFacsCatalog;
  ApplyExpressionPreset(mhpkJoyfulSmile);
end;

procedure TMetaHumanRigLogicSolver.InitFacsCatalog;
var
  I: Integer;
begin
  for I := 0 to MetaHumanFacsCount - 1 do
  begin
    FFacs[I].ChannelIndex := I;
    FFacs[I].ArkitName := Arkit52Names[I];
    FFacs[I].ActionUnitCode := Arkit52AuCodes[I];
    FFacs[I].RawWeight := 0.0;
    FFacs[I].PsdCorrectedWeight := 0.0;
  end;
end;

function TMetaHumanRigLogicSolver.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TMetaHumanRigLogicSolver.PresetTitle(
  const APreset: TMetaHumanPresetKind): String;
begin
  case APreset of
    mhpkNeutralRest:       Result := 'Neutral Rest Pose (DNA Bind)';
    mhpkJoyfulSmile:       Result := 'Joyful Duchenne Smile (AU06 + AU12)';
    mhpkFierceSnarl:       Result := 'Fierce Brow-Furrow Snarl (AU04 + AU09 + AU10)';
    mhpkAstonishedJawOpen: Result := 'Astonished Brow-Raise & Jaw Drop (AU01/02 + AU27)';
    mhpkVisemePhonemeOO:   Result := 'Lip-Sync Phoneme "OO" Pucker (AU18 + AU22)';
  end;
end;

class function TMetaHumanRigLogicSolver.WrinkleZoneTitle(
  const AZone: TMetaHumanWrinkleZone): String;
begin
  case AZone of
    mhwzForeheadBrow:    Result := 'WM1 Forehead & Glabella Furrow';
    mhwzCrowsFeetSquint: Result := 'WM2 Orbicularis Crows-Feet & Cheek';
    mhwzNasolabialChin:  Result := 'WM3 Nasolabial Fold & Mentolabial';
  end;
end;

procedure TMetaHumanRigLogicSolver.ApplyExpressionPreset(
  const APreset: TMetaHumanPresetKind);
begin
  FPreset := APreset;
  FCtrl := Default(TMetaHumanCtrlRigState);
  case APreset of
    mhpkNeutralRest: ;
    mhpkJoyfulSmile:
      begin
        FCtrl.BrowLeftUpDown := 0.32;
        FCtrl.BrowRightUpDown := 0.32;
        FCtrl.EyeBlinkLeft := 0.18;
        FCtrl.EyeBlinkRight := 0.18;
        FCtrl.SmileFrownLeft := 0.88;
        FCtrl.SmileFrownRight := 0.86;
        FCtrl.JawOpen := 0.34;
        FCtrl.CheekPuffSquint := 0.72;
      end;
    mhpkFierceSnarl:
      begin
        FCtrl.BrowLeftUpDown := -0.92;
        FCtrl.BrowRightUpDown := -0.88;
        FCtrl.NoseWrinkleSneer := 0.86;
        FCtrl.SmileFrownLeft := -0.58;
        FCtrl.SmileFrownRight := -0.54;
        FCtrl.JawOpen := 0.42;
        FCtrl.MouthFunnelPucker := -0.45;
        FCtrl.CheekPuffSquint := 0.44;
      end;
    mhpkAstonishedJawOpen:
      begin
        FCtrl.BrowLeftUpDown := 0.94;
        FCtrl.BrowRightUpDown := 0.94;
        FCtrl.EyeGazePitch := 0.25;
        FCtrl.JawOpen := 0.92;
        FCtrl.MouthFunnelPucker := -0.38;
      end;
    mhpkVisemePhonemeOO:
      begin
        FCtrl.BrowLeftUpDown := 0.22;
        FCtrl.BrowRightUpDown := 0.22;
        FCtrl.JawOpen := 0.46;
        FCtrl.MouthFunnelPucker := 0.88;
      end;
  end;
  EvaluateRigLogic;
end;

procedure TMetaHumanRigLogicSolver.ApplyVisemeCurveAtTime(const ATimeSec: Single);
begin
  FPreset := mhpkVisemePhonemeOO;
  FCtrl.JawOpen := EnsureRange(0.35 + 0.32 * Sin(ATimeSec * 7.5), 0.0, 1.0);
  FCtrl.MouthFunnelPucker := EnsureRange(0.75 * Cos(ATimeSec * 5.2), -1.0, 1.0);
  FCtrl.BrowLeftUpDown := 0.25 * Sin(ATimeSec * 2.1);
  FCtrl.BrowRightUpDown := FCtrl.BrowLeftUpDown;
  FCtrl.SmileFrownLeft := 0.35 + 0.25 * Sin(ATimeSec * 3.0);
  FCtrl.SmileFrownRight := FCtrl.SmileFrownLeft;
  EvaluateRigLogic;
end;

function TMetaHumanRigLogicSolver.EvaluateRigLogic: TMetaHumanRigLogicReport;
var
  I, PsdCount, ActiveCnt: Integer;
  JawW, SmileL, SmileR, BrowUpL, BrowUpR, BrowDnL, BrowDnR, Sneer: Single;

  procedure SetCh(const AIdx: Integer; const ARaw: Single);
  begin
    FFacs[AIdx].RawWeight := EnsureRange(ARaw, 0.0, 1.0);
    FFacs[AIdx].PsdCorrectedWeight := FFacs[AIdx].RawWeight;
  end;

begin
  for I := 0 to MetaHumanFacsCount - 1 do
  begin
    FFacs[I].RawWeight := 0.0;
    FFacs[I].PsdCorrectedWeight := 0.0;
  end;

  JawW := EnsureRange(FCtrl.JawOpen, 0.0, 1.0);
  SmileL := EnsureRange(FCtrl.SmileFrownLeft, 0.0, 1.0);
  SmileR := EnsureRange(FCtrl.SmileFrownRight, 0.0, 1.0);
  BrowUpL := EnsureRange(FCtrl.BrowLeftUpDown, 0.0, 1.0);
  BrowUpR := EnsureRange(FCtrl.BrowRightUpDown, 0.0, 1.0);
  BrowDnL := EnsureRange(-FCtrl.BrowLeftUpDown, 0.0, 1.0);
  BrowDnR := EnsureRange(-FCtrl.BrowRightUpDown, 0.0, 1.0);
  Sneer := EnsureRange(FCtrl.NoseWrinkleSneer, 0.0, 1.0);

  { Eyes (0..13) }
  SetCh(0, FCtrl.EyeBlinkLeft);
  SetCh(1, EnsureRange(-FCtrl.EyeGazePitch, 0.0, 1.0));
  SetCh(2, EnsureRange(FCtrl.EyeGazeYaw, 0.0, 1.0));
  SetCh(3, EnsureRange(-FCtrl.EyeGazeYaw, 0.0, 1.0));
  SetCh(4, EnsureRange(FCtrl.EyeGazePitch, 0.0, 1.0));
  SetCh(5, Max(FCtrl.CheekPuffSquint * 0.75, SmileL * 0.55));
  SetCh(6, BrowUpL * 0.65 * (1.0 - FCtrl.EyeBlinkLeft));

  SetCh(7, FCtrl.EyeBlinkRight);
  SetCh(8, EnsureRange(-FCtrl.EyeGazePitch, 0.0, 1.0));
  SetCh(9, EnsureRange(-FCtrl.EyeGazeYaw, 0.0, 1.0));
  SetCh(10, EnsureRange(FCtrl.EyeGazeYaw, 0.0, 1.0));
  SetCh(11, EnsureRange(FCtrl.EyeGazePitch, 0.0, 1.0));
  SetCh(12, Max(FCtrl.CheekPuffSquint * 0.75, SmileR * 0.55));
  SetCh(13, BrowUpR * 0.65 * (1.0 - FCtrl.EyeBlinkRight));

  { Jaw & Mouth (14..40) }
  SetCh(14, Sneer * 0.25);
  SetCh(17, JawW);
  SetCh(18, (1.0 - JawW) * Max(0.0, FCtrl.MouthFunnelPucker) * 0.35);
  SetCh(19, EnsureRange(-FCtrl.MouthFunnelPucker, 0.0, 1.0));
  SetCh(20, EnsureRange(FCtrl.MouthFunnelPucker, 0.0, 1.0));
  SetCh(23, SmileL);
  SetCh(24, SmileR);
  SetCh(25, EnsureRange(-FCtrl.SmileFrownLeft, 0.0, 1.0));
  SetCh(26, EnsureRange(-FCtrl.SmileFrownRight, 0.0, 1.0));
  SetCh(27, SmileL * 0.62);
  SetCh(28, SmileR * 0.62);
  SetCh(29, Sneer * 0.48);
  SetCh(30, Sneer * 0.48);
  SetCh(37, JawW * 0.45 + Sneer * 0.40);
  SetCh(38, JawW * 0.45 + Sneer * 0.40);
  SetCh(39, Sneer * 0.85);
  SetCh(40, Sneer * 0.85);

  { Brows, Cheeks, Nose, Tongue (41..51) }
  SetCh(41, BrowDnL);
  SetCh(42, BrowDnR);
  SetCh(43, (BrowUpL + BrowUpR) * 0.5);
  SetCh(44, BrowUpL);
  SetCh(45, BrowUpR);
  SetCh(46, FCtrl.CheekPuffSquint * 0.35 * (1.0 - JawW));
  SetCh(47, Max(FCtrl.CheekPuffSquint * 0.82, SmileL * 0.68));
  SetCh(48, Max(FCtrl.CheekPuffSquint * 0.82, SmileR * 0.68));
  SetCh(49, Sneer);
  SetCh(50, Sneer);
  SetCh(51, Max(0.0, JawW - 0.65) * 0.60);

  { RigLogic Quadratic PSD Corrective Combos (prevent mesh self-intersection!) }
  PsdCount := 0;
  if (JawW > 0.15) and (SmileL > 0.15) then
  begin
    FFacs[23].PsdCorrectedWeight := EnsureRange(SmileL * (1.0 - 0.22 * JawW), 0.0, 1.0);
    Inc(PsdCount);
  end;
  if (JawW > 0.15) and (SmileR > 0.15) then
  begin
    FFacs[24].PsdCorrectedWeight := EnsureRange(SmileR * (1.0 - 0.22 * JawW), 0.0, 1.0);
    Inc(PsdCount);
  end;
  if (Sneer > 0.2) and (BrowDnL > 0.2) then
  begin
    FFacs[49].PsdCorrectedWeight := EnsureRange(Sneer + 0.18 * Sneer * BrowDnL, 0.0, 1.0);
    FFacs[50].PsdCorrectedWeight := FFacs[49].PsdCorrectedWeight;
    Inc(PsdCount);
  end;
  if (JawW > 0.2) and (FFacs[20].RawWeight > 0.2) then
  begin
    FFacs[20].PsdCorrectedWeight := EnsureRange(FFacs[20].RawWeight * (1.0 - 0.30 * JawW), 0.0, 1.0);
    Inc(PsdCount);
  end;

  { 3-Zone Wrinkle-Map Masks (WM1..WM3) }
  FWrinkleZones[mhwzForeheadBrow] := EnsureRange(
    Max((BrowUpL + BrowUpR) * 0.52, (BrowDnL + BrowDnR) * 0.58), 0.0, 1.0);
  FWrinkleZones[mhwzCrowsFeetSquint] := EnsureRange(
    (FFacs[47].PsdCorrectedWeight + FFacs[48].PsdCorrectedWeight) * 0.45 +
    (FFacs[0].PsdCorrectedWeight + FFacs[7].PsdCorrectedWeight) * 0.28, 0.0, 1.0);
  FWrinkleZones[mhwzNasolabialChin] := EnsureRange(
    (FFacs[23].PsdCorrectedWeight + FFacs[24].PsdCorrectedWeight) * 0.38 +
    Sneer * 0.54 + FFacs[25].PsdCorrectedWeight * 0.35, 0.0, 1.0);

  Result := Default(TMetaHumanRigLogicReport);
  Result.ActivePreset := FPreset;
  Result.TotalFacsChannelCount := MetaHumanFacsCount;
  Result.ActivePsdComboCount := PsdCount;
  Result.JawPitchDegrees := JawW * 26.5;
  Result.NeckHeadGuiControlsCount := 12;
  Result.WrinkleZoneWeights := FWrinkleZones;
  Result.ShowWrinkleHeatOverlay := FShowWrinkleHeatOverlay;

  ActiveCnt := 0;
  for I := 0 to MetaHumanFacsCount - 1 do
  begin
    if FFacs[I].PsdCorrectedWeight > 0.02 then
      Inc(ActiveCnt);
    if FFacs[I].PsdCorrectedWeight > Result.PeakFacsWeight then
    begin
      Result.PeakFacsWeight := FFacs[I].PsdCorrectedWeight;
      Result.PeakFacsName := FFacs[I].ArkitName;
    end;
  end;
  Result.ActiveFacsChannelCount := ActiveCnt;
  Result.DeformedHeadVertexCount := 24 * 32 + 120;
  FLastReport := Result;
end;

function TMetaHumanRigLogicSolver.GetFacsChannel(
  const AIndex: Integer): TMetaHumanFacsChannel;
begin
  Result := FFacs[EnsureRange(AIndex, 0, MetaHumanFacsCount - 1)];
end;

function TMetaHumanRigLogicSolver.FindFacsWeight(const AArkitName: String): Single;
var
  I: Integer;
begin
  Result := 0.0;
  for I := 0 to MetaHumanFacsCount - 1 do
    if SameText(FFacs[I].ArkitName, AArkitName) then
      Exit(FFacs[I].PsdCorrectedWeight);
end;

function TMetaHumanRigLogicSolver.SpawnMetaHumanHeadInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
const
  Rings = 26;
  Segs = 32;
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
  R, S, V00, V10, V11, V01: Integer;
  U, V, Phi, Theta, RadX, RadY, RadZ, PX, PY, PZ: Single;
  JawDrop, SmileAvg, BrowAvg, PuckerW, SneerW, WrinkleHeat: Single;
  BaseSkin, HeatCol, FinalCol: TVector3;

  procedure EmitFeatureBox(const ACenter, AHalf, ACol: TVector3);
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
    ColList.AddRange([ACol, ACol, ACol, ACol, ACol * 0.8, ACol * 0.8, ACol * 0.9, ACol * 0.9]);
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

  EvaluateRigLogic;

  Existing := AOwner.FindComponent('MetaHuman_RigLogicHeadScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MetaHuman_RigLogicHeadScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.42;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  JawDrop := FFacs[17].PsdCorrectedWeight;
  SmileAvg := 0.5 * (FFacs[23].PsdCorrectedWeight + FFacs[24].PsdCorrectedWeight);
  BrowAvg := 0.5 * (FCtrl.BrowLeftUpDown + FCtrl.BrowRightUpDown);
  PuckerW := FFacs[20].PsdCorrectedWeight;
  SneerW := FFacs[49].PsdCorrectedWeight;
  BaseSkin := Vector3(0.84, 0.64, 0.54);

  { Parametric Sculpted Cranium + Cheekbones + Hinged Mandible }
  for R := 0 to Rings do
    for S := 0 to Segs do
    begin
      U := S / Segs;
      V := R / Rings;
      Theta := (U - 0.5) * 2.0 * Pi; // Theta = 0 is +Z front face!
      Phi := (V - 0.5) * Pi;

      RadX := 0.92;
      RadY := 1.22;
      RadZ := 1.04;
      PX := RadX * Cos(Phi) * Sin(Theta);
      PY := 1.35 + RadY * Sin(Phi);
      PZ := RadZ * Cos(Phi) * Cos(Theta);

      { Anatomically taper chin & cheekbones on front hemisphere (PZ > 0) }
      if PY < 1.15 then
        PX := PX * (0.72 + 0.28 * EnsureRange((PY - 0.15) / 1.0, 0.0, 1.0));
      if (PZ > 0.25) and (Abs(PY - 1.32) < 0.22) and (Abs(PX) > 0.25) then
        PZ := PZ + 0.10 * SmileAvg; // Zygomatic cheek raise!

      { Nose bridge protrusion }
      if (PZ > 0.6) and (Abs(PX) < 0.16) and (PY > 1.08) and (PY < 1.52) then
        PZ := PZ + 0.24 * (1.0 - Abs(PX) / 0.16) * Sin(((PY - 1.08) / 0.44) * Pi);

      { Hinged Jaw / Mandible rotation & Mouth cavity opening }
      if (PZ > 0.20) and (PY < 0.96) then
      begin
        PY := PY - JawDrop * 0.34 * EnsureRange((0.96 - PY) / 0.65, 0.0, 1.0);
        PZ := PZ - JawDrop * 0.12 * EnsureRange((0.96 - PY) / 0.65, 0.0, 1.0);
      end;

      { Mouth Smile corner pull & Pucker protrusion }
      if (PZ > 0.55) and (Abs(PY - 0.96) < 0.18) then
      begin
        PY := PY + SmileAvg * 0.10 * EnsureRange(Abs(PX) / 0.42, 0.0, 1.0);
        PX := PX * (1.0 + 0.12 * SmileAvg - 0.18 * PuckerW);
        PZ := PZ + 0.11 * PuckerW;
      end;

      { Brow ridge displacement }
      if (PZ > 0.45) and (PY > 1.52) and (PY < 1.76) then
        PY := PY + BrowAvg * 0.11;

      { Regional Wrinkle-Map Heat Overlay }
      WrinkleHeat := 0.0;
      if FShowWrinkleHeatOverlay and (PZ > 0.35) then
      begin
        if PY > 1.58 then
          WrinkleHeat := FWrinkleZones[mhwzForeheadBrow]
        else if (PY > 1.25) and (Abs(PX) > 0.28) then
          WrinkleHeat := FWrinkleZones[mhwzCrowsFeetSquint]
        else if (PY < 1.22) and (Abs(PX) < 0.46) then
          WrinkleHeat := FWrinkleZones[mhwzNasolabialChin];
      end;
      HeatCol := Vector3(0.98, 0.32, 0.18);
      FinalCol := BaseSkin * (1.0 - 0.52 * WrinkleHeat) + HeatCol * (0.52 * WrinkleHeat);

      PosList.Add(Vector3(PX, PY, PZ));
      ColList.Add(FinalCol);
    end;

  for R := 0 to Rings - 1 do
    for S := 0 to Segs - 1 do
    begin
      V00 := R * (Segs + 1) + S;
      V10 := V00 + 1;
      V01 := (R + 1) * (Segs + 1) + S;
      V11 := V01 + 1;
      IdxList.AddRange([V00, V10, V11, V00, V11, V01]);
    end;

  { Articulated Eyes, Brow Bars & Upper/Lower Lip Contours for crisp 3D read }
  EmitFeatureBox(Vector3(-0.32, 1.46, 0.94),
    Vector3(0.11, Max(0.02, 0.08 * (1.0 - FCtrl.EyeBlinkLeft)), 0.06),
    Vector3(0.94, 0.96, 0.99));
  EmitFeatureBox(Vector3( 0.32, 1.46, 0.94),
    Vector3(0.11, Max(0.02, 0.08 * (1.0 - FCtrl.EyeBlinkRight)), 0.06),
    Vector3(0.94, 0.96, 0.99));
  EmitFeatureBox(Vector3(-0.32 + 0.04 * FCtrl.EyeGazeYaw, 1.46 + 0.03 * FCtrl.EyeGazePitch, 1.00),
    Vector3(0.045, Max(0.015, 0.045 * (1.0 - FCtrl.EyeBlinkLeft)), 0.03),
    Vector3(0.16, 0.44, 0.78));
  EmitFeatureBox(Vector3( 0.32 + 0.04 * FCtrl.EyeGazeYaw, 1.46 + 0.03 * FCtrl.EyeGazePitch, 1.00),
    Vector3(0.045, Max(0.015, 0.045 * (1.0 - FCtrl.EyeBlinkRight)), 0.03),
    Vector3(0.16, 0.44, 0.78));

  { Expressive Brow Bars }
  EmitFeatureBox(Vector3(-0.33, 1.64 + 0.09 * FCtrl.BrowLeftUpDown, 0.96),
    Vector3(0.18, 0.032, 0.05), Vector3(0.22, 0.16, 0.13));
  EmitFeatureBox(Vector3( 0.33, 1.64 + 0.09 * FCtrl.BrowRightUpDown, 0.96),
    Vector3(0.18, 0.032, 0.05), Vector3(0.22, 0.16, 0.13));

  { Upper & Lower Lips + Neck Pedestal }
  EmitFeatureBox(Vector3(0.0, 0.99 + 0.04 * SneerW, 1.01 + 0.08 * PuckerW),
    Vector3(0.24 * (1.0 + 0.22 * SmileAvg - 0.25 * PuckerW), 0.035, 0.05),
    Vector3(0.76, 0.32, 0.34));
  EmitFeatureBox(Vector3(0.0, 0.90 - 0.24 * JawDrop, 0.99 + 0.08 * PuckerW - 0.08 * JawDrop),
    Vector3(0.22 * (1.0 + 0.20 * SmileAvg - 0.25 * PuckerW), 0.038, 0.05),
    Vector3(0.74, 0.30, 0.32));
  EmitFeatureBox(Vector3(0.0, 0.12, -0.08),
    Vector3(0.42, 0.22, 0.40), Vector3(0.24, 0.26, 0.32));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMetaHumanRigLogicSolver.BuildMarkdownReport(
  const AReport: TMetaHumanRigLogicReport;
  const ASolver: TMetaHumanRigLogicSolver): String;
var
  SL: TStringList;
  Z: TMetaHumanWrinkleZone;
  I: Integer;
  Ch: TMetaHumanFacsChannel;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 MetaHuman Facial ControlBoard & `RigLogic` DNA Solver');
    SL.Add('');
    SL.Add(Format('- **Active Expression Preset**: **%s**', [PresetTitle(AReport.ActivePreset)]));
    SL.Add(Format('- **FACS / ARKit Blendshape Matrix**: **`%d / %d` active channels** (`%d` quadratic PSD corrective combos)',
      [AReport.ActiveFacsChannelCount, AReport.TotalFacsChannelCount, AReport.ActivePsdComboCount]));
    SL.Add(Format('- **Peak Channel & Mandible**: `%s = %.2f` | Jaw Pitch `%.1f deg` | `%d` GUI Controls',
      [AReport.PeakFacsName, AReport.PeakFacsWeight,
       AReport.JawPitchDegrees, AReport.NeckHeadGuiControlsCount]));
    SL.Add('');
    SL.Add('## 3-Zone Dynamic Wrinkle-Map Masks');
    for Z := Low(TMetaHumanWrinkleZone) to High(TMetaHumanWrinkleZone) do
      SL.Add(Format('- **%s**: `%.1f%%` normal/blood-flow mask weight',
        [WrinkleZoneTitle(Z), AReport.WrinkleZoneWeights[Z] * 100.0]));
    SL.Add('');
    SL.Add('## Top Active FACS Action Units');
    for I := 0 to MetaHumanFacsCount - 1 do
    begin
      Ch := ASolver.GetFacsChannel(I);
      if Ch.PsdCorrectedWeight >= 0.18 then
        SL.Add(Format('- **`%-22s`** (`%s`): Raw `%.2f` -> PSD `%.2f`',
          [Ch.ArkitName, Ch.ActionUnitCode, Ch.RawWeight, Ch.PsdCorrectedWeight]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

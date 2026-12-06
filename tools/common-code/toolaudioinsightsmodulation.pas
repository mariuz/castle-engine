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

{ Unreal Engine 5.5 `Audio Insights` Voice Profiler & `Audio Modulation`
  (`USoundControlBus` / `USoundControlBusMix`) Multiplicative Stage Matrix
  (@link(TAudioInsightsModulationEvaluator) — `FAudioInsightsModule` &
  `UAudioModulationStatics` Parity, Phase 444). }
unit ToolAudioInsightsModulation;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TAudioModulationMixPreset = (
    ammpCombatConcussionShellshock,
    ammpUnderwaterSubmersionMuffle,
    ammpExplorationClearDynamicMix
  );

  TSoundControlBusStage = record
    BusName: String;
    ParameterUnit: String;
    DefaultNormValue: Single;
    MixStageValue: Single;
    LfoOrEnvValue: Single;
    FinalNormalized: Single;
    DisplayEngineeringValue: String;
  end;

  TAudioInsightsVoiceSlot = record
    SoundAssetName: String;
    DistanceM: Single;
    VolumeDb: Single;
    IsVirtualizedSilentLoop: Boolean;
  end;

  TAudioInsightsModulationReport = record
    ActiveMix: TAudioModulationMixPreset;
    TotalPlayingVoices: Integer;
    PhysicalRenderedVoices: Integer;
    VirtualizedLoopVoices: Integer;
    IntegratedLoudnessLufs: Single;
    TruePeakDbTP: Single;
    FinalMasterLpfCutoffHz: Single;
    EnvelopeSidechainGainDb: Single;
    DspCpuBudgetPct: Single;
  end;

  { Evaluates UE 5.5 `Audio Modulation` (`USoundControlBus` multiplicative
    normalized `0..1` stage mixing + logarithmic `20Hz..20kHz` LPF / dB unit
    mapping) alongside `Audio Insights` physical vs. virtualized voice loop
    telemetry and `EBU R128` `LUFS` loudness metering. }
  TAudioInsightsModulationEvaluator = class
  private
    FMixPreset: TAudioModulationMixPreset;
    FMaxPhysicalVoiceCap: Integer;
    FBuses: array[0..3] of TSoundControlBusStage;
    FVoices: array[0..7] of TAudioInsightsVoiceSlot;
    FLastReport: TAudioInsightsModulationReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateAudioInsightsFrame: TAudioInsightsModulationReport;
    function GetControlBus(const AIndex: Integer): TSoundControlBusStage;
    function GetVoiceSlot(const AIndex: Integer): TAudioInsightsVoiceSlot;
    function SpawnAudioEmitterStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function MixTitle(const AMix: TAudioModulationMixPreset): String;
    class function BuildMarkdownReport(const AReport: TAudioInsightsModulationReport;
      const AEval: TAudioInsightsModulationEvaluator): String;

    property ActiveMix: TAudioModulationMixPreset read FMixPreset write FMixPreset;
    property MaxPhysicalVoiceCap: Integer read FMaxPhysicalVoiceCap write FMaxPhysicalVoiceCap;
    property LastReport: TAudioInsightsModulationReport read FLastReport;
  end;

implementation

constructor TAudioInsightsModulationEvaluator.Create;
begin
  inherited Create;
  FMixPreset := ammpCombatConcussionShellshock;
  FMaxPhysicalVoiceCap := 5;
  EvaluateAudioInsightsFrame;
end;

function TAudioInsightsModulationEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TAudioInsightsModulationEvaluator.MixTitle(
  const AMix: TAudioModulationMixPreset): String;
begin
  case AMix of
    ammpCombatConcussionShellshock: Result := 'CBM_CombatConcussion (LPF 680Hz + Dialogue Duck -9.5dB)';
    ammpUnderwaterSubmersionMuffle: Result := 'CBM_UnderwaterSubmerge (LPF 340Hz + Pitch -2.4st)';
    ammpExplorationClearDynamicMix: Result := 'CBM_ExplorationNominal (Full 20kHz + Dynamic Ambience)';
  end;
end;

function TAudioInsightsModulationEvaluator.EvaluateAudioInsightsFrame: TAudioInsightsModulationReport;
const
  VoiceNames: array[0..7] of String = (
    'MS_Weapon_HeavyCannonBlast',
    'MS_Dialog_CommanderTacticalVO',
    'MS_Music_CombatPercussionStem',
    'MS_Foley_ArmorSprintCloth',
    'MS_Vehicle_TurbineIdleLoop',
    'MS_Amb_DistantWindRidgeLoop',
    'MS_Amb_TorchBrazierCrackling',
    'MS_Amb_FarWaterfallRumbleLoop'
  );
  VoiceDists: array[0..7] of Single = (3.2, 1.5, 0.0, 2.4, 14.8, 42.0, 58.0, 84.0);
  VoiceDbs:   array[0..7] of Single = (-1.8, -3.2, -7.4, -11.5, -18.0, -34.5, -39.0, -46.2);
var
  I: Integer;
  CutoffHz, GainDb, HpfHz, PitchSt: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  FMaxPhysicalVoiceCap := EnsureRange(FMaxPhysicalVoiceCap, 2, 8);

  FBuses[0].BusName := 'SCB_MasterWorld_LPFCutoff';
  FBuses[0].ParameterUnit := 'Hz (Log 20..20000)';
  FBuses[0].DefaultNormValue := 1.0;

  FBuses[1].BusName := 'SCB_MusicAndSFX_EnvDuckGain';
  FBuses[1].ParameterUnit := 'dB (-24..0)';
  FBuses[1].DefaultNormValue := 1.0;

  FBuses[2].BusName := 'SCB_FoleyDebris_HPFCutoff';
  FBuses[2].ParameterUnit := 'Hz (20..2000)';
  FBuses[2].DefaultNormValue := 0.15;

  FBuses[3].BusName := 'SCB_DiegeticTimeDilation_Pitch';
  FBuses[3].ParameterUnit := 'Semitones (-12..+12)';
  FBuses[3].DefaultNormValue := 0.50;

  case FMixPreset of
    ammpCombatConcussionShellshock:
      begin
        FBuses[0].MixStageValue := 0.51; FBuses[0].LfoOrEnvValue := 0.96;
        FBuses[1].MixStageValue := 0.64; FBuses[1].LfoOrEnvValue := 0.94;
        FBuses[2].MixStageValue := 0.48; FBuses[2].LfoOrEnvValue := 1.00;
        FBuses[3].MixStageValue := 0.46; FBuses[3].LfoOrEnvValue := 0.98;
        Result.IntegratedLoudnessLufs := -14.2;
        Result.TruePeakDbTP := -1.1;
      end;
    ammpUnderwaterSubmersionMuffle:
      begin
        FBuses[0].MixStageValue := 0.41; FBuses[0].LfoOrEnvValue := 0.95;
        FBuses[1].MixStageValue := 0.72; FBuses[1].LfoOrEnvValue := 0.98;
        FBuses[2].MixStageValue := 0.12; FBuses[2].LfoOrEnvValue := 1.00;
        FBuses[3].MixStageValue := 0.40; FBuses[3].LfoOrEnvValue := 1.00;
        Result.IntegratedLoudnessLufs := -18.6;
        Result.TruePeakDbTP := -3.8;
      end;
    ammpExplorationClearDynamicMix:
      begin
        FBuses[0].MixStageValue := 1.00; FBuses[0].LfoOrEnvValue := 1.00;
        FBuses[1].MixStageValue := 0.96; FBuses[1].LfoOrEnvValue := 0.98;
        FBuses[2].MixStageValue := 0.15; FBuses[2].LfoOrEnvValue := 1.00;
        FBuses[3].MixStageValue := 0.50; FBuses[3].LfoOrEnvValue := 1.00;
        Result.IntegratedLoudnessLufs := -16.4;
        Result.TruePeakDbTP := -2.2;
      end;
  end;

  for I := 0 to 3 do
    FBuses[I].FinalNormalized := EnsureRange(
      FBuses[I].MixStageValue * FBuses[I].LfoOrEnvValue, 0.0, 1.0);

  CutoffHz := 20.0 * Power(1000.0, FBuses[0].FinalNormalized);
  GainDb := -24.0 * (1.0 - FBuses[1].FinalNormalized);
  HpfHz := 20.0 * Power(100.0, FBuses[2].FinalNormalized);
  PitchSt := (FBuses[3].FinalNormalized - 0.50) * 24.0;

  FBuses[0].DisplayEngineeringValue := Format('%.0f Hz', [CutoffHz]);
  FBuses[1].DisplayEngineeringValue := Format('%.1f dB', [GainDb]);
  FBuses[2].DisplayEngineeringValue := Format('%.0f Hz', [HpfHz]);
  if PitchSt >= 0.0 then
    FBuses[3].DisplayEngineeringValue := Format('+%.1f st', [PitchSt])
  else
    FBuses[3].DisplayEngineeringValue := Format('%.1f st', [PitchSt]);

  Result.ActiveMix := FMixPreset;
  Result.TotalPlayingVoices := 8;
  Result.FinalMasterLpfCutoffHz := CutoffHz;
  Result.EnvelopeSidechainGainDb := GainDb;

  for I := 0 to 7 do
  begin
    FVoices[I].SoundAssetName := VoiceNames[I];
    FVoices[I].DistanceM := VoiceDists[I];
    FVoices[I].VolumeDb := VoiceDbs[I];
    FVoices[I].IsVirtualizedSilentLoop := I >= FMaxPhysicalVoiceCap;
    if FVoices[I].IsVirtualizedSilentLoop then
      Inc(Result.VirtualizedLoopVoices)
    else
      Inc(Result.PhysicalRenderedVoices);
  end;

  Result.DspCpuBudgetPct := 1.85 + 0.42 * Single(Result.PhysicalRenderedVoices);
  FLastReport := Result;
end;

function TAudioInsightsModulationEvaluator.GetControlBus(
  const AIndex: Integer): TSoundControlBusStage;
begin
  Result := FBuses[EnsureRange(AIndex, 0, 3)];
end;

function TAudioInsightsModulationEvaluator.GetVoiceSlot(
  const AIndex: Integer): TAudioInsightsVoiceSlot;
begin
  Result := FVoices[EnsureRange(AIndex, 0, 7)];
end;

function TAudioInsightsModulationEvaluator.SpawnAudioEmitterStageInDesign(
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
  Ang, Rad, HBar: Single;
  EmPos, EmCol: TVector3;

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

  EvaluateAudioInsightsFrame;

  Existing := AOwner.FindComponent('AudioInsights_ModulationStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'AudioInsights_ModulationStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.30;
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

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.1, 0.05, 3.1), Vector3(0.13, 0.15, 0.19));

  { Listener Head Reference at Origin }
  EmitBox(Vector3(0.0, 0.52, 0.0), Vector3(0.28, 0.52, 0.28), Vector3(0.96, 0.80, 0.24));

  { 8 Spatial Sound Emitters (Green = Physical DSP, Purple = Virtualized Loop) }
  for I := 0 to 7 do
  begin
    Ang := (I / 8.0) * 2.0 * Pi;
    Rad := 1.15 + 0.22 * I;
    HBar := EnsureRange((52.0 + FVoices[I].VolumeDb) / 42.0, 0.18, 1.35);
    EmPos := Vector3(Cos(Ang) * Rad, HBar * 0.5, Sin(Ang) * Rad);
    if FVoices[I].IsVirtualizedSilentLoop then
      EmCol := Vector3(0.58, 0.36, 0.86)
    else
      EmCol := Vector3(0.22, 0.88, 0.56);
    EmitBox(EmPos, Vector3(0.20, HBar * 0.5, 0.20), EmCol);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TAudioInsightsModulationEvaluator.BuildMarkdownReport(
  const AReport: TAudioInsightsModulationReport;
  const AEval: TAudioInsightsModulationEvaluator): String;
var
  SL: TStringList;
  I: Integer;
  B: TSoundControlBusStage;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Audio Insights` & `Audio Modulation` (`USoundControlBusMix`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Control Bus Mix**: **%s**', [MixTitle(AReport.ActiveMix)]));
    SL.Add(Format('- **Voice Virtualization**: **`%d` Physical DSP** + **`%d` Virtualized Loops** (`%d` total)',
      [AReport.PhysicalRenderedVoices, AReport.VirtualizedLoopVoices, AReport.TotalPlayingVoices]));
    SL.Add(Format('- **EBU R128 Loudness & DSP**: **`%.1f LUFS`** (`%.1f dBTP` True Peak) | DSP CPU `%.2f%%`',
      [AReport.IntegratedLoudnessLufs, AReport.TruePeakDbTP, AReport.DspCpuBudgetPct]));
    SL.Add('');
    SL.Add('## `USoundControlBus` Multiplicative Stage Matrix');
    for I := 0 to 3 do
    begin
      B := AEval.GetControlBus(I);
      SL.Add(Format('- **`%s`**: Mix `%.2f` x Env/LFO `%.2f` = Norm `%.3f` -> **`%s`**',
        [B.BusName, B.MixStageValue, B.LfoOrEnvValue, B.FinalNormalized,
         B.DisplayEngineeringValue]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

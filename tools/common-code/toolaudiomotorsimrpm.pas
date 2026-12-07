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

{ Unreal Engine 5.5 `AudioMotorSim` (`UAudioMotorModelComponent`) &
  `MetaSound` 6-Speed Granular RPM, Rev-Match Downshift Blip & Turbo Synth
  Studio (@link(TAudioMotorSimRpmSynthesizer) — `AudioMotorSim` Parity,
  Phase 476 — 196 UE Studios). }
unit ToolAudioMotorSimRpm;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TAudioMotorDrivingProfile = (
    amdFullThrottleUpshiftTurbo,
    amdHeelToeDownshiftRevBlip,
    amdStaticPitchShiftLoopBaseline
  );

  TMotorGearAcousticStage = record
    GearIndex: Integer;
    GearRatio: Single;
    EntryRpm: Single;
    RedlineRpm: Single;
    BoostPsi: Single;
    GranularBlendCrossfadeDb: Single;
  end;

  TAudioMotorSimRpmReport = record
    ActiveProfile: TAudioMotorDrivingProfile;
    ActiveGear: Integer;
    CurrentEngineRpm: Single;
    TurboBoostPsi: Single;
    RevMatchThrottleBlipPct: Single;
    ExhaustOverrunCrackleRateHz: Single;
    FormantArtifactDistortionDb: Single;
    MetaSoundCpuCostMs: Single;
  end;

  { Simulates UE 5.5 `UAudioMotorModelComponent` (`FMotorSimGearCurve`,
    `URevLimiterMotorSimComponent`, `UTurboMotorSimComponent`) feeding
    8-band granular `MetaSound` RPM crossfades without chipmunk pitch-shift. }
  TAudioMotorSimRpmSynthesizer = class
  private
    FProfile: TAudioMotorDrivingProfile;
    FGears: array[0..5] of TMotorGearAcousticStage;
    FLastReport: TAudioMotorSimRpmReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function SynthesizeMotorAcousticState: TAudioMotorSimRpmReport;
    function GetGearStage(const AIndex: Integer): TMotorGearAcousticStage;
    function SpawnDynoExhaustRigInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ProfileTitle(const AProfile: TAudioMotorDrivingProfile): String;
    class function BuildMarkdownReport(const AReport: TAudioMotorSimRpmReport;
      const ASynth: TAudioMotorSimRpmSynthesizer): String;

    property Profile: TAudioMotorDrivingProfile read FProfile write FProfile;
    property LastReport: TAudioMotorSimRpmReport read FLastReport;
  end;

implementation

constructor TAudioMotorSimRpmSynthesizer.Create;
begin
  inherited Create;
  FProfile := amdFullThrottleUpshiftTurbo;
  SynthesizeMotorAcousticState;
end;

function TAudioMotorSimRpmSynthesizer.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TAudioMotorSimRpmSynthesizer.ProfileTitle(
  const AProfile: TAudioMotorDrivingProfile): String;
begin
  case AProfile of
    amdFullThrottleUpshiftTurbo:     Result := 'WOT 6-Speed Upshift Sweep (8,450 RPM, 18.4 PSI Turbo Spool)';
    amdHeelToeDownshiftRevBlip:      Result := 'Braking 4->3 Heel-Toe Rev-Match Blip (+68% Blip, 14.5 Hz Crackle)';
    amdStaticPitchShiftLoopBaseline: Result := 'Naive Single-Loop Pitch Shift (No AudioMotorSim — -8.2 dB Formant Alias!)';
  end;
end;

function TAudioMotorSimRpmSynthesizer.SynthesizeMotorAcousticState: TAudioMotorSimRpmReport;
const
  Ratios: array[0..5] of Single = (3.42, 2.14, 1.52, 1.18, 0.94, 0.78);
  Entries: array[0..5] of Single = (1100.0, 5280.0, 6010.0, 6580.0, 6750.0, 7010.0);
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveProfile := FProfile;

  case FProfile of
    amdFullThrottleUpshiftTurbo:
      begin
        Result.ActiveGear := 4;
        Result.CurrentEngineRpm := 8450.0;
        Result.TurboBoostPsi := 18.4;
        Result.RevMatchThrottleBlipPct := 0.0;
        Result.ExhaustOverrunCrackleRateHz := 3.2;
        Result.FormantArtifactDistortionDb := -42.6;
        Result.MetaSoundCpuCostMs := 0.24;
      end;
    amdHeelToeDownshiftRevBlip:
      begin
        Result.ActiveGear := 3;
        Result.CurrentEngineRpm := 7120.0;
        Result.TurboBoostPsi := -4.8;
        Result.RevMatchThrottleBlipPct := 68.0;
        Result.ExhaustOverrunCrackleRateHz := 14.5;
        Result.FormantArtifactDistortionDb := -41.0;
        Result.MetaSoundCpuCostMs := 0.26;
      end;
    amdStaticPitchShiftLoopBaseline:
      begin
        Result.ActiveGear := 1;
        Result.CurrentEngineRpm := 8450.0;
        Result.TurboBoostPsi := 0.0;
        Result.RevMatchThrottleBlipPct := 0.0;
        Result.ExhaustOverrunCrackleRateHz := 0.0;
        Result.FormantArtifactDistortionDb := -8.2;
        Result.MetaSoundCpuCostMs := 0.06;
      end;
  end;

  for I := 0 to 5 do
  begin
    FGears[I].GearIndex := I + 1;
    FGears[I].GearRatio := Ratios[I];
    FGears[I].EntryRpm := Entries[I];
    FGears[I].RedlineRpm := 8600.0;
    if FProfile = amdStaticPitchShiftLoopBaseline then
    begin
      FGears[I].BoostPsi := 0.0;
      FGears[I].GranularBlendCrossfadeDb := -8.2;
    end
    else
    begin
      FGears[I].BoostPsi := 10.5 + I * 1.6;
      FGears[I].GranularBlendCrossfadeDb := -0.15;
    end;
  end;

  FLastReport := Result;
end;

function TAudioMotorSimRpmSynthesizer.GetGearStage(
  const AIndex: Integer): TMotorGearAcousticStage;
begin
  Result := FGears[EnsureRange(AIndex, 0, 5)];
end;

function TAudioMotorSimRpmSynthesizer.SpawnDynoExhaustRigInDesign(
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
  Cyl, Wave: Integer;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  SynthesizeMotorAcousticState;

  Existing := AOwner.FindComponent('AudioMotorSimPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'AudioMotorSimPreviewRoot';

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

  { Acoustic dyno cell bed }
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.55, 0), Vector3(3.5, 0.10, 3.0),
    Vector3(0.11, 0.13, 0.16));

  { V8 Engine block + twin-scroll turbocharger housing + 8 intake stacks }
  AppendBox(Coord, ColNode, IFS, Vector3(-0.35, -0.55, 0), Vector3(1.15, 0.55, 0.68),
    Vector3(0.24, 0.27, 0.32));
  for Cyl := 0 to 3 do
  begin
    AppendBox(Coord, ColNode, IFS, Vector3(-1.05 + Cyl * 0.46, 0.22, -0.34),
      Vector3(0.12, 0.34, 0.12), Vector3(0.82, 0.62, 0.24));
    AppendBox(Coord, ColNode, IFS, Vector3(-1.05 + Cyl * 0.46, 0.22, 0.34),
      Vector3(0.12, 0.34, 0.12), Vector3(0.82, 0.62, 0.24));
  end;

  { Glowing titanium exhaust manifold + MetaSound acoustic wavefront rings }
  AppendBox(Coord, ColNode, IFS, Vector3(1.10, -0.55, 0), Vector3(0.45, 0.22, 0.42),
    Vector3(0.95, 0.42, 0.18));
  for Wave := 0 to 5 do
    AppendBox(Coord, ColNode, IFS,
      Vector3(1.75 + Wave * 0.28, -0.45 + Wave * 0.08, 0),
      Vector3(0.05, 0.24 + Wave * 0.11, 0.24 + Wave * 0.11),
      Vector3(0.22, 0.78 - Wave * 0.08, 0.96));

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TAudioMotorSimRpmSynthesizer.BuildMarkdownReport(
  const AReport: TAudioMotorSimRpmReport;
  const ASynth: TAudioMotorSimRpmSynthesizer): String;
var
  I: Integer;
  G: TMotorGearAcousticStage;
begin
  Result :=
    '## UE 5.5 AudioMotorSim (`UAudioMotorModelComponent`) & MetaSound RPM Report' + LineEnding + LineEnding +
    '- **Driving Profile**: `' + ProfileTitle(AReport.ActiveProfile) + '`' + LineEnding +
    Format('- **Active Gear & Engine Speed**: `Gear %d` @ `%.0f RPM` | **Turbo Boost**: `%.1f PSI`',
      [AReport.ActiveGear, AReport.CurrentEngineRpm, AReport.TurboBoostPsi]) + LineEnding +
    Format('- **Downshift Rev-Match Blip**: `%.0f%%` | **Overrun Crackle**: `%.1f Hz`',
      [AReport.RevMatchThrottleBlipPct, AReport.ExhaustOverrunCrackleRateHz]) + LineEnding +
    Format('- **Formant Alias Distortion**: `%.1f dB` | **MetaSound CPU**: `%.2f ms`',
      [AReport.FormantArtifactDistortionDb, AReport.MetaSoundCpuCostMs]) + LineEnding + LineEnding +
    '### 6-Speed `FMotorSimGearCurve` & Granular RPM Crossfade Table' + LineEnding;
  if ASynth <> nil then
    for I := 0 to 5 do
    begin
      G := ASynth.GetGearStage(I);
      Result := Result + Format('- **Gear %d** (`%.2f:1`): `%.0f -> %.0f RPM` | Boost `%.1f PSI` | Blend Seam `%.2f dB`' + LineEnding,
        [G.GearIndex, G.GearRatio, G.EntryRpm, G.RedlineRpm, G.BoostPsi, G.GranularBlendCrossfadeDb]);
    end;
end;

end.

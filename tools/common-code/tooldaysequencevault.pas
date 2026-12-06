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

{ Unreal Engine 5.5 `Day Sequence` (`ADaySequenceActor`), Spatial Priority
  `UDaySequenceModifierComponent` Volumes & `CelestialVault` Star/Lunar Almanac
  Studio (@link(TDaySequenceCelestialVault) — `ADaySequenceActor` &
  `ACelestialVaultDaySequenceActor` Parity, Phase 461 — 181 UE Studios). }
unit ToolDaySequenceVault;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TDaySequenceScenario = (
    dssOverworldMidnightVault,
    dssSwampModifierDuskBlend,
    dssSolarShrineGoldenHour
  );

  TDaySequenceModifierEntry = record
    VolumeName: String;
    PriorityOrder: Integer;
    BlendWeight: Single;
    TargetTimeHours: Single;
    FogDensityScale: Single;
    SunLuxCap: Single;
  end;

  TDaySequenceVaultReport = record
    ActiveScenario: TDaySequenceScenario;
    EvaluatedSolarHour: Single;
    SolarAltitudeDeg: Single;
    DirectionalSunLux: Single;
    LunarPhaseIllumPct: Single;
    VisibleCatalogStars: Integer;
    ActiveModifierCount: Integer;
    DominantModifierName: String;
  end;

  { Evaluates UE 5.5 `ADaySequenceActor` Sequencer-driven diurnal curves
    overridden by spatial `UDaySequenceModifierComponent` volumes and
    `ACelestialVaultDaySequenceActor` star/moon ephemerides. }
  TDaySequenceCelestialVault = class
  private
    FScenario: TDaySequenceScenario;
    FModifiers: array[0..3] of TDaySequenceModifierEntry;
    FLastReport: TDaySequenceVaultReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateVault: TDaySequenceVaultReport;
    function GetModifier(const AIndex: Integer): TDaySequenceModifierEntry;
    function SpawnCelestialDomeInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ScenarioTitle(const AScenario: TDaySequenceScenario): String;
    class function BuildMarkdownReport(const AReport: TDaySequenceVaultReport;
      const AVault: TDaySequenceCelestialVault): String;

    property Scenario: TDaySequenceScenario read FScenario write FScenario;
    property LastReport: TDaySequenceVaultReport read FLastReport;
  end;

implementation

constructor TDaySequenceCelestialVault.Create;
begin
  inherited Create;
  FScenario := dssOverworldMidnightVault;
  EvaluateVault;
end;

function TDaySequenceCelestialVault.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TDaySequenceCelestialVault.ScenarioTitle(
  const AScenario: TDaySequenceScenario): String;
begin
  case AScenario of
    dssOverworldMidnightVault: Result := 'CelestialVault Deep Midnight (Mag <= 5.5 HIP Star Dome)';
    dssSwampModifierDuskBlend: Result := 'UDaySequenceModifier Sunken Swamp Override (Prio 80 Dusk)';
    dssSolarShrineGoldenHour:  Result := 'UDaySequenceModifier Solar Shrine Override (Prio 100 Golden Hour)';
  end;
end;

function TDaySequenceCelestialVault.EvaluateVault: TDaySequenceVaultReport;
const
  Names: array[0..3] of String = (
    'DSM_GlobalOverworld_Base',
    'DSM_SunkenSwamp_PerpetualDusk',
    'DSM_CrystalCavern_Darkness',
    'DSM_SolarShrine_GoldenHour'
  );
  Prios: array[0..3] of Integer = (10, 80, 90, 100);
  TargetH: array[0..3] of Single = (0.50, 18.35, 0.00, 17.20);
  FogScl:  array[0..3] of Single = (1.00, 3.40, 0.35, 0.65);
  LuxCap:  array[0..3] of Single = (0.32, 1850.0, 0.02, 42800.0);
var
  I, BestIdx: Integer;
  BaseHour, BlendedHour, RadAng: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveScenario := FScenario;

  for I := 0 to 3 do
  begin
    FModifiers[I].VolumeName := Names[I];
    FModifiers[I].PriorityOrder := Prios[I];
    FModifiers[I].TargetTimeHours := TargetH[I];
    FModifiers[I].FogDensityScale := FogScl[I];
    FModifiers[I].SunLuxCap := LuxCap[I];
    FModifiers[I].BlendWeight := 0.0;
  end;

  FModifiers[0].BlendWeight := 1.0;
  BestIdx := 0;

  case FScenario of
    dssOverworldMidnightVault:
      begin
        BaseHour := 0.50;
        BlendedHour := BaseHour;
        Result.ActiveModifierCount := 1;
        BestIdx := 0;
      end;
    dssSwampModifierDuskBlend:
      begin
        FModifiers[1].BlendWeight := 0.92;
        BlendedHour := Lerp(0.92, TargetH[0], TargetH[1]);
        Result.ActiveModifierCount := 2;
        BestIdx := 1;
      end;
    dssSolarShrineGoldenHour:
      begin
        FModifiers[1].BlendWeight := 0.50;
        FModifiers[3].BlendWeight := 1.00;
        BlendedHour := TargetH[3];
        Result.ActiveModifierCount := 3;
        BestIdx := 3;
      end;
  end;

  Result.EvaluatedSolarHour := BlendedHour;
  RadAng := ((BlendedHour - 6.0) / 24.0) * 2.0 * Pi;
  Result.SolarAltitudeDeg := Sin(RadAng) * 68.0;

  if Result.SolarAltitudeDeg <= -6.0 then
  begin
    Result.DirectionalSunLux := 0.32;
    Result.LunarPhaseIllumPct := 86.4;
    Result.VisibleCatalogStars := 1420;
  end else
  if Result.SolarAltitudeDeg <= 6.0 then
  begin
    Result.DirectionalSunLux := 1850.0;
    Result.LunarPhaseIllumPct := 42.0;
    Result.VisibleCatalogStars := 180;
  end else
  begin
    Result.DirectionalSunLux := 42800.0;
    Result.LunarPhaseIllumPct := 12.0;
    Result.VisibleCatalogStars := 0;
  end;

  Result.DominantModifierName := FModifiers[BestIdx].VolumeName;
  FLastReport := Result;
end;

function TDaySequenceCelestialVault.GetModifier(
  const AIndex: Integer): TDaySequenceModifierEntry;
begin
  Result := FModifiers[EnsureRange(AIndex, 0, 3)];
end;

function TDaySequenceCelestialVault.SpawnCelestialDomeInDesign(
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
  Ang, Elev, RadR: Single;
  OrbPos, Col: TVector3;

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

  EvaluateVault;

  Existing := AOwner.FindComponent('DaySequence_CelestialVaultScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'DaySequence_CelestialVaultScene';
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

  { Terrain ground plinth }
  EmitBox(Vector3(0.0, -0.06, 0.0), Vector3(3.0, 0.06, 2.6), Vector3(0.11, 0.14, 0.20));

  { 4 spatial UDaySequenceModifierComponent volumes }
  for I := 0 to 3 do
  begin
    if FModifiers[I].BlendWeight > 0.5 then
      Col := Vector3(0.96, 0.72, 0.24)
    else
      Col := Vector3(0.24, 0.56, 0.88);
    EmitBox(Vector3((I - 1.5) * 1.35, 0.35, 0.6), Vector3(0.42, 0.35, 0.42), Col);
  end;

  { CelestialVault ecliptic arc markers & star/sun beacons }
  for I := 0 to 11 do
  begin
    Ang := (I / 11.0) * Pi;
    RadR := 2.35;
    Elev := Sin(Ang) * 1.95 + 0.15;
    OrbPos := Vector3(Cos(Ang) * RadR, Elev, -0.45);
    if FScenario = dssOverworldMidnightVault then
      Col := Vector3(0.56, 0.78, 1.00)
    else if FScenario = dssSwampModifierDuskBlend then
      Col := Vector3(0.96, 0.48, 0.32)
    else
      Col := Vector3(1.00, 0.84, 0.34);
    EmitBox(OrbPos, Vector3(0.11, 0.11, 0.11), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TDaySequenceCelestialVault.BuildMarkdownReport(
  const AReport: TDaySequenceVaultReport;
  const AVault: TDaySequenceCelestialVault): String;
var
  SL: TStringList;
  I: Integer;
  M: TDaySequenceModifierEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Day Sequence` & `CelestialVault` Studio');
    SL.Add('');
    SL.Add(Format('- **Active Scenario**: **%s**', [ScenarioTitle(AReport.ActiveScenario)]));
    SL.Add(Format('- **Evaluated Solar Ephemeris**: **`%.2fh`** | Alt **`%.1f deg`** | Sun **`%.2f lx`**',
      [AReport.EvaluatedSolarHour, AReport.SolarAltitudeDeg, AReport.DirectionalSunLux]));
    SL.Add(Format('- **CelestialVault Almanac**: **`%d` HIP stars** | Lunar Illumination **`%.1f%%`**',
      [AReport.VisibleCatalogStars, AReport.LunarPhaseIllumPct]));
    SL.Add(Format('- **Dominant Modifier Volume**: **`%s`** (`%d` active volumes)',
      [AReport.DominantModifierName, AReport.ActiveModifierCount]));
    SL.Add('');
    SL.Add('## `UDaySequenceModifierComponent` Spatial Override Stack');
    for I := 0 to 3 do
    begin
      M := AVault.GetModifier(I);
      SL.Add(Format('- **`%s`** (Prio `%d`, Weight `%.2f`): Target `%.2fh` | Fog `%.2fx` | Lux `%.2f`',
        [M.VolumeName, M.PriorityOrder, M.BlendWeight, M.TargetTimeHours, M.FogDensityScale, M.SunLuxCap]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

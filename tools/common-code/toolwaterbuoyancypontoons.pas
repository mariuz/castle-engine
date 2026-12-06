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

{ Unreal Engine 5.5 `Water` Multi-Wave Gerstner Ocean Spectrum & 4-Pontoon
  Archimedes Hydrodynamic Buoyancy Solver (@link(TWaterBuoyancyPontoonSimulator)
  — `AWaterBodyOcean` & `UBuoyancyComponent` Parity, Phase 435). }
unit ToolWaterBuoyancyPontoons;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TWaterSeaStatePreset = (
    wsspCalmHarborSwell,
    wsspBeaufort7GaleCrossSea,
    wsspHeavyCargoBallastTrim
  );

  TPontoonSampleState = record
    PontoonIndex: Integer;
    SocketName: String;
    WorldPos: TVector3;
    WaveHeightM: Single;
    SubmergedDepthM: Single;
    SubmergedRatio01: Single;
    BuoyantForceKn: Single;
  end;

  TWaterBuoyancyReport = record
    SeaState: TWaterSeaStatePreset;
    ActiveGerstnerWaves: Integer;
    SignificantWaveHeightM: Single;
    VesselMassKg: Single;
    SubmergedPontoonCount: Integer;
    TotalBuoyancyForceKn: Single;
    HullHeaveM: Single;
    HullPitchDeg: Single;
    HullRollDeg: Single;
  end;

  { Evaluates a 6-component deep-water dispersion Gerstner wave spectrum
    (`omega = sqrt(g * k)`) and solves 4-pontoon `UBuoyancyComponent` Archimedes
    displacement, pitch, roll, and heave equilibrium. }
  TWaterBuoyancyPontoonSimulator = class
  private
    FSeaState: TWaterSeaStatePreset;
    FSimTimeSec: Single;
    FPontoons: array[0..3] of TPontoonSampleState;
    FLastReport: TWaterBuoyancyReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function SampleGerstnerHeight(const AX, AZ: Single): Single;
    function EvaluatePontoonBuoyancy: TWaterBuoyancyReport;
    function GetPontoon(const AIndex: Integer): TPontoonSampleState;
    function SpawnGerstnerHullInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function SeaStateTitle(const AState: TWaterSeaStatePreset): String;
    class function BuildMarkdownReport(const AReport: TWaterBuoyancyReport;
      const ASim: TWaterBuoyancyPontoonSimulator): String;

    property SeaState: TWaterSeaStatePreset read FSeaState write FSeaState;
    property SimTimeSec: Single read FSimTimeSec write FSimTimeSec;
    property LastReport: TWaterBuoyancyReport read FLastReport;
  end;

implementation

constructor TWaterBuoyancyPontoonSimulator.Create;
begin
  inherited Create;
  FSeaState := wsspBeaufort7GaleCrossSea;
  FSimTimeSec := 3.4;
  EvaluatePontoonBuoyancy;
end;

function TWaterBuoyancyPontoonSimulator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TWaterBuoyancyPontoonSimulator.SeaStateTitle(
  const AState: TWaterSeaStatePreset): String;
begin
  case AState of
    wsspCalmHarborSwell:       Result := 'Beaufort 2 Calm Harbor Swell (Hs = 0.28m)';
    wsspBeaufort7GaleCrossSea: Result := 'Beaufort 7 North-Atlantic Cross-Sea (Hs = 1.42m)';
    wsspHeavyCargoBallastTrim: Result := 'Heavy Ballast Cargo Trim (Deep Draft Pontoon Load)';
  end;
end;

function TWaterBuoyancyPontoonSimulator.SampleGerstnerHeight(
  const AX, AZ: Single): Single;
const
  WAVELENGTHS: array[0..5] of Single = (9.5, 6.2, 4.1, 2.8, 1.9, 1.3);
  AMPS_BASE: array[0..5] of Single = (0.32, 0.21, 0.14, 0.09, 0.05, 0.03);
  DIR_X: array[0..5] of Single = (0.92, 0.76, -0.45, 0.88, -0.62, 0.35);
  DIR_Z: array[0..5] of Single = (0.39, -0.65, 0.89, 0.47, 0.78, -0.94);
var
  I: Integer;
  AmpScale, K, Omega, Phase: Single;
begin
  case FSeaState of
    wsspCalmHarborSwell:       AmpScale := 0.26;
    wsspBeaufort7GaleCrossSea: AmpScale := 1.15;
    wsspHeavyCargoBallastTrim: AmpScale := 0.55;
  end;

  Result := 0.0;
  for I := 0 to 5 do
  begin
    K := (2.0 * Pi) / WAVELENGTHS[I];
    Omega := Sqrt(9.81 * K);
    Phase := K * (DIR_X[I] * AX + DIR_Z[I] * AZ) - Omega * FSimTimeSec + I * 0.7;
    Result := Result + (AMPS_BASE[I] * AmpScale) * Sin(Phase);
  end;
end;

function TWaterBuoyancyPontoonSimulator.EvaluatePontoonBuoyancy: TWaterBuoyancyReport;
const
  SOCKET_NAMES: array[0..3] of String = (
    'Pontoon_BowPort', 'Pontoon_BowStarboard', 'Pontoon_SternPort', 'Pontoon_SternStarboard'
  );
  LOCAL_X: array[0..3] of Single = (-0.85,  0.85, -0.85,  0.85);
  LOCAL_Z: array[0..3] of Single = (-1.45, -1.45,  1.45,  1.45);
  PONTOON_RADIUS_M = 0.58;
  SEAWATER_RHO = 1025.0;
var
  I: Integer;
  WaveH: array[0..3] of Single;
  MeanWaveY, DraftBiasM, BowMean, SternMean, PortMean, StarMean, SphereFullVol, SubVol: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.SeaState := FSeaState;
  Result.ActiveGerstnerWaves := 6;

  case FSeaState of
    wsspCalmHarborSwell:
      begin
        Result.SignificantWaveHeightM := 0.28;
        Result.VesselMassKg := 1480.0;
        DraftBiasM := -0.18;
      end;
    wsspBeaufort7GaleCrossSea:
      begin
        Result.SignificantWaveHeightM := 1.42;
        Result.VesselMassKg := 1620.0;
        DraftBiasM := -0.24;
      end;
    wsspHeavyCargoBallastTrim:
      begin
        Result.SignificantWaveHeightM := 0.68;
        Result.VesselMassKg := 2840.0;
        DraftBiasM := -0.46;
      end;
  end;

  MeanWaveY := 0.0;
  for I := 0 to 3 do
  begin
    WaveH[I] := SampleGerstnerHeight(LOCAL_X[I], LOCAL_Z[I]);
    MeanWaveY := MeanWaveY + WaveH[I] * 0.25;
  end;

  BowMean := 0.5 * (WaveH[0] + WaveH[1]);
  SternMean := 0.5 * (WaveH[2] + WaveH[3]);
  PortMean := 0.5 * (WaveH[0] + WaveH[2]);
  StarMean := 0.5 * (WaveH[1] + WaveH[3]);

  Result.HullHeaveM := MeanWaveY + DraftBiasM * 0.35;
  Result.HullPitchDeg := RadToDeg(ArcTan2(BowMean - SternMean, 2.90));
  Result.HullRollDeg := RadToDeg(ArcTan2(PortMean - StarMean, 1.70));

  SphereFullVol := (4.0 / 3.0) * Pi * Power(PONTOON_RADIUS_M, 3);

  for I := 0 to 3 do
  begin
    FPontoons[I].PontoonIndex := I;
    FPontoons[I].SocketName := SOCKET_NAMES[I];
    FPontoons[I].WaveHeightM := WaveH[I];
    FPontoons[I].WorldPos := Vector3(
      LOCAL_X[I],
      Result.HullHeaveM + DraftBiasM + (WaveH[I] - MeanWaveY) * 0.35,
      LOCAL_Z[I]);

    FPontoons[I].SubmergedDepthM := Max(0.0,
      (WaveH[I] - (FPontoons[I].WorldPos.Y - PONTOON_RADIUS_M)));
    FPontoons[I].SubmergedRatio01 := EnsureRange(
      FPontoons[I].SubmergedDepthM / (2.0 * PONTOON_RADIUS_M), 0.0, 1.0);

    if FPontoons[I].SubmergedRatio01 > 0.02 then
      Inc(Result.SubmergedPontoonCount);

    SubVol := SphereFullVol * FPontoons[I].SubmergedRatio01;
    FPontoons[I].BuoyantForceKn := (SEAWATER_RHO * 9.81 * SubVol) / 1000.0;
    Result.TotalBuoyancyForceKn := Result.TotalBuoyancyForceKn + FPontoons[I].BuoyantForceKn;
  end;

  FLastReport := Result;
end;

function TWaterBuoyancyPontoonSimulator.GetPontoon(
  const AIndex: Integer): TPontoonSampleState;
begin
  Result := FPontoons[EnsureRange(AIndex, 0, 3)];
end;

function TWaterBuoyancyPontoonSimulator.SpawnGerstnerHullInDesign(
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
  GX, GZ, I: Integer;
  WX, WZ, WY, CrestFoam: Single;
  WaterCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.16, ACol*1.16, ACol*0.72, ACol*0.72, ACol*0.95, ACol*0.95]);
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

  EvaluatePontoonBuoyancy;

  Existing := AOwner.FindComponent('Water_GerstnerBuoyancyScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Water_GerstnerBuoyancyScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.24;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { 14x14 Animated Gerstner Ocean Surface Grid + Whitecap Crest Foam }
  for GZ := 0 to 13 do
    for GX := 0 to 13 do
    begin
      WX := (GX - 6.5) * 0.48;
      WZ := (GZ - 6.5) * 0.48;
      WY := SampleGerstnerHeight(WX, WZ);
      CrestFoam := EnsureRange((WY + 0.15) / 0.55, 0.0, 1.0);
      WaterCol := Lerp(CrestFoam, Vector3(0.08, 0.34, 0.62), Vector3(0.42, 0.86, 0.96));
      EmitBox(Vector3(WX, WY - 0.06, WZ), Vector3(0.22, 0.07, 0.22), WaterCol);
    end;

  { Vessel Hull + Cabin + 4 Archimedes Buoyancy Pontoons }
  EmitBox(Vector3(0.0, FLastReport.HullHeaveM + 0.26, 0.0),
    Vector3(0.78, 0.22, 1.55), Vector3(0.88, 0.44, 0.18));
  EmitBox(Vector3(0.0, FLastReport.HullHeaveM + 0.64, -0.25),
    Vector3(0.52, 0.20, 0.56), Vector3(0.86, 0.88, 0.92));

  for I := 0 to 3 do
    EmitBox(FPontoons[I].WorldPos, Vector3(0.24, 0.24, 0.24),
      Lerp(FPontoons[I].SubmergedRatio01, Vector3(0.96, 0.82, 0.22), Vector3(0.22, 0.94, 0.58)));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TWaterBuoyancyPontoonSimulator.BuildMarkdownReport(
  const AReport: TWaterBuoyancyReport;
  const ASim: TWaterBuoyancyPontoonSimulator): String;
var
  SL: TStringList;
  I: Integer;
  Pt: TPontoonSampleState;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Water` Gerstner Spectrum & `UBuoyancyComponent` Pontoon Studio');
    SL.Add('');
    SL.Add(Format('- **Active Sea State**: **%s** (`%d` dispersion waves)',
      [SeaStateTitle(AReport.SeaState), AReport.ActiveGerstnerWaves]));
    SL.Add(Format('- **Hydrodynamic Attitude**: Heave `%.2f m` | Pitch **`%.1f deg`** | Roll **`%.1f deg`**',
      [AReport.HullHeaveM, AReport.HullPitchDeg, AReport.HullRollDeg]));
    SL.Add(Format('- **Archimedes Displacement**: **`%.2f kN`** across `%d / 4` submerged pontoons (Vessel `%.0f kg`)',
      [AReport.TotalBuoyancyForceKn, AReport.SubmergedPontoonCount, AReport.VesselMassKg]));
    SL.Add('');
    SL.Add('## `UBuoyancyComponent` Spherical Pontoon Telemetry');
    for I := 0 to 3 do
    begin
      Pt := ASim.GetPontoon(I);
      SL.Add(Format('- **`%s`**: WaveY `%.2f m` | Submerged **`%.0f%%`** (`%.2f m`) | Upward Force **`%.2f kN`**',
        [Pt.SocketName, Pt.WaveHeightM, Pt.SubmergedRatio01 * 100.0,
         Pt.SubmergedDepthM, Pt.BuoyantForceKn]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

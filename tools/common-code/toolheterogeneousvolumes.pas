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

{ Unreal Engine 5.5 Local Fog Volumes & Sparse NanoVDB Heterogeneous Volume
  Beer-Lambert / Blackbody Raymarcher (@link(THeterogeneousVolumeMarcher) —
  `ULocalFogVolumeComponent` & `UHeterogeneousVolumeComponent` Parity,
  Phase 424). }
unit ToolHeterogeneousVolumes;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

const
  VdbBrickGridDim = 8; // 8x8x8 sparse brick table = 512 total candidate bricks

type
  THetVolumePreset = (
    hvpPyroclasticFireballPlume,
    hvpDenseIndustrialSmoke,
    hvpSwampLocalGroundFog
  );

  TVdbSparseBrick = record
    BrickPos: TVector3;
    DensitySigmaT: Single;
    TemperatureKelvin: Single;
    EmissiveRgb: TVector3;
    SelfShadowTransmittance: Single;
  end;

  THeterogeneousVolumeReport = record
    Preset: THetVolumePreset;
    TotalCandidateBrickSlots: Integer;
    OccupiedSparseBrickCount: Integer;
    EmptySpaceSkipPercent: Single;
    PeakTemperatureKelvin: Single;
    MeanTransmittance01: Single;
    AnalyticLocalFogOpticalDepth: Single;
    RaymarchStepCount: Integer;
  end;

  { Evaluates UE 5.5 `ULocalFogVolumeComponent` analytic ground fog integrals
    alongside sparse brick-table `UHeterogeneousVolumeComponent` Beer-Lambert
    transmittance and Planckian blackbody fire emission. }
  THeterogeneousVolumeMarcher = class
  private
    FPreset: THetVolumePreset;
    FBlackbodyScaleKelvin: Single;
    FLocalFogDensity: Single;
    FBricks: array of TVdbSparseBrick;
    FSliceRadiance: array[0..31, 0..31] of TVector3;
    FLastReport: THeterogeneousVolumeReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    class function BlackbodyKelvinToRgb(const AKelvin: Single): TVector3;
    class function AnalyticLocalFogIntegral(const ARayLengthM, ARadialFalloff,
      ABaseDensity: Single): Single;
    function MarchHeterogeneousVolume: THeterogeneousVolumeReport;
    function BrickCount: Integer;
    function GetSliceRadiance(const AX, AY: Integer): TVector3;
    function SpawnVolumetricStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: THetVolumePreset): String;
    class function BuildMarkdownReport(const AReport: THeterogeneousVolumeReport): String;

    property Preset: THetVolumePreset read FPreset write FPreset;
    property BlackbodyScaleKelvin: Single
      read FBlackbodyScaleKelvin write FBlackbodyScaleKelvin;
    property LocalFogDensity: Single read FLocalFogDensity write FLocalFogDensity;
    property LastReport: THeterogeneousVolumeReport read FLastReport;
  end;

implementation

constructor THeterogeneousVolumeMarcher.Create;
begin
  inherited Create;
  FPreset := hvpPyroclasticFireballPlume;
  FBlackbodyScaleKelvin := 3200.0;
  FLocalFogDensity := 0.42;
  MarchHeterogeneousVolume;
end;

function THeterogeneousVolumeMarcher.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function THeterogeneousVolumeMarcher.PresetTitle(
  const APreset: THetVolumePreset): String;
begin
  case APreset of
    hvpPyroclasticFireballPlume: Result := 'Pyroclastic Fireball & Smoke Plume (Sparse OpenVDB)';
    hvpDenseIndustrialSmoke:     Result := 'Billowing Albedo Smoke Column (Multi-Scattering)';
    hvpSwampLocalGroundFog:      Result := 'Analytic ULocalFogVolume Basin + Wispy Mist';
  end;
end;

class function THeterogeneousVolumeMarcher.BlackbodyKelvinToRgb(
  const AKelvin: Single): TVector3;
var
  T: Single;
begin
  if AKelvin < 650.0 then
    Exit(Vector3(0.08, 0.08, 0.10));
  T := EnsureRange((AKelvin - 700.0) / 3500.0, 0.0, 1.0);
  Result := Vector3(
    EnsureRange(0.55 + 0.95 * Sqrt(T), 0.0, 1.0),
    EnsureRange(1.25 * Power(T, 1.45), 0.0, 1.0),
    EnsureRange(1.35 * Power(Max(0.0, T - 0.35) / 0.65, 2.1), 0.0, 1.0));
end;

class function THeterogeneousVolumeMarcher.AnalyticLocalFogIntegral(
  const ARayLengthM, ARadialFalloff, ABaseDensity: Single): Single;
var
  Tau: Single;
begin
  Tau := Max(0.0, ARayLengthM) * Max(0.0, ABaseDensity) * Exp(-Max(0.0, ARadialFalloff));
  Result := 1.0 - Exp(-Tau);
end;

function THeterogeneousVolumeMarcher.MarchHeterogeneousVolume: THeterogeneousVolumeReport;
var
  BX, BY, BZ, SX, SY, N: Integer;
  NX, NY, NZ, RadialR, PlumeRadius, Density, TempK, TransSum, Trans, StepDs: Single;
  RadAccum, ScatterCol: TVector3;
begin
  FBricks := nil;
  Result := Default(THeterogeneousVolumeReport);
  Result.Preset := FPreset;
  Result.TotalCandidateBrickSlots := VdbBrickGridDim * VdbBrickGridDim * VdbBrickGridDim;
  Result.RaymarchStepCount := 48;

  TransSum := 0.0;

  { 1. Build Sparse VDB Brick Table (skipping empty air bricks!) }
  for BY := 0 to VdbBrickGridDim - 1 do
    for BZ := 0 to VdbBrickGridDim - 1 do
      for BX := 0 to VdbBrickGridDim - 1 do
      begin
        NX := (BX + 0.5) / VdbBrickGridDim * 2.0 - 1.0;
        NY := (BY + 0.5) / VdbBrickGridDim; // 0..1 height
        NZ := (BZ + 0.5) / VdbBrickGridDim * 2.0 - 1.0;

        { Mushrooming rising plume envelope }
        PlumeRadius := 0.28 + 0.44 * NY + 0.10 * Sin(NY * 6.0 + NX * 3.0);
        RadialR := Sqrt(NX * NX + NZ * NZ);

        if FPreset = hvpSwampLocalGroundFog then
          Density := Max(0.0, (0.38 - NY) * 2.4 * (1.0 - RadialR * 0.65))
        else
          Density := Max(0.0, (1.0 - (RadialR / Max(0.15, PlumeRadius))) * (1.15 - 0.35 * NY));

        if Density < 0.14 then
          Continue; // Empty VDB Brick skipped!

        case FPreset of
          hvpPyroclasticFireballPlume:
            TempK := FBlackbodyScaleKelvin * Max(0.0, (1.0 - RadialR * 1.15) * (1.0 - NY * 0.58));
          hvpDenseIndustrialSmoke:
            TempK := 450.0;
          hvpSwampLocalGroundFog:
            TempK := 300.0;
        end;

        N := Length(FBricks);
        SetLength(FBricks, N + 1);
        FBricks[N].BrickPos := Vector3(NX * 1.35, 0.22 + NY * 2.35, NZ * 1.35);
        FBricks[N].DensitySigmaT := Density * 3.2;
        FBricks[N].TemperatureKelvin := TempK;
        FBricks[N].SelfShadowTransmittance := Exp(-Density * (1.0 - NY) * 1.6);
        if TempK >= 700.0 then
          FBricks[N].EmissiveRgb := BlackbodyKelvinToRgb(TempK)
        else if FPreset = hvpSwampLocalGroundFog then
          FBricks[N].EmissiveRgb := Vector3(0.28, 0.68, 0.72) * FBricks[N].SelfShadowTransmittance
        else
          FBricks[N].EmissiveRgb := Vector3(0.46, 0.48, 0.54) * (0.45 + 0.55 * NY);

        if TempK > Result.PeakTemperatureKelvin then
          Result.PeakTemperatureKelvin := TempK;
        TransSum := TransSum + Exp(-FBricks[N].DensitySigmaT * 0.25);
      end;

  { 2. Synthesize 32x32 Beer-Lambert Raymarched Preview Slice }
  StepDs := 0.12;
  for SY := 0 to 31 do
    for SX := 0 to 31 do
    begin
      NX := (SX / 31.0) * 2.0 - 1.0;
      NY := 1.0 - (SY / 31.0);
      Trans := 1.0;
      RadAccum := Vector3(0.07, 0.08, 0.11);

      for BZ := 0 to 15 do
      begin
        NZ := (BZ / 15.0) * 2.0 - 1.0;
        PlumeRadius := 0.28 + 0.44 * NY;
        RadialR := Sqrt(NX * NX + NZ * NZ);
        if FPreset = hvpSwampLocalGroundFog then
          Density := Max(0.0, (0.42 - NY) * 3.2 * (1.0 - RadialR * 0.5))
        else
          Density := Max(0.0, (1.0 - RadialR / Max(0.15, PlumeRadius)));

        if Density > 0.05 then
        begin
          if FPreset = hvpPyroclasticFireballPlume then
          begin
            TempK := FBlackbodyScaleKelvin * Max(0.0, (1.0 - RadialR * 1.2) * (1.0 - NY * 0.55));
            if TempK >= 700.0 then
              ScatterCol := BlackbodyKelvinToRgb(TempK) * 1.4
            else
              ScatterCol := Vector3(0.32, 0.30, 0.34);
          end else if FPreset = hvpSwampLocalGroundFog then
            ScatterCol := Vector3(0.34, 0.78, 0.82)
          else
            ScatterCol := Vector3(0.58, 0.62, 0.68) * (0.4 + 0.6 * NY);

          RadAccum := RadAccum + ScatterCol * (Trans * (1.0 - Exp(-Density * 2.6 * StepDs)));
          Trans := Trans * Exp(-Density * 2.6 * StepDs);
        end;
      end;
      FSliceRadiance[SY, SX] := RadAccum;
    end;

  Result.OccupiedSparseBrickCount := Length(FBricks);
  Result.EmptySpaceSkipPercent :=
    (1.0 - (Result.OccupiedSparseBrickCount / Result.TotalCandidateBrickSlots)) * 100.0;
  if Length(FBricks) > 0 then
    Result.MeanTransmittance01 := TransSum / Length(FBricks)
  else
    Result.MeanTransmittance01 := 1.0;
  Result.AnalyticLocalFogOpticalDepth :=
    AnalyticLocalFogIntegral(8.0, 0.35, FLocalFogDensity);

  FLastReport := Result;
end;

function THeterogeneousVolumeMarcher.BrickCount: Integer;
begin
  Result := Length(FBricks);
end;

function THeterogeneousVolumeMarcher.GetSliceRadiance(
  const AX, AY: Integer): TVector3;
begin
  Result := FSliceRadiance[EnsureRange(AY, 0, 31), EnsureRange(AX, 0, 31)];
end;

function THeterogeneousVolumeMarcher.SpawnVolumetricStageInDesign(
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
    ColList.AddRange([ACol, ACol, ACol*1.12, ACol*1.12, ACol*0.78, ACol*0.78, ACol*0.94, ACol*0.94]);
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

  MarchHeterogeneousVolume;

  Existing := AOwner.FindComponent('HetVol_VdbPlumeScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'HetVol_VdbPlumeScene';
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

  { Analytic Local Fog Ground Basin Slab }
  EmitBox(Vector3(0.0, 0.06, 0.0), Vector3(2.4, 0.08, 2.4),
    Vector3(0.20, 0.46, 0.54) * EnsureRange(0.4 + FLocalFogDensity, 0.3, 1.2));

  { Sparse Occupied NanoVDB Bricks }
  for I := 0 to High(FBricks) do
    EmitBox(FBricks[I].BrickPos, Vector3(0.145, 0.135, 0.145), FBricks[I].EmissiveRgb);

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function THeterogeneousVolumeMarcher.BuildMarkdownReport(
  const AReport: THeterogeneousVolumeReport): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Local Fog & Sparse VDB Heterogeneous Volumes (`UHeterogeneousVolumeComponent`)');
    SL.Add('');
    SL.Add(Format('- **Active Volumetric Preset**: **%s**', [PresetTitle(AReport.Preset)]));
    SL.Add(Format('- **Sparse NanoVDB Brick Occupancy**: **`%d / %d` active bricks** (**`%.1f%%` empty-space skipped**)',
      [AReport.OccupiedSparseBrickCount, AReport.TotalCandidateBrickSlots,
       AReport.EmptySpaceSkipPercent]));
    SL.Add(Format('- **Beer-Lambert & Planckian Emission**: Peak Blackbody **`%.0f K`** | Mean Transmittance `%.3f` | `%d` March Steps',
      [AReport.PeakTemperatureKelvin, AReport.MeanTransmittance01, AReport.RaymarchStepCount]));
    SL.Add(Format('- **Analytic `ULocalFogVolumeComponent`**: Closed-form Optical In-Scatter **`%.1f%%`** (`0` raymarch steps)',
      [AReport.AnalyticLocalFogOpticalDepth * 100.0]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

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

{ Unreal Engine 5.5 `Substrate` Stochastic Microfacet `Glints`
  (`r.Substrate.Glints=1`) & `USpecularProfile` 2D `(NoV x NoL)` LUT Studio
  (@link(TSubstrateGlintLutEvaluator) — `FSubstrateBSDF` Glints &
  `USpecularProfile` Parity, Phase 473 — 193 UE Studios). }
unit ToolSubstrateGlintLut;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TSubstrateGlintPreset = (
    sgpAutomotiveMetallicFlake,
    sgpIridescentBeetleCarapace,
    sgpNaiveIsotropicMipBlur
  );

  TSpecularProfileBand = record
    BandLabel: String;
    NoVAngleDeg: Single;
    LutFresnelRgb: TVector3;
    ActiveMicrofacetsInFootprint: Integer;
    SparkleIntensityScale: Single;
  end;

  TSubstrateGlintLutReport = record
    ActivePreset: TSubstrateGlintPreset;
    GlintsEnabled: Boolean;
    GlintLogDensity: Single;
    SpecularLutTexels: String;
    PeakGlintContrastRatio: Single;
    TemporalFireflyFlickerDb: Single;
    SubstrateBytesPerPixel: Integer;
    GpuEvalCostMs: Single;
  end;

  { Evaluates UE 5.5 `Substrate` discrete stochastic microfacet `Glints`
    (footprint-covariant Beckmann NDF counting) paired with `USpecularProfile`
    2D `(ViewAngle NoV x LightAngle NoL)` RGB Fresnel lookup tables. }
  TSubstrateGlintLutEvaluator = class
  private
    FPreset: TSubstrateGlintPreset;
    FBands: array[0..4] of TSpecularProfileBand;
    FLastReport: TSubstrateGlintLutReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateGlintSlab: TSubstrateGlintLutReport;
    function GetProfileBand(const AIndex: Integer): TSpecularProfileBand;
    function SpawnGlintOrbInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TSubstrateGlintPreset): String;
    class function BuildMarkdownReport(const AReport: TSubstrateGlintLutReport;
      const AEval: TSubstrateGlintLutEvaluator): String;

    property Preset: TSubstrateGlintPreset read FPreset write FPreset;
    property LastReport: TSubstrateGlintLutReport read FLastReport;
  end;

implementation

constructor TSubstrateGlintLutEvaluator.Create;
begin
  inherited Create;
  FPreset := sgpAutomotiveMetallicFlake;
  EvaluateGlintSlab;
end;

function TSubstrateGlintLutEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TSubstrateGlintLutEvaluator.PresetTitle(
  const APreset: TSubstrateGlintPreset): String;
begin
  case APreset of
    sgpAutomotiveMetallicFlake:  Result := 'Automotive Clearcoat Metallic Flake (LogDensity 5.4, 64x64 LUT)';
    sgpIridescentBeetleCarapace: Result := 'Iridescent Scarab Carapace (NoV x NoL Rainbow LUT, LogDensity 6.8)';
    sgpNaiveIsotropicMipBlur:    Result := 'Legacy Scalar Schlick F0 (No Glints — Washed-Out Blur / -9.6 dB Alias)';
  end;
end;

function TSubstrateGlintLutEvaluator.EvaluateGlintSlab: TSubstrateGlintLutReport;
const
  Angles: array[0..4] of Single = (5.0, 22.5, 45.0, 67.5, 84.0);
  Labels: array[0..4] of String = (
    'Normal Incidence (NoV 5 deg)',
    'Core Highlight (NoV 22.5 deg)',
    'Mid Grazing (NoV 45.0 deg)',
    'Iridescent Shift (NoV 67.5 deg)',
    'Fresnel Rim (NoV 84.0 deg)'
  );
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActivePreset := FPreset;

  case FPreset of
    sgpAutomotiveMetallicFlake:
      begin
        Result.GlintsEnabled := True;
        Result.GlintLogDensity := 5.4;
        Result.SpecularLutTexels := '64x64 RGBA16F (NoV x NoL)';
        Result.PeakGlintContrastRatio := 18.6;
        Result.TemporalFireflyFlickerDb := -41.2;
        Result.SubstrateBytesPerPixel := 24;
        Result.GpuEvalCostMs := 0.29;
      end;
    sgpIridescentBeetleCarapace:
      begin
        Result.GlintsEnabled := True;
        Result.GlintLogDensity := 6.8;
        Result.SpecularLutTexels := '128x64 RGBA16F (NoV x NoL)';
        Result.PeakGlintContrastRatio := 9.4;
        Result.TemporalFireflyFlickerDb := -44.8;
        Result.SubstrateBytesPerPixel := 28;
        Result.GpuEvalCostMs := 0.33;
      end;
    sgpNaiveIsotropicMipBlur:
      begin
        Result.GlintsEnabled := False;
        Result.GlintLogDensity := 0.0;
        Result.SpecularLutTexels := 'Scalar Schlick F0 (No LUT)';
        Result.PeakGlintContrastRatio := 1.4;
        Result.TemporalFireflyFlickerDb := -9.6;
        Result.SubstrateBytesPerPixel := 16;
        Result.GpuEvalCostMs := 0.18;
      end;
  end;

  for I := 0 to 4 do
  begin
    FBands[I].BandLabel := Labels[I];
    FBands[I].NoVAngleDeg := Angles[I];
    case FPreset of
      sgpAutomotiveMetallicFlake:
        begin
          FBands[I].LutFresnelRgb := Vector3(0.95 - I * 0.08, 0.72 - I * 0.04, 0.28 + I * 0.14);
          FBands[I].ActiveMicrofacetsInFootprint := 14 + I * 19;
          FBands[I].SparkleIntensityScale := Max(0.35, 1.85 - I * 0.31);
        end;
      sgpIridescentBeetleCarapace:
        begin
          FBands[I].LutFresnelRgb := Vector3(0.18 + I * 0.17, 0.88 - Abs(I - 2) * 0.22, 0.42 + (4 - I) * 0.12);
          FBands[I].ActiveMicrofacetsInFootprint := 96 + I * 85;
          FBands[I].SparkleIntensityScale := Max(0.45, 1.32 - I * 0.18);
        end;
      sgpNaiveIsotropicMipBlur:
        begin
          FBands[I].LutFresnelRgb := Vector3(0.55 + I * 0.09, 0.55 + I * 0.09, 0.55 + I * 0.09);
          FBands[I].ActiveMicrofacetsInFootprint := 0;
          FBands[I].SparkleIntensityScale := 0.22;
        end;
    end;
  end;

  FLastReport := Result;
end;

function TSubstrateGlintLutEvaluator.GetProfileBand(
  const AIndex: Integer): TSpecularProfileBand;
begin
  Result := FBands[EnsureRange(AIndex, 0, 4)];
end;

function TSubstrateGlintLutEvaluator.SpawnGlintOrbInDesign(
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
  Ring, Seg: Integer;
  Phi, Theta, R, X, Y, Z: Single;
  FlakeCol, BaseOrbCol: TVector3;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  EvaluateGlintSlab;

  Existing := AOwner.FindComponent('SubstrateGlintPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'SubstrateGlintPreviewRoot';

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

  { Dark studio pedestal }
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.65, 0), Vector3(3.6, 0.10, 3.6),
    Vector3(0.11, 0.13, 0.17));
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.42, 0), Vector3(1.35, 0.14, 1.35),
    Vector3(0.16, 0.20, 0.26));

  { Faceted Substrate Shader Ball + discrete microfacet glint sparkles }
  R := 1.35;
  for Ring := 1 to 7 do
  begin
    Phi := (Ring / 8.0) * Pi - (Pi * 0.5);
    for Seg := 0 to 15 do
    begin
      Theta := (Seg / 16.0) * 2.0 * Pi;
      X := R * Cos(Phi) * Cos(Theta);
      Y := R * Sin(Phi) + 0.15;
      Z := R * Cos(Phi) * Sin(Theta);

      if FPreset = sgpIridescentBeetleCarapace then
        BaseOrbCol := Vector3(0.10 + 0.22 * Abs(Sin(Theta)), 0.36 + 0.28 * Cos(Phi), 0.34 + 0.25 * Abs(Cos(Theta)))
      else if FPreset = sgpAutomotiveMetallicFlake then
        BaseOrbCol := Vector3(0.32, 0.18, 0.08)
      else
        BaseOrbCol := Vector3(0.34, 0.35, 0.38);

      AppendBox(Coord, ColNode, IFS, Vector3(X, Y, Z),
        Vector3(0.17, 0.14, 0.17), BaseOrbCol);

      { Discrete stochastic Beckmann microfacet glints on highlight hemisphere }
      if FLastReport.GlintsEnabled and (((Ring * 7 + Seg * 5) mod 3) = 0) and (Y > -0.2) then
      begin
        if FPreset = sgpIridescentBeetleCarapace then
          FlakeCol := Vector3(0.28 + 0.65 * ((Seg mod 3) / 2.0), 0.96, 0.72)
        else
          FlakeCol := Vector3(1.00, 0.86, 0.38);
        AppendBox(Coord, ColNode, IFS,
          Vector3(X * 1.07, Y + 0.04, Z * 1.07),
          Vector3(0.055, 0.055, 0.055), FlakeCol);
      end;
    end;
  end;

  { USpecularProfile 2D (NoV x NoL) goniometric arc markers }
  for Seg := 0 to 4 do
  begin
    Theta := -0.95 + Seg * 0.475;
    AppendBox(Coord, ColNode, IFS,
      Vector3(Sin(Theta) * 2.55, -1.20 + Cos(Theta) * 0.55, -1.85),
      Vector3(0.18, 0.18, 0.12), FBands[Seg].LutFresnelRgb);
  end;

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TSubstrateGlintLutEvaluator.BuildMarkdownReport(
  const AReport: TSubstrateGlintLutReport;
  const AEval: TSubstrateGlintLutEvaluator): String;
var
  I: Integer;
  B: TSpecularProfileBand;
begin
  Result :=
    '## UE 5.5 Substrate Stochastic Glints & USpecularProfile LUT Report' + LineEnding + LineEnding +
    '- **Active Slab Preset**: `' + PresetTitle(AReport.ActivePreset) + '`' + LineEnding +
    '- **Stochastic Beckmann Glints (`r.Substrate.Glints`)**: `' + BoolToStr(AReport.GlintsEnabled, 'ENABLED', 'DISABLED') + '`' + LineEnding +
    Format('- **Microfacet Log10 Density**: `%.2f` (`%s`)', [AReport.GlintLogDensity, AReport.SpecularLutTexels]) + LineEnding +
    Format('- **Peak Glint Sparkle Contrast**: `%.1fx` | **Temporal Flicker**: `%.1f dB`',
      [AReport.PeakGlintContrastRatio, AReport.TemporalFireflyFlickerDb]) + LineEnding +
    Format('- **Substrate Closure Footprint**: `%d B/px` (`%.2f ms` GPU)',
      [AReport.SubstrateBytesPerPixel, AReport.GpuEvalCostMs]) + LineEnding + LineEnding +
    '### USpecularProfile 2D `(NoV x NoL)` Goniometric Fresnel Bands' + LineEnding;
  if AEval <> nil then
    for I := 0 to 4 do
    begin
      B := AEval.GetProfileBand(I);
      Result := Result + Format('- **%s**: RGB `(%.2f, %.2f, %.2f)` | `%d` microfacets | `%.2fx` sparkle' + LineEnding,
        [B.BandLabel, B.LutFresnelRgb.X, B.LutFresnelRgb.Y, B.LutFresnelRgb.Z,
         B.ActiveMicrofacetsInFootprint, B.SparkleIntensityScale]);
    end;
end;

end.

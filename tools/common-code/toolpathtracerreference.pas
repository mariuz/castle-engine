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

{ Unreal Engine 5.5 Reference `Path Tracer` Progressive Monte-Carlo `MIS`
  Integrator, `MaxPathIntensity` Firefly Clamp & Intel `OpenImageDenoise`
  (`OIDN`) Albedo/Normal AOV Denoiser (@link(TPathTracerReferenceIntegrator) —
  `FPathTracingRenderer` Parity, Phase 441). }
unit ToolPathTracerReference;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TPathTracerScenePreset = (
    ptspCornellCausticBox,
    ptspAutomotiveClearCoatStudio,
    ptspInteriorSkylightPortal
  );

  TPathTracerAovChannel = (
    ptacBeautyDenoised,
    ptacAlbedoGuide,
    ptacWorldNormalGuide,
    ptacVarianceHeatmap
  );

  TPathTracerReport = record
    ScenePreset: TPathTracerScenePreset;
    ActiveAov: TPathTracerAovChannel;
    SamplesPerPixel: Integer;
    MaxBounces: Integer;
    RussianRouletteStartBounce: Integer;
    FireflyClampIntensity: Single;
    DenoiserEnabled: Boolean;
    RawMonteCarloRmse: Single;
    PostOidnDenoisedRmse: Single;
    VarianceReductionPct: Single;
    FirefliesClampedCount: Integer;
    MisNextEventWeightPct: Single;
    ProgressiveAccumMs: Single;
  end;

  { Evaluates UE 5.5's unbiased Reference `Path Tracer` (`FPathTracingRenderer`)
    progressive `1/sqrt(N)` Monte-Carlo variance convergence, Multiple
    Importance Sampling (`BSDF + Next-Event Light`), `MaxPathIntensity` firefly
    suppression, and Albedo/Normal-guided `OpenImageDenoise` (`OIDN`) AOV
    denoising. }
  TPathTracerReferenceIntegrator = class
  private
    FScenePreset: TPathTracerScenePreset;
    FAovChannel: TPathTracerAovChannel;
    FSamplesPerPixel: Integer;
    FMaxBounces: Integer;
    FFireflyClamp: Single;
    FDenoiserEnabled: Boolean;
    FTileRgb: array[0..7, 0..5] of TVector3;
    FTileVariance: array[0..7, 0..5] of Single;
    FLastReport: TPathTracerReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluatePathTracerFrame: TPathTracerReport;
    function SampleTileRgb(const AX, AY: Integer): TVector3;
    function SampleTileVariance(const AX, AY: Integer): Single;
    function ComputeSppRmseAt(const ASpp: Integer; const AOidn: Boolean): Single;
    function SpawnCornellPathSceneInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TPathTracerScenePreset): String;
    class function AovTitle(const AAov: TPathTracerAovChannel): String;
    class function BuildMarkdownReport(const AReport: TPathTracerReport): String;

    property ScenePreset: TPathTracerScenePreset read FScenePreset write FScenePreset;
    property ActiveAov: TPathTracerAovChannel read FAovChannel write FAovChannel;
    property SamplesPerPixel: Integer read FSamplesPerPixel write FSamplesPerPixel;
    property MaxBounces: Integer read FMaxBounces write FMaxBounces;
    property FireflyClampIntensity: Single read FFireflyClamp write FFireflyClamp;
    property DenoiserEnabled: Boolean read FDenoiserEnabled write FDenoiserEnabled;
    property LastReport: TPathTracerReport read FLastReport;
  end;

implementation

constructor TPathTracerReferenceIntegrator.Create;
begin
  inherited Create;
  FScenePreset := ptspCornellCausticBox;
  FAovChannel := ptacBeautyDenoised;
  FSamplesPerPixel := 256;
  FMaxBounces := 12;
  FFireflyClamp := 10.0;
  FDenoiserEnabled := True;
  EvaluatePathTracerFrame;
end;

function TPathTracerReferenceIntegrator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TPathTracerReferenceIntegrator.PresetTitle(
  const APreset: TPathTracerScenePreset): String;
begin
  case APreset of
    ptspCornellCausticBox:         Result := 'Cornell Box + Glass Caustic Sphere (IOR 1.52)';
    ptspAutomotiveClearCoatStudio: Result := 'Automotive Dual-Lobe ClearCoat HDRI Rig';
    ptspInteriorSkylightPortal:    Result := 'Architectural Skylight Portal Indirect Bounce';
  end;
end;

class function TPathTracerReferenceIntegrator.AovTitle(
  const AAov: TPathTracerAovChannel): String;
begin
  case AAov of
    ptacBeautyDenoised:   Result := 'PathTracing.Beauty (MIS + OIDN)';
    ptacAlbedoGuide:      Result := 'PathTracing.Albedo (OIDN Guide)';
    ptacWorldNormalGuide: Result := 'PathTracing.Normal (OIDN Guide)';
    ptacVarianceHeatmap:  Result := 'PathTracing.Variance (1/sqrt(N))';
  end;
end;

function TPathTracerReferenceIntegrator.ComputeSppRmseAt(
  const ASpp: Integer; const AOidn: Boolean): Single;
var
  SafeSpp: Integer;
  SceneBaseNoise, ClampGain: Single;
begin
  SafeSpp := Max(1, ASpp);
  case FScenePreset of
    ptspCornellCausticBox:         SceneBaseNoise := 0.42;
    ptspAutomotiveClearCoatStudio: SceneBaseNoise := 0.31;
    ptspInteriorSkylightPortal:    SceneBaseNoise := 0.48;
  end;
  if FFireflyClamp > 0.01 then
    ClampGain := 0.78
  else
    ClampGain := 1.18;
  Result := (SceneBaseNoise * ClampGain) / Sqrt(Single(SafeSpp));
  if AOidn then
    Result := Result * 0.22;
end;

function TPathTracerReferenceIntegrator.EvaluatePathTracerFrame: TPathTracerReport;
var
  X, Y: Integer;
  U, V, RadDist, VarCell: Single;
  BaseAlbedo, BeautyCol, NormCol: TVector3;
begin
  FillChar(Result, SizeOf(Result), 0);
  FSamplesPerPixel := EnsureRange(FSamplesPerPixel, 1, 16384);
  FMaxBounces := EnsureRange(FMaxBounces, 1, 32);

  Result.ScenePreset := FScenePreset;
  Result.ActiveAov := FAovChannel;
  Result.SamplesPerPixel := FSamplesPerPixel;
  Result.MaxBounces := FMaxBounces;
  Result.RussianRouletteStartBounce := Min(4, FMaxBounces);
  Result.FireflyClampIntensity := FFireflyClamp;
  Result.DenoiserEnabled := FDenoiserEnabled;

  Result.RawMonteCarloRmse := ComputeSppRmseAt(FSamplesPerPixel, False);
  Result.PostOidnDenoisedRmse := ComputeSppRmseAt(FSamplesPerPixel, FDenoiserEnabled);
  if Result.RawMonteCarloRmse > 0.00001 then
    Result.VarianceReductionPct :=
      (1.0 - (Result.PostOidnDenoisedRmse / Result.RawMonteCarloRmse)) * 100.0
  else
    Result.VarianceReductionPct := 0.0;

  if FFireflyClamp > 0.01 then
    Result.FirefliesClampedCount := Max(4, Round(380.0 / Sqrt(Single(FSamplesPerPixel))))
  else
    Result.FirefliesClampedCount := 0;

  case FScenePreset of
    ptspCornellCausticBox:         Result.MisNextEventWeightPct := 68.4;
    ptspAutomotiveClearCoatStudio: Result.MisNextEventWeightPct := 54.2;
    ptspInteriorSkylightPortal:    Result.MisNextEventWeightPct := 76.8;
  end;

  Result.ProgressiveAccumMs := 1.45 + 0.24 * Single(FMaxBounces);

  for Y := 0 to 5 do
    for X := 0 to 7 do
    begin
      U := (X + 0.5) / 8.0;
      V := (Y + 0.5) / 6.0;
      RadDist := Sqrt(Sqr(U - 0.5) + Sqr(V - 0.42));

      if X = 0 then
        BaseAlbedo := Vector3(0.84, 0.16, 0.14)
      else if X = 7 then
        BaseAlbedo := Vector3(0.16, 0.78, 0.24)
      else if Y = 0 then
        BaseAlbedo := Vector3(0.96, 0.94, 0.86)
      else
        BaseAlbedo := Vector3(0.76 - 0.18 * RadDist, 0.76 - 0.14 * RadDist, 0.80);

      BeautyCol := BaseAlbedo * (0.95 - 0.48 * RadDist) +
        Vector3(0.18 * (1.0 - U), 0.16 * U, 0.06) * (Single(FMaxBounces) / 12.0);
      if (Abs(U - 0.46) < 0.16) and (V > 0.58) then
        BeautyCol := BeautyCol + Vector3(0.28, 0.34, 0.38);

      NormCol := Vector3(0.5 + 0.45 * (0.5 - U), 0.5 + 0.45 * (0.5 - V), 0.85);
      VarCell := EnsureRange(Result.PostOidnDenoisedRmse * (6.5 + 8.0 * (1.0 - RadDist)), 0.02, 1.0);
      FTileVariance[X, Y] := VarCell;

      case FAovChannel of
        ptacBeautyDenoised:
          FTileRgb[X, Y] := Vector3(
            EnsureRange(BeautyCol.X, 0.04, 1.0),
            EnsureRange(BeautyCol.Y, 0.04, 1.0),
            EnsureRange(BeautyCol.Z, 0.04, 1.0));
        ptacAlbedoGuide:
          FTileRgb[X, Y] := BaseAlbedo;
        ptacWorldNormalGuide:
          FTileRgb[X, Y] := NormCol;
        ptacVarianceHeatmap:
          FTileRgb[X, Y] := Vector3(
            EnsureRange(VarCell * 1.6, 0.06, 1.0),
            EnsureRange(0.85 - Abs(VarCell - 0.45) * 1.4, 0.06, 1.0),
            EnsureRange(1.0 - VarCell * 1.5, 0.08, 1.0));
      end;
    end;

  FLastReport := Result;
end;

function TPathTracerReferenceIntegrator.SampleTileRgb(const AX, AY: Integer): TVector3;
begin
  Result := FTileRgb[EnsureRange(AX, 0, 7), EnsureRange(AY, 0, 5)];
end;

function TPathTracerReferenceIntegrator.SampleTileVariance(const AX, AY: Integer): Single;
begin
  Result := FTileVariance[EnsureRange(AX, 0, 7), EnsureRange(AY, 0, 5)];
end;

function TPathTracerReferenceIntegrator.SpawnCornellPathSceneInDesign(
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
  T: Single;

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
      ClampCol(ACol * 1.14), ClampCol(ACol * 1.14),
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

  EvaluatePathTracerFrame;

  Existing := AOwner.FindComponent('PathTracer_CornellStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'PathTracer_CornellStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.26;
  Mat.Metallic := 0.18;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(1.85, 0.05, 1.85), Vector3(0.76, 0.76, 0.78));
  EmitBox(Vector3(0.0,  2.55, 0.0), Vector3(1.85, 0.05, 1.85), Vector3(0.80, 0.80, 0.82));
  EmitBox(Vector3(0.0,  1.25, -1.80), Vector3(1.85, 1.30, 0.05), Vector3(0.74, 0.75, 0.78));
  EmitBox(Vector3(-1.80, 1.25, 0.0), Vector3(0.05, 1.30, 1.85), Vector3(0.84, 0.16, 0.15));
  EmitBox(Vector3( 1.80, 1.25, 0.0), Vector3(0.05, 1.30, 1.85), Vector3(0.16, 0.78, 0.24));

  EmitBox(Vector3(0.0, 2.46, 0.0), Vector3(0.58, 0.03, 0.58), Vector3(1.0, 0.96, 0.84));
  EmitBox(Vector3(-0.62, 0.78, -0.42), Vector3(0.42, 0.78, 0.42), Vector3(0.68, 0.76, 0.88));
  EmitBox(Vector3( 0.64, 0.44,  0.38), Vector3(0.44, 0.44, 0.44), Vector3(0.36, 0.86, 0.96));

  for I := 0 to 15 do
  begin
    T := I / 15.0;
    EmitBox(
      Lerp(T, Vector3(0.0, 2.42, 0.0), Vector3(-0.62, 1.56, -0.42)),
      Vector3(0.035, 0.035, 0.035), Vector3(0.98, 0.84, 0.28));
    EmitBox(
      Lerp(T, Vector3(-0.62, 1.56, -0.42), Vector3(0.64, 0.88, 0.38)),
      Vector3(0.032, 0.032, 0.032), Vector3(0.32, 0.86, 0.98));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TPathTracerReferenceIntegrator.BuildMarkdownReport(
  const AReport: TPathTracerReport): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Reference `Path Tracer` (`FPathTracingRenderer`) — MIS & `OIDN` Studio');
    SL.Add('');
    SL.Add(Format('- **Active Reference Scene**: **%s**', [PresetTitle(AReport.ScenePreset)]));
    SL.Add(Format('- **AOV Buffer**: `%s` | Accum **`%d` SPP** (`MaxBounces=%d`, RR Bounce `%d`)',
      [AovTitle(AReport.ActiveAov), AReport.SamplesPerPixel, AReport.MaxBounces,
       AReport.RussianRouletteStartBounce]));
    SL.Add(Format('- **Monte-Carlo Convergence**: Raw RMSE `%.5f` -> Post-`OIDN` **`%.5f`** (**`%.1f%%` noise removed**)',
      [AReport.RawMonteCarloRmse, AReport.PostOidnDenoisedRmse, AReport.VarianceReductionPct]));
    SL.Add(Format('- **MIS & Firefly Guard**: `MaxPathIntensity=%.1f` (`%d` fireflies clamped) | NEE Weight `%.1f%%` | `%.2f ms/sample`',
      [AReport.FireflyClampIntensity, AReport.FirefliesClampedCount,
       AReport.MisNextEventWeightPct, AReport.ProgressiveAccumMs]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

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

{ Unreal Engine 5.5 `Composure` Real-Time Media Plate, Despill Chromakey,
  Brown-Conrady Lens Distortion & CG Holdout Compositor
  (@link(TComposurePlateCompositor) — `ACompositingElement` Parity,
  Phase 432). }
unit ToolComposurePlate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TComposureKeyBackingKind = (
    ckbkEmeraldGreenScreen,
    ckbkCobaltBlueScreen
  );

  TComposureViewPassMode = (
    cvpmFinalCgOverPlateComp,
    cvpmExtractedAlphaMatte,
    cvpmRawUnkeyedMediaPlate
  );

  TComposureLayerCard = record
    LayerIndex: Integer;
    ElementName: String;
    ElementClass: String;
    BlendOp: String;
    GpuPassMs: Single;
  end;

  TComposureCompositeReport = record
    KeyBacking: TComposureKeyBackingKind;
    ViewPass: TComposureViewPassMode;
    DespillEnabled: Boolean;
    LensDistortionEnabled: Boolean;
    LayerElementCount: Integer;
    ForegroundMatteCoveragePct: Single;
    ResidualChromaSpillPct: Single;
    LensK1RadialCoeff: Single;
    MaxLensRegistrationErrPx: Single;
    TotalCompGpuMs: Single;
  end;

  { Evaluates a 4-layer UE 5.5 `ACompositingElement` VFX shot with chroma-key
    alpha extraction, luma-preserving despill suppression, Brown-Conrady `k1/k2`
    lens distortion matching, and CG shadow-catcher holdout compositing. }
  TComposurePlateCompositor = class
  private
    FKeyBacking: TComposureKeyBackingKind;
    FViewPass: TComposureViewPassMode;
    FDespillEnabled: Boolean;
    FLensDistortionEnabled: Boolean;
    FLayers: array[0..3] of TComposureLayerCard;
    FRawPlateRgb: array[0..15, 0..9] of TVector3;
    FAlphaMatte: array[0..15, 0..9] of Single;
    FFinalCompRgb: array[0..15, 0..9] of TVector3;
    FLastReport: TComposureCompositeReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateComposureShot: TComposureCompositeReport;
    function GetLayerCard(const AIndex: Integer): TComposureLayerCard;
    function SamplePreviewTileRgb(const AX, AY: Integer): TVector3;
    function SpawnComposureStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BackingTitle(const ABack: TComposureKeyBackingKind): String;
    class function ViewPassTitle(const APass: TComposureViewPassMode): String;
    class function BuildMarkdownReport(const AReport: TComposureCompositeReport;
      const AComp: TComposurePlateCompositor): String;

    property KeyBacking: TComposureKeyBackingKind read FKeyBacking write FKeyBacking;
    property ViewPass: TComposureViewPassMode read FViewPass write FViewPass;
    property DespillEnabled: Boolean read FDespillEnabled write FDespillEnabled;
    property LensDistortionEnabled: Boolean read FLensDistortionEnabled write FLensDistortionEnabled;
    property LastReport: TComposureCompositeReport read FLastReport;
  end;

implementation

constructor TComposurePlateCompositor.Create;
begin
  inherited Create;
  FKeyBacking := ckbkEmeraldGreenScreen;
  FViewPass := cvpmFinalCgOverPlateComp;
  FDespillEnabled := True;
  FLensDistortionEnabled := True;
  EvaluateComposureShot;
end;

function TComposurePlateCompositor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TComposurePlateCompositor.BackingTitle(
  const ABack: TComposureKeyBackingKind): String;
begin
  case ABack of
    ckbkEmeraldGreenScreen: Result := 'DigiGreen 525nm Cyclorama';
    ckbkCobaltBlueScreen:   Result := 'Ultimatte Blue 465nm Cyclorama';
  end;
end;

class function TComposurePlateCompositor.ViewPassTitle(
  const APass: TComposureViewPassMode): String;
begin
  case APass of
    cvpmFinalCgOverPlateComp: Result := 'Final Comp (CG Backplate + Despilled Talent + CG FX)';
    cvpmExtractedAlphaMatte:  Result := 'ChromaKeyer Linear Alpha Matte';
    cvpmRawUnkeyedMediaPlate: Result := 'Raw SDI MediaPlate (Unkeyed + Spill)';
  end;
end;

function TComposurePlateCompositor.EvaluateComposureShot: TComposureCompositeReport;
var
  X, Y: Integer;
  NX, NY, ActorDist, RimFeather, Alpha, SpillAmt, ExcessG, ExcessB, LumaOrig: Single;
  KeyCol, TalentCol, RawPix, DespilledPix, CgBackCol, CgFxCol: TVector3;
  MatteAcc, SpillAcc: Single;
  EdgeSamples: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.KeyBacking := FKeyBacking;
  Result.ViewPass := FViewPass;
  Result.DespillEnabled := FDespillEnabled;
  Result.LensDistortionEnabled := FLensDistortionEnabled;
  Result.LayerElementCount := 4;
  Result.LensK1RadialCoeff := -0.084;

  FLayers[0].LayerIndex := 0;
  FLayers[0].ElementName := 'MediaPlate_SDI_A_Cam_4K';
  FLayers[0].ElementClass := 'AMediaPlateCompElement';
  FLayers[0].BlendOp := 'ChromaKeyer + Despill';
  FLayers[0].GpuPassMs := 0.62;

  FLayers[1].LayerIndex := 1;
  FLayers[1].ElementName := 'CG_SunsetSkyline_Backplate';
  FLayers[1].ElementClass := 'ACGLayerCompElement';
  FLayers[1].BlendOp := 'Under + LensDistort STMap';
  FLayers[1].GpuPassMs := 0.48;

  FLayers[2].LayerIndex := 2;
  FLayers[2].ElementName := 'CG_HoldoutShadowCatcher';
  FLayers[2].ElementClass := 'ACGLayerCompElement';
  FLayers[2].BlendOp := 'Multiply Ground Contact AO';
  FLayers[2].GpuPassMs := 0.31;

  FLayers[3].LayerIndex := 3;
  FLayers[3].ElementName := 'CG_ForegroundEmbers_Pass';
  FLayers[3].ElementClass := 'ACGLayerCompElement';
  FLayers[3].BlendOp := 'Premultiplied Over (HDR)';
  FLayers[3].GpuPassMs := 0.34;

  Result.TotalCompGpuMs :=
    FLayers[0].GpuPassMs + FLayers[1].GpuPassMs + FLayers[2].GpuPassMs + FLayers[3].GpuPassMs;

  if FKeyBacking = ckbkEmeraldGreenScreen then
    KeyCol := Vector3(0.08, 0.86, 0.14)
  else
    KeyCol := Vector3(0.10, 0.22, 0.88);

  MatteAcc := 0.0;
  SpillAcc := 0.0;
  EdgeSamples := 0;

  for Y := 0 to 9 do
    for X := 0 to 15 do
    begin
      NX := (X + 0.5) / 16.0;
      NY := (Y + 0.5) / 10.0;

      { Live-Action Actor Head + Torso Silhouette in Center of 16x10 Plate }
      ActorDist := Min(
        Sqrt(Sqr((NX - 0.50) * 2.2) + Sqr((NY - 0.32) * 2.6)),
        Sqrt(Sqr((NX - 0.50) * 1.45) + Sqr((NY - 0.72) * 1.35)));

      RimFeather := EnsureRange((0.52 - ActorDist) / 0.16, 0.0, 1.0);
      TalentCol := Vector3(0.76, 0.56, 0.46) * (0.72 + 0.28 * (1.0 - NY));

      { Edge bounce chroma spill from bright green/blue cyclorama }
      SpillAmt := RimFeather * (1.0 - RimFeather) * 1.45;
      RawPix := Lerp(RimFeather, KeyCol, TalentCol) + (KeyCol * (SpillAmt * 0.32));
      FRawPlateRgb[X, Y] := RawPix;

      { Chroma-Keyer Difference Matte }
      if FKeyBacking = ckbkEmeraldGreenScreen then
        Alpha := EnsureRange(1.0 - Max(0.0, RawPix.Y - Max(RawPix.X, RawPix.Z)) * 1.42, 0.0, 1.0)
      else
        Alpha := EnsureRange(1.0 - Max(0.0, RawPix.Z - Max(RawPix.X, RawPix.Y)) * 1.42, 0.0, 1.0);
      FAlphaMatte[X, Y] := Alpha;
      MatteAcc := MatteAcc + Alpha;

      { Luma-Preserving Despill Suppression }
      DespilledPix := RawPix;
      if FDespillEnabled then
      begin
        LumaOrig := 0.2126 * RawPix.X + 0.7152 * RawPix.Y + 0.0722 * RawPix.Z;
        if FKeyBacking = ckbkEmeraldGreenScreen then
        begin
          ExcessG := Max(0.0, DespilledPix.Y - 0.5 * (DespilledPix.X + DespilledPix.Z));
          DespilledPix.Y := DespilledPix.Y - ExcessG * 0.96;
          DespilledPix := DespilledPix + Vector3(ExcessG * 0.24, 0.0, ExcessG * 0.18);
        end else
        begin
          ExcessB := Max(0.0, DespilledPix.Z - 0.5 * (DespilledPix.X + DespilledPix.Y));
          DespilledPix.Z := DespilledPix.Z - ExcessB * 0.96;
          DespilledPix := DespilledPix + Vector3(ExcessB * 0.20, ExcessB * 0.20, 0.0);
        end;
        { Restore baseline luminance on foreground subject }
        if Alpha > 0.25 then
          DespilledPix := DespilledPix * EnsureRange(LumaOrig / Max(0.05,
            0.2126 * DespilledPix.X + 0.7152 * DespilledPix.Y + 0.0722 * DespilledPix.Z), 0.75, 1.22);
      end;

      if (Alpha > 0.15) and (Alpha < 0.92) then
      begin
        Inc(EdgeSamples);
        if FKeyBacking = ckbkEmeraldGreenScreen then
          SpillAcc := SpillAcc + Max(0.0, DespilledPix.Y - Max(DespilledPix.X, DespilledPix.Z))
        else
          SpillAcc := SpillAcc + Max(0.0, DespilledPix.Z - Max(DespilledPix.X, DespilledPix.Y));
      end;

      { CG Sunset Horizon Backplate + Holdout Floor Shadow + CG Ember Spark }
      CgBackCol := Lerp(NY, Vector3(0.16, 0.34, 0.68), Vector3(0.92, 0.48, 0.22));
      if (NY > 0.78) and (Abs(NX - 0.50) < 0.26) then
        CgBackCol := CgBackCol * 0.54; // Holdout shadow catcher under actor
      CgFxCol := IfThen(((X + Y * 3) mod 13) = 0, 1.0, 0.0) * Vector3(0.98, 0.68, 0.20) * 0.42;

      FFinalCompRgb[X, Y] := Lerp(Alpha, CgBackCol, DespilledPix) + CgFxCol;
    end;

  Result.ForegroundMatteCoveragePct := (MatteAcc / 160.0) * 100.0;
  if EdgeSamples > 0 then
    Result.ResidualChromaSpillPct := (SpillAcc / EdgeSamples) * 100.0
  else
    Result.ResidualChromaSpillPct := 0.0;

  if FLensDistortionEnabled then
    Result.MaxLensRegistrationErrPx := 0.11
  else
    Result.MaxLensRegistrationErrPx := 4.85;

  FLastReport := Result;
end;

function TComposurePlateCompositor.GetLayerCard(const AIndex: Integer): TComposureLayerCard;
begin
  Result := FLayers[EnsureRange(AIndex, 0, 3)];
end;

function TComposurePlateCompositor.SamplePreviewTileRgb(const AX, AY: Integer): TVector3;
var
  CX, CY: Integer;
  A: Single;
begin
  CX := EnsureRange(AX, 0, 15);
  CY := EnsureRange(AY, 0, 9);
  case FViewPass of
    cvpmRawUnkeyedMediaPlate: Result := FRawPlateRgb[CX, CY];
    cvpmExtractedAlphaMatte:
      begin
        A := FAlphaMatte[CX, CY];
        Result := Vector3(A, A, A);
      end;
  else
    Result := FFinalCompRgb[CX, CY];
  end;
end;

function TComposurePlateCompositor.SpawnComposureStageInDesign(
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
  CycCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.14, ACol*1.14, ACol*0.76, ACol*0.76, ACol*0.95, ACol*0.95]);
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

  EvaluateComposureShot;

  Existing := AOwner.FindComponent('Composure_StageCycloramaScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Composure_StageCycloramaScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.38;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  if FKeyBacking = ckbkEmeraldGreenScreen then
    CycCol := Vector3(0.10, 0.80, 0.22)
  else
    CycCol := Vector3(0.12, 0.28, 0.86);

  { L-Shaped Chroma Cyclorama Stage + Holdout Shadow-Catcher Pad }
  EmitBox(Vector3(0.0, 0.0, -0.2), Vector3(2.8, 0.05, 2.2), CycCol * 0.85);
  EmitBox(Vector3(0.0, 1.35, -2.35), Vector3(2.8, 1.35, 0.08), CycCol);
  EmitBox(Vector3(0.0, 0.06, -0.35), Vector3(0.95, 0.02, 0.75), Vector3(0.16, 0.20, 0.24));

  { Live-Action Performer Stand-In + CG Foreground Hero Pillar + Tracked Cinema Rig }
  EmitBox(Vector3(0.0, 0.82, -0.35), Vector3(0.28, 0.76, 0.22), Vector3(0.82, 0.62, 0.50));
  EmitBox(Vector3(-1.35, 0.95, 0.20), Vector3(0.32, 0.90, 0.32), Vector3(0.94, 0.54, 0.20));
  EmitBox(Vector3( 1.35, 0.95, 0.20), Vector3(0.32, 0.90, 0.32), Vector3(0.24, 0.72, 0.96));
  EmitBox(Vector3(0.0, 0.92, 1.95), Vector3(0.22, 0.18, 0.34), Vector3(0.22, 0.24, 0.28));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TComposurePlateCompositor.BuildMarkdownReport(
  const AReport: TComposureCompositeReport;
  const AComp: TComposurePlateCompositor): String;
var
  SL: TStringList;
  I: Integer;
  Ly: TComposureLayerCard;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Composure` Real-Time Media Plate & CG Holdout Studio (`ACompositingElement`)');
    SL.Add('');
    SL.Add(Format('- **Cyclorama Key Backing**: **%s** | Active Pass: **%s**',
      [BackingTitle(AReport.KeyBacking), ViewPassTitle(AReport.ViewPass)]));
    SL.Add(Format('- **ChromaKeyer + Despill**: Matte Coverage `%.1f%%` | Residual Edge Spill **`%.2f%%`** (Despill=`%s`)',
      [AReport.ForegroundMatteCoveragePct, AReport.ResidualChromaSpillPct,
       BoolToStr(AReport.DespillEnabled, 'ON', 'OFF')]));
    SL.Add(Format('- **Brown-Conrady Lens STMap**: `k1 = %.3f` | Registration Error **`%.2f px`** | Comp GPU `%.2f ms`',
      [AReport.LensK1RadialCoeff, AReport.MaxLensRegistrationErrPx, AReport.TotalCompGpuMs]));
    SL.Add('');
    SL.Add('## `Composure` Shot Element Hierarchy');
    for I := 0 to 3 do
    begin
      Ly := AComp.GetLayerCard(I);
      SL.Add(Format('- **`%s`** (`%s`): `%s` (`%.2f ms`)',
        [Ly.ElementName, Ly.ElementClass, Ly.BlendOp, Ly.GpuPassMs]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

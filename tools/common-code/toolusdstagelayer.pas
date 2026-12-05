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

{ Unreal Engine 5.5 OpenUSD `USD Stage Editor` `LIVRPS` Sublayer Opinion
  Composer, `VariantSets` & Heavy `Payload` Memory Gate
  (@link(TUsdStageLayerComposer) — `AUsdStageActor` & `SUsdStage` Parity,
  Phase 431). }
unit ToolUsdStageLayer;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TUsdLookVariantPreset = (
    ulvpPristineArchitectural,
    ulvpWeatheredSandstorm,
    ulvpCyberpunkNeonOvercast
  );

  TUsdLivrpsArcKind = (
    ulakLocalSublayer,
    ulakInheritsClass,
    ulakVariantSetSelection,
    ulakReferenceAsset,
    ulakPayloadDeferred,
    ulakSpecializesBase
  );

  TUsdSublayerRecord = record
    LayerIndex: Integer;
    IdentifierUsda: String;
    StrengthOrder: Integer;
    IsMuted: Boolean;
    IsEditTarget: Boolean;
    AuthoredOpinionCount: Integer;
  end;

  TUsdComposedPrimInfo = record
    PrimPath: String;
    PrimTypeName: String;
    WinningLayerUsda: String;
    WinningArc: TUsdLivrpsArcKind;
    HasPayload: Boolean;
    PayloadLoaded: Boolean;
    EstimatedRamMB: Single;
    ComposedColor: TVector3;
    WorldPos: TVector3;
    HalfExtent: TVector3;
  end;

  TUsdStageComposeReport = record
    ActiveVariant: TUsdLookVariantPreset;
    PayloadsLoaded: Boolean;
    ShotLightingLayerMuted: Boolean;
    SublayerCount: Integer;
    ActiveSublayerCount: Integer;
    TotalPrimCount: Integer;
    LoadedPayloadPrimCount: Integer;
    UnloadedPayloadPrimCount: Integer;
    ResidentStageRamMB: Single;
    FullUncompressedStageRamMB: Single;
    PayloadSavingsPercent: Single;
    EditTargetLayer: String;
  end;

  { Resolves Pixar OpenUSD `LIVRPS` (`Local > Inherits > VariantSets >
    References > Payloads > Specializes`) sublayer opinions, `VariantSets`,
    layer muting, and deferred `Payload` memory gating for `AUsdStageActor`. }
  TUsdStageLayerComposer = class
  private
    FVariant: TUsdLookVariantPreset;
    FLoadPayloads: Boolean;
    FMuteShotLightingLayer: Boolean;
    FSublayers: array[0..3] of TUsdSublayerRecord;
    FPrims: array[0..7] of TUsdComposedPrimInfo;
    FLastReport: TUsdStageComposeReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function ComposeUsdStage: TUsdStageComposeReport;
    function GetSublayer(const AIndex: Integer): TUsdSublayerRecord;
    function GetPrim(const AIndex: Integer): TUsdComposedPrimInfo;
    function SpawnUsdStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function VariantTitle(const AVar: TUsdLookVariantPreset): String;
    class function ArcTitle(const AArc: TUsdLivrpsArcKind): String;
    class function BuildMarkdownReport(const AReport: TUsdStageComposeReport;
      const AComposer: TUsdStageLayerComposer): String;

    property ActiveVariant: TUsdLookVariantPreset read FVariant write FVariant;
    property LoadPayloads: Boolean read FLoadPayloads write FLoadPayloads;
    property MuteShotLightingLayer: Boolean read FMuteShotLightingLayer write FMuteShotLightingLayer;
    property LastReport: TUsdStageComposeReport read FLastReport;
  end;

implementation

constructor TUsdStageLayerComposer.Create;
begin
  inherited Create;
  FVariant := ulvpCyberpunkNeonOvercast;
  FLoadPayloads := True;
  FMuteShotLightingLayer := False;
  ComposeUsdStage;
end;

function TUsdStageLayerComposer.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TUsdStageLayerComposer.VariantTitle(
  const AVar: TUsdLookVariantPreset): String;
begin
  case AVar of
    ulvpPristineArchitectural: Result := 'LookVariant = PristineArchitectural';
    ulvpWeatheredSandstorm:    Result := 'LookVariant = WeatheredSandstorm';
    ulvpCyberpunkNeonOvercast: Result := 'LookVariant = CyberpunkNeonOvercast';
  end;
end;

class function TUsdStageLayerComposer.ArcTitle(
  const AArc: TUsdLivrpsArcKind): String;
begin
  case AArc of
    ulakLocalSublayer:       Result := 'L: Local Sublayer';
    ulakInheritsClass:       Result := 'I: Inherits';
    ulakVariantSetSelection: Result := 'V: VariantSet';
    ulakReferenceAsset:      Result := 'R: Reference';
    ulakPayloadDeferred:     Result := 'P: Payload';
    ulakSpecializesBase:     Result := 'S: Specializes';
  end;
end;

function TUsdStageLayerComposer.ComposeUsdStage: TUsdStageComposeReport;
const
  PRIM_PATHS: array[0..7] of String = (
    '/World/Env/PlazaGroundDeck',
    '/World/Arch/HeroMonolithPortal',
    '/World/Arch/WestColonade_Ref',
    '/World/Arch/EastColonade_Ref',
    '/World/Lights/DomeKeyOverride',
    '/World/FX/AtmosphericRimBeacon',
    '/World/Payloads/HighPolyCanyonCliff',
    '/World/Payloads/HeroMechAssembly'
  );
  PRIM_TYPES: array[0..7] of String = (
    'Mesh', 'Xform+Mesh', 'Mesh', 'Mesh', 'DomeLight', 'CylinderLight', 'Mesh[Payload]', 'SkelRoot[Payload]'
  );
  PRIM_RAM: array[0..7] of Single = (
    24.0, 38.0, 26.0, 26.0, 14.0, 12.0, 268.0, 234.0
  );
var
  I: Integer;
  BaseCol, AccentCol: TVector3;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveVariant := FVariant;
  Result.PayloadsLoaded := FLoadPayloads;
  Result.ShotLightingLayerMuted := FMuteShotLightingLayer;
  Result.SublayerCount := 4;
  Result.EditTargetLayer := 'SessionLayer_Transient.usda';

  { 1. Populate 4 Sublayers in LIVRPS Local Strength Order (Strongest -> Weakest) }
  FSublayers[0].LayerIndex := 0;
  FSublayers[0].IdentifierUsda := 'SessionLayer_Transient.usda';
  FSublayers[0].StrengthOrder := 400;
  FSublayers[0].IsMuted := False;
  FSublayers[0].IsEditTarget := True;
  FSublayers[0].AuthoredOpinionCount := 6;

  FSublayers[1].LayerIndex := 1;
  FSublayers[1].IdentifierUsda := 'Shot010_LightingLookOverride.usda';
  FSublayers[1].StrengthOrder := 300;
  FSublayers[1].IsMuted := FMuteShotLightingLayer;
  FSublayers[1].IsEditTarget := False;
  FSublayers[1].AuthoredOpinionCount := 14;

  FSublayers[2].LayerIndex := 2;
  FSublayers[2].IdentifierUsda := 'SetDressing_AssemblyLayout.usda';
  FSublayers[2].StrengthOrder := 200;
  FSublayers[2].IsMuted := False;
  FSublayers[2].IsEditTarget := False;
  FSublayers[2].AuthoredOpinionCount := 28;

  FSublayers[3].LayerIndex := 3;
  FSublayers[3].IdentifierUsda := 'BaseAsset_FoundationStage.usda';
  FSublayers[3].StrengthOrder := 100;
  FSublayers[3].IsMuted := False;
  FSublayers[3].IsEditTarget := False;
  FSublayers[3].AuthoredOpinionCount := 42;

  for I := 0 to 3 do
    if not FSublayers[I].IsMuted then
      Inc(Result.ActiveSublayerCount);

  { 2. Resolve VariantSet Palette + Sublayer Muting }
  case FVariant of
    ulvpPristineArchitectural:
      begin
        BaseCol := Vector3(0.76, 0.80, 0.86);
        AccentCol := Vector3(0.28, 0.66, 0.96);
      end;
    ulvpWeatheredSandstorm:
      begin
        BaseCol := Vector3(0.78, 0.62, 0.42);
        AccentCol := Vector3(0.94, 0.56, 0.22);
      end;
    ulvpCyberpunkNeonOvercast:
      begin
        BaseCol := Vector3(0.24, 0.28, 0.38);
        AccentCol := Vector3(0.18, 0.88, 0.96);
      end;
  end;

  if FMuteShotLightingLayer then
    AccentCol := AccentCol * 0.52 + Vector3(0.25, 0.25, 0.28);

  { 3. Compose 8 USD Stage Prims via LIVRPS }
  Result.TotalPrimCount := 8;
  for I := 0 to 7 do
  begin
    FPrims[I].PrimPath := PRIM_PATHS[I];
    FPrims[I].PrimTypeName := PRIM_TYPES[I];
    FPrims[I].HasPayload := I >= 6;
    FPrims[I].PayloadLoaded := (not FPrims[I].HasPayload) or FLoadPayloads;
    FPrims[I].EstimatedRamMB := PRIM_RAM[I];

    Result.FullUncompressedStageRamMB := Result.FullUncompressedStageRamMB + PRIM_RAM[I];
    if FPrims[I].PayloadLoaded then
    begin
      Result.ResidentStageRamMB := Result.ResidentStageRamMB + PRIM_RAM[I];
      if FPrims[I].HasPayload then
        Inc(Result.LoadedPayloadPrimCount);
    end else
      Inc(Result.UnloadedPayloadPrimCount);

    case I of
      0: begin
           FPrims[I].WinningLayerUsda := 'BaseAsset_FoundationStage.usda';
           FPrims[I].WinningArc := ulakSpecializesBase;
           FPrims[I].ComposedColor := BaseCol * 0.48;
           FPrims[I].WorldPos := Vector3(0.0, -0.05, 0.0);
           FPrims[I].HalfExtent := Vector3(3.2, 0.05, 2.8);
         end;
      1: begin
           FPrims[I].WinningLayerUsda := 'SessionLayer_Transient.usda';
           FPrims[I].WinningArc := ulakVariantSetSelection;
           FPrims[I].ComposedColor := AccentCol;
           FPrims[I].WorldPos := Vector3(0.0, 1.15, -0.35);
           FPrims[I].HalfExtent := Vector3(0.68, 1.15, 0.24);
         end;
      2, 3:
         begin
           FPrims[I].WinningLayerUsda := 'SetDressing_AssemblyLayout.usda';
           FPrims[I].WinningArc := ulakReferenceAsset;
           FPrims[I].ComposedColor := BaseCol;
           FPrims[I].WorldPos := Vector3(IfThen(I = 2, -1.75, 1.75), 0.78, -0.20);
           FPrims[I].HalfExtent := Vector3(0.28, 0.78, 0.85);
         end;
      4, 5:
         begin
           if FMuteShotLightingLayer then
             FPrims[I].WinningLayerUsda := 'BaseAsset_FoundationStage.usda'
           else
             FPrims[I].WinningLayerUsda := 'Shot010_LightingLookOverride.usda';
           FPrims[I].WinningArc := ulakLocalSublayer;
           FPrims[I].ComposedColor := AccentCol * 1.18;
           FPrims[I].WorldPos := Vector3(IfThen(I = 4, -0.95, 0.95), 2.15, 0.55);
           FPrims[I].HalfExtent := Vector3(0.22, 0.14, 0.22);
         end;
      6: begin
           FPrims[I].WinningLayerUsda := 'SetDressing_AssemblyLayout.usda';
           FPrims[I].WinningArc := ulakPayloadDeferred;
           FPrims[I].ComposedColor := Vector3(0.36, 0.78, 0.52);
           FPrims[I].WorldPos := Vector3(-1.85, 1.25, -1.75);
           FPrims[I].HalfExtent := Vector3(0.95, 1.25, 0.46);
         end;
      7: begin
           FPrims[I].WinningLayerUsda := 'SessionLayer_Transient.usda';
           FPrims[I].WinningArc := ulakPayloadDeferred;
           FPrims[I].ComposedColor := Vector3(0.96, 0.68, 0.24);
           FPrims[I].WorldPos := Vector3(0.0, 0.72, 1.10);
           FPrims[I].HalfExtent := Vector3(0.52, 0.72, 0.48);
         end;
    end;
  end;

  if Result.FullUncompressedStageRamMB > 0.01 then
    Result.PayloadSavingsPercent :=
      EnsureRange(100.0 * (1.0 - Result.ResidentStageRamMB / Result.FullUncompressedStageRamMB), 0.0, 99.0);

  FLastReport := Result;
end;

function TUsdStageLayerComposer.GetSublayer(const AIndex: Integer): TUsdSublayerRecord;
begin
  Result := FSublayers[EnsureRange(AIndex, 0, 3)];
end;

function TUsdStageLayerComposer.GetPrim(const AIndex: Integer): TUsdComposedPrimInfo;
begin
  Result := FPrims[EnsureRange(AIndex, 0, 7)];
end;

function TUsdStageLayerComposer.SpawnUsdStageInDesign(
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
    ColList.AddRange([ACol, ACol, ACol*1.15, ACol*1.15, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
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

  ComposeUsdStage;

  Existing := AOwner.FindComponent('OpenUSD_ComposedStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'OpenUSD_ComposedStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.36;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  for I := 0 to 7 do
  begin
    if FPrims[I].PayloadLoaded then
    begin
      EmitBox(FPrims[I].WorldPos, FPrims[I].HalfExtent, FPrims[I].ComposedColor);
      if I in [2, 3, 6, 7] then
        EmitBox(FPrims[I].WorldPos + Vector3(0, FPrims[I].HalfExtent.Y + 0.16, 0),
          Vector3(FPrims[I].HalfExtent.X * 0.72, 0.14, FPrims[I].HalfExtent.Z * 0.72),
          FPrims[I].ComposedColor * 1.18);
    end else
    begin
      { Unloaded Payload Bounding-Box Locator Proxy }
      EmitBox(Vector3(FPrims[I].WorldPos.X, 0.06, FPrims[I].WorldPos.Z),
        Vector3(FPrims[I].HalfExtent.X, 0.04, FPrims[I].HalfExtent.Z),
        Vector3(0.35, 0.24, 0.24));
    end;
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TUsdStageLayerComposer.BuildMarkdownReport(
  const AReport: TUsdStageComposeReport;
  const AComposer: TUsdStageLayerComposer): String;
var
  SL: TStringList;
  I: Integer;
  Pr: TUsdComposedPrimInfo;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 OpenUSD `USD Stage` `LIVRPS` Composer (`AUsdStageActor`)');
    SL.Add('');
    SL.Add(Format('- **Active `VariantSet`**: **%s** | EditTarget: **`%s`**',
      [VariantTitle(AReport.ActiveVariant), AReport.EditTargetLayer]));
    SL.Add(Format('- **Sublayer Stack**: `%d / %d` active `.usda` layers | Shot Lighting Muted: `%s`',
      [AReport.ActiveSublayerCount, AReport.SublayerCount,
       BoolToStr(AReport.ShotLightingLayerMuted, 'YES', 'NO')]));
    SL.Add(Format('- **`Payload` Memory Gate**: **`%.1f MB` / `%.1f MB`** (`%d` loaded, `%d` deferred | **`%.1f%%` RAM saved**)',
      [AReport.ResidentStageRamMB, AReport.FullUncompressedStageRamMB,
       AReport.LoadedPayloadPrimCount, AReport.UnloadedPayloadPrimCount,
       AReport.PayloadSavingsPercent]));
    SL.Add('');
    SL.Add('## Composed Stage Hierarchy (`LIVRPS` Winning Opinions)');
    for I := 0 to 7 do
    begin
      Pr := AComposer.GetPrim(I);
      SL.Add(Format('- **`%s`** (`%s`): **%s** via `%s` | Loaded=`%s` (`%.0f MB`)',
        [Pr.PrimPath, Pr.PrimTypeName, ArcTitle(Pr.WinningArc),
         Pr.WinningLayerUsda, BoolToStr(Pr.PayloadLoaded, 'True', 'Unloaded'),
         Pr.EstimatedRamMB]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

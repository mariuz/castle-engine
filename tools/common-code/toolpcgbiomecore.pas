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

{ PCG Biome Core, Priority-Blended Ecotone Transitions & 4-Tier Hierarchical
  Grid Generator (Unreal Engine 5.5 @code(UPCGBiomeCore),
  @code(UBiomeDefinitionDataAsset), and Hierarchical @code(Unbounded -> 64m ->
  16m -> 4m) Partitioned PCG Grid parity, Phase 413).

  Provides:
  @unorderedList(
    @item(@bold(Priority-Ordered Biome Definitions & Smooth Ecotones): Evaluates
      4 composable biomes (@code(RedwoodCanopyGrove), @code(AlpineGraniteRidge),
      @code(PeatBogWetland), @code(VolcanicObsidianClearing)) with Hermite
      distance-blended ecotone weights summing to @code(1.0) at every world
      @code((X, Z)).)
    @item(@bold(Hierarchical Multi-Grid Generation): Spawns @code(64m) macro
      canopy/spires first, then @code(16m) understory self-pruned against @code(64m)
      footprints, and @code(4m) camera-local groundcover self-pruned against
      all parent tiers.)
    @item(@bold(Batched Single-Draw 3D Biome Quilt & Scatter Mesh): Consolidates
      the colored ecotone ground mesh and all spawned biome instances into a
      single X3D @link(TCastleScene).)
  ) }
unit ToolPcgBiomeCore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleBoxes, CastleColors, CastleTransform, CastleUIControls,
  CastleViewport, CastleScene, CastleUtils,
  X3DNodes;

type
  { Built-in UE 5.5 PCG Biome Core definitions. }
  TPcgBiomeKind = (
    pbkRedwoodCanopyGrove,
    pbkAlpineGraniteRidge,
    pbkPeatBogWetland,
    pbkVolcanicObsidianClearing
  );

  { UE 5.5 Hierarchical PCG grid partition tier. }
  TPcgHierarchicalGridTier = (
    phgtUnboundedMacro,
    phgtGrid64mCanopy,
    phgtGrid16mUnderstory,
    phgtGrid4mGroundcover
  );

  { Normalized 4-biome ecotone weight vector summing to 1.0 at a world point. }
  TPcgBiomeWeightSample = record
    Weights: array[TPcgBiomeKind] of Single;
    DominantBiome: TPcgBiomeKind;
    IsEcotoneTransition: Boolean; // True when >= 2 biomes have weight >= 0.15
    BlendedColorRgb: TVector3;
  end;

  { Single spawned instance produced by Hierarchical PCG Biome Core. }
  TPcgBiomeSpawnPoint = record
    Position: TVector3;
    Biome: TPcgBiomeKind;
    GridTier: TPcgHierarchicalGridTier;
    ExclusionRadiusM: Single;
    ScaleUniform: Single;
    ColorRgb: TVector3;
  end;
  TPcgBiomeSpawnPointArray = array of TPcgBiomeSpawnPoint;

  { Telemetry snapshot emitted after executing PCG Biome Core. }
  TPcgBiomeCoreReport = record
    WorldExtentMeters: Single;
    BiomeSeed: Integer;
    EcotoneWidthScale: Single;
    TotalPointsSpawned: Integer;
    Grid64mCanopyCount: Integer;
    Grid16mUnderstoryCount: Integer;
    Grid4mGroundcoverCount: Integer;
    ParentTierPrunedCount: Integer;
    EcotoneSampleRatioPercent: Single;
    BiomePointCounts: array[TPcgBiomeKind] of Integer;
  end;

  { Stateful UE 5.5 PCG Biome Core & Hierarchical Grid Generator. }
  TPcgBiomeCoreGenerator = class
  public
    const
      MapGridDim = 32;
  private
    FBiomeSeed: Integer;
    FWorldHalfExtentM: Single;
    FEcotoneWidthScale: Single;
    FEnable4mGroundcover: Boolean;
    FPoints: TPcgBiomeSpawnPointArray;
    FMapSamples: array[0..MapGridDim - 1, 0..MapGridDim - 1] of TPcgBiomeWeightSample;
    FLastReport: TPcgBiomeCoreReport;

    class function Hash01(const ASeed, AX, AZ: Cardinal): Single; static;
  public
    constructor Create;

    class function BiomeTitle(const ABiome: TPcgBiomeKind): String; static;
    class function BiomeAccentColor(const ABiome: TPcgBiomeKind): TVector3; static;
    class function GridTierTitle(const ATier: TPcgHierarchicalGridTier): String; static;

    { Evaluate smooth priority-blended biome weights (summing to 1.0) at world (X, Z). }
    function EvaluateBiomeWeightsAtXZ(const AX, AZ: Single): TPcgBiomeWeightSample;

    { Execute full 4-tier Hierarchical PCG generation (Unbounded -> 64m -> 16m -> 4m)
      with parent-to-child exclusion pruning. }
    function ExecuteHierarchicalBiomeGraph: TPcgBiomeCoreReport;

    { Build & attach a single-draw 3D colored ecotone terrain + multi-tier biome
      scatter TCastleScene inside ADesignRoot. }
    function SpawnBiomeShowcaseInDesign(
      const ADesignRoot, AOwner: TComponent): TCastleScene;

    function GetMapSample(const AGX, AGZ: Integer): TPcgBiomeWeightSample;

    class function BuildMarkdownReport(const AReport: TPcgBiomeCoreReport): String; static;

    property BiomeSeed: Integer read FBiomeSeed write FBiomeSeed;
    property WorldHalfExtentM: Single read FWorldHalfExtentM write FWorldHalfExtentM;
    property EcotoneWidthScale: Single read FEcotoneWidthScale write FEcotoneWidthScale;
    property Enable4mGroundcover: Boolean read FEnable4mGroundcover write FEnable4mGroundcover;
    property Points: TPcgBiomeSpawnPointArray read FPoints;
    property LastReport: TPcgBiomeCoreReport read FLastReport;
  end;

implementation

function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
var
  I: Integer;
  UI: TCastleUserInterface;
begin
  Result := nil;
  if ADesignRoot = nil then Exit;
  if ADesignRoot is TCastleTransform then
    Exit(TCastleTransform(ADesignRoot));
  if ADesignRoot is TCastleViewport then
    Exit(TCastleViewport(ADesignRoot).Items);
  if ADesignRoot is TCastleUserInterface then
  begin
    UI := TCastleUserInterface(ADesignRoot);
    for I := 0 to UI.ControlsCount - 1 do
    begin
      Result := ResolveWorldRoot(UI.Controls[I]);
      if Result <> nil then Exit;
    end;
  end;
end;

function SmoothStep01(const Edge0, Edge1, X: Single): Single;
var
  T: Single;
begin
  T := EnsureRange((X - Edge0) / Max(1e-4, Edge1 - Edge0), 0.0, 1.0);
  Result := T * T * (3.0 - 2.0 * T);
end;

{ TPcgBiomeCoreGenerator ----------------------------------------------------- }

constructor TPcgBiomeCoreGenerator.Create;
begin
  inherited Create;
  FBiomeSeed := 2026;
  FWorldHalfExtentM := 64.0; // 128m x 128m world partition slice
  FEcotoneWidthScale := 1.0;
  FEnable4mGroundcover := True;
end;

{$PUSH}{$Q-}{$R-}
class function TPcgBiomeCoreGenerator.Hash01(
  const ASeed, AX, AZ: Cardinal): Single;
var
  H: Cardinal;
begin
  H := ASeed xor (AX * Cardinal(374761393)) xor (AZ * Cardinal(668265263));
  H := (H xor (H shr 13)) * Cardinal(1274126177);
  H := H xor (H shr 16);
  Result := (H and $00FFFFFF) / 16777216.0;
end;
{$POP}

class function TPcgBiomeCoreGenerator.BiomeTitle(const ABiome: TPcgBiomeKind): String;
begin
  case ABiome of
    pbkRedwoodCanopyGrove:       Result := 'Redwood Canopy Grove (Priority 10)';
    pbkAlpineGraniteRidge:       Result := 'Alpine Granite Ridge (Priority 20)';
    pbkPeatBogWetland:           Result := 'Peat Bog Wetland (Priority 30)';
    pbkVolcanicObsidianClearing: Result := 'Volcanic Obsidian Clearing (Priority 40)';
  end;
end;

class function TPcgBiomeCoreGenerator.BiomeAccentColor(
  const ABiome: TPcgBiomeKind): TVector3;
begin
  case ABiome of
    pbkRedwoodCanopyGrove:       Result := Vector3(0.20, 0.66, 0.36);
    pbkAlpineGraniteRidge:       Result := Vector3(0.38, 0.68, 0.90);
    pbkPeatBogWetland:           Result := Vector3(0.62, 0.74, 0.24);
    pbkVolcanicObsidianClearing: Result := Vector3(0.92, 0.32, 0.24);
  end;
end;

class function TPcgBiomeCoreGenerator.GridTierTitle(
  const ATier: TPcgHierarchicalGridTier): String;
begin
  case ATier of
    phgtUnboundedMacro:    Result := 'Unbounded (Global Biome & Ecotone Mask)';
    phgtGrid64mCanopy:     Result := '64m Grid (Macro Canopy Trees & Obsidian Spires)';
    phgtGrid16mUnderstory: Result := '16m Grid (Shrubs, Boulders & Logs — Pruned by 64m)';
    phgtGrid4mGroundcover: Result := '4m Grid (Local Ferns & Reeds — Pruned by 64m+16m)';
  end;
end;

function TPcgBiomeCoreGenerator.EvaluateBiomeWeightsAtXZ(
  const AX, AZ: Single): TPcgBiomeWeightSample;
var
  SeedPhase, BlendScale, DistVolc, DistBog, RidgeField: Single;
  WRedwood, WAlpine, WBog, WVolc, Rem, SumW, BestW: Single;
  B: TPcgBiomeKind;
  ActiveBiomes: Integer;
begin
  Result := Default(TPcgBiomeWeightSample);
  SeedPhase := (FBiomeSeed mod 97) * 0.13;
  BlendScale := Max(0.25, FEcotoneWidthScale);

  { Priority 40 (Highest): Volcanic Obsidian Crater near (+18, -14) }
  DistVolc := Hypot(AX - (18.0 + 4.0 * Sin(SeedPhase)), AZ - (-14.0 + 4.0 * Cos(SeedPhase))) +
    3.5 * Sin(AX * 0.09 + SeedPhase);
  WVolc := 1.0 - SmoothStep01(16.0 - 5.0 * BlendScale, 16.0 + 7.0 * BlendScale, DistVolc);

  { Priority 30: Winding Peat Bog Wetland valley along diagonal }
  DistBog := Abs((AX * 0.62 + AZ * 0.78) + 12.0 + 8.0 * Sin(AX * 0.05 - SeedPhase));
  WBog := 1.0 - SmoothStep01(12.0 - 4.5 * BlendScale, 12.0 + 6.5 * BlendScale, DistBog);

  { Priority 20 vs 10: Alpine Granite Ridge (-X/+Z) vs Redwood Canopy Grove (+X/-Z) }
  RidgeField := (-AX * 0.75 + AZ * 0.66) + 6.0 * Cos(AZ * 0.07 + SeedPhase);
  WAlpine := SmoothStep01(-10.0 * BlendScale, 10.0 * BlendScale, RidgeField);
  WRedwood := 1.0 - WAlpine;

  { Priority-layered alpha-over composition (UE5 PCG Biome Merge parity) }
  Result.Weights[pbkVolcanicObsidianClearing] := WVolc;
  Rem := 1.0 - WVolc;

  Result.Weights[pbkPeatBogWetland] := Rem * WBog;
  Rem := Rem * (1.0 - WBog);

  Result.Weights[pbkAlpineGraniteRidge] := Rem * WAlpine;
  Result.Weights[pbkRedwoodCanopyGrove] := Rem * WRedwood;

  { Normalize & classify dominant / ecotone }
  SumW := 0.0;
  for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
    SumW := SumW + Result.Weights[B];
  if SumW > 1e-5 then
    for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
      Result.Weights[B] := Result.Weights[B] / SumW;

  BestW := -1.0;
  ActiveBiomes := 0;
  Result.BlendedColorRgb := TVector3.Zero;
  for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
  begin
    if Result.Weights[B] >= 0.15 then
      Inc(ActiveBiomes);
    if Result.Weights[B] > BestW then
    begin
      BestW := Result.Weights[B];
      Result.DominantBiome := B;
    end;
    Result.BlendedColorRgb := Result.BlendedColorRgb +
      BiomeAccentColor(B) * Result.Weights[B];
  end;
  Result.IsEcotoneTransition := ActiveBiomes >= 2;
end;

function TPcgBiomeCoreGenerator.GetMapSample(
  const AGX, AGZ: Integer): TPcgBiomeWeightSample;
begin
  Result := FMapSamples[
    EnsureRange(AGZ, 0, MapGridDim - 1),
    EnsureRange(AGX, 0, MapGridDim - 1)];
end;

function TPcgBiomeCoreGenerator.ExecuteHierarchicalBiomeGraph: TPcgBiomeCoreReport;
var
  GX, GZ, EcotoneCells, PrunedCnt: Integer;
  HalfExt: Single;

  function OverlapsExistingPoints(const AX, AZ, ARadius: Single): Boolean;
  var
    K: Integer;
    DX, DZ, MinDist: Single;
  begin
    Result := False;
    for K := 0 to High(FPoints) do
    begin
      DX := FPoints[K].Position.X - AX;
      DZ := FPoints[K].Position.Z - AZ;
      MinDist := FPoints[K].ExclusionRadiusM + ARadius;
      if (DX * DX + DZ * DZ) < (MinDist * MinDist) then
        Exit(True);
    end;
  end;

  procedure SpawnGridTier(const ATier: TPcgHierarchicalGridTier;
    const AStepM, AExclRadius, ABaseScale, ACameraFocusLimitM: Single;
    const ATierSalt: Cardinal; var OutCount: Integer);
  var
    CellsPerAxis, CX, CZ, N: Integer;
    PX, PZ, Roll, CumW: Single;
    Samp: TPcgBiomeWeightSample;
    ChosenBiome, B: TPcgBiomeKind;
  begin
    OutCount := 0;
    CellsPerAxis := Max(2, Round((HalfExt * 2.0) / AStepM));
    for CZ := 0 to CellsPerAxis - 1 do
      for CX := 0 to CellsPerAxis - 1 do
      begin
        PX := -HalfExt + (CX + 0.18 + 0.64 * Hash01(Cardinal(FBiomeSeed) + ATierSalt, Cardinal(CX), Cardinal(CZ))) * AStepM;
        PZ := -HalfExt + (CZ + 0.18 + 0.64 * Hash01(Cardinal(FBiomeSeed) + ATierSalt + 77, Cardinal(CX), Cardinal(CZ))) * AStepM;

        if (ACameraFocusLimitM > 0.0) and (Hypot(PX, PZ) > ACameraFocusLimitM) then
          Continue;

        if OverlapsExistingPoints(PX, PZ, AExclRadius) then
        begin
          Inc(PrunedCnt);
          Continue;
        end;

        Samp := EvaluateBiomeWeightsAtXZ(PX, PZ);
        { Stochastic proportional biome selection across ecotone! }
        Roll := Hash01(Cardinal(FBiomeSeed) + ATierSalt + 313, Cardinal(CX + 11), Cardinal(CZ + 23));
        CumW := 0.0;
        ChosenBiome := Samp.DominantBiome;
        for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
        begin
          CumW := CumW + Samp.Weights[B];
          if Roll <= CumW then
          begin
            ChosenBiome := B;
            Break;
          end;
        end;

        { Peat bog suppresses heavy 64m giants in deep water center }
        if (ATier = phgtGrid64mCanopy) and (ChosenBiome = pbkPeatBogWetland) and
           (Roll < 0.55) then
          Continue;

        N := Length(FPoints);
        SetLength(FPoints, N + 1);
        FPoints[N].Position := Vector3(PX, 0.0, PZ);
        FPoints[N].Biome := ChosenBiome;
        FPoints[N].GridTier := ATier;
        FPoints[N].ExclusionRadiusM := AExclRadius;
        FPoints[N].ScaleUniform := ABaseScale * (0.82 + 0.42 * Roll);
        FPoints[N].ColorRgb := BiomeAccentColor(ChosenBiome);
        Inc(OutCount);
        Inc(Result.BiomePointCounts[ChosenBiome]);
      end;
  end;

var
  WX, WZ: Single;
begin
  FPoints := nil;
  PrunedCnt := 0;
  EcotoneCells := 0;
  HalfExt := Max(16.0, FWorldHalfExtentM);

  Result := Default(TPcgBiomeCoreReport);
  Result.WorldExtentMeters := HalfExt * 2.0;
  Result.BiomeSeed := FBiomeSeed;
  Result.EcotoneWidthScale := FEcotoneWidthScale;

  { 1. Unbounded Tier: Sample 32x32 Global Biome & Ecotone Texture }
  for GZ := 0 to MapGridDim - 1 do
    for GX := 0 to MapGridDim - 1 do
    begin
      WX := -HalfExt + ((GX + 0.5) / MapGridDim) * (HalfExt * 2.0);
      WZ := -HalfExt + ((GZ + 0.5) / MapGridDim) * (HalfExt * 2.0);
      FMapSamples[GZ, GX] := EvaluateBiomeWeightsAtXZ(WX, WZ);
      if FMapSamples[GZ, GX].IsEcotoneTransition then
        Inc(EcotoneCells);
    end;
  Result.EcotoneSampleRatioPercent := (EcotoneCells / (MapGridDim * MapGridDim)) * 100.0;

  { 2. 64m Partitioned Macro Canopy Tier (spaced ~12m, exclusion 3.2m) }
  SpawnGridTier(phgtGrid64mCanopy, 11.5, 3.2, 2.8, 0.0, 1001, Result.Grid64mCanopyCount);

  { 3. 16m Partitioned Understory Tier (spaced ~5.8m, self-pruned against 64m giants!) }
  SpawnGridTier(phgtGrid16mUnderstory, 5.8, 1.45, 1.35, 0.0, 2002, Result.Grid16mUnderstoryCount);

  { 4. 4m Camera-Local Groundcover Tier (within 28m camera bubble, pruned against 64m+16m!) }
  if FEnable4mGroundcover then
    SpawnGridTier(phgtGrid4mGroundcover, 2.9, 0.65, 0.58, 30.0, 3003, Result.Grid4mGroundcoverCount);

  Result.TotalPointsSpawned := Length(FPoints);
  Result.ParentTierPrunedCount := PrunedCnt;
  FLastReport := Result;
end;

function TPcgBiomeCoreGenerator.SpawnBiomeShowcaseInDesign(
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
  VisScale, HalfExt, CellStep, X0, Z0, X1, Z1, H, R: Single;
  GX, GZ, I, BaseV: Integer;
  C0: TVector3;

  procedure EmitColoredPyramid(const ACenter: TVector3; const AHalfW, AHeight: Single;
    const ACol: TVector3);
  var
    BV: Integer;
    Apex, P0, P1, P2, P3: TVector3;
  begin
    BV := PosList.Count;
    Apex := ACenter + Vector3(0, AHeight, 0);
    P0 := ACenter + Vector3(-AHalfW, 0,  AHalfW);
    P1 := ACenter + Vector3( AHalfW, 0,  AHalfW);
    P2 := ACenter + Vector3( AHalfW, 0, -AHalfW);
    P3 := ACenter + Vector3(-AHalfW, 0, -AHalfW);
    PosList.AddRange([P0, P1, P2, P3, Apex]);
    ColList.AddRange([ACol * 0.72, ACol * 0.72, ACol * 0.72, ACol * 0.72, ACol * 1.15]);
    IdxList.AddRange([
      BV + 0, BV + 1, BV + 4,
      BV + 1, BV + 2, BV + 4,
      BV + 2, BV + 3, BV + 4,
      BV + 3, BV + 0, BV + 4]);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  if Length(FPoints) = 0 then
    ExecuteHierarchicalBiomeGraph;

  Existing := AOwner.FindComponent('PCG_BiomeCoreBatch');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'PCG_BiomeCoreBatch';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.68;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  VisScale := 0.065; // Fit 128m biome slice into +-4.2m viewport stage
  HalfExt := FWorldHalfExtentM * VisScale;
  CellStep := (HalfExt * 2.0) / MapGridDim;

  { 1. Colored Biome-Ecotone Ground Quilt }
  for GZ := 0 to MapGridDim - 1 do
    for GX := 0 to MapGridDim - 1 do
    begin
      X0 := -HalfExt + GX * CellStep;
      Z0 := -HalfExt + GZ * CellStep;
      X1 := X0 + CellStep;
      Z1 := Z0 + CellStep;
      C0 := FMapSamples[GZ, GX].BlendedColorRgb * 0.48;
      BaseV := PosList.Count;
      PosList.AddRange([
        Vector3(X0, 0.0, Z1),
        Vector3(X1, 0.0, Z1),
        Vector3(X1, 0.0, Z0),
        Vector3(X0, 0.0, Z0)]);
      ColList.AddRange([C0, C0, C0, C0]);
      IdxList.AddRange([BaseV + 0, BaseV + 1, BaseV + 2, BaseV + 0, BaseV + 2, BaseV + 3]);
    end;

  { 2. All 3 Hierarchical Scatter Tiers batched into same single draw call }
  for I := 0 to High(FPoints) do
  begin
    case FPoints[I].GridTier of
      phgtGrid64mCanopy:     begin R := 0.14; H := 0.62; end;
      phgtGrid16mUnderstory: begin R := 0.08; H := 0.28; end;
    else
      begin R := 0.045; H := 0.13; end;
    end;
    EmitColoredPyramid(
      Vector3(FPoints[I].Position.X * VisScale, 0.0, FPoints[I].Position.Z * VisScale),
      R, H, FPoints[I].ColorRgb);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TPcgBiomeCoreGenerator.BuildMarkdownReport(
  const AReport: TPcgBiomeCoreReport): String;
var
  SL: TStringList;
  B: TPcgBiomeKind;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 PCG Biome Core & Hierarchical Ecotone Grid Generator (`UPCGBiomeCore`)');
    SL.Add('');
    SL.Add(Format('- **World Partition Slice**: `%.0fm x %.0fm` | Seed `%d` | Ecotone Width Scale `%.2fx`',
      [AReport.WorldExtentMeters, AReport.WorldExtentMeters,
       AReport.BiomeSeed, AReport.EcotoneWidthScale]));
    SL.Add(Format('- **Smooth Ecotone Coverage**: **`%.1f%%`** of world cells blend `>= 2` biomes (`Sum(Weights) = 1.0`)',
      [AReport.EcotoneSampleRatioPercent]));
    SL.Add(Format('- **Total Hierarchical Spawns**: **`%d` instances** (`%d` child candidates self-pruned by parent tiers)',
      [AReport.TotalPointsSpawned, AReport.ParentTierPrunedCount]));
    SL.Add('');
    SL.Add('## 4-Tier Hierarchical PCG Grid Breakdown');
    SL.Add(Format('- **`64m` Canopy & Megastructures**: `%d` macro spawns', [AReport.Grid64mCanopyCount]));
    SL.Add(Format('- **`16m` Understory & Boulders**: `%d` spawns (pruned against `64m` bounds)', [AReport.Grid16mUnderstoryCount]));
    SL.Add(Format('- **`4m` Camera-Local Groundcover**: `%d` spawns (pruned against `64m + 16m` bounds)', [AReport.Grid4mGroundcoverCount]));
    SL.Add('');
    SL.Add('## Priority-Ordered Biome Distribution');
    for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
      SL.Add(Format('- **%s**: `%d` spawned instances',
        [BiomeTitle(B), AReport.BiomePointCounts[B]]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

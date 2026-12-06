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

{ Unreal Engine 5.5 Dynamic `UNavigationInvokerComponent` Active Tile Pool &
  `FNavigationOctree` Dirty-Bounds Rebuild Orchestrator
  (@link(TNavMeshInvokerPoolManager) — `UNavigationInvokerComponent` &
  `ARecastNavMesh` Dynamic Tile Pool Parity, Phase 445). }
unit ToolNavMeshInvokerPool;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TNavInvokerScenarioPreset = (
    nispTwoSquadsConvergingOpenWorld,
    nispSingleHeroTightPoolBudget,
    nispDynamicBridgeCollapseDirtyRebuild
  );

  TNavTilePoolCellState = (
    ntpcsUnallocatedOutside,
    ntpcsActiveGeneratedTile,
    ntpcsRetainedRemovalHysteresis,
    ntpcsDirtyOctreeRebuilding
  );

  TNavInvokerSource = record
    InvokerActorName: String;
    WorldPosXZ: TVector2;
    GenerationRadiusM: Single;
    RemovalRadiusM: Single;
  end;

  TNavInvokerPoolReport = record
    Scenario: TNavInvokerScenarioPreset;
    WorldGridCells64: Integer;
    MaxTilePoolBudget: Integer;
    ActiveGeneratedTiles: Integer;
    RetainedHysteresisTiles: Integer;
    DirtyOctreeRebuiltTiles: Integer;
    UnallocatedColdTiles: Integer;
    RamSavedVsFullWorldBakePct: Single;
    OctreeDirtyRebuildMs: Single;
  end;

  { Evaluates UE 5.5 `Generate Navigation Only Around Navigation Invokers`
    (`UNavigationInvokerComponent` `TileGenerationRadius` / `TileRemovalRadius`
    hysteresis, `FixedTilePoolSize` cap, and `FNavigationOctree` incremental
    dirty-bounds tile regeneration). }
  TNavMeshInvokerPoolManager = class
  private
    FScenario: TNavInvokerScenarioPreset;
    FMaxTilePoolSize: Integer;
    FInvokers: array[0..1] of TNavInvokerSource;
    FGrid: array[0..7, 0..7] of TNavTilePoolCellState;
    FLastReport: TNavInvokerPoolReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateInvokerTilePool: TNavInvokerPoolReport;
    function GetInvoker(const AIndex: Integer): TNavInvokerSource;
    function GetCellState(const AX, AZ: Integer): TNavTilePoolCellState;
    function SpawnNavInvokerGridInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ScenarioTitle(const AScen: TNavInvokerScenarioPreset): String;
    class function BuildMarkdownReport(const AReport: TNavInvokerPoolReport;
      const AMgr: TNavMeshInvokerPoolManager): String;

    property Scenario: TNavInvokerScenarioPreset read FScenario write FScenario;
    property MaxTilePoolSize: Integer read FMaxTilePoolSize write FMaxTilePoolSize;
    property LastReport: TNavInvokerPoolReport read FLastReport;
  end;

implementation

constructor TNavMeshInvokerPoolManager.Create;
begin
  inherited Create;
  FScenario := nispTwoSquadsConvergingOpenWorld;
  FMaxTilePoolSize := 32;
  EvaluateInvokerTilePool;
end;

function TNavMeshInvokerPoolManager.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TNavMeshInvokerPoolManager.ScenarioTitle(
  const AScen: TNavInvokerScenarioPreset): String;
begin
  case AScen of
    nispTwoSquadsConvergingOpenWorld:      Result := '2 Squad Invokers Converging (Gen 56m / Rem 84m)';
    nispSingleHeroTightPoolBudget:         Result := 'Single Scout Invoker (Tight 16-Tile Pool Cap)';
    nispDynamicBridgeCollapseDirtyRebuild: Result := 'Destructible Barricade Breach (FNavigationOctree Dirty Rebuild)';
  end;
end;

function TNavMeshInvokerPoolManager.EvaluateInvokerTilePool: TNavInvokerPoolReport;
var
  X, Z, PoolUsed: Integer;
  CellPos: TVector2;
  D0, D1: Single;
  InGen, InRem, IsDirty: Boolean;
begin
  FillChar(Result, SizeOf(Result), 0);
  FMaxTilePoolSize := EnsureRange(FMaxTilePoolSize, 8, 64);

  FInvokers[0].InvokerActorName := 'BP_PlayerRanger_Invoker0';
  FInvokers[0].WorldPosXZ := Vector2(-42.0, -28.0);
  FInvokers[0].GenerationRadiusM := 56.0;
  FInvokers[0].RemovalRadiusM := 84.0;

  FInvokers[1].InvokerActorName := 'BP_BossPatrol_Invoker1';
  case FScenario of
    nispTwoSquadsConvergingOpenWorld:
      begin
        FInvokers[1].WorldPosXZ := Vector2(46.0, 34.0);
        FInvokers[1].GenerationRadiusM := 52.0;
        FInvokers[1].RemovalRadiusM := 78.0;
      end;
    nispSingleHeroTightPoolBudget:
      begin
        FInvokers[1].WorldPosXZ := Vector2(-42.0, -28.0);
        FInvokers[1].GenerationRadiusM := 36.0;
        FInvokers[1].RemovalRadiusM := 52.0;
      end;
    nispDynamicBridgeCollapseDirtyRebuild:
      begin
        FInvokers[1].WorldPosXZ := Vector2(32.0, 18.0);
        FInvokers[1].GenerationRadiusM := 58.0;
        FInvokers[1].RemovalRadiusM := 86.0;
      end;
  end;

  Result.Scenario := FScenario;
  Result.WorldGridCells64 := 64;
  Result.MaxTilePoolBudget := FMaxTilePoolSize;
  PoolUsed := 0;

  for Z := 0 to 7 do
    for X := 0 to 7 do
    begin
      CellPos := Vector2((X - 3.5) * 28.0, (Z - 3.5) * 28.0);
      D0 := PointsDistance(CellPos, FInvokers[0].WorldPosXZ);
      D1 := PointsDistance(CellPos, FInvokers[1].WorldPosXZ);

      InGen := (D0 <= FInvokers[0].GenerationRadiusM) or (D1 <= FInvokers[1].GenerationRadiusM);
      InRem := (D0 <= FInvokers[0].RemovalRadiusM) or (D1 <= FInvokers[1].RemovalRadiusM);
      IsDirty := (FScenario = nispDynamicBridgeCollapseDirtyRebuild) and
        (X in [3, 4]) and (Z in [3, 4]);

      if InGen and (PoolUsed < FMaxTilePoolSize) then
      begin
        Inc(PoolUsed);
        if IsDirty then
        begin
          FGrid[X, Z] := ntpcsDirtyOctreeRebuilding;
          Inc(Result.DirtyOctreeRebuiltTiles);
        end else
        begin
          FGrid[X, Z] := ntpcsActiveGeneratedTile;
          Inc(Result.ActiveGeneratedTiles);
        end;
      end else
      if InRem and (PoolUsed < FMaxTilePoolSize) then
      begin
        Inc(PoolUsed);
        FGrid[X, Z] := ntpcsRetainedRemovalHysteresis;
        Inc(Result.RetainedHysteresisTiles);
      end else
      begin
        FGrid[X, Z] := ntpcsUnallocatedOutside;
        Inc(Result.UnallocatedColdTiles);
      end;
    end;

  Result.RamSavedVsFullWorldBakePct :=
    (Single(Result.UnallocatedColdTiles) / 64.0) * 100.0;
  Result.OctreeDirtyRebuildMs :=
    0.32 + 0.48 * Single(Result.DirtyOctreeRebuiltTiles);

  FLastReport := Result;
end;

function TNavMeshInvokerPoolManager.GetInvoker(const AIndex: Integer): TNavInvokerSource;
begin
  Result := FInvokers[EnsureRange(AIndex, 0, 1)];
end;

function TNavMeshInvokerPoolManager.GetCellState(const AX, AZ: Integer): TNavTilePoolCellState;
begin
  Result := FGrid[EnsureRange(AX, 0, 7), EnsureRange(AZ, 0, 7)];
end;

function TNavMeshInvokerPoolManager.SpawnNavInvokerGridInDesign(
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
  X, Z, I: Integer;
  St: TNavTilePoolCellState;
  BX, BZ: Single;
  Col: TVector3;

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

  EvaluateInvokerTilePool;

  Existing := AOwner.FindComponent('NavInvoker_DynamicTilePoolScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'NavInvoker_DynamicTilePoolScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.36;
  Mat.Metallic := 0.14;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.06, 0.0), Vector3(3.3, 0.06, 3.3), Vector3(0.13, 0.15, 0.19));

  for Z := 0 to 7 do
    for X := 0 to 7 do
    begin
      St := FGrid[X, Z];
      BX := (X - 3.5) * 0.78;
      BZ := (Z - 3.5) * 0.78;
      case St of
        ntpcsActiveGeneratedTile:       Col := Vector3(0.20, 0.86, 0.52);
        ntpcsRetainedRemovalHysteresis: Col := Vector3(0.24, 0.64, 0.94);
        ntpcsDirtyOctreeRebuilding:     Col := Vector3(0.96, 0.42, 0.24);
        ntpcsUnallocatedOutside:        Col := Vector3(0.22, 0.25, 0.30);
      end;
      if St = ntpcsUnallocatedOutside then
        EmitBox(Vector3(BX, 0.02, BZ), Vector3(0.35, 0.02, 0.35), Col)
      else
        EmitBox(Vector3(BX, 0.09, BZ), Vector3(0.35, 0.09, 0.35), Col);
    end;

  for I := 0 to 1 do
  begin
    BX := (FInvokers[I].WorldPosXZ.X / 28.0) * 0.78;
    BZ := (FInvokers[I].WorldPosXZ.Y / 28.0) * 0.78;
    EmitBox(Vector3(BX, 0.55, BZ), Vector3(0.16, 0.45, 0.16), Vector3(0.98, 0.84, 0.24));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TNavMeshInvokerPoolManager.BuildMarkdownReport(
  const AReport: TNavInvokerPoolReport;
  const AMgr: TNavMeshInvokerPoolManager): String;
var
  SL: TStringList;
  I: Integer;
  Inv: TNavInvokerSource;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `UNavigationInvokerComponent` Tile Pool & `FNavigationOctree` Studio');
    SL.Add('');
    SL.Add(Format('- **Active Scenario**: **%s**', [ScenarioTitle(AReport.Scenario)]));
    SL.Add(Format('- **Dynamic Tile Pool (`Cap=%d`)**: `%d` Active + `%d` Retained Hysteresis + `%d` Dirty Rebuilt | `%d` Unallocated',
      [AReport.MaxTilePoolBudget, AReport.ActiveGeneratedTiles,
       AReport.RetainedHysteresisTiles, AReport.DirtyOctreeRebuiltTiles,
       AReport.UnallocatedColdTiles]));
    SL.Add(Format('- **Open-World Nav RAM Saved**: **`%.1f%%` cold tiles skipped** | Dirty Octree Rebuild `%.2f ms`',
      [AReport.RamSavedVsFullWorldBakePct, AReport.OctreeDirtyRebuildMs]));
    SL.Add('');
    SL.Add('## Registered `UNavigationInvokerComponent` Sources');
    for I := 0 to 1 do
    begin
      Inv := AMgr.GetInvoker(I);
      SL.Add(Format('- **`%s`** at `(%.0f, %.0f) m`: GenRadius `%.0f m` | RemovalRadius `%.0f m`',
        [Inv.InvokerActorName, Inv.WorldPosXZ.X, Inv.WorldPosXZ.Y,
         Inv.GenerationRadiusM, Inv.RemovalRadiusM]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

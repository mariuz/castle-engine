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

{ Unreal Engine 5.5 Streaming Virtual Texturing (`SVT`) `UDIM` Multi-Tile
  Feedback Buffer & Physical Tile Pool Studio
  (@link(TSvtVirtualTexturePoolAuditor) — `UVirtualTexture2D` &
  `FVirtualTextureSystem` Parity, Phase 451). }
unit ToolSvtVirtualTexturePool;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TSvtFeedbackScenario = (
    sfsCloseUpHero1001to1004Mip0,
    sfsWideEstablishingMip3to5,
    sfsPoolOverflowEvictionThrash
  );

  TSvtUdimTileEntry = record
    UdimCode: Integer;
    GridU: Integer;
    GridV: Integer;
    RequestedMip: Integer;
    ResidentMip: Integer;
    PhysicalTilesUsed: Integer;
    IsThrashingDrop: Boolean;
  end;

  TSvtPhysicalPoolBucket = record
    FormatName: String;
    TileBorderSpec: String;
    AllocatedTiles: Integer;
    CapacityTiles: Integer;
    PoolRamMB: Single;
    OccupancyPct: Single;
  end;

  TSvtVirtualTexturePoolReport = record
    Scenario: TSvtFeedbackScenario;
    PoolSizeScale: Single;
    UdimCount: Integer;
    TotalResidentPhysicalTiles: Integer;
    TotalPoolCapacityTiles: Integer;
    ActivePoolRamMB: Single;
    UnstreamedMonolithicRamMB: Single;
    VramSavedPct: Single;
    AsyncTranscodeMs: Single;
    MipDropThrashCount: Integer;
  end;

  { Simulates UE 5.5 `FVirtualTextureSystem` GPU `1x1` screen-space feedback
    pass, `UDIM 1001..1034` (`4x4 x 4K = 16Kx16K`) virtual page tables, and
    `128x128 + 4px` border physical tile pools (`PF_BC7`, `PF_BC5`, `PF_BC4`). }
  TSvtVirtualTexturePoolAuditor = class
  private
    FScenario: TSvtFeedbackScenario;
    FPoolSizeScale: Single;
    FUdims: array[0..15] of TSvtUdimTileEntry;
    FPools: array[0..2] of TSvtPhysicalPoolBucket;
    FLastReport: TSvtVirtualTexturePoolReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function AuditSvtPool: TSvtVirtualTexturePoolReport;
    function GetUdimTile(const AIndex: Integer): TSvtUdimTileEntry;
    function GetPhysicalPool(const AIndex: Integer): TSvtPhysicalPoolBucket;
    function SpawnSvtUdimMatrixInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ScenarioTitle(const AScenario: TSvtFeedbackScenario): String;
    class function BuildMarkdownReport(const AReport: TSvtVirtualTexturePoolReport;
      const AAuditor: TSvtVirtualTexturePoolAuditor): String;

    property Scenario: TSvtFeedbackScenario read FScenario write FScenario;
    property PoolSizeScale: Single read FPoolSizeScale write FPoolSizeScale;
    property LastReport: TSvtVirtualTexturePoolReport read FLastReport;
  end;

implementation

constructor TSvtVirtualTexturePoolAuditor.Create;
begin
  inherited Create;
  FScenario := sfsCloseUpHero1001to1004Mip0;
  FPoolSizeScale := 1.0;
  AuditSvtPool;
end;

function TSvtVirtualTexturePoolAuditor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TSvtVirtualTexturePoolAuditor.ScenarioTitle(
  const AScenario: TSvtFeedbackScenario): String;
begin
  case AScenario of
    sfsCloseUpHero1001to1004Mip0:  Result := 'Hero Close-Up (UDIM 1001..1004 @ Mip0 4K, Rim @ Mip2..4)';
    sfsWideEstablishingMip3to5:    Result := 'Wide Establishing Shot (All 16 UDIMs @ Coarse Mip3..5)';
    sfsPoolOverflowEvictionThrash: Result := '16-UDIM Simultaneous Ultra-Close Stress (Pool LRU Pressure)';
  end;
end;

function TSvtVirtualTexturePoolAuditor.AuditSvtPool: TSvtVirtualTexturePoolReport;
var
  U, V, Idx, BaseCap, NeededTiles, AvailPerLayer: Integer;
  ScaleClamped: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  ScaleClamped := EnsureRange(FPoolSizeScale, 0.5, 4.0);
  Result.Scenario := FScenario;
  Result.PoolSizeScale := ScaleClamped;
  Result.UdimCount := 16;
  Result.UnstreamedMonolithicRamMB := 1365.3; { 16 x 4096x4096 x (BC7+BC5+BC4) + mip chain }

  BaseCap := Round(1024 * ScaleClamped);
  AvailPerLayer := BaseCap;
  NeededTiles := 0;

  for V := 0 to 3 do
    for U := 0 to 3 do
    begin
      Idx := V * 4 + U;
      FUdims[Idx].GridU := U;
      FUdims[Idx].GridV := V;
      FUdims[Idx].UdimCode := 1001 + V * 10 + U;
      FUdims[Idx].IsThrashingDrop := False;

      case FScenario of
        sfsCloseUpHero1001to1004Mip0:
          begin
            if (V = 0) and (U <= 1) then
              FUdims[Idx].RequestedMip := 0
            else if V <= 1 then
              FUdims[Idx].RequestedMip := 1 + (U div 2)
            else
              FUdims[Idx].RequestedMip := 2 + V - 1;
          end;
        sfsWideEstablishingMip3to5:
          FUdims[Idx].RequestedMip := 3 + ((U + V) mod 3);
        sfsPoolOverflowEvictionThrash:
          begin
            if (U + V) <= 3 then
              FUdims[Idx].RequestedMip := 0
            else
              FUdims[Idx].RequestedMip := 1;
          end;
      end;

      FUdims[Idx].ResidentMip := FUdims[Idx].RequestedMip;
      case FUdims[Idx].RequestedMip of
        0: FUdims[Idx].PhysicalTilesUsed := 128; { Visible frustum subset of 32x32 128px tiles }
        1: FUdims[Idx].PhysicalTilesUsed := 48;
        2: FUdims[Idx].PhysicalTilesUsed := 16;
        3: FUdims[Idx].PhysicalTilesUsed := 4;
      else
        FUdims[Idx].PhysicalTilesUsed := 1;
      end;

      if (NeededTiles + FUdims[Idx].PhysicalTilesUsed) > AvailPerLayer then
      begin
        FUdims[Idx].IsThrashingDrop := True;
        FUdims[Idx].ResidentMip := Min(6, FUdims[Idx].RequestedMip + 2);
        FUdims[Idx].PhysicalTilesUsed := Max(2, FUdims[Idx].PhysicalTilesUsed div 8);
        Inc(Result.MipDropThrashCount);
      end;
      Inc(NeededTiles, FUdims[Idx].PhysicalTilesUsed);
    end;

  FPools[0].FormatName := 'PF_BC7_SRGB (BaseColor+Emissive)';
  FPools[0].TileBorderSpec := '136x136 (128+4px Border)';
  FPools[0].CapacityTiles := BaseCap;
  FPools[0].AllocatedTiles := Min(BaseCap, NeededTiles);
  FPools[0].PoolRamMB := (FPools[0].CapacityTiles * 18496.0) / (1024.0 * 1024.0);
  FPools[0].OccupancyPct := (FPools[0].AllocatedTiles / Max(1, FPools[0].CapacityTiles)) * 100.0;

  FPools[1].FormatName := 'PF_BC5_RG8 (Tangent Normal XY)';
  FPools[1].TileBorderSpec := '136x136 (128+4px Border)';
  FPools[1].CapacityTiles := BaseCap;
  FPools[1].AllocatedTiles := Min(BaseCap, Round(NeededTiles * 0.94));
  FPools[1].PoolRamMB := (FPools[1].CapacityTiles * 18496.0) / (1024.0 * 1024.0);
  FPools[1].OccupancyPct := (FPools[1].AllocatedTiles / Max(1, FPools[1].CapacityTiles)) * 100.0;

  FPools[2].FormatName := 'PF_BC4_R8 (Roughness/AO Mask)';
  FPools[2].TileBorderSpec := '136x136 (128+4px Border)';
  FPools[2].CapacityTiles := BaseCap;
  FPools[2].AllocatedTiles := Min(BaseCap, Round(NeededTiles * 0.88));
  FPools[2].PoolRamMB := (FPools[2].CapacityTiles * 9248.0) / (1024.0 * 1024.0);
  FPools[2].OccupancyPct := (FPools[2].AllocatedTiles / Max(1, FPools[2].CapacityTiles)) * 100.0;

  Result.TotalResidentPhysicalTiles :=
    FPools[0].AllocatedTiles + FPools[1].AllocatedTiles + FPools[2].AllocatedTiles;
  Result.TotalPoolCapacityTiles := BaseCap * 3;
  Result.ActivePoolRamMB := FPools[0].PoolRamMB + FPools[1].PoolRamMB + FPools[2].PoolRamMB;
  Result.VramSavedPct := EnsureRange(
    (1.0 - (Result.ActivePoolRamMB / Result.UnstreamedMonolithicRamMB)) * 100.0, 0.0, 99.5);
  Result.AsyncTranscodeMs := 0.24 + 0.00045 * Single(Result.TotalResidentPhysicalTiles);

  FLastReport := Result;
end;

function TSvtVirtualTexturePoolAuditor.GetUdimTile(
  const AIndex: Integer): TSvtUdimTileEntry;
begin
  Result := FUdims[EnsureRange(AIndex, 0, 15)];
end;

function TSvtVirtualTexturePoolAuditor.GetPhysicalPool(
  const AIndex: Integer): TSvtPhysicalPoolBucket;
begin
  Result := FPools[EnsureRange(AIndex, 0, 2)];
end;

function TSvtVirtualTexturePoolAuditor.SpawnSvtUdimMatrixInDesign(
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
  XPos, ZPos, HSlab: Single;
  Col: TVector3;
  Tile: TSvtUdimTileEntry;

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

  AuditSvtPool;

  Existing := AOwner.FindComponent('SvtVirtualTexture_UdimPoolScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'SvtVirtualTexture_UdimPoolScene';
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

  EmitBox(Vector3(0.0, -0.06, 0.0), Vector3(2.55, 0.05, 2.55), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 15 do
  begin
    Tile := FUdims[I];
    XPos := (Tile.GridU - 1.5) * 1.12;
    ZPos := (1.5 - Tile.GridV) * 1.12;
    HSlab := EnsureRange(1.75 - 0.28 * Single(Tile.ResidentMip), 0.18, 1.85);

    if Tile.IsThrashingDrop then
      Col := Vector3(0.95, 0.26, 0.30)
    else if Tile.ResidentMip = 0 then
      Col := Vector3(0.22, 0.90, 0.62)
    else if Tile.ResidentMip <= 2 then
      Col := Vector3(0.24, 0.72, 0.96)
    else
      Col := Vector3(0.36, 0.42, 0.54);

    EmitBox(Vector3(XPos, HSlab * 0.5, ZPos), Vector3(0.46, HSlab * 0.5, 0.46), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TSvtVirtualTexturePoolAuditor.BuildMarkdownReport(
  const AReport: TSvtVirtualTexturePoolReport;
  const AAuditor: TSvtVirtualTexturePoolAuditor): String;
var
  SL: TStringList;
  I: Integer;
  P: TSvtPhysicalPoolBucket;
  T: TSvtUdimTileEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Streaming Virtual Texturing (`SVT`) & `UDIM` Pool Studio');
    SL.Add('');
    SL.Add(Format('- **Feedback Buffer Camera View**: **%s**', [ScenarioTitle(AReport.Scenario)]));
    SL.Add(Format('- **Physical Pool Budget (`r.VT.PoolSizeScale=%.1fx`)**: **`%.1f MB`** vs `%.1f MB` monolithic (**`%.1f%%` VRAM saved**)',
      [AReport.PoolSizeScale, AReport.ActivePoolRamMB, AReport.UnstreamedMonolithicRamMB, AReport.VramSavedPct]));
    SL.Add(Format('- **Resident `136x136` Tiles**: `%d / %d` | Async Transcode `%.2f ms` | Mip Drops `%d`',
      [AReport.TotalResidentPhysicalTiles, AReport.TotalPoolCapacityTiles,
       AReport.AsyncTranscodeMs, AReport.MipDropThrashCount]));
    SL.Add('');
    SL.Add('## Physical Tile Format Pools (`FVirtualTextureSystem`)');
    for I := 0 to 2 do
    begin
      P := AAuditor.GetPhysicalPool(I);
      SL.Add(Format('- **`%s`** (`%s`): `%d / %d` tiles (`%.1f%%` | `%.1f MB`)',
        [P.FormatName, P.TileBorderSpec, P.AllocatedTiles, P.CapacityTiles,
         P.OccupancyPct, P.PoolRamMB]));
    end;
    SL.Add('');
    SL.Add('## `UDIM 1001..1034` Page Table Residency');
    for I := 0 to 7 do
    begin
      T := AAuditor.GetUdimTile(I);
      SL.Add(Format('- **`UDIM %d`**: Req `Mip%d` -> Resident **`Mip%d`** (`%d` tiles%s)',
        [T.UdimCode, T.RequestedMip, T.ResidentMip, T.PhysicalTilesUsed,
          BoolToStr(T.IsThrashingDrop, ', **POOL DROP**', '')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

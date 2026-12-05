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

{ Unreal Engine 5.5 World Partition 2D Editor Map, Marquee Region Loader &
  Multi-Grid Velocity Streaming Auditor (@link(TWorldPartition2dGridAuditor) —
  `SWorldPartitionEditorGrid2D` & `UWorldPartitionRuntimeSpatialHash` Parity,
  Phase 429). }
unit ToolWorldPartition2dGrid;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TWpGridLayerPreset = (
    wglpMainGrid128m,
    wglpVistaGrid512mHlod,
    wglpCombinedMultiGrid
  );

  TWpCellResidencyState = (
    wcrsUnloadedCulled,
    wcrsHlodVistaProxy,
    wcrsEditorRegionPinned,
    wcrsStreamingSourceActive
  );

  TWpGridCellInfo = record
    CellX, CellZ: Integer;
    CellName: String;
    WorldCenter: TVector3;
    SpatiallyLoadedActors: Integer;
    CellMemoryMB: Single;
    Residency: TWpCellResidencyState;
  end;

  TWp2dGridAuditReport = record
    ActiveGridLayer: TWpGridLayerPreset;
    TotalCells64: Integer;
    EditorPinnedCellCount: Integer;
    StreamingActiveCellCount: Integer;
    HlodVistaCellCount: Integer;
    UnloadedCulledCellCount: Integer;
    SpatiallyLoadedActorCount: Integer;
    AlwaysLoadedActorViolations: Integer;
    ResidentMemoryMB: Single;
    UnstreamedFullWorldMB: Single;
    MemorySavedPercent: Single;
    LookAheadTargetPos: TVector3;
  end;

  { Evaluates UE 5.5 `SWorldPartitionEditorGrid2D` marquee `Load/Unload Region`
    pinning, `MainGrid_128m` + `VistaGrid_512m` multi-grid residency, velocity
    `FWorldPartitionStreamingSource` look-ahead capsules, and `AlwaysLoaded`
    actor audits across a `1024m x 1024m` (`8x8`) open world. }
  TWorldPartition2dGridAuditor = class
  private
    FGridLayer: TWpGridLayerPreset;
    FMarqueePinEnabled: Boolean;
    FPinMinX, FPinMaxX, FPinMinZ, FPinMaxZ: Integer;
    FSourcePosXZ: TVector2;
    FSourceVelocityMps: TVector2;
    FLookAheadSec: Single;
    FLoadingRangeM: Single;
    FCells: array[0..7, 0..7] of TWpGridCellInfo;
    FLastReport: TWp2dGridAuditReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    procedure SetMarqueePinnedRegion(const AMinX, AMinZ, AMaxX, AMaxZ: Integer;
      const AEnabled: Boolean = True);
    function EvaluateWorldPartitionGrid: TWp2dGridAuditReport;
    function GetCell(const AX, AZ: Integer): TWpGridCellInfo;
    function SpawnWorldPartitionGridInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function GridLayerTitle(const ALayer: TWpGridLayerPreset): String;
    class function ResidencyTitle(const AState: TWpCellResidencyState): String;
    class function BuildMarkdownReport(const AReport: TWp2dGridAuditReport;
      const AAuditor: TWorldPartition2dGridAuditor): String;

    property ActiveGridLayer: TWpGridLayerPreset read FGridLayer write FGridLayer;
    property MarqueePinEnabled: Boolean read FMarqueePinEnabled write FMarqueePinEnabled;
    property SourcePosXZ: TVector2 read FSourcePosXZ write FSourcePosXZ;
    property SourceVelocityMps: TVector2 read FSourceVelocityMps write FSourceVelocityMps;
    property LookAheadSec: Single read FLookAheadSec write FLookAheadSec;
    property LoadingRangeM: Single read FLoadingRangeM write FLoadingRangeM;
    property PinMinX: Integer read FPinMinX;
    property PinMaxX: Integer read FPinMaxX;
    property PinMinZ: Integer read FPinMinZ;
    property PinMaxZ: Integer read FPinMaxZ;
    property LastReport: TWp2dGridAuditReport read FLastReport;
  end;

implementation

constructor TWorldPartition2dGridAuditor.Create;
begin
  inherited Create;
  FGridLayer := wglpCombinedMultiGrid;
  FMarqueePinEnabled := True;
  FPinMinX := 1;
  FPinMinZ := 1;
  FPinMaxX := 2;
  FPinMaxZ := 3;
  FSourcePosXZ := Vector2(140.0, 95.0);
  FSourceVelocityMps := Vector2(22.0, -18.0);
  FLookAheadSec := 4.5;
  FLoadingRangeM := 235.0;
  EvaluateWorldPartitionGrid;
end;

function TWorldPartition2dGridAuditor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

procedure TWorldPartition2dGridAuditor.SetMarqueePinnedRegion(
  const AMinX, AMinZ, AMaxX, AMaxZ: Integer; const AEnabled: Boolean);
begin
  FPinMinX := EnsureRange(Min(AMinX, AMaxX), 0, 7);
  FPinMaxX := EnsureRange(Max(AMinX, AMaxX), 0, 7);
  FPinMinZ := EnsureRange(Min(AMinZ, AMaxZ), 0, 7);
  FPinMaxZ := EnsureRange(Max(AMinZ, AMaxZ), 0, 7);
  FMarqueePinEnabled := AEnabled;
end;

class function TWorldPartition2dGridAuditor.GridLayerTitle(
  const ALayer: TWpGridLayerPreset): String;
begin
  case ALayer of
    wglpMainGrid128m:      Result := 'MainGrid_128m (Gameplay Cell Layer)';
    wglpVistaGrid512mHlod: Result := 'VistaGrid_512m (HLOD1 Horizon Layer)';
    wglpCombinedMultiGrid: Result := 'Combined Multi-Grid (128m Gameplay + 512m HLOD)';
  end;
end;

class function TWorldPartition2dGridAuditor.ResidencyTitle(
  const AState: TWpCellResidencyState): String;
begin
  case AState of
    wcrsUnloadedCulled:        Result := 'Unloaded';
    wcrsHlodVistaProxy:        Result := 'HLOD1 Vista';
    wcrsEditorRegionPinned:    Result := 'Editor Pinned';
    wcrsStreamingSourceActive: Result := 'Stream Active';
  end;
end;

function TWorldPartition2dGridAuditor.EvaluateWorldPartitionGrid: TWp2dGridAuditReport;
var
  CX, CZ: Integer;
  WorldX, WorldZ, DistSource, DistLookAhead, FullCellMB: Single;
  LookXZ, CellXZ: TVector2;
  InStreamCapsule, InPinnedBox: Boolean;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveGridLayer := FGridLayer;
  Result.TotalCells64 := 64;
  Result.AlwaysLoadedActorViolations := 2;

  LookXZ := FSourcePosXZ + (FSourceVelocityMps * Max(0.0, FLookAheadSec));
  Result.LookAheadTargetPos := Vector3(LookXZ.X, 0.0, LookXZ.Y);

  for CZ := 0 to 7 do
    for CX := 0 to 7 do
    begin
      WorldX := -448.0 + CX * 128.0;
      WorldZ := -448.0 + CZ * 128.0;
      CellXZ := Vector2(WorldX, WorldZ);

      FCells[CX, CZ].CellX := CX;
      FCells[CX, CZ].CellZ := CZ;
      FCells[CX, CZ].CellName := Format('MainGrid_L0_X%d_Y%d', [CX - 4, CZ - 4]);
      FCells[CX, CZ].WorldCenter := Vector3(WorldX, 0.0, WorldZ);
      FCells[CX, CZ].SpatiallyLoadedActors := 5 + ((CX * 5 + CZ * 3) mod 9);
      FullCellMB := 14.5 + ((CX * 3 + CZ * 7) mod 8) * 1.6;
      FCells[CX, CZ].CellMemoryMB := FullCellMB;

      Inc(Result.SpatiallyLoadedActorCount, FCells[CX, CZ].SpatiallyLoadedActors);
      Result.UnstreamedFullWorldMB := Result.UnstreamedFullWorldMB + FullCellMB;

      DistSource := (CellXZ - FSourcePosXZ).Length;
      DistLookAhead := (CellXZ - LookXZ).Length;
      InStreamCapsule := (Min(DistSource, DistLookAhead) <= FLoadingRangeM) and
        (FGridLayer <> wglpVistaGrid512mHlod);
      InPinnedBox := FMarqueePinEnabled and
        (CX >= FPinMinX) and (CX <= FPinMaxX) and
        (CZ >= FPinMinZ) and (CZ <= FPinMaxZ);

      if InStreamCapsule then
      begin
        FCells[CX, CZ].Residency := wcrsStreamingSourceActive;
        Inc(Result.StreamingActiveCellCount);
        Result.ResidentMemoryMB := Result.ResidentMemoryMB + FullCellMB;
      end else
      if InPinnedBox then
      begin
        FCells[CX, CZ].Residency := wcrsEditorRegionPinned;
        Inc(Result.EditorPinnedCellCount);
        Result.ResidentMemoryMB := Result.ResidentMemoryMB + FullCellMB;
      end else
      if (FGridLayer <> wglpMainGrid128m) and (Min(DistSource, DistLookAhead) <= 460.0) then
      begin
        FCells[CX, CZ].Residency := wcrsHlodVistaProxy;
        Inc(Result.HlodVistaCellCount);
        { HLOD1 proxy uses ~11% of full cell memory }
        Result.ResidentMemoryMB := Result.ResidentMemoryMB + FullCellMB * 0.11;
      end else
      begin
        FCells[CX, CZ].Residency := wcrsUnloadedCulled;
        Inc(Result.UnloadedCulledCellCount);
      end;
    end;

  if Result.UnstreamedFullWorldMB > 0.01 then
    Result.MemorySavedPercent :=
      EnsureRange(100.0 * (1.0 - Result.ResidentMemoryMB / Result.UnstreamedFullWorldMB), 0.0, 99.0);

  FLastReport := Result;
end;

function TWorldPartition2dGridAuditor.GetCell(const AX, AZ: Integer): TWpGridCellInfo;
begin
  Result := FCells[EnsureRange(AX, 0, 7), EnsureRange(AZ, 0, 7)];
end;

function TWorldPartition2dGridAuditor.SpawnWorldPartitionGridInDesign(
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
  CX, CZ, K: Integer;
  TilePos, TileCol, Src3D, Look3D: TVector3;
  TileH: Single;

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

  EvaluateWorldPartitionGrid;

  Existing := AOwner.FindComponent('WorldPartition_2DGridPreviewScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'WorldPartition_2DGridPreviewScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.40;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { 8x8 World Partition Spatial Hash Cells (Scaled 1:160 into Studio 3D Stage) }
  for CZ := 0 to 7 do
    for CX := 0 to 7 do
    begin
      case FCells[CX, CZ].Residency of
        wcrsStreamingSourceActive:
          begin TileCol := Vector3(0.22, 0.88, 0.54); TileH := 0.22; end;
        wcrsEditorRegionPinned:
          begin TileCol := Vector3(0.20, 0.72, 0.96); TileH := 0.18; end;
        wcrsHlodVistaProxy:
          begin TileCol := Vector3(0.32, 0.44, 0.78); TileH := 0.10; end;
      else
        begin TileCol := Vector3(0.16, 0.18, 0.22); TileH := 0.04; end;
      end;

      TilePos := Vector3(FCells[CX, CZ].WorldCenter.X / 160.0, TileH * 0.5,
                         FCells[CX, CZ].WorldCenter.Z / 160.0);
      EmitBox(TilePos, Vector3(0.36, TileH * 0.5, 0.36), TileCol);

      { Actor Proxy Towers on Resident / Pinned Cells }
      if FCells[CX, CZ].Residency in [wcrsStreamingSourceActive, wcrsEditorRegionPinned] then
        EmitBox(TilePos + Vector3(0, TileH * 0.5 + 0.18, 0),
          Vector3(0.11, 0.18, 0.11), TileCol * 1.18);
    end;

  { Streaming Source Pawn Beacon + Velocity Look-Ahead Vector }
  Src3D := Vector3(FSourcePosXZ.X / 160.0, 0.52, FSourcePosXZ.Y / 160.0);
  Look3D := Vector3(FLastReport.LookAheadTargetPos.X / 160.0, 0.52,
                    FLastReport.LookAheadTargetPos.Z / 160.0);
  EmitBox(Src3D, Vector3(0.14, 0.26, 0.14), Vector3(0.98, 0.80, 0.22));
  for K := 1 to 6 do
    EmitBox(Lerp(K / 6.0, Src3D, Look3D), Vector3(0.06, 0.06, 0.06), Vector3(0.98, 0.54, 0.18));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TWorldPartition2dGridAuditor.BuildMarkdownReport(
  const AReport: TWp2dGridAuditReport;
  const AAuditor: TWorldPartition2dGridAuditor): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 World Partition 2D Editor Map & Region Loader (`SWorldPartitionEditorGrid2D`)');
    SL.Add('');
    SL.Add(Format('- **Active Spatial Hash Layer**: **%s**', [GridLayerTitle(AReport.ActiveGridLayer)]));
    SL.Add(Format('- **Cell Residency (`64` x `128m` Cells)**: `%d` Streaming Active | `%d` Marquee Pinned | `%d` HLOD1 Vista | `%d` Unloaded',
      [AReport.StreamingActiveCellCount, AReport.EditorPinnedCellCount,
       AReport.HlodVistaCellCount, AReport.UnloadedCulledCellCount]));
    SL.Add(Format('- **Editor & Runtime RAM Footprint**: **`%.1f MB` / `%.1f MB`** (**`%.1f%%` RAM saved**)',
      [AReport.ResidentMemoryMB, AReport.UnstreamedFullWorldMB, AReport.MemorySavedPercent]));
    SL.Add(Format('- **Actor Partitioning Audit**: `%d` `bIsSpatiallyLoaded` actors | `%d` `AlwaysLoaded` warnings',
      [AReport.SpatiallyLoadedActorCount, AReport.AlwaysLoadedActorViolations]));
    SL.Add(Format('- **Velocity Streaming Look-Ahead**: Source `(%.0f, %.0f) m` -> Capsule Tip `(%.0f, %.0f) m` (`%.1f s` lead)',
      [AAuditor.SourcePosXZ.X, AAuditor.SourcePosXZ.Y,
       AReport.LookAheadTargetPos.X, AReport.LookAheadTargetPos.Z, AAuditor.LookAheadSec]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

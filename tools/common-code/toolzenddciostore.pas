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

{ Unreal Engine 5.5 Zen Storage Server, 4-Tier Derived Data Cache (`DDC`) &
  `.utoc` / `.ucas` IoStore Content-Addressable Chunk Deduplication Profiler
  (@link(TZenDdcIoStoreProfiler) — `FDerivedDataCacheInterface` &
  `FIoStoreWriter` Parity, Phase 418). }
unit ToolZenDdcIoStore;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TDdcCacheMode = (
    ddcmColdFirstCook,
    ddcmWarmZenLocalCache,
    ddcmSharedCloudStudioSync
  );

  TDdcStorageTier = (
    ddctL1MemoryRam,
    ddctL2ZenLocalNvme,
    ddctL3SharedCloudDdc,
    ddctL4ColdCookMiss
  );

  TIoStoreChunkEntry = record
    ChunkIdHex: String;
    AssetName: String;
    AssetType: String;
    RawSizeKb: Single;
    CompressedUcasKb: Single;
    ResolvedTier: TDdcStorageTier;
    FetchLatencyMs: Single;
    DeduplicatedRefCount: Integer;
  end;

  TZenDdcIoStoreReport = record
    CacheMode: TDdcCacheMode;
    TotalRequestedAssetCount: Integer;
    UniqueUcasChunkCount: Integer;
    DeduplicatedDuplicateChunks: Integer;
    TierCounts: array[TDdcStorageTier] of Integer;
    OverallDdcHitRatePercent: Single;
    TotalCookWallTimeMs: Single;
    ColdBaselineWallTimeMs: Single;
    SpeedupFactorX: Single;
    RawUncompressedMb: Single;
    PackedUcasContainerMb: Single;
    UtocIndexKilobytes: Single;
    TotalSavingsRatioPercent: Single;
  end;

  { Profiles UE 5.5 `ZenServer` hierarchical `DDC` (`L1 RAM -> L2 Zen NVMe ->
    L3 Shared Cloud -> L4 Cold Cook`) and `.utoc`/`.ucas` content-addressed
    `64 KB` block deduplication + compression. }
  TZenDdcIoStoreProfiler = class
  private
    FCacheMode: TDdcCacheMode;
    FEnableBlockDeduplication: Boolean;
    FChunks: array of TIoStoreChunkEntry;
    FLastReport: TZenDdcIoStoreReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    class function HashHex64(const AText: String): String;
  public
    constructor Create;
    function ProfileZenDdcAndIoStore: TZenDdcIoStoreReport;
    function ChunkCount: Integer;
    function GetChunk(const AIndex: Integer): TIoStoreChunkEntry;
    function SpawnZenStorageRackInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function CacheModeTitle(const AMode: TDdcCacheMode): String;
    class function TierTitle(const ATier: TDdcStorageTier): String;
    class function BuildMarkdownReport(const AReport: TZenDdcIoStoreReport;
      const AProfiler: TZenDdcIoStoreProfiler): String;

    property CacheMode: TDdcCacheMode read FCacheMode write FCacheMode;
    property EnableBlockDeduplication: Boolean
      read FEnableBlockDeduplication write FEnableBlockDeduplication;
    property LastReport: TZenDdcIoStoreReport read FLastReport;
  end;

implementation

constructor TZenDdcIoStoreProfiler.Create;
begin
  inherited Create;
  FCacheMode := ddcmWarmZenLocalCache;
  FEnableBlockDeduplication := True;
  ProfileZenDdcAndIoStore;
end;

function TZenDdcIoStoreProfiler.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TZenDdcIoStoreProfiler.HashHex64(const AText: String): String;
var
  H1, H2: Cardinal;
  I: Integer;
begin
  {$PUSH}{$Q-}{$R-}
  H1 := $811C9DC5;
  H2 := $9E3779B9;
  for I := 1 to Length(AText) do
  begin
    H1 := (H1 xor Cardinal(Ord(AText[I]))) * $01000193;
    H2 := (H2 xor (Cardinal(Ord(AText[I])) * 31)) * $85EBCA6B;
  end;
  {$POP}
  Result := IntToHex(H1, 8) + IntToHex(H2, 8);
end;

class function TZenDdcIoStoreProfiler.CacheModeTitle(
  const AMode: TDdcCacheMode): String;
begin
  case AMode of
    ddcmColdFirstCook:         Result := 'Cold Workspace Cook (Empty Local DDC)';
    ddcmWarmZenLocalCache:     Result := 'Warm Iterative Cook (Zen Local NVMe + RAM Hit)';
    ddcmSharedCloudStudioSync: Result := 'Team Sync Cook (Unreal Cloud Shared DDC)';
  end;
end;

class function TZenDdcIoStoreProfiler.TierTitle(
  const ATier: TDdcStorageTier): String;
begin
  case ATier of
    ddctL1MemoryRam:      Result := 'L1 Memory Cache (0.12 ms)';
    ddctL2ZenLocalNvme:   Result := 'L2 Zen Local NVMe (0.85 ms)';
    ddctL3SharedCloudDdc: Result := 'L3 Unreal Cloud DDC (14.5 ms)';
    ddctL4ColdCookMiss:   Result := 'L4 Cold Asset Cook (185.0 ms)';
  end;
end;

function TZenDdcIoStoreProfiler.ProfileZenDdcAndIoStore: TZenDdcIoStoreReport;
const
  CatalogCount = 16;
  AssetNames: array[0..CatalogCount - 1] of String = (
    'T_CliffGranite_BC7_4K', 'T_CliffGranite_BC7_4K_Dup',
    'T_RedwoodBark_Normal_4K', 'T_RedwoodBark_Normal_4K_Dup',
    'M_MasterLandscape_SPIRV', 'M_SubstrateCarPaint_SPIRV',
    'M_WaterSingleLayer_SPIRV', 'M_MasterLandscape_SPIRV_Dup',
    'SM_CathedralArch_Nanite', 'SM_ModularWall_LOD0_3',
    'SM_ModularWall_LOD0_3_Dup', 'SK_MetaHumanBody_DNA',
    'SW_ForestWindLoop_Opus', 'NS_PlasmaSparks_ShaderMap',
    'RecastNavMesh_Tile_00_04', 'VSM_StaticPagePool_Lut'
  );
  AssetTypes: array[0..CatalogCount - 1] of String = (
    'Texture2D_BC7', 'Texture2D_BC7',
    'Texture2D_BC5', 'Texture2D_BC5',
    'MaterialShaderMap', 'MaterialShaderMap',
    'MaterialShaderMap', 'MaterialShaderMap',
    'StaticMesh_IoChunk', 'StaticMesh_IoChunk',
    'StaticMesh_IoChunk', 'SkeletalMesh_DNA',
    'SoundWave_Opus', 'NiagaraShaderMap',
    'NavMesh_Detour', 'VirtualShadowLut'
  );
  ContentPayloadSeeds: array[0..CatalogCount - 1] of String = (
    'CONTENT_CLIFF_BC7_V1', 'CONTENT_CLIFF_BC7_V1',
    'CONTENT_BARK_BC5_V1',  'CONTENT_BARK_BC5_V1',
    'SHADER_LANDSCAPE_V3',  'SHADER_SUBSTRATE_V2',
    'SHADER_WATER_SLW_V1',  'SHADER_LANDSCAPE_V3',
    'MESH_CATHEDRAL_V1',    'MESH_MODWALL_V1',
    'MESH_MODWALL_V1',      'SKEL_METAHUMAN_V4',
    'AUDIO_WIND_OPUS_V1',   'NIAGARA_PLASMA_V2',
    'NAVMESH_TILE04_V1',    'VSM_LUT_16K_V1'
  );
  RawSizesKb: array[0..CatalogCount - 1] of Single = (
    16384, 16384, 16384, 16384,
    2450,  3120,  1980,  2450,
    8920,  5120,  5120,  12400,
    3840,  1640,  2180,  1024
  );
var
  I, J, FoundIdx, Hits: Integer;
  HashStr: String;
  Tier: TDdcStorageTier;
  LatMs, CompRatio: Single;
begin
  FChunks := nil;
  Result := Default(TZenDdcIoStoreReport);
  Result.CacheMode := FCacheMode;
  Result.TotalRequestedAssetCount := CatalogCount;
  Result.ColdBaselineWallTimeMs := CatalogCount * 185.0;

  Hits := 0;
  for I := 0 to CatalogCount - 1 do
  begin
    HashStr := HashHex64(ContentPayloadSeeds[I]);

    case FCacheMode of
      ddcmColdFirstCook:
        if (I mod 5) = 0 then Tier := ddctL3SharedCloudDdc
        else Tier := ddctL4ColdCookMiss;
      ddcmSharedCloudStudioSync:
        if (I mod 4) = 0 then Tier := ddctL2ZenLocalNvme
        else if (I mod 9) = 8 then Tier := ddctL4ColdCookMiss
        else Tier := ddctL3SharedCloudDdc;
    else { ddcmWarmZenLocalCache }
      if (I mod 3) = 0 then Tier := ddctL1MemoryRam
      else if I = CatalogCount - 2 then Tier := ddctL4ColdCookMiss // 1 modified asset!
      else Tier := ddctL2ZenLocalNvme;
    end;

    case Tier of
      ddctL1MemoryRam:      LatMs := 0.12;
      ddctL2ZenLocalNvme:   LatMs := 0.85;
      ddctL3SharedCloudDdc: LatMs := 14.5;
    else
      LatMs := 185.0;
    end;

    Inc(Result.TierCounts[Tier]);
    if Tier <> ddctL4ColdCookMiss then
      Inc(Hits);
    Result.TotalCookWallTimeMs := Result.TotalCookWallTimeMs + LatMs;
    Result.RawUncompressedMb := Result.RawUncompressedMb + RawSizesKb[I] / 1024.0;

    { IoStore content-addressed chunk deduplication }
    FoundIdx := -1;
    if FEnableBlockDeduplication then
      for J := 0 to High(FChunks) do
        if FChunks[J].ChunkIdHex = HashStr then
        begin
          FoundIdx := J;
          Break;
        end;

    if FoundIdx >= 0 then
    begin
      Inc(FChunks[FoundIdx].DeduplicatedRefCount);
      Inc(Result.DeduplicatedDuplicateChunks);
    end else
    begin
      CompRatio := 0.44; // Oodle Kraken ~2.27:1 compression ratio
      J := Length(FChunks);
      SetLength(FChunks, J + 1);
      FChunks[J].ChunkIdHex := HashStr;
      FChunks[J].AssetName := AssetNames[I];
      FChunks[J].AssetType := AssetTypes[I];
      FChunks[J].RawSizeKb := RawSizesKb[I];
      FChunks[J].CompressedUcasKb := RawSizesKb[I] * CompRatio;
      FChunks[J].ResolvedTier := Tier;
      FChunks[J].FetchLatencyMs := LatMs;
      FChunks[J].DeduplicatedRefCount := 1;
      Result.PackedUcasContainerMb := Result.PackedUcasContainerMb +
        FChunks[J].CompressedUcasKb / 1024.0;
    end;
  end;

  Result.UniqueUcasChunkCount := Length(FChunks);
  Result.OverallDdcHitRatePercent := (Hits / CatalogCount) * 100.0;
  Result.SpeedupFactorX := Result.ColdBaselineWallTimeMs / Max(0.5, Result.TotalCookWallTimeMs);
  Result.UtocIndexKilobytes := Length(FChunks) * 0.25 + 4.0;
  Result.TotalSavingsRatioPercent :=
    (1.0 - (Result.PackedUcasContainerMb / Max(0.01, Result.RawUncompressedMb))) * 100.0;

  FLastReport := Result;
end;

function TZenDdcIoStoreProfiler.ChunkCount: Integer;
begin
  Result := Length(FChunks);
end;

function TZenDdcIoStoreProfiler.GetChunk(const AIndex: Integer): TIoStoreChunkEntry;
begin
  Result := FChunks[EnsureRange(AIndex, 0, High(FChunks))];
end;

function TZenDdcIoStoreProfiler.SpawnZenStorageRackInDesign(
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
  T: TDdcStorageTier;
  I: Integer;
  TowerH, CX, CZ: Single;
  Col: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.12, ACol*1.12, ACol*0.75, ACol*0.75, ACol*0.92, ACol*0.92]);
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

  ProfileZenDdcAndIoStore;

  Existing := AOwner.FindComponent('ZenDdc_IoStoreRackScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ZenDdc_IoStoreRackScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.45;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.06, 0.0), Vector3(3.2, 0.05, 2.8), Vector3(0.18, 0.20, 0.25));

  { 4 Storage Tier Towers }
  for T := Low(TDdcStorageTier) to High(TDdcStorageTier) do
  begin
    TowerH := Max(0.18, FLastReport.TierCounts[T] * 0.20);
    case T of
      ddctL1MemoryRam:      Col := Vector3(0.24, 0.84, 0.98);
      ddctL2ZenLocalNvme:   Col := Vector3(0.24, 0.94, 0.54);
      ddctL3SharedCloudDdc: Col := Vector3(0.68, 0.44, 0.98);
    else
      Col := Vector3(0.96, 0.42, 0.24);
    end;
    EmitBox(Vector3(-1.95 + Ord(T) * 1.30, TowerH * 0.5, -0.85),
      Vector3(0.42, TowerH * 0.5, 0.42), Col);
  end;

  { Content-Addressed .ucas Container Chunk Blocks (Gold = Deduplicated Multi-Ref!) }
  for I := 0 to High(FChunks) do
  begin
    CX := -2.1 + (I mod 6) * 0.84;
    CZ := 0.55 + (I div 6) * 0.72;
    if FChunks[I].DeduplicatedRefCount > 1 then
      Col := Vector3(0.98, 0.82, 0.22)
    else
      Col := Vector3(0.32, 0.72, 0.94);
    TowerH := EnsureRange(FChunks[I].CompressedUcasKb / 8500.0, 0.16, 1.05);
    EmitBox(Vector3(CX, TowerH * 0.5, CZ), Vector3(0.30, TowerH * 0.5, 0.26), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TZenDdcIoStoreProfiler.BuildMarkdownReport(
  const AReport: TZenDdcIoStoreReport;
  const AProfiler: TZenDdcIoStoreProfiler): String;
var
  SL: TStringList;
  T: TDdcStorageTier;
  I: Integer;
  Ch: TIoStoreChunkEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Zen Storage Server, `DDC` & `.utoc`/`.ucas` IoStore Profiler');
    SL.Add('');
    SL.Add(Format('- **Active `DDC` Profile**: **%s**', [CacheModeTitle(AReport.CacheMode)]));
    SL.Add(Format('- **Overall `DDC` Hit Rate & Speedup**: **`%.1f%%` Hit Rate** | Cook Time **`%.1f ms`** vs. Cold `%.0f ms` (**`%.1fx` speedup**)',
      [AReport.OverallDdcHitRatePercent, AReport.TotalCookWallTimeMs,
       AReport.ColdBaselineWallTimeMs, AReport.SpeedupFactorX]));
    SL.Add(Format('- **`.utoc` / `.ucas` IoStore Container**: **`%d` unique chunks** (`%d` duplicates eliminated) | Raw `%.1f MB` -> **`.ucas` `%.1f MB`** (**`%.1f%%` saved**)',
      [AReport.UniqueUcasChunkCount, AReport.DeduplicatedDuplicateChunks,
       AReport.RawUncompressedMb, AReport.PackedUcasContainerMb,
       AReport.TotalSavingsRatioPercent]));
    SL.Add('');
    SL.Add('## 4-Tier Hierarchical `DDC` Breakdown');
    for T := Low(TDdcStorageTier) to High(TDdcStorageTier) do
      SL.Add(Format('- **%s**: `%d` requests', [TierTitle(T), AReport.TierCounts[T]]));
    SL.Add('');
    SL.Add('## `.utoc` Content-Addressed Chunk Directory (Top Entries)');
    for I := 0 to Min(AProfiler.ChunkCount - 1, 7) do
    begin
      Ch := AProfiler.GetChunk(I);
      SL.Add(Format('- `[%s]` **`%-26s`** (`%.0f KB` -> `%.0f KB`, Refs=`%d`)',
        [Copy(Ch.ChunkIdHex, 1, 10), Ch.AssetName,
         Ch.RawSizeKb, Ch.CompressedUcasKb, Ch.DeduplicatedRefCount]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

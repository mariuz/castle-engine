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

{ Unreal Engine 5.5 `Asset Audit` (`UAssetManager`), `UPrimaryAssetLabel`
  `pakchunk0..5` Progressive Install Partitioner & Hard-Reference Leak Studio
  (@link(TAssetAuditPakchunkPartitioner) — `UAssetManager` & `ChunkDownloader`
  Parity, Phase 460 — Horizon 19 Finale: **180 UE Studios & 103 MCP Tools**). }
unit ToolAssetAuditPakchunk;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TPakchunkAuditMode = (
    pamHardRefLeakIntoChunk0,
    pamSoftObjectPtrCleanSplit,
    pamChunkDownloaderHttpDelta
  );

  TPakchunkBucketEntry = record
    ChunkId: Integer;
    ChunkLabelName: String;
    PriorityRule: Integer;
    CompressedSizeMB: Single;
    AssetPackageCount: Integer;
    HardRefLeakedMB: Single;
    InstallStageDesc: String;
  end;

  TAssetAuditPakchunkReport = record
    ActiveMode: TPakchunkAuditMode;
    TotalPakchunks: Integer;
    InitialPlayGoChunk0MB: Single;
    TotalShippingInstallMB: Single;
    CrossChunkLeakCount: Integer;
    LeakedIntoChunk0MB: Single;
    PlayGoReductionPct: Single;
    HttpDeltaPatchMB: Single;
  end;

  { Simulates UE 5.5 `Window -> Developer Tools -> Asset Audit`
    (`UAssetManager` & `UPrimaryAssetLabel`) partitioning content across
    `pakchunk0..pakchunk5` and catching hard-reference dependency leaks. }
  TAssetAuditPakchunkPartitioner = class
  private
    FMode: TPakchunkAuditMode;
    FChunks: array[0..5] of TPakchunkBucketEntry;
    FLastReport: TAssetAuditPakchunkReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function AuditPakchunkPartition: TAssetAuditPakchunkReport;
    function GetChunkBucket(const AIndex: Integer): TPakchunkBucketEntry;
    function SpawnPakchunkContainersInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ModeTitle(const AMode: TPakchunkAuditMode): String;
    class function BuildMarkdownReport(const AReport: TAssetAuditPakchunkReport;
      const APartitioner: TAssetAuditPakchunkPartitioner): String;

    property Mode: TPakchunkAuditMode read FMode write FMode;
    property LastReport: TAssetAuditPakchunkReport read FLastReport;
  end;

implementation

constructor TAssetAuditPakchunkPartitioner.Create;
begin
  inherited Create;
  FMode := pamHardRefLeakIntoChunk0;
  AuditPakchunkPartition;
end;

function TAssetAuditPakchunkPartitioner.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TAssetAuditPakchunkPartitioner.ModeTitle(
  const AMode: TPakchunkAuditMode): String;
begin
  case AMode of
    pamHardRefLeakIntoChunk0:    Result := 'Pre-Fix Audit: Hard-Ref Leak Pulling 2,480 MB into pakchunk0!';
    pamSoftObjectPtrCleanSplit:  Result := 'Clean TSoftObjectPtr Split (1,640 MB PlayGo Bootstrap, 0 Leaks)';
    pamChunkDownloaderHttpDelta: Result := 'ChunkDownloader CDN Manifest v1.04 (142 MB HTTP Patch Delta)';
  end;
end;

function TAssetAuditPakchunkPartitioner.AuditPakchunkPartition: TAssetAuditPakchunkReport;
const
  Labels: array[0..5] of String = (
    'pakchunk0_BootstrapCoreUI',
    'pakchunk1_StarterPrologue',
    'pakchunk2_OpenWorldHeartland',
    'pakchunk3_EndgameCitadelRaid',
    'pakchunk4_Optional4KTextures',
    'pakchunk5_DLC1_SunkenArchipelago'
  );
  Prios:  array[0..5] of Integer = (100, 90, 70, 60, 40, 30);
  CleanMB: array[0..5] of Single = (720.0, 920.0, 2640.0, 2480.0, 3120.0, 1580.0);
  Counts:  array[0..5] of Integer = (480, 610, 1840, 1420, 960, 890);
  Stages:  array[0..5] of String = (
    'PlayGo Launch Required',
    'PlayGo Launch Required',
    'Background Stream Progressive',
    'Background Stream Endgame',
    'Optional HD Pack',
    'ChunkDownloader CDN DLC'
  );
var
  I: Integer;
  BloatedPlayGoMB, CleanPlayGoMB: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveMode := FMode;
  Result.TotalPakchunks := 6;
  CleanPlayGoMB := CleanMB[0] + CleanMB[1]; { 1,640 MB }
  BloatedPlayGoMB := CleanPlayGoMB + 2480.0; { 4,120 MB }

  for I := 0 to 5 do
  begin
    FChunks[I].ChunkId := I;
    FChunks[I].ChunkLabelName := Labels[I];
    FChunks[I].PriorityRule := Prios[I];
    FChunks[I].AssetPackageCount := Counts[I];
    FChunks[I].InstallStageDesc := Stages[I];
    FChunks[I].CompressedSizeMB := CleanMB[I];
    FChunks[I].HardRefLeakedMB := 0.0;

    if (FMode = pamHardRefLeakIntoChunk0) and (I = 0) then
    begin
      FChunks[I].CompressedSizeMB := CleanMB[0] + 2480.0;
      FChunks[I].HardRefLeakedMB := 2480.0;
    end else
    if (FMode = pamHardRefLeakIntoChunk0) and (I = 3) then
      FChunks[I].CompressedSizeMB := 0.0; { Pulled prematurely into pakchunk0! }

    Result.TotalShippingInstallMB := Result.TotalShippingInstallMB + FChunks[I].CompressedSizeMB;
  end;

  if FMode = pamHardRefLeakIntoChunk0 then
  begin
    Result.CrossChunkLeakCount := 2;
    Result.LeakedIntoChunk0MB := 2480.0;
    Result.InitialPlayGoChunk0MB := BloatedPlayGoMB;
    Result.PlayGoReductionPct := 0.0;
    Result.HttpDeltaPatchMB := 0.0;
  end else
  begin
    Result.CrossChunkLeakCount := 0;
    Result.LeakedIntoChunk0MB := 0.0;
    Result.InitialPlayGoChunk0MB := CleanPlayGoMB;
    Result.PlayGoReductionPct := EnsureRange(
      (1.0 - (CleanPlayGoMB / BloatedPlayGoMB)) * 100.0, 0.0, 99.0);
    if FMode = pamChunkDownloaderHttpDelta then
      Result.HttpDeltaPatchMB := 142.4
    else
      Result.HttpDeltaPatchMB := 0.0;
  end;

  FLastReport := Result;
end;

function TAssetAuditPakchunkPartitioner.GetChunkBucket(
  const AIndex: Integer): TPakchunkBucketEntry;
begin
  Result := FChunks[EnsureRange(AIndex, 0, 5)];
end;

function TAssetAuditPakchunkPartitioner.SpawnPakchunkContainersInDesign(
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
  XPos, HBar: Single;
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

  AuditPakchunkPartition;

  Existing := AOwner.FindComponent('AssetAudit_PakchunkScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'AssetAudit_PakchunkScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.28;
  Mat.Metallic := 0.25;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.1, 0.05, 2.2), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 5 do
  begin
    XPos := (I - 2.5) * 0.92;
    HBar := EnsureRange(FChunks[I].CompressedSizeMB / 1450.0, 0.14, 2.45);
    if FChunks[I].HardRefLeakedMB > 0.1 then
      Col := Vector3(0.96, 0.28, 0.32)
    else if I <= 1 then
      Col := Vector3(0.24, 0.90, 0.62)
    else
      Col := Vector3(0.26, 0.72, 0.96);

    EmitBox(Vector3(XPos, HBar * 0.5, 0.0), Vector3(0.32, HBar * 0.5, 0.34), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TAssetAuditPakchunkPartitioner.BuildMarkdownReport(
  const AReport: TAssetAuditPakchunkReport;
  const APartitioner: TAssetAuditPakchunkPartitioner): String;
var
  SL: TStringList;
  I: Integer;
  C: TPakchunkBucketEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Asset Audit` & `UPrimaryAssetLabel` `pakchunk` Studio — 180 UE Studios');
    SL.Add('');
    SL.Add(Format('- **Active Partition Audit**: **%s**', [ModeTitle(AReport.ActiveMode)]));
    SL.Add(Format('- **PlayGo Initial Download (`pakchunk0+1`)**: **`%.0f MB`** (`%.1f%%` reduction) | Total `%.0f MB`',
      [AReport.InitialPlayGoChunk0MB, AReport.PlayGoReductionPct, AReport.TotalShippingInstallMB]));
    SL.Add(Format('- **Hard-Reference Leaks**: **`%d` cross-chunk leaks (`%.0f MB`)** | CDN Delta `%.1f MB`',
      [AReport.CrossChunkLeakCount, AReport.LeakedIntoChunk0MB, AReport.HttpDeltaPatchMB]));
    SL.Add('');
    SL.Add('## `UPrimaryAssetLabel` Shipping `.utoc/.ucas` Pakchunk Table');
    for I := 0 to 5 do
    begin
      C := APartitioner.GetChunkBucket(I);
      SL.Add(Format('- **`%s`** (Prio `%d`, `%s`): **`%.0f MB`** (`%d` pkgs | Leak `%.0f MB`)',
        [C.ChunkLabelName, C.PriorityRule, C.InstallStageDesc,
         C.CompressedSizeMB, C.AssetPackageCount, C.HardRefLeakedMB]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

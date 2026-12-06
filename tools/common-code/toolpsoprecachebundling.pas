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

{ Unreal Engine 5.5 Automated `PSO Precaching` (`FPSOPrecacheManager`) &
  Bundled `.upipelinecache` First-Draw Shader Hitch Eliminator Studio
  (@link(TPsoPrecacheBundleAuditor) — `FPSOPrecacheManager` &
  `UPipelineFileCacheManager` Parity, Phase 454). }
unit ToolPsoPrecacheBundling;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TPsoPrecacheStrategy = (
    ppsHybridBundledPlusAsyncPrecache,
    ppsRuntimeAsyncProxyFallbackOnly,
    ppsDisabledColdFirstDrawStalls
  );

  TPsoVertexFactoryBucket = record
    BucketName: String;
    PermutationCount: Integer;
    PrecachedReadyCount: Integer;
    ColdSyncMissCount: Integer;
    PeakFirstDrawHitchMs: Single;
    UsesDefaultMaterialProxy: Boolean;
  end;

  TPsoPrecacheBundleReport = record
    ActiveStrategy: TPsoPrecacheStrategy;
    TotalPsoPermutations: Integer;
    PrecachedBeforeDrawCount: Integer;
    ColdDriverMissCount: Integer;
    WorstFrameHitchMs: Single;
    ProxyMaterialFallbackDraws: Integer;
    BundledCacheDiskMB: Single;
    PrecacheCoveragePct: Single;
  end;

  { Simulates UE 5.5 `FPSOPrecacheManager` (`PostLoad` async worker-thread
    `VertexFactory x MaterialShaderMap` PSO compilation, proxy fallback draws,
    and bundled `.upipelinecache` warmup). }
  TPsoPrecacheBundleAuditor = class
  private
    FStrategy: TPsoPrecacheStrategy;
    FBuckets: array[0..7] of TPsoVertexFactoryBucket;
    FLastReport: TPsoPrecacheBundleReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function AuditPsoPrecaching: TPsoPrecacheBundleReport;
    function GetBucket(const AIndex: Integer): TPsoVertexFactoryBucket;
    function SpawnPsoFrameTimelineInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function StrategyTitle(const AStrategy: TPsoPrecacheStrategy): String;
    class function BuildMarkdownReport(const AReport: TPsoPrecacheBundleReport;
      const AAuditor: TPsoPrecacheBundleAuditor): String;

    property Strategy: TPsoPrecacheStrategy read FStrategy write FStrategy;
    property LastReport: TPsoPrecacheBundleReport read FLastReport;
  end;

implementation

constructor TPsoPrecacheBundleAuditor.Create;
begin
  inherited Create;
  FStrategy := ppsHybridBundledPlusAsyncPrecache;
  AuditPsoPrecaching;
end;

function TPsoPrecacheBundleAuditor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TPsoPrecacheBundleAuditor.StrategyTitle(
  const AStrategy: TPsoPrecacheStrategy): String;
begin
  case AStrategy of
    ppsHybridBundledPlusAsyncPrecache: Result := 'Hybrid .upipelinecache + r.PSOPrecache=1 (Zero Hitch)';
    ppsRuntimeAsyncProxyFallbackOnly:  Result := 'Runtime Async PSO Precache + DefaultMaterial Proxy Skip';
    ppsDisabledColdFirstDrawStalls:    Result := 'r.PSOPrecache=0 Cold Driver Compile (47.6ms Stutter!)';
  end;
end;

function TPsoPrecacheBundleAuditor.AuditPsoPrecaching: TPsoPrecacheBundleReport;
const
  Names: array[0..7] of String = (
    'FLocalVertexFactory x M_MasterOpaque',
    'FGPUSkinPassthroughVF x M_HeroSubsurface',
    'FNiagaraSpriteVF x M_ExplosionSubUV',
    'FLandscapeFixedGridVF x M_BiomeTriplanar',
    'FNaniteVertexFactory x M_CitadelMasonry',
    'FHairCardsVF x M_GroomMarschner',
    'FRayTracingCHS x LumenHitLighting',
    'FComputePSO x VSMPageInvalidation'
  );
  Perms: array[0..7] of Integer = (420, 310, 260, 190, 240, 140, 160, 120);
  ColdMisses: array[0..7] of Integer = (2, 3, 4, 1, 1, 1, 2, 0);
  ColdSpikes: array[0..7] of Single  = (18.4, 31.2, 47.6, 12.5, 9.8, 14.2, 28.5, 0.0);
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveStrategy := FStrategy;

  for I := 0 to 7 do
  begin
    FBuckets[I].BucketName := Names[I];
    FBuckets[I].PermutationCount := Perms[I];
    FBuckets[I].UsesDefaultMaterialProxy := False;

    case FStrategy of
      ppsHybridBundledPlusAsyncPrecache:
        begin
          FBuckets[I].PrecachedReadyCount := Perms[I];
          FBuckets[I].ColdSyncMissCount := 0;
          FBuckets[I].PeakFirstDrawHitchMs := 0.0;
        end;
      ppsRuntimeAsyncProxyFallbackOnly:
        begin
          if I = 2 then
          begin
            FBuckets[I].PrecachedReadyCount := Perms[I] - 3;
            FBuckets[I].ColdSyncMissCount := 0;
            FBuckets[I].PeakFirstDrawHitchMs := 0.35;
            FBuckets[I].UsesDefaultMaterialProxy := True;
            Inc(Result.ProxyMaterialFallbackDraws, 3);
          end else
          begin
            FBuckets[I].PrecachedReadyCount := Perms[I];
            FBuckets[I].ColdSyncMissCount := 0;
            FBuckets[I].PeakFirstDrawHitchMs := 0.12;
          end;
        end;
      ppsDisabledColdFirstDrawStalls:
        begin
          FBuckets[I].PrecachedReadyCount := 0;
          FBuckets[I].ColdSyncMissCount := ColdMisses[I];
          FBuckets[I].PeakFirstDrawHitchMs := ColdSpikes[I];
        end;
    end;

    Inc(Result.TotalPsoPermutations, FBuckets[I].PermutationCount);
    Inc(Result.PrecachedBeforeDrawCount, FBuckets[I].PrecachedReadyCount);
    Inc(Result.ColdDriverMissCount, FBuckets[I].ColdSyncMissCount);
    if FBuckets[I].PeakFirstDrawHitchMs > Result.WorstFrameHitchMs then
      Result.WorstFrameHitchMs := FBuckets[I].PeakFirstDrawHitchMs;
  end;

  if FStrategy = ppsHybridBundledPlusAsyncPrecache then
    Result.BundledCacheDiskMB := 6.4
  else
    Result.BundledCacheDiskMB := 0.0;

  Result.PrecacheCoveragePct := EnsureRange(
    (Result.PrecachedBeforeDrawCount / Max(1, Result.TotalPsoPermutations)) * 100.0,
    0.0, 100.0);

  FLastReport := Result;
end;

function TPsoPrecacheBundleAuditor.GetBucket(
  const AIndex: Integer): TPsoVertexFactoryBucket;
begin
  Result := FBuckets[EnsureRange(AIndex, 0, 7)];
end;

function TPsoPrecacheBundleAuditor.SpawnPsoFrameTimelineInDesign(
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
  XPos, HFrame: Single;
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

  AuditPsoPrecaching;

  Existing := AOwner.FindComponent('PsoPrecache_HitchTimelineScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'PsoPrecache_HitchTimelineScene';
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

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.1, 0.05, 2.2), Vector3(0.12, 0.14, 0.18));
  { 16.67ms 60 FPS Budget Bar }
  EmitBox(Vector3(0.0, 0.85, -0.35), Vector3(2.85, 0.025, 0.04), Vector3(0.95, 0.82, 0.26));

  for I := 0 to 7 do
  begin
    XPos := (I - 3.5) * 0.68;
    HFrame := EnsureRange(0.72 + (FBuckets[I].PeakFirstDrawHitchMs / 24.0), 0.70, 2.75);
    if FBuckets[I].ColdSyncMissCount > 0 then
      Col := Vector3(0.96, 0.26, 0.30)
    else if FBuckets[I].UsesDefaultMaterialProxy then
      Col := Vector3(0.96, 0.72, 0.22)
    else
      Col := Vector3(0.22, 0.88, 0.60);

    EmitBox(Vector3(XPos, HFrame * 0.5, 0.0), Vector3(0.24, HFrame * 0.5, 0.26), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TPsoPrecacheBundleAuditor.BuildMarkdownReport(
  const AReport: TPsoPrecacheBundleReport;
  const AAuditor: TPsoPrecacheBundleAuditor): String;
var
  SL: TStringList;
  I: Integer;
  B: TPsoVertexFactoryBucket;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Automated `PSO Precaching` & `.upipelinecache` Studio');
    SL.Add('');
    SL.Add(Format('- **Active PSO Strategy**: **%s**', [StrategyTitle(AReport.ActiveStrategy)]));
    SL.Add(Format('- **PSO Precache Coverage**: **`%d / %d` (`%.1f%%`)** | `.upipelinecache` `%.1f MB`',
      [AReport.PrecachedBeforeDrawCount, AReport.TotalPsoPermutations,
       AReport.PrecacheCoveragePct, AReport.BundledCacheDiskMB]));
    SL.Add(Format('- **First-Draw Shader Stutter**: **`%d` sync misses** | Peak Hitch **`%.2f ms`** | Proxy Draws `%d`',
      [AReport.ColdDriverMissCount, AReport.WorstFrameHitchMs,
       AReport.ProxyMaterialFallbackDraws]));
    SL.Add('');
    SL.Add('## `VertexFactory x MaterialShaderMap` PSO Families');
    for I := 0 to 7 do
    begin
      B := AAuditor.GetBucket(I);
      SL.Add(Format('- **`%s`**: Ready `%d / %d` | Cold Misses `%d` | Hitch **`%.2f ms`**',
        [B.BucketName, B.PrecachedReadyCount, B.PermutationCount,
         B.ColdSyncMissCount, B.PeakFirstDrawHitchMs]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

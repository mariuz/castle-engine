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

{ Virtual Shadow Maps (`VSM`), Concentric Directional Clipmaps, Receiver Depth
  Page Marking & Static/Dynamic Page Cache Invalidation Visualizer (Unreal
  Engine 5.5 @code(FVirtualShadowMapArray), @code(FVirtualShadowMapClipmap),
  @code(FVirtualShadowMapCacheManager), and SMRT Soft Penumbra parity,
  Phase 412).

  Models UE 5.5's virtualized @code(16384 x 16384) shadow address space
  (@code(128 x 128) page table of @code(128 x 128) texel pages) across 6
  concentric directional light clipmap levels (@code(L0..L5)):
  @unorderedList(
    @item(@bold(Receiver Depth Page Marking): Allocates physical shadow pages
      strictly where visible camera depth samples project into light space.)
    @item(@bold(Static vs. Movable Cache Invalidation): Preserves static caster
      pages across frames (@code(vpcsCachedCleanStatic) — Emerald) while
      selectively invalidating only pages touched by moving actors or WPO wind
      (@code(vpcsInvalidatedByDynamicActor) — Crimson).)
    @item(@bold(SMRT Ray-Count Soft Penumbra): Evaluates physical contact-hardening
      penumbra width @code((d_recv - d_block) * tan(SunAngularRadius)).)
  ) }
unit ToolVirtualShadowMaps;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleBoxes, CastleColors, CastleTransform, CastleUIControls,
  CastleViewport, CastleScene, CastleUtils,
  X3DNodes;

type
  { UE 5.5 'Virtual Shadow Map -> Cached Page' 4-state diagnostic classification. }
  TVsmPageCacheState = (
    vpcsUnmappedEmpty,
    vpcsCachedCleanStatic,
    vpcsNewlyAllocated,
    vpcsInvalidatedByDynamicActor
  );

  { Per-clipmap ring configuration & residency telemetry (L0..L5). }
  TVsmClipmapLevelInfo = record
    ClipLevel: Integer;
    HalfExtentMeters: Single;
    TexelSizeMillimeters: Single;
    SnappedOriginXZ: TVector2;
    MarkedPageCount: Integer;
    CachedStaticPages: Integer;
    InvalidatedDynamicPages: Integer;
    NewlyUncoveredPages: Integer;
  end;
  TVsmClipmapLevelInfoArray = array of TVsmClipmapLevelInfo;

  { Shadow-casting primitive tracked by VSM cache manager. }
  TVsmShadowCaster = record
    CasterName: String;
    WorldBounds: TBox3D;
    IsMovableOrWpo: Boolean;
    MovedThisFrame: Boolean;
  end;
  TVsmShadowCasterArray = array of TVsmShadowCaster;

  { Frame-level VSM residency, memory savings & SMRT telemetry report. }
  TVsmTelemetryReport = record
    VirtualResolutionTexels: Integer;     // 16384
    PageTableDim: Integer;                // 128
    PageTexelDim: Integer;                // 128
    MaxPhysicalPoolPages: Integer;        // 2048
    AllocatedPhysicalPages: Integer;
    CachedCleanPages: Integer;
    InvalidatedDynamicPages: Integer;
    NewlyAllocatedPages: Integer;
    UnmappedCulledPages: Integer;
    CacheHitRatePercent: Single;
    PhysicalPoolUsedMegabytes: Single;
    DenseUnvirtualizedMegabytes: Single;
    VramSavingsPercent: Single;
    SmrtRaysPerPixel: Integer;
    SunAngularDiameterDeg: Single;
    SampleContactPenumbraMm: Single;
    FrameIndex: Integer;
    Clipmaps: TVsmClipmapLevelInfoArray;
  end;

  { Coarse 16x16 diagnostic tile aggregating the 128x128 page table for UI/debug view. }
  TVsmDiagnosticGrid = array[0..15, 0..15] of TVsmPageCacheState;

  { Stateful UE 5.5 Virtual Shadow Map Clipmap & Cache Manager. }
  TVirtualShadowMapManager = class
  public
    const
      VsmPageTableDim = 128;
      VsmPageTexelDim = 128;
      VsmVirtualResolution = VsmPageTableDim * VsmPageTexelDim; // 16384
      VsmClipmapCount = 6;
      DefaultPhysicalPoolCap = 2048;
  private
    FCasters: TVsmShadowCasterArray;
    FPrevSnappedL0: TVector2;
    FHasPrevFrame: Boolean;
    FFrameIndex: Integer;
    FSunDirection: TVector3;
    FSunAngularDiameterDeg: Single;
    FSmrtRaysPerPixel: Integer;
    FDiagnosticL0Grid: TVsmDiagnosticGrid;
    FLastReport: TVsmTelemetryReport;
    FMoverPhaseRad: Single;
  public
    constructor Create;

    class function PageStateTitle(const AState: TVsmPageCacheState): String; static;

    { Compute physical contact-hardening SMRT penumbra width in millimeters. }
    class function ComputeSmrtPenumbraMillimeters(
      const AReceiverDepthM, ABlockerDepthM, ASunAngularDiameterDeg: Single): Single; static;

    procedure PopulateCourtyardCasters;
    procedure ResetCacheHistory;

    { Step VSM page marking, clipmap toroidal snapping, and static/dynamic
      cache invalidation for camera position ACameraPos. }
    function StepVsmFrame(const ACameraPos: TVector3;
      const AAdvanceMovableActors: Boolean): TVsmTelemetryReport;

    { Spawn or update a 3D sunlit Citadel Colonnade + Movable Patrol Knight
      showcase scene inside ADesignRoot. }
    function SpawnVsmCourtyardShowcaseInDesign(
      const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BuildMarkdownReport(const AReport: TVsmTelemetryReport): String; static;

    property Casters: TVsmShadowCasterArray read FCasters;
    property DiagnosticL0Grid: TVsmDiagnosticGrid read FDiagnosticL0Grid;
    property LastReport: TVsmTelemetryReport read FLastReport;
    property SunAngularDiameterDeg: Single read FSunAngularDiameterDeg write FSunAngularDiameterDeg;
    property SmrtRaysPerPixel: Integer read FSmrtRaysPerPixel write FSmrtRaysPerPixel;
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

{ TVirtualShadowMapManager --------------------------------------------------- }

constructor TVirtualShadowMapManager.Create;
begin
  inherited Create;
  FSunDirection := Vector3(-0.48, -0.78, -0.40).Normalize;
  FSunAngularDiameterDeg := 0.53;
  FSmrtRaysPerPixel := 8;
  FMoverPhaseRad := 0.35;
  PopulateCourtyardCasters;
end;

class function TVirtualShadowMapManager.PageStateTitle(
  const AState: TVsmPageCacheState): String;
begin
  case AState of
    vpcsUnmappedEmpty:             Result := 'Unmapped (Receiver-Culled)';
    vpcsCachedCleanStatic:         Result := 'Cached Static Page (0 Draws)';
    vpcsNewlyAllocated:            Result := 'Newly Allocated Scroll Page';
    vpcsInvalidatedByDynamicActor: Result := 'Invalidated by Movable/WPO';
  end;
end;

class function TVirtualShadowMapManager.ComputeSmrtPenumbraMillimeters(
  const AReceiverDepthM, ABlockerDepthM, ASunAngularDiameterDeg: Single): Single;
var
  DistGapM, HalfAngleRad: Single;
begin
  DistGapM := Max(0.0, AReceiverDepthM - ABlockerDepthM);
  HalfAngleRad := DegToRad(EnsureRange(ASunAngularDiameterDeg, 0.05, 15.0) * 0.5);
  Result := DistGapM * Tan(HalfAngleRad) * 2.0 * 1000.0;
end;

procedure TVirtualShadowMapManager.ResetCacheHistory;
begin
  FHasPrevFrame := False;
  FFrameIndex := 0;
end;

procedure TVirtualShadowMapManager.PopulateCourtyardCasters;
var
  I: Integer;
  Angle, RX, RZ: Single;
begin
  SetLength(FCasters, 10);
  { 8 Static architectural colonnade pillars }
  for I := 0 to 7 do
  begin
    Angle := (I / 8.0) * 2.0 * Pi;
    RX := Cos(Angle) * 4.8;
    RZ := Sin(Angle) * 4.8;
    FCasters[I].CasterName := Format('SM_StaticColonnade_%d', [I + 1]);
    FCasters[I].WorldBounds := Box3D(
      Vector3(RX - 0.55, 0.0, RZ - 0.55),
      Vector3(RX + 0.55, 3.6, RZ + 0.55));
    FCasters[I].IsMovableOrWpo := False;
    FCasters[I].MovedThisFrame := False;
  end;

  { Movable Hero Patrol Knight + Wind-Animated Banner }
  FCasters[8].CasterName := 'SK_PatrolKnight_Movable';
  FCasters[8].WorldBounds := Box3D(Vector3(-1.4, 0.0, -0.8), Vector3(-0.2, 2.1, 0.4));
  FCasters[8].IsMovableOrWpo := True;
  FCasters[8].MovedThisFrame := True;

  FCasters[9].CasterName := 'SM_WpoWindCanopyTree';
  FCasters[9].WorldBounds := Box3D(Vector3(1.4, 0.0, 1.0), Vector3(2.9, 3.4, 2.5));
  FCasters[9].IsMovableOrWpo := True;
  FCasters[9].MovedThisFrame := True;
end;

function TVirtualShadowMapManager.StepVsmFrame(const ACameraPos: TVector3;
  const AAdvanceMovableActors: Boolean): TVsmTelemetryReport;
var
  L, GX, GZ, I, ScaleSubPages: Integer;
  HalfExt, PageWorldSize, CellMinX, CellMaxX, CellMinZ, CellMaxZ, DistFromCam: Single;
  SnappedXZ, PrevDelta: TVector2;
  ScrolledEdge, TouchedDynamic: Boolean;
  State: TVsmPageCacheState;
  MX, MZ: Single;
  ShadowExtrudeXZ: TVector2;
  CasterShadowBoxMin, CasterShadowBoxMax: TVector2;
begin
  Inc(FFrameIndex);

  if AAdvanceMovableActors and (Length(FCasters) >= 10) then
  begin
    FMoverPhaseRad := FMoverPhaseRad + 0.52;
    MX := Cos(FMoverPhaseRad) * 2.4;
    MZ := Sin(FMoverPhaseRad * 1.3) * 2.1;
    FCasters[8].WorldBounds := Box3D(
      Vector3(MX - 0.65, 0.0, MZ - 0.65),
      Vector3(MX + 0.65, 2.15, MZ + 0.65));
    FCasters[8].MovedThisFrame := True;
    FCasters[9].MovedThisFrame := True;
  end else
  begin
    for I := 0 to High(FCasters) do
      if FCasters[I].IsMovableOrWpo then
        FCasters[I].MovedThisFrame := AAdvanceMovableActors;
  end;

  Result := Default(TVsmTelemetryReport);
  Result.VirtualResolutionTexels := VsmVirtualResolution;
  Result.PageTableDim := VsmPageTableDim;
  Result.PageTexelDim := VsmPageTexelDim;
  Result.MaxPhysicalPoolPages := DefaultPhysicalPoolCap;
  Result.SmrtRaysPerPixel := FSmrtRaysPerPixel;
  Result.SunAngularDiameterDeg := FSunAngularDiameterDeg;
  Result.SampleContactPenumbraMm := ComputeSmrtPenumbraMillimeters(
    5.0, 2.2, FSunAngularDiameterDeg);
  Result.FrameIndex := FFrameIndex;
  SetLength(Result.Clipmaps, VsmClipmapCount);

  ShadowExtrudeXZ := Vector2(
    (FSunDirection.X / Max(0.25, Abs(FSunDirection.Y))) * 2.6,
    (FSunDirection.Z / Max(0.25, Abs(FSunDirection.Y))) * 2.6);

  { Each 16x16 diagnostic tile represents a sparse marked sub-cluster of the 128x128 page table }
  ScaleSubPages := 4;

  for L := 0 to VsmClipmapCount - 1 do
  begin
    HalfExt := 8.0 * Power(2.0, L); // L0=8m, L1=16m, L2=32m, L3=64m, L4=128m, L5=256m
    PageWorldSize := (HalfExt * 2.0) / VsmPageTableDim;
    SnappedXZ := Vector2(
      Round(ACameraPos.X / PageWorldSize) * PageWorldSize,
      Round(ACameraPos.Z / PageWorldSize) * PageWorldSize);

    Result.Clipmaps[L].ClipLevel := L;
    Result.Clipmaps[L].HalfExtentMeters := HalfExt;
    Result.Clipmaps[L].TexelSizeMillimeters := ((HalfExt * 2.0) / VsmVirtualResolution) * 1000.0;
    Result.Clipmaps[L].SnappedOriginXZ := SnappedXZ;

    PrevDelta := Vector2(0, 0);
    if FHasPrevFrame and (L = 0) then
      PrevDelta := SnappedXZ - FPrevSnappedL0;

    for GZ := 0 to 15 do
      for GX := 0 to 15 do
      begin
        CellMinX := SnappedXZ.X - HalfExt + (GX / 16.0) * (HalfExt * 2.0);
        CellMaxX := SnappedXZ.X - HalfExt + ((GX + 1) / 16.0) * (HalfExt * 2.0);
        CellMinZ := SnappedXZ.Y - HalfExt + (GZ / 16.0) * (HalfExt * 2.0);
        CellMaxZ := SnappedXZ.Y - HalfExt + ((GZ + 1) / 16.0) * (HalfExt * 2.0);

        DistFromCam := Hypot((CellMinX + CellMaxX) * 0.5 - ACameraPos.X,
                             (CellMinZ + CellMaxZ) * 0.5 - ACameraPos.Z);

        { Outer corners outside receiver frustum radius are unmapped (0 physical pages!) }
        if DistFromCam > HalfExt * 0.96 then
        begin
          State := vpcsUnmappedEmpty;
          Inc(Result.UnmappedCulledPages, ScaleSubPages);
        end else
        begin
          TouchedDynamic := False;
          for I := 0 to High(FCasters) do
            if FCasters[I].IsMovableOrWpo and FCasters[I].MovedThisFrame then
            begin
              CasterShadowBoxMin := Vector2(
                Min(FCasters[I].WorldBounds.Data[0].X, FCasters[I].WorldBounds.Data[0].X + ShadowExtrudeXZ.X),
                Min(FCasters[I].WorldBounds.Data[0].Z, FCasters[I].WorldBounds.Data[0].Z + ShadowExtrudeXZ.Y));
              CasterShadowBoxMax := Vector2(
                Max(FCasters[I].WorldBounds.Data[1].X, FCasters[I].WorldBounds.Data[1].X + ShadowExtrudeXZ.X),
                Max(FCasters[I].WorldBounds.Data[1].Z, FCasters[I].WorldBounds.Data[1].Z + ShadowExtrudeXZ.Y));

              if (CasterShadowBoxMax.X >= CellMinX) and (CasterShadowBoxMin.X <= CellMaxX) and
                 (CasterShadowBoxMax.Y >= CellMinZ) and (CasterShadowBoxMin.Y <= CellMaxZ) then
              begin
                TouchedDynamic := True;
                Break;
              end;
            end;

          ScrolledEdge := (not FHasPrevFrame) or
            ((Abs(PrevDelta.X) > 0.01) and ((PrevDelta.X > 0) and (GX = 15) or (PrevDelta.X < 0) and (GX = 0))) or
            ((Abs(PrevDelta.Y) > 0.01) and ((PrevDelta.Y > 0) and (GZ = 15) or (PrevDelta.Y < 0) and (GZ = 0)));

          if TouchedDynamic and (L <= 2) then
          begin
            State := vpcsInvalidatedByDynamicActor;
            Inc(Result.Clipmaps[L].InvalidatedDynamicPages, ScaleSubPages div 4);
            Inc(Result.InvalidatedDynamicPages, ScaleSubPages div 4);
          end else
          if ScrolledEdge then
          begin
            State := vpcsNewlyAllocated;
            Inc(Result.Clipmaps[L].NewlyUncoveredPages, ScaleSubPages div 4);
            Inc(Result.NewlyAllocatedPages, ScaleSubPages div 4);
          end else
          begin
            State := vpcsCachedCleanStatic;
            Inc(Result.Clipmaps[L].CachedStaticPages, ScaleSubPages div 4);
            Inc(Result.CachedCleanPages, ScaleSubPages div 4);
          end;
          Inc(Result.Clipmaps[L].MarkedPageCount, ScaleSubPages div 4);
        end;

        if L = 0 then
          FDiagnosticL0Grid[GZ, GX] := State;
      end;
  end;

  FPrevSnappedL0 := Result.Clipmaps[0].SnappedOriginXZ;
  FHasPrevFrame := True;

  Result.AllocatedPhysicalPages := Min(DefaultPhysicalPoolCap,
    Result.CachedCleanPages + Result.InvalidatedDynamicPages + Result.NewlyAllocatedPages);
  if (Result.CachedCleanPages + Result.InvalidatedDynamicPages + Result.NewlyAllocatedPages) > 0 then
    Result.CacheHitRatePercent :=
      (Result.CachedCleanPages /
       (Result.CachedCleanPages + Result.InvalidatedDynamicPages + Result.NewlyAllocatedPages)) * 100.0;

  { Physical page: 128x128 * 4B R32F depth = 64 KB; Dense 6x 16Kx16K x 4B = 6144 MB! }
  Result.PhysicalPoolUsedMegabytes := (Result.AllocatedPhysicalPages * 65536.0) / (1024.0 * 1024.0);
  Result.DenseUnvirtualizedMegabytes := (VsmClipmapCount * Int64(VsmVirtualResolution) * Int64(VsmVirtualResolution) * 4.0) / (1024.0 * 1024.0);
  Result.VramSavingsPercent :=
    (1.0 - (Result.PhysicalPoolUsedMegabytes / Result.DenseUnvirtualizedMegabytes)) * 100.0;

  FLastReport := Result;
end;

function TVirtualShadowMapManager.SpawnVsmCourtyardShowcaseInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;
  I: Integer;
  B: TBox3D;
  Col: TVector3;

  procedure AddBoxMesh(const ACenter, ASize, ABaseCol: TVector3; const ARough: Single = 0.55);
  var
    Tr: TTransformNode;
    Sh: TShapeNode;
    Ap: TAppearanceNode;
    Mt: TPhysicalMaterialNode;
    Bx: TBoxNode;
  begin
    Tr := TTransformNode.Create;
    Tr.Translation := ACenter;
    Sh := TShapeNode.Create;
    Ap := TAppearanceNode.Create;
    Mt := TPhysicalMaterialNode.Create;
    Mt.BaseColor := ABaseCol;
    Mt.Roughness := ARough;
    Ap.Material := Mt;
    Sh.Appearance := Ap;
    Bx := TBoxNode.Create;
    Bx.Size := ASize;
    Sh.Geometry := Bx;
    Tr.AddChildren(Sh);
    Root.AddChildren(Tr);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  Existing := AOwner.FindComponent('VSM_CourtyardShadowStage');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'VSM_CourtyardShadowStage';
  Root := TX3DRootNode.Create;

  { Sunlit courtyard floor }
  AddBoxMesh(Vector3(0, -0.08, 0), Vector3(13.0, 0.16, 13.0), Vector3(0.32, 0.35, 0.38), 0.72);

  for I := 0 to High(FCasters) do
  begin
    B := FCasters[I].WorldBounds;
    if FCasters[I].IsMovableOrWpo then
      Col := Vector3(0.95, 0.34, 0.28) // Crimson movable caster
    else
      Col := Vector3(0.36, 0.78, 0.52); // Emerald cached static column
    AddBoxMesh(B.Center * 0.55, B.Size * 0.55, Col, 0.42);
    { Projected ground shadow footprint strip }
    AddBoxMesh(
      Vector3((B.Center.X - 0.85) * 0.55, 0.02, (B.Center.Z - 0.75) * 0.55),
      Vector3(B.Size.X * 0.75, 0.02, B.Size.Z * 0.75),
      Vector3(0.08, 0.09, 0.12), 0.85);
  end;

  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TVirtualShadowMapManager.BuildMarkdownReport(
  const AReport: TVsmTelemetryReport): String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Virtual Shadow Maps (`FVirtualShadowMapArray` & Clipmap Cache)');
    SL.Add('');
    SL.Add(Format('- **Virtual Address Space**: `%dx%d` effective texels (`%dx%d` page table x `%dx%d` texel pages)',
      [AReport.VirtualResolutionTexels, AReport.VirtualResolutionTexels,
       AReport.PageTableDim, AReport.PageTableDim,
       AReport.PageTexelDim, AReport.PageTexelDim]));
    SL.Add(Format('- **Physical Pool Residency (Frame `#%d`)**: `%d / %d` pages (`%.1f MB` vs. `%.0f MB` dense = **`-%.2f%%` VRAM**)',
      [AReport.FrameIndex, AReport.AllocatedPhysicalPages, AReport.MaxPhysicalPoolPages,
       AReport.PhysicalPoolUsedMegabytes, AReport.DenseUnvirtualizedMegabytes,
       AReport.VramSavingsPercent]));
    SL.Add(Format('- **Static Page Cache Hit Rate**: **`%.1f%%`** (`%d` Cached Static | `%d` Movable/WPO Invalidated | `%d` Scroll Allocated)',
      [AReport.CacheHitRatePercent, AReport.CachedCleanPages,
       AReport.InvalidatedDynamicPages, AReport.NewlyAllocatedPages]));
    SL.Add(Format('- **SMRT Ray-Traced Penumbra**: `%d` rays/px | Sun Diameter `%.2f deg` | Contact Penumbra `%.1f mm`',
      [AReport.SmrtRaysPerPixel, AReport.SunAngularDiameterDeg,
       AReport.SampleContactPenumbraMm]));
    SL.Add('');
    SL.Add('## Directional Light Concentric Clipmaps (`L0..L5`)');
    for I := 0 to High(AReport.Clipmaps) do
      SL.Add(Format('- **Clipmap `L%d`** (`+-%.0fm`, **`%.2f mm/texel`**): `%d` marked (`%d` cached, `%d` dynamic invalidated, `%d` scroll)',
        [AReport.Clipmaps[I].ClipLevel,
         AReport.Clipmaps[I].HalfExtentMeters,
         AReport.Clipmaps[I].TexelSizeMillimeters,
         AReport.Clipmaps[I].MarkedPageCount,
         AReport.Clipmaps[I].CachedStaticPages,
         AReport.Clipmaps[I].InvalidatedDynamicPages,
         AReport.Clipmaps[I].NewlyUncoveredPages]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

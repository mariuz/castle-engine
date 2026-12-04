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

{ Unified Content Browser Custom Asset Registry, Procedural RGBA Thumbnail
  Synthesizer, Double-Click Non-Modal Studio Tab Router & Visual Dependency
  Reference Viewer (Unreal Engine 5.5 @code(FAssetRegistryModule),
  @code(FAssetTypeActions), @code(SAssetThumbnail), and
  @code(EdGraph_ReferenceViewer) parity, Phase 409).

  Provides:
  @unorderedList(
    @item(@bold(12 Native Custom Asset Types): @code(.castle-bp), @code(.castle-mi),
      @code(.castle-mpc), @code(.castle-bt), @code(.castle-abp), @code(.castle-pcg),
      @code(.castle-niagara), @code(.castle-phat), @code(.castle-ikrtg),
      @code(.castle-umg), @code(.castle-transform), and @code(.gltf) with official
      UE 5.5 class accent colors and target non-modal @code(StudioId) routing.)
    @item(@bold(Procedural RGBA Thumbnail Renderer): Synthesizes domain-specific
      64x64 / 96x96 @link(TRGBAlphaImage) thumbnails (lit PBR sphere, swirling
      Niagara plasma, Blueprint node pins, Behavior Tree hierarchy, PCG point
      cloud, etc.) with UE5's 4px bottom class color strip.)
    @item(@bold(Double-Click Studio Tab Router): Maps any Content Browser file path
      or @code(castle-data:/) URL to its owning Studio tab in
      @link(TDockableWorkspaceManager).)
    @item(@bold(Centered Bidirectional Reference Viewer): Computes depth-limited
      upstream Referencers @code([-Depth..-1]) and downstream Dependencies
      @code([+1..+Depth]), Hard vs. Soft reference edges, transitive Size-Map byte
      rollups, and Delete-Safety impact counts.)
  ) }
unit ToolAssetReferenceViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleColors, CastleImages, CastleUtils,
  ToolDockableWorkspace;

type
  { Native Unreal Engine 5.5 / Castle Game Engine custom project asset kinds. }
  TCgeCustomAssetKind = (
    cakBlueprint,
    cakMaterialInstance,
    cakMaterialParamCollection,
    cakBehaviorTree,
    cakAnimBlueprint,
    cakPcgGraph,
    cakNiagaraSystem,
    cakPhysicsAsset,
    cakIkRetargeter,
    cakUmgWidget,
    cakLevelDesign,
    cakGltfMeshOrTex
  );

  { Hard package load dependency vs. soft URL string reference. }
  TAssetReferenceStrength = (
    arsHardReference,
    arsSoftReference
  );

  { Metadata descriptor for a registered custom asset type. }
  TCgeAssetTypeDescriptor = record
    Kind: TCgeCustomAssetKind;
    PrimaryExtension: String;
    ClassDisplayName: String;
    ShortBadge: String;
    TargetStudioId: String;
    AccentRgb: TVector3Byte;
  end;

  { Single asset node inside the Asset Registry & Reference Viewer graph. }
  TAssetRegistryItem = record
    AssetId: String;           // e.g. 'Actors/BP_HeroKnight.castle-bp'
    DisplayName: String;       // e.g. 'BP_HeroKnight'
    Kind: TCgeCustomAssetKind;
    TargetStudioId: String;
    AccentRgb: TVector3Byte;
    ExclusiveBytes: Int64;
    InclusiveDependencyBytes: Int64;
    DirectDependencies: array of String;
    DependencyStrengths: array of TAssetReferenceStrength;
    DirectReferencers: array of String;
  end;
  TAssetRegistryItemArray = array of TAssetRegistryItem;

  { Positioned node inside the centered 3-band Reference Viewer layout. }
  TReferenceViewerNodeView = record
    AssetId: String;
    DisplayName: String;
    Kind: TCgeCustomAssetKind;
    TargetStudioId: String;
    AccentRgb: TVector3Byte;
    HopOffset: Integer;        // < 0 = Referencer (left), 0 = Center Focus, > 0 = Dependency (right)
    RowIndexInColumn: Integer;
    BoxLeft, BoxTop, BoxWidth, BoxHeight: Integer;
    ExclusiveBytes: Int64;
    InclusiveBytes: Int64;
  end;
  TReferenceViewerNodeViewArray = array of TReferenceViewerNodeView;

  { Directed wire connecting Referencer -> Referenced asset in the Reference Viewer. }
  TReferenceViewerEdgeView = record
    FromAssetId: String;
    ToAssetId: String;
    FromNodeIndex: Integer;
    ToNodeIndex: Integer;
    Strength: TAssetReferenceStrength;
  end;
  TReferenceViewerEdgeViewArray = array of TReferenceViewerEdgeView;

  { Result of evaluating the centered Reference Viewer around FocusAssetId. }
  TReferenceViewerSnapshot = record
    FocusAssetId: String;
    FocusDisplayName: String;
    FocusKind: TCgeCustomAssetKind;
    FocusStudioId: String;
    SearchDepthLimit: Integer;
    TotalRegisteredAssets: Integer;
    DirectReferencerCount: Integer;
    TransitiveReferencerCount: Integer;
    DirectDependencyCount: Integer;
    TransitiveDependencyCount: Integer;
    FocusExclusiveBytes: Int64;
    FocusInclusiveBytes: Int64;
    SafeToDelete: Boolean;
    Nodes: TReferenceViewerNodeViewArray;
    Edges: TReferenceViewerEdgeViewArray;
  end;

  { Telemetry returned when double-clicking an asset in the Content Browser. }
  TAssetDoubleClickRouteResult = record
    Handled: Boolean;
    AssetPath: String;
    AssetKind: TCgeCustomAssetKind;
    ClassDisplayName: String;
    TargetStudioId: String;
    OpenedWorkspaceTabIndex: Integer;
  end;

  { Stateful Asset Registry & Reference Viewer model. }
  TAssetReferenceRegistry = class
  private
    FItems: TAssetRegistryItemArray;
    procedure RebuildReverseReferencersAndSizeRollup;
    function ComputeInclusiveBytesVisited(const AIdx: Integer;
      var Visited: array of Boolean): Int64;
  public
    constructor Create;

    class function GetDescriptor(const AKind: TCgeCustomAssetKind): TCgeAssetTypeDescriptor; static;
    class function ClassifyFileExtension(const AFileNameOrUrl: String;
      out OutKind: TCgeCustomAssetKind): Boolean; static;
    class function RouteAssetFileToStudioId(const AFileNameOrUrl: String;
      out OutStudioId: String; out OutKind: TCgeCustomAssetKind): Boolean; static;
    class function RouteAssetDoubleClick(const AFileNameOrUrl: String;
      const AWorkspace: TDockableWorkspaceManager;
      out OutRoute: TAssetDoubleClickRouteResult): Boolean; static;

    { Render a procedural 64x64 or 96x96 RGBA Content Browser thumbnail with
      domain-specific preview graphics and UE5's 4px bottom class color strip. }
    class function RenderProceduralAssetThumbnail(const AKind: TCgeCustomAssetKind;
      const AWidth: Integer = 64; const AHeight: Integer = 64): TRGBAlphaImage; static;

    procedure Clear;
    function RegisterAsset(const AAssetId: String; const AExclusiveBytes: Int64): Integer;
    procedure AddReference(const AFromAssetId, AToAssetId: String;
      const AStrength: TAssetReferenceStrength = arsHardReference);
    function FindAssetIndex(const AAssetId: String): Integer;

    { Populate a realistic 12-asset Unreal/CGE showcase project graph covering all
      12 custom asset classes. }
    procedure PopulateShowcaseProject;

    { Scan real custom asset files (.castle-bp, .castle-mi, .castle-mpc, .castle-bt,
      .castle-abp, .castle-pcg, .castle-niagara, .castle-transform, .gltf, .png)
      inside ADataDirPath on disk and extract castle-data:/ references. }
    procedure ScanDirectoryOnDisk(const ADataDirPath: String);

    { Build a centered Reference Viewer graph around AFocusAssetId up to ADepthLimit hops. }
    function BuildReferenceViewerSnapshot(const AFocusAssetId: String;
      const ADepthLimit: Integer = 2;
      const ACanvasWidth: Integer = 540;
      const ACanvasHeight: Integer = 560): TReferenceViewerSnapshot;

    class function BuildMarkdownReport(const ASnap: TReferenceViewerSnapshot;
      const ARegistry: TAssetReferenceRegistry;
      const ALastRoute: TAssetDoubleClickRouteResult): String; static;

    property Items: TAssetRegistryItemArray read FItems;
  end;

implementation

const
  Descriptors: array[TCgeCustomAssetKind] of TCgeAssetTypeDescriptor = (
    (Kind: cakBlueprint;               PrimaryExtension: '.castle-bp';
     ClassDisplayName: 'Blueprint Class';             ShortBadge: 'BP';
     TargetStudioId: 'blueprint_editor';              AccentRgb: (X: 38;  Y: 112; Z: 228)),
    (Kind: cakMaterialInstance;        PrimaryExtension: '.castle-mi';
     ClassDisplayName: 'Material Instance';           ShortBadge: 'MI';
     TargetStudioId: 'material_instance';             AccentRgb: (X: 36;  Y: 188; Z: 98)),
    (Kind: cakMaterialParamCollection; PrimaryExtension: '.castle-mpc';
     ClassDisplayName: 'Material Param Collection';   ShortBadge: 'MPC';
     TargetStudioId: 'material_instance';             AccentRgb: (X: 28;  Y: 176; Z: 176)),
    (Kind: cakBehaviorTree;            PrimaryExtension: '.castle-bt';
     ClassDisplayName: 'Behavior Tree';               ShortBadge: 'BT';
     TargetStudioId: 'behavior_tree';                 AccentRgb: (X: 146; Y: 78;  Z: 228)),
    (Kind: cakAnimBlueprint;           PrimaryExtension: '.castle-abp';
     ClassDisplayName: 'Animation Blueprint';         ShortBadge: 'ABP';
     TargetStudioId: 'anim_blueprint';                AccentRgb: (X: 236; Y: 126; Z: 38)),
    (Kind: cakPcgGraph;                PrimaryExtension: '.castle-pcg';
     ClassDisplayName: 'PCG Procedural Graph';        ShortBadge: 'PCG';
     TargetStudioId: 'pcg_graph';                     AccentRgb: (X: 102; Y: 192; Z: 54)),
    (Kind: cakNiagaraSystem;           PrimaryExtension: '.castle-niagara';
     ClassDisplayName: 'Niagara VFX System';          ShortBadge: 'NS';
     TargetStudioId: 'gpu_niagara_renderer';          AccentRgb: (X: 32;  Y: 186; Z: 236)),
    (Kind: cakPhysicsAsset;            PrimaryExtension: '.castle-phat';
     ClassDisplayName: 'Physics Asset (PhAT)';        ShortBadge: 'PHAT';
     TargetStudioId: 'physics_asset_phat';            AccentRgb: (X: 224; Y: 168; Z: 38)),
    (Kind: cakIkRetargeter;            PrimaryExtension: '.castle-ikrtg';
     ClassDisplayName: 'IK Retargeter';               ShortBadge: 'IKR';
     TargetStudioId: 'ik_retargeter';                 AccentRgb: (X: 218; Y: 74;  Z: 158)),
    (Kind: cakUmgWidget;               PrimaryExtension: '.castle-umg';
     ClassDisplayName: 'UMG Widget Blueprint';        ShortBadge: 'WBP';
     TargetStudioId: 'umg_widget_anim';               AccentRgb: (X: 82;  Y: 126; Z: 244)),
    (Kind: cakLevelDesign;             PrimaryExtension: '.castle-transform';
     ClassDisplayName: 'World Level / Prefab';        ShortBadge: 'LVL';
     TargetStudioId: 'level_instance_ofpa';           AccentRgb: (X: 242; Y: 138; Z: 32)),
    (Kind: cakGltfMeshOrTex;           PrimaryExtension: '.gltf';
     ClassDisplayName: 'Static / Skeletal Mesh';      ShortBadge: 'MESH';
     TargetStudioId: 'static_skeletal_mesh_editor';   AccentRgb: (X: 126; Y: 148; Z: 174))
  );

{ TAssetReferenceRegistry ---------------------------------------------------- }

constructor TAssetReferenceRegistry.Create;
begin
  inherited Create;
  FItems := nil;
end;

class function TAssetReferenceRegistry.GetDescriptor(
  const AKind: TCgeCustomAssetKind): TCgeAssetTypeDescriptor;
begin
  Result := Descriptors[AKind];
end;

class function TAssetReferenceRegistry.ClassifyFileExtension(
  const AFileNameOrUrl: String; out OutKind: TCgeCustomAssetKind): Boolean;
var
  Ext: String;
begin
  Result := True;
  Ext := LowerCase(ExtractFileExt(AFileNameOrUrl));
  if Ext = '.castle-bp' then OutKind := cakBlueprint
  else if Ext = '.castle-mi' then OutKind := cakMaterialInstance
  else if Ext = '.castle-mpc' then OutKind := cakMaterialParamCollection
  else if Ext = '.castle-bt' then OutKind := cakBehaviorTree
  else if Ext = '.castle-abp' then OutKind := cakAnimBlueprint
  else if Ext = '.castle-pcg' then OutKind := cakPcgGraph
  else if Ext = '.castle-niagara' then OutKind := cakNiagaraSystem
  else if Ext = '.castle-phat' then OutKind := cakPhysicsAsset
  else if Ext = '.castle-ikrtg' then OutKind := cakIkRetargeter
  else if Ext = '.castle-umg' then OutKind := cakUmgWidget
  else if (Ext = '.castle-transform') or (Ext = '.castle-user-interface') then
    OutKind := cakLevelDesign
  else if (Ext = '.gltf') or (Ext = '.glb') or (Ext = '.png') or (Ext = '.x3d') then
    OutKind := cakGltfMeshOrTex
  else
  begin
    OutKind := cakGltfMeshOrTex;
    Result := False;
  end;
end;

class function TAssetReferenceRegistry.RouteAssetFileToStudioId(
  const AFileNameOrUrl: String; out OutStudioId: String;
  out OutKind: TCgeCustomAssetKind): Boolean;
var
  Ext: String;
begin
  Ext := LowerCase(ExtractFileExt(AFileNameOrUrl));
  { Only custom UE5 sub-editor extensions override default .castle-transform / .gltf open }
  if (Ext = '.castle-bp') or (Ext = '.castle-mi') or (Ext = '.castle-mpc') or
     (Ext = '.castle-bt') or (Ext = '.castle-abp') or (Ext = '.castle-pcg') or
     (Ext = '.castle-niagara') or (Ext = '.castle-phat') or
     (Ext = '.castle-ikrtg') or (Ext = '.castle-umg') then
  begin
    ClassifyFileExtension(AFileNameOrUrl, OutKind);
    OutStudioId := Descriptors[OutKind].TargetStudioId;
    Exit(True);
  end;
  OutStudioId := '';
  OutKind := cakLevelDesign;
  Result := False;
end;

class function TAssetReferenceRegistry.RouteAssetDoubleClick(
  const AFileNameOrUrl: String; const AWorkspace: TDockableWorkspaceManager;
  out OutRoute: TAssetDoubleClickRouteResult): Boolean;
var
  Desc: TCgeAssetTypeDescriptor;
  WS: TDockableWorkspaceManager;
begin
  OutRoute := Default(TAssetDoubleClickRouteResult);
  OutRoute.AssetPath := AFileNameOrUrl;
  OutRoute.OpenedWorkspaceTabIndex := -1;

  if not ClassifyFileExtension(AFileNameOrUrl, OutRoute.AssetKind) then
    Exit(False);

  Desc := Descriptors[OutRoute.AssetKind];
  OutRoute.ClassDisplayName := Desc.ClassDisplayName;
  OutRoute.TargetStudioId := Desc.TargetStudioId;

  if AWorkspace <> nil then
    WS := AWorkspace
  else
    WS := TDockableWorkspaceManager.SharedWorkspace;

  if WS <> nil then
    OutRoute.OpenedWorkspaceTabIndex := WS.OpenOrFocusTab(Desc.TargetStudioId);

  OutRoute.Handled := True;
  Result := True;
end;

class function TAssetReferenceRegistry.RenderProceduralAssetThumbnail(
  const AKind: TCgeCustomAssetKind; const AWidth, AHeight: Integer): TRGBAlphaImage;
var
  W, H, X, Y, CX, CY, R, I: Integer;
  Desc: TCgeAssetTypeDescriptor;
  Px: PVector4Byte;
  DX, DY, Dist, NormR, Spec, Swirl, Angle: Single;
  Vignette: Byte;

  procedure BlendPixel(const AX, AY: Integer; const RCol, GCol, BCol: Byte;
    const Alpha01: Single);
  var
    P: PVector4Byte;
    A: Single;
  begin
    if (AX < 0) or (AX >= W) or (AY < 4) or (AY >= H) then Exit;
    A := EnsureRange(Alpha01, 0.0, 1.0);
    P := Result.PixelPtr(AX, AY);
    P^.X := Round(Lerp(A, P^.X, RCol));
    P^.Y := Round(Lerp(A, P^.Y, GCol));
    P^.Z := Round(Lerp(A, P^.Z, BCol));
    P^.W := 255;
  end;

  procedure FillBox(const X0, Y0, X1, Y1: Integer; const Col: TVector3Byte;
    const Alpha01: Single = 1.0);
  var
    BX, BY: Integer;
  begin
    for BY := Max(4, Y0) to Min(H - 1, Y1) do
      for BX := Max(0, X0) to Min(W - 1, X1) do
        BlendPixel(BX, BY, Col.X, Col.Y, Col.Z, Alpha01);
  end;

  procedure DrawLine(const X0, Y0, X1, Y1: Integer; const Col: TVector3Byte);
  var
    Steps, S: Integer;
    T: Single;
  begin
    Steps := Max(1, Max(Abs(X1 - X0), Abs(Y1 - Y0)));
    for S := 0 to Steps do
    begin
      T := S / Steps;
      BlendPixel(Round(Lerp(T, X0, X1)), Round(Lerp(T, Y0, Y1)),
        Col.X, Col.Y, Col.Z, 0.92);
    end;
  end;

begin
  W := Max(24, AWidth);
  H := Max(24, AHeight);
  Desc := Descriptors[AKind];
  Result := TRGBAlphaImage.Create(W, H);

  CX := W div 2;
  CY := (H + 4) div 2;
  R := Min(W, H - 8) div 3;

  { 1. Dark Slate checkerboard-vignette background + 4px bottom UE5 class bar }
  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      Px := Result.PixelPtr(X, Y);
      if Y < 4 then
      begin
        { Note: CastleImages Y=0 is bottom row! UE5 bottom accent strip! }
        Px^ := Vector4Byte(Desc.AccentRgb.X, Desc.AccentRgb.Y, Desc.AccentRgb.Z, 255);
      end else
      begin
        DX := (X - CX) / Max(1.0, W * 0.5);
        DY := (Y - CY) / Max(1.0, H * 0.5);
        Vignette := Byte(EnsureRange(Round(36 - 14 * (DX * DX + DY * DY)), 16, 42));
        if (((X div 8) + (Y div 8)) and 1) = 0 then
          Inc(Vignette, 4);
        Px^ := Vector4Byte(Vignette, Vignette + 2, Vignette + 5, 255);
      end;
    end;

  { 2. Domain-specific procedural preview icon }
  case AKind of
    cakMaterialInstance, cakGltfMeshOrTex:
      begin
        { Shaded 3D PBR sphere with Blinn-Phong specular glint }
        for Y := CY - R - 2 to CY + R + 2 do
          for X := CX - R - 2 to CX + R + 2 do
          begin
            DX := (X - CX) / Max(1.0, R);
            DY := (Y - CY) / Max(1.0, R);
            NormR := DX * DX + DY * DY;
            if NormR <= 1.0 then
            begin
              Dist := Sqrt(Max(0.0, 1.0 - NormR));
              Spec := Power(Max(0.0, (-0.42 * DX + 0.48 * DY + 0.77 * Dist)), 18.0);
              BlendPixel(X, Y,
                Byte(EnsureRange(Round(Desc.AccentRgb.X * (0.25 + 0.75 * Dist) + 220 * Spec), 0, 255)),
                Byte(EnsureRange(Round(Desc.AccentRgb.Y * (0.25 + 0.75 * Dist) + 220 * Spec), 0, 255)),
                Byte(EnsureRange(Round(Desc.AccentRgb.Z * (0.25 + 0.75 * Dist) + 230 * Spec), 0, 255)),
                1.0);
            end;
          end;
      end;

    cakNiagaraSystem:
      begin
        { Swirling cyan/white plasma vortex spiral }
        for Y := 6 to H - 4 do
          for X := 2 to W - 3 do
          begin
            DX := (X - CX) / Max(1.0, R * 1.25);
            DY := (Y - CY) / Max(1.0, R * 1.25);
            Dist := Sqrt(DX * DX + DY * DY);
            if Dist < 1.25 then
            begin
              Angle := ArcTan2(DY, DX);
              Swirl := 0.5 + 0.5 * Sin(Angle * 3.0 - Dist * 7.5);
              Spec := Exp(-Dist * 2.1) * (0.35 + 0.65 * Swirl);
              BlendPixel(X, Y,
                Byte(EnsureRange(Round(60 + 195 * Spec), 0, 255)),
                Byte(EnsureRange(Round(195 + 60 * Spec), 0, 255)),
                255, Spec);
            end;
          end;
      end;

    cakBlueprint:
      begin
        { Two Blueprint EventGraph node cards + white Exec wire }
        FillBox(8, CY + 2, 26, CY + 16, Vector3Byte(186, 48, 48));
        FillBox(W - 28, CY - 14, W - 8, CY + 2, Desc.AccentRgb);
        DrawLine(26, CY + 9, W - 28, CY - 6, Vector3Byte(245, 248, 255));
      end;

    cakBehaviorTree:
      begin
        { Root composite -> 2 child task nodes }
        FillBox(CX - 10, H - 18, CX + 10, H - 8, Desc.AccentRgb);
        FillBox(8, 12, 26, 22, Vector3Byte(62, 168, 98));
        FillBox(W - 26, 12, W - 8, 22, Vector3Byte(218, 146, 44));
        DrawLine(CX, H - 18, 17, 22, Vector3Byte(210, 195, 245));
        DrawLine(CX, H - 18, W - 17, 22, Vector3Byte(210, 195, 245));
      end;

    cakPcgGraph:
      begin
        { Deterministic Poisson scatter dots }
        for I := 0 to 18 do
          FillBox(
            8 + ((I * 19 + 7) mod Max(8, W - 18)),
            10 + ((I * 29 + 5) mod Max(8, H - 20)),
            11 + ((I * 19 + 7) mod Max(8, W - 18)),
            13 + ((I * 29 + 5) mod Max(8, H - 20)),
            Desc.AccentRgb);
      end;

    cakMaterialParamCollection:
      begin
        { 2x2 global MPC color swatches }
        FillBox(10, CY + 2, CX - 2, H - 10, Vector3Byte(56, 168, 245));
        FillBox(CX + 2, CY + 2, W - 10, H - 10, Vector3Byte(242, 196, 68));
        FillBox(10, 10, CX - 2, CY - 2, Vector3Byte(74, 214, 132));
        FillBox(CX + 2, 10, W - 10, CY - 2, Vector3Byte(236, 92, 128));
      end;
  else
    begin
      { Stylized articulated rig / frame badge }
      DrawLine(CX, H - 12, CX, 16, Desc.AccentRgb);
      DrawLine(CX - 14, CY + 4, CX + 14, CY + 4, Desc.AccentRgb);
      DrawLine(CX, 22, CX - 10, 10, Vector3Byte(235, 240, 248));
      DrawLine(CX, 22, CX + 10, 10, Vector3Byte(235, 240, 248));
      FillBox(CX - 5, H - 16, CX + 5, H - 8, Vector3Byte(245, 245, 250));
    end;
  end;
end;

procedure TAssetReferenceRegistry.Clear;
begin
  FItems := nil;
end;

function TAssetReferenceRegistry.FindAssetIndex(const AAssetId: String): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FItems) do
    if SameText(FItems[I].AssetId, AAssetId) then
      Exit(I);
  Result := -1;
end;

function TAssetReferenceRegistry.RegisterAsset(const AAssetId: String;
  const AExclusiveBytes: Int64): Integer;
var
  Kind: TCgeCustomAssetKind;
  Desc: TCgeAssetTypeDescriptor;
  BaseName: String;
begin
  Result := FindAssetIndex(AAssetId);
  if Result >= 0 then
  begin
    FItems[Result].ExclusiveBytes := Max(128, AExclusiveBytes);
    Exit;
  end;

  ClassifyFileExtension(AAssetId, Kind);
  Desc := Descriptors[Kind];
  BaseName := ChangeFileExt(ExtractFileName(StringReplace(AAssetId, '/', PathDelim, [rfReplaceAll])), '');

  Result := Length(FItems);
  SetLength(FItems, Result + 1);
  FItems[Result] := Default(TAssetRegistryItem);
  FItems[Result].AssetId := AAssetId;
  FItems[Result].DisplayName := BaseName;
  FItems[Result].Kind := Kind;
  FItems[Result].TargetStudioId := Desc.TargetStudioId;
  FItems[Result].AccentRgb := Desc.AccentRgb;
  FItems[Result].ExclusiveBytes := Max(128, AExclusiveBytes);
  FItems[Result].InclusiveDependencyBytes := FItems[Result].ExclusiveBytes;
end;

procedure TAssetReferenceRegistry.AddReference(
  const AFromAssetId, AToAssetId: String;
  const AStrength: TAssetReferenceStrength);
var
  SrcIdx, DstIdx, I, N: Integer;
begin
  if SameText(AFromAssetId, AToAssetId) then Exit;
  SrcIdx := FindAssetIndex(AFromAssetId);
  DstIdx := FindAssetIndex(AToAssetId);
  if (SrcIdx < 0) or (DstIdx < 0) then Exit;

  for I := 0 to High(FItems[SrcIdx].DirectDependencies) do
    if SameText(FItems[SrcIdx].DirectDependencies[I], FItems[DstIdx].AssetId) then
      Exit;

  N := Length(FItems[SrcIdx].DirectDependencies);
  SetLength(FItems[SrcIdx].DirectDependencies, N + 1);
  SetLength(FItems[SrcIdx].DependencyStrengths, N + 1);
  FItems[SrcIdx].DirectDependencies[N] := FItems[DstIdx].AssetId;
  FItems[SrcIdx].DependencyStrengths[N] := AStrength;

  RebuildReverseReferencersAndSizeRollup;
end;

function TAssetReferenceRegistry.ComputeInclusiveBytesVisited(
  const AIdx: Integer; var Visited: array of Boolean): Int64;
var
  I, DepIdx: Integer;
begin
  if (AIdx < 0) or (AIdx > High(FItems)) or Visited[AIdx] then
    Exit(0);
  Visited[AIdx] := True;
  Result := FItems[AIdx].ExclusiveBytes;
  for I := 0 to High(FItems[AIdx].DirectDependencies) do
  begin
    DepIdx := FindAssetIndex(FItems[AIdx].DirectDependencies[I]);
    if DepIdx >= 0 then
      Inc(Result, ComputeInclusiveBytesVisited(DepIdx, Visited));
  end;
end;

procedure TAssetReferenceRegistry.RebuildReverseReferencersAndSizeRollup;
var
  I, J, DepIdx, RLen: Integer;
  Vis: array of Boolean;
begin
  for I := 0 to High(FItems) do
    FItems[I].DirectReferencers := nil;

  for I := 0 to High(FItems) do
    for J := 0 to High(FItems[I].DirectDependencies) do
    begin
      DepIdx := FindAssetIndex(FItems[I].DirectDependencies[J]);
      if DepIdx >= 0 then
      begin
        RLen := Length(FItems[DepIdx].DirectReferencers);
        SetLength(FItems[DepIdx].DirectReferencers, RLen + 1);
        FItems[DepIdx].DirectReferencers[RLen] := FItems[I].AssetId;
      end;
    end;

  SetLength(Vis, Length(FItems));
  for I := 0 to High(FItems) do
  begin
    for J := 0 to High(Vis) do Vis[J] := False;
    FItems[I].InclusiveDependencyBytes := ComputeInclusiveBytesVisited(I, Vis);
  end;
end;

procedure TAssetReferenceRegistry.PopulateShowcaseProject;
begin
  Clear;
  RegisterAsset('Maps/LVL_CitadelCourtyard.castle-transform', 98304);
  RegisterAsset('Blueprints/BP_HeroKnight.castle-bp', 49152);
  RegisterAsset('AI/BT_KnightTactics.castle-bt', 24576);
  RegisterAsset('Animation/ABP_KnightLocomotion.castle-abp', 40960);
  RegisterAsset('Animation/IKRTG_Humanoid.castle-ikrtg', 28672);
  RegisterAsset('Physics/PHAT_KnightRagdoll.castle-phat', 32768);
  RegisterAsset('Materials/MI_KnightArmorWet.castle-mi', 18432);
  RegisterAsset('Materials/MPC_WeatherGlobal.castle-mpc', 8192);
  RegisterAsset('VFX/NS_ArcaneSlash.castle-niagara', 36864);
  RegisterAsset('PCG/PCG_CourtyardFoliage.castle-pcg', 30720);
  RegisterAsset('UI/WBP_BossHealthHud.castle-umg', 22528);
  RegisterAsset('Meshes/SK_KnightRig.gltf', 262144);

  { Level references Hero BP, PCG Foliage, and Boss HUD }
  AddReference('Maps/LVL_CitadelCourtyard.castle-transform', 'Blueprints/BP_HeroKnight.castle-bp', arsHardReference);
  AddReference('Maps/LVL_CitadelCourtyard.castle-transform', 'PCG/PCG_CourtyardFoliage.castle-pcg', arsHardReference);
  AddReference('Maps/LVL_CitadelCourtyard.castle-transform', 'UI/WBP_BossHealthHud.castle-umg', arsSoftReference);

  { Hero Knight Blueprint references AnimBP, BehaviorTree, MaterialInstance, Niagara & Mesh }
  AddReference('Blueprints/BP_HeroKnight.castle-bp', 'Animation/ABP_KnightLocomotion.castle-abp', arsHardReference);
  AddReference('Blueprints/BP_HeroKnight.castle-bp', 'AI/BT_KnightTactics.castle-bt', arsHardReference);
  AddReference('Blueprints/BP_HeroKnight.castle-bp', 'Materials/MI_KnightArmorWet.castle-mi', arsHardReference);
  AddReference('Blueprints/BP_HeroKnight.castle-bp', 'VFX/NS_ArcaneSlash.castle-niagara', arsSoftReference);
  AddReference('Blueprints/BP_HeroKnight.castle-bp', 'Meshes/SK_KnightRig.gltf', arsHardReference);

  { Downstream dependencies }
  AddReference('Animation/ABP_KnightLocomotion.castle-abp', 'Animation/IKRTG_Humanoid.castle-ikrtg', arsHardReference);
  AddReference('Animation/ABP_KnightLocomotion.castle-abp', 'Meshes/SK_KnightRig.gltf', arsHardReference);
  AddReference('Meshes/SK_KnightRig.gltf', 'Physics/PHAT_KnightRagdoll.castle-phat', arsHardReference);
  AddReference('Materials/MI_KnightArmorWet.castle-mi', 'Materials/MPC_WeatherGlobal.castle-mpc', arsHardReference);
  AddReference('PCG/PCG_CourtyardFoliage.castle-pcg', 'Materials/MPC_WeatherGlobal.castle-mpc', arsSoftReference);
  AddReference('VFX/NS_ArcaneSlash.castle-niagara', 'Materials/MPC_WeatherGlobal.castle-mpc', arsSoftReference);
end;

procedure TAssetReferenceRegistry.ScanDirectoryOnDisk(const ADataDirPath: String);

  procedure CollectFilesRec(const ADir, ARelPrefix: String; const AFiles: TStringList);
  var
    SR: TSearchRec;
    RelName: String;
    DummyKind: TCgeCustomAssetKind;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(ADir) + '*', faAnyFile, SR) = 0 then
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then Continue;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if ARelPrefix = '' then RelName := SR.Name else RelName := ARelPrefix + '/' + SR.Name;
          CollectFilesRec(IncludeTrailingPathDelimiter(ADir) + SR.Name, RelName, AFiles);
        end else
        begin
          if ClassifyFileExtension(SR.Name, DummyKind) then
          begin
            if ARelPrefix = '' then RelName := SR.Name else RelName := ARelPrefix + '/' + SR.Name;
            AFiles.AddObject(RelName, TObject(PtrInt(Max(128, SR.Size))));
          end;
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;

var
  Found: TStringList;
  FileText: TStringList;
  I, J: Integer;
  FullPath, BodyLower, TargetRel: String;
begin
  Clear;
  if not DirectoryExists(ADataDirPath) then Exit;

  Found := TStringList.Create;
  FileText := TStringList.Create;
  try
    Found.Sort;
    CollectFilesRec(ADataDirPath, '', Found);
    for I := 0 to Found.Count - 1 do
      RegisterAsset(Found[I], PtrInt(Found.Objects[I]));

    for I := 0 to Found.Count - 1 do
    begin
      FullPath := IncludeTrailingPathDelimiter(ADataDirPath) +
        StringReplace(Found[I], '/', PathDelim, [rfReplaceAll]);
      if not FileExists(FullPath) then Continue;
      FileText.LoadFromFile(FullPath);
      BodyLower := LowerCase(FileText.Text);

      for J := 0 to Found.Count - 1 do
        if I <> J then
        begin
          TargetRel := LowerCase(Found[J]);
          if (Pos('castle-data:/' + TargetRel, BodyLower) > 0) or
             (Pos('"' + TargetRel + '"', BodyLower) > 0) then
          begin
            if Pos('soft:', BodyLower) > 0 then
              AddReference(Found[I], Found[J], arsSoftReference)
            else
              AddReference(Found[I], Found[J], arsHardReference);
          end;
        end;
    end;
  finally
    FreeAndNil(FileText);
    FreeAndNil(Found);
  end;
end;

function TAssetReferenceRegistry.BuildReferenceViewerSnapshot(
  const AFocusAssetId: String; const ADepthLimit, ACanvasWidth, ACanvasHeight: Integer): TReferenceViewerSnapshot;
var
  FocusIdx, DepthLim, I, J, CurIdx, Hop, ColCount, ColX, CardW, CardH, TotalColumns: Integer;
  HopMap: array of Integer;
  Changed: Boolean;
  ColCounts, ColCursor: array[-4..4] of Integer;
  NV: TReferenceViewerNodeView;
  EV: TReferenceViewerEdgeView;
  FromViewIdx, ToViewIdx, MinHop, MaxHop, SpanCols: Integer;
begin
  Result := Default(TReferenceViewerSnapshot);
  if Length(FItems) = 0 then Exit;

  FocusIdx := FindAssetIndex(AFocusAssetId);
  if FocusIdx < 0 then
    FocusIdx := 0;

  DepthLim := EnsureRange(ADepthLimit, 1, 4);
  Result.FocusAssetId := FItems[FocusIdx].AssetId;
  Result.FocusDisplayName := FItems[FocusIdx].DisplayName;
  Result.FocusKind := FItems[FocusIdx].Kind;
  Result.FocusStudioId := FItems[FocusIdx].TargetStudioId;
  Result.SearchDepthLimit := DepthLim;
  Result.TotalRegisteredAssets := Length(FItems);
  Result.DirectReferencerCount := Length(FItems[FocusIdx].DirectReferencers);
  Result.DirectDependencyCount := Length(FItems[FocusIdx].DirectDependencies);
  Result.FocusExclusiveBytes := FItems[FocusIdx].ExclusiveBytes;
  Result.FocusInclusiveBytes := FItems[FocusIdx].InclusiveDependencyBytes;
  Result.SafeToDelete := Result.DirectReferencerCount = 0;

  { HopMap: 999 = unvisited, 0 = Focus, -1..-DepthLim = Referencers, +1..+DepthLim = Dependencies }
  SetLength(HopMap, Length(FItems));
  for I := 0 to High(HopMap) do HopMap[I] := 999;
  HopMap[FocusIdx] := 0;

  { Upstream BFS (-1 .. -DepthLim) }
  for Hop := -1 downto -DepthLim do
  begin
    Changed := False;
    for CurIdx := 0 to High(FItems) do
      if HopMap[CurIdx] = Hop + 1 then
        for J := 0 to High(FItems[CurIdx].DirectReferencers) do
        begin
          I := FindAssetIndex(FItems[CurIdx].DirectReferencers[J]);
          if (I >= 0) and (HopMap[I] = 999) then
          begin
            HopMap[I] := Hop;
            Inc(Result.TransitiveReferencerCount);
            Changed := True;
          end;
        end;
    if not Changed then Break;
  end;

  { Downstream BFS (+1 .. +DepthLim) }
  for Hop := 1 to DepthLim do
  begin
    Changed := False;
    for CurIdx := 0 to High(FItems) do
      if HopMap[CurIdx] = Hop - 1 then
        for J := 0 to High(FItems[CurIdx].DirectDependencies) do
        begin
          I := FindAssetIndex(FItems[CurIdx].DirectDependencies[J]);
          if (I >= 0) and (HopMap[I] = 999) then
          begin
            HopMap[I] := Hop;
            Inc(Result.TransitiveDependencyCount);
            Changed := True;
          end;
        end;
    if not Changed then Break;
  end;

  for Hop := -4 to 4 do
  begin
    ColCounts[Hop] := 0;
    ColCursor[Hop] := 0;
  end;
  MinHop := 0;
  MaxHop := 0;
  for I := 0 to High(HopMap) do
    if (HopMap[I] >= -4) and (HopMap[I] <= 4) then
    begin
      Inc(ColCounts[HopMap[I]]);
      MinHop := Min(MinHop, HopMap[I]);
      MaxHop := Max(MaxHop, HopMap[I]);
    end;

  TotalColumns := Max(1, MaxHop - MinHop + 1);
  SpanCols := Max(3, TotalColumns);
  CardW := EnsureRange((Max(360, ACanvasWidth) - 36) div SpanCols - 16, 112, 158);
  CardH := 52;

  for Hop := MinHop to MaxHop do
    for I := 0 to High(FItems) do
      if HopMap[I] = Hop then
      begin
        ColCount := ColCounts[Hop];
        if TotalColumns = 1 then
          ColX := (ACanvasWidth - CardW) div 2
        else
          ColX := 16 + Round(((Hop - MinHop) / Max(1, TotalColumns - 1)) *
            (Max(360, ACanvasWidth) - CardW - 32));

        NV := Default(TReferenceViewerNodeView);
        NV.AssetId := FItems[I].AssetId;
        NV.DisplayName := FItems[I].DisplayName;
        NV.Kind := FItems[I].Kind;
        NV.TargetStudioId := FItems[I].TargetStudioId;
        NV.AccentRgb := FItems[I].AccentRgb;
        NV.HopOffset := Hop;
        NV.RowIndexInColumn := ColCursor[Hop];
        NV.BoxLeft := ColX;
        NV.BoxTop := Max(62, (Max(320, ACanvasHeight) div 2) +
          Round((ColCursor[Hop] - (ColCount - 1) * 0.5) * (CardH + 16)) - (CardH div 2));
        NV.BoxWidth := CardW;
        NV.BoxHeight := CardH;
        NV.ExclusiveBytes := FItems[I].ExclusiveBytes;
        NV.InclusiveBytes := FItems[I].InclusiveDependencyBytes;
        Inc(ColCursor[Hop]);

        J := Length(Result.Nodes);
        SetLength(Result.Nodes, J + 1);
        Result.Nodes[J] := NV;
      end;

  { Collect visible directed edges }
  for FromViewIdx := 0 to High(Result.Nodes) do
  begin
    CurIdx := FindAssetIndex(Result.Nodes[FromViewIdx].AssetId);
    if CurIdx < 0 then Continue;
    for J := 0 to High(FItems[CurIdx].DirectDependencies) do
      for ToViewIdx := 0 to High(Result.Nodes) do
        if SameText(Result.Nodes[ToViewIdx].AssetId, FItems[CurIdx].DirectDependencies[J]) then
        begin
          EV := Default(TReferenceViewerEdgeView);
          EV.FromAssetId := Result.Nodes[FromViewIdx].AssetId;
          EV.ToAssetId := Result.Nodes[ToViewIdx].AssetId;
          EV.FromNodeIndex := FromViewIdx;
          EV.ToNodeIndex := ToViewIdx;
          EV.Strength := FItems[CurIdx].DependencyStrengths[J];
          I := Length(Result.Edges);
          SetLength(Result.Edges, I + 1);
          Result.Edges[I] := EV;
        end;
  end;
end;

class function TAssetReferenceRegistry.BuildMarkdownReport(
  const ASnap: TReferenceViewerSnapshot;
  const ARegistry: TAssetReferenceRegistry;
  const ALastRoute: TAssetDoubleClickRouteResult): String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Content Browser Custom Asset Thumbnails, Tab Router & Reference Viewer');
    SL.Add('');
    SL.Add(Format('- **Focused Center Asset**: `%s` (`%s` -> Studio `%s`)',
      [ASnap.FocusAssetId, GetDescriptor(ASnap.FocusKind).ClassDisplayName, ASnap.FocusStudioId]));
    SL.Add(Format('- **Upstream Referencers**: `%d` direct / `%d` transitive (Search Depth `%d`)',
      [ASnap.DirectReferencerCount, ASnap.TransitiveReferencerCount, ASnap.SearchDepthLimit]));
    SL.Add(Format('- **Downstream Dependencies**: `%d` direct / `%d` transitive',
      [ASnap.DirectDependencyCount, ASnap.TransitiveDependencyCount]));
    SL.Add(Format('- **Size-Map Memory Rollup**: Exclusive `%.1f KB` | Inclusive Tree **`%.1f KB`**',
      [ASnap.FocusExclusiveBytes / 1024.0, ASnap.FocusInclusiveBytes / 1024.0]));
    SL.Add(Format('- **Delete Safety Audit**: %s',
      [IfThen(ASnap.SafeToDelete,
        '`SAFE TO DELETE` (0 upstream referencers)',
        Format('`BLOCKED / REFERENCED` (%d direct, %d total upstream referencers would break!)',
          [ASnap.DirectReferencerCount, ASnap.TransitiveReferencerCount]))]));
    if ALastRoute.Handled then
      SL.Add(Format('- **Last Double-Click Route**: `%s` -> `%s` (Tab `#%d`)',
        [ALastRoute.AssetPath, ALastRoute.TargetStudioId, ALastRoute.OpenedWorkspaceTabIndex]));
    SL.Add('');
    SL.Add('## Visible Reference Viewer Nodes');
    for I := 0 to High(ASnap.Nodes) do
      SL.Add(Format('- `[Hop %s]` **%s** (`%s`, `%.1f KB` incl.) -> `%s`',
        [IfThen(ASnap.Nodes[I].HopOffset > 0,
           '+' + IntToStr(ASnap.Nodes[I].HopOffset),
           IntToStr(ASnap.Nodes[I].HopOffset)),
         ASnap.Nodes[I].DisplayName,
         GetDescriptor(ASnap.Nodes[I].Kind).ShortBadge,
         ASnap.Nodes[I].InclusiveBytes / 1024.0,
         ASnap.Nodes[I].TargetStudioId]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

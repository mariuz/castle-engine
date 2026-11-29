{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Unreal Engine 5.5-style Embedded 3D Sub-Editor Viewport & FAdvancedPreviewScene
  Rig (SEditorViewport / FPreviewScene / FAdvancedPreviewScene Parity) building
  and driving live hardware-accelerated TCastleViewport preview worlds inside
  asset studios (Material Instance, Mesh Editor, AnimBP, IK Retargeter, PhAT,
  and Blueprint SCS) with 5 procedural X3D preview meshes, 5 SEditorViewport
  shading modes, L+Drag 3-point environment rotation, 10x10m reference floor
  grid, F-key bounding-sphere camera framing, turntable playback, and live
  Material Instance / Mesh Socket / V-HACD Hull 3D overlays (Phase 402 — Horizon 14). }
unit ToolSubEditorViewport;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, fpjson, jsonparser,
  CastleUtils, CastleClassUtils, CastleVectors, CastleColors, CastleBoxes,
  CastleTransform, CastleViewport, CastleCameras, CastleScene, CastleSceneCore,
  CastleRenderOptions, X3DNodes,
  CastleMaterialInstance, CastleMeshEditor, ToolStudioHub;

type
  { UE5 SEditorViewport bottom-right preview mesh selector shapes. }
  TSubEditorPreviewMeshShape = (
    sepmShaderSphere,
    sepmChamferCube,
    sepmPlanarQuad,
    sepmCylinderColumn,
    sepmMannequinRig
  );

  { UE5 SEditorViewport top-left view mode pill states. }
  TSubEditorViewMode = (
    sevmLitPbr,
    sevmUnlitBaseColor,
    sevmWireframeOnly,
    sevmLitWireframe,
    sevmClayMatcap
  );

  { Target asset studio profile hosted by an embedded 3D viewport. }
  TSubEditorHostProfile = (
    sehpMaterialLookDev,
    sehpStaticSkeletalMesh,
    sehpPersonaAnimRig,
    sehpPhysicsAssetPhat,
    sehpBlueprintScsAssembly
  );

  TSubEditorPreviewSceneRig = class
  private
    class var FSharedRig: TSubEditorPreviewSceneRig;
  private
    FHostProfile: TSubEditorHostProfile;
    FPreviewShape: TSubEditorPreviewMeshShape;
    FViewMode: TSubEditorViewMode;

    { FAdvancedPreviewScene lighting & floor settings }
    FEnvironmentYawDeg: Single;
    FKeyLightElevationDeg: Single;
    FKeyLightIntensity: Single;
    FSkyFillIntensity: Single;
    FShowFloorGrid: Boolean;
    FShowHullWireframes: Boolean;
    FShowSocketGizmos: Boolean;

    { Spherical orbit camera & turntable }
    FOrbitAzimuthDeg: Single;
    FOrbitElevationDeg: Single;
    FOrbitDistanceMeters: Single;
    FOrbitPivot: TVector3;
    FFovDeg: Single;
    FTurntableEnabled: Boolean;
    FTurntableSpeedDegPerSec: Single;
    FTurntableAngleDeg: Single;

    { Active PBR surface state }
    FBaseColorRGB: TVector3;
    FMetallic: Single;
    FRoughness: Single;
    FEmissiveRGB: TVector3;
    FBoundAssetSummary: String;

    { Live attached CGE viewport & scene nodes (not owned by Rig; owned by Viewport Owner) }
    FAttachedViewport: TCastleViewport;
    FAttachedOwner: TComponent;
    FKeySunLight: TCastleDirectionalLight;
    FSkyRimLight: TCastleDirectionalLight;
    FBouncePointLight: TCastlePointLight;
    FFloorGridScene: TCastleScene;
    FPreviewRootTransform: TCastleTransform;
    FPreviewAssetScene: TCastleScene;
    FOverlayHullScene: TCastleScene;
    FOverlaySocketScene: TCastleScene;

    FLastVertexCount: Integer;
    FLastTriangleCount: Integer;
    FLastOverlayHullCount: Integer;
    FLastOverlaySocketCount: Integer;

    procedure BuildFloorGridX3D(const AScene: TCastleScene);
    procedure BuildPreviewMeshX3D(const AScene: TCastleScene);
    procedure ApplyViewModeAndMaterialToScene;
    procedure SyncEnvironmentLights;
    procedure SyncOrbitCamera;
  public
    class function SharedRig: TSubEditorPreviewSceneRig; static;
    class destructor DestroyShared;

    constructor Create;
    procedure ResetToDefaultLookDev;

    { Attach & populate a real TCastleViewport (usable in TCastleControl or headless tests) }
    procedure AttachToViewport(const AViewport: TCastleViewport; const AOwner: TComponent);
    procedure DetachViewport;

    { Host profile & preview controls }
    procedure ApplyHostProfile(const AProfile: TSubEditorHostProfile);
    procedure SetPreviewShape(const AShape: TSubEditorPreviewMeshShape);
    procedure SetViewMode(const AMode: TSubEditorViewMode);
    procedure SetShowFloorGrid(const AShow: Boolean);

    { UE5 L + Mouse Drag environment light rig rotation }
    procedure RotateEnvironmentRig(const ADeltaYawDeg: Single);
    procedure SetLightingIntensities(const AKeyIntensity, ASkyFillIntensity: Single);

    { Orbit / Dolly / F-Key Focus Selected / Turntable }
    procedure OrbitCamera(const ADeltaAzimuthDeg, ADeltaElevationDeg: Single);
    procedure DollyCamera(const ADistanceMultiplier: Single);
    function FocusCameraOnPreviewBounds: Single;
    procedure StepTurntable(const ASecondsPassed: Single);

    { Live Asset Studio Binders }
    procedure SetSurfacePbr(const ABaseColor: TVector3;
      const AMetallic, ARoughness: Single; const AEmissive: TVector3);
    procedure BindMaterialInstance(const AMi: TCastleMaterialInstance;
      const AMpc: TCastleMaterialParameterCollection = nil);
    procedure BindMeshEditorAsset(const AMesh: TCastleMeshEditorAsset);

    { Serialization & Diagnostics }
    function ExportConfigJson: String;
    function ImportConfigJson(const AJsonStr: String): Boolean;
    function ViewportSummaryBadge: String;
    function GenerateMarkdownReport: String;

    property HostProfile: TSubEditorHostProfile read FHostProfile;
    property PreviewShape: TSubEditorPreviewMeshShape read FPreviewShape;
    property ViewMode: TSubEditorViewMode read FViewMode;
    property EnvironmentYawDeg: Single read FEnvironmentYawDeg;
    property KeyLightElevationDeg: Single read FKeyLightElevationDeg;
    property KeyLightIntensity: Single read FKeyLightIntensity;
    property SkyFillIntensity: Single read FSkyFillIntensity;
    property ShowFloorGrid: Boolean read FShowFloorGrid;
    property ShowHullWireframes: Boolean read FShowHullWireframes write FShowHullWireframes;
    property ShowSocketGizmos: Boolean read FShowSocketGizmos write FShowSocketGizmos;

    property OrbitAzimuthDeg: Single read FOrbitAzimuthDeg;
    property OrbitElevationDeg: Single read FOrbitElevationDeg;
    property OrbitDistanceMeters: Single read FOrbitDistanceMeters;
    property OrbitPivot: TVector3 read FOrbitPivot;
    property FovDeg: Single read FFovDeg;
    property TurntableEnabled: Boolean read FTurntableEnabled write FTurntableEnabled;
    property TurntableSpeedDegPerSec: Single
      read FTurntableSpeedDegPerSec write FTurntableSpeedDegPerSec;
    property TurntableAngleDeg: Single read FTurntableAngleDeg;

    property BaseColorRGB: TVector3 read FBaseColorRGB;
    property Metallic: Single read FMetallic;
    property Roughness: Single read FRoughness;
    property EmissiveRGB: TVector3 read FEmissiveRGB;
    property BoundAssetSummary: String read FBoundAssetSummary;

    property AttachedViewport: TCastleViewport read FAttachedViewport;
    property KeySunLight: TCastleDirectionalLight read FKeySunLight;
    property SkyRimLight: TCastleDirectionalLight read FSkyRimLight;
    property FloorGridScene: TCastleScene read FFloorGridScene;
    property PreviewRootTransform: TCastleTransform read FPreviewRootTransform;
    property PreviewAssetScene: TCastleScene read FPreviewAssetScene;
    property OverlayHullScene: TCastleScene read FOverlayHullScene;
    property OverlaySocketScene: TCastleScene read FOverlaySocketScene;

    property LastVertexCount: Integer read FLastVertexCount;
    property LastTriangleCount: Integer read FLastTriangleCount;
    property LastOverlayHullCount: Integer read FLastOverlayHullCount;
    property LastOverlaySocketCount: Integer read FLastOverlaySocketCount;
  end;

function PreviewShapeDisplayName(const AShape: TSubEditorPreviewMeshShape): String;
function SubEditorViewModeDisplayName(const AMode: TSubEditorViewMode): String;
function SubEditorHostProfileDisplayName(const AProfile: TSubEditorHostProfile): String;

implementation

function PreviewShapeDisplayName(const AShape: TSubEditorPreviewMeshShape): String;
begin
  case AShape of
    sepmShaderSphere:   Result := 'Shader Ball Sphere (UV Geodesic)';
    sepmChamferCube:    Result := 'Hard-Surface Cube (1.6m)';
    sepmPlanarQuad:     Result := 'Two-Sided Swatch Plane (2.2m)';
    sepmCylinderColumn: Result := 'Architectural Column Cylinder';
    sepmMannequinRig:   Result := 'Articulated Mannequin Rig (5-Part)';
  end;
end;

function SubEditorViewModeDisplayName(const AMode: TSubEditorViewMode): String;
begin
  case AMode of
    sevmLitPbr:         Result := 'Lit (Physical PBR + HDR Rig)';
    sevmUnlitBaseColor: Result := 'Unlit (Pure Albedo / Emissive)';
    sevmWireframeOnly:  Result := 'Wireframe (Topology Edges)';
    sevmLitWireframe:   Result := 'Lit + Wireframe Overlay';
    sevmClayMatcap:     Result := 'Detail Lighting / Clay Matcap';
  end;
end;

function SubEditorHostProfileDisplayName(const AProfile: TSubEditorHostProfile): String;
begin
  case AProfile of
    sehpMaterialLookDev:      Result := 'Material Instance & MPC Look-Dev Viewport';
    sehpStaticSkeletalMesh:   Result := 'Static / Skeletal Mesh Collision & Socket Viewport';
    sehpPersonaAnimRig:       Result := 'Persona AnimBP & IK Retargeter Viewport';
    sehpPhysicsAssetPhat:     Result := 'PhAT Ragdoll Bodies & Joint Cones Viewport';
    sehpBlueprintScsAssembly: Result := 'Blueprint SCS Subobject Assembly Viewport';
  end;
end;

function WrapDegrees360(const ADeg: Single): Single;
begin
  Result := FMod(ADeg, 360.0);
  if Result < 0.0 then
    Result := Result + 360.0;
end;

procedure AppendBoxGeometry(var Pts, Norms: array of TVector3;
  var IdxArr: array of Int32; var VOfs, IOfs: Integer;
  const BMin, BMax: TVector3);
const
  FaceNormals: array[0..5] of array[0..2] of Single = (
    ( 0,  0,  1), ( 0,  0, -1),
    ( 1,  0,  0), (-1,  0,  0),
    ( 0,  1,  0), ( 0, -1,  0)
  );
var
  Corners: array[0..5, 0..3] of TVector3;
  F, C: Integer;
  N: TVector3;
begin
  { +Z }
  Corners[0, 0] := Vector3(BMin.X, BMin.Y, BMax.Z);
  Corners[0, 1] := Vector3(BMax.X, BMin.Y, BMax.Z);
  Corners[0, 2] := Vector3(BMax.X, BMax.Y, BMax.Z);
  Corners[0, 3] := Vector3(BMin.X, BMax.Y, BMax.Z);
  { -Z }
  Corners[1, 0] := Vector3(BMax.X, BMin.Y, BMin.Z);
  Corners[1, 1] := Vector3(BMin.X, BMin.Y, BMin.Z);
  Corners[1, 2] := Vector3(BMin.X, BMax.Y, BMin.Z);
  Corners[1, 3] := Vector3(BMax.X, BMax.Y, BMin.Z);
  { +X }
  Corners[2, 0] := Vector3(BMax.X, BMin.Y, BMax.Z);
  Corners[2, 1] := Vector3(BMax.X, BMin.Y, BMin.Z);
  Corners[2, 2] := Vector3(BMax.X, BMax.Y, BMin.Z);
  Corners[2, 3] := Vector3(BMax.X, BMax.Y, BMax.Z);
  { -X }
  Corners[3, 0] := Vector3(BMin.X, BMin.Y, BMin.Z);
  Corners[3, 1] := Vector3(BMin.X, BMin.Y, BMax.Z);
  Corners[3, 2] := Vector3(BMin.X, BMax.Y, BMax.Z);
  Corners[3, 3] := Vector3(BMin.X, BMax.Y, BMin.Z);
  { +Y }
  Corners[4, 0] := Vector3(BMin.X, BMax.Y, BMax.Z);
  Corners[4, 1] := Vector3(BMax.X, BMax.Y, BMax.Z);
  Corners[4, 2] := Vector3(BMax.X, BMax.Y, BMin.Z);
  Corners[4, 3] := Vector3(BMin.X, BMax.Y, BMin.Z);
  { -Y }
  Corners[5, 0] := Vector3(BMin.X, BMin.Y, BMin.Z);
  Corners[5, 1] := Vector3(BMax.X, BMin.Y, BMin.Z);
  Corners[5, 2] := Vector3(BMax.X, BMin.Y, BMax.Z);
  Corners[5, 3] := Vector3(BMin.X, BMin.Y, BMax.Z);

  for F := 0 to 5 do
  begin
    N := Vector3(FaceNormals[F][0], FaceNormals[F][1], FaceNormals[F][2]);
    for C := 0 to 3 do
    begin
      Pts[VOfs + C] := Corners[F, C];
      Norms[VOfs + C] := N;
    end;
    IdxArr[IOfs + 0] := VOfs + 0;
    IdxArr[IOfs + 1] := VOfs + 1;
    IdxArr[IOfs + 2] := VOfs + 2;
    IdxArr[IOfs + 3] := VOfs + 0;
    IdxArr[IOfs + 4] := VOfs + 2;
    IdxArr[IOfs + 5] := VOfs + 3;
    Inc(VOfs, 4);
    Inc(IOfs, 6);
  end;
end;

{ TSubEditorPreviewSceneRig }

class function TSubEditorPreviewSceneRig.SharedRig: TSubEditorPreviewSceneRig;
begin
  if FSharedRig = nil then
    FSharedRig := TSubEditorPreviewSceneRig.Create;
  Result := FSharedRig;
end;

class destructor TSubEditorPreviewSceneRig.DestroyShared;
begin
  FreeAndNil(FSharedRig);
end;

constructor TSubEditorPreviewSceneRig.Create;
begin
  inherited Create;
  ResetToDefaultLookDev;
end;

procedure TSubEditorPreviewSceneRig.ResetToDefaultLookDev;
begin
  DetachViewport;
  FHostProfile := sehpMaterialLookDev;
  FPreviewShape := sepmShaderSphere;
  FViewMode := sevmLitPbr;

  FEnvironmentYawDeg := 38.0;
  FKeyLightElevationDeg := 42.0;
  FKeyLightIntensity := 2.6;
  FSkyFillIntensity := 0.85;
  FShowFloorGrid := True;
  FShowHullWireframes := True;
  FShowSocketGizmos := True;

  FOrbitAzimuthDeg := 32.0;
  FOrbitElevationDeg := 22.0;
  FOrbitDistanceMeters := 3.4;
  FOrbitPivot := Vector3(0.0, 1.0, 0.0);
  FFovDeg := 45.0;
  FTurntableEnabled := False;
  FTurntableSpeedDegPerSec := 36.0;
  FTurntableAngleDeg := 0.0;

  FBaseColorRGB := Vector3(0.22, 0.56, 0.92);
  FMetallic := 0.75;
  FRoughness := 0.22;
  FEmissiveRGB := Vector3(0.0, 0.0, 0.0);
  FBoundAssetSummary := 'Default PBR Cobalt Chrome Shader Ball';

  FLastVertexCount := 551;
  FLastTriangleCount := 1008;
  FLastOverlayHullCount := 0;
  FLastOverlaySocketCount := 0;
end;

procedure TSubEditorPreviewSceneRig.DetachViewport;
begin
  FAttachedViewport := nil;
  FAttachedOwner := nil;
  FKeySunLight := nil;
  FSkyRimLight := nil;
  FBouncePointLight := nil;
  FFloorGridScene := nil;
  FPreviewRootTransform := nil;
  FPreviewAssetScene := nil;
  FOverlayHullScene := nil;
  FOverlaySocketScene := nil;
end;

procedure TSubEditorPreviewSceneRig.AttachToViewport(
  const AViewport: TCastleViewport; const AOwner: TComponent);
begin
  DetachViewport;
  if (AViewport = nil) or (AOwner = nil) then
    Exit;

  FAttachedViewport := AViewport;
  FAttachedOwner := AOwner;
  FAttachedViewport.BackgroundColor := Vector4(0.09, 0.11, 0.15, 1.0);

  { 1. Primary Key Directional Light (L+Drag rotatable HDR sun) }
  FKeySunLight := TCastleDirectionalLight.Create(AOwner);
  FKeySunLight.Name := 'SubEditorKeySunLight';
  FKeySunLight.Color := Vector3(1.0, 0.97, 0.92);
  FAttachedViewport.Items.Add(FKeySunLight);

  { 2. Cool Sky Rim / Backlight }
  FSkyRimLight := TCastleDirectionalLight.Create(AOwner);
  FSkyRimLight.Name := 'SubEditorSkyRimLight';
  FSkyRimLight.Color := Vector3(0.56, 0.74, 1.0);
  FAttachedViewport.Items.Add(FSkyRimLight);

  { 3. Subtle Ground Bounce Fill PointLight }
  FBouncePointLight := TCastlePointLight.Create(AOwner);
  FBouncePointLight.Name := 'SubEditorBounceFillLight';
  FBouncePointLight.Color := Vector3(0.72, 0.78, 0.88);
  FBouncePointLight.Translation := Vector3(0.0, 0.35, 2.2);
  FBouncePointLight.Attenuation := Vector3(1.0, 0.08, 0.02);
  FAttachedViewport.Items.Add(FBouncePointLight);

  { 4. 10x10m 1m-stepped Reference Floor Grid }
  FFloorGridScene := TCastleScene.Create(AOwner);
  FFloorGridScene.Name := 'SubEditorFloorGrid';
  BuildFloorGridX3D(FFloorGridScene);
  FFloorGridScene.Exists := FShowFloorGrid;
  FAttachedViewport.Items.Add(FFloorGridScene);

  { 5. Preview Root Transform (turntable yaw pivot) + Asset Scene + Overlays }
  FPreviewRootTransform := TCastleTransform.Create(AOwner);
  FPreviewRootTransform.Name := 'SubEditorPreviewRoot';
  FAttachedViewport.Items.Add(FPreviewRootTransform);

  FPreviewAssetScene := TCastleScene.Create(AOwner);
  FPreviewAssetScene.Name := 'SubEditorPreviewAsset';
  FPreviewRootTransform.Add(FPreviewAssetScene);

  FOverlayHullScene := TCastleScene.Create(AOwner);
  FOverlayHullScene.Name := 'SubEditorConvexHullOverlay';
  FOverlayHullScene.Exists := False;
  FPreviewRootTransform.Add(FOverlayHullScene);

  FOverlaySocketScene := TCastleScene.Create(AOwner);
  FOverlaySocketScene.Name := 'SubEditorSocketGizmoOverlay';
  FOverlaySocketScene.Exists := False;
  FPreviewRootTransform.Add(FOverlaySocketScene);

  BuildPreviewMeshX3D(FPreviewAssetScene);
  SyncEnvironmentLights;
  FocusCameraOnPreviewBounds;
end;

procedure TSubEditorPreviewSceneRig.BuildFloorGridX3D(const AScene: TCastleScene);
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  LineSet: TLineSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  Pts, Cols: array of TVector3;
  VertCounts: array of Int32;
  StepIdx, SegIdx, TotalLines: Integer;
  CoordVal: Single;
  LineCol: TVector3;
begin
  if AScene = nil then Exit;
  TotalLines := 22; { -5..+5 along X and Z }
  SetLength(Pts, TotalLines * 2);
  SetLength(Cols, TotalLines * 2);
  SetLength(VertCounts, TotalLines);

  SegIdx := 0;
  for StepIdx := -5 to 5 do
  begin
    CoordVal := StepIdx * 1.0;
    { Line parallel to X at Z = CoordVal }
    Pts[SegIdx * 2 + 0] := Vector3(-5.0, 0.0, CoordVal);
    Pts[SegIdx * 2 + 1] := Vector3( 5.0, 0.0, CoordVal);
    if StepIdx = 0 then
      LineCol := Vector3(0.75, 0.24, 0.28) { X-Axis Crimson }
    else
      LineCol := Vector3(0.24, 0.29, 0.38);
    Cols[SegIdx * 2 + 0] := LineCol;
    Cols[SegIdx * 2 + 1] := LineCol;
    VertCounts[SegIdx] := 2;
    Inc(SegIdx);

    { Line parallel to Z at X = CoordVal }
    Pts[SegIdx * 2 + 0] := Vector3(CoordVal, 0.0, -5.0);
    Pts[SegIdx * 2 + 1] := Vector3(CoordVal, 0.0,  5.0);
    if StepIdx = 0 then
      LineCol := Vector3(0.24, 0.52, 0.88) { Z-Axis Cobalt }
    else
      LineCol := Vector3(0.24, 0.29, 0.38);
    Cols[SegIdx * 2 + 0] := LineCol;
    Cols[SegIdx * 2 + 1] := LineCol;
    VertCounts[SegIdx] := 2;
    Inc(SegIdx);
  end;

  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TUnlitMaterialNode.Create;
  Mat.EmissiveColor := Vector3(1.0, 1.0, 1.0);
  App.Material := Mat;
  Shape.Appearance := App;

  LineSet := TLineSetNode.Create;
  Coord := TCoordinateNode.Create;
  Coord.SetPoint(Pts);
  ColNode := TColorNode.Create;
  ColNode.SetColor(Cols);
  LineSet.Coord := Coord;
  LineSet.Color := ColNode;
  LineSet.SetVertexCount(VertCounts);
  Shape.Geometry := LineSet;
  Root.AddChildren(Shape);

  AScene.Load(Root, True);
end;

procedure TSubEditorPreviewSceneRig.BuildPreviewMeshX3D(const AScene: TCastleScene);
const
  SphereRings = 18;
  SphereSectors = 28;
  CylSectors = 24;
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  TriSet: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  Pts, Norms: array of TVector3;
  IdxArr: array of Int32;
  R, S, VOfs, IOfs, BaseTop, BaseBot, NextS: Integer;
  Phi, Theta, SinPhi, CosPhi, SinTheta, CosTheta, Radius: Single;
  NVec: TVector3;
begin
  if AScene = nil then Exit;

  case FPreviewShape of
    sepmShaderSphere:
      begin
        Radius := 1.0;
        SetLength(Pts, (SphereRings + 1) * (SphereSectors + 1));
        SetLength(Norms, Length(Pts));
        SetLength(IdxArr, SphereRings * SphereSectors * 6);
        VOfs := 0;
        for R := 0 to SphereRings do
        begin
          Phi := Pi * (R / SphereRings);
          SinPhi := Sin(Phi);
          CosPhi := Cos(Phi);
          for S := 0 to SphereSectors do
          begin
            Theta := 2.0 * Pi * (S / SphereSectors);
            SinTheta := Sin(Theta);
            CosTheta := Cos(Theta);
            NVec := Vector3(SinPhi * CosTheta, CosPhi, SinPhi * SinTheta);
            Norms[VOfs] := NVec;
            Pts[VOfs] := Vector3(NVec.X * Radius, 1.0 + NVec.Y * Radius, NVec.Z * Radius);
            Inc(VOfs);
          end;
        end;
        IOfs := 0;
        for R := 0 to SphereRings - 1 do
          for S := 0 to SphereSectors - 1 do
          begin
            VOfs := R * (SphereSectors + 1) + S;
            IdxArr[IOfs + 0] := VOfs;
            IdxArr[IOfs + 1] := VOfs + SphereSectors + 1;
            IdxArr[IOfs + 2] := VOfs + 1;
            IdxArr[IOfs + 3] := VOfs + 1;
            IdxArr[IOfs + 4] := VOfs + SphereSectors + 1;
            IdxArr[IOfs + 5] := VOfs + SphereSectors + 2;
            Inc(IOfs, 6);
          end;
      end;

    sepmChamferCube:
      begin
        SetLength(Pts, 24);
        SetLength(Norms, 24);
        SetLength(IdxArr, 36);
        VOfs := 0;
        IOfs := 0;
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-0.8, 0.0, -0.8), Vector3(0.8, 1.6, 0.8));
      end;

    sepmPlanarQuad:
      begin
        SetLength(Pts, 24);
        SetLength(Norms, 24);
        SetLength(IdxArr, 36);
        VOfs := 0;
        IOfs := 0;
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-1.1, 0.05, -0.04), Vector3(1.1, 2.25, 0.04));
      end;

    sepmCylinderColumn:
      begin
        Radius := 0.72;
        SetLength(Pts, CylSectors * 4 + 2);
        SetLength(Norms, Length(Pts));
        SetLength(IdxArr, CylSectors * 12);
        VOfs := 0;
        for S := 0 to CylSectors - 1 do
        begin
          Theta := 2.0 * Pi * (S / CylSectors);
          CosTheta := Cos(Theta);
          SinTheta := Sin(Theta);
          NVec := Vector3(CosTheta, 0.0, SinTheta);
          Pts[VOfs] := Vector3(CosTheta * Radius, 0.0, SinTheta * Radius);
          Norms[VOfs] := NVec;
          Inc(VOfs);
          Pts[VOfs] := Vector3(CosTheta * Radius, 2.0, SinTheta * Radius);
          Norms[VOfs] := NVec;
          Inc(VOfs);
        end;
        BaseBot := VOfs;
        Pts[VOfs] := Vector3(0.0, 0.0, 0.0);
        Norms[VOfs] := Vector3(0.0, -1.0, 0.0);
        Inc(VOfs);
        BaseTop := VOfs;
        Pts[VOfs] := Vector3(0.0, 2.0, 0.0);
        Norms[VOfs] := Vector3(0.0, 1.0, 0.0);
        Inc(VOfs);

        for S := 0 to CylSectors - 1 do
        begin
          Theta := 2.0 * Pi * (S / CylSectors);
          CosTheta := Cos(Theta);
          SinTheta := Sin(Theta);
          Pts[VOfs] := Vector3(CosTheta * Radius, 0.0, SinTheta * Radius);
          Norms[VOfs] := Vector3(0.0, -1.0, 0.0);
          Inc(VOfs);
          Pts[VOfs] := Vector3(CosTheta * Radius, 2.0, SinTheta * Radius);
          Norms[VOfs] := Vector3(0.0, 1.0, 0.0);
          Inc(VOfs);
        end;

        IOfs := 0;
        for S := 0 to CylSectors - 1 do
        begin
          NextS := (S + 1) mod CylSectors;
          { Side quad }
          IdxArr[IOfs + 0] := S * 2;
          IdxArr[IOfs + 1] := NextS * 2;
          IdxArr[IOfs + 2] := NextS * 2 + 1;
          IdxArr[IOfs + 3] := S * 2;
          IdxArr[IOfs + 4] := NextS * 2 + 1;
          IdxArr[IOfs + 5] := S * 2 + 1;
          Inc(IOfs, 6);
          { Bottom & Top caps }
          IdxArr[IOfs + 0] := BaseBot;
          IdxArr[IOfs + 1] := (CylSectors * 2 + 2) + NextS * 2;
          IdxArr[IOfs + 2] := (CylSectors * 2 + 2) + S * 2;
          IdxArr[IOfs + 3] := BaseTop;
          IdxArr[IOfs + 4] := (CylSectors * 2 + 2) + S * 2 + 1;
          IdxArr[IOfs + 5] := (CylSectors * 2 + 2) + NextS * 2 + 1;
          Inc(IOfs, 6);
        end;
      end;

    sepmMannequinRig:
      begin
        { 6 articulated humanoid limbs: LeftLeg, RightLeg, PelvisTorso, Head, LeftArm, RightArm }
        SetLength(Pts, 6 * 24);
        SetLength(Norms, 6 * 24);
        SetLength(IdxArr, 6 * 36);
        VOfs := 0;
        IOfs := 0;
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-0.24, 0.00, -0.10), Vector3(-0.06, 0.88, 0.10)); { Left Leg }
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3( 0.06, 0.00, -0.10), Vector3( 0.24, 0.88, 0.10)); { Right Leg }
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-0.26, 0.88, -0.14), Vector3( 0.26, 1.48, 0.14)); { Torso }
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-0.13, 1.52, -0.13), Vector3( 0.13, 1.80, 0.13)); { Head }
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3(-0.62, 1.30, -0.08), Vector3(-0.28, 1.44, 0.08)); { Left Arm A/T-Pose }
        AppendBoxGeometry(Pts, Norms, IdxArr, VOfs, IOfs,
          Vector3( 0.28, 1.30, -0.08), Vector3( 0.62, 1.44, 0.08)); { Right Arm A/T-Pose }
      end;
  end;

  FLastVertexCount := Length(Pts);
  FLastTriangleCount := Length(IdxArr) div 3;

  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Shape.Appearance := App;

  TriSet := TIndexedTriangleSetNode.Create;
  TriSet.Solid := False;
  Coord := TCoordinateNode.Create;
  Coord.SetPoint(Pts);
  NormNode := TNormalNode.Create;
  NormNode.SetVector(Norms);
  TriSet.Coord := Coord;
  TriSet.Normal := NormNode;
  TriSet.SetIndex(IdxArr);
  Shape.Geometry := TriSet;
  Root.AddChildren(Shape);

  AScene.Load(Root, True);
  ApplyViewModeAndMaterialToScene;
end;

procedure TSubEditorPreviewSceneRig.ApplyViewModeAndMaterialToScene;
var
  Shape: TShapeNode;
  PhysMat: TPhysicalMaterialNode;
  UnlitMat: TUnlitMaterialNode;
begin
  if (FPreviewAssetScene = nil) or (FPreviewAssetScene.RootNode = nil) then
    Exit;

  Shape := FPreviewAssetScene.RootNode.FindNode(TShapeNode, '', []) as TShapeNode;
  if (Shape = nil) or (Shape.Appearance = nil) then
    Exit;

  case FViewMode of
    sevmLitPbr:
      begin
        FPreviewAssetScene.RenderOptions.WireframeEffect := weNormal;
        FPreviewAssetScene.RenderOptions.Lighting := True;
        PhysMat := TPhysicalMaterialNode.Create;
        PhysMat.BaseColor := FBaseColorRGB;
        PhysMat.Metallic := EnsureRange(FMetallic, 0.0, 1.0);
        PhysMat.Roughness := EnsureRange(FRoughness, 0.04, 1.0);
        PhysMat.EmissiveColor := FEmissiveRGB;
        Shape.Appearance.Material := PhysMat;
      end;

    sevmUnlitBaseColor:
      begin
        FPreviewAssetScene.RenderOptions.WireframeEffect := weNormal;
        FPreviewAssetScene.RenderOptions.Lighting := False;
        UnlitMat := TUnlitMaterialNode.Create;
        UnlitMat.EmissiveColor := Vector3(
          EnsureRange(FBaseColorRGB.X + FEmissiveRGB.X, 0.0, 1.0),
          EnsureRange(FBaseColorRGB.Y + FEmissiveRGB.Y, 0.0, 1.0),
          EnsureRange(FBaseColorRGB.Z + FEmissiveRGB.Z, 0.0, 1.0));
        Shape.Appearance.Material := UnlitMat;
      end;

    sevmWireframeOnly:
      begin
        FPreviewAssetScene.RenderOptions.WireframeEffect := weWireframeOnly;
        FPreviewAssetScene.RenderOptions.Lighting := False;
        UnlitMat := TUnlitMaterialNode.Create;
        UnlitMat.EmissiveColor := Vector3(0.45, 0.86, 1.0);
        Shape.Appearance.Material := UnlitMat;
      end;

    sevmLitWireframe:
      begin
        FPreviewAssetScene.RenderOptions.WireframeEffect := weSolidWireframe;
        FPreviewAssetScene.RenderOptions.WireframeColor := Vector3(0.95, 0.78, 0.25);
        FPreviewAssetScene.RenderOptions.Lighting := True;
        PhysMat := TPhysicalMaterialNode.Create;
        PhysMat.BaseColor := FBaseColorRGB;
        PhysMat.Metallic := EnsureRange(FMetallic, 0.0, 1.0);
        PhysMat.Roughness := EnsureRange(FRoughness, 0.04, 1.0);
        PhysMat.EmissiveColor := FEmissiveRGB;
        Shape.Appearance.Material := PhysMat;
      end;

    sevmClayMatcap:
      begin
        FPreviewAssetScene.RenderOptions.WireframeEffect := weNormal;
        FPreviewAssetScene.RenderOptions.Lighting := True;
        PhysMat := TPhysicalMaterialNode.Create;
        PhysMat.BaseColor := Vector3(0.68, 0.70, 0.74);
        PhysMat.Metallic := 0.0;
        PhysMat.Roughness := 0.38;
        Shape.Appearance.Material := PhysMat;
      end;
  end;
end;

procedure TSubEditorPreviewSceneRig.SyncEnvironmentLights;
var
  YawRad, ElevRad, RimYawRad: Single;
  SunFromDir, RimFromDir: TVector3;
begin
  YawRad := DegToRad(FEnvironmentYawDeg);
  ElevRad := DegToRad(EnsureRange(FKeyLightElevationDeg, 5.0, 85.0));
  SunFromDir := Vector3(
    Cos(ElevRad) * Sin(YawRad),
    Sin(ElevRad),
    Cos(ElevRad) * Cos(YawRad)).Normalize;

  RimYawRad := YawRad + Pi * 0.78;
  RimFromDir := Vector3(
    Cos(DegToRad(26.0)) * Sin(RimYawRad),
    Sin(DegToRad(26.0)),
    Cos(DegToRad(26.0)) * Cos(RimYawRad)).Normalize;

  if FKeySunLight <> nil then
  begin
    FKeySunLight.Intensity := Max(0.0, FKeyLightIntensity);
    FKeySunLight.Direction := -SunFromDir;
  end;

  if FSkyRimLight <> nil then
  begin
    FSkyRimLight.Intensity := Max(0.0, FSkyFillIntensity);
    FSkyRimLight.Direction := -RimFromDir;
  end;

  if FBouncePointLight <> nil then
    FBouncePointLight.Intensity := Max(0.0, FSkyFillIntensity * 0.65);
end;

procedure TSubEditorPreviewSceneRig.SyncOrbitCamera;
var
  AzRad, ElRad: Single;
  Offset, CamPos, CamDir: TVector3;
begin
  if (FAttachedViewport = nil) or (FAttachedViewport.Camera = nil) then
    Exit;

  AzRad := DegToRad(FOrbitAzimuthDeg);
  ElRad := DegToRad(EnsureRange(FOrbitElevationDeg, -85.0, 85.0));
  Offset := Vector3(
    Cos(ElRad) * Sin(AzRad),
    Sin(ElRad),
    Cos(ElRad) * Cos(AzRad)) * FOrbitDistanceMeters;

  CamPos := FOrbitPivot + Offset;
  CamDir := (FOrbitPivot - CamPos).Normalize;
  FAttachedViewport.Camera.SetWorldView(CamPos, CamDir, Vector3(0.0, 1.0, 0.0));
end;

procedure TSubEditorPreviewSceneRig.ApplyHostProfile(
  const AProfile: TSubEditorHostProfile);
begin
  FHostProfile := AProfile;
  case AProfile of
    sehpMaterialLookDev:
      SetPreviewShape(sepmShaderSphere);
    sehpStaticSkeletalMesh:
      SetPreviewShape(sepmChamferCube);
    sehpPersonaAnimRig, sehpPhysicsAssetPhat:
      SetPreviewShape(sepmMannequinRig);
    sehpBlueprintScsAssembly:
      SetPreviewShape(sepmCylinderColumn);
  end;
  FocusCameraOnPreviewBounds;
end;

procedure TSubEditorPreviewSceneRig.SetPreviewShape(
  const AShape: TSubEditorPreviewMeshShape);
begin
  FPreviewShape := AShape;
  case AShape of
    sepmShaderSphere:
      begin
        FLastVertexCount := 551;
        FLastTriangleCount := 1008;
      end;
    sepmChamferCube, sepmPlanarQuad:
      begin
        FLastVertexCount := 24;
        FLastTriangleCount := 12;
      end;
    sepmCylinderColumn:
      begin
        FLastVertexCount := 98;
        FLastTriangleCount := 96;
      end;
    sepmMannequinRig:
      begin
        FLastVertexCount := 144;
        FLastTriangleCount := 72;
      end;
  end;
  if FPreviewAssetScene <> nil then
    BuildPreviewMeshX3D(FPreviewAssetScene);
end;

procedure TSubEditorPreviewSceneRig.SetViewMode(const AMode: TSubEditorViewMode);
begin
  FViewMode := AMode;
  ApplyViewModeAndMaterialToScene;
end;

procedure TSubEditorPreviewSceneRig.SetShowFloorGrid(const AShow: Boolean);
begin
  FShowFloorGrid := AShow;
  if FFloorGridScene <> nil then
    FFloorGridScene.Exists := AShow;
end;

procedure TSubEditorPreviewSceneRig.RotateEnvironmentRig(
  const ADeltaYawDeg: Single);
begin
  FEnvironmentYawDeg := WrapDegrees360(FEnvironmentYawDeg + ADeltaYawDeg);
  SyncEnvironmentLights;
end;

procedure TSubEditorPreviewSceneRig.SetLightingIntensities(
  const AKeyIntensity, ASkyFillIntensity: Single);
begin
  FKeyLightIntensity := EnsureRange(AKeyIntensity, 0.0, 20.0);
  FSkyFillIntensity := EnsureRange(ASkyFillIntensity, 0.0, 10.0);
  SyncEnvironmentLights;
end;

procedure TSubEditorPreviewSceneRig.OrbitCamera(
  const ADeltaAzimuthDeg, ADeltaElevationDeg: Single);
begin
  FOrbitAzimuthDeg := WrapDegrees360(FOrbitAzimuthDeg + ADeltaAzimuthDeg);
  FOrbitElevationDeg := EnsureRange(FOrbitElevationDeg + ADeltaElevationDeg, -85.0, 85.0);
  SyncOrbitCamera;
end;

procedure TSubEditorPreviewSceneRig.DollyCamera(
  const ADistanceMultiplier: Single);
begin
  FOrbitDistanceMeters := EnsureRange(
    FOrbitDistanceMeters * Max(0.1, ADistanceMultiplier), 0.35, 60.0);
  SyncOrbitCamera;
end;

function TSubEditorPreviewSceneRig.FocusCameraOnPreviewBounds: Single;
var
  BBox: TBox3D;
  HalfDiag, Radius, HalfFovSin: Single;
begin
  if (FPreviewRootTransform <> nil) and (not FPreviewRootTransform.BoundingBox.IsEmpty) then
    BBox := FPreviewRootTransform.BoundingBox
  else if (FPreviewAssetScene <> nil) and (not FPreviewAssetScene.BoundingBox.IsEmpty) then
    BBox := FPreviewAssetScene.BoundingBox
  else
    BBox := Box3D(Vector3(-1, 0, -1), Vector3(1, 2, 1));

  FOrbitPivot := BBox.Center;
  HalfDiag := BBox.Size.Length * 0.5;
  Radius := Max(0.25, HalfDiag);
  HalfFovSin := Max(0.15, Sin(DegToRad(EnsureRange(FFovDeg, 20.0, 110.0) * 0.5)));
  FOrbitDistanceMeters := EnsureRange((Radius / HalfFovSin) * 1.18, 0.40, 60.0);
  SyncOrbitCamera;
  Result := FOrbitDistanceMeters;
end;

procedure TSubEditorPreviewSceneRig.StepTurntable(const ASecondsPassed: Single);
begin
  if not FTurntableEnabled then
    Exit;
  FTurntableAngleDeg := WrapDegrees360(
    FTurntableAngleDeg + FTurntableSpeedDegPerSec * ASecondsPassed);
  if FPreviewRootTransform <> nil then
    FPreviewRootTransform.Rotation := Vector4(0.0, 1.0, 0.0, DegToRad(FTurntableAngleDeg));
end;

procedure TSubEditorPreviewSceneRig.SetSurfacePbr(const ABaseColor: TVector3;
  const AMetallic, ARoughness: Single; const AEmissive: TVector3);
begin
  FBaseColorRGB := ABaseColor;
  FMetallic := EnsureRange(AMetallic, 0.0, 1.0);
  FRoughness := EnsureRange(ARoughness, 0.04, 1.0);
  FEmissiveRGB := AEmissive;
  ApplyViewModeAndMaterialToScene;
end;

procedure TSubEditorPreviewSceneRig.BindMaterialInstance(
  const AMi: TCastleMaterialInstance;
  const AMpc: TCastleMaterialParameterCollection);
var
  Surf: TResolvedPbrSurface;
begin
  if AMi = nil then Exit;
  Surf := AMi.EvaluateEffectiveSurface(AMpc);
  FBoundAssetSummary := Format('%s (Overrides=%d)', [AMi.Name, Surf.OverriddenCount]);
  SetSurfacePbr(
    Vector3(Surf.FinalBaseColor.X, Surf.FinalBaseColor.Y, Surf.FinalBaseColor.Z),
    Surf.FinalMetallic,
    Surf.FinalRoughness,
    Surf.FinalEmissiveRGB);
end;

procedure TSubEditorPreviewSceneRig.BindMeshEditorAsset(
  const AMesh: TCastleMeshEditorAsset);
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  LineSet: TLineSetNode;
  Coord: TCoordinateNode;
  Pts: array of TVector3;
  Counts: array of Int32;
  I, SegIdx: Integer;
  BMin, BMax, SPos: TVector3;

  procedure AddEdge(const P0, P1: TVector3);
  begin
    Pts[SegIdx * 2 + 0] := P0;
    Pts[SegIdx * 2 + 1] := P1;
    Counts[SegIdx] := 2;
    Inc(SegIdx);
  end;

begin
  if AMesh = nil then Exit;
  FBoundAssetSummary := Format('%s (%d Hulls, %d Sockets)',
    [AMesh.MeshAssetKey, Length(AMesh.ConvexHulls), Length(AMesh.Sockets)]);
  FLastOverlayHullCount := Length(AMesh.ConvexHulls);
  FLastOverlaySocketCount := Length(AMesh.Sockets);

  { 1. Build 3D Emerald V-HACD / K-DOP Convex Hull Wireframe Overlay }
  if (FOverlayHullScene <> nil) and (Length(AMesh.ConvexHulls) > 0) then
  begin
    SetLength(Pts, Length(AMesh.ConvexHulls) * 12 * 2);
    SetLength(Counts, Length(AMesh.ConvexHulls) * 12);
    SegIdx := 0;
    for I := 0 to High(AMesh.ConvexHulls) do
    begin
      BMin := AMesh.ConvexHulls[I].BoundsMin * 0.35;
      BMax := AMesh.ConvexHulls[I].BoundsMax * 0.35;
      { Bottom 4 edges }
      AddEdge(Vector3(BMin.X, BMin.Y, BMin.Z), Vector3(BMax.X, BMin.Y, BMin.Z));
      AddEdge(Vector3(BMax.X, BMin.Y, BMin.Z), Vector3(BMax.X, BMin.Y, BMax.Z));
      AddEdge(Vector3(BMax.X, BMin.Y, BMax.Z), Vector3(BMin.X, BMin.Y, BMax.Z));
      AddEdge(Vector3(BMin.X, BMin.Y, BMax.Z), Vector3(BMin.X, BMin.Y, BMin.Z));
      { Top 4 edges }
      AddEdge(Vector3(BMin.X, BMax.Y, BMin.Z), Vector3(BMax.X, BMax.Y, BMin.Z));
      AddEdge(Vector3(BMax.X, BMax.Y, BMin.Z), Vector3(BMax.X, BMax.Y, BMax.Z));
      AddEdge(Vector3(BMax.X, BMax.Y, BMax.Z), Vector3(BMin.X, BMax.Y, BMax.Z));
      AddEdge(Vector3(BMin.X, BMax.Y, BMax.Z), Vector3(BMin.X, BMax.Y, BMin.Z));
      { Vertical 4 pillars }
      AddEdge(Vector3(BMin.X, BMin.Y, BMin.Z), Vector3(BMin.X, BMax.Y, BMin.Z));
      AddEdge(Vector3(BMax.X, BMin.Y, BMin.Z), Vector3(BMax.X, BMax.Y, BMin.Z));
      AddEdge(Vector3(BMax.X, BMin.Y, BMax.Z), Vector3(BMax.X, BMax.Y, BMax.Z));
      AddEdge(Vector3(BMin.X, BMin.Y, BMax.Z), Vector3(BMin.X, BMax.Y, BMax.Z));
    end;

    Root := TX3DRootNode.Create;
    Shape := TShapeNode.Create;
    App := TAppearanceNode.Create;
    Mat := TUnlitMaterialNode.Create;
    Mat.EmissiveColor := Vector3(0.24, 0.96, 0.56);
    App.Material := Mat;
    Shape.Appearance := App;
    LineSet := TLineSetNode.Create;
    Coord := TCoordinateNode.Create;
    Coord.SetPoint(Pts);
    LineSet.Coord := Coord;
    LineSet.SetVertexCount(Counts);
    Shape.Geometry := LineSet;
    Root.AddChildren(Shape);
    FOverlayHullScene.Load(Root, True);
    FOverlayHullScene.Exists := FShowHullWireframes;
  end;

  { 2. Build 3D Gold Socket Crosshair Axis Gizmo Overlay }
  if (FOverlaySocketScene <> nil) and (Length(AMesh.Sockets) > 0) then
  begin
    SetLength(Pts, Length(AMesh.Sockets) * 3 * 2);
    SetLength(Counts, Length(AMesh.Sockets) * 3);
    SegIdx := 0;
    for I := 0 to High(AMesh.Sockets) do
    begin
      SPos := (AMesh.Sockets[I].BoneRefPos + AMesh.Sockets[I].LocalOffset) * 0.45;
      AddEdge(SPos - Vector3(0.16, 0, 0), SPos + Vector3(0.16, 0, 0));
      AddEdge(SPos - Vector3(0, 0.16, 0), SPos + Vector3(0, 0.16, 0));
      AddEdge(SPos - Vector3(0, 0, 0.16), SPos + Vector3(0, 0, 0.16));
    end;

    Root := TX3DRootNode.Create;
    Shape := TShapeNode.Create;
    App := TAppearanceNode.Create;
    Mat := TUnlitMaterialNode.Create;
    Mat.EmissiveColor := Vector3(1.0, 0.82, 0.22);
    App.Material := Mat;
    Shape.Appearance := App;
    LineSet := TLineSetNode.Create;
    Coord := TCoordinateNode.Create;
    Coord.SetPoint(Pts);
    LineSet.Coord := Coord;
    LineSet.SetVertexCount(Counts);
    Shape.Geometry := LineSet;
    Root.AddChildren(Shape);
    FOverlaySocketScene.Load(Root, True);
    FOverlaySocketScene.Exists := FShowSocketGizmos;
  end;

  FocusCameraOnPreviewBounds;
end;

function TSubEditorPreviewSceneRig.ExportConfigJson: String;
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('profile', Ord(FHostProfile));
    Obj.Add('shape', Ord(FPreviewShape));
    Obj.Add('viewMode', Ord(FViewMode));
    Obj.Add('envYawDeg', FEnvironmentYawDeg);
    Obj.Add('keyIntensity', FKeyLightIntensity);
    Obj.Add('skyIntensity', FSkyFillIntensity);
    Obj.Add('floorGrid', FShowFloorGrid);
    Obj.Add('azimuthDeg', FOrbitAzimuthDeg);
    Obj.Add('elevationDeg', FOrbitElevationDeg);
    Obj.Add('distanceM', FOrbitDistanceMeters);
    Obj.Add('turntable', FTurntableEnabled);
    Obj.Add('metallic', FMetallic);
    Obj.Add('roughness', FRoughness);
    Result := Obj.AsJSON;
  finally
    FreeAndNil(Obj);
  end;
end;

function TSubEditorPreviewSceneRig.ImportConfigJson(const AJsonStr: String): Boolean;
var
  Parsed: TJSONData;
  Obj: TJSONObject;
begin
  Result := False;
  if Trim(AJsonStr) = '' then Exit;
  Parsed := nil;
  try
    try
      Parsed := GetJSON(AJsonStr);
    except
      Exit(False);
    end;
    if not (Parsed is TJSONObject) then Exit(False);
    Obj := TJSONObject(Parsed);
    FHostProfile := TSubEditorHostProfile(EnsureRange(
      Obj.Get('profile', 0), 0, Ord(High(TSubEditorHostProfile))));
    SetPreviewShape(TSubEditorPreviewMeshShape(EnsureRange(
      Obj.Get('shape', 0), 0, Ord(High(TSubEditorPreviewMeshShape)))));
    SetViewMode(TSubEditorViewMode(EnsureRange(
      Obj.Get('viewMode', 0), 0, Ord(High(TSubEditorViewMode)))));
    FEnvironmentYawDeg := Obj.Get('envYawDeg', FEnvironmentYawDeg);
    FKeyLightIntensity := Obj.Get('keyIntensity', FKeyLightIntensity);
    FSkyFillIntensity := Obj.Get('skyIntensity', FSkyFillIntensity);
    SetShowFloorGrid(Obj.Get('floorGrid', True));
    FOrbitAzimuthDeg := Obj.Get('azimuthDeg', FOrbitAzimuthDeg);
    FOrbitElevationDeg := Obj.Get('elevationDeg', FOrbitElevationDeg);
    FOrbitDistanceMeters := Obj.Get('distanceM', FOrbitDistanceMeters);
    FTurntableEnabled := Obj.Get('turntable', False);
    FMetallic := Obj.Get('metallic', FMetallic);
    FRoughness := Obj.Get('roughness', FRoughness);
    ApplyViewModeAndMaterialToScene;
    SyncEnvironmentLights;
    SyncOrbitCamera;
    Result := True;
  finally
    FreeAndNil(Parsed);
  end;
end;

function TSubEditorPreviewSceneRig.ViewportSummaryBadge: String;
begin
  Result := Format('[3DPreview:%s Mode=%s Tris=%d Env=%.0fdeg Dist=%.2fm]',
    [PreviewShapeDisplayName(FPreviewShape),
     SubEditorViewModeDisplayName(FViewMode),
     FLastTriangleCount,
     FEnvironmentYawDeg,
     FOrbitDistanceMeters]);
end;

function TSubEditorPreviewSceneRig.GenerateMarkdownReport: String;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# Embedded 3D TCastleControl Sub-Editor Viewport Report (Phase 402 — UE 5.5 SEditorViewport & FAdvancedPreviewScene Parity)');
    SB.AppendLine(Format('- **Host Studio Profile**: `%s` (`%s`)',
      [SubEditorHostProfileDisplayName(FHostProfile), FBoundAssetSummary]));
    SB.AppendLine(Format('- **Preview Mesh & Shading Mode**: `%s` (`%d` Vertices, `%d` Triangles) | Mode: `%s`',
      [PreviewShapeDisplayName(FPreviewShape), FLastVertexCount, FLastTriangleCount,
       SubEditorViewModeDisplayName(FViewMode)]));
    SB.AppendLine(Format('- **FAdvancedPreviewScene Lighting Rig**: Env Yaw `%.1f deg` (`L+Drag`) | Key Sun `%.2f` | Sky Rim `%.2f` | Floor Grid `10x10m`: `%s`',
      [FEnvironmentYawDeg, FKeyLightIntensity, FSkyFillIntensity,
       BoolToStr(FShowFloorGrid, 'Visible', 'Hidden')]));
    SB.AppendLine(Format('- **Orbit Camera & Overlays**: Azimuth `%.1f deg`, Elevation `%.1f deg`, Distance `%.2f m` (`F` Focus) | Convex Hulls `%d`, Sockets `%d`',
      [FOrbitAzimuthDeg, FOrbitElevationDeg, FOrbitDistanceMeters,
       FLastOverlayHullCount, FLastOverlaySocketCount]));
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

end.

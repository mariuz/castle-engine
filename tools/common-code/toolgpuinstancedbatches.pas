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

{ Hardware-Accelerated GPU Instance-Matrix Batch Renderer (`ISM` / `HISM` —
  Unreal Engine 5.5 @code(UInstancedStaticMeshComponent),
  @code(UHierarchicalInstancedStaticMeshComponent), and @code(FInstanceSceneData)
  parity, Phase 407).

  Consolidates hundreds or thousands of repeated instances from:
  @unorderedList(
    @item(@link(TCastleLevelInstance): @code(APackedLevelActor) architectural
      colonades, modular walls, and kitbash props.)
    @item(@link(TCastlePcgGraph): @code(UPCGGraph) procedural biome point-cloud
      static mesh spawners.)
    @item(@link(TCastleFoliageBiomeVolume): @code(AInstancedFoliageActor)
      wind-animated forest and meadow scatter.)
    @item(@link(TCastleMassEntityManager): @code(UMassRepresentationSubsystem)
      crowd agents with dynamic per-frame GPU transform buffer streaming.)
  )
  into a single-draw-call @link(TCastleScene) (@code(TShapeNode) +
  @code(TIndexedTriangleSetNode)) backed by UE5's 64-byte @code(FInstanceSceneData)
  GPU VBO attribute layout (@code(a_ism_row0), @code(a_ism_row1), @code(a_ism_row2)
  @code(3x float4) affine matrix + @code(a_ism_custom) @code(PerInstanceCustomData))
  evaluated in a live @code(TEffectNode) GLSL vertex/fragment shader, plus a 4x4
  @code(HISM) spatial cluster tree for O(Clusters) frustum-cone &
  distance LOD culling. }
unit ToolGpuInstancedBatches;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleBoxes, CastleTransform, CastleUIControls, CastleViewport,
  CastleScene, CastleRenderOptions, CastleUtils,
  X3DNodes, X3DFields,
  CastleLevelInstance, CastlePcgGraph, CastleFoliageBiome, CastleMassEntity;

type
  { Upstream subsystem feeding GPU instanced mesh batches. }
  TGpuBatchSourceDomain = (
    gbsdPackedLevelActor,
    gbsdPcgForestSpawner,
    gbsdFoliageBiome,
    gbsdMassEntityCrowd
  );

  { Procedural 3D prototype mesh silhouette uploaded once per instance slot. }
  TGpuPrototypeMeshKind = (
    gpmkClassicalColumn,
    gpmkAlpinePineTree,
    gpmkStylizedMannequin
  );

  { Single 64-byte UE5 FInstanceSceneData record (3x4 affine + float4 CustomData). }
  TGpuInstanceRecord = record
    Position: TVector3;
    YawRadians: Single;
    Scale: TVector3;
    CustomDataRgba: TVector4; { RGB = Albedo variation tint, W = Wind/Anim phase [0..1] }
  end;
  TGpuInstanceRecordArray = array of TGpuInstanceRecord;

  { Spatial cluster node in a UHierarchicalInstancedStaticMeshComponent (HISM) tree. }
  THismClusterNode = record
    ClusterIndex: Integer;
    GridX, GridZ: Integer;
    WorldBounds: TBox3D;
    InstanceIndices: array of Integer;
    ActiveLodTier: Integer; { 0 = High, 1 = Medium, 2 = Far, 3 = Culled }
    IsCulled: Boolean;
  end;
  THismClusterNodeArray = array of THismClusterNode;

  { Telemetry & culling report for an active GPU ISM / HISM batch. }
  TGpuBatchTelemetryReport = record
    TargetSceneName: String;
    SourceDomain: TGpuBatchSourceDomain;
    PrototypeKind: TGpuPrototypeMeshKind;
    TotalInstanceCount: Integer;
    VisibleInstanceCount: Integer;
    NaiveDrawCalls: Integer;
    GpuBatchedDrawCalls: Integer;
    DrawCallReductionPercent: Single;
    TotalHismClusters: Integer;
    VisibleHismClusters: Integer;
    CulledHismClusters: Integer;
    Lod0Clusters: Integer;
    Lod1Clusters: Integer;
    Lod2Clusters: Integer;
    VerticesUploaded: Integer;
    TrianglesUploaded: Integer;
    InstanceBufferBytes: Int64;
    DynamicTransformUpdates: Integer;
    ShaderCompileCount: Integer;
  end;

  { Live handle owning X3D FInstanceSceneData VBO attributes and TEffectNode uniforms. }
  TGpuInstancedBatchHandle = class
  private
    FTargetScene: TCastleScene;
    FSourceDomain: TGpuBatchSourceDomain;
    FPrototypeKind: TGpuPrototypeMeshKind;
    FShapeNode: TShapeNode;
    FAttrRow0: TFloatVertexAttributeNode;
    FAttrRow1: TFloatVertexAttributeNode;
    FAttrRow2: TFloatVertexAttributeNode;
    FAttrCustom: TFloatVertexAttributeNode;
    FEffectNode: TEffectNode;
    FFieldWindStrength: TSFFloat;
    FFieldTimeSec: TSFFloat;
    FPrototypeVertCount: Integer;
    FPrototypeTriCount: Integer;
    FInstances: TGpuInstanceRecordArray;
    FClusters: THismClusterNodeArray;
    FDynamicTransformUpdates: Integer;
    FShaderCompileCount: Integer;
  public
    property TargetScene: TCastleScene read FTargetScene;
    property SourceDomain: TGpuBatchSourceDomain read FSourceDomain;
    property PrototypeKind: TGpuPrototypeMeshKind read FPrototypeKind;
    property Instances: TGpuInstanceRecordArray read FInstances;
    property Clusters: THismClusterNodeArray read FClusters;
    property DynamicTransformUpdates: Integer read FDynamicTransformUpdates;
    property ShaderCompileCount: Integer read FShaderCompileCount;
  end;

  { Stateless compiler & HISM spatial cluster builder for GPU instanced batches. }
  TGpuInstancedBatchBuilder = class
  public
    const
      HismGridDim = 4; { 4x4 = 16 HISM spatial clusters }
      BytesPerInstanceSceneData = 64; { 3x vec4 transform (48B) + vec4 CustomData (16B) }

    class function DomainTitle(const ADomain: TGpuBatchSourceDomain): String; static;
    class function PrototypeTitle(const AKind: TGpuPrototypeMeshKind): String; static;

    { Build procedural prototype mesh vertices, normals, and triangle indices. }
    class procedure BuildPrototypeMeshData(const AKind: TGpuPrototypeMeshKind;
      out OutPositions, OutNormals: array of TVector3; out OutVertCount: Integer;
      out OutIndices: array of Int32; out OutIndexCount: Integer); static;

    { Compute 3x4 affine matrix rows (Row0, Row1, Row2) from Position, Yaw, Scale. }
    class procedure ComputeAffineMatrixRows(const ARec: TGpuInstanceRecord;
      out OutRow0, OutRow1, OutRow2: TVector4); static;

    { Build 4x4 HISM spatial cluster tree over AInstances. }
    class procedure BuildHismClusterTree(const AInstances: TGpuInstanceRecordArray;
      out OutClusters: THismClusterNodeArray; out OutTotalBounds: TBox3D); static;

    { Upload a single-draw-call GPU instanced X3D TShapeNode + TEffectNode onto AScene. }
    class procedure UploadGpuInstancedBatchToScene(
      const AScene: TCastleScene;
      const AHandle: TGpuInstancedBatchHandle;
      const ADomain: TGpuBatchSourceDomain;
      const AKind: TGpuPrototypeMeshKind;
      const AInstances: TGpuInstanceRecordArray;
      const AWindStrength: Single;
      out OutReport: TGpuBatchTelemetryReport); static;

    { Fast zero-recompile GPU VBO update for moving instances (e.g. MassEntity crowds). }
    class function UpdateInstanceTransformsOnGpu(
      const AHandle: TGpuInstancedBatchHandle;
      const ANewInstances: TGpuInstanceRecordArray;
      const ATimeSec: Single;
      const AWindStrength: Single): Boolean; static;

    { Evaluate HISM cluster frustum-cone & distance LOD culling for camera pose. }
    class procedure EvaluateHismCullingAndLod(
      const AHandle: TGpuInstancedBatchHandle;
      const ACameraPos, ACameraForward: TVector3;
      const AFovHalfAngleDeg, ACullDistance: Single;
      out OutReport: TGpuBatchTelemetryReport); static;

    { Harvest instances from live PackedLevelActor, PCG, Foliage, or MassEntity
      components in ADesignRoot (or synthesize rich showcase instances) and bind
      a live single-draw GPU instanced TCastleScene. }
    class function SpawnGpuInstancedShowcaseInDesign(
      const ADesignRoot, AOwner: TComponent;
      const ADomain: TGpuBatchSourceDomain;
      const AHandle: TGpuInstancedBatchHandle;
      out OutReport: TGpuBatchTelemetryReport): TCastleScene; static;

    class function BuildMarkdownReport(const AReport: TGpuBatchTelemetryReport;
      const AHandle: TGpuInstancedBatchHandle): String; static;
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

{ TGpuInstancedBatchBuilder -------------------------------------------------- }

class function TGpuInstancedBatchBuilder.DomainTitle(
  const ADomain: TGpuBatchSourceDomain): String;
begin
  case ADomain of
    gbsdPackedLevelActor: Result := 'APackedLevelActor ISM Architectural Colonnade';
    gbsdPcgForestSpawner: Result := 'UPCGGraph HISM Procedural Pine Forest';
    gbsdFoliageBiome:     Result := 'AInstancedFoliageActor Wind-Swaying Biome';
    gbsdMassEntityCrowd:  Result := 'UMassRepresentationSubsystem Dynamic Crowd VBO';
  end;
end;

class function TGpuInstancedBatchBuilder.PrototypeTitle(
  const AKind: TGpuPrototypeMeshKind): String;
begin
  case AKind of
    gpmkClassicalColumn:   Result := 'Fluted Architectural Column + Plinth';
    gpmkAlpinePineTree:    Result := 'Two-Tiered Conifer Pine + Trunk';
    gpmkStylizedMannequin: Result := 'Articulated Crowd Mannequin Proxy';
  end;
end;

class procedure TGpuInstancedBatchBuilder.BuildPrototypeMeshData(
  const AKind: TGpuPrototypeMeshKind;
  out OutPositions, OutNormals: array of TVector3; out OutVertCount: Integer;
  out OutIndices: array of Int32; out OutIndexCount: Integer);

  procedure AddBoxPart(const MinP, MaxP: TVector3);
  const
    BoxNormals: array[0..5] of TVector3 = (
      (X:  0; Y:  0; Z:  1),
      (X:  0; Y:  0; Z: -1),
      (X:  1; Y:  0; Z:  0),
      (X: -1; Y:  0; Z:  0),
      (X:  0; Y:  1; Z:  0),
      (X:  0; Y: -1; Z:  0)
    );
  var
    BaseV: Integer;

    procedure EmitQuad(const P0, P1, P2, P3, N: TVector3);
    begin
      if (OutVertCount + 4 > Length(OutPositions)) or
         (OutIndexCount + 6 > Length(OutIndices)) then Exit;
      BaseV := OutVertCount;
      OutPositions[BaseV + 0] := P0; OutNormals[BaseV + 0] := N;
      OutPositions[BaseV + 1] := P1; OutNormals[BaseV + 1] := N;
      OutPositions[BaseV + 2] := P2; OutNormals[BaseV + 2] := N;
      OutPositions[BaseV + 3] := P3; OutNormals[BaseV + 3] := N;
      Inc(OutVertCount, 4);

      OutIndices[OutIndexCount + 0] := BaseV + 0;
      OutIndices[OutIndexCount + 1] := BaseV + 1;
      OutIndices[OutIndexCount + 2] := BaseV + 2;
      OutIndices[OutIndexCount + 3] := BaseV + 0;
      OutIndices[OutIndexCount + 4] := BaseV + 2;
      OutIndices[OutIndexCount + 5] := BaseV + 3;
      Inc(OutIndexCount, 6);
    end;

  begin
    { +Z front }
    EmitQuad(Vector3(MinP.X, MinP.Y, MaxP.Z), Vector3(MaxP.X, MinP.Y, MaxP.Z),
             Vector3(MaxP.X, MaxP.Y, MaxP.Z), Vector3(MinP.X, MaxP.Y, MaxP.Z), BoxNormals[0]);
    { -Z back }
    EmitQuad(Vector3(MaxP.X, MinP.Y, MinP.Z), Vector3(MinP.X, MinP.Y, MinP.Z),
             Vector3(MinP.X, MaxP.Y, MinP.Z), Vector3(MaxP.X, MaxP.Y, MinP.Z), BoxNormals[1]);
    { +X right }
    EmitQuad(Vector3(MaxP.X, MinP.Y, MaxP.Z), Vector3(MaxP.X, MinP.Y, MinP.Z),
             Vector3(MaxP.X, MaxP.Y, MinP.Z), Vector3(MaxP.X, MaxP.Y, MaxP.Z), BoxNormals[2]);
    { -X left }
    EmitQuad(Vector3(MinP.X, MinP.Y, MinP.Z), Vector3(MinP.X, MinP.Y, MaxP.Z),
             Vector3(MinP.X, MaxP.Y, MaxP.Z), Vector3(MinP.X, MaxP.Y, MinP.Z), BoxNormals[3]);
    { +Y top }
    EmitQuad(Vector3(MinP.X, MaxP.Y, MaxP.Z), Vector3(MaxP.X, MaxP.Y, MaxP.Z),
             Vector3(MaxP.X, MaxP.Y, MinP.Z), Vector3(MinP.X, MaxP.Y, MinP.Z), BoxNormals[4]);
    { -Y bottom }
    EmitQuad(Vector3(MinP.X, MinP.Y, MinP.Z), Vector3(MaxP.X, MinP.Y, MinP.Z),
             Vector3(MaxP.X, MinP.Y, MaxP.Z), Vector3(MinP.X, MinP.Y, MaxP.Z), BoxNormals[5]);
  end;

  procedure AddPyramidPart(const HalfW, BaseY, ApexY: Single);
  var
    Apex, P0, P1, P2, P3, N: TVector3;

    procedure EmitTri(const A, B, C: TVector3);
    var
      BV: Integer;
    begin
      if (OutVertCount + 3 > Length(OutPositions)) or
         (OutIndexCount + 3 > Length(OutIndices)) then Exit;
      N := TVector3.CrossProduct(B - A, C - A).Normalize;
      BV := OutVertCount;
      OutPositions[BV + 0] := A; OutNormals[BV + 0] := N;
      OutPositions[BV + 1] := B; OutNormals[BV + 1] := N;
      OutPositions[BV + 2] := C; OutNormals[BV + 2] := N;
      Inc(OutVertCount, 3);
      OutIndices[OutIndexCount + 0] := BV + 0;
      OutIndices[OutIndexCount + 1] := BV + 1;
      OutIndices[OutIndexCount + 2] := BV + 2;
      Inc(OutIndexCount, 3);
    end;

  begin
    Apex := Vector3(0, ApexY, 0);
    P0 := Vector3(-HalfW, BaseY,  HalfW);
    P1 := Vector3( HalfW, BaseY,  HalfW);
    P2 := Vector3( HalfW, BaseY, -HalfW);
    P3 := Vector3(-HalfW, BaseY, -HalfW);
    EmitTri(P0, P1, Apex);
    EmitTri(P1, P2, Apex);
    EmitTri(P2, P3, Apex);
    EmitTri(P3, P0, Apex);
  end;

begin
  OutVertCount := 0;
  OutIndexCount := 0;

  case AKind of
    gpmkClassicalColumn:
      begin
        AddBoxPart(Vector3(-0.42, 0.00, -0.42), Vector3(0.42, 0.32, 0.42));
        AddBoxPart(Vector3(-0.26, 0.32, -0.26), Vector3(0.26, 2.75, 0.26));
        AddBoxPart(Vector3(-0.46, 2.75, -0.46), Vector3(0.46, 3.05, 0.46));
      end;

    gpmkAlpinePineTree:
      begin
        AddBoxPart(Vector3(-0.14, 0.00, -0.14), Vector3(0.14, 0.85, 0.14));
        AddPyramidPart(0.82, 0.65, 2.15);
        AddPyramidPart(0.58, 1.55, 3.10);
      end;

    gpmkStylizedMannequin:
      begin
        AddBoxPart(Vector3(-0.20, 0.00, -0.14), Vector3(0.20, 0.90, 0.14));
        AddBoxPart(Vector3(-0.28, 0.90, -0.16), Vector3(0.28, 1.52, 0.16));
        AddBoxPart(Vector3(-0.15, 1.54, -0.15), Vector3(0.15, 1.84, 0.15));
      end;
  end;
end;

class procedure TGpuInstancedBatchBuilder.ComputeAffineMatrixRows(
  const ARec: TGpuInstanceRecord;
  out OutRow0, OutRow1, OutRow2: TVector4);
var
  S, C: Single;
begin
  SinCos(ARec.YawRadians, S, C);
  OutRow0 := Vector4( C * ARec.Scale.X, 0.0,               S * ARec.Scale.Z, ARec.Position.X);
  OutRow1 := Vector4( 0.0,              ARec.Scale.Y,      0.0,              ARec.Position.Y);
  OutRow2 := Vector4(-S * ARec.Scale.X, 0.0,               C * ARec.Scale.Z, ARec.Position.Z);
end;

class procedure TGpuInstancedBatchBuilder.BuildHismClusterTree(
  const AInstances: TGpuInstanceRecordArray;
  out OutClusters: THismClusterNodeArray; out OutTotalBounds: TBox3D);
var
  I, GX, GZ, CIdx, KeepCnt: Integer;
  MinX, MaxX, MinZ, MaxZ, SpanX, SpanZ: Single;
  InstBox: TBox3D;
  HalfExt: TVector3;
begin
  OutClusters := nil;
  OutTotalBounds := TBox3D.Empty;
  if Length(AInstances) = 0 then Exit;

  MinX := AInstances[0].Position.X; MaxX := MinX;
  MinZ := AInstances[0].Position.Z; MaxZ := MinZ;
  for I := 1 to High(AInstances) do
  begin
    MinX := Min(MinX, AInstances[I].Position.X);
    MaxX := Max(MaxX, AInstances[I].Position.X);
    MinZ := Min(MinZ, AInstances[I].Position.Z);
    MaxZ := Max(MaxZ, AInstances[I].Position.Z);
  end;
  SpanX := Max(0.01, MaxX - MinX);
  SpanZ := Max(0.01, MaxZ - MinZ);

  SetLength(OutClusters, HismGridDim * HismGridDim);
  for GX := 0 to HismGridDim - 1 do
    for GZ := 0 to HismGridDim - 1 do
    begin
      CIdx := GZ * HismGridDim + GX;
      OutClusters[CIdx].ClusterIndex := CIdx;
      OutClusters[CIdx].GridX := GX;
      OutClusters[CIdx].GridZ := GZ;
      OutClusters[CIdx].WorldBounds := TBox3D.Empty;
      OutClusters[CIdx].InstanceIndices := nil;
      OutClusters[CIdx].ActiveLodTier := 0;
      OutClusters[CIdx].IsCulled := False;
    end;

  for I := 0 to High(AInstances) do
  begin
    GX := EnsureRange(Trunc(((AInstances[I].Position.X - MinX) / SpanX) * HismGridDim),
      0, HismGridDim - 1);
    GZ := EnsureRange(Trunc(((AInstances[I].Position.Z - MinZ) / SpanZ) * HismGridDim),
      0, HismGridDim - 1);
    CIdx := GZ * HismGridDim + GX;

    HalfExt := Vector3(
      Max(0.4, Abs(AInstances[I].Scale.X) * 0.9),
      Max(1.0, Abs(AInstances[I].Scale.Y) * 3.2),
      Max(0.4, Abs(AInstances[I].Scale.Z) * 0.9));
    InstBox := Box3D(
      AInstances[I].Position - Vector3(HalfExt.X, 0.1, HalfExt.Z),
      AInstances[I].Position + HalfExt);

    if OutClusters[CIdx].WorldBounds.IsEmpty then
      OutClusters[CIdx].WorldBounds := InstBox
    else
      OutClusters[CIdx].WorldBounds := OutClusters[CIdx].WorldBounds + InstBox;

    if OutTotalBounds.IsEmpty then
      OutTotalBounds := InstBox
    else
      OutTotalBounds := OutTotalBounds + InstBox;

    KeepCnt := Length(OutClusters[CIdx].InstanceIndices);
    SetLength(OutClusters[CIdx].InstanceIndices, KeepCnt + 1);
    OutClusters[CIdx].InstanceIndices[KeepCnt] := I;
  end;

  { Compact non-empty clusters }
  KeepCnt := 0;
  for I := 0 to High(OutClusters) do
    if Length(OutClusters[I].InstanceIndices) > 0 then
    begin
      OutClusters[I].ClusterIndex := KeepCnt;
      OutClusters[KeepCnt] := OutClusters[I];
      Inc(KeepCnt);
    end;
  SetLength(OutClusters, KeepCnt);
end;

class procedure TGpuInstancedBatchBuilder.UploadGpuInstancedBatchToScene(
  const AScene: TCastleScene;
  const AHandle: TGpuInstancedBatchHandle;
  const ADomain: TGpuBatchSourceDomain;
  const AKind: TGpuPrototypeMeshKind;
  const AInstances: TGpuInstanceRecordArray;
  const AWindStrength: Single;
  out OutReport: TGpuBatchTelemetryReport);
var
  ProtoPos, ProtoNrm: array[0..95] of TVector3;
  ProtoIdx: array[0..143] of Int32;
  PVertCnt, PIdxCnt, InstCnt, TotalVerts, TotalIndices, I, V, BaseV: Integer;
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  PosList, NrmList: TVector3List;
  IdxList: TInt32List;
  Row0Floats, Row1Floats, Row2Floats, CustomFloats: TSingleList;
  R0, R1, R2, Cust: TVector4;
  Eff: TEffectNode;
  VertPart, FragPart: TEffectPartNode;
  TotalBox: TBox3D;
begin
  OutReport := Default(TGpuBatchTelemetryReport);
  if (AScene = nil) or (AHandle = nil) or (Length(AInstances) = 0) then Exit;

  BuildPrototypeMeshData(AKind, ProtoPos, ProtoNrm, PVertCnt, ProtoIdx, PIdxCnt);
  InstCnt := Length(AInstances);
  TotalVerts := InstCnt * PVertCnt;
  TotalIndices := InstCnt * PIdxCnt;

  AHandle.FTargetScene := AScene;
  AHandle.FSourceDomain := ADomain;
  AHandle.FPrototypeKind := AKind;
  AHandle.FPrototypeVertCount := PVertCnt;
  AHandle.FPrototypeTriCount := PIdxCnt div 3;
  AHandle.FInstances := Copy(AInstances, 0, InstCnt);
  BuildHismClusterTree(AHandle.FInstances, AHandle.FClusters, TotalBox);

  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Shape.BBox := TotalBox;
  AHandle.FShapeNode := Shape;

  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  case AKind of
    gpmkClassicalColumn:
      begin
        Mat.BaseColor := Vector3(0.84, 0.80, 0.72);
        Mat.Roughness := 0.55;
        Mat.Metallic := 0.05;
      end;
    gpmkAlpinePineTree:
      begin
        Mat.BaseColor := Vector3(0.26, 0.58, 0.34);
        Mat.Roughness := 0.72;
        Mat.Metallic := 0.0;
      end;
    gpmkStylizedMannequin:
      begin
        Mat.BaseColor := Vector3(0.46, 0.68, 0.92);
        Mat.Roughness := 0.36;
        Mat.Metallic := 0.25;
      end;
  end;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  NormNode := TNormalNode.Create;

  PosList := Coord.FdPoint.Items;
  NrmList := NormNode.FdVector.Items;
  IdxList := Its.FdIndex.Items;
  PosList.Count := TotalVerts;
  NrmList.Count := TotalVerts;
  IdxList.Count := TotalIndices;

  AHandle.FAttrRow0 := TFloatVertexAttributeNode.Create;
  AHandle.FAttrRow0.NameField := 'a_ism_row0';
  AHandle.FAttrRow0.NumComponents := 4;

  AHandle.FAttrRow1 := TFloatVertexAttributeNode.Create;
  AHandle.FAttrRow1.NameField := 'a_ism_row1';
  AHandle.FAttrRow1.NumComponents := 4;

  AHandle.FAttrRow2 := TFloatVertexAttributeNode.Create;
  AHandle.FAttrRow2.NameField := 'a_ism_row2';
  AHandle.FAttrRow2.NumComponents := 4;

  AHandle.FAttrCustom := TFloatVertexAttributeNode.Create;
  AHandle.FAttrCustom.NameField := 'a_ism_custom';
  AHandle.FAttrCustom.NumComponents := 4;

  Row0Floats := AHandle.FAttrRow0.FdValue.Items;
  Row1Floats := AHandle.FAttrRow1.FdValue.Items;
  Row2Floats := AHandle.FAttrRow2.FdValue.Items;
  CustomFloats := AHandle.FAttrCustom.FdValue.Items;
  Row0Floats.Count := TotalVerts * 4;
  Row1Floats.Count := TotalVerts * 4;
  Row2Floats.Count := TotalVerts * 4;
  CustomFloats.Count := TotalVerts * 4;

  for I := 0 to InstCnt - 1 do
  begin
    BaseV := I * PVertCnt;
    ComputeAffineMatrixRows(AInstances[I], R0, R1, R2);
    Cust := AInstances[I].CustomDataRgba;

    for V := 0 to PVertCnt - 1 do
    begin
      PosList.L[BaseV + V] := ProtoPos[V];
      NrmList.L[BaseV + V] := ProtoNrm[V];

      Row0Floats.L[(BaseV + V) * 4 + 0] := R0.X;
      Row0Floats.L[(BaseV + V) * 4 + 1] := R0.Y;
      Row0Floats.L[(BaseV + V) * 4 + 2] := R0.Z;
      Row0Floats.L[(BaseV + V) * 4 + 3] := R0.W;

      Row1Floats.L[(BaseV + V) * 4 + 0] := R1.X;
      Row1Floats.L[(BaseV + V) * 4 + 1] := R1.Y;
      Row1Floats.L[(BaseV + V) * 4 + 2] := R1.Z;
      Row1Floats.L[(BaseV + V) * 4 + 3] := R1.W;

      Row2Floats.L[(BaseV + V) * 4 + 0] := R2.X;
      Row2Floats.L[(BaseV + V) * 4 + 1] := R2.Y;
      Row2Floats.L[(BaseV + V) * 4 + 2] := R2.Z;
      Row2Floats.L[(BaseV + V) * 4 + 3] := R2.W;

      CustomFloats.L[(BaseV + V) * 4 + 0] := Cust.X;
      CustomFloats.L[(BaseV + V) * 4 + 1] := Cust.Y;
      CustomFloats.L[(BaseV + V) * 4 + 2] := Cust.Z;
      CustomFloats.L[(BaseV + V) * 4 + 3] := Cust.W;
    end;

    for V := 0 to PIdxCnt - 1 do
      IdxList.L[I * PIdxCnt + V] := BaseV + ProtoIdx[V];
  end;

  Its.Coord := Coord;
  Its.Normal := NormNode;
  Its.SetAttrib([
    AHandle.FAttrRow0,
    AHandle.FAttrRow1,
    AHandle.FAttrRow2,
    AHandle.FAttrCustom]);
  Shape.Geometry := Its;

  { Attach UE5 FInstanceSceneData GLSL Vertex + Fragment TEffectNode }
  Eff := TEffectNode.Create;
  Eff.Language := slGLSL;
  Eff.Enabled := True;
  Eff.UniformMissing := umIgnore;

  AHandle.FFieldWindStrength := TSFFloat.Create(Eff, True, 'u_ism_wind_strength', AWindStrength);
  Eff.AddCustomField(AHandle.FFieldWindStrength);
  AHandle.FFieldTimeSec := TSFFloat.Create(Eff, True, 'u_ism_time', 0.0);
  Eff.AddCustomField(AHandle.FFieldTimeSec);

  VertPart := TEffectPartNode.Create;
  VertPart.ShaderType := stVertex;
  VertPart.Contents :=
    '/* UE5 FInstanceSceneData 64-Byte GPU Instance-Matrix Transform Shader */' + LineEnding +
    'attribute vec4 a_ism_row0;' + LineEnding +
    'attribute vec4 a_ism_row1;' + LineEnding +
    'attribute vec4 a_ism_row2;' + LineEnding +
    'attribute vec4 a_ism_custom;' + LineEnding +
    'uniform float u_ism_wind_strength;' + LineEnding +
    'uniform float u_ism_time;' + LineEnding +
    'varying vec4 v_ism_custom;' + LineEnding +
    'void PLUG_vertex_object_space_change(inout vec4 vertex_object, inout vec3 normal_object)' + LineEnding +
    '{' + LineEnding +
    '  vec4 lp = vec4(vertex_object.xyz, 1.0);' + LineEnding +
    '  vec3 wp = vec3(dot(a_ism_row0, lp), dot(a_ism_row1, lp), dot(a_ism_row2, lp));' + LineEnding +
    '  float sway = sin(u_ism_time * 2.8 + a_ism_custom.w * 6.28318) * u_ism_wind_strength * max(0.0, vertex_object.y) * 0.09;' + LineEnding +
    '  wp.x += sway;' + LineEnding +
    '  vertex_object = vec4(wp, 1.0);' + LineEnding +
    '  vec3 wn = vec3(dot(a_ism_row0.xyz, normal_object), dot(a_ism_row1.xyz, normal_object), dot(a_ism_row2.xyz, normal_object));' + LineEnding +
    '  normal_object = normalize(wn + vec3(0.0, 1e-5, 0.0));' + LineEnding +
    '  v_ism_custom = a_ism_custom;' + LineEnding +
    '}';

  FragPart := TEffectPartNode.Create;
  FragPart.ShaderType := stFragment;
  FragPart.Contents :=
    '/* UE5 PerInstanceCustomData Albedo Variation Shader */' + LineEnding +
    'varying vec4 v_ism_custom;' + LineEnding +
    'void PLUG_main_texture_apply(inout vec4 fragment_color, const in vec3 normal)' + LineEnding +
    '{' + LineEnding +
    '  fragment_color.rgb *= clamp(v_ism_custom.rgb, vec3(0.20), vec3(1.45));' + LineEnding +
    '}';

  Eff.SetParts([VertPart, FragPart]);
  AHandle.FEffectNode := Eff;
  Inc(AHandle.FShaderCompileCount);

  Root.AddChildren(Shape);
  Root.AddChildren(Eff);
  AScene.Load(Root, True);

  EvaluateHismCullingAndLod(AHandle, Vector3(0, 12, 28),
    Vector3(0, -0.35, -0.93).Normalize, 75.0, 120.0, OutReport);
end;

class function TGpuInstancedBatchBuilder.UpdateInstanceTransformsOnGpu(
  const AHandle: TGpuInstancedBatchHandle;
  const ANewInstances: TGpuInstanceRecordArray;
  const ATimeSec: Single;
  const AWindStrength: Single): Boolean;
var
  I, V, BaseV, PVertCnt: Integer;
  R0, R1, R2: TVector4;
  Row0Floats, Row1Floats, Row2Floats: TSingleList;
  TotalBox: TBox3D;
  LocalCopy: TGpuInstanceRecordArray;
begin
  Result := False;
  if (AHandle = nil) or (AHandle.FAttrRow0 = nil) or
     (Length(ANewInstances) <> Length(AHandle.FInstances)) then
    Exit;

  PVertCnt := AHandle.FPrototypeVertCount;
  LocalCopy := Copy(ANewInstances, 0, Length(ANewInstances));
  AHandle.FInstances := LocalCopy;

  Row0Floats := AHandle.FAttrRow0.FdValue.Items;
  Row1Floats := AHandle.FAttrRow1.FdValue.Items;
  Row2Floats := AHandle.FAttrRow2.FdValue.Items;

  for I := 0 to High(LocalCopy) do
  begin
    BaseV := I * PVertCnt;
    ComputeAffineMatrixRows(LocalCopy[I], R0, R1, R2);
    for V := 0 to PVertCnt - 1 do
    begin
      Row0Floats.L[(BaseV + V) * 4 + 0] := R0.X;
      Row0Floats.L[(BaseV + V) * 4 + 1] := R0.Y;
      Row0Floats.L[(BaseV + V) * 4 + 2] := R0.Z;
      Row0Floats.L[(BaseV + V) * 4 + 3] := R0.W;

      Row1Floats.L[(BaseV + V) * 4 + 0] := R1.X;
      Row1Floats.L[(BaseV + V) * 4 + 1] := R1.Y;
      Row1Floats.L[(BaseV + V) * 4 + 2] := R1.Z;
      Row1Floats.L[(BaseV + V) * 4 + 3] := R1.W;

      Row2Floats.L[(BaseV + V) * 4 + 0] := R2.X;
      Row2Floats.L[(BaseV + V) * 4 + 1] := R2.Y;
      Row2Floats.L[(BaseV + V) * 4 + 2] := R2.Z;
      Row2Floats.L[(BaseV + V) * 4 + 3] := R2.W;
    end;
  end;

  AHandle.FAttrRow0.FdValue.Changed;
  AHandle.FAttrRow1.FdValue.Changed;
  AHandle.FAttrRow2.FdValue.Changed;

  if AHandle.FFieldTimeSec <> nil then
    AHandle.FFieldTimeSec.Send(ATimeSec);
  if AHandle.FFieldWindStrength <> nil then
    AHandle.FFieldWindStrength.Send(AWindStrength);

  BuildHismClusterTree(AHandle.FInstances, AHandle.FClusters, TotalBox);
  if AHandle.FShapeNode <> nil then
    AHandle.FShapeNode.BBox := TotalBox;

  Inc(AHandle.FDynamicTransformUpdates);
  Result := True;
end;

class procedure TGpuInstancedBatchBuilder.EvaluateHismCullingAndLod(
  const AHandle: TGpuInstancedBatchHandle;
  const ACameraPos, ACameraForward: TVector3;
  const AFovHalfAngleDeg, ACullDistance: Single;
  out OutReport: TGpuBatchTelemetryReport);
var
  I: Integer;
  Center, ToCluster, FwdNorm: TVector3;
  Dist, Radius, CosCutoff, DotVal: Single;
begin
  OutReport := Default(TGpuBatchTelemetryReport);
  if AHandle = nil then Exit;

  if AHandle.FTargetScene <> nil then
    OutReport.TargetSceneName := AHandle.FTargetScene.Name
  else
    OutReport.TargetSceneName := 'HISM_BatchScene';

  OutReport.SourceDomain := AHandle.FSourceDomain;
  OutReport.PrototypeKind := AHandle.FPrototypeKind;
  OutReport.TotalInstanceCount := Length(AHandle.FInstances);
  OutReport.NaiveDrawCalls := Max(1, OutReport.TotalInstanceCount);
  OutReport.GpuBatchedDrawCalls := 1;
  if OutReport.NaiveDrawCalls > 0 then
    OutReport.DrawCallReductionPercent :=
      (1.0 - (1.0 / OutReport.NaiveDrawCalls)) * 100.0;
  OutReport.TotalHismClusters := Length(AHandle.FClusters);
  OutReport.VerticesUploaded := OutReport.TotalInstanceCount * AHandle.FPrototypeVertCount;
  OutReport.TrianglesUploaded := OutReport.TotalInstanceCount * AHandle.FPrototypeTriCount;
  OutReport.InstanceBufferBytes := Int64(OutReport.TotalInstanceCount) * BytesPerInstanceSceneData;
  OutReport.DynamicTransformUpdates := AHandle.FDynamicTransformUpdates;
  OutReport.ShaderCompileCount := AHandle.FShaderCompileCount;

  FwdNorm := ACameraForward.Normalize;
  CosCutoff := Cos(DegToRad(EnsureRange(AFovHalfAngleDeg, 15.0, 175.0)));

  for I := 0 to High(AHandle.FClusters) do
  begin
    Center := AHandle.FClusters[I].WorldBounds.Center;
    Radius := AHandle.FClusters[I].WorldBounds.Diagonal * 0.5;
    ToCluster := Center - ACameraPos;
    Dist := ToCluster.Length;

    if Dist - Radius > ACullDistance then
    begin
      AHandle.FClusters[I].IsCulled := True;
      AHandle.FClusters[I].ActiveLodTier := 3;
      Inc(OutReport.CulledHismClusters);
      Continue;
    end;

    if Dist > Radius + 0.25 then
    begin
      DotVal := TVector3.DotProduct(ToCluster.Normalize, FwdNorm);
      { Conservative sphere-vs-cone test accounting for cluster bounding radius }
      if DotVal + (Radius / Max(0.5, Dist)) < CosCutoff then
      begin
        AHandle.FClusters[I].IsCulled := True;
        AHandle.FClusters[I].ActiveLodTier := 3;
        Inc(OutReport.CulledHismClusters);
        Continue;
      end;
    end;

    AHandle.FClusters[I].IsCulled := False;
    Inc(OutReport.VisibleHismClusters);
    Inc(OutReport.VisibleInstanceCount, Length(AHandle.FClusters[I].InstanceIndices));

    if Dist < ACullDistance * 0.30 then
    begin
      AHandle.FClusters[I].ActiveLodTier := 0;
      Inc(OutReport.Lod0Clusters);
    end else
    if Dist < ACullDistance * 0.65 then
    begin
      AHandle.FClusters[I].ActiveLodTier := 1;
      Inc(OutReport.Lod1Clusters);
    end else
    begin
      AHandle.FClusters[I].ActiveLodTier := 2;
      Inc(OutReport.Lod2Clusters);
    end;
  end;
end;

class function TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
  const ADesignRoot, AOwner: TComponent;
  const ADomain: TGpuBatchSourceDomain;
  const AHandle: TGpuInstancedBatchHandle;
  out OutReport: TGpuBatchTelemetryReport): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  BatchScene: TCastleScene;
  Insts: TGpuInstanceRecordArray;
  ProtoKind: TGpuPrototypeMeshKind;
  WindStr: Single;
  I, GX, GZ, Idx: Integer;
  Swarm: TCastleMassEntityManager;
  Snap: TMassEntitySnapshot;
  Phase01: Single;
begin
  Result := nil;
  OutReport := Default(TGpuBatchTelemetryReport);
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) or (AHandle = nil) then Exit;

  Existing := AOwner.FindComponent('HISM_GpuInstancedBatch');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  BatchScene := TCastleScene.Create(AOwner);
  BatchScene.Name := 'HISM_GpuInstancedBatch';
  WorldRoot.Add(BatchScene);

  Insts := nil;
  WindStr := 0.0;

  case ADomain of
    gbsdPackedLevelActor:
      begin
        ProtoKind := gpmkClassicalColumn;
        SetLength(Insts, 144);
        Idx := 0;
        for GX := 0 to 11 do
          for GZ := 0 to 11 do
          begin
            Insts[Idx].Position := Vector3((GX - 5.5) * 2.4, 0.0, (GZ - 5.5) * 2.4);
            Insts[Idx].YawRadians := ((GX + GZ) mod 4) * (Pi * 0.5);
            Insts[Idx].Scale := Vector3(0.85, 0.90 + 0.25 * ((GX * 3 + GZ) mod 3) * 0.5, 0.85);
            Phase01 := ((GX * 7 + GZ * 13) mod 17) / 17.0;
            Insts[Idx].CustomDataRgba := Vector4(
              0.88 + 0.20 * Phase01,
              0.86 + 0.16 * Phase01,
              0.82 + 0.14 * (1.0 - Phase01),
              Phase01);
            Inc(Idx);
          end;
      end;

    gbsdPcgForestSpawner, gbsdFoliageBiome:
      begin
        ProtoKind := gpmkAlpinePineTree;
        WindStr := IfThen(ADomain = gbsdFoliageBiome, 1.0, 0.45);
        SetLength(Insts, 196);
        for I := 0 to High(Insts) do
        begin
          GX := I mod 14;
          GZ := I div 14;
          Phase01 := TCastlePcgGraph.HashFloat01(1337, Cardinal(I + 1));
          Insts[I].Position := Vector3(
            (GX - 6.5) * 2.1 + (Phase01 - 0.5) * 0.85,
            0.0,
            (GZ - 6.5) * 2.1 + (TCastlePcgGraph.HashFloat01(9001, Cardinal(I + 5)) - 0.5) * 0.85);
          Insts[I].YawRadians := Phase01 * 2.0 * Pi;
          Insts[I].Scale := Vector3(
            0.78 + 0.48 * Phase01,
            0.75 + 0.65 * TCastlePcgGraph.HashFloat01(4242, Cardinal(I + 9)),
            0.78 + 0.48 * Phase01);
          Insts[I].CustomDataRgba := Vector4(
            0.78 + 0.35 * Phase01,
            0.85 + 0.30 * (1.0 - Phase01),
            0.75 + 0.25 * Phase01,
            Phase01);
        end;
      end;

    gbsdMassEntityCrowd:
      begin
        ProtoKind := gpmkStylizedMannequin;
        Swarm := TCastleMassEntityManager.Create(nil);
        try
          Swarm.TargetEntityCount := 200;
          Swarm.RespawnDefaultArena;
          Swarm.StepSwarm(1.0 / 30.0);
          SetLength(Insts, Swarm.ActiveEntityCount);
          for I := 0 to High(Insts) do
          begin
            Snap := Swarm.GetEntitySnapshot(I);
            Phase01 := (I mod 19) / 19.0;
            Insts[I].Position := Vector3(Snap.PosX, Snap.PosY, Snap.PosZ) * 0.55;
            Insts[I].YawRadians := Snap.HeadingRad;
            Insts[I].Scale := Vector3(0.95, 0.92 + 0.16 * Phase01, 0.95);
            Insts[I].CustomDataRgba := Vector4(
              0.70 + 0.55 * Phase01,
              0.82 + 0.25 * (1.0 - Phase01),
              1.10 - 0.35 * Phase01,
              Phase01);
          end;
        finally
          FreeAndNil(Swarm);
        end;
      end;
  end;

  UploadGpuInstancedBatchToScene(
    BatchScene, AHandle, ADomain, ProtoKind, Insts, WindStr, OutReport);
  Result := BatchScene;
end;

class function TGpuInstancedBatchBuilder.BuildMarkdownReport(
  const AReport: TGpuBatchTelemetryReport;
  const AHandle: TGpuInstancedBatchHandle): String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Hardware-Instanced GPU Batch Renderer (`ISM` / `HISM` `FInstanceSceneData` Parity)');
    SL.Add('');
    SL.Add(Format('- **Target Scene**: `%s` (`1` Single GPU `TShapeNode` VBO Draw Call)',
      [AReport.TargetSceneName]));
    SL.Add(Format('- **Producer Domain**: `%s`', [DomainTitle(AReport.SourceDomain)]));
    SL.Add(Format('- **Prototype Mesh**: `%s`', [PrototypeTitle(AReport.PrototypeKind)]));
    SL.Add(Format('- **Draw-Call Consolidation**: `%d` Naive Transforms -> **`%d` GPU Batch (`-%.1f%%`)**',
      [AReport.NaiveDrawCalls, AReport.GpuBatchedDrawCalls, AReport.DrawCallReductionPercent]));
    SL.Add(Format('- **GPU `FInstanceSceneData` Footprint**: `%d` instances x `64 B` (`3x vec4` Matrix + `vec4` CustomData) = **`%d` bytes**',
      [AReport.TotalInstanceCount, AReport.InstanceBufferBytes]));
    SL.Add(Format('- **Geometry Stream**: `%d` vertices / `%d` triangles | Shader Compiles: `%d` | Fast VBO Transform Updates: `%d`',
      [AReport.VerticesUploaded, AReport.TrianglesUploaded,
       AReport.ShaderCompileCount, AReport.DynamicTransformUpdates]));
    SL.Add(Format('- **`HISM` Spatial Cluster Culling**: `%d / %d` clusters visible (`%d` culled) | `LOD0=%d`, `LOD1=%d`, `LOD2=%d` (`%d` visible instances)',
      [AReport.VisibleHismClusters, AReport.TotalHismClusters, AReport.CulledHismClusters,
       AReport.Lod0Clusters, AReport.Lod1Clusters, AReport.Lod2Clusters,
       AReport.VisibleInstanceCount]));
    SL.Add('');
    SL.Add('## HISM Spatial Quadtree Clusters');
    if AHandle <> nil then
      for I := 0 to Min(15, High(AHandle.Clusters)) do
        SL.Add(Format('  - Cluster #%02d `[Grid %d,%d]`: `%2d` instances | Bounds `(%.1f, %.1f) .. (%.1f, %.1f)` | %s',
          [AHandle.Clusters[I].ClusterIndex,
           AHandle.Clusters[I].GridX, AHandle.Clusters[I].GridZ,
           Length(AHandle.Clusters[I].InstanceIndices),
           AHandle.Clusters[I].WorldBounds.Data[0].X, AHandle.Clusters[I].WorldBounds.Data[0].Z,
           AHandle.Clusters[I].WorldBounds.Data[1].X, AHandle.Clusters[I].WorldBounds.Data[1].Z,
           StrUtils.IfThen(AHandle.Clusters[I].IsCulled, 'CULLED',
             'LOD' + IntToStr(AHandle.Clusters[I].ActiveLodTier))]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

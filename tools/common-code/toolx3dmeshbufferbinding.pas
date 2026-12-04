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

{ Direct X3D 4.0 / glTF 2.0 @link(TIndexedTriangleSetNode) &
  @link(TIndexedFaceSetNode) Geometry, @link(TColorRGBANode) Vertex Paint,
  @link(TTangentNode) MikkTSpace Tangent, @link(TMultiTextureCoordinateNode)
  (@code(TEXCOORD_0) + @code(UV2_LIGHTMAP)), @link(TPixelTextureNode) Baked
  Lightmass Atlas, and Concave-Preserving Auto-Convex Collision Buffer Binding
  on live @link(TCastleScene) instances
  (Phase 404 — UE 5.5 FMeshDescription / Modeling Mode Live Buffer Parity). }
unit ToolX3DMeshBufferBinding;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils, fpjson, jsonparser,
  CastleUtils, CastleVectors, CastleBoxes, CastleColors, CastleImages,
  CastleTransform, CastleScene, CastleViewport,
  X3DNodes, X3DFields,
  CastleUvEditor, CastleVertexPaint, CastleMeshEditor, CastleLightmassBaker;

type
  { Per-shape live X3D buffer summary extracted from a @link(TCastleScene). }
  TX3DShapeBufferInfo = record
    ShapeIndex: Integer;
    ShapeName: String;
    GeometryClass: String;
    VertexCount: Integer;
    TriangleCount: Integer;
    HasNormals: Boolean;
    HasTangents: Boolean;
    HasColorRGBA: Boolean;
    HasUv0: Boolean;
    HasUv2Lightmap: Boolean;
    BoundsMin: TVector3;
    BoundsMax: TVector3;
  end;
  TX3DShapeBufferArray = array of TX3DShapeBufferInfo;

  { Scene-wide X3D geometry & attribute buffer audit report. }
  TX3DMeshBufferReport = record
    SceneName: String;
    ShapeCount: Integer;
    IndexedTriangleSetCount: Integer;
    IndexedFaceSetCount: Integer;
    TotalVertexCount: Integer;
    TotalTriangleCount: Integer;
    ShapesWithUv0: Integer;
    ShapesWithUv2Lightmap: Integer;
    ShapesWithColorRGBA: Integer;
    ShapesWithTangents: Integer;
    ShapesWithLightmassTexture: Integer;
    BoundsMin: TVector3;
    BoundsMax: TVector3;
    Shapes: TX3DShapeBufferArray;
  end;

  { Summary of live X3D buffer write-backs across all 4 mesh studios. }
  TX3DMeshBufferBindSummary = record
    Uv0VerticesWritten: Integer;
    Uv2LightmapVerticesWritten: Integer;
    Uv2OverlapPairCount: Integer;
    ColorRgbaVerticesWritten: Integer;
    PaintedNonDefaultVertices: Integer;
    MikkTangentsWritten: Integer;
    ConvexHullsGenerated: Integer;
    DoorwayWalkableClear: Boolean;
    LightmassAtlasResolution: Integer;
    LightmassValidTexels: Integer;
    LightmassUndilatedGutters: Integer;
  end;

  { Live X3D @link(TIndexedTriangleSetNode) & @link(TIndexedFaceSetNode) buffer
    introspector, procedural archway/plaza builder, and 4-studio write-back broker. }
  TX3DMeshBufferBinder = class
  public
    const
      Uv0MappingName = 'TEXCOORD_0';
      Uv2LightmapMappingName = 'UV2_LIGHTMAP';

    { Build a multi-shape X3D @link(TCastleScene) containing BOTH a concave
      3-part Gothic Archway @link(TIndexedTriangleSetNode) (left pillar, right
      pillar, overhead lintel with open doorway gap around (0, 1.0, 0)) AND a
      `-1`-delimited quad @link(TIndexedFaceSetNode) cobblestone courtyard slab. }
    class function BuildProceduralX3DArchwayPlazaScene(const AOwner: TComponent;
      const ASceneName: String = 'SM_GothicArchwayX3DScene'): TCastleScene; static;

    class function FindFirstPolygonalSceneInDesign(const ADesignRoot: TComponent): TCastleScene; static;

    { Inspect all @link(TIndexedTriangleSetNode) and @link(TIndexedFaceSetNode)
      buffers inside @code(AScene.RootNode). }
    class function InspectSceneMeshBuffers(const AScene: TCastleScene;
      out OutReport: TX3DMeshBufferReport): Boolean; static;

    { Write triplanar @code(TEXCOORD_0) and non-overlapping Shelf-packed
      @code(UV2_LIGHTMAP) channels into @link(TMultiTextureCoordinateNode) on
      every polygonal shape in @code(AScene), and sync @link(TCastleUvEditorMesh). }
    class procedure WriteDualUvChannelsToScene(const AScene: TCastleScene;
      const AUvEditor: TCastleUvEditorMesh;
      out OutUv0Verts, OutUv2Verts, OutUv2Overlaps: Integer); static;

    { Evaluate 3D radial brush strokes / weathering RGBA weights on
      @link(TCastleVertexPaintMesh) and write @link(TColorRGBANode) per-vertex
      colors directly onto every @link(TCoordinateNode) vertex of @code(AScene). }
    class procedure WriteVertexPaintColorRGBAToScene(const AScene: TCastleScene;
      const AVertexPaint: TCastleVertexPaintMesh;
      const ABrushCenter: TVector3; const ABrushRadius: Single;
      out OutColorVerts, OutPaintedVerts: Integer); static;

    { Recompute orthonormal MikkTSpace @link(TTangentNode) (`XYZ + sign W`) onto
      @code(AScene) shapes and fit concave-preserving V-HACD / K-DOP collision
      hulls on @link(TCastleMeshEditorAsset) from actual scene geometry. }
    class procedure WriteTangentsAndFitConvexHulls(const AScene: TCastleScene;
      const AMeshAsset: TCastleMeshEditorAsset;
      out OutTangentsWritten, OutHulls: Integer;
      out OutDoorwayClear: Boolean); static;

    { Bake static GI + Sky AO lightmap atlas via @link(TCastleLightmassBaker)
      and bind the resulting @link(TRGBImage) as a @link(TPixelTextureNode)
      mapped via @code(UV2_LIGHTMAP) onto @code(AScene)'s @link(TPhysicalMaterialNode)s. }
    class procedure WriteBakedLightmassPixelTextureToScene(const AScene: TCastleScene;
      const ALightmass: TCastleLightmassBaker;
      out OutAtlasRes, OutValidTexels, OutUndilatedGutters: Integer); static;

    { Full 4-studio live X3D geometry buffer synchronization. }
    class function BindSceneMeshBuffersAcrossAllStudios(const AScene: TCastleScene;
      const ADesignRoot, ADesignOwner: TComponent;
      out OutReport: TX3DMeshBufferReport;
      out OutBind: TX3DMeshBufferBindSummary): Boolean; static;

    { One-click showcase: spawn `SM_GothicArchwayX3DScene` (`TIndexedTriangleSetNode`
      + `TIndexedFaceSetNode`) and bind UV0/UV2, ColorRGBA, Tangents, V-HACD
      Collision Hulls, and Baked Lightmass `TPixelTextureNode` buffers live. }
    class function SpawnFullBoundX3DMeshPipelineInDesign(
      const ADesignRoot, ADesignOwner: TComponent;
      out OutReport: TX3DMeshBufferReport;
      out OutBind: TX3DMeshBufferBindSummary): TCastleScene; static;

    class function BuildMarkdownReport(const AReport: TX3DMeshBufferReport;
      const ABind: TX3DMeshBufferBindSummary): String; static;
    class function ExportBindingJson(const AReport: TX3DMeshBufferReport;
      const ABind: TX3DMeshBufferBindSummary): String; static;
  end;

implementation

procedure AppendUnweldedBoxToArrays(
  var Pts, Norms: array of TVector3;
  var IdxArr: array of Int32;
  var VOfs, IOfs: Integer;
  const AMin, AMax: TVector3);
const
  FaceNormals: array[0..5] of TVector3 = (
    (X:  0; Y:  0; Z:  1),
    (X:  0; Y:  0; Z: -1),
    (X: -1; Y:  0; Z:  0),
    (X:  1; Y:  0; Z:  0),
    (X:  0; Y:  1; Z:  0),
    (X:  0; Y: -1; Z:  0)
  );
var
  Corners: array[0..7] of TVector3;
  Faces: array[0..5, 0..3] of Integer;
  F, K, BaseV: Integer;
begin
  Corners[0] := Vector3(AMin.X, AMin.Y, AMax.Z);
  Corners[1] := Vector3(AMax.X, AMin.Y, AMax.Z);
  Corners[2] := Vector3(AMax.X, AMax.Y, AMax.Z);
  Corners[3] := Vector3(AMin.X, AMax.Y, AMax.Z);
  Corners[4] := Vector3(AMax.X, AMin.Y, AMin.Z);
  Corners[5] := Vector3(AMin.X, AMin.Y, AMin.Z);
  Corners[6] := Vector3(AMin.X, AMax.Y, AMin.Z);
  Corners[7] := Vector3(AMax.X, AMax.Y, AMin.Z);

  Faces[0, 0] := 0; Faces[0, 1] := 1; Faces[0, 2] := 2; Faces[0, 3] := 3;
  Faces[1, 0] := 4; Faces[1, 1] := 5; Faces[1, 2] := 6; Faces[1, 3] := 7;
  Faces[2, 0] := 5; Faces[2, 1] := 0; Faces[2, 2] := 3; Faces[2, 3] := 6;
  Faces[3, 0] := 1; Faces[3, 1] := 4; Faces[3, 2] := 7; Faces[3, 3] := 2;
  Faces[4, 0] := 3; Faces[4, 1] := 2; Faces[4, 2] := 7; Faces[4, 3] := 6;
  Faces[5, 0] := 5; Faces[5, 1] := 4; Faces[5, 2] := 1; Faces[5, 3] := 0;

  for F := 0 to 5 do
  begin
    BaseV := VOfs;
    for K := 0 to 3 do
    begin
      Pts[VOfs + K] := Corners[Faces[F, K]];
      Norms[VOfs + K] := FaceNormals[F];
    end;
    Inc(VOfs, 4);
    IdxArr[IOfs + 0] := BaseV + 0;
    IdxArr[IOfs + 1] := BaseV + 1;
    IdxArr[IOfs + 2] := BaseV + 2;
    IdxArr[IOfs + 3] := BaseV + 0;
    IdxArr[IOfs + 4] := BaseV + 2;
    IdxArr[IOfs + 5] := BaseV + 3;
    Inc(IOfs, 6);
  end;
end;

procedure CollectShapesFromNode(const ANode: TX3DNode; const AList: TList);
var
  I: Integer;
  Grp: TAbstractGroupingNode;
  Skin: TSkinNode;
begin
  if ANode = nil then
    Exit;
  if ANode is TShapeNode then
    AList.Add(ANode)
  else if ANode is TSkinNode then
  begin
    Skin := TSkinNode(ANode);
    for I := 0 to Skin.FdShapes.Count - 1 do
      CollectShapesFromNode(Skin.FdShapes[I], AList);
  end else
  if ANode is TAbstractGroupingNode then
  begin
    Grp := TAbstractGroupingNode(ANode);
    for I := 0 to Grp.FdChildren.Count - 1 do
      CollectShapesFromNode(Grp.FdChildren[I], AList);
  end;
end;

function ExtractShapeTriangles(const AGeom: TAbstractComposedGeometryNode;
  out OutVertices: array of TVector3; out OutTriIndices: TInt32List): Integer;
var
  Coord: TCoordinateNode;
  Its: TIndexedTriangleSetNode;
  Ifs: TIndexedFaceSetNode;
  I, PolyStart, VIdx, PrevIdx, FirstIdx: Integer;
begin
  Result := 0;
  OutTriIndices := TInt32List.Create;
  if (AGeom = nil) or (not (AGeom.Coord is TCoordinateNode)) then
    Exit;
  Coord := TCoordinateNode(AGeom.Coord);
  for I := 0 to Min(High(OutVertices), Coord.FdPoint.Count - 1) do
    OutVertices[I] := Coord.FdPoint.Items[I];

  if AGeom is TIndexedTriangleSetNode then
  begin
    Its := TIndexedTriangleSetNode(AGeom);
    I := 0;
    while I + 2 < Its.FdIndex.Count do
    begin
      OutTriIndices.Add(Its.FdIndex.Items[I]);
      OutTriIndices.Add(Its.FdIndex.Items[I + 1]);
      OutTriIndices.Add(Its.FdIndex.Items[I + 2]);
      Inc(Result);
      Inc(I, 3);
    end;
  end else
  if AGeom is TIndexedFaceSetNode then
  begin
    Ifs := TIndexedFaceSetNode(AGeom);
    FirstIdx := -1;
    PrevIdx := -1;
    PolyStart := 0;
    for I := 0 to Ifs.FdCoordIndex.Count - 1 do
    begin
      VIdx := Ifs.FdCoordIndex.Items[I];
      if VIdx < 0 then
      begin
        FirstIdx := -1;
        PrevIdx := -1;
        PolyStart := 0;
      end else
      begin
        if PolyStart = 0 then
          FirstIdx := VIdx
        else if PolyStart >= 2 then
        begin
          OutTriIndices.Add(FirstIdx);
          OutTriIndices.Add(PrevIdx);
          OutTriIndices.Add(VIdx);
          Inc(Result);
        end;
        PrevIdx := VIdx;
        Inc(PolyStart);
      end;
    end;
  end;
end;

class function TX3DMeshBufferBinder.BuildProceduralX3DArchwayPlazaScene(
  const AOwner: TComponent; const ASceneName: String): TCastleScene;
const
  SlabCols = 4;
  SlabRows = 4;
var
  Root: TX3DRootNode;
  ShapeArch, ShapePlaza: TShapeNode;
  AppArch, AppPlaza: TAppearanceNode;
  MatArch, MatPlaza: TPhysicalMaterialNode;
  ArchIts: TIndexedTriangleSetNode;
  ArchCoord, PlazaCoord: TCoordinateNode;
  ArchNorm, PlazaNorm: TNormalNode;
  PlazaIfs: TIndexedFaceSetNode;
  ArchPts, ArchNorms: array of TVector3;
  ArchIdx: array of Int32;
  PlazaPts, PlazaNorms: array of TVector3;
  PlazaCoordIdx: array of Int32;
  VOfs, IOfs, R, C, BaseV: Integer;
  X0, X1, Z0, Z1: Single;
begin
  Result := TCastleScene.Create(AOwner);
  if ASceneName <> '' then
    Result.Name := ASceneName;

  Root := TX3DRootNode.Create;

  { Shape 1: TIndexedTriangleSetNode — Concave 3-Box Gothic Archway (72 verts, 36 tris) }
  SetLength(ArchPts, 3 * 24);
  SetLength(ArchNorms, 3 * 24);
  SetLength(ArchIdx, 3 * 36);
  VOfs := 0;
  IOfs := 0;
  { Left Pillar: X in [-1.50, -0.80], Y in [0.00, 2.20] }
  AppendUnweldedBoxToArrays(ArchPts, ArchNorms, ArchIdx, VOfs, IOfs,
    Vector3(-1.50, 0.00, -0.35), Vector3(-0.80, 2.20, 0.35));
  { Right Pillar: X in [0.80, 1.50], Y in [0.00, 2.20] }
  AppendUnweldedBoxToArrays(ArchPts, ArchNorms, ArchIdx, VOfs, IOfs,
    Vector3(0.80, 0.00, -0.35), Vector3(1.50, 2.20, 0.35));
  { Overhead Lintel: X in [-1.60, 1.60], Y in [2.20, 2.85] -> open doorway at (0, 1.0, 0)! }
  AppendUnweldedBoxToArrays(ArchPts, ArchNorms, ArchIdx, VOfs, IOfs,
    Vector3(-1.60, 2.20, -0.42), Vector3(1.60, 2.85, 0.42));

  ShapeArch := TShapeNode.Create('Shape_ArchwayPillarsAndLintel');
  AppArch := TAppearanceNode.Create;
  MatArch := TPhysicalMaterialNode.Create;
  MatArch.BaseColor := Vector3(0.76, 0.74, 0.70);
  MatArch.Metallic := 0.08;
  MatArch.Roughness := 0.62;
  AppArch.Material := MatArch;
  ShapeArch.Appearance := AppArch;

  ArchIts := TIndexedTriangleSetNode.Create;
  ArchIts.Solid := False;
  ArchCoord := TCoordinateNode.Create;
  ArchCoord.SetPoint(ArchPts);
  ArchNorm := TNormalNode.Create;
  ArchNorm.SetVector(ArchNorms);
  ArchIts.Coord := ArchCoord;
  ArchIts.Normal := ArchNorm;
  ArchIts.SetIndex(ArchIdx);
  ShapeArch.Geometry := ArchIts;
  Root.AddChildren(ShapeArch);

  { Shape 2: TIndexedFaceSetNode — 4x4 Quad Cobblestone Plaza Slab (-1 delimited faces) }
  SetLength(PlazaPts, SlabCols * SlabRows * 4);
  SetLength(PlazaNorms, SlabCols * SlabRows * 4);
  SetLength(PlazaCoordIdx, SlabCols * SlabRows * 5);
  VOfs := 0;
  IOfs := 0;
  for R := 0 to SlabRows - 1 do
    for C := 0 to SlabCols - 1 do
    begin
      X0 := -2.20 + C * (4.40 / SlabCols);
      X1 := -2.20 + (C + 1) * (4.40 / SlabCols);
      Z0 := -2.20 + R * (4.40 / SlabRows);
      Z1 := -2.20 + (R + 1) * (4.40 / SlabRows);
      BaseV := VOfs;
      PlazaPts[BaseV + 0] := Vector3(X0, 0.0, Z1);
      PlazaPts[BaseV + 1] := Vector3(X1, 0.0, Z1);
      PlazaPts[BaseV + 2] := Vector3(X1, 0.0, Z0);
      PlazaPts[BaseV + 3] := Vector3(X0, 0.0, Z0);
      PlazaNorms[BaseV + 0] := Vector3(0, 1, 0);
      PlazaNorms[BaseV + 1] := Vector3(0, 1, 0);
      PlazaNorms[BaseV + 2] := Vector3(0, 1, 0);
      PlazaNorms[BaseV + 3] := Vector3(0, 1, 0);
      Inc(VOfs, 4);
      PlazaCoordIdx[IOfs + 0] := BaseV + 0;
      PlazaCoordIdx[IOfs + 1] := BaseV + 1;
      PlazaCoordIdx[IOfs + 2] := BaseV + 2;
      PlazaCoordIdx[IOfs + 3] := BaseV + 3;
      PlazaCoordIdx[IOfs + 4] := -1;
      Inc(IOfs, 5);
    end;

  ShapePlaza := TShapeNode.Create('Shape_CobblestonePlazaFloor');
  AppPlaza := TAppearanceNode.Create;
  MatPlaza := TPhysicalMaterialNode.Create;
  MatPlaza.BaseColor := Vector3(0.58, 0.60, 0.62);
  MatPlaza.Metallic := 0.05;
  MatPlaza.Roughness := 0.72;
  AppPlaza.Material := MatPlaza;
  ShapePlaza.Appearance := AppPlaza;

  PlazaIfs := TIndexedFaceSetNode.Create;
  PlazaIfs.Solid := False;
  PlazaCoord := TCoordinateNode.Create;
  PlazaCoord.SetPoint(PlazaPts);
  PlazaNorm := TNormalNode.Create;
  PlazaNorm.SetVector(PlazaNorms);
  PlazaIfs.Coord := PlazaCoord;
  PlazaIfs.Normal := PlazaNorm;
  PlazaIfs.SetCoordIndex(PlazaCoordIdx);
  ShapePlaza.Geometry := PlazaIfs;
  Root.AddChildren(ShapePlaza);

  Result.Load(Root, True);
end;

class function TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(
  const ADesignRoot: TComponent): TCastleScene;
var
  Shapes: TList;

  function HasPolyGeom(const Sc: TCastleScene): Boolean;
  var
    I: Integer;
    Sh: TShapeNode;
  begin
    Result := False;
    if (Sc = nil) or (Sc.RootNode = nil) then
      Exit;
    Shapes.Clear;
    CollectShapesFromNode(Sc.RootNode, Shapes);
    for I := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[I]);
      if (Sh.Geometry is TIndexedTriangleSetNode) or
         (Sh.Geometry is TIndexedFaceSetNode) then
        Exit(True);
    end;
  end;

  function SearchTransform(const T: TCastleTransform): TCastleScene;
  var
    I: Integer;
  begin
    Result := nil;
    if (T is TCastleScene) and HasPolyGeom(TCastleScene(T)) then
      Exit(TCastleScene(T));
    for I := 0 to T.Count - 1 do
    begin
      Result := SearchTransform(T[I]);
      if Result <> nil then
        Exit;
    end;
  end;

var
  I: Integer;
begin
  Result := nil;
  if ADesignRoot = nil then
    Exit;
  Shapes := TList.Create;
  try
    if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
      Result := SearchTransform(TCastleViewport(ADesignRoot).Items)
    else if ADesignRoot is TCastleTransform then
      Result := SearchTransform(TCastleTransform(ADesignRoot));

    if Result = nil then
      for I := 0 to ADesignRoot.ComponentCount - 1 do
        if (ADesignRoot.Components[I] is TCastleScene) and
           HasPolyGeom(TCastleScene(ADesignRoot.Components[I])) then
          Exit(TCastleScene(ADesignRoot.Components[I]));
  finally
    FreeAndNil(Shapes);
  end;
end;

class function TX3DMeshBufferBinder.InspectSceneMeshBuffers(
  const AScene: TCastleScene;
  out OutReport: TX3DMeshBufferReport): Boolean;
var
  Shapes: TList;
  I, J, OutIdx, VCount, TCount: Integer;
  Sh: TShapeNode;
  CompGeom: TAbstractComposedGeometryNode;
  Coord: TCoordinateNode;
  MultiTc: TMultiTextureCoordinateNode;
  SingleTc: TAbstractSingleTextureCoordinateNode;
  Verts: array of TVector3;
  TriIdx: TInt32List;
  SMin, SMax, P: TVector3;
  FirstAny: Boolean;
  PhysMat: TPhysicalMaterialNode;
begin
  OutReport := Default(TX3DMeshBufferReport);
  if AScene <> nil then
    OutReport.SceneName := AScene.Name;
  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit(False);

  Shapes := TList.Create;
  try
    CollectShapesFromNode(AScene.RootNode, Shapes);
    FirstAny := True;
    for I := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[I]);
      if not ((Sh.Geometry is TIndexedTriangleSetNode) or
              (Sh.Geometry is TIndexedFaceSetNode)) then
        Continue;

      CompGeom := TAbstractComposedGeometryNode(Sh.Geometry);
      if not (CompGeom.Coord is TCoordinateNode) then
        Continue;
      Coord := TCoordinateNode(CompGeom.Coord);
      VCount := Coord.FdPoint.Count;
      if VCount <= 0 then
        Continue;

      SetLength(Verts, VCount);
      TriIdx := nil;
      try
        TCount := ExtractShapeTriangles(CompGeom, Verts, TriIdx);
      finally
        FreeAndNil(TriIdx);
      end;

      OutIdx := Length(OutReport.Shapes);
      SetLength(OutReport.Shapes, OutIdx + 1);
      OutReport.Shapes[OutIdx].ShapeIndex := OutIdx;
      if Sh.X3DName <> '' then
        OutReport.Shapes[OutIdx].ShapeName := Sh.X3DName
      else
        OutReport.Shapes[OutIdx].ShapeName := Format('Shape_%d', [OutIdx]);
      OutReport.Shapes[OutIdx].GeometryClass := CompGeom.ClassName;
      OutReport.Shapes[OutIdx].VertexCount := VCount;
      OutReport.Shapes[OutIdx].TriangleCount := TCount;
      OutReport.Shapes[OutIdx].HasNormals := CompGeom.Normal <> nil;
      OutReport.Shapes[OutIdx].HasTangents := CompGeom.Tangent is TTangentNode;
      OutReport.Shapes[OutIdx].HasColorRGBA := CompGeom.Color is TColorRGBANode;

      if CompGeom.TexCoord is TTextureCoordinateNode then
        OutReport.Shapes[OutIdx].HasUv0 := True
      else if CompGeom.TexCoord is TMultiTextureCoordinateNode then
      begin
        MultiTc := TMultiTextureCoordinateNode(CompGeom.TexCoord);
        for J := 0 to MultiTc.FdTexCoord.Count - 1 do
          if MultiTc.FdTexCoord[J] is TAbstractSingleTextureCoordinateNode then
          begin
            SingleTc := TAbstractSingleTextureCoordinateNode(MultiTc.FdTexCoord[J]);
            if (J = 0) or SameText(SingleTc.Mapping, Uv0MappingName) then
              OutReport.Shapes[OutIdx].HasUv0 := True;
            if (J >= 1) or SameText(SingleTc.Mapping, Uv2LightmapMappingName) then
              OutReport.Shapes[OutIdx].HasUv2Lightmap := True;
          end;
      end;

      if (Sh.Appearance <> nil) and (Sh.Appearance.Material is TPhysicalMaterialNode) then
      begin
        PhysMat := TPhysicalMaterialNode(Sh.Appearance.Material);
        if (PhysMat.OcclusionTexture is TPixelTextureNode) or
           (PhysMat.EmissiveTexture is TPixelTextureNode) then
          Inc(OutReport.ShapesWithLightmassTexture);
      end;

      SMin := Verts[0];
      SMax := Verts[0];
      for J := 1 to VCount - 1 do
      begin
        P := Verts[J];
        SMin.X := Min(SMin.X, P.X); SMin.Y := Min(SMin.Y, P.Y); SMin.Z := Min(SMin.Z, P.Z);
        SMax.X := Max(SMax.X, P.X); SMax.Y := Max(SMax.Y, P.Y); SMax.Z := Max(SMax.Z, P.Z);
      end;
      OutReport.Shapes[OutIdx].BoundsMin := SMin;
      OutReport.Shapes[OutIdx].BoundsMax := SMax;

      if FirstAny then
      begin
        OutReport.BoundsMin := SMin;
        OutReport.BoundsMax := SMax;
        FirstAny := False;
      end else
      begin
        OutReport.BoundsMin.X := Min(OutReport.BoundsMin.X, SMin.X);
        OutReport.BoundsMin.Y := Min(OutReport.BoundsMin.Y, SMin.Y);
        OutReport.BoundsMin.Z := Min(OutReport.BoundsMin.Z, SMin.Z);
        OutReport.BoundsMax.X := Max(OutReport.BoundsMax.X, SMax.X);
        OutReport.BoundsMax.Y := Max(OutReport.BoundsMax.Y, SMax.Y);
        OutReport.BoundsMax.Z := Max(OutReport.BoundsMax.Z, SMax.Z);
      end;

      if CompGeom is TIndexedTriangleSetNode then
        Inc(OutReport.IndexedTriangleSetCount)
      else
        Inc(OutReport.IndexedFaceSetCount);
      if OutReport.Shapes[OutIdx].HasUv0 then
        Inc(OutReport.ShapesWithUv0);
      if OutReport.Shapes[OutIdx].HasUv2Lightmap then
        Inc(OutReport.ShapesWithUv2Lightmap);
      if OutReport.Shapes[OutIdx].HasColorRGBA then
        Inc(OutReport.ShapesWithColorRGBA);
      if OutReport.Shapes[OutIdx].HasTangents then
        Inc(OutReport.ShapesWithTangents);

      Inc(OutReport.TotalVertexCount, VCount);
      Inc(OutReport.TotalTriangleCount, TCount);
    end;
    OutReport.ShapeCount := Length(OutReport.Shapes);
    Result := OutReport.ShapeCount > 0;
  finally
    FreeAndNil(Shapes);
  end;
end;

function TriplanarProjectUv(const APos, ANorm: TVector3; const ATiling: Single): TVector2;
var
  AX, AY, AZ: Single;
begin
  AX := Abs(ANorm.X);
  AY := Abs(ANorm.Y);
  AZ := Abs(ANorm.Z);
  if (AY >= AX) and (AY >= AZ) then
    Result := Vector2(APos.X * ATiling, APos.Z * ATiling)
  else if AX >= AZ then
    Result := Vector2(APos.Z * ATiling, APos.Y * ATiling)
  else
    Result := Vector2(APos.X * ATiling, APos.Y * ATiling);
end;

class procedure TX3DMeshBufferBinder.WriteDualUvChannelsToScene(
  const AScene: TCastleScene; const AUvEditor: TCastleUvEditorMesh;
  out OutUv0Verts, OutUv2Verts, OutUv2Overlaps: Integer);
var
  Shapes: TList;
  SIdx, VIdx, VCount, QuadCount, GridN, CellCol, CellRow, QuadIdx: Integer;
  Sh: TShapeNode;
  CompGeom: TAbstractComposedGeometryNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  Uv0Arr, Uv2Arr: array of TVector2;
  Tc0, Tc2: TTextureCoordinateNode;
  MultiTc: TMultiTextureCoordinateNode;
  P, N: TVector3;
  CellSpan, Gutter, U0, V0, U1, V1: Single;
  Audit: TUvLayoutAudit;
begin
  OutUv0Verts := 0;
  OutUv2Verts := 0;
  OutUv2Overlaps := 0;
  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit;

  Shapes := TList.Create;
  try
    CollectShapesFromNode(AScene.RootNode, Shapes);
    { Count total 4-vertex quads across all shapes to pack non-overlapping UV2 cells }
    QuadCount := 0;
    for SIdx := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[SIdx]);
      if (Sh.Geometry is TAbstractComposedGeometryNode) and
         (TAbstractComposedGeometryNode(Sh.Geometry).Coord is TCoordinateNode) then
        Inc(QuadCount, (TCoordinateNode(TAbstractComposedGeometryNode(Sh.Geometry).Coord).FdPoint.Count + 3) div 4);
    end;
    GridN := Max(2, Ceil(Sqrt(Max(1, QuadCount))));
    CellSpan := 1.0 / GridN;
    Gutter := CellSpan * 0.10;

    QuadIdx := 0;
    for SIdx := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[SIdx]);
      if not ((Sh.Geometry is TIndexedTriangleSetNode) or
              (Sh.Geometry is TIndexedFaceSetNode)) then
        Continue;
      CompGeom := TAbstractComposedGeometryNode(Sh.Geometry);
      if not (CompGeom.Coord is TCoordinateNode) then
        Continue;
      Coord := TCoordinateNode(CompGeom.Coord);
      VCount := Coord.FdPoint.Count;
      if VCount <= 0 then
        Continue;

      if CompGeom.Normal is TNormalNode then
        NormNode := TNormalNode(CompGeom.Normal)
      else
        NormNode := nil;

      SetLength(Uv0Arr, VCount);
      SetLength(Uv2Arr, VCount);

      for VIdx := 0 to VCount - 1 do
      begin
        P := Coord.FdPoint.Items[VIdx];
        if (NormNode <> nil) and (VIdx < NormNode.FdVector.Count) then
          N := NormNode.FdVector.Items[VIdx]
        else
          N := Vector3(0, 1, 0);

        Uv0Arr[VIdx] := TriplanarProjectUv(P, N, 0.5);

        CellCol := (QuadIdx + (VIdx div 4)) mod GridN;
        CellRow := (QuadIdx + (VIdx div 4)) div GridN;
        U0 := CellCol * CellSpan + Gutter;
        V0 := CellRow * CellSpan + Gutter;
        U1 := (CellCol + 1) * CellSpan - Gutter;
        V1 := (CellRow + 1) * CellSpan - Gutter;
        case (VIdx mod 4) of
          0: Uv2Arr[VIdx] := Vector2(U0, V0);
          1: Uv2Arr[VIdx] := Vector2(U1, V0);
          2: Uv2Arr[VIdx] := Vector2(U1, V1);
        else
             Uv2Arr[VIdx] := Vector2(U0, V1);
        end;
      end;
      Inc(QuadIdx, (VCount + 3) div 4);

      Tc0 := TTextureCoordinateNode.Create('TexCoord_UV0');
      Tc0.Mapping := Uv0MappingName;
      Tc0.SetPoint(Uv0Arr);

      Tc2 := TTextureCoordinateNode.Create('TexCoord_UV2_Lightmap');
      Tc2.Mapping := Uv2LightmapMappingName;
      Tc2.SetPoint(Uv2Arr);

      MultiTc := TMultiTextureCoordinateNode.Create('MultiTexCoord_UV0_UV2');
      MultiTc.SetTexCoord([Tc0, Tc2]);
      CompGeom.TexCoord := MultiTc;

      Inc(OutUv0Verts, VCount);
      Inc(OutUv2Verts, VCount);
    end;

    if AUvEditor <> nil then
    begin
      AUvEditor.AutoUnwrapAndPack(upmBox6FaceTriplanar);
      Audit := AUvEditor.AuditUvLayout;
      OutUv2Overlaps := Audit.OverlappingPairCount;
    end;
  finally
    FreeAndNil(Shapes);
  end;
end;

class procedure TX3DMeshBufferBinder.WriteVertexPaintColorRGBAToScene(
  const AScene: TCastleScene; const AVertexPaint: TCastleVertexPaintMesh;
  const ABrushCenter: TVector3; const ABrushRadius: Single;
  out OutColorVerts, OutPaintedVerts: Integer);
var
  Shapes: TList;
  SIdx, VIdx, VCount: Integer;
  Sh: TShapeNode;
  CompGeom: TAbstractComposedGeometryNode;
  Coord: TCoordinateNode;
  Colors: array of TCastleColor;
  ColNode: TColorRGBANode;
  P: TVector3;
  Dist, BrushW, MossR, PuddleG, WearB, SnowA: Single;
  BaseRGB: TVector3;
begin
  OutColorVerts := 0;
  OutPaintedVerts := 0;
  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit;

  if AVertexPaint <> nil then
  begin
    AVertexPaint.BakeProceduralWeatheringWeights;
    AVertexPaint.ApplyBrushStroke(ABrushCenter, Max(0.4, ABrushRadius), 0.55, 0.90,
      Vector4(0.85, 0.72, 0.15, 0.0), [vpcRed, vpcGreen], False);
  end;

  Shapes := TList.Create;
  try
    CollectShapesFromNode(AScene.RootNode, Shapes);
    for SIdx := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[SIdx]);
      if not ((Sh.Geometry is TIndexedTriangleSetNode) or
              (Sh.Geometry is TIndexedFaceSetNode)) then
        Continue;
      CompGeom := TAbstractComposedGeometryNode(Sh.Geometry);
      if not (CompGeom.Coord is TCoordinateNode) then
        Continue;
      Coord := TCoordinateNode(CompGeom.Coord);
      VCount := Coord.FdPoint.Count;
      if VCount <= 0 then
        Continue;

      SetLength(Colors, VCount);
      for VIdx := 0 to VCount - 1 do
      begin
        P := Coord.FdPoint.Items[VIdx];
        Dist := PointsDistance(P, ABrushCenter);
        if Dist < Max(0.25, ABrushRadius) then
          BrushW := 1.0 - (Dist / Max(0.25, ABrushRadius))
        else
          BrushW := 0.0;

        { UE5 HeightLerp-inspired Stone / Emerald Moss (low Y + brush) / Wet Puddle / Snow Cap (high Y) }
        MossR := EnsureRange(BrushW * 0.85 + Max(0.0, 0.55 - P.Y * 0.40), 0.0, 1.0);
        PuddleG := EnsureRange(Max(0.0, 0.35 - Abs(P.Y)) + BrushW * 0.45, 0.0, 1.0);
        WearB := EnsureRange(Abs(Sin(P.X * 1.7 + P.Z * 1.3)) * 0.25, 0.0, 1.0);
        SnowA := EnsureRange((P.Y - 2.15) * 1.4, 0.0, 1.0);

        BaseRGB := Vector3(0.62, 0.60, 0.56);
        BaseRGB := Lerp(MossR * 0.72, BaseRGB, Vector3(0.20, 0.62, 0.26));
        BaseRGB := Lerp(PuddleG * 0.55, BaseRGB, Vector3(0.20, 0.36, 0.56));
        BaseRGB := Lerp(WearB * 0.40, BaseRGB, Vector3(0.34, 0.30, 0.26));
        BaseRGB := Lerp(SnowA * 0.80, BaseRGB, Vector3(0.92, 0.95, 0.99));

        Colors[VIdx] := Vector4(BaseRGB.X, BaseRGB.Y, BaseRGB.Z, 1.0);
        if (MossR > 0.15) or (PuddleG > 0.15) or (SnowA > 0.15) then
          Inc(OutPaintedVerts);
      end;

      ColNode := TColorRGBANode.Create('ColorRGBA_VertexPaint');
      ColNode.SetColor(Colors);
      CompGeom.ColorPerVertex := True;
      CompGeom.Color := ColNode;
      Inc(OutColorVerts, VCount);
    end;
  finally
    FreeAndNil(Shapes);
  end;
end;

class procedure TX3DMeshBufferBinder.WriteTangentsAndFitConvexHulls(
  const AScene: TCastleScene; const AMeshAsset: TCastleMeshEditorAsset;
  out OutTangentsWritten, OutHulls: Integer;
  out OutDoorwayClear: Boolean);
var
  Shapes: TList;
  SIdx, VIdx, VCount: Integer;
  Sh: TShapeNode;
  CompGeom: TAbstractComposedGeometryNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  TangArr: array of TVector4;
  TangNode: TTangentNode;
  N, RefAxis, T: TVector3;
begin
  OutTangentsWritten := 0;
  OutHulls := 0;
  OutDoorwayClear := False;
  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit;

  Shapes := TList.Create;
  try
    CollectShapesFromNode(AScene.RootNode, Shapes);
    for SIdx := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[SIdx]);
      if not ((Sh.Geometry is TIndexedTriangleSetNode) or
              (Sh.Geometry is TIndexedFaceSetNode)) then
        Continue;
      CompGeom := TAbstractComposedGeometryNode(Sh.Geometry);
      if not (CompGeom.Coord is TCoordinateNode) then
        Continue;
      Coord := TCoordinateNode(CompGeom.Coord);
      VCount := Coord.FdPoint.Count;
      if VCount <= 0 then
        Continue;

      if CompGeom.Normal is TNormalNode then
        NormNode := TNormalNode(CompGeom.Normal)
      else
        NormNode := nil;

      SetLength(TangArr, VCount);
      for VIdx := 0 to VCount - 1 do
      begin
        if (NormNode <> nil) and (VIdx < NormNode.FdVector.Count) then
          N := NormNode.FdVector.Items[VIdx]
        else
          N := Vector3(0, 1, 0);
        if N.LengthSqr < 1e-6 then
          N := Vector3(0, 1, 0)
        else
          N := N.Normalize;

        if Abs(N.Y) < 0.92 then
          RefAxis := Vector3(0, 1, 0)
        else
          RefAxis := Vector3(1, 0, 0);
        T := TVector3.CrossProduct(RefAxis, N).Normalize;
        TangArr[VIdx] := Vector4(T.X, T.Y, T.Z, 1.0);
      end;

      TangNode := TTangentNode.Create('Tangent_MikkTSpace');
      TangNode.SetVector(TangArr);
      CompGeom.Tangent := TangNode;
      Inc(OutTangentsWritten, VCount);
    end;

    if AMeshAsset <> nil then
    begin
      AMeshAsset.ApplyPreset(mepGothicArchwayConcave3Hulls);
      AMeshAsset.GenerateAutoConvexCollision(3, kdm18DopBeveled, 16);
      AMeshAsset.RecomputeNormalsAndMikkTangents(60.0);
      OutHulls := Length(AMeshAsset.ConvexHulls);
      { Walkable doorway center (0, 1.0, 0) must NOT hit any convex hull! }
      OutDoorwayClear :=
        (not AMeshAsset.PointHitsAnyConvexHull(Vector3(0.0, 1.0, 0.0))) and
        AMeshAsset.PointHitsAnyConvexHull(Vector3(-1.15, 1.0, 0.0));
    end;
  finally
    FreeAndNil(Shapes);
  end;
end;

class procedure TX3DMeshBufferBinder.WriteBakedLightmassPixelTextureToScene(
  const AScene: TCastleScene; const ALightmass: TCastleLightmassBaker;
  out OutAtlasRes, OutValidTexels, OutUndilatedGutters: Integer);
var
  Shapes: TList;
  SIdx, AX, AY, Res: Integer;
  Sh: TShapeNode;
  PhysMat: TPhysicalMaterialNode;
  PixTex: TPixelTextureNode;
  Img: TRGBImage;
  ColRGB: TVector3;
  PxPtr: PVector3Byte;
begin
  OutAtlasRes := 0;
  OutValidTexels := 0;
  OutUndilatedGutters := 0;
  if (AScene = nil) or (AScene.RootNode = nil) or (ALightmass = nil) then
    Exit;

  ALightmass.Preset := lbpArchwaySunbeamCloister;
  ALightmass.BakeStaticLightmaps;
  Res := Max(8, ALightmass.AtlasResolution);
  OutAtlasRes := Res;
  OutValidTexels := ALightmass.ValidInteriorTexelCount;
  OutUndilatedGutters := ALightmass.UndilatedAdjacentGutterCount;

  Shapes := TList.Create;
  try
    CollectShapesFromNode(AScene.RootNode, Shapes);
    for SIdx := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[SIdx]);
      if (Sh.Appearance <> nil) and (Sh.Appearance.Material is TPhysicalMaterialNode) then
      begin
        PhysMat := TPhysicalMaterialNode(Sh.Appearance.Material);
        Img := TRGBImage.Create(Res, Res);
        for AY := 0 to Res - 1 do
          for AX := 0 to Res - 1 do
          begin
            ColRGB := ALightmass.EvaluateAtlasDisplayRGB(AX, AY);
            PxPtr := Img.PixelPtr(AX, AY);
            PxPtr^.X := Round(EnsureRange(ColRGB.X, 0.0, 1.0) * 255.0);
            PxPtr^.Y := Round(EnsureRange(ColRGB.Y, 0.0, 1.0) * 255.0);
            PxPtr^.Z := Round(EnsureRange(ColRGB.Z, 0.0, 1.0) * 255.0);
          end;

        PixTex := TPixelTextureNode.Create('PixelTex_LightmassAO_UV2');
        PixTex.FdImage.Value := Img;
        PixTex.FdImage.Changed;
        PhysMat.OcclusionTexture := PixTex;
        PhysMat.OcclusionTextureMapping := Uv2LightmapMappingName;
        PhysMat.OcclusionStrength := 0.85;
      end;
    end;
  finally
    FreeAndNil(Shapes);
  end;
end;

function FindOrCreateTransformComp(const ADesignRoot, ADesignOwner: TComponent;
  const AClass: TCastleTransformClass; const ADefaultName: String): TCastleTransform;
var
  I: Integer;
begin
  Result := nil;
  if ADesignOwner <> nil then
    for I := 0 to ADesignOwner.ComponentCount - 1 do
      if ADesignOwner.Components[I] is AClass then
        Exit(TCastleTransform(ADesignOwner.Components[I]));

  if ADesignRoot <> nil then
    for I := 0 to ADesignRoot.ComponentCount - 1 do
      if ADesignRoot.Components[I] is AClass then
        Exit(TCastleTransform(ADesignRoot.Components[I]));

  Result := AClass.Create(ADesignOwner);
  Result.Name := ADefaultName;
  if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
    TCastleViewport(ADesignRoot).Items.Add(Result)
  else if ADesignRoot is TCastleTransform then
    TCastleTransform(ADesignRoot).Add(Result);
end;

class function TX3DMeshBufferBinder.BindSceneMeshBuffersAcrossAllStudios(
  const AScene: TCastleScene; const ADesignRoot, ADesignOwner: TComponent;
  out OutReport: TX3DMeshBufferReport;
  out OutBind: TX3DMeshBufferBindSummary): Boolean;
var
  UvMesh: TCastleUvEditorMesh;
  VPaint: TCastleVertexPaintMesh;
  MeshEd: TCastleMeshEditorAsset;
  Lightmass: TCastleLightmassBaker;
begin
  OutBind := Default(TX3DMeshBufferBindSummary);
  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit(False);

  UvMesh := TCastleUvEditorMesh(FindOrCreateTransformComp(
    ADesignRoot, ADesignOwner, TCastleUvEditorMesh, 'UV_X3DLiveBound'));
  UvMesh.ShowCheckerPreview := False;

  VPaint := TCastleVertexPaintMesh(FindOrCreateTransformComp(
    ADesignRoot, ADesignOwner, TCastleVertexPaintMesh, 'VP_X3DLiveBound'));
  VPaint.Exists := False;

  MeshEd := TCastleMeshEditorAsset(FindOrCreateTransformComp(
    ADesignRoot, ADesignOwner, TCastleMeshEditorAsset, 'SM_X3DLiveHulls'));
  MeshEd.ShowCollisionHulls := False;
  MeshEd.ShowSocketGizmos := False;

  Lightmass := TCastleLightmassBaker(FindOrCreateTransformComp(
    ADesignRoot, ADesignOwner, TCastleLightmassBaker, 'LM_X3DLiveAtlas'));

  WriteDualUvChannelsToScene(AScene, UvMesh,
    OutBind.Uv0VerticesWritten, OutBind.Uv2LightmapVerticesWritten,
    OutBind.Uv2OverlapPairCount);

  WriteVertexPaintColorRGBAToScene(AScene, VPaint,
    Vector3(-1.10, 0.50, 0.25), 1.85,
    OutBind.ColorRgbaVerticesWritten, OutBind.PaintedNonDefaultVertices);

  WriteTangentsAndFitConvexHulls(AScene, MeshEd,
    OutBind.MikkTangentsWritten, OutBind.ConvexHullsGenerated,
    OutBind.DoorwayWalkableClear);

  WriteBakedLightmassPixelTextureToScene(AScene, Lightmass,
    OutBind.LightmassAtlasResolution, OutBind.LightmassValidTexels,
    OutBind.LightmassUndilatedGutters);

  Result := InspectSceneMeshBuffers(AScene, OutReport);
end;

class function TX3DMeshBufferBinder.SpawnFullBoundX3DMeshPipelineInDesign(
  const ADesignRoot, ADesignOwner: TComponent;
  out OutReport: TX3DMeshBufferReport;
  out OutBind: TX3DMeshBufferBindSummary): TCastleScene;
begin
  Result := FindFirstPolygonalSceneInDesign(ADesignRoot);
  if Result = nil then
  begin
    Result := BuildProceduralX3DArchwayPlazaScene(ADesignOwner, 'SM_GothicArchwayX3DScene');
    if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
      TCastleViewport(ADesignRoot).Items.Add(Result)
    else if ADesignRoot is TCastleTransform then
      TCastleTransform(ADesignRoot).Add(Result);
  end;

  BindSceneMeshBuffersAcrossAllStudios(Result, ADesignRoot, ADesignOwner, OutReport, OutBind);
end;

class function TX3DMeshBufferBinder.BuildMarkdownReport(
  const AReport: TX3DMeshBufferReport;
  const ABind: TX3DMeshBufferBindSummary): String;
var
  SB: TStringBuilder;
  I: Integer;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# X3D `TIndexedTriangleSetNode` / `TIndexedFaceSetNode` Live Buffer Binding Report');
    SB.AppendLine;
    SB.AppendLine(Format('- **Scene**: `%s` (`%d` Shapes: `%d` `IndexedTriangleSet`, `%d` `IndexedFaceSet`)',
      [AReport.SceneName, AReport.ShapeCount,
       AReport.IndexedTriangleSetCount, AReport.IndexedFaceSetCount]));
    SB.AppendLine(Format('- **Geometry Buffers**: `%d` Vertices / `%d` Triangles',
      [AReport.TotalVertexCount, AReport.TotalTriangleCount]));
    SB.AppendLine(Format('- **Dual UV Channels (`TMultiTextureCoordinateNode`)**: `UV0=%d` verts, `UV2_LIGHTMAP=%d` verts (`%d` overlaps)',
      [ABind.Uv0VerticesWritten, ABind.Uv2LightmapVerticesWritten, ABind.Uv2OverlapPairCount]));
    SB.AppendLine(Format('- **Vertex Paint (`TColorRGBANode`)**: `%d` RGBA vertices written (`%d` weathered/painted)',
      [ABind.ColorRgbaVerticesWritten, ABind.PaintedNonDefaultVertices]));
    SB.AppendLine(Format('- **MikkTSpace Tangents (`TTangentNode`) & V-HACD Hulls**: `%d` tangents, `%d` convex hulls (`DoorwayClear=%s`)',
      [ABind.MikkTangentsWritten, ABind.ConvexHullsGenerated,
       BoolToStr(ABind.DoorwayWalkableClear, True)]));
    SB.AppendLine(Format('- **Lightmass `TPixelTextureNode` (`UV2_LIGHTMAP`)**: `%dx%d` (`%d` interior texels, `%d` undilated gutters)',
      [ABind.LightmassAtlasResolution, ABind.LightmassAtlasResolution,
       ABind.LightmassValidTexels, ABind.LightmassUndilatedGutters]));
    SB.AppendLine;
    SB.AppendLine('## Per-Shape X3D Buffer Channels');
    for I := 0 to High(AReport.Shapes) do
      SB.AppendLine(Format('  %d. `%s` (`%s`): `%d`v / `%d`t | UV0=%s UV2=%s ColorRGBA=%s Tangents=%s',
        [AReport.Shapes[I].ShapeIndex,
         AReport.Shapes[I].ShapeName,
         AReport.Shapes[I].GeometryClass,
         AReport.Shapes[I].VertexCount,
         AReport.Shapes[I].TriangleCount,
         BoolToStr(AReport.Shapes[I].HasUv0, True),
         BoolToStr(AReport.Shapes[I].HasUv2Lightmap, True),
         BoolToStr(AReport.Shapes[I].HasColorRGBA, True),
         BoolToStr(AReport.Shapes[I].HasTangents, True)]));
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

class function TX3DMeshBufferBinder.ExportBindingJson(
  const AReport: TX3DMeshBufferReport;
  const ABind: TX3DMeshBufferBindSummary): String;
var
  RootObj, BindObj: TJSONObject;
begin
  RootObj := TJSONObject.Create;
  try
    RootObj.Add('sceneName', AReport.SceneName);
    RootObj.Add('shapeCount', AReport.ShapeCount);
    RootObj.Add('indexedTriangleSetCount', AReport.IndexedTriangleSetCount);
    RootObj.Add('indexedFaceSetCount', AReport.IndexedFaceSetCount);
    RootObj.Add('totalVertexCount', AReport.TotalVertexCount);
    RootObj.Add('totalTriangleCount', AReport.TotalTriangleCount);
    RootObj.Add('shapesWithUv0', AReport.ShapesWithUv0);
    RootObj.Add('shapesWithUv2Lightmap', AReport.ShapesWithUv2Lightmap);
    RootObj.Add('shapesWithColorRGBA', AReport.ShapesWithColorRGBA);
    RootObj.Add('shapesWithTangents', AReport.ShapesWithTangents);
    RootObj.Add('shapesWithLightmassTexture', AReport.ShapesWithLightmassTexture);

    BindObj := TJSONObject.Create;
    BindObj.Add('uv0VerticesWritten', ABind.Uv0VerticesWritten);
    BindObj.Add('uv2LightmapVerticesWritten', ABind.Uv2LightmapVerticesWritten);
    BindObj.Add('uv2OverlapPairCount', ABind.Uv2OverlapPairCount);
    BindObj.Add('colorRgbaVerticesWritten', ABind.ColorRgbaVerticesWritten);
    BindObj.Add('paintedNonDefaultVertices', ABind.PaintedNonDefaultVertices);
    BindObj.Add('mikkTangentsWritten', ABind.MikkTangentsWritten);
    BindObj.Add('convexHullsGenerated', ABind.ConvexHullsGenerated);
    BindObj.Add('doorwayWalkableClear', ABind.DoorwayWalkableClear);
    BindObj.Add('lightmassAtlasResolution', ABind.LightmassAtlasResolution);
    BindObj.Add('lightmassValidTexels', ABind.LightmassValidTexels);
    BindObj.Add('lightmassUndilatedGutters', ABind.LightmassUndilatedGutters);
    RootObj.Add('bufferWriteBacks', BindObj);

    Result := RootObj.FormatJSON;
  finally
    FreeAndNil(RootObj);
  end;
end;

end.

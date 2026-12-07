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

{ Automated tests for Phase 404 Direct TIndexedFaceSetNode /
  TIndexedTriangleSetNode Vertex Color, Collision & UV1/UV2 Buffer Binding
  (ToolX3DMeshBufferBinding, 124-Studio Hub, and 47th MCP tool
  cge_bind_x3d_mesh_buffers). }
unit TestToolX3DMeshBufferBinding;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, CastleTester;

type
  TTestToolX3DMeshBufferBinding = class(TCastleTestCase)
  published
    procedure TestIndexedTriangleSetAndIndexedFaceSetBufferIntrospection;
    procedure TestFourStudioLiveWriteBackDualUvColorRgbaTangentsHullsAndLightmass;
    procedure TestUnified124StudioHubAnd47thMcpX3DMeshBuffersTool;
  end;

implementation

uses
  FpJson, JsonParser,
  CastleVectors, CastleTransform, CastleScene, CastleViewport, X3DNodes,
  CastleUvEditor, CastleVertexPaint, CastleMeshEditor, CastleLightmassBaker,
  ToolX3DMeshBufferBinding, ToolStudioHub, ToolMcpServer;

procedure TTestToolX3DMeshBufferBinding.TestIndexedTriangleSetAndIndexedFaceSetBufferIntrospection;
var
  OwnerComp: TComponent;
  Scene: TCastleScene;
  Rep: TX3DMeshBufferReport;
begin
  OwnerComp := TComponent.Create(nil);
  try
    Scene := TX3DMeshBufferBinder.BuildProceduralX3DArchwayPlazaScene(
      OwnerComp, 'SM_TestArchwayPlaza');
    AssertTrue(Scene <> nil);
    AssertTrue(TX3DMeshBufferBinder.InspectSceneMeshBuffers(Scene, Rep));

    AssertEquals('SM_TestArchwayPlaza', Rep.SceneName);
    AssertEquals(2, Rep.ShapeCount);
    AssertEquals(1, Rep.IndexedTriangleSetCount);
    AssertEquals(1, Rep.IndexedFaceSetCount);
    { 72 Archway vertices + 64 Plaza quad vertices = 136 vertices }
    AssertEquals(136, Rep.TotalVertexCount);
    { 36 Archway triangles + 32 fan-triangulated Plaza quad triangles = 68 triangles }
    AssertEquals(68, Rep.TotalTriangleCount);
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolX3DMeshBufferBinding.TestFourStudioLiveWriteBackDualUvColorRgbaTangentsHullsAndLightmass;
var
  DesignOwner: TComponent;
  VP: TCastleViewport;
  Scene: TCastleScene;
  Rep: TX3DMeshBufferReport;
  Bind: TX3DMeshBufferBindSummary;
  JsonStr, MdStr: String;
begin
  DesignOwner := TComponent.Create(nil);
  try
    VP := TCastleViewport.Create(DesignOwner);
    VP.Name := 'MainViewport';

    Scene := TX3DMeshBufferBinder.SpawnFullBoundX3DMeshPipelineInDesign(
      VP, DesignOwner, Rep, Bind);
    AssertTrue(Scene <> nil);

    { 1. Dual UV channels (TEXCOORD_0 + UV2_LIGHTMAP) written to both shapes }
    AssertEquals(136, Bind.Uv0VerticesWritten);
    AssertEquals(136, Bind.Uv2LightmapVerticesWritten);
    AssertEquals(0, Bind.Uv2OverlapPairCount);
    AssertEquals(2, Rep.ShapesWithUv0);
    AssertEquals(2, Rep.ShapesWithUv2Lightmap);

    { 2. Vertex Paint TColorRGBANode written to both shapes }
    AssertEquals(136, Bind.ColorRgbaVerticesWritten);
    AssertTrue(Bind.PaintedNonDefaultVertices > 20);
    AssertEquals(2, Rep.ShapesWithColorRGBA);

    { 3. MikkTSpace TTangentNode + V-HACD 3-hull doorway-preserving collision }
    AssertEquals(136, Bind.MikkTangentsWritten);
    AssertEquals(2, Rep.ShapesWithTangents);
    AssertEquals(3, Bind.ConvexHullsGenerated);
    AssertTrue(Bind.DoorwayWalkableClear);

    { 4. Lightmass baked TPixelTextureNode bound to PhysicalMaterial.OcclusionTexture }
    AssertTrue(Bind.LightmassAtlasResolution >= 16);
    AssertTrue(Bind.LightmassValidTexels > 0);
    AssertEquals(0, Bind.LightmassUndilatedGutters);
    AssertEquals(2, Rep.ShapesWithLightmassTexture);

    JsonStr := TX3DMeshBufferBinder.ExportBindingJson(Rep, Bind);
    AssertTrue(Pos('SM_GothicArchwayX3DScene', JsonStr) > 0);
    MdStr := TX3DMeshBufferBinder.BuildMarkdownReport(Rep, Bind);
    AssertTrue(Pos('UV2_LIGHTMAP', MdStr) > 0);
  finally
    FreeAndNil(DesignOwner);
  end;
end;

procedure TTestToolX3DMeshBufferBinding.TestUnified124StudioHubAnd47thMcpX3DMeshBuffersTool;
var
  Entry: TStudioCatalogEntry;
  DesignOwner: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  JsonData: TJSONData;
  ToolsArr: TJSONArray;
begin
  AssertEquals(207, TStudioHubManager.StudioCount);
  AssertTrue(TStudioHubManager.FindStudioById('x3d_mesh_buffer_binding', Entry));
  AssertEquals(404, Entry.PhaseNumber);

  DesignOwner := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(DesignOwner);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := DesignOwner;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    JsonData := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(JsonData).Objects['result'].Arrays['tools'];
      AssertEquals(130, ToolsArr.Count);
    finally
      FreeAndNil(JsonData);
    end;
    AssertTrue(Pos('cge_bind_x3d_mesh_buffers', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_bind_x3d_mesh_buffers","arguments":{"action":"spawn_and_bind"}}}');
    AssertTrue(Pos('SM_GothicArchwayX3DScene', CallResp) > 0);
    AssertTrue(Pos('uv2LightmapVerticesWritten', CallResp) > 0);
  finally
    FreeAndNil(Server);
    FreeAndNil(DesignOwner);
  end;
end;

initialization
  RegisterTest(TTestToolX3DMeshBufferBinding);
end.

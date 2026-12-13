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

{ Automated tests for @link(ToolDynamicMeshBvhSculpt) (Phase 488 — UE 5.5
  `GeometryCore` `FDynamicMesh3` & `AABBTree` Boolean Sculpt Studio, 208 Studios). }
unit TestToolDynamicMeshBvhSculpt;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolDynamicMeshBvhSculpt = class(TCastleTestCase)
  published
    procedure TestSubMillisecondIncrementalAabbBooleanAndZeroNonManifold;
    procedure TestCrateredWall3dSceneAndMarkdownReport;
    procedure TestStudioHub208And131stMcpSculptDynamicMeshBvhTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolDynamicMeshBvhSculpt, ToolStudioHub, ToolMcpServer;

procedure TTestToolDynamicMeshBvhSculpt.TestSubMillisecondIncrementalAabbBooleanAndZeroNonManifold;
var
  Sc: TDynamicMeshBvhSculptor;
  RInc, RFull, RProc: TDynamicMeshBvhSculptReport;
begin
  Sc := TDynamicMeshBvhSculptor.Create;
  try
    Sc.Mode := dmsIncrementalAabbSubtreeBoolean;
    RInc := Sc.EvaluateDynamicSculpt;
    AssertEquals(0, RInc.NonManifoldEdgesAfterBoolean);
    AssertTrue(RInc.RuntimeBooleanStepMs < 1.0);

    Sc.Mode := dmsFullMeshBvhRebuildBoolean;
    RFull := Sc.EvaluateDynamicSculpt;
    AssertTrue(RInc.RuntimeBooleanStepMs < RFull.RuntimeBooleanStepMs * 0.25);

    Sc.Mode := dmsLegacyProceduralMeshFullCopy;
    RProc := Sc.EvaluateDynamicSculpt;
    AssertTrue(RProc.NonManifoldEdgesAfterBoolean > 10);
  finally
    FreeAndNil(Sc);
  end;
end;

procedure TTestToolDynamicMeshBvhSculpt.TestCrateredWall3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sc: TDynamicMeshBvhSculptor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sc := TDynamicMeshBvhSculptor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sc.SpawnCrateredWallInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 350);

    Md := TDynamicMeshBvhSculptor.BuildMarkdownReport(Sc.LastReport, Sc);
    AssertTrue(Pos('FDynamicMeshAABBTree3', Md) > 0);
  finally
    FreeAndNil(Sc);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolDynamicMeshBvhSculpt.TestStudioHub208And131stMcpSculptDynamicMeshBvhTool;
var
  Entry: TStudioCatalogEntry;
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  Parsed, Inner: TJSONData;
  ToolsArr, ContentArr: TJSONArray;
  PayloadObj: TJSONObject;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('dynamic_mesh_bvh_boolean_sculpt', Entry));
  AssertEquals(488, Entry.PhaseNumber);

  OwnerComp := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := OwnerComp;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    Parsed := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(Parsed).Objects['result'].Arrays['tools'];
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_sculpt_dynamicmesh_bvh","arguments":{"mode":"incremental_bvh"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['nonManifoldEdgesAfterBoolean']);
        AssertEquals(TStudioHubManager.StudioCount, PayloadObj.Integers['studioCatalogCount']);
      finally
        FreeAndNil(Inner);
      end;
    finally
      FreeAndNil(Parsed);
    end;
  finally
    FreeAndNil(Server);
    FreeAndNil(OwnerComp);
  end;
end;

initialization
  RegisterTest(TTestToolDynamicMeshBvhSculpt);

end.

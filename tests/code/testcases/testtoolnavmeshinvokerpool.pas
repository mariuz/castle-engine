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

{ Automated tests for @link(ToolNavMeshInvokerPool) (Phase 445 — Dynamic
  `UNavigationInvokerComponent` Active Tile Pool & `FNavigationOctree` Dirty
  Rebuild Studio, `165` UE Studios & `88` MCP Tools). }
unit TestToolNavMeshInvokerPool;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNavMeshInvokerPool = class(TCastleTestCase)
  published
    procedure TestInvokerGenerationRemovalHysteresisPoolCapAndDirtyOctree;
    procedure TestNavInvoker3dGridSceneAndMarkdownReport;
    procedure TestStudioHub165And88thMcpTileNavmeshInvokerPoolTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNavMeshInvokerPool, ToolStudioHub, ToolMcpServer;

procedure TTestToolNavMeshInvokerPool.TestInvokerGenerationRemovalHysteresisPoolCapAndDirtyOctree;
var
  Mgr: TNavMeshInvokerPoolManager;
  RepCap, RepDirty: TNavInvokerPoolReport;
begin
  Mgr := TNavMeshInvokerPoolManager.Create;
  try
    Mgr.Scenario := nispSingleHeroTightPoolBudget;
    Mgr.MaxTilePoolSize := 12;
    RepCap := Mgr.EvaluateInvokerTilePool;
    AssertTrue(RepCap.ActiveGeneratedTiles + RepCap.RetainedHysteresisTiles <= 12);
    AssertTrue(RepCap.RamSavedVsFullWorldBakePct > 75.0);

    Mgr.Scenario := nispDynamicBridgeCollapseDirtyRebuild;
    Mgr.MaxTilePoolSize := 48;
    RepDirty := Mgr.EvaluateInvokerTilePool;
    AssertTrue(RepDirty.DirtyOctreeRebuiltTiles >= 2);
  finally
    FreeAndNil(Mgr);
  end;
end;

procedure TTestToolNavMeshInvokerPool.TestNavInvoker3dGridSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Mgr: TNavMeshInvokerPoolManager;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Mgr := TNavMeshInvokerPoolManager.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Mgr.SpawnNavInvokerGridInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 400);

    Md := TNavMeshInvokerPoolManager.BuildMarkdownReport(Mgr.LastReport, Mgr);
    AssertTrue(Pos('UNavigationInvokerComponent', Md) > 0);
  finally
    FreeAndNil(Mgr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNavMeshInvokerPool.TestStudioHub165And88thMcpTileNavmeshInvokerPoolTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('smart_navmesh_invoker_octree', Entry));
  AssertEquals(445, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_tile_navmesh_invoker_pool","arguments":{"scenario":"dirty_breach","maxTilePool":40}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Integers['dirtyOctreeRebuiltTiles'] >= 2);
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
  RegisterTest(TTestToolNavMeshInvokerPool);

end.

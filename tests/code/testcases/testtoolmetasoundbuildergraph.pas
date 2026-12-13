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

{ Automated tests for @link(ToolMetaSoundBuilderGraph) (Phase 494 — UE 5.5
  `MetaSound Builder` (`UMetaSoundBuilderSubsystem`) Dynamic Graph & Pages
  Studio, 214 Studios). }
unit TestToolMetaSoundBuilderGraph;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMetaSoundBuilderGraph = class(TCastleTestCase)
  published
    procedure TestLockFreeOperatorTransactorAndMobilePagePruning;
    procedure TestMetaSoundPatchRack3dSceneAndMarkdownReport;
    procedure TestStudioHub214And137thMcpBuildMetaSoundDynamicGraphTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMetaSoundBuilderGraph, ToolStudioHub, ToolMcpServer;

procedure TTestToolMetaSoundBuilderGraph.TestLockFreeOperatorTransactorAndMobilePagePruning;
var
  Ev: TMetaSoundBuilderGraphEvaluator;
  RDesk, RMob, RPop: TMetaSoundBuilderGraphReport;
begin
  Ev := TMetaSoundBuilderGraphEvaluator.Create;
  try
    Ev.Mode := msbDesktopHighFidelityPage;
    RDesk := Ev.EvaluateBuilderGraph;
    AssertTrue(RDesk.ClickFreeHotSwap);
    AssertEquals(38, RDesk.GraphNodeCount);
    AssertTrue(RDesk.DiscontinuityClickPeakDb <= -90.0);

    Ev.Mode := msbMobileScaledPagePruned;
    RMob := Ev.EvaluateBuilderGraph;
    AssertTrue(RMob.ClickFreeHotSwap);
    AssertTrue(RMob.GraphNodeCount < RDesk.GraphNodeCount);
    AssertTrue(RMob.TotalAudioRenderLoadPct < RDesk.TotalAudioRenderLoadPct * 0.5);

    Ev.Mode := msbUnbufferedTopologyPopGlitch;
    RPop := Ev.EvaluateBuilderGraph;
    AssertFalse(RPop.ClickFreeHotSwap);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolMetaSoundBuilderGraph.TestMetaSoundPatchRack3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TMetaSoundBuilderGraphEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TMetaSoundBuilderGraphEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnMetaSoundPatchRackInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 72);

    Md := TMetaSoundBuilderGraphEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('UMetaSoundBuilderSubsystem', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMetaSoundBuilderGraph.TestStudioHub214And137thMcpBuildMetaSoundDynamicGraphTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('metasound_builder_dynamic_patch', Entry));
  AssertEquals(494, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_build_metasound_dynamic_graph","arguments":{"page":"desktop"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['clickFreeHotSwap']);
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
  RegisterTest(TTestToolMetaSoundBuilderGraph);

end.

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

{ Automated tests for @link(ToolMovieRenderGraph) (Phase 491 — UE 5.5
  `Movie Render Graph` (`UMovieGraphConfig`) Render Layers & Cryptomatte EXR
  Studio, 211 Studios). }
unit TestToolMovieRenderGraph;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMovieRenderGraph = class(TCastleTestCase)
  published
    procedure TestMultiLayerHoldoutMattesAndRank6CryptomatteExr;
    procedure TestRenderLayerStage3dSceneAndMarkdownReport;
    procedure TestStudioHub211And134thMcpExecuteMovieRenderGraphTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMovieRenderGraph, ToolStudioHub, ToolMcpServer;

procedure TTestToolMovieRenderGraph.TestMultiLayerHoldoutMattesAndRank6CryptomatteExr;
var
  Ev: TMovieRenderGraphEvaluator;
  RMrg, RSingle, RLegacy: TMovieRenderGraphReport;
begin
  Ev := TMovieRenderGraphEvaluator.Create;
  try
    Ev.Mode := mrgMultiLayerHoldoutCryptomatteExr;
    RMrg := Ev.EvaluateMovieGraph;
    AssertTrue(RMrg.FrameCompositeClean);
    AssertEquals(5, RMrg.ActiveLayerCount);
    AssertEquals(444, RMrg.CryptomatteUniqueHashes);
    AssertTrue(RMrg.HoldoutEdgeHaloErrorDb < -45.0);

    Ev.Mode := mrgSingleLayerBeautyWithObjectIds;
    RSingle := Ev.EvaluateMovieGraph;
    AssertTrue(RSingle.FrameCompositeClean);

    Ev.Mode := mrgLegacyMonolithicNoHoldoutBleed;
    RLegacy := Ev.EvaluateMovieGraph;
    AssertFalse(RLegacy.FrameCompositeClean);
    AssertEquals(0, RLegacy.CryptomatteUniqueHashes);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolMovieRenderGraph.TestRenderLayerStage3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TMovieRenderGraphEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TMovieRenderGraphEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnRenderLayerStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 56);

    Md := TMovieRenderGraphEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('UMovieGraphConfig', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMovieRenderGraph.TestStudioHub211And134thMcpExecuteMovieRenderGraphTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('movie_render_graph_layers_cryptomatte', Entry));
  AssertEquals(491, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_execute_movie_render_graph","arguments":{"mode":"multilayer_holdout"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['frameCompositeClean']);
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
  RegisterTest(TTestToolMovieRenderGraph);

end.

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

{ Automated tests for @link(ToolMemoryInsightsLlm) (Phase 450 — `Memory
  Insights` `A..B` Leak Callstack Diff & `FLowLevelMemTracker` Tag Budget
  Studio, `170` UE Studios & `93` MCP Tools — Horizon 18 Finale). }
unit TestToolMemoryInsightsLlm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMemoryInsightsLlm = class(TCastleTestCase)
  published
    procedure TestTimeRangeLeakHunterDiffVsCleanPostUnloadBaseline;
    procedure TestLlmMemoryTowers3dSceneAndMarkdownReport;
    procedure TestStudioHub170MilestoneAnd93rdMcpQueryMemoryInsightsLlmTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMemoryInsightsLlm, ToolStudioHub, ToolMcpServer;

procedure TTestToolMemoryInsightsLlm.TestTimeRangeLeakHunterDiffVsCleanPostUnloadBaseline;
var
  Trk: TMemoryInsightsLlmTracker;
  RepLeak, RepClean: TMemoryInsightsLlmReport;
begin
  Trk := TMemoryInsightsLlmTracker.Create;
  try
    Trk.QueryMode := miqmLeakHunterAllocAtoBNotFreedByC;
    RepLeak := Trk.EvaluateMemoryInsightsQuery;
    AssertEquals(2, RepLeak.LeakCallstackCount);
    AssertSameValue(22.0, RepLeak.UnfreedLeakTotalMB, 0.05);
    AssertTrue(RepLeak.OverBudgetTagCount >= 1);

    Trk.QueryMode := miqmPostLevelUnloadCleanBaseline;
    RepClean := Trk.EvaluateMemoryInsightsQuery;
    AssertEquals(0, RepClean.LeakCallstackCount);
    AssertSameValue(0.0, RepClean.UnfreedLeakTotalMB, 0.01);
  finally
    FreeAndNil(Trk);
  end;
end;

procedure TTestToolMemoryInsightsLlm.TestLlmMemoryTowers3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Trk: TMemoryInsightsLlmTracker;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Trk := TMemoryInsightsLlmTracker.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Trk.SpawnLlmMemoryTowersInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TMemoryInsightsLlmTracker.BuildMarkdownReport(Trk.LastReport, Trk);
    AssertTrue(Pos('FLowLevelMemTracker', Md) > 0);
  finally
    FreeAndNil(Trk);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMemoryInsightsLlm.TestStudioHub170MilestoneAnd93rdMcpQueryMemoryInsightsLlmTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('memory_insights_llm_alloc_tracker', Entry));
  AssertEquals(450, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_query_memory_insights_llm","arguments":{"query":"leak_hunter"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(2, PayloadObj.Integers['leakCallstackCount']);
        AssertSameValue(22.0, PayloadObj.Floats['unfreedLeakTotalMB'], 0.1);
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
  RegisterTest(TTestToolMemoryInsightsLlm);

end.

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

{ Automated tests for @link(ToolTaskGraphSchedulerProf) (Phase 499 — UE 5.5
  `TaskGraph` & `LowLevelTasks::FScheduler` Critical-Path Profiler Studio,
  219 Studios). }
unit TestToolTaskGraphSchedulerProf;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolTaskGraphSchedulerProf = class(TCastleTestCase)
  published
    procedure TestLowLevelTasksWorkStealingAndRetractionVsGlobalMutexContention;
    procedure TestWorkerGanttDag3dSceneAndMarkdownReport;
    procedure TestStudioHub219And142ndMcpProfileTaskGraphSchedulerTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolTaskGraphSchedulerProf, ToolStudioHub, ToolMcpServer;

procedure TTestToolTaskGraphSchedulerProf.TestLowLevelTasksWorkStealingAndRetractionVsGlobalMutexContention;
var
  Pr: TTaskGraphSchedulerProfiler;
  RSteal, RPool, RLeg: TTaskGraphSchedulerReport;
begin
  Pr := TTaskGraphSchedulerProfiler.Create;
  try
    Pr.Mode := tgsLowLevelTasksWorkStealingInline;
    RSteal := Pr.EvaluateScheduler;
    AssertTrue(RSteal.BusyWaitContentionFree);
    AssertTrue(RSteal.WorkerUtilizationPct > 90.0);
    AssertTrue(RSteal.FrameCriticalPathMs < 2.50);

    Pr.Mode := tgsStandardWorkerPoolNoInline;
    RPool := Pr.EvaluateScheduler;
    AssertTrue(RSteal.FrameCriticalPathMs < RPool.FrameCriticalPathMs);

    Pr.Mode := tgsLegacyGlobalQueueMutexContention;
    RLeg := Pr.EvaluateScheduler;
    AssertFalse(RLeg.BusyWaitContentionFree);
    AssertTrue(RLeg.FrameCriticalPathMs > 10.0);
  finally
    FreeAndNil(Pr);
  end;
end;

procedure TTestToolTaskGraphSchedulerProf.TestWorkerGanttDag3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Pr: TTaskGraphSchedulerProfiler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Pr := TTaskGraphSchedulerProfiler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Pr.SpawnWorkerGanttDagInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 240);

    Md := TTaskGraphSchedulerProfiler.BuildMarkdownReport(Pr.LastReport, Pr);
    AssertTrue(Pos('FScheduler', Md) > 0);
  finally
    FreeAndNil(Pr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolTaskGraphSchedulerProf.TestStudioHub219And142ndMcpProfileTaskGraphSchedulerTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('taskgraph_lowlevel_scheduler_insights', Entry));
  AssertEquals(499, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_profile_taskgraph_scheduler","arguments":{"mode":"work_stealing"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['busyWaitContentionFree']);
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
  RegisterTest(TTestToolTaskGraphSchedulerProf);

end.

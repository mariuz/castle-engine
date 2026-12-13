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

{ Automated tests for @link(ToolAnimNextSchedule) (Phase 457 — UE 5.5
  `AnimNext` `UAnimNextModule` Parallel Pose Schedule Studio, `177` UE Studios
  & **100th MCP Tool Milestone**). }
unit TestToolAnimNextSchedule;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAnimNextSchedule = class(TCastleTestCase)
  published
    procedure TestWorkerThreadGameThreadOffloadAndLodBoneSubsetSpeedup;
    procedure TestAnimNextParallelRigs3dSceneAndMarkdownReport;
    procedure TestStudioHub177And100thMcpMilestoneExecuteAnimNextScheduleTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAnimNextSchedule, ToolStudioHub, ToolMcpServer;

procedure TTestToolAnimNextSchedule.TestWorkerThreadGameThreadOffloadAndLodBoneSubsetSpeedup;
var
  Ex: TAnimNextScheduleExecutor;
  RepPar, RepLod, RepLeg: TAnimNextScheduleReport;
begin
  Ex := TAnimNextScheduleExecutor.Create;
  try
    Ex.Preset := anspWorkerThread8CoreParallel;
    RepPar := Ex.ExecuteAnimNextSchedule;
    AssertEquals(8, RepPar.WorkerThreadsActive);
    AssertTrue(RepPar.GameThreadSavedPct > 98.0);

    Ex.Preset := anspLodBoneSubsetHalfRate;
    RepLod := Ex.ExecuteAnimNextSchedule;
    AssertTrue(RepLod.ParallelWallClockMs < RepPar.ParallelWallClockMs);

    Ex.Preset := anspLegacyMainThreadBottleneck;
    RepLeg := Ex.ExecuteAnimNextSchedule;
    AssertEquals(1, RepLeg.WorkerThreadsActive);
    AssertSameValue(0.0, RepLeg.GameThreadSavedPct, 0.01);
  finally
    FreeAndNil(Ex);
  end;
end;

procedure TTestToolAnimNextSchedule.TestAnimNextParallelRigs3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ex: TAnimNextScheduleExecutor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ex := TAnimNextScheduleExecutor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ex.SpawnAnimNextWorkerStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 200);

    Md := TAnimNextScheduleExecutor.BuildMarkdownReport(Ex.LastReport, Ex);
    AssertTrue(Pos('FAnimNextSchedule', Md) > 0);
  finally
    FreeAndNil(Ex);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAnimNextSchedule.TestStudioHub177And100thMcpMilestoneExecuteAnimNextScheduleTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('animnext_parallel_pose_schedule', Entry));
  AssertEquals(457, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_execute_animnext_schedule","arguments":{"preset":"worker_8core"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['gameThreadSavedPct'] > 98.0);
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
  RegisterTest(TTestToolAnimNextSchedule);

end.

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

{ Automated tests for @link(ToolPieLiveGraphDebugger) (Phase 406 — Real-Time
  Play-In-Editor Bi-Directional Blueprint, Behavior Tree, StateTree & AnimBP
  Live Wire Debugger, `126` UE Studios & `49` MCP Tools). }
unit TestToolPieLiveGraphDebugger;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPieLiveGraphDebugger = class(TCastleTestCase)
  published
    procedure TestSynchronizedFourGraphWirePulsesAndVisLogScrubber;
    procedure TestF9NodeBreakpointContinueF5AndDataBreakpoint;
    procedure TestStudioHub126AndMcpDebugPieLiveGraphs49;
  end;

implementation

uses
  CastleTransform,
  ToolPieLiveGraphDebugger, ToolStudioHub, ToolMcpServer;

procedure TTestToolPieLiveGraphDebugger.TestSynchronizedFourGraphWirePulsesAndVisLogScrubber;
var
  OwnerComp: TComponent;
  Root: TCastleTransform;
  Sess: TPieLiveGraphDebuggerSession;
  Snap: TPieFrameHistorySnapshot;
  Rep: String;
begin
  OwnerComp := TComponent.Create(nil);
  try
    Root := TCastleTransform.Create(OwnerComp);
    Root.Name := 'PieRoot';
    Sess := TPieLiveGraphDebuggerSession.Create;
    try
      SpawnMultiGraphPieDebugSandboxInDesign(Root, OwnerComp, Sess);
      AssertTrue(Sess.AttachedBlueprint <> nil);
      AssertTrue(Sess.AttachedBehaviorTree <> nil);
      AssertTrue(Sess.AttachedStateTree <> nil);
      AssertTrue(Sess.AttachedAnimBlueprint <> nil);

      AssertEquals(Ord(pdsRunning), Ord(Sess.SessionState));
      AssertTrue(Sess.ActiveGlowingWireCount(0.20) >= 3);
      AssertTrue(Sess.FindWirePulseIntensity(pgdBlueprint, 'EG_Tick', 'EG_RotYaw') > 0.5);
      AssertTrue(Length(Sess.PinWatches) >= 6);
      AssertTrue(Length(Sess.FrameHistory) >= 2);

      { Trigger BT sight alert -> Decorator Observer Abort preempts Patrol }
      AssertTrue(Sess.TriggerBehaviorTreeAlertStimulus(True));
      AssertEquals('true', LowerCase(Sess.FindPinWatchText(pgdBehaviorTree, 'HasLineOfSight')));
      AssertTrue(Sess.AttachedBehaviorTree.AbortCount >= 1);

      { Scrub VisLog frame 0 and back to live }
      AssertTrue(Sess.ScrubHistoryFrame(0, Snap));
      AssertEquals(0, Sess.ScrubbedHistoryIndex);
      AssertTrue(Sess.ScrubHistoryFrame(-1, Snap));
      AssertEquals(-1, Sess.ScrubbedHistoryIndex);

      Rep := Sess.BuildDiagnosticReport;
      AssertTrue(Pos('UE 5.5 PIE Live Multi-Graph Wire Debugger Report', Rep) > 0);
    finally
      FreeAndNil(Sess);
    end;
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPieLiveGraphDebugger.TestF9NodeBreakpointContinueF5AndDataBreakpoint;
var
  OwnerComp: TComponent;
  Root: TCastleTransform;
  Sess: TPieLiveGraphDebuggerSession;
begin
  OwnerComp := TComponent.Create(nil);
  try
    Root := TCastleTransform.Create(OwnerComp);
    Root.Name := 'PieBpRoot';
    Sess := TPieLiveGraphDebuggerSession.Create;
    try
      SpawnMultiGraphPieDebugSandboxInDesign(Root, OwnerComp, Sess);

      { EG_BranchAlert has an armed F9 breakpoint; firing BeginOverlap freezes PIE }
      AssertTrue(Sess.TriggerOverlapEventInPie('IntruderPawn'));
      AssertEquals(Ord(pdsPausedAtNodeBreakpoint), Ord(Sess.SessionState));
      AssertTrue(Sess.AttachedBlueprint.IsPausedAtBreakpoint);
      AssertEquals('EG_BranchAlert', Sess.AttachedBlueprint.PausedNodeId);

      { Stepping while paused refuses to advance simulation }
      AssertFalse(Sess.StepPieFrame(1.0 / 30.0));

      { F5 Continue resumes past EG_BranchAlert -> executes EG_AlertPrint }
      AssertTrue(Sess.ResumeContinueF5);
      AssertEquals(Ord(pdsRunning), Ord(Sess.SessionState));
      AssertFalse(Sess.AttachedBlueprint.IsPausedAtBreakpoint);
      AssertTrue(Sess.AttachedBlueprint.PrintLog.Count >= 2);

      { Conditional Data Breakpoint on Blackboard HasLineOfSight = false }
      Sess.AddOrUpdateDataBreakpoint(pgdBehaviorTree, 'HasLineOfSight', 'false');
      Sess.TriggerBehaviorTreeAlertStimulus(False);
      AssertEquals(Ord(pdsPausedAtDataBreakpoint), Ord(Sess.SessionState));
      AssertTrue(Sess.StepSingleFrameF10(1.0 / 30.0));
      AssertEquals(Ord(pdsRunning), Ord(Sess.SessionState));
    finally
      FreeAndNil(Sess);
    end;
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPieLiveGraphDebugger.TestStudioHub126AndMcpDebugPieLiveGraphs49;
var
  Entry: TStudioCatalogEntry;
  OwnerComp: TComponent;
  Root: TCastleTransform;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  Parsed, Inner: TJSONData;
  ToolsArr, ContentArr: TJSONArray;
  PayloadObj: TJSONObject;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('pie_live_graph_debugger', Entry));
  AssertEquals(406, Entry.PhaseNumber);

  OwnerComp := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    Root := TCastleTransform.Create(OwnerComp);
    Root.Name := 'McpPieRoot';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := Root;
    Server.StandaloneDesignOwner := OwnerComp;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    Parsed := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(Parsed).Objects['result'].Arrays['tools'];
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;
    AssertTrue(Pos('cge_debug_pie_live_graphs', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_debug_pie_live_graphs","arguments":{"action":"trigger_overlap"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertTrue(PayloadObj.Get('pausedAtBreakpoint', false));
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
  RegisterTest(TTestToolPieLiveGraphDebugger);
end.

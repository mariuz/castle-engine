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

{ Automated tests for @link(ToolChaosVisualDebugger) (Phase 414 — Chaos Visual
  Debugger `CVD` Frame Scrubber, Contact Manifolds & Scene Query Inspector,
  `134` UE Studios & `57` MCP Tools). }
unit TestToolChaosVisualDebugger;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosVisualDebugger = class(TCastleTestCase)
  published
    procedure TestMultiFrameSolverRecordingSleepingIslandsAndImpactWakeup;
    procedure TestContactManifoldsSceneQueriesAnd3dFrameScrubberScene;
    procedure TestStudioHub134And57thMcpInspectChaosVisualDebuggerTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosVisualDebugger, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosVisualDebugger.TestMultiFrameSolverRecordingSleepingIslandsAndImpactWakeup;
var
  Cvd: TChaosVisualDebuggerRecorder;
  SumPre, SumImpact, SumSettled: TCvdTraceSummaryReport;
begin
  Cvd := TChaosVisualDebuggerRecorder.Create;
  try
    AssertEquals(60, Cvd.FrameCount);

    { Pre-impact frame #8: central wall & isolated stack are sleeping }
    SumPre := Cvd.InspectFrame(8);
    AssertTrue(SumPre.SleepingBodyCount >= 6);
    AssertTrue(SumPre.SleepingIslandCount >= 2);

    { Impact frame #15: wrecking sphere wakes central Island 0 with high normal impulse,
      while isolated corner Island 2 remains asleep! }
    SumImpact := Cvd.InspectFrame(15);
    AssertTrue(SumImpact.AwakeBodyCount > SumPre.AwakeBodyCount);
    AssertTrue(SumImpact.PeakNormalImpulseNs > 250.0);
    AssertTrue(SumImpact.PeakNormalImpulseNs > SumPre.PeakNormalImpulseNs * 3.0);
    AssertTrue(SumImpact.SleepingIslandCount >= 1);

    { Late frame #54: central rubble settles back into sleep }
    SumSettled := Cvd.InspectFrame(54);
    AssertTrue(SumSettled.SleepingBodyCount > SumImpact.SleepingBodyCount);
  finally
    FreeAndNil(Cvd);
  end;
end;

procedure TTestToolChaosVisualDebugger.TestContactManifoldsSceneQueriesAnd3dFrameScrubberScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Cvd: TChaosVisualDebuggerRecorder;
  Snap: TCvdFrameSnapshot;
  Sum: TCvdTraceSummaryReport;
  I: Integer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Cvd := TChaosVisualDebuggerRecorder.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Snap := Cvd.GetFrameSnapshot(15);
    Sum := Cvd.InspectFrame(15);
    AssertTrue(Length(Snap.Contacts) >= 3);
    for I := 0 to High(Snap.Contacts) do
    begin
      AssertSameValue(1.0, Snap.Contacts[I].WorldNormal.Length, 1e-3);
      AssertTrue(Snap.Contacts[I].NormalImpulseNs > 0.0);
    end;

    AssertEquals(3, Length(Snap.SceneQueries));
    AssertTrue(Sum.BlockingQueryHitCount >= 2);
    AssertTrue(Sum.PeakJointLambdaNs > 50.0);

    Scene := Cvd.SpawnFrameVisualizerInDesign(15, VP, OwnerComp);
    AssertTrue(Scene <> nil);
    Scene := Cvd.SpawnFrameVisualizerInDesign(52, VP, OwnerComp);
    AssertTrue(Scene <> nil);

    Md := TChaosVisualDebuggerRecorder.BuildMarkdownReport(Sum, Snap);
    AssertTrue(Pos('FChaosVDRuntimeModule', Md) > 0);
  finally
    FreeAndNil(Cvd);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosVisualDebugger.TestStudioHub134And57thMcpInspectChaosVisualDebuggerTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_visual_debugger', Entry));
  AssertEquals(414, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_inspect_chaos_visual_debugger","arguments":{"frameIndex":15,"showSceneQueries":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(15, PayloadObj.Integers['inspectedFrameIndex']);
        AssertTrue(PayloadObj.Floats['peakNormalImpulseNs'] > 250.0);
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
  RegisterTest(TTestToolChaosVisualDebugger);

end.

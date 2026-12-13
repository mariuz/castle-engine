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

{ Automated tests for @link(ToolRewindDebuggerTrace) (Phase 464 — UE 5.5
  `Rewind Debugger` Multi-Track Animation Scrubber Studio, 184 UE Studios). }
unit TestToolRewindDebuggerTrace;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolRewindDebuggerTrace = class(TCastleTestCase)
  published
    procedure TestInertializedSmoothBlendVsUnblendedPosePopDetection;
    procedure TestScrubbedPose3dSceneAndMarkdownReport;
    procedure TestStudioHub184And107thMcpScrubRewindDebuggerTraceTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolRewindDebuggerTrace, ToolStudioHub, ToolMcpServer;

procedure TTestToolRewindDebuggerTrace.TestInertializedSmoothBlendVsUnblendedPosePopDetection;
var
  Trc: TRewindDebuggerAnimTrace;
  RepSmooth, RepPop, RepPivot: TRewindDebuggerTraceReport;
begin
  Trc := TRewindDebuggerAnimTrace.Create;
  try
    Trc.Bookmark := rsbInertializationSmoothBlend;
    RepSmooth := Trc.ScrubTraceFrame;
    AssertEquals(0, RepSmooth.DetectedPopAnomalies);
    AssertTrue(RepSmooth.MaxBoneAngularVelDegFrame < 6.0);

    Trc.Bookmark := rsbRawSnapPopAnomalyFrame142;
    RepPop := Trc.ScrubTraceFrame;
    AssertEquals(1, RepPop.DetectedPopAnomalies);
    AssertTrue(RepPop.MaxBoneAngularVelDegFrame > 20.0);

    Trc.Bookmark := rsbPoseSearchPivotMatchFrame210;
    RepPivot := Trc.ScrubTraceFrame;
    AssertTrue(RepPivot.PoseSearchDbCost < 0.20);
  finally
    FreeAndNil(Trc);
  end;
end;

procedure TTestToolRewindDebuggerTrace.TestScrubbedPose3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Trc: TRewindDebuggerAnimTrace;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Trc := TRewindDebuggerAnimTrace.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Trc.SpawnScrubbedPoseInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 112);

    Md := TRewindDebuggerAnimTrace.BuildMarkdownReport(Trc.LastReport, Trc);
    AssertTrue(Pos('SRewindDebugger', Md) > 0);
  finally
    FreeAndNil(Trc);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRewindDebuggerTrace.TestStudioHub184And107thMcpScrubRewindDebuggerTraceTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('rewind_debugger_anim_trace', Entry));
  AssertEquals(464, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_scrub_rewind_debugger_trace","arguments":{"bookmark":"pop_anomaly"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(1, PayloadObj.Integers['detectedPopAnomalies']);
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
  RegisterTest(TTestToolRewindDebuggerTrace);

end.

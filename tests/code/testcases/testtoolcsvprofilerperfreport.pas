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

{ Automated tests for @link(ToolCsvProfilerPerfReport) (Phase 480 — UE 5.5
  `CSV Profiler` & `PerfReportTool` Percentile Regression Gate Studio —
  **Historic 200 UE Studios Milestone** & 123 MCP Tools, 504 `*TestTool*` Tests). }
unit TestToolCsvProfilerPerfReport;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolCsvProfilerPerfReport = class(TCastleTestCase)
  published
    procedure TestCsvProfiler3600FramePercentileGateVsPsoHitchRegression;
    procedure TestPerfReport3dBarsAndMarkdownReport;
    procedure TestHistoric200StudioHubMilestoneAnd123rdMcpCsvPerfTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolCsvProfilerPerfReport, ToolStudioHub, ToolMcpServer;

procedure TTestToolCsvProfilerPerfReport.TestCsvProfiler3600FramePercentileGateVsPsoHitchRegression;
var
  Gate: TCsvProfilerPerfReportGate;
  RepPass, RepWarn, RepBlock: TCsvProfilerPerfReport;
begin
  Gate := TCsvProfilerPerfReportGate.Create;
  try
    Gate.Run := cprOptimizedCl200GreenGate;
    RepPass := Gate.AuditCsvPerfCapture;
    AssertTrue(RepPass.GatePassed);
    AssertEquals(0, RepPass.MissedVSyncFrames);
    AssertTrue(RepPass.CandidateFrameP99Ms < 16.67);

    Gate.Run := cprMinorRhiSpikeWarning;
    RepWarn := Gate.AuditCsvPerfCapture;
    AssertTrue(RepWarn.GatePassed);
    AssertTrue(RepWarn.CandidateFrameP99Ms > RepPass.CandidateFrameP99Ms);

    Gate.Run := cprRegressedPsoHitchBlocked;
    RepBlock := Gate.AuditCsvPerfCapture;
    AssertFalse(RepBlock.GatePassed);
    AssertTrue(RepBlock.MissedVSyncFrames > 30);
  finally
    FreeAndNil(Gate);
  end;
end;

procedure TTestToolCsvProfilerPerfReport.TestPerfReport3dBarsAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Gate: TCsvProfilerPerfReportGate;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Gate := TCsvProfilerPerfReportGate.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Gate.SpawnPerfTelemetryBarsInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TCsvProfilerPerfReportGate.BuildMarkdownReport(Gate.LastReport, Gate);
    AssertTrue(Pos('PerfReportTool', Md) > 0);
  finally
    FreeAndNil(Gate);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolCsvProfilerPerfReport.TestHistoric200StudioHubMilestoneAnd123rdMcpCsvPerfTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('csv_profiler_perfreport_gate', Entry));
  AssertEquals(480, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_audit_csvprofile_perfreport","arguments":{"run":"cl200_green"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['gatePassed']);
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
  RegisterTest(TTestToolCsvProfilerPerfReport);

end.

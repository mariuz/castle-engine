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

{ Automated tests for @link(ToolAutomationDriverSlate) (Phase 490 — Horizon 22
  Finale: UE 5.5 `Automation Driver` Slate UI Locator & WCAG Studio,
  210 UE Studios & 133 MCP Tools). }
unit TestToolAutomationDriverSlate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAutomationDriverSlate = class(TCastleTestCase)
  published
    procedure TestByIdLocatorsWcagContrastGateAndFocusTrapBlocking;
    procedure TestSlateWidgetAudit3dSceneAndMarkdownReport;
    procedure TestStudioHub210MilestoneAnd133rdMcpAutomationDriverTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAutomationDriverSlate, ToolStudioHub, ToolMcpServer;

procedure TTestToolAutomationDriverSlate.TestByIdLocatorsWcagContrastGateAndFocusTrapBlocking;
var
  Run: TSlateAutomationDriverRunner;
  RPass, RPad, RFail: TSlateAutomationDriverReport;
begin
  Run := TSlateAutomationDriverRunner.Create;
  try
    Run.Spec := sadSemanticByIdAndWcagPass;
    RPass := Run.RunAutomationSpec;
    AssertTrue(RPass.SuiteGatePassed);
    AssertEquals(5, RPass.PassedSteps);
    AssertEquals(0, RPass.FocusTrapViolations);
    AssertTrue(RPass.MinWcagContrastRatio >= 4.5);

    Run.Spec := sadGamepadChordFocusCycleAudit;
    RPad := Run.RunAutomationSpec;
    AssertTrue(RPad.SuiteGatePassed);
    AssertEquals(0, RPad.FocusTrapViolations);

    Run.Spec := sadFragilePixelCoordAndFocusTrapFail;
    RFail := Run.RunAutomationSpec;
    AssertFalse(RFail.SuiteGatePassed);
    AssertTrue(RFail.FocusTrapViolations > 0);
    AssertTrue(RFail.MinWcagContrastRatio < 4.5);
  finally
    FreeAndNil(Run);
  end;
end;

procedure TTestToolAutomationDriverSlate.TestSlateWidgetAudit3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Run: TSlateAutomationDriverRunner;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Run := TSlateAutomationDriverRunner.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Run.SpawnSlateWidgetAuditTreeInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 80);

    Md := TSlateAutomationDriverRunner.BuildMarkdownReport(Run.LastReport, Run);
    AssertTrue(Pos('IAutomationDriver', Md) > 0);
  finally
    FreeAndNil(Run);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAutomationDriverSlate.TestStudioHub210MilestoneAnd133rdMcpAutomationDriverTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('unreal_automation_driver_slate_uitest', Entry));
  AssertEquals(490, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_drive_slate_automation_spec","arguments":{"spec":"by_id_wcag"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['suiteGatePassed']);
        AssertEquals(0, PayloadObj.Integers['focusTrapViolations']);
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
  RegisterTest(TTestToolAutomationDriverSlate);

end.

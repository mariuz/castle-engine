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

{ Automated tests for @link(ToolGasPredictionKey) (Phase 484 — UE 5.5
  `GAS` `FPredictionKey` Speculative Activation & Rollback Studio, 204 Studios). }
unit TestToolGasPredictionKey;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolGasPredictionKey = class(TCastleTestCase)
  published
    procedure TestZeroInputLagPredictionAndCleanServerRejectRollback;
    procedure TestPredictionTimeline3dSceneAndMarkdownReport;
    procedure TestStudioHub204And127thMcpPredictGasAbilityWindowTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolGasPredictionKey, ToolStudioHub, ToolMcpServer;

procedure TTestToolGasPredictionKey.TestZeroInputLagPredictionAndCleanServerRejectRollback;
var
  Ev: TGasPredictionKeyEvaluator;
  RepConf, RepRej, RepWait: TGasPredictionKeyReport;
begin
  Ev := TGasPredictionKeyEvaluator.Create;
  try
    Ev.Scenario := gpsServerConfirmedZeroLag;
    RepConf := Ev.EvaluatePredictionWindow;
    AssertSameValue(0.0, RepConf.PerceivedInputLagMs, 0.01);
    AssertSameValue(65.0, RepConf.FinalReconciledMana, 0.01);

    Ev.Scenario := gpsServerRejectedCleanRollback;
    RepRej := Ev.EvaluatePredictionWindow;
    AssertEquals(1, RepRej.RolledBackMontages);
    AssertSameValue(100.0, RepRej.FinalReconciledMana, 0.01);

    Ev.Scenario := gpsUnpredictedServerWaitLag;
    RepWait := Ev.EvaluatePredictionWindow;
    AssertTrue(RepWait.PerceivedInputLagMs > 100.0);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolGasPredictionKey.TestPredictionTimeline3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TGasPredictionKeyEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TGasPredictionKeyEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnPredictionTimelineInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TGasPredictionKeyEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('FScopedPredictionWindow', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGasPredictionKey.TestStudioHub204And127thMcpPredictGasAbilityWindowTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('gameplay_ability_prediction_key', Entry));
  AssertEquals(484, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_predict_gas_ability_window","arguments":{"scenario":"server_reject_rollback"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(1, PayloadObj.Integers['rolledBackMontages']);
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
  RegisterTest(TTestToolGasPredictionKey);

end.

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

{ Automated tests for @link(ToolFunctionalTestFrontend) (Phase 420 — Session
  Frontend Functional Tests, Latent Specs & Ground-Truth Image Diff Studio —
  Horizon 15 Finale: `140` UE Studios & `63` MCP Tools). }
unit TestToolFunctionalTestFrontend;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolFunctionalTestFrontend = class(TCastleTestCase)
  published
    procedure TestCleanGroundTruthSsimPassVsInjectedShaderRegressionDetection;
    procedure TestLatentSpecArena3dSceneAndMarkdownReport;
    procedure TestStudioHub140And63rdMcpRunFunctionalTestsHorizon15Finale;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolFunctionalTestFrontend, ToolStudioHub, ToolMcpServer;

procedure TTestToolFunctionalTestFrontend.TestCleanGroundTruthSsimPassVsInjectedShaderRegressionDetection;
var
  Runner: TFunctionalTestFrontendRunner;
  RepClean, RepReg: TFunctionalTestSuiteReport;
begin
  Runner := TFunctionalTestFrontendRunner.Create;
  try
    Runner.InjectShaderRegression := False;
    Runner.PixelTolerance01 := 0.025;
    RepClean := Runner.RunFunctionalTestSuite;
    AssertTrue(RepClean.SuiteAllGreen);
    AssertEquals(8, RepClean.PassedSpecCount);
    AssertEquals(0, RepClean.FailedSpecCount);
    AssertTrue(RepClean.ImageSsim01 > 0.995);
    AssertTrue(RepClean.ImagePsnrDb > 40.0);

    Runner.InjectShaderRegression := True;
    RepReg := Runner.RunFunctionalTestSuite;
    AssertFalse(RepReg.SuiteAllGreen);
    AssertEquals(1, RepReg.FailedSpecCount);
    AssertTrue(RepReg.FailedPixelRatioPercent > 8.0);
    AssertTrue(RepReg.ImageRmse01 > RepClean.ImageRmse01 * 5.0);
  finally
    FreeAndNil(Runner);
  end;
end;

procedure TTestToolFunctionalTestFrontend.TestLatentSpecArena3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Runner: TFunctionalTestFrontendRunner;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Runner := TFunctionalTestFrontendRunner.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Runner.SpawnFunctionalTestArenaInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 60);

    Md := TFunctionalTestFrontendRunner.BuildMarkdownReport(Runner.LastReport, Runner);
    AssertTrue(Pos('AFunctionalTest', Md) > 0);
  finally
    FreeAndNil(Runner);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolFunctionalTestFrontend.TestStudioHub140And63rdMcpRunFunctionalTestsHorizon15Finale;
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
  AssertTrue(TStudioHubManager.FindStudioById('functional_test_frontend', Entry));
  AssertEquals(420, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_run_functional_tests","arguments":{"injectRegression":false,"pixelTolerance":0.025}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(8, PayloadObj.Integers['passedSpecCount']);
        AssertTrue(PayloadObj.Floats['imageSsim01'] > 0.99);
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
  RegisterTest(TTestToolFunctionalTestFrontend);

end.

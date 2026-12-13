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

{ Automated tests for @link(ToolCommonLoadingScreen) (Phase 486 — UE 5.5
  `CommonLoadingScreen` & Slate Movie-Thread Holdout Studio, 206 Studios). }
unit TestToolCommonLoadingScreen;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolCommonLoadingScreen = class(TCastleTestCase)
  published
    procedure TestZeroMipPopInAnd60HzFirstFrameAfterCurtainHoldout;
    procedure TestLoadingPortal3dSceneAndMarkdownReport;
    procedure TestStudioHub206And129thMcpOrchestrateCommonLoadingScreenTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolCommonLoadingScreen, ToolStudioHub, ToolMcpServer;

procedure TTestToolCommonLoadingScreen.TestZeroMipPopInAnd60HzFirstFrameAfterCurtainHoldout;
var
  Orch: TCommonLoadingScreenOrchestrator;
  RepFull, RepSkip, RepEarly: TCommonLoadingScreenReport;
begin
  Orch := TCommonLoadingScreenOrchestrator.Create;
  try
    Orch.Policy := clhAllSubsystemsReadyPlusHoldout;
    RepFull := Orch.OrchestrateLoadingTransition;
    AssertEquals(0, RepFull.UnstreamedMipPopInCount);
    AssertTrue(RepFull.FirstFrameHitchAfterFadeMs < 16.67);

    Orch.Policy := clhSkipShaderAndTextureWarmup;
    RepSkip := Orch.OrchestrateLoadingTransition;
    AssertTrue(RepSkip.UnstreamedMipPopInCount > 10);

    Orch.Policy := clhPrematureMapLoadCameraPopIn;
    RepEarly := Orch.OrchestrateLoadingTransition;
    AssertTrue(RepEarly.FirstFrameHitchAfterFadeMs > 60.0);
  finally
    FreeAndNil(Orch);
  end;
end;

procedure TTestToolCommonLoadingScreen.TestLoadingPortal3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Orch: TCommonLoadingScreenOrchestrator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Orch := TCommonLoadingScreenOrchestrator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Orch.SpawnLoadingPortalInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 100);

    Md := TCommonLoadingScreenOrchestrator.BuildMarkdownReport(Orch.LastReport, Orch);
    AssertTrue(Pos('ILoadingProcessInterface', Md) > 0);
  finally
    FreeAndNil(Orch);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolCommonLoadingScreen.TestStudioHub206And129thMcpOrchestrateCommonLoadingScreenTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('common_loading_screen_shader_pipelining', Entry));
  AssertEquals(486, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_orchestrate_common_loading_screen","arguments":{"policy":"full_holdout"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['unstreamedMipPopInCount']);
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
  RegisterTest(TTestToolCommonLoadingScreen);

end.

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

{ Automated tests for @link(ToolZenCookOnTheFly) (Phase 440 — `Zen`
  Cook-On-The-Fly Live Target-Device Shader/Texture Network Streamer Studio,
  `160` UE Studios & `83` MCP Tools — Horizon 17 Finale). }
unit TestToolZenCookOnTheFly;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolZenCookOnTheFly = class(TCastleTestCase)
  published
    procedure TestMultiPlatformCotfBootSpeedupAndHotReloadPush;
    procedure TestZenCotf3dDeviceHubSceneAndMarkdownReport;
    procedure TestStudioHub160MilestoneAnd83rdMcpStreamZenCookOnTheFlyTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolZenCookOnTheFly, ToolStudioHub, ToolMcpServer;

procedure TTestToolZenCookOnTheFly.TestMultiPlatformCotfBootSpeedupAndHotReloadPush;
var
  Strm: TZenCookOnTheFlyStreamer;
  Rep: TZenCookOnTheFlyReport;
begin
  Strm := TZenCookOnTheFlyStreamer.Create;
  try
    Rep := Strm.EvaluateCookOnTheFlySession;
    AssertEquals(4, Rep.ConnectedTargetCount);
    AssertEquals(232, Rep.OnDemandPackagesServed);
    AssertTrue(Rep.IterationBootSpeedupX > 300.0);
    AssertTrue(Rep.HotReloadPushLatencyMs < 50.0);
  finally
    FreeAndNil(Strm);
  end;
end;

procedure TTestToolZenCookOnTheFly.TestZenCotf3dDeviceHubSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Strm: TZenCookOnTheFlyStreamer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Strm := TZenCookOnTheFlyStreamer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Strm.SpawnCotfDeviceHubInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 200);

    Md := TZenCookOnTheFlyStreamer.BuildMarkdownReport(Strm.LastReport, Strm);
    AssertTrue(Pos('ICookOnTheFlyNetworkServer', Md) > 0);
  finally
    FreeAndNil(Strm);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolZenCookOnTheFly.TestStudioHub160MilestoneAnd83rdMcpStreamZenCookOnTheFlyTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('zen_cook_on_the_fly_streaming', Entry));
  AssertEquals(440, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_zen_cook_on_the_fly","arguments":{"preset":"all_4","hotReload":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(4, PayloadObj.Integers['connectedTargetCount']);
        AssertTrue(PayloadObj.Floats['iterationBootSpeedupX'] > 300.0);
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
  RegisterTest(TTestToolZenCookOnTheFly);

end.

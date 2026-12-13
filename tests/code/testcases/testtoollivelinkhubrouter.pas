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

{ Automated tests for @link(ToolLiveLinkHubRouter) (Phase 492 — UE 5.5
  `Live Link Hub` (`FLiveLinkHubModule`) Timecode Virtual Subject Router Studio,
  212 Studios). }
unit TestToolLiveLinkHubRouter;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolLiveLinkHubRouter = class(TCastleTestCase)
  published
    procedure TestSmpteGenlockSubMillisecondSkewVsWallClockDesync;
    procedure TestMocapStageHub3dSceneAndMarkdownReport;
    procedure TestStudioHub212And135thMcpRouteLiveLinkHubSubjectsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolLiveLinkHubRouter, ToolStudioHub, ToolMcpServer;

procedure TTestToolLiveLinkHubRouter.TestSmpteGenlockSubMillisecondSkewVsWallClockDesync;
var
  Rt: TLiveLinkHubTimecodeRouter;
  RGen, RLat, RDesync: TLiveLinkHubRouterReport;
begin
  Rt := TLiveLinkHubTimecodeRouter.Create;
  try
    Rt.Mode := llhGenlockedTimecodeBufferAligned;
    RGen := Rt.EvaluateHubRouting;
    AssertTrue(RGen.AllStreamsTimecodeLocked);
    AssertTrue(RGen.MaxInterStreamSkewMs < 0.25);
    AssertEquals(4, RGen.ConnectedEditorClients);

    Rt.Mode := llhLatestFrameLowLatencyBypass;
    RLat := Rt.EvaluateHubRouting;
    AssertTrue(RLat.AllStreamsTimecodeLocked);

    Rt.Mode := llhUnsyncedWallClockDriftDesync;
    RDesync := Rt.EvaluateHubRouting;
    AssertFalse(RDesync.AllStreamsTimecodeLocked);
    AssertTrue(RDesync.MaxInterStreamSkewMs > 30.0);
  finally
    FreeAndNil(Rt);
  end;
end;

procedure TTestToolLiveLinkHubRouter.TestMocapStageHub3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Rt: TLiveLinkHubTimecodeRouter;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Rt := TLiveLinkHubTimecodeRouter.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Rt.SpawnMocapStageHubInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TLiveLinkHubTimecodeRouter.BuildMarkdownReport(Rt.LastReport, Rt);
    AssertTrue(Pos('FLiveLinkHubModule', Md) > 0);
  finally
    FreeAndNil(Rt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolLiveLinkHubRouter.TestStudioHub212And135thMcpRouteLiveLinkHubSubjectsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('live_link_hub_timecode_router', Entry));
  AssertEquals(492, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_route_livelink_hub_subjects","arguments":{"mode":"genlock_timecode"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['allStreamsTimecodeLocked']);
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
  RegisterTest(TTestToolLiveLinkHubRouter);

end.

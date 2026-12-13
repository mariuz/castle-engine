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

{ Automated tests for @link(ToolIoStoreOnDemandHttp) (Phase 500 — Horizon 23
  Finale & Historic 500 Phases Milestone: UE 5.5 `IoStore On-Demand` HTTP
  Chunk Streamer Studio, 220 UE Studios & 143 MCP Tools). }
unit TestToolIoStoreOnDemandHttp;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolIoStoreOnDemandHttp = class(TCastleTestCase)
  published
    procedure TestHttp2RangeCoalescingAndHostLruInstallSavings;
    procedure TestCdnChunkCacheTower3dSceneAndMarkdownReport;
    procedure TestHistoricPhase500StudioHub220And143rdMcpIoStoreOnDemandTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolIoStoreOnDemandHttp, ToolStudioHub, ToolMcpServer;

procedure TTestToolIoStoreOnDemandHttp.TestHttp2RangeCoalescingAndHostLruInstallSavings;
var
  St: TIoStoreOnDemandHttpStreamer;
  RLru, RCold, RMono: TIoStoreOnDemandReport;
begin
  St := TIoStoreOnDemandHttpStreamer.Create;
  try
    St.Mode := iodHttp2CoalescedRangeAndHostLru;
    RLru := St.EvaluateOnDemandStream;
    AssertTrue(RLru.InstantBootPlayable);
    AssertTrue(RLru.InstallFootprintSavedPct > 80.0);
    AssertTrue(RLru.P95ChunkDecodeLatencyMs < 10.0);

    St.Mode := iodColdCdnNoLocalDiskCache;
    RCold := St.EvaluateOnDemandStream;
    AssertTrue(RCold.InstantBootPlayable);
    AssertTrue(RLru.P95ChunkDecodeLatencyMs < RCold.P95ChunkDecodeLatencyMs);

    St.Mode := iodMonolithicFullDownloadInstallGate;
    RMono := St.EvaluateOnDemandStream;
    AssertFalse(RMono.InstantBootPlayable);
    AssertTrue(RMono.InitialBootDownloadGb > 60.0);
  finally
    FreeAndNil(St);
  end;
end;

procedure TTestToolIoStoreOnDemandHttp.TestCdnChunkCacheTower3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  St: TIoStoreOnDemandHttpStreamer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  St := TIoStoreOnDemandHttpStreamer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := St.SpawnCdnChunkCacheTowerInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 88);

    Md := TIoStoreOnDemandHttpStreamer.BuildMarkdownReport(St.LastReport, St);
    AssertTrue(Pos('UIoStoreOnDemandSubsystem', Md) > 0);
  finally
    FreeAndNil(St);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolIoStoreOnDemandHttp.TestHistoricPhase500StudioHub220And143rdMcpIoStoreOnDemandTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('iostore_ondemand_http_chunk_streamer', Entry));
  AssertEquals(500, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_iostore_ondemand_chunks","arguments":{"mode":"http2_lru"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['instantBootPlayable']);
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
  RegisterTest(TTestToolIoStoreOnDemandHttp);

end.

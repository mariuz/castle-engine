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

{ Automated tests for @link(ToolNetworkInsightsPushModel) (Phase 466 — UE 5.5
  `Network Insights` & `PushModel` Bitstream Studio, 186 UE Studios). }
unit TestToolNetworkInsightsPushModel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNetworkInsightsPushModel = class(TCastleTestCase)
  published
    procedure TestPushModelCpuSavingsVsLegacyPollingAndMtuOverflow;
    procedure TestPacketStreams3dSceneAndMarkdownReport;
    procedure TestStudioHub186And109thMcpProfileNetworkInsightsTraceTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNetworkInsightsPushModel, ToolStudioHub, ToolMcpServer;

procedure TTestToolNetworkInsightsPushModel.TestPushModelCpuSavingsVsLegacyPollingAndMtuOverflow;
var
  Prf: TNetworkInsightsPushModelProfiler;
  RepPush, RepLegacy, RepRpc: TNetworkInsightsTraceReport;
begin
  Prf := TNetworkInsightsPushModelProfiler.Create;
  try
    Prf.Profile := ntpPushModelDirtyBitPacked;
    RepPush := Prf.ProfileNetTrace;
    AssertTrue(RepPush.PushModelCpuSavingsPct > 85.0);
    AssertEquals(0, RepPush.MtuFragmentedPackets);

    Prf.Profile := ntpLegacyPollingPropertyCompare;
    RepLegacy := Prf.ProfileNetTrace;
    AssertTrue(RepPush.ServerReplicationCpuMs < RepLegacy.ServerReplicationCpuMs);

    Prf.Profile := ntpRpcBurstMtuSaturation;
    RepRpc := Prf.ProfileNetTrace;
    AssertTrue(RepRpc.MtuFragmentedPackets > 0);
    AssertTrue(RepRpc.MeanPacketBytes > 1200);
  finally
    FreeAndNil(Prf);
  end;
end;

procedure TTestToolNetworkInsightsPushModel.TestPacketStreams3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Prf: TNetworkInsightsPushModelProfiler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Prf := TNetworkInsightsPushModelProfiler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Prf.SpawnPacketStreamsInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 48);

    Md := TNetworkInsightsPushModelProfiler.BuildMarkdownReport(Prf.LastReport, Prf);
    AssertTrue(Pos('PushModel', Md) > 0);
  finally
    FreeAndNil(Prf);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNetworkInsightsPushModel.TestStudioHub186And109thMcpProfileNetworkInsightsTraceTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('network_insights_pushmodel_trace', Entry));
  AssertEquals(466, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_profile_network_insights_trace","arguments":{"profile":"push_model"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['pushModelCpuSavingsPct'] > 85.0);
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
  RegisterTest(TTestToolNetworkInsightsPushModel);

end.

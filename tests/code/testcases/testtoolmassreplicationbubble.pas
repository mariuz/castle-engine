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

{ Automated tests for @link(ToolMassReplicationBubble) (Phase 487 — UE 5.5
  `MassReplication` Client Bubble Studio, 207 Studios & 130th MCP Milestone). }
unit TestToolMassReplicationBubble;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMassReplicationBubble = class(TCastleTestCase)
  published
    procedure TestQuantizedBubble98PctBandwidthReductionOverActorChannels;
    procedure TestMassBubbleRings3dSceneAndMarkdownReport;
    procedure TestStudioHub207And130thMcpMilestoneReplicateMassBubbleTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMassReplicationBubble, ToolStudioHub, ToolMcpServer;

procedure TTestToolMassReplicationBubble.TestQuantizedBubble98PctBandwidthReductionOverActorChannels;
var
  Rep: TMassReplicationBubbleReplicator;
  RQuant, RFloat, RAct: TMassReplicationBubbleReport;
begin
  Rep := TMassReplicationBubbleReplicator.Create;
  try
    Rep.Mode := mrbQuantizedClientBubbleLod;
    RQuant := Rep.EvaluateClientBubble;
    AssertTrue(RQuant.BandwidthSavingsPct > 98.0);
    AssertTrue(RQuant.PerClientBandwidthKbSec < 25.0);

    Rep.Mode := mrbUnquantizedFullFloatBubble;
    RFloat := Rep.EvaluateClientBubble;
    AssertTrue(RQuant.PerClientBandwidthKbSec < RFloat.PerClientBandwidthKbSec * 0.25);

    Rep.Mode := mrbNaivePerPawnAActorChannels;
    RAct := Rep.EvaluateClientBubble;
    AssertTrue(RAct.PerClientBandwidthKbSec > 1000.0);
  finally
    FreeAndNil(Rep);
  end;
end;

procedure TTestToolMassReplicationBubble.TestMassBubbleRings3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Rep: TMassReplicationBubbleReplicator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Rep := TMassReplicationBubbleReplicator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Rep.SpawnMassBubbleRingsInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 350);

    Md := TMassReplicationBubbleReplicator.BuildMarkdownReport(Rep.LastReport, Rep);
    AssertTrue(Pos('AMassClientBubbleInfoBase', Md) > 0);
  finally
    FreeAndNil(Rep);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMassReplicationBubble.TestStudioHub207And130thMcpMilestoneReplicateMassBubbleTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('mass_replication_iris_bubble', Entry));
  AssertEquals(487, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_replicate_mass_client_bubble","arguments":{"mode":"quantized_bubble"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['bandwidthSavingsPct'] > 98.0);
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
  RegisterTest(TTestToolMassReplicationBubble);

end.

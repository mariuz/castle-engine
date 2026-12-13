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

{ Automated tests for @link(ToolFastGeoStreaming) (Phase 482 — UE 5.5
  `FastGeo Streaming` Actorless World Partition Studio, 202 UE Studios). }
unit TestToolFastGeoStreaming;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolFastGeoStreaming = class(TCastleTestCase)
  published
    procedure TestFastGeoZeroActorPostLoad98PctGameThreadHitchElimination;
    procedure TestFastGeoGrid3dSceneAndMarkdownReport;
    procedure TestStudioHub202And125thMcpStreamFastGeoContainersTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolFastGeoStreaming, ToolStudioHub, ToolMcpServer;

procedure TTestToolFastGeoStreaming.TestFastGeoZeroActorPostLoad98PctGameThreadHitchElimination;
var
  St: TFastGeoWorldStreamer;
  RepFast, RepPla, RepLeg: TFastGeoStreamingReport;
begin
  St := TFastGeoWorldStreamer.Create;
  try
    St.Mode := fgsFastGeoActorlessContainers;
    RepFast := St.EvaluateFastGeoCells;
    AssertEquals(5, RepFast.AllocatedUObjectHeaders);
    AssertTrue(RepFast.GameThreadStreamInSpikeMs < 0.30);
    AssertTrue(RepFast.HitchEliminationPct > 98.0);

    St.Mode := fgsPackedLevelActorIsmHybrid;
    RepPla := St.EvaluateFastGeoCells;
    AssertTrue(RepFast.GameThreadStreamInSpikeMs < RepPla.GameThreadStreamInSpikeMs);

    St.Mode := fgsLegacyUObjectActorPostLoad;
    RepLeg := St.EvaluateFastGeoCells;
    AssertTrue(RepLeg.GameThreadStreamInSpikeMs > 12.0);
  finally
    FreeAndNil(St);
  end;
end;

procedure TTestToolFastGeoStreaming.TestFastGeoGrid3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  St: TFastGeoWorldStreamer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  St := TFastGeoWorldStreamer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := St.SpawnFastGeoGridInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 200);

    Md := TFastGeoWorldStreamer.BuildMarkdownReport(St.LastReport, St);
    AssertTrue(Pos('FFastGeoContainer', Md) > 0);
  finally
    FreeAndNil(St);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolFastGeoStreaming.TestStudioHub202And125thMcpStreamFastGeoContainersTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('fastgeo_streaming_world_partition', Entry));
  AssertEquals(482, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_fastgeo_containers","arguments":{"mode":"fastgeo_rhi"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['hitchEliminationPct'] > 98.0);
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
  RegisterTest(TTestToolFastGeoStreaming);

end.

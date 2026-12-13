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

{ Automated tests for @link(ToolHeterogeneousVolumes) (Phase 424 — Local Fog
  Volumes & Sparse VDB Heterogeneous Volume Raymarcher Studio, `144` UE
  Studios & `67` MCP Tools). }
unit TestToolHeterogeneousVolumes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolHeterogeneousVolumes = class(TCastleTestCase)
  published
    procedure TestSparseVdbEmptySpaceSkipBlackbodyKelvinAndAnalyticLocalFog;
    procedure TestVolumetric3dStageSceneAndMarkdownReport;
    procedure TestStudioHub144And67thMcpMarchHeterogeneousVolumesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolHeterogeneousVolumes, ToolStudioHub, ToolMcpServer;

procedure TTestToolHeterogeneousVolumes.TestSparseVdbEmptySpaceSkipBlackbodyKelvinAndAnalyticLocalFog;
var
  Marcher: THeterogeneousVolumeMarcher;
  RepFire: THeterogeneousVolumeReport;
  ColRed, ColWhite: TVector3;
begin
  Marcher := THeterogeneousVolumeMarcher.Create;
  try
    Marcher.Preset := hvpPyroclasticFireballPlume;
    RepFire := Marcher.MarchHeterogeneousVolume;
    AssertEquals(512, RepFire.TotalCandidateBrickSlots);
    AssertTrue(RepFire.OccupiedSparseBrickCount > 20);
    AssertTrue(RepFire.EmptySpaceSkipPercent > 50.0);
    AssertTrue(RepFire.PeakTemperatureKelvin > 1500.0);

    ColRed := THeterogeneousVolumeMarcher.BlackbodyKelvinToRgb(1100.0);
    ColWhite := THeterogeneousVolumeMarcher.BlackbodyKelvinToRgb(4100.0);
    AssertTrue(ColWhite.Z > ColRed.Z + 0.4);

    AssertSameValue(0.0, THeterogeneousVolumeMarcher.AnalyticLocalFogIntegral(0.0, 0.2, 0.5), 1e-4);
    AssertTrue(THeterogeneousVolumeMarcher.AnalyticLocalFogIntegral(10.0, 0.2, 0.5) > 0.8);
  finally
    FreeAndNil(Marcher);
  end;
end;

procedure TTestToolHeterogeneousVolumes.TestVolumetric3dStageSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Marcher: THeterogeneousVolumeMarcher;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Marcher := THeterogeneousVolumeMarcher.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Marcher.SpawnVolumetricStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 150);

    Md := THeterogeneousVolumeMarcher.BuildMarkdownReport(Marcher.LastReport);
    AssertTrue(Pos('UHeterogeneousVolumeComponent', Md) > 0);
  finally
    FreeAndNil(Marcher);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolHeterogeneousVolumes.TestStudioHub144And67thMcpMarchHeterogeneousVolumesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('local_fog_heterogeneous_volumes', Entry));
  AssertEquals(424, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_march_heterogeneous_volumes","arguments":{"preset":"fireball","blackbodyKelvin":3600.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['emptySpaceSkipPercent'] > 50.0);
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
  RegisterTest(TTestToolHeterogeneousVolumes);

end.

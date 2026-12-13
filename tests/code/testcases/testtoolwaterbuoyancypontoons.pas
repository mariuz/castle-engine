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

{ Automated tests for @link(ToolWaterBuoyancyPontoons) (Phase 435 — `Water`
  Multi-Wave Gerstner Ocean Spectrum & 4-Pontoon Hydrodynamic Buoyancy Studio,
  `155` UE Studios & `78` MCP Tools). }
unit TestToolWaterBuoyancyPontoons;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolWaterBuoyancyPontoons = class(TCastleTestCase)
  published
    procedure TestGerstnerDispersionWavesAndArchimedes4PontoonLift;
    procedure TestWaterGerstner3dSceneAndMarkdownReport;
    procedure TestStudioHub155And78thMcpSimulateWaterBuoyancyPontoonsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolWaterBuoyancyPontoons, ToolStudioHub, ToolMcpServer;

procedure TTestToolWaterBuoyancyPontoons.TestGerstnerDispersionWavesAndArchimedes4PontoonLift;
var
  Sim: TWaterBuoyancyPontoonSimulator;
  RepCalm, RepCargo: TWaterBuoyancyReport;
begin
  Sim := TWaterBuoyancyPontoonSimulator.Create;
  try
    Sim.SeaState := wsspCalmHarborSwell;
    RepCalm := Sim.EvaluatePontoonBuoyancy;
    AssertEquals(6, RepCalm.ActiveGerstnerWaves);
    AssertEquals(4, RepCalm.SubmergedPontoonCount);
    AssertTrue(RepCalm.TotalBuoyancyForceKn > 8.0);

    Sim.SeaState := wsspHeavyCargoBallastTrim;
    RepCargo := Sim.EvaluatePontoonBuoyancy;
    AssertTrue(RepCargo.TotalBuoyancyForceKn > RepCalm.TotalBuoyancyForceKn);
  finally
    FreeAndNil(Sim);
  end;
end;

procedure TTestToolWaterBuoyancyPontoons.TestWaterGerstner3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sim: TWaterBuoyancyPontoonSimulator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sim := TWaterBuoyancyPontoonSimulator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sim.SpawnGerstnerHullInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 1200);

    Md := TWaterBuoyancyPontoonSimulator.BuildMarkdownReport(Sim.LastReport, Sim);
    AssertTrue(Pos('UBuoyancyComponent', Md) > 0);
  finally
    FreeAndNil(Sim);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolWaterBuoyancyPontoons.TestStudioHub155And78thMcpSimulateWaterBuoyancyPontoonsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('water_zone_jonswap_swell', Entry));
  AssertEquals(435, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_simulate_water_buoyancy_pontoons","arguments":{"seaState":"gale","simTimeSec":5.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['totalBuoyancyForceKn'] > 5.0);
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
  RegisterTest(TTestToolWaterBuoyancyPontoons);

end.

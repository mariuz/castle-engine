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

{ Automated tests for @link(ToolZoneGraphSmartObjects) (Phase 428 — `ZoneGraph`
  Pedestrian Bezier Lanes & `MassSmartObject` Slot Studio, `148` UE Studios &
  `71` MCP Tools). }
unit TestToolZoneGraphSmartObjects;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolZoneGraphSmartObjects = class(TCastleTestCase)
  published
    procedure TestBezierLanesCrosswalkTagGatingAndZeroConflictSmartObjectSlots;
    procedure TestZoneGraph3dPlazaSceneAndMarkdownReport;
    procedure TestStudioHub148And71stMcpSimulateZoneGraphPedestriansTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolZoneGraphSmartObjects, ToolStudioHub, ToolMcpServer;

procedure TTestToolZoneGraphSmartObjects.TestBezierLanesCrosswalkTagGatingAndZeroConflictSmartObjectSlots;
var
  Sim: TZoneGraphSmartObjectSimulator;
  RepWalk, RepHold: TZoneGraphSmartObjectReport;
begin
  Sim := TZoneGraphSmartObjectSimulator.Create;
  try
    Sim.TrafficMode := ztsWalkCrosswalkOpen;
    RepWalk := Sim.SimulateZoneGraphStep;
    AssertEquals(8, RepWalk.TotalBezierLanes);
    AssertEquals(2, RepWalk.OpenCrosswalkLanes);
    AssertEquals(12, RepWalk.TotalSmartObjectSlots);
    AssertEquals(0, RepWalk.SlotConflictCount);
    AssertEquals(0, RepWalk.WaitingAtRedSignalCount);
    AssertTrue(RepWalk.TotalNetworkArcLengthM > 30.0);

    Sim.TrafficMode := ztsVehiclePriorityHold;
    RepHold := Sim.SimulateZoneGraphStep;
    AssertEquals(0, RepHold.OpenCrosswalkLanes);
    AssertEquals(0, RepHold.SlotConflictCount);
    AssertTrue(RepHold.WaitingAtRedSignalCount > 0);
  finally
    FreeAndNil(Sim);
  end;
end;

procedure TTestToolZoneGraphSmartObjects.TestZoneGraph3dPlazaSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sim: TZoneGraphSmartObjectSimulator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sim := TZoneGraphSmartObjectSimulator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sim.SpawnZoneGraphPlazaInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 400);

    Md := TZoneGraphSmartObjectSimulator.BuildMarkdownReport(Sim.LastReport, Sim);
    AssertTrue(Pos('UMassSmartObjectHandler', Md) > 0);
  finally
    FreeAndNil(Sim);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolZoneGraphSmartObjects.TestStudioHub148And71stMcpSimulateZoneGraphPedestriansTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('mass_smartobject_zonegraph', Entry));
  AssertEquals(428, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_simulate_zonegraph_pedestrians","arguments":{"trafficMode":"rush_hour","simTimeSec":7.5}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['slotConflictCount']);
        AssertEquals(11, PayloadObj.Integers['claimedOrOccupiedSlots']);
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
  RegisterTest(TTestToolZoneGraphSmartObjects);

end.

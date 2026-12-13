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

{ Automated tests for @link(ToolChaosVehicleAeroTherm) (Phase 489 — UE 5.5
  `Chaos Vehicles` Aerofoil Downforce, `DRS` & Tire Thermal Studio, 209 Studios). }
unit TestToolChaosVehicleAeroTherm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosVehicleAeroTherm = class(TCastleTestCase)
  published
    procedure TestAerofoilDownforceDrsDragReductionAndTireThermalWindow;
    procedure TestWindTunnelAeroCar3dSceneAndMarkdownReport;
    procedure TestStudioHub209And132ndMcpVehicleAeroThermalsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosVehicleAeroTherm, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosVehicleAeroTherm.TestAerofoilDownforceDrsDragReductionAndTireThermalWindow;
var
  Ev: TChaosVehicleAeroThermalEvaluator;
  RAero, RDrs, RBlister: TVehicleAeroThermalReport;
begin
  Ev := TChaosVehicleAeroThermalEvaluator.Create;
  try
    Ev.Mode := vatActiveAeroHighDownforceWindow;
    RAero := Ev.EvaluateAeroThermals;
    AssertTrue(RAero.OptimalThermalGripWindow);
    AssertTrue(RAero.TotalDownforceNewtons > 9000.0);
    AssertTrue(RAero.PeakCorneringLateralG > 3.0);

    Ev.Mode := vatDrsSlipstreamStraightaway;
    RDrs := Ev.EvaluateAeroThermals;
    AssertTrue(RDrs.TotalAeroDragNewtons < RAero.TotalAeroDragNewtons * 0.80);
    AssertTrue(RDrs.SpeedKmh > RAero.SpeedKmh + 40.0);

    Ev.Mode := vatOverheatedBlisteredTiresZeroAero;
    RBlister := Ev.EvaluateAeroThermals;
    AssertFalse(RBlister.OptimalThermalGripWindow);
    AssertTrue(RBlister.PeakCorneringLateralG < 1.5);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolChaosVehicleAeroTherm.TestWindTunnelAeroCar3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TChaosVehicleAeroThermalEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TChaosVehicleAeroThermalEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnAeroTunnelCarInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 180);

    Md := TChaosVehicleAeroThermalEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('FVehicleAerofoilConfig', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosVehicleAeroTherm.TestStudioHub209And132ndMcpVehicleAeroThermalsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_vehicles_aerodynamics_downforce', Entry));
  AssertEquals(489, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_vehicle_aero_thermals","arguments":{"mode":"active_aero"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['optimalThermalGripWindow']);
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
  RegisterTest(TTestToolChaosVehicleAeroTherm);

end.

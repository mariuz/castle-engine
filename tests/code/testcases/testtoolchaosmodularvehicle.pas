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

{ Automated tests for @link(ToolChaosModularVehicle) (Phase 434 — `Chaos Modular
  Vehicle` & `UClusterUnionComponent` Live Weld/Detach Mass-Inertia Sim Studio,
  `154` UE Studios & `77` MCP Tools). }
unit TestToolChaosModularVehicle;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosModularVehicle = class(TCastleTestCase)
  published
    procedure TestClusterUnionSteinerInertiaAndAsymmetricBreakoffShift;
    procedure TestModularCluster3dSceneAndMarkdownReport;
    procedure TestStudioHub154And77thMcpSimulateChaosModularClusterTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosModularVehicle, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosModularVehicle.TestClusterUnionSteinerInertiaAndAsymmetricBreakoffShift;
var
  Sim: TChaosModularVehicleSimulator;
  RepFull, RepDamaged: TChaosModularClusterReport;
begin
  Sim := TChaosModularVehicleSimulator.Create;
  try
    Sim.ActivePreset := cmrpFullArmored8ModuleUnion;
    RepFull := Sim.EvaluateClusterUnion;
    AssertEquals(8, RepFull.AttachedModuleCount);
    AssertEquals(0, RepFull.DetachedDebrisCount);
    AssertSameValue(0.0, RepFull.CompositeCenterOfMass.X, 0.001);
    AssertSameValue(0.0, RepFull.AsymmetricYawTorqueNm, 0.1);
    AssertTrue(RepFull.InertiaTensorDiagKgM2.Y > 300.0);

    Sim.ActivePreset := cmrpPortSideDetachedDamage;
    RepDamaged := Sim.EvaluateClusterUnion;
    AssertEquals(6, RepDamaged.AttachedModuleCount);
    AssertEquals(2, RepDamaged.DetachedDebrisCount);
    AssertTrue(RepDamaged.TotalClusterMassKg < RepFull.TotalClusterMassKg);
    AssertTrue(RepDamaged.CompositeCenterOfMass.X > 0.10); // Shifted starboard (+X)
    AssertTrue(Abs(RepDamaged.AsymmetricYawTorqueNm) > 500.0);
  finally
    FreeAndNil(Sim);
  end;
end;

procedure TTestToolChaosModularVehicle.TestModularCluster3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sim: TChaosModularVehicleSimulator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sim := TChaosModularVehicleSimulator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sim.SpawnModularClusterInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 70);

    Md := TChaosModularVehicleSimulator.BuildMarkdownReport(Sim.LastReport, Sim);
    AssertTrue(Pos('UClusterUnionComponent', Md) > 0);
  finally
    FreeAndNil(Sim);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosModularVehicle.TestStudioHub154And77thMcpSimulateChaosModularClusterTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_modular_vehicle_sim', Entry));
  AssertEquals(434, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_simulate_chaos_modular_cluster","arguments":{"preset":"port_damage"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(6, PayloadObj.Integers['attachedModuleCount']);
        AssertEquals(2, PayloadObj.Integers['detachedDebrisCount']);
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
  RegisterTest(TTestToolChaosModularVehicle);

end.

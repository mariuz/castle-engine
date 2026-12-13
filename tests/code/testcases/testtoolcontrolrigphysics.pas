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

{ Automated tests for @link(ToolControlRigPhysics) (Phase 485 — UE 5.5
  `Control Rig Physics` In-Rig World-Space RBAN Chain Studio, 205 Studios). }
unit TestToolControlRigPhysics;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolControlRigPhysics = class(TCastleTestCase)
  published
    procedure TestZeroCapsulePenetrationAndWorldSpaceCentrifugalSweep;
    procedure TestRigPhysicsCharacter3dSceneAndMarkdownReport;
    procedure TestStudioHub205And128thMcpSimulateControlRigPhysicsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolControlRigPhysics, ToolStudioHub, ToolMcpServer;

procedure TTestToolControlRigPhysics.TestZeroCapsulePenetrationAndWorldSpaceCentrifugalSweep;
var
  Sim: TControlRigPhysicsSimulator;
  RepWorld, RepComp, RepFk: TControlRigPhysicsReport;
begin
  Sim := TControlRigPhysicsSimulator.Create;
  try
    Sim.Mode := crpWorldSpaceCoriolisDamped;
    RepWorld := Sim.StepRigPhysicsSolver;
    AssertSameValue(0.0, RepWorld.MaxBodyPenetrationMm, 0.01);
    AssertTrue(RepWorld.CentrifugalLagAngleDeg > 20.0);

    Sim.Mode := crpComponentSpaceStiffSpring;
    RepComp := Sim.StepRigPhysicsSolver;
    AssertTrue(RepWorld.CentrifugalLagAngleDeg > RepComp.CentrifugalLagAngleDeg * 3.0);

    Sim.Mode := crpUncollidedKinematicClip;
    RepFk := Sim.StepRigPhysicsSolver;
    AssertTrue(RepFk.MaxBodyPenetrationMm > 40.0);
  finally
    FreeAndNil(Sim);
  end;
end;

procedure TTestToolControlRigPhysics.TestRigPhysicsCharacter3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sim: TControlRigPhysicsSimulator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sim := TControlRigPhysicsSimulator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sim.SpawnRigPhysicsCharacterInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TControlRigPhysicsSimulator.BuildMarkdownReport(Sim.LastReport, Sim);
    AssertTrue(Pos('URigPhysicsSolverComponent', Md) > 0);
  finally
    FreeAndNil(Sim);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolControlRigPhysics.TestStudioHub205And128thMcpSimulateControlRigPhysicsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('control_rig_physics_rigidbody_anim', Entry));
  AssertEquals(485, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_simulate_controlrig_physics","arguments":{"mode":"world_space"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertSameValue(0.0, PayloadObj.Floats['maxBodyPenetrationMm'], 0.01);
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
  RegisterTest(TTestToolControlRigPhysics);

end.

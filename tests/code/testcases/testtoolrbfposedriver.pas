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

{ Automated tests for @link(ToolRbfPoseDriver) (Phase 443 — `UPoseAsset` &
  Radial Basis Function `AnimNode_PoseDriver` Corrective Morph Studio, `163`
  UE Studios & `86` MCP Tools). }
unit TestToolRbfPoseDriver;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolRbfPoseDriver = class(TCastleTestCase)
  published
    procedure TestPartitionOfUnityRbfKernelsAndDominantPoseSelection;
    procedure TestShoulderRbf3dSceneAndMarkdownReport;
    procedure TestStudioHub163And86thMcpSolveRbfPoseDriverTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolRbfPoseDriver, ToolStudioHub, ToolMcpServer;

procedure TTestToolRbfPoseDriver.TestPartitionOfUnityRbfKernelsAndDominantPoseSelection;
var
  Sol: TRbfPoseDriverSolver;
  RepOver, RepFwd: TRbfPoseDriverReport;
begin
  Sol := TRbfPoseDriverSolver.Create;
  try
    Sol.KernelFunction := rkfGaussianSmooth;
    Sol.PosePreset := djppOverheadAbduction115Deg;
    RepOver := Sol.SolvePoseDriverWeights;
    AssertSameValue(1.0, RepOver.WeightSum, 0.0005);
    AssertEquals('Pose_Overhead120_ScapulaLift', RepOver.DominantPoseName);
    AssertTrue(RepOver.DominantMorphValue > 0.55);

    Sol.PosePreset := djppCrossBodyReachFwd75Deg;
    Sol.KernelFunction := rkfCubicFalloff;
    RepFwd := Sol.SolvePoseDriverWeights;
    AssertSameValue(1.0, RepFwd.WeightSum, 0.0005);
    AssertEquals('Pose_FwdReach80_PectoralFold', RepFwd.DominantPoseName);
  finally
    FreeAndNil(Sol);
  end;
end;

procedure TTestToolRbfPoseDriver.TestShoulderRbf3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sol: TRbfPoseDriverSolver;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sol := TRbfPoseDriverSolver.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sol.SpawnShoulderRbfRigInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 180);

    Md := TRbfPoseDriverSolver.BuildMarkdownReport(Sol.LastReport, Sol);
    AssertTrue(Pos('FAnimNode_PoseDriver', Md) > 0);
  finally
    FreeAndNil(Sol);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRbfPoseDriver.TestStudioHub163And86thMcpSolveRbfPoseDriverTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('skeleton_curve_morph_pose_driver', Entry));
  AssertEquals(443, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_solve_rbf_pose_driver","arguments":{"pose":"overhead","kernel":"gaussian"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals('Pose_Overhead120_ScapulaLift', PayloadObj.Strings['dominantPoseName']);
        AssertSameValue(1.0, PayloadObj.Floats['weightSum'], 0.001);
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
  RegisterTest(TTestToolRbfPoseDriver);

end.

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

{ Automated tests for @link(ToolCharacterTrajectoryPred) (Phase 493 — UE 5.5
  `Motion Trajectory` (`UCharacterTrajectoryComponent`) Predictor Studio,
  213 Studios). }
unit TestToolCharacterTrajectoryPred;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolCharacterTrajectoryPred = class(TCastleTestCase)
  published
    procedure TestSpringDamperTrajectoryArcVsLinearOvershoot;
    procedure TestTrajectoryRibbon3dSceneAndMarkdownReport;
    procedure TestStudioHub213And136thMcpPredictCharacterTrajectoryTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolCharacterTrajectoryPred, ToolStudioHub, ToolMcpServer;

procedure TTestToolCharacterTrajectoryPred.TestSpringDamperTrajectoryArcVsLinearOvershoot;
var
  Pr: TCharacterTrajectoryPredictor;
  RSpring, RStrafe, RLin: TCharacterTrajectoryReport;
begin
  Pr := TCharacterTrajectoryPredictor.Create;
  try
    Pr.Mode := ctpSpringDamperBankingArc;
    RSpring := Pr.EvaluateTrajectory;
    AssertTrue(RSpring.TrajectoryArcSmooth);
    AssertTrue(RSpring.ApexTurnOvershootCm < 2.0);
    AssertEquals(24, RSpring.TotalTrajectorySamples);

    Pr.Mode := ctpStrafeLockTargetFacing;
    RStrafe := Pr.EvaluateTrajectory;
    AssertTrue(RStrafe.TrajectoryArcSmooth);

    Pr.Mode := ctpLinearExtrapolationOvershoot;
    RLin := Pr.EvaluateTrajectory;
    AssertFalse(RLin.TrajectoryArcSmooth);
    AssertTrue(RLin.ApexTurnOvershootCm > 50.0);
  finally
    FreeAndNil(Pr);
  end;
end;

procedure TTestToolCharacterTrajectoryPred.TestTrajectoryRibbon3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Pr: TCharacterTrajectoryPredictor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Pr := TCharacterTrajectoryPredictor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Pr.SpawnTrajectoryRibbonInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 200);

    Md := TCharacterTrajectoryPredictor.BuildMarkdownReport(Pr.LastReport, Pr);
    AssertTrue(Pos('UCharacterTrajectoryComponent', Md) > 0);
  finally
    FreeAndNil(Pr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolCharacterTrajectoryPred.TestStudioHub213And136thMcpPredictCharacterTrajectoryTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('motion_trajectory_character_predictor', Entry));
  AssertEquals(493, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_predict_character_trajectory","arguments":{"mode":"spring_damper"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['trajectoryArcSmooth']);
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
  RegisterTest(TTestToolCharacterTrajectoryPred);

end.

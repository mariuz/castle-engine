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

{ Automated tests for @link(ToolGameplayCameraSystem) (Phase 417 — UE 5.5
  Gameplay Camera System Node Evaluator & BlendStack Director, `137` UE
  Studios & `60` MCP Tools). }
unit TestToolGameplayCameraSystem;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolGameplayCameraSystem = class(TCastleTestCase)
  published
    procedure TestBlendStackPartitionOfUnityFovTransitionsAndWhiskerCollisionPush;
    procedure TestCameraStage3dSceneAndDirectorModes;
    procedure TestStudioHub137And60thMcpEvaluateGameplayCameraTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolGameplayCameraSystem, ToolStudioHub, ToolMcpServer;

procedure TTestToolGameplayCameraSystem.TestBlendStackPartitionOfUnityFovTransitionsAndWhiskerCollisionPush;
var
  Eval: TGameplayCameraSystemEvaluator;
  RepCombatWall, RepCombatClear, RepAds, RepSprint: TGameplayCameraEvalReport;
begin
  Eval := TGameplayCameraSystemEvaluator.Create;
  try
    Eval.ActiveMode := gcrmCombatLockOn;
    Eval.CrossfadeAlpha := 0.75;
    Eval.EnableWallObstruction := True;
    RepCombatWall := Eval.EvaluateCameraSystem;
    AssertSameValue(1.0, RepCombatWall.BlendWeightSum, 1e-4);
    AssertTrue(RepCombatWall.CollisionPushActive);
    AssertTrue(RepCombatWall.EffectiveArmLengthM < RepCombatWall.RawUnoccludedArmLengthM);

    Eval.EnableWallObstruction := False;
    RepCombatClear := Eval.EvaluateCameraSystem;
    AssertFalse(RepCombatClear.CollisionPushActive);
    AssertSameValue(RepCombatClear.RawUnoccludedArmLengthM, RepCombatClear.EffectiveArmLengthM, 1e-4);

    { ADS short boom (1.45m) is naturally inside the 2.15m wall without whisker compression }
    Eval.EnableWallObstruction := True;
    Eval.ActiveMode := gcrmOverShoulderAds;
    Eval.CrossfadeAlpha := 1.0;
    RepAds := Eval.EvaluateCameraSystem;
    AssertFalse(RepAds.CollisionPushActive);
    AssertSameValue(46.0, RepAds.BlendedFieldOfViewDeg, 1e-2);

    Eval.ActiveMode := gcrmSprintWideChase;
    Eval.CrossfadeAlpha := 1.0;
    RepSprint := Eval.EvaluateCameraSystem;
    AssertSameValue(94.0, RepSprint.BlendedFieldOfViewDeg, 1e-2);
    AssertTrue(RepSprint.CollisionPushActive);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolGameplayCameraSystem.TestCameraStage3dSceneAndDirectorModes;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TGameplayCameraSystemEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TGameplayCameraSystemEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnCameraStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 80);

    Md := TGameplayCameraSystemEvaluator.BuildMarkdownReport(Eval.LastReport, Eval);
    AssertTrue(Pos('FCameraBlendStack', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGameplayCameraSystem.TestStudioHub137And60thMcpEvaluateGameplayCameraTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('gameplay_camera_system', Entry));
  AssertEquals(417, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_gameplay_camera","arguments":{"rigMode":"ads","wallObstruction":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['blendedFieldOfViewDeg'] < 55.0);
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
  RegisterTest(TTestToolGameplayCameraSystem);

end.

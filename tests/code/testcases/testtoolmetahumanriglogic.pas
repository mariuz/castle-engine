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

{ Automated tests for @link(ToolMetaHumanRigLogic) (Phase 415 — MetaHuman
  Facial ControlBoard, 52-FACS Blendshapes & RigLogic Wrinkle Solver,
  `135` UE Studios & `58` MCP Tools). }
unit TestToolMetaHumanRigLogic;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMetaHumanRigLogic = class(TCastleTestCase)
  published
    procedure Test52ArkitFacsMappingQuadraticPsdCombosAndWrinkleZones;
    procedure TestVisemeCurvesAndDeformed3dHeadMeshBuilder;
    procedure TestStudioHub135And58thMcpEvaluateMetaHumanRigLogicTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMetaHumanRigLogic, ToolStudioHub, ToolMcpServer;

procedure TTestToolMetaHumanRigLogic.Test52ArkitFacsMappingQuadraticPsdCombosAndWrinkleZones;
var
  Solver: TMetaHumanRigLogicSolver;
  RepNeutral, RepSmile, RepSnarl: TMetaHumanRigLogicReport;
  ChSmileL: TMetaHumanFacsChannel;
begin
  Solver := TMetaHumanRigLogicSolver.Create;
  try
    Solver.ApplyExpressionPreset(mhpkNeutralRest);
    RepNeutral := Solver.EvaluateRigLogic;
    AssertEquals(52, RepNeutral.TotalFacsChannelCount);
    AssertEquals(0, RepNeutral.ActiveFacsChannelCount);

    Solver.ApplyExpressionPreset(mhpkJoyfulSmile);
    RepSmile := Solver.EvaluateRigLogic;
    AssertTrue(RepSmile.ActiveFacsChannelCount >= 8);
    AssertTrue(RepSmile.ActivePsdComboCount >= 2);
    AssertTrue(RepSmile.WrinkleZoneWeights[mhwzCrowsFeetSquint] > 0.35);

    { Quadratic PSD reduces smile corner pull when jaw is also open to prevent self-intersection }
    ChSmileL := Solver.GetFacsChannel(23);
    AssertTrue(ChSmileL.PsdCorrectedWeight < ChSmileL.RawWeight);

    Solver.ApplyExpressionPreset(mhpkFierceSnarl);
    RepSnarl := Solver.EvaluateRigLogic;
    AssertTrue(Solver.FindFacsWeight('noseSneerLeft') > 0.85);
    AssertTrue(RepSnarl.WrinkleZoneWeights[mhwzForeheadBrow] > 0.45);
    AssertTrue(RepSnarl.WrinkleZoneWeights[mhwzNasolabialChin] > 0.40);
  finally
    FreeAndNil(Solver);
  end;
end;

procedure TTestToolMetaHumanRigLogic.TestVisemeCurvesAndDeformed3dHeadMeshBuilder;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Solver: TMetaHumanRigLogicSolver;
  Rep: TMetaHumanRigLogicReport;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Solver := TMetaHumanRigLogicSolver.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Solver.ApplyVisemeCurveAtTime(0.25);
    Rep := Solver.LastReport;
    AssertTrue(Rep.JawPitchDegrees > 5.0);

    Solver.ApplyExpressionPreset(mhpkAstonishedJawOpen);
    Scene := Solver.SpawnMetaHumanHeadInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 500);

    Md := TMetaHumanRigLogicSolver.BuildMarkdownReport(Solver.LastReport, Solver);
    AssertTrue(Pos('RigLogic', Md) > 0);
  finally
    FreeAndNil(Solver);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMetaHumanRigLogic.TestStudioHub135And58thMcpEvaluateMetaHumanRigLogicTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('metahuman_riglogic', Entry));
  AssertEquals(415, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_metahuman_riglogic","arguments":{"preset":"snarl","showWrinkleHeat":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(52, PayloadObj.Integers['totalFacsChannelCount']);
        AssertTrue(PayloadObj.Integers['activeFacsChannelCount'] >= 6);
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
  RegisterTest(TTestToolMetaHumanRigLogic);

end.

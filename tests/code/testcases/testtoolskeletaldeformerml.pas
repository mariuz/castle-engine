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

{ Automated tests for @link(ToolSkeletalDeformerMl) (Phase 425 — Optimus
  Deformer Graph & Neural Morph `ML Deformer` Studio, `145` UE Studios &
  `68` MCP Tools). }
unit TestToolSkeletalDeformerMl;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSkeletalDeformerMl = class(TCastleTestCase)
  published
    procedure TestLbsCollapseVsDqsVsNeuralMorphMlDeformerFemAccuracy;
    procedure TestDeformed3dLimbSceneAndMarkdownReport;
    procedure TestStudioHub145And68thMcpEvaluateMlDeformerTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSkeletalDeformerMl, ToolStudioHub, ToolMcpServer;

procedure TTestToolSkeletalDeformerMl.TestLbsCollapseVsDqsVsNeuralMorphMlDeformerFemAccuracy;
var
  Eval: TSkeletalMlDeformerEvaluator;
  RepLbs, RepDqs, RepMl: TSkeletalMlDeformerReport;
begin
  Eval := TSkeletalMlDeformerEvaluator.Create;
  try
    Eval.ElbowFlexionDeg := 120.0;

    Eval.ActiveKernel := mdkLinearBlendLbs;
    RepLbs := Eval.EvaluateDeformerGraph;
    AssertTrue(RepLbs.VolumeRetentionPercent < 80.0);

    Eval.ActiveKernel := mdkDualQuaternionDqs;
    RepDqs := Eval.EvaluateDeformerGraph;
    AssertTrue(RepDqs.VolumeRetentionPercent > RepLbs.VolumeRetentionPercent + 15.0);
    AssertTrue(RepDqs.GroundTruthFemRmseMm < RepLbs.GroundTruthFemRmseMm);

    Eval.ActiveKernel := mdkNeuralMorphMlDeformer;
    RepMl := Eval.EvaluateDeformerGraph;
    AssertTrue(RepMl.GroundTruthFemRmseMm < 1.25);
    AssertTrue(RepMl.GroundTruthFemRmseMm < RepDqs.GroundTruthFemRmseMm * 0.3);
    AssertTrue(RepMl.ActiveMorphBasisCount >= 6);
    AssertTrue(RepMl.PeakNeuralDeltaMm > 15.0);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolSkeletalDeformerMl.TestDeformed3dLimbSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TSkeletalMlDeformerEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TSkeletalMlDeformerEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnDeformedLimbInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 500);

    Md := TSkeletalMlDeformerEvaluator.BuildMarkdownReport(Eval.LastReport);
    AssertTrue(Pos('UMLDeformerAsset', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSkeletalDeformerMl.TestStudioHub145And68thMcpEvaluateMlDeformerTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('skeletal_deformer_ml_nni', Entry));
  AssertEquals(425, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_ml_deformer","arguments":{"kernel":"neural_morph","elbowFlexionDeg":118.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['groundTruthFemRmseMm'] < 1.5);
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
  RegisterTest(TTestToolSkeletalDeformerMl);

end.

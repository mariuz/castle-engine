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

{ Automated tests for @link(ToolDataflowFracture) (Phase 421 — Chaos Fracture
  & `UDataflow` Geometry Collection Node Graph Studio, `141` UE Studios &
  `64` MCP Tools). }
unit TestToolDataflowFracture;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolDataflowFracture = class(TCastleTestCase)
  published
    procedure TestVoronoiRadialBrickFractureAndStrainClusterRelease;
    procedure TestExplodedViewDisplacementAnd3dCollectionScene;
    procedure TestStudioHub141And64thMcpEvaluateDataflowFractureTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolDataflowFracture, ToolStudioHub, ToolMcpServer;

procedure TTestToolDataflowFracture.TestVoronoiRadialBrickFractureAndStrainClusterRelease;
var
  Eval: TDataflowFractureEvaluator;
  RepLow, RepHigh, RepRad: TDataflowFractureReport;
begin
  Eval := TDataflowFractureEvaluator.Create;
  try
    Eval.Pattern := dfpUniformVoronoi;
    Eval.AppliedImpactStrainKPa := 120.0;
    RepLow := Eval.EvaluateDataflowGraph;
    AssertEquals(36, RepLow.Level2LeafShardCount);
    AssertEquals(0, RepLow.BrokenShardCount);
    AssertEquals(RepLow.ConnectivityEdgeCount, RepLow.IntactConnectivityEdges);

    Eval.AppliedImpactStrainKPa := 950.0;
    RepHigh := Eval.EvaluateDataflowGraph;
    AssertTrue(RepHigh.BrokenShardCount > 8);
    AssertTrue(RepHigh.IntactConnectivityEdges < RepLow.IntactConnectivityEdges);

    Eval.Pattern := dfpRadialImpactSpiderweb;
    RepRad := Eval.EvaluateDataflowGraph;
    AssertEquals(40, RepRad.Level2LeafShardCount);
    AssertEquals(5, RepRad.Level1ClusterCount);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolDataflowFracture.TestExplodedViewDisplacementAnd3dCollectionScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TDataflowFractureEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TDataflowFractureEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Eval.AppliedImpactStrainKPa := 0.0;
    Eval.ExplodedViewFactor := 0.0;
    Eval.EvaluateDataflowGraph;
    AssertSameValue(0.0, (Eval.GetShard(0).CentroidDisplaced - Eval.GetShard(0).CentroidRest).Length, 1e-4);

    Eval.ExplodedViewFactor := 0.75;
    Eval.EvaluateDataflowGraph;
    AssertTrue((Eval.GetShard(0).CentroidDisplaced - Eval.GetShard(0).CentroidRest).Length > 0.25);

    Scene := Eval.SpawnFractureCollectionInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 200);

    Md := TDataflowFractureEvaluator.BuildMarkdownReport(Eval.LastReport);
    AssertTrue(Pos('UDataflow', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolDataflowFracture.TestStudioHub141And64thMcpEvaluateDataflowFractureTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('dataflow_fracture_graph', Entry));
  AssertEquals(421, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_dataflow_fracture","arguments":{"pattern":"radial","impactStrainKPa":820.0,"explodeFactor":0.45}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(40, PayloadObj.Integers['level2LeafShardCount']);
        AssertTrue(PayloadObj.Integers['brokenShardCount'] > 0);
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
  RegisterTest(TTestToolDataflowFracture);

end.

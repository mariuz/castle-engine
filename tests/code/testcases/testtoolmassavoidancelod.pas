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

{ Automated tests for @link(ToolMassAvoidanceLod) (Phase 437 — `MassAvoidance`
  Predictive `TTC` Steering Forces & 4-Bucket `MassLOD` Collector Studio, `157`
  UE Studios & `80` MCP Tools). }
unit TestToolMassAvoidanceLod;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMassAvoidanceLod = class(TCastleTestCase)
  published
    procedure TestZeroCapsuleOverlapsStandingPillarsAnd4BucketMassLodSavings;
    procedure TestMassAvoidance3dSceneAndMarkdownReport;
    procedure TestStudioHub157And80thMcpEvaluateMassAvoidanceForcesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMassAvoidanceLod, ToolStudioHub, ToolMcpServer;

procedure TTestToolMassAvoidanceLod.TestZeroCapsuleOverlapsStandingPillarsAnd4BucketMassLodSavings;
var
  Eval: TMassAvoidanceLodEvaluator;
  Rep: TMassAvoidanceLodReport;
begin
  Eval := TMassAvoidanceLodEvaluator.Create;
  try
    Rep := Eval.EvaluateAvoidanceAndLod;
    AssertEquals(32, Rep.TotalEntityCount);
    AssertEquals(0, Rep.CapsuleOverlapCount);
    AssertEquals(32, Rep.HighLodCount + Rep.MediumLodCount + Rep.LowLodCount + Rep.OffLodCount);
    AssertTrue(Rep.LodTickCpuSavedPct > 50.0);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolMassAvoidanceLod.TestMassAvoidance3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TMassAvoidanceLodEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TMassAvoidanceLodEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnMassAvoidanceInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 280);

    Md := TMassAvoidanceLodEvaluator.BuildMarkdownReport(Eval.LastReport);
    AssertTrue(Pos('UMassSimulationLODProcessor', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMassAvoidanceLod.TestStudioHub157And80thMcpEvaluateMassAvoidanceForcesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('mass_avoidance_navmesh_lanes', Entry));
  AssertEquals(437, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_mass_avoidance_forces","arguments":{"scenario":"concourse"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['capsuleOverlapCount']);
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
  RegisterTest(TTestToolMassAvoidanceLod);

end.

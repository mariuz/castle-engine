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

{ Automated tests for @link(ToolNaniteTessellation) (Phase 423 — Nanite
  Programmable Adaptive Tessellation & Micro-Displacement Studio,
  `143` UE Studios & `66` MCP Tools). }
unit TestToolNaniteTessellation;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNaniteTessellation = class(TCastleTestCase)
  published
    procedure TestAdaptiveEdgeDiceAmplificationCenterShiftAndZeroSeamCracks;
    procedure TestDisplaced3dSurfaceSceneAndMarkdownReport;
    procedure TestStudioHub143And66thMcpEvaluateNaniteDisplacementTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNaniteTessellation, ToolStudioHub, ToolMcpServer;

procedure TTestToolNaniteTessellation.TestAdaptiveEdgeDiceAmplificationCenterShiftAndZeroSeamCracks;
var
  Eval: TNaniteTessellationEvaluator;
  RepFine, RepCoarse, RepOutward, RepEngrave: TNaniteTessellationReport;
begin
  Eval := TNaniteTessellationEvaluator.Create;
  try
    Eval.TargetEdgePixels := 2.0;
    RepFine := Eval.EvaluateNaniteTessellation;
    AssertEquals(0, RepFine.SharedEdgeCrackCount);
    AssertTrue(RepFine.MicroTessellatedTriangleCount > 4000);

    Eval.TargetEdgePixels := 4.0;
    RepCoarse := Eval.EvaluateNaniteTessellation;
    AssertTrue(RepFine.MicroTessellatedTriangleCount > RepCoarse.MicroTessellatedTriangleCount * 2);

    Eval.DisplacementCenter01 := 0.0;
    RepOutward := Eval.EvaluateNaniteTessellation;
    AssertTrue(RepOutward.MinDisplacedHeightCm >= -0.01);

    Eval.DisplacementCenter01 := 1.0;
    RepEngrave := Eval.EvaluateNaniteTessellation;
    AssertTrue(RepEngrave.MaxDisplacedHeightCm <= 0.01);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolNaniteTessellation.TestDisplaced3dSurfaceSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TNaniteTessellationEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TNaniteTessellationEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Eval.SurfaceKind := ndsMoltenBasaltFissures;
    Scene := Eval.SpawnTessellatedSurfaceInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 1500);

    Md := TNaniteTessellationEvaluator.BuildMarkdownReport(Eval.LastReport);
    AssertTrue(Pos('FNaniteTessellation', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNaniteTessellation.TestStudioHub143And66thMcpEvaluateNaniteDisplacementTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('nanite_tessellation_displacement', Entry));
  AssertEquals(423, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_nanite_displacement","arguments":{"surface":"basalt","targetEdgePixels":2.0,"magnitudeCm":28.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['sharedEdgeCrackCount']);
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
  RegisterTest(TTestToolNaniteTessellation);

end.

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

{ Automated tests for @link(ToolMaterialAnalyzerVgpr) (Phase 469 — UE 5.5
  `Material Analyzer` & `VGPR` Wave Occupancy Studio, 189 UE Studios). }
unit TestToolMaterialAnalyzerVgpr;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMaterialAnalyzerVgpr = class(TCastleTestCase)
  published
    procedure TestStaticSwitchConsolidation90PctReductionAndHalfFloatWaveBoost;
    procedure TestOccupancyTowers3dSceneAndMarkdownReport;
    procedure TestStudioHub189And112thMcpAnalyzeMaterialVgprPermutationsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMaterialAnalyzerVgpr, ToolStudioHub, ToolMcpServer;

procedure TTestToolMaterialAnalyzerVgpr.TestStaticSwitchConsolidation90PctReductionAndHalfFloatWaveBoost;
var
  Opt: TMaterialAnalyzerVgprOptimizer;
  RepRaw, RepCons, RepHalf: TMaterialAnalyzerVgprReport;
begin
  Opt := TMaterialAnalyzerVgprOptimizer.Create;
  try
    Opt.Mode := mamUnoptimizedSwitchExplosion;
    RepRaw := Opt.AnalyzePermutations;
    AssertEquals(64, RepRaw.CompiledPermutations);
    AssertSameValue(25.0, RepRaw.MeanSimdOccupancyPct, 0.5);

    Opt.Mode := mamConsolidatedDynamicUniforms;
    RepCons := Opt.AnalyzePermutations;
    AssertTrue(RepCons.PermutationReductionPct > 90.0);

    Opt.Mode := mamHalfFloatVgprWaveBoost;
    RepHalf := Opt.AnalyzePermutations;
    AssertTrue(RepHalf.MeanSimdOccupancyPct >= 75.0);
    AssertTrue(RepHalf.PeakVgprCount < RepRaw.PeakVgprCount);
  finally
    FreeAndNil(Opt);
  end;
end;

procedure TTestToolMaterialAnalyzerVgpr.TestOccupancyTowers3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Opt: TMaterialAnalyzerVgprOptimizer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Opt := TMaterialAnalyzerVgprOptimizer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Opt.SpawnOccupancyTowersInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 48);

    Md := TMaterialAnalyzerVgprOptimizer.BuildMarkdownReport(Opt.LastReport, Opt);
    AssertTrue(Pos('SMaterialAnalyzer', Md) > 0);
  finally
    FreeAndNil(Opt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMaterialAnalyzerVgpr.TestStudioHub189And112thMcpAnalyzeMaterialVgprPermutationsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('material_analyzer_vgpr_occupancy', Entry));
  AssertEquals(469, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_analyze_material_vgpr_permutations","arguments":{"mode":"half_float_vgpr"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['meanSimdOccupancyPct'] >= 75.0);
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
  RegisterTest(TTestToolMaterialAnalyzerVgpr);

end.

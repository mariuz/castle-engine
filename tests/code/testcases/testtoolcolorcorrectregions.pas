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

{ Automated tests for @link(ToolColorCorrectRegions) (Phase 458 — UE 5.5
  `AColorCorrectRegion` & `ASC-CDL` Spatial Grading Studio, `178` UE Studios
  & `101` MCP Tools). }
unit TestToolColorCorrectRegions;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolColorCorrectRegions = class(TCastleTestCase)
  published
    procedure TestAscCdlWarmKeyPriorityOverrideAndNeutralIdentity;
    procedure TestColorRegions3dStageSceneAndMarkdownReport;
    procedure TestStudioHub178And101stMcpGradeColorCorrectRegionsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolColorCorrectRegions, ToolStudioHub, ToolMcpServer;

procedure TTestToolColorCorrectRegions.TestAscCdlWarmKeyPriorityOverrideAndNeutralIdentity;
var
  Grd: TColorCorrectRegionsGrader;
  RepWarm, RepNeut: TColorCorrectRegionsReport;
begin
  Grd := TColorCorrectRegionsGrader.Create;
  try
    Grd.LookPreset := cclpTealShadowsWarmKeyCinema;
    RepWarm := Grd.EvaluateColorRegions;
    AssertTrue(RepWarm.HeroProbeOutputRgb.X > RepWarm.HeroProbeOutputRgb.Z);
    AssertTrue(RepWarm.MeanKelvinShift > 500.0);

    Grd.LookPreset := cclpNeutralBypassD65;
    RepNeut := Grd.EvaluateColorRegions;
    AssertSameValue(0.50, RepNeut.HeroProbeOutputRgb.X, 0.005);
    AssertSameValue(0.50, RepNeut.HeroProbeOutputRgb.Y, 0.005);
    AssertSameValue(0.50, RepNeut.HeroProbeOutputRgb.Z, 0.005);
  finally
    FreeAndNil(Grd);
  end;
end;

procedure TTestToolColorCorrectRegions.TestColorRegions3dStageSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Grd: TColorCorrectRegionsGrader;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Grd := TColorCorrectRegionsGrader.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Grd.SpawnColorRegionsInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 64);

    Md := TColorCorrectRegionsGrader.BuildMarkdownReport(Grd.LastReport, Grd);
    AssertTrue(Pos('ASC-CDL', Md) > 0);
  finally
    FreeAndNil(Grd);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolColorCorrectRegions.TestStudioHub178And101stMcpGradeColorCorrectRegionsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('color_correct_regions_cdl', Entry));
  AssertEquals(458, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_grade_color_correct_regions","arguments":{"look":"warm_teal"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(4, PayloadObj.Integers['activeRegionCount']);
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
  RegisterTest(TTestToolColorCorrectRegions);

end.

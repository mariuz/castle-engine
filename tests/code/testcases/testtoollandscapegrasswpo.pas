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

{ Automated tests for @link(ToolLandscapeGrassWpo) (Phase 442 —
  `ULandscapeGrassType` Async Weightmap Sub-Tiles & Nanite `WPO` Distance
  Auto-Disable Studio, `162` UE Studios & `85` MCP Tools). }
unit TestToolLandscapeGrassWpo;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolLandscapeGrassWpo = class(TCastleTestCase)
  published
    procedure TestGrassVarietiesWpoDisableCutoffAndVsmInvalidationSavings;
    procedure TestLandscapeGrass3dSceneAndMarkdownReport;
    procedure TestStudioHub162And85thMcpEvaluateLandscapeGrassWpoTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolLandscapeGrassWpo, ToolStudioHub, ToolMcpServer;

procedure TTestToolLandscapeGrassWpo.TestGrassVarietiesWpoDisableCutoffAndVsmInvalidationSavings;
var
  Bld: TLandscapeGrassWpoBuilder;
  RepOn, RepOff: TLandscapeGrassWpoReport;
begin
  Bld := TLandscapeGrassWpoBuilder.Create;
  try
    Bld.WpoDistanceCutoffEnabled := True;
    Bld.WpoDisableRadiusM := 32.0;
    RepOn := Bld.EvaluateGrassSubTiles;
    AssertEquals(64, RepOn.TotalSubTiles64);
    AssertTrue(RepOn.TotalGrassInstances > 10000);
    AssertTrue(RepOn.VsmPageInvalidationsSavedPct > 60.0);

    Bld.WpoDistanceCutoffEnabled := False;
    RepOff := Bld.EvaluateGrassSubTiles;
    AssertEquals(0, RepOff.StaticWpoDisabledTileCount);
    AssertSameValue(0.0, RepOff.VsmPageInvalidationsSavedPct, 0.01);
  finally
    FreeAndNil(Bld);
  end;
end;

procedure TTestToolLandscapeGrassWpo.TestLandscapeGrass3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Bld: TLandscapeGrassWpoBuilder;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Bld := TLandscapeGrassWpoBuilder.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Bld.SpawnLandscapeGrassInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 400);

    Md := TLandscapeGrassWpoBuilder.BuildMarkdownReport(Bld.LastReport, Bld);
    AssertTrue(Pos('WorldPositionOffsetDisableDistance', Md) > 0);
  finally
    FreeAndNil(Bld);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolLandscapeGrassWpo.TestStudioHub162And85thMcpEvaluateLandscapeGrassWpoTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('landscape_grass_nanite_wpo', Entry));
  AssertEquals(442, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_landscape_grass_wpo","arguments":{"preset":"savanna","wpoDisableRadiusM":28.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Integers['totalGrassInstances'] > 10000);
        AssertTrue(PayloadObj.Floats['vsmPageInvalidationsSavedPct'] > 60.0);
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
  RegisterTest(TTestToolLandscapeGrassWpo);

end.

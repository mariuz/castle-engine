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

{ Automated tests for @link(ToolChaosClothPanel) (Phase 422 — Chaos Cloth 2D
  Sewing Pattern Tailor, Seam Stitches & 3D Garment Draping Studio,
  `142` UE Studios & `65` MCP Tools). }
unit TestToolChaosClothPanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosClothPanel = class(TCastleTestCase)
  published
    procedure TestSixPatternPanelsTenSeamStitchesAndFabricCompliance;
    procedure TestDraped3dMannequinSceneAndReport;
    procedure TestStudioHub142And65thMcpTailorChaosClothPanelsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosClothPanel, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosClothPanel.TestSixPatternPanelsTenSeamStitchesAndFabricCompliance;
var
  Tailor: TChaosClothPanelTailor;
  RepSilk, RepKevlar: TChaosClothTailorReport;
begin
  Tailor := TChaosClothPanelTailor.Create;
  try
    Tailor.FabricPreset := cfpSilkFlowingTunic;
    RepSilk := Tailor.TailorAndDrapeGarment;
    AssertEquals(6, RepSilk.PatternPanelCount);
    AssertEquals(10, RepSilk.SeamStitchCount);
    AssertEquals(0, RepSilk.CapsulePenetrationCount);
    AssertTrue(RepSilk.MaxSeamResidualMm < 0.25);

    Tailor.FabricPreset := cfpTacticalBallisticVest;
    RepKevlar := Tailor.TailorAndDrapeGarment;
    AssertTrue(RepKevlar.WarpStretchStiffness > RepSilk.WarpStretchStiffness * 3.0);
    AssertTrue(RepSilk.DrapedHemDropMeters > RepKevlar.DrapedHemDropMeters * 3.0);
  finally
    FreeAndNil(Tailor);
  end;
end;

procedure TTestToolChaosClothPanel.TestDraped3dMannequinSceneAndReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Tailor: TChaosClothPanelTailor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Tailor := TChaosClothPanelTailor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Tailor.SpawnDrapedMannequinInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 350);

    Md := TChaosClothPanelTailor.BuildMarkdownReport(Tailor.LastReport, Tailor);
    AssertTrue(Pos('UChaosClothAsset', Md) > 0);
  finally
    FreeAndNil(Tailor);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosClothPanel.TestStudioHub142And65thMcpTailorChaosClothPanelsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_cloth_panel_dataflow', Entry));
  AssertEquals(422, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_tailor_chaos_cloth_panels","arguments":{"fabricPreset":"wool","windMps":6.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(6, PayloadObj.Integers['patternPanelCount']);
        AssertEquals(10, PayloadObj.Integers['seamStitchCount']);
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
  RegisterTest(TTestToolChaosClothPanel);

end.

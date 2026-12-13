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

{ Automated tests for @link(ToolLumenCardAtlas) (Phase 449 — `Lumen` OBB Mesh
  Card Generator, `Surface Cache` Atlas & Pink Missing-Card Coverage Studio,
  `169` UE Studios & `92` MCP Tools). }
unit TestToolLumenCardAtlas;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolLumenCardAtlas = class(TCastleTestCase)
  published
    procedure TestModularCleanVsMergedKitbashPinkMissingCards;
    procedure TestLumenCard3dBoxesSceneAndMarkdownReport;
    procedure TestStudioHub169And92ndMcpInspectLumenSurfaceCardsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolLumenCardAtlas, ToolStudioHub, ToolMcpServer;

procedure TTestToolLumenCardAtlas.TestModularCleanVsMergedKitbashPinkMissingCards;
var
  Insp: TLumenCardAtlasInspector;
  RepClean, RepPink, Rep12: TLumenCardAtlasReport;
begin
  Insp := TLumenCardAtlasInspector.Create;
  try
    Insp.ActivePreset := lmkpModularSeparatedWallsClean;
    RepClean := Insp.InspectLumenSurfaceCards;
    AssertEquals(0, RepClean.PinkKitbashWarningCount);
    AssertTrue(RepClean.CoveredSurfaceAreaPct > 95.0);

    Insp.ActivePreset := lmkpKitbashMergedInteriorPinkGaps;
    RepPink := Insp.InspectLumenSurfaceCards;
    AssertTrue(RepPink.PinkUncoveredAreaPct > 25.0);
    AssertTrue(RepPink.PinkKitbashWarningCount >= 4);

    Insp.ActivePreset := lmkpTwelveCardHighDetailHero;
    Insp.MaxLumenMeshCards := 12;
    Rep12 := Insp.InspectLumenSurfaceCards;
    AssertEquals(12, Rep12.GeneratedCardCount);
  finally
    FreeAndNil(Insp);
  end;
end;

procedure TTestToolLumenCardAtlas.TestLumenCard3dBoxesSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Insp: TLumenCardAtlasInspector;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Insp := TLumenCardAtlasInspector.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Insp.SpawnLumenCardBoxesInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 56);

    Md := TLumenCardAtlasInspector.BuildMarkdownReport(Insp.LastReport, Insp);
    AssertTrue(Pos('FLumenCardBuildData', Md) > 0);
  finally
    FreeAndNil(Insp);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolLumenCardAtlas.TestStudioHub169And92ndMcpInspectLumenSurfaceCardsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('lumen_card_capture_radiosity_inspector', Entry));
  AssertEquals(449, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_inspect_lumen_surface_cards","arguments":{"preset":"hero_12","maxCards":12}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(12, PayloadObj.Integers['generatedCardCount']);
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
  RegisterTest(TTestToolLumenCardAtlas);

end.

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

{ Automated tests for @link(ToolUsdStageLayer) (Phase 431 — OpenUSD `USD Stage`
  `LIVRPS` Sublayer Composer, `VariantSets` & Payload Gate Studio, `151` UE
  Studios & `74` MCP Tools). }
unit TestToolUsdStageLayer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolUsdStageLayer = class(TCastleTestCase)
  published
    procedure TestLivrpsSublayerMutingVariantSetsAndPayloadMemoryGate;
    procedure TestUsdStage3dSceneAndMarkdownReport;
    procedure TestStudioHub151And74thMcpComposeUsdStageTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolUsdStageLayer, ToolStudioHub, ToolMcpServer;

procedure TTestToolUsdStageLayer.TestLivrpsSublayerMutingVariantSetsAndPayloadMemoryGate;
var
  Comp: TUsdStageLayerComposer;
  RepLoaded, RepDeferred: TUsdStageComposeReport;
begin
  Comp := TUsdStageLayerComposer.Create;
  try
    Comp.LoadPayloads := True;
    Comp.MuteShotLightingLayer := False;
    RepLoaded := Comp.ComposeUsdStage;
    AssertEquals(4, RepLoaded.SublayerCount);
    AssertEquals(4, RepLoaded.ActiveSublayerCount);
    AssertEquals(2, RepLoaded.LoadedPayloadPrimCount);
    AssertEquals(0, RepLoaded.UnloadedPayloadPrimCount);
    AssertEquals('Shot010_LightingLookOverride.usda', Comp.GetPrim(4).WinningLayerUsda);

    Comp.LoadPayloads := False;
    Comp.MuteShotLightingLayer := True;
    RepDeferred := Comp.ComposeUsdStage;
    AssertEquals(3, RepDeferred.ActiveSublayerCount);
    AssertEquals(0, RepDeferred.LoadedPayloadPrimCount);
    AssertEquals(2, RepDeferred.UnloadedPayloadPrimCount);
    AssertTrue(RepDeferred.PayloadSavingsPercent > 75.0);
    AssertEquals('BaseAsset_FoundationStage.usda', Comp.GetPrim(4).WinningLayerUsda);
  finally
    FreeAndNil(Comp);
  end;
end;

procedure TTestToolUsdStageLayer.TestUsdStage3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Comp: TUsdStageLayerComposer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Comp := TUsdStageLayerComposer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Comp.SpawnUsdStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 80);

    Md := TUsdStageLayerComposer.BuildMarkdownReport(Comp.LastReport, Comp);
    AssertTrue(Pos('LIVRPS', Md) > 0);
  finally
    FreeAndNil(Comp);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolUsdStageLayer.TestStudioHub151And74thMcpComposeUsdStageTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('usd_stage_layer_composer', Entry));
  AssertEquals(431, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_compose_usd_stage","arguments":{"variant":"sandstorm","loadPayloads":false}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(2, PayloadObj.Integers['unloadedPayloadPrimCount']);
        AssertTrue(PayloadObj.Floats['payloadSavingsPercent'] > 75.0);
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
  RegisterTest(TTestToolUsdStageLayer);

end.

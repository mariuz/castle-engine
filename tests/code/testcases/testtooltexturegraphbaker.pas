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

{ Automated tests for @link(ToolTextureGraphBaker) (Phase 463 — UE 5.5
  `Texture Graph` Procedural Synthesis & `ORM` Packer Studio, 183 UE Studios). }
unit TestToolTextureGraphBaker;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolTextureGraphBaker = class(TCastleTestCase)
  published
    procedure TestZeroBorderSeamAnd4KFiligreeMetallicOrmPacking;
    procedure TestTiledSwatches3dSceneAndMarkdownReport;
    procedure TestStudioHub183And106thMcpExecuteTextureGraphPipelineTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolTextureGraphBaker, ToolStudioHub, ToolMcpServer;

procedure TTestToolTextureGraphBaker.TestZeroBorderSeamAnd4KFiligreeMetallicOrmPacking;
var
  Bkr: TTextureGraphProceduralBaker;
  RepBasalt, RepGold, RepHull: TTextureGraphBakeReport;
begin
  Bkr := TTextureGraphProceduralBaker.Create;
  try
    Bkr.Preset := tgpWeatheredBasaltTiles;
    RepBasalt := Bkr.ExecuteTextureGraph;
    AssertEquals(2048, RepBasalt.OutputResolutionPx);
    AssertSameValue(0.0, RepBasalt.BorderSeamError, 0.001);

    Bkr.Preset := tgpGildedTempleFiligree;
    RepGold := Bkr.ExecuteTextureGraph;
    AssertEquals(4096, RepGold.OutputResolutionPx);
    AssertTrue(RepGold.MeanMetallic > 0.80);

    Bkr.Preset := tgpCorrodedBulkheadPlate;
    RepHull := Bkr.ExecuteTextureGraph;
    AssertTrue(RepHull.TotalGpuSynthMs > 0.5);
  finally
    FreeAndNil(Bkr);
  end;
end;

procedure TTestToolTextureGraphBaker.TestTiledSwatches3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Bkr: TTextureGraphProceduralBaker;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Bkr := TTextureGraphProceduralBaker.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Bkr.SpawnTiledSwatchesInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 128);

    Md := TTextureGraphProceduralBaker.BuildMarkdownReport(Bkr.LastReport, Bkr);
    AssertTrue(Pos('UTextureGraph', Md) > 0);
  finally
    FreeAndNil(Bkr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolTextureGraphBaker.TestStudioHub183And106thMcpExecuteTextureGraphPipelineTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('texture_graph_procedural_baker', Entry));
  AssertEquals(463, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_execute_texture_graph_pipeline","arguments":{"preset":"gilded_4k"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(4096, PayloadObj.Integers['outputResolutionPx']);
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
  RegisterTest(TTestToolTextureGraphBaker);

end.

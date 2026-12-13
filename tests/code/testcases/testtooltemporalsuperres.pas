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

{ Automated tests for @link(ToolTemporalSuperRes) (Phase 481 — UE 5.5
  `Temporal Super Resolution` `TSR` `1080p -> 4K` Upscaler Studio, 201 Studios). }
unit TestToolTemporalSuperRes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolTemporalSuperRes = class(TCastleTestCase)
  published
    procedure TestTsr200PctHistory41dBPsnrAndSubPixelAntiGhosting;
    procedure TestTsrTestBench3dSceneAndMarkdownReport;
    procedure TestStudioHub201And124thMcpUpscaleTsrHistoryTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolTemporalSuperRes, ToolStudioHub, ToolMcpServer;

procedure TTestToolTemporalSuperRes.TestTsr200PctHistory41dBPsnrAndSubPixelAntiGhosting;
var
  Up: TTemporalSuperResUpscaler;
  Rep50, Rep67, RepTaau: TTemporalSuperResReport;
begin
  Up := TTemporalSuperResUpscaler.Create;
  try
    Up.Preset := tqpNative4kFrom1080pPerformance;
    Rep50 := Up.EvaluateTsrUpscale;
    AssertEquals(200, Rep50.HistoryScreenPercentage);
    AssertTrue(Rep50.PsnrVsNative4kDb > 40.0);
    AssertTrue(Rep50.DisocclusionGhostTrailPx < 0.25);

    Up.Preset := tqpCinematic4kFrom1440pQuality;
    Rep67 := Up.EvaluateTsrUpscale;
    AssertTrue(Rep67.PsnrVsNative4kDb > Rep50.PsnrVsNative4kDb);

    Up.Preset := tqpLegacyTaaUpscalesGhosting;
    RepTaau := Up.EvaluateTsrUpscale;
    AssertTrue(RepTaau.DisocclusionGhostTrailPx > 10.0);
  finally
    FreeAndNil(Up);
  end;
end;

procedure TTestToolTemporalSuperRes.TestTsrTestBench3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Up: TTemporalSuperResUpscaler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Up := TTemporalSuperResUpscaler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Up.SpawnTsrTestBenchInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TTemporalSuperResUpscaler.BuildMarkdownReport(Up.LastReport, Up);
    AssertTrue(Pos('ITemporalUpscaler', Md) > 0);
  finally
    FreeAndNil(Up);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolTemporalSuperRes.TestStudioHub201And124thMcpUpscaleTsrHistoryTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('temporal_super_resolution_tsr', Entry));
  AssertEquals(481, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_upscale_tsr_history","arguments":{"preset":"tsr_50_4k"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['psnrVsNative4kDb'] > 40.0);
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
  RegisterTest(TTestToolTemporalSuperRes);

end.

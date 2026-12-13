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

{ Automated tests for @link(ToolZenDdcIoStore) (Phase 418 — Zen Server,
  Derived Data Cache `DDC` & `.utoc`/`.ucas` IoStore Chunk Profiler,
  `138` UE Studios & `61` MCP Tools). }
unit TestToolZenDdcIoStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolZenDdcIoStore = class(TCastleTestCase)
  published
    procedure TestColdVsWarmZenDdcHitRatesAndUtocUcasChunkDeduplication;
    procedure TestZenStorageRack3dSceneAndReport;
    procedure TestStudioHub138And61stMcpProfileZenDdcIoStoreTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolZenDdcIoStore, ToolStudioHub, ToolMcpServer;

procedure TTestToolZenDdcIoStore.TestColdVsWarmZenDdcHitRatesAndUtocUcasChunkDeduplication;
var
  Prof: TZenDdcIoStoreProfiler;
  RepCold, RepWarmDedup, RepWarmNoDedup: TZenDdcIoStoreReport;
begin
  Prof := TZenDdcIoStoreProfiler.Create;
  try
    Prof.CacheMode := ddcmColdFirstCook;
    Prof.EnableBlockDeduplication := True;
    RepCold := Prof.ProfileZenDdcAndIoStore;

    Prof.CacheMode := ddcmWarmZenLocalCache;
    RepWarmDedup := Prof.ProfileZenDdcAndIoStore;
    AssertTrue(RepWarmDedup.OverallDdcHitRatePercent > 90.0);
    AssertTrue(RepWarmDedup.OverallDdcHitRatePercent > RepCold.OverallDdcHitRatePercent);
    AssertTrue(RepWarmDedup.SpeedupFactorX > 10.0);
    AssertTrue(RepWarmDedup.DeduplicatedDuplicateChunks >= 4);
    AssertTrue(RepWarmDedup.UniqueUcasChunkCount < RepWarmDedup.TotalRequestedAssetCount);

    Prof.EnableBlockDeduplication := False;
    RepWarmNoDedup := Prof.ProfileZenDdcAndIoStore;
    AssertEquals(0, RepWarmNoDedup.DeduplicatedDuplicateChunks);
    AssertTrue(RepWarmDedup.PackedUcasContainerMb < RepWarmNoDedup.PackedUcasContainerMb);
  finally
    FreeAndNil(Prof);
  end;
end;

procedure TTestToolZenDdcIoStore.TestZenStorageRack3dSceneAndReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Prof: TZenDdcIoStoreProfiler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Prof := TZenDdcIoStoreProfiler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Prof.SpawnZenStorageRackInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 80);

    Md := TZenDdcIoStoreProfiler.BuildMarkdownReport(Prof.LastReport, Prof);
    AssertTrue(Pos('.ucas', Md) > 0);
  finally
    FreeAndNil(Prof);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolZenDdcIoStore.TestStudioHub138And61stMcpProfileZenDdcIoStoreTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('zen_ddc_iostore', Entry));
  AssertEquals(418, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_profile_zen_ddc_iostore","arguments":{"cacheMode":"warm","deduplicateChunks":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['overallDdcHitRatePercent'] > 90.0);
        AssertTrue(PayloadObj.Integers['deduplicatedDuplicateChunks'] >= 4);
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
  RegisterTest(TTestToolZenDdcIoStore);

end.

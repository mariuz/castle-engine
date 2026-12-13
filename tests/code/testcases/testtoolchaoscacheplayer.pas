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

{ Automated tests for @link(ToolChaosCachePlayer) (Phase 452 — UE 5.5
  `AChaosCacheManager` & `UChaosCacheCollection` Deterministic Playback Studio,
  `172` UE Studios & `95` MCP Tools). }
unit TestToolChaosCachePlayer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosCachePlayer = class(TCastleTestCase)
  published
    procedure TestScrubPlayheadBreakReleaseAndKinematicCpuSavings;
    procedure TestCachedDestruction3dSceneAndMarkdownReport;
    procedure TestStudioHub172And95thMcpScrubChaosCacheCollectionTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosCachePlayer, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosCachePlayer.TestScrubPlayheadBreakReleaseAndKinematicCpuSavings;
var
  Plr: TChaosCacheCollectionPlayer;
  RepMid, RepRev, RepEnd: TChaosCachePlayerReport;
begin
  Plr := TChaosCacheCollectionPlayer.Create;
  try
    Plr.ModePreset := ccmpPlayMidCollapse1400ms;
    RepMid := Plr.ScrubChaosCache;
    AssertEquals(16, RepMid.BrokenReleasedCount);
    AssertEquals(2, RepMid.TriggeredBreakEvents);
    AssertTrue(RepMid.PhysicsCpuSavedPct > 95.0);

    Plr.ModePreset := ccmpReverseRewind0650ms;
    RepRev := Plr.ScrubChaosCache;
    AssertTrue(RepRev.BrokenReleasedCount < RepMid.BrokenReleasedCount);

    Plr.ModePreset := ccmpLiveRecordSettled3600ms;
    RepEnd := Plr.ScrubChaosCache;
    AssertEquals(3, RepEnd.TriggeredBreakEvents);
  finally
    FreeAndNil(Plr);
  end;
end;

procedure TTestToolChaosCachePlayer.TestCachedDestruction3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Plr: TChaosCacheCollectionPlayer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Plr := TChaosCacheCollectionPlayer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Plr.SpawnCachedDestructionInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TChaosCacheCollectionPlayer.BuildMarkdownReport(Plr.LastReport, Plr);
    AssertTrue(Pos('AChaosCacheManager', Md) > 0);
  finally
    FreeAndNil(Plr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosCachePlayer.TestStudioHub172And95thMcpScrubChaosCacheCollectionTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_destruction_cache_player', Entry));
  AssertEquals(452, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_scrub_chaos_cache_collection","arguments":{"mode":"play_mid"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['physicsCpuSavedPct'] > 95.0);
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
  RegisterTest(TTestToolChaosCachePlayer);

end.

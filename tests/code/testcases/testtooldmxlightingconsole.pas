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

{ Automated tests for @link(ToolDmxLightingConsole) (Phase 427 — `DMX` (`sACN`
  / `Art-Net`) Universe Patcher, Pixel Mapper & Stage Truss Studio, `147` UE
  Studios & `70` MCP Tools). }
unit TestToolDmxLightingConsole;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolDmxLightingConsole = class(TCastleTestCase)
  published
    procedure Test512ChannelUniverseZeroConflicts16BitPanAndPixelMapping;
    procedure TestStageTruss3dSceneAndMarkdownReport;
    procedure TestStudioHub147And70thMcpPatchDmxSacnFixturesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolDmxLightingConsole, ToolStudioHub, ToolMcpServer;

procedure TTestToolDmxLightingConsole.Test512ChannelUniverseZeroConflicts16BitPanAndPixelMapping;
var
  Patch: TDmxLightingConsolePatcher;
  Rep: TDmxUniversePatchReport;
begin
  Patch := TDmxLightingConsolePatcher.Create;
  try
    Rep := Patch.EvaluateDmxUniverse;
    AssertEquals(512, Rep.OccupiedDmxChannels);
    AssertEquals(0, Rep.AddressConflictCount);
    AssertEquals(8, Rep.PatchedFixtureCount);
    AssertEquals(128, Rep.PixelMappedCellCount);
    AssertTrue(Patch.GetDmxChannelByte(5) > 200); // Fixture 1 Dimmer byte
  finally
    FreeAndNil(Patch);
  end;
end;

procedure TTestToolDmxLightingConsole.TestStageTruss3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Patch: TDmxLightingConsolePatcher;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Patch := TDmxLightingConsolePatcher.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Patch.SpawnDmxStageTrussInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 300);

    Md := TDmxLightingConsolePatcher.BuildMarkdownReport(Patch.LastReport, Patch);
    AssertTrue(Pos('UDMXLibrary', Md) > 0);
  finally
    FreeAndNil(Patch);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolDmxLightingConsole.TestStudioHub147And70thMcpPatchDmxSacnFixturesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('dmx_lighting_console', Entry));
  AssertEquals(427, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_patch_dmx_sacn_fixtures","arguments":{"cue":"gold_cross","masterDimmer":0.95}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(512, PayloadObj.Integers['occupiedDmxChannels']);
        AssertEquals(0, PayloadObj.Integers['addressConflictCount']);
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
  RegisterTest(TTestToolDmxLightingConsole);

end.

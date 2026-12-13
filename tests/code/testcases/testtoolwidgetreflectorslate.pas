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

{ Automated tests for @link(ToolWidgetReflectorSlate) (Phase 439 — `Widget
  Reflector` Hit-Test Picker, `SInvalidationPanel` Cache & `Slate Insights`
  Paint Profiler Studio, `159` UE Studios & `82` MCP Tools). }
unit TestToolWidgetReflectorSlate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolWidgetReflectorSlate = class(TCastleTestCase)
  published
    procedure TestHitTestPassThroughAndInvalidationCacheSavings;
    procedure TestExplodedHud3dSceneAndMarkdownReport;
    procedure TestStudioHub159And82ndMcpProfileSlateWidgetReflectorTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolWidgetReflectorSlate, ToolStudioHub, ToolMcpServer;

procedure TTestToolWidgetReflectorSlate.TestHitTestPassThroughAndInvalidationCacheSavings;
var
  Prof: TWidgetReflectorSlateProfiler;
  RepCached, RepUncached: TSlateReflectorReport;
begin
  Prof := TWidgetReflectorSlateProfiler.Create;
  try
    Prof.InvalidationCacheEnabled := True;
    Prof.CursorNormUV := Vector2(0.82, 0.84);
    RepCached := Prof.ProfileSlateHierarchy;
    AssertEquals('Volatile_AmmoAndHeatReadout', RepCached.HitPickedWidgetName);
    AssertTrue(RepCached.PaintSavingsPercent > 80.0);

    { Center crosshair + full-screen vignette are HitTestInvisible -> pass-through! }
    Prof.CursorNormUV := Vector2(0.50, 0.50);
    RepCached := Prof.ProfileSlateHierarchy;
    AssertTrue(Pos('Pass-Through', RepCached.HitPickedWidgetName) > 0);

    Prof.InvalidationCacheEnabled := False;
    RepUncached := Prof.ProfileSlateHierarchy;
    AssertEquals(0, RepUncached.CachedStaticWidgetCount);
    AssertTrue(RepUncached.SlatePrepassAndPaintMs > RepCached.SlatePrepassAndPaintMs * 3.0);
  finally
    FreeAndNil(Prof);
  end;
end;

procedure TTestToolWidgetReflectorSlate.TestExplodedHud3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Prof: TWidgetReflectorSlateProfiler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Prof := TWidgetReflectorSlateProfiler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Prof.SpawnHud3dExplodedLayersInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 48);

    Md := TWidgetReflectorSlateProfiler.BuildMarkdownReport(Prof.LastReport, Prof);
    AssertTrue(Pos('SInvalidationPanel', Md) > 0);
  finally
    FreeAndNil(Prof);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolWidgetReflectorSlate.TestStudioHub159And82ndMcpProfileSlateWidgetReflectorTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('widget_reflector_slate_insights', Entry));
  AssertEquals(439, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_profile_slate_widget_reflector","arguments":{"invalidationCache":true,"dpi":"4k"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['paintSavingsPercent'] > 80.0);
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
  RegisterTest(TTestToolWidgetReflectorSlate);

end.

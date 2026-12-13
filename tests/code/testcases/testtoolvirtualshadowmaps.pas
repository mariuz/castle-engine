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

{ Automated tests for @link(ToolVirtualShadowMaps) (Phase 412 — Virtual Shadow
  Maps Clipmap & `16K` Page Cache Visualizer, `132` UE Studios & `55` MCP Tools). }
unit TestToolVirtualShadowMaps;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolVirtualShadowMaps = class(TCastleTestCase)
  published
    procedure Test16KClipmapResolutionsStaticCacheReuseAndMovableInvalidation;
    procedure TestToroidalCameraScrollSmrtPenumbraAndCourtyardScene;
    procedure TestStudioHub132And55thMcpEvaluateVirtualShadowMapsTool;
  end;

implementation

uses
  CastleVectors, CastleViewport, CastleScene,
  ToolVirtualShadowMaps, ToolStudioHub, ToolMcpServer;

procedure TTestToolVirtualShadowMaps.Test16KClipmapResolutionsStaticCacheReuseAndMovableInvalidation;
var
  Vsm: TVirtualShadowMapManager;
  RepCold, RepStatic, RepMovable: TVsmTelemetryReport;
begin
  Vsm := TVirtualShadowMapManager.Create;
  try
    { Frame 1 (Cold): All marked pages are newly allocated }
    RepCold := Vsm.StepVsmFrame(Vector3(0, 2, 0), False);
    AssertEquals(16384, RepCold.VirtualResolutionTexels);
    AssertEquals(6, Length(RepCold.Clipmaps));
    AssertTrue(RepCold.Clipmaps[0].TexelSizeMillimeters < 1.05);
    AssertSameValue(RepCold.Clipmaps[0].TexelSizeMillimeters * 2.0,
      RepCold.Clipmaps[1].TexelSizeMillimeters, 1e-3);
    AssertEquals(0, RepCold.CachedCleanPages);
    AssertTrue(RepCold.NewlyAllocatedPages > 0);
    AssertTrue(RepCold.VramSavingsPercent > 97.0);

    { Frame 2 (Static camera, no movable updates): 100% static page cache hit rate! }
    RepStatic := Vsm.StepVsmFrame(Vector3(0, 2, 0), False);
    AssertEquals(0, RepStatic.InvalidatedDynamicPages);
    AssertSameValue(100.0, RepStatic.CacheHitRatePercent, 1e-3);

    { Frame 3 (Movable knight & WPO tree update): selective dynamic invalidation while keeping >= 75% cached! }
    RepMovable := Vsm.StepVsmFrame(Vector3(0, 2, 0), True);
    AssertTrue(RepMovable.InvalidatedDynamicPages > 0);
    AssertTrue(RepMovable.CachedCleanPages > RepMovable.InvalidatedDynamicPages);
    AssertTrue(RepMovable.CacheHitRatePercent > 75.0);
  finally
    FreeAndNil(Vsm);
  end;
end;

procedure TTestToolVirtualShadowMaps.TestToroidalCameraScrollSmrtPenumbraAndCourtyardScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Vsm: TVirtualShadowMapManager;
  RepScroll: TVsmTelemetryReport;
  PenNear, PenFar: Single;
  Scene: TCastleScene;
  Md: String;
begin
  { Contact-hardening SMRT penumbra grows monotonically with blocker-to-receiver distance }
  PenNear := TVirtualShadowMapManager.ComputeSmrtPenumbraMillimeters(5.0, 4.8, 0.53);
  PenFar := TVirtualShadowMapManager.ComputeSmrtPenumbraMillimeters(5.0, 1.5, 0.53);
  AssertTrue(PenFar > PenNear * 5.0);

  OwnerComp := TComponent.Create(nil);
  Vsm := TVirtualShadowMapManager.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Vsm.StepVsmFrame(Vector3(0, 2, 0), False);
    RepScroll := Vsm.StepVsmFrame(Vector3(1.2, 2, 0.8), False);
    AssertTrue(RepScroll.NewlyAllocatedPages > 0);
    AssertTrue(RepScroll.CachedCleanPages > RepScroll.NewlyAllocatedPages);

    Scene := Vsm.SpawnVsmCourtyardShowcaseInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    Md := TVirtualShadowMapManager.BuildMarkdownReport(RepScroll);
    AssertTrue(Pos('FVirtualShadowMapArray', Md) > 0);
  finally
    FreeAndNil(Vsm);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolVirtualShadowMaps.TestStudioHub132And55thMcpEvaluateVirtualShadowMapsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('virtual_shadow_maps', Entry));
  AssertEquals(412, Entry.PhaseNumber);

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
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;
    AssertTrue(Pos('cge_evaluate_virtual_shadow_maps', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_virtual_shadow_maps","arguments":{"advanceMovable":true,"sunAngleDeg":0.53}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertEquals(16384, PayloadObj.Integers['virtualResolutionTexels']);
        AssertTrue(PayloadObj.Integers['cachedCleanPages'] > 0);
        AssertTrue(PayloadObj.Integers['invalidatedDynamicPages'] > 0);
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
  RegisterTest(TTestToolVirtualShadowMaps);
end.

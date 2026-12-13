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

{ Automated tests for @link(ToolPsoPrecacheBundling) (Phase 454 — UE 5.5
  Automated `PSO Precaching` & `.upipelinecache` Hitch Eliminator Studio,
  `174` UE Studios & `97` MCP Tools). }
unit TestToolPsoPrecacheBundling;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPsoPrecacheBundling = class(TCastleTestCase)
  published
    procedure TestZeroHitchHybridBundleVsProxyFallbackAndColdStutter;
    procedure TestPsoFrameTimeline3dSceneAndMarkdownReport;
    procedure TestStudioHub174And97thMcpAuditPsoPrecacheHitchesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPsoPrecacheBundling, ToolStudioHub, ToolMcpServer;

procedure TTestToolPsoPrecacheBundling.TestZeroHitchHybridBundleVsProxyFallbackAndColdStutter;
var
  Aud: TPsoPrecacheBundleAuditor;
  RepHyb, RepProxy, RepCold: TPsoPrecacheBundleReport;
begin
  Aud := TPsoPrecacheBundleAuditor.Create;
  try
    Aud.Strategy := ppsHybridBundledPlusAsyncPrecache;
    RepHyb := Aud.AuditPsoPrecaching;
    AssertEquals(0, RepHyb.ColdDriverMissCount);
    AssertSameValue(100.0, RepHyb.PrecacheCoveragePct, 0.01);
    AssertSameValue(0.0, RepHyb.WorstFrameHitchMs, 0.01);

    Aud.Strategy := ppsRuntimeAsyncProxyFallbackOnly;
    RepProxy := Aud.AuditPsoPrecaching;
    AssertEquals(0, RepProxy.ColdDriverMissCount);
    AssertTrue(RepProxy.ProxyMaterialFallbackDraws >= 1);

    Aud.Strategy := ppsDisabledColdFirstDrawStalls;
    RepCold := Aud.AuditPsoPrecaching;
    AssertTrue(RepCold.ColdDriverMissCount >= 10);
    AssertTrue(RepCold.WorstFrameHitchMs > 40.0);
  finally
    FreeAndNil(Aud);
  end;
end;

procedure TTestToolPsoPrecacheBundling.TestPsoFrameTimeline3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Aud: TPsoPrecacheBundleAuditor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Aud := TPsoPrecacheBundleAuditor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Aud.SpawnPsoFrameTimelineInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 72);

    Md := TPsoPrecacheBundleAuditor.BuildMarkdownReport(Aud.LastReport, Aud);
    AssertTrue(Pos('upipelinecache', Md) > 0);
  finally
    FreeAndNil(Aud);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPsoPrecacheBundling.TestStudioHub174And97thMcpAuditPsoPrecacheHitchesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pso_precache_shader_bundling', Entry));
  AssertEquals(454, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_audit_pso_precache_hitches","arguments":{"strategy":"hybrid"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['coldDriverMissCount']);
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
  RegisterTest(TTestToolPsoPrecacheBundling);

end.

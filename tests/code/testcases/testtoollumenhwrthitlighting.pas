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

{ Automated tests for @link(ToolLumenHwrtHitLighting) (Phase 483 — UE 5.5
  `Lumen` Hardware Ray Tracing `Hit Lighting` Studio, 203 UE Studios). }
unit TestToolLumenHwrtHitLighting;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolLumenHwrtHitLighting = class(TCastleTestCase)
  published
    procedure TestHitLightingSkinnedMirrorAccuracyVsSoftwareSdfFallback;
    procedure TestMirrorCornell3dSceneAndMarkdownReport;
    procedure TestStudioHub203And126thMcpTraceLumenHwrtHitLightingTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolLumenHwrtHitLighting, ToolStudioHub, ToolMcpServer;

procedure TTestToolLumenHwrtHitLighting.TestHitLightingSkinnedMirrorAccuracyVsSoftwareSdfFallback;
var
  Tr: TLumenHwrtHitLightingTracer;
  RepHyb, RepFull, RepSdf: TLumenHwrtHitLightingReport;
begin
  Tr := TLumenHwrtHitLightingTracer.Create;
  try
    Tr.Mode := lhmHitLightingReflectionsCacheGi;
    RepHyb := Tr.EvaluateLumenHwrt;
    AssertTrue(RepHyb.SkinnedDynamicReflectionOk);
    AssertTrue(RepHyb.MirrorReflectionRmseDb < -40.0);

    Tr.Mode := lhmFullHitLightingGiAndReflections;
    RepFull := Tr.EvaluateLumenHwrt;
    AssertTrue(RepFull.MirrorReflectionRmseDb < RepHyb.MirrorReflectionRmseDb);
    AssertTrue(RepHyb.TotalLumenHwrtGpuMs < RepFull.TotalLumenHwrtGpuMs * 0.55);

    Tr.Mode := lhmSoftwareSdfSurfaceCacheFallback;
    RepSdf := Tr.EvaluateLumenHwrt;
    AssertFalse(RepSdf.SkinnedDynamicReflectionOk);
  finally
    FreeAndNil(Tr);
  end;
end;

procedure TTestToolLumenHwrtHitLighting.TestMirrorCornell3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Tr: TLumenHwrtHitLightingTracer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Tr := TLumenHwrtHitLightingTracer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Tr.SpawnMirrorCornellStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 80);

    Md := TLumenHwrtHitLightingTracer.BuildMarkdownReport(Tr.LastReport, Tr);
    AssertTrue(Pos('FLumenHardwareRayTracing', Md) > 0);
  finally
    FreeAndNil(Tr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolLumenHwrtHitLighting.TestStudioHub203And126thMcpTraceLumenHwrtHitLightingTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('lumen_hardware_rt_hit_lighting', Entry));
  AssertEquals(483, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_trace_lumen_hwrt_hitlighting","arguments":{"mode":"hybrid_hitlighting"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['skinnedDynamicReflectionOk']);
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
  RegisterTest(TTestToolLumenHwrtHitLighting);

end.

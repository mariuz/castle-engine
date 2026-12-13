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

{ Automated tests for @link(ToolPixelInspectorRdg) (Phase 467 — UE 5.5
  `Pixel Inspector` & `Render Resource Viewer` `RDG` Studio, 187 UE Studios). }
unit TestToolPixelInspectorRdg;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPixelInspectorRdg = class(TCastleTestCase)
  published
    procedure TestShadingModelGbufferDecodeAndTransientRdgHeapAliasing;
    procedure TestGbufferProbes3dSceneAndMarkdownReport;
    procedure TestStudioHub187And110thMcpInspectGbufferRdgResourcesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPixelInspectorRdg, ToolStudioHub, ToolMcpServer;

procedure TTestToolPixelInspectorRdg.TestShadingModelGbufferDecodeAndTransientRdgHeapAliasing;
var
  Ins: TPixelInspectorGbufferRdg;
  RepSteel, RepSss, RepCoat: TPixelInspectorRdgReport;
begin
  Ins := TPixelInspectorGbufferRdg.Create;
  try
    Ins.Probe := pipDefaultLitBrushedMetal;
    RepSteel := Ins.InspectPixelAndRdg;
    AssertTrue(RepSteel.RdgAliasingSavedPct > 60.0);
    AssertTrue(RepSteel.PhysicalTransientHeapMB < RepSteel.LogicalRdgTotalMB);

    Ins.Probe := pipSubsurfaceJadeSkin;
    RepSss := Ins.InspectPixelAndRdg;
    AssertTrue(Pos('SubsurfaceProfile', RepSss.ShadingModelName) > 0);

    Ins.Probe := pipClearCoatCarPaint;
    RepCoat := Ins.InspectPixelAndRdg;
    AssertTrue(RepCoat.SceneColorHdrLuminanceNit > 1000.0);
  finally
    FreeAndNil(Ins);
  end;
end;

procedure TTestToolPixelInspectorRdg.TestGbufferProbes3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ins: TPixelInspectorGbufferRdg;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ins := TPixelInspectorGbufferRdg.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ins.SpawnGbufferProbesInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 80);

    Md := TPixelInspectorGbufferRdg.BuildMarkdownReport(Ins.LastReport, Ins);
    AssertTrue(Pos('GBufferA', Md) > 0);
  finally
    FreeAndNil(Ins);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPixelInspectorRdg.TestStudioHub187And110thMcpInspectGbufferRdgResourcesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pixel_inspector_gbuffer_rdg', Entry));
  AssertEquals(467, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_inspect_gbuffer_rdg_resources","arguments":{"probe":"clear_coat"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['rdgAliasingSavedPct'] > 60.0);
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
  RegisterTest(TTestToolPixelInspectorRdg);

end.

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

{ Automated tests for @link(ToolSubstrateGlintLut) (Phase 473 — UE 5.5
  `Substrate` Stochastic Microfacet `Glints` & `USpecularProfile` LUT Studio,
  193 UE Studios). }
unit TestToolSubstrateGlintLut;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSubstrateGlintLut = class(TCastleTestCase)
  published
    procedure TestStochasticBeckmannGlintsContrastAndTemporalStability;
    procedure TestSubstrateGlintOrb3dSceneAndMarkdownReport;
    procedure TestStudioHub193And116thMcpRenderSubstrateGlintLutTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSubstrateGlintLut, ToolStudioHub, ToolMcpServer;

procedure TTestToolSubstrateGlintLut.TestStochasticBeckmannGlintsContrastAndTemporalStability;
var
  Ev: TSubstrateGlintLutEvaluator;
  RepFlake, RepBeetle, RepBlur: TSubstrateGlintLutReport;
begin
  Ev := TSubstrateGlintLutEvaluator.Create;
  try
    Ev.Preset := sgpAutomotiveMetallicFlake;
    RepFlake := Ev.EvaluateGlintSlab;
    AssertTrue(RepFlake.GlintsEnabled);
    AssertTrue(RepFlake.PeakGlintContrastRatio > 15.0);
    AssertTrue(RepFlake.TemporalFireflyFlickerDb < -35.0);

    Ev.Preset := sgpIridescentBeetleCarapace;
    RepBeetle := Ev.EvaluateGlintSlab;
    AssertTrue(RepBeetle.GlintLogDensity > RepFlake.GlintLogDensity);

    Ev.Preset := sgpNaiveIsotropicMipBlur;
    RepBlur := Ev.EvaluateGlintSlab;
    AssertFalse(RepBlur.GlintsEnabled);
    AssertTrue(RepFlake.PeakGlintContrastRatio > RepBlur.PeakGlintContrastRatio * 10.0);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolSubstrateGlintLut.TestSubstrateGlintOrb3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TSubstrateGlintLutEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TSubstrateGlintLutEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnGlintOrbInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 500);

    Md := TSubstrateGlintLutEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('USpecularProfile', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSubstrateGlintLut.TestStudioHub193And116thMcpRenderSubstrateGlintLutTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('substrate_glint_specular_lut', Entry));
  AssertEquals(473, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_render_substrate_glint_lut","arguments":{"preset":"automotive_flake"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['peakGlintContrastRatio'] > 15.0);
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
  RegisterTest(TTestToolSubstrateGlintLut);

end.

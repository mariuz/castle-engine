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

{ Automated tests for @link(ToolPathTracerReference) (Phase 441 — Reference
  `Path Tracer` Progressive MIS Integrator, Firefly Clamp & `OIDN` Denoiser
  Studio, `161` UE Studios & `84` MCP Tools). }
unit TestToolPathTracerReference;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPathTracerReference = class(TCastleTestCase)
  published
    procedure TestMonteCarloInverseSqrtSppFireflyClampAndOidnDenoiser;
    procedure TestCornellPath3dSceneAndMarkdownReport;
    procedure TestStudioHub161And84thMcpRenderPathTracerReferenceTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPathTracerReference, ToolStudioHub, ToolMcpServer;

procedure TTestToolPathTracerReference.TestMonteCarloInverseSqrtSppFireflyClampAndOidnDenoiser;
var
  Integ: TPathTracerReferenceIntegrator;
  Rep16, Rep1024: TPathTracerReport;
begin
  Integ := TPathTracerReferenceIntegrator.Create;
  try
    Integ.SamplesPerPixel := 16;
    Integ.DenoiserEnabled := True;
    Integ.FireflyClampIntensity := 10.0;
    Rep16 := Integ.EvaluatePathTracerFrame;
    AssertTrue(Rep16.FirefliesClampedCount > 0);
    AssertTrue(Rep16.VarianceReductionPct > 70.0);

    Integ.SamplesPerPixel := 1024;
    Rep1024 := Integ.EvaluatePathTracerFrame;
    AssertSameValue(Rep16.RawMonteCarloRmse / 8.0, Rep1024.RawMonteCarloRmse, 0.0005);
    AssertTrue(Rep1024.PostOidnDenoisedRmse < Rep16.PostOidnDenoisedRmse);
  finally
    FreeAndNil(Integ);
  end;
end;

procedure TTestToolPathTracerReference.TestCornellPath3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Integ: TPathTracerReferenceIntegrator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Integ := TPathTracerReferenceIntegrator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Integ.SpawnCornellPathSceneInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 200);

    Md := TPathTracerReferenceIntegrator.BuildMarkdownReport(Integ.LastReport);
    AssertTrue(Pos('FPathTracingRenderer', Md) > 0);
  finally
    FreeAndNil(Integ);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPathTracerReference.TestStudioHub161And84thMcpRenderPathTracerReferenceTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('path_tracer_reference_aov', Entry));
  AssertEquals(441, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_render_path_tracer_reference","arguments":{"spp":512,"maxBounces":16,"oidn":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(512, PayloadObj.Integers['samplesPerPixel']);
        AssertTrue(PayloadObj.Floats['varianceReductionPct'] > 70.0);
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
  RegisterTest(TTestToolPathTracerReference);

end.

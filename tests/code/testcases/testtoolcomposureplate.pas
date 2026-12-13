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

{ Automated tests for @link(ToolComposurePlate) (Phase 432 — `Composure`
  Real-Time Media Plate, Despill Chromakey & CG Holdout Compositor Studio,
  `152` UE Studios & `75` MCP Tools). }
unit TestToolComposurePlate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolComposurePlate = class(TCastleTestCase)
  published
    procedure TestChromaKeyerDespillSuppressionAndLensStMapRegistration;
    procedure TestComposure3dStageSceneAndMarkdownReport;
    procedure TestStudioHub152And75thMcpCompositeComposurePlateTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolComposurePlate, ToolStudioHub, ToolMcpServer;

procedure TTestToolComposurePlate.TestChromaKeyerDespillSuppressionAndLensStMapRegistration;
var
  Comp: TComposurePlateCompositor;
  RepClean, RepRawSpill: TComposureCompositeReport;
begin
  Comp := TComposurePlateCompositor.Create;
  try
    Comp.DespillEnabled := True;
    Comp.LensDistortionEnabled := True;
    RepClean := Comp.EvaluateComposureShot;
    AssertEquals(4, RepClean.LayerElementCount);
    AssertTrue(RepClean.ForegroundMatteCoveragePct > 10.0);
    AssertTrue(RepClean.ResidualChromaSpillPct < 2.0);
    AssertTrue(RepClean.MaxLensRegistrationErrPx < 0.25);

    Comp.DespillEnabled := False;
    Comp.LensDistortionEnabled := False;
    RepRawSpill := Comp.EvaluateComposureShot;
    AssertTrue(RepRawSpill.ResidualChromaSpillPct > RepClean.ResidualChromaSpillPct * 4.0);
    AssertTrue(RepRawSpill.MaxLensRegistrationErrPx > 2.0);
  finally
    FreeAndNil(Comp);
  end;
end;

procedure TTestToolComposurePlate.TestComposure3dStageSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Comp: TComposurePlateCompositor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Comp := TComposurePlateCompositor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Comp.SpawnComposureStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 48);

    Md := TComposurePlateCompositor.BuildMarkdownReport(Comp.LastReport, Comp);
    AssertTrue(Pos('ACompositingElement', Md) > 0);
  finally
    FreeAndNil(Comp);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolComposurePlate.TestStudioHub152And75thMcpCompositeComposurePlateTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('composure_cg_plate_compositor', Entry));
  AssertEquals(432, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_composite_composure_plate","arguments":{"keyBacking":"blue","despill":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['residualChromaSpillPct'] < 2.0);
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
  RegisterTest(TTestToolComposurePlate);

end.

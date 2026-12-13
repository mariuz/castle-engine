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

{ Automated tests for @link(ToolNDisplayIcvfx) (Phase 426 — `nDisplay` Curved
  LED Volume, Inner Frustum & OCIO Virtual Production Studio, `146` UE Studios
  & `69` MCP Tools). }
unit TestToolNDisplayIcvfx;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNDisplayIcvfx = class(TCastleTestCase)
  published
    procedure TestInnerFrustumCabinetTrackingOcioTransformsAndGenlockSync;
    procedure TestIcvfxVolume3dSceneAndMarkdownReport;
    procedure TestStudioHub146And69thMcpConfigureNdisplayIcvfxTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNDisplayIcvfx, ToolStudioHub, ToolMcpServer;

procedure TTestToolNDisplayIcvfx.TestInnerFrustumCabinetTrackingOcioTransformsAndGenlockSync;
var
  Cfg: TNDisplayIcvfxConfigurator;
  RepNarrow, RepWide: TNDisplayIcvfxReport;
  PqCol, SdrCol: TVector3;
begin
  Cfg := TNDisplayIcvfxConfigurator.Create;
  try
    Cfg.OverscanPercent := 0.0;
    RepNarrow := Cfg.EvaluateIcvfxStage;
    AssertTrue(RepNarrow.AllNodesGenlockSynced);
    AssertEquals(4, RepNarrow.ClusterNodeCount);
    AssertTrue(RepNarrow.InnerFrustumCabinetCount >= 6);

    Cfg.OverscanPercent := 35.0;
    RepWide := Cfg.EvaluateIcvfxStage;
    AssertTrue(RepWide.InnerFrustumCabinetCount >= RepNarrow.InnerFrustumCabinetCount);

    PqCol := TNDisplayIcvfxConfigurator.ApplyOcioToneCurve(Vector3(0.5, 0.5, 0.5), iocsAcesCgToPqSt2084);
    SdrCol := TNDisplayIcvfxConfigurator.ApplyOcioToneCurve(Vector3(0.5, 0.5, 0.5), iocsAcesCgToRec709Sdr);
    AssertTrue(PqCol.X > SdrCol.X);
  finally
    FreeAndNil(Cfg);
  end;
end;

procedure TTestToolNDisplayIcvfx.TestIcvfxVolume3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Cfg: TNDisplayIcvfxConfigurator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Cfg := TNDisplayIcvfxConfigurator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Cfg.SpawnIcvfxVolumeInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 300);

    Md := TNDisplayIcvfxConfigurator.BuildMarkdownReport(Cfg.LastReport, Cfg);
    AssertTrue(Pos('ADisplayClusterRootActor', Md) > 0);
  finally
    FreeAndNil(Cfg);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNDisplayIcvfx.TestStudioHub146And69thMcpConfigureNdisplayIcvfxTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('ndisplay_icvfx_stage', Entry));
  AssertEquals(426, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_configure_ndisplay_icvfx","arguments":{"cameraYawDeg":-24.0,"chromakey":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['chromakeyModeEnabled']);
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
  RegisterTest(TTestToolNDisplayIcvfx);

end.

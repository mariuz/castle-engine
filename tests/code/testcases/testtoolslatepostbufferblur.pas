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

{ Automated tests for @link(ToolSlatePostBufferBlur) (Phase 498 — UE 5.5
  `Slate PostBuffer` (`USlateFXSubsystem`) Frosted-Glass Blur & UI Mask Studio,
  218 Studios). }
unit TestToolSlatePostBufferBlur;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSlatePostBufferBlur = class(TCastleTestCase)
  published
    procedure TestDualKawasePostBufferVsLegacyFullResGaussianStall;
    procedure TestFrostedHudLayers3dSceneAndMarkdownReport;
    procedure TestStudioHub218And141stMcpCompositeSlatePostBufferTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSlatePostBufferBlur, ToolStudioHub, ToolMcpServer;

procedure TTestToolSlatePostBufferBlur.TestDualKawasePostBufferVsLegacyFullResGaussianStall;
var
  Comp: TSlatePostBufferCompositor;
  RKaw, RQtr, RLeg: TSlatePostBufferReport;
begin
  Comp := TSlatePostBufferCompositor.Create;
  try
    Comp.Mode := spbDualKawasePyramidStencilMasked;
    RKaw := Comp.EvaluatePostBuffer;
    AssertTrue(RKaw.ZeroBackbufferReadHazard);
    AssertTrue(RKaw.TotalCompositeGpuMs < 0.30);
    AssertTrue(RKaw.TotalScratchVramMb < 8.0);

    Comp.Mode := spbQuarterResFastHudFrost;
    RQtr := Comp.EvaluatePostBuffer;
    AssertTrue(RQtr.TotalCompositeGpuMs < RKaw.TotalCompositeGpuMs);

    Comp.Mode := spbLegacyFullResGaussianBoxStall;
    RLeg := Comp.EvaluatePostBuffer;
    AssertFalse(RLeg.ZeroBackbufferReadHazard);
    AssertTrue(RLeg.TotalCompositeGpuMs > 3.0);
  finally
    FreeAndNil(Comp);
  end;
end;

procedure TTestToolSlatePostBufferBlur.TestFrostedHudLayers3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Comp: TSlatePostBufferCompositor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Comp := TSlatePostBufferCompositor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Comp.SpawnFrostedHudLayersInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 72);

    Md := TSlatePostBufferCompositor.BuildMarkdownReport(Comp.LastReport, Comp);
    AssertTrue(Pos('USlateFXSubsystem', Md) > 0);
  finally
    FreeAndNil(Comp);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSlatePostBufferBlur.TestStudioHub218And141stMcpCompositeSlatePostBufferTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('slate_postbuffer_ui_blur_mask', Entry));
  AssertEquals(498, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_composite_slate_postbuffer","arguments":{"mode":"dual_kawase"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['zeroBackbufferReadHazard']);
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
  RegisterTest(TTestToolSlatePostBufferBlur);

end.

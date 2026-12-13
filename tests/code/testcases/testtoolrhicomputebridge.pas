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

{ Automated tests for @link(ToolRhiComputeBridge) (Phase 410 — Vulkan 1.3 /
  OpenGL 4.6 RHI Compute & Hardware Ray-Query Acceleration Bridge, `130` UE
  Studios & `53` MCP Tools — Horizon 14 Finale). }
unit TestToolRhiComputeBridge;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolRhiComputeBridge = class(TCastleTestCase)
  published
    procedure TestVulkanRhiLightmassIndirectComputeDispatchAndPsoCacheHit;
    procedure TestLumenSh2GiAndQuadOverdrawComputeKernelsAndCornellScene;
    procedure TestStudioHub130And53rdMcpDispatchRhiComputeTool;
  end;

implementation

uses
  CastleViewport, CastleScene, CastleSurfaceGi, CastleLightmassBaker,
  ToolRhiComputeBridge, ToolStudioHub, ToolMcpServer;

procedure TTestToolRhiComputeBridge.TestVulkanRhiLightmassIndirectComputeDispatchAndPsoCacheHit;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sess: TRhiComputeBridgeSession;
  Rep1, Rep2: TRhiComputeDispatchReport;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sess := TRhiComputeBridgeSession.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    { First dispatch: compiles & caches GpuLightmassRayQueryCS PSO (Miss=1, Hit=0) }
    AssertTrue(Sess.DispatchComputeKernel(
      rckGpuLightmassUv2AtlasBaker, VP, OwnerComp, Rep1));
    AssertTrue(Rep1.UsedIndirectDispatch);
    AssertEquals(4096, Rep1.TotalThreadInvocations);
    AssertEquals(7, Rep1.BvhNodeCount);
    AssertTrue(Rep1.HardwareRayQueriesTraced >= 100000);
    AssertEquals(1, Rep1.PsoCacheMisses);
    AssertEquals(0, Rep1.PsoCacheHits);
    AssertEquals(1, Rep1.TotalDispatchesRecorded);
    AssertTrue(OwnerComp.FindComponent('RHI_GpuLightmassBaker') is TCastleLightmassBaker);

    { Second dispatch of same kernel: hits TVulkanRHIDevice ComputePipelineCache! }
    AssertTrue(Sess.DispatchComputeKernel(
      rckGpuLightmassUv2AtlasBaker, VP, OwnerComp, Rep2));
    AssertEquals(1, Rep2.PsoCacheMisses);
    AssertEquals(1, Rep2.PsoCacheHits);
    AssertEquals(2, Rep2.TotalDispatchesRecorded);
    AssertTrue(Rep2.BarrierTransitionsRecorded >= 6);

    Md := TRhiComputeBridgeSession.BuildMarkdownReport(Rep2);
    AssertTrue(Pos('GL_EXT_ray_query', Md) > 0);
  finally
    FreeAndNil(Sess);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRhiComputeBridge.TestLumenSh2GiAndQuadOverdrawComputeKernelsAndCornellScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sess: TRhiComputeBridgeSession;
  RepLumen, RepOverdraw: TRhiComputeDispatchReport;
  CornellScene: TCastleScene;
begin
  OwnerComp := TComponent.Create(nil);
  Sess := TRhiComputeBridgeSession.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    AssertTrue(Sess.DispatchComputeKernel(
      rckLumenSurfaceCacheSh2Gi, VP, OwnerComp, RepLumen));
    AssertEquals(256, RepLumen.TotalThreadInvocations);
    AssertTrue(OwnerComp.FindComponent('RHI_LumenSurfaceGiGrid') is TCastleSurfaceGiGrid);

    AssertTrue(Sess.DispatchComputeKernel(
      rckQuadOverdrawComplexityHeatmap, VP, OwnerComp, RepOverdraw));
    AssertEquals(576, RepOverdraw.TotalThreadInvocations);
    AssertEquals(32, Sess.UavPreviewImage.Width);
    AssertEquals(18, Sess.UavPreviewImage.Height);

    CornellScene := Sess.SpawnCornellComputeShowcaseScene(VP, OwnerComp);
    AssertTrue(CornellScene <> nil);
    AssertTrue(CornellScene.RootNode <> nil);
  finally
    FreeAndNil(Sess);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRhiComputeBridge.TestStudioHub130And53rdMcpDispatchRhiComputeTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('rhi_compute_bridge', Entry));
  AssertEquals(410, Entry.PhaseNumber);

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
    AssertTrue(Pos('cge_dispatch_rhi_compute', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_dispatch_rhi_compute","arguments":{"kernel":"lightmass"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertEquals(4096, PayloadObj.Integers['totalThreadInvocations']);
        AssertEquals(7, PayloadObj.Integers['bvhNodeCount']);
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
  RegisterTest(TTestToolRhiComputeBridge);
end.

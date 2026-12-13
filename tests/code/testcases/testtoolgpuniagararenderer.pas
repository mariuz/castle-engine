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

{ Automated tests for @link(ToolGpuNiagaraRenderer) (Phase 408 — Batched GPU
  Billboard, Velocity-Spark & Trail-Ribbon Vertex Streamer for Niagara Modular
  Emitter Stacks, `128` UE Studios & `51` MCP Tools). }
unit TestToolGpuNiagaraRenderer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolGpuNiagaraRenderer = class(TCastleTestCase)
  published
    procedure TestCameraBillboardsSubUvFlipbookAndZeroRecompileStream;
    procedure TestVelocityAlignedSparksAndContinuousMiteredTrailRibbons;
    procedure TestStudioHub128And51stMcpStreamGpuNiagaraVfxTool;
  end;

implementation

uses
  CastleVectors, CastleViewport, CastleScene, X3DNodes,
  CastleNiagaraStack, ToolGpuNiagaraRenderer, ToolStudioHub, ToolMcpServer;

procedure TTestToolGpuNiagaraRenderer.TestCameraBillboardsSubUvFlipbookAndZeroRecompileStream;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Handle: TGpuNiagaraRendererHandle;
  Scene: TCastleScene;
  Rep: TNiagaraGpuStreamReport;
  U0, V0, U1, V1: Single;
  FrmIdx: Integer;
begin
  TGpuNiagaraBatchStreamer.ComputeSubUvRect(0.0, 2, U0, V0, U1, V1, FrmIdx);
  AssertEquals(0, FrmIdx);
  AssertSameValue(0.0, U0, 1e-4);
  AssertSameValue(0.5, U1, 1e-4);

  TGpuNiagaraBatchStreamer.ComputeSubUvRect(0.95, 4, U0, V0, U1, V1, FrmIdx);
  AssertEquals(15, FrmIdx);
  AssertSameValue(0.75, U0, 1e-4);
  AssertSameValue(1.00, U1, 1e-4);

  OwnerComp := TComponent.Create(nil);
  Handle := TGpuNiagaraRendererHandle.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
      VP, OwnerComp, nspArcaneVortexPortal, gnrmCameraFacingSprites,
      2, 10, Handle, Rep);
    AssertTrue(Scene <> nil);
    AssertFalse(Handle.System.ShowPreviewSprites);
    AssertTrue(Rep.ActiveParticles > 0);
    AssertEquals(Rep.ActiveParticles * 4, Rep.VerticesStreamed);
    AssertEquals(Rep.ActiveParticles * 2, Rep.TrianglesStreamed);
    AssertEquals(1, Rep.GpuBatchedDrawCalls);
    AssertEquals(1, Handle.ShaderCompileCount);

    { Stream additional frame without recompiling GLSL }
    Handle.System.StepSystem(1.0 / 30.0);
    AssertTrue(TGpuNiagaraBatchStreamer.StreamNiagaraFrameToGpu(
      Handle, Vector3(0, 2, 6), Vector3(0, 1, 0), Rep));
    AssertEquals(1, Handle.ShaderCompileCount);
    AssertEquals(2, Handle.FrameStreamCount);

    Scene.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGpuNiagaraRenderer.TestVelocityAlignedSparksAndContinuousMiteredTrailRibbons;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Handle: TGpuNiagaraRendererHandle;
  SceneSparks, SceneRibbons: TCastleScene;
  RepSparks, RepRibbons: TNiagaraGpuStreamReport;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Handle := TGpuNiagaraRendererHandle.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    SceneSparks := TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
      VP, OwnerComp, nspAnvilSparksCollisionBurst, gnrmVelocityAlignedSparks,
      2, 16, Handle, RepSparks);
    AssertTrue(SceneSparks <> nil);
    AssertTrue(RepSparks.ActiveParticles > 0);
    AssertEquals(RepSparks.ActiveParticles * 4, RepSparks.VerticesStreamed);
    SceneSparks.SetEffects([]);

    SceneRibbons := TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
      VP, OwnerComp, nspArcaneVortexPortal, gnrmContinuousTrailRibbons,
      2, 10, Handle, RepRibbons);
    AssertTrue(SceneRibbons <> nil);
    AssertTrue(RepRibbons.RibbonSegmentsEmitted > 0);
    AssertEquals(RepRibbons.RibbonSegmentsEmitted * 2, RepRibbons.TrianglesStreamed);
    AssertEquals(1, RepRibbons.GpuBatchedDrawCalls);

    Md := TGpuNiagaraBatchStreamer.BuildMarkdownReport(RepRibbons, Handle);
    AssertTrue(Pos('UNiagaraRibbonRenderer', Md) > 0);
    SceneRibbons.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGpuNiagaraRenderer.TestStudioHub128And51stMcpStreamGpuNiagaraVfxTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('gpu_niagara_renderer', Entry));
  AssertEquals(408, Entry.PhaseNumber);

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
    AssertTrue(Pos('cge_stream_gpu_niagara_vfx', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_gpu_niagara_vfx","arguments":{"preset":"arcane_vortex","renderMode":"ribbons","subUvDim":2,"warmupSteps":8}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertTrue(PayloadObj.Integers['activeParticles'] > 0);
        AssertTrue(PayloadObj.Integers['ribbonSegmentsEmitted'] > 0);
        AssertEquals(1, PayloadObj.Integers['gpuBatchedDrawCalls']);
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
  RegisterTest(TTestToolGpuNiagaraRenderer);
end.

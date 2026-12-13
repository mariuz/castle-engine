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

{ Automated tests for @link(ToolGpuInstancedBatches) (Phase 407 — Hardware-
  Instanced GPU Transform-Matrix Batch Renderer for Packed Actors, PCG, Foliage
  & MassEntity Crowds, `127` UE Studios & `50` MCP Tools). }
unit TestToolGpuInstancedBatches;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolGpuInstancedBatches = class(TCastleTestCase)
  published
    procedure TestFInstanceSceneData64ByteVboAndZeroRecompileDynamicStream;
    procedure TestHismSpatialQuadtreeFrustumConeAndLodCulling;
    procedure TestStudioHub127And50thMcpGpuInstancedBatchesTool;
  end;

implementation

uses
  CastleVectors, CastleViewport, CastleScene, X3DNodes,
  ToolGpuInstancedBatches, ToolStudioHub, ToolMcpServer;

procedure TTestToolGpuInstancedBatches.TestFInstanceSceneData64ByteVboAndZeroRecompileDynamicStream;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Handle: TGpuInstancedBatchHandle;
  Scene: TCastleScene;
  Rep: TGpuBatchTelemetryReport;
  Updated: TGpuInstanceRecordArray;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Handle := TGpuInstancedBatchHandle.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
      VP, OwnerComp, gbsdFoliageBiome, Handle, Rep);
    AssertTrue(Scene <> nil);
    AssertEquals(196, Rep.TotalInstanceCount);
    AssertEquals(196, Rep.NaiveDrawCalls);
    AssertEquals(1, Rep.GpuBatchedDrawCalls);
    AssertTrue(Rep.DrawCallReductionPercent > 99.0);
    AssertEquals(196 * 64, Rep.InstanceBufferBytes);
    AssertEquals(1, Handle.ShaderCompileCount);
    AssertEquals(0, Handle.DynamicTransformUpdates);

    { Dynamic VBO transform + wind uniform update without recompiling GLSL }
    Updated := Copy(Handle.Instances, 0, Length(Handle.Instances));
    Updated[0].Position := Updated[0].Position + Vector3(1.5, 0.0, -1.0);
    AssertTrue(TGpuInstancedBatchBuilder.UpdateInstanceTransformsOnGpu(
      Handle, Updated, 1.25, 0.85));
    AssertEquals(1, Handle.ShaderCompileCount);
    AssertEquals(1, Handle.DynamicTransformUpdates);

    Md := TGpuInstancedBatchBuilder.BuildMarkdownReport(Rep, Handle);
    AssertTrue(Pos('FInstanceSceneData', Md) > 0);
    Scene.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGpuInstancedBatches.TestHismSpatialQuadtreeFrustumConeAndLodCulling;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Handle: TGpuInstancedBatchHandle;
  Scene: TCastleScene;
  RepWide, RepNarrow: TGpuBatchTelemetryReport;
begin
  OwnerComp := TComponent.Create(nil);
  Handle := TGpuInstancedBatchHandle.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    Scene := TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
      VP, OwnerComp, gbsdMassEntityCrowd, Handle, RepWide);
    AssertTrue(Scene <> nil);
    AssertEquals(200, RepWide.TotalInstanceCount);
    AssertEquals(16, RepWide.TotalHismClusters);
    AssertEquals(16, RepWide.VisibleHismClusters);

    { Narrow off-axis frustum + tight cull distance culls out-of-cone clusters }
    TGpuInstancedBatchBuilder.EvaluateHismCullingAndLod(
      Handle, Vector3(0, 2, 0), Vector3(1, 0, 0),
      45.0, 20.0, RepNarrow);
    AssertTrue(RepNarrow.CulledHismClusters > 0);
    AssertTrue(RepNarrow.VisibleHismClusters > 0);
    AssertEquals(RepNarrow.TotalHismClusters,
      RepNarrow.VisibleHismClusters + RepNarrow.CulledHismClusters);
    AssertEquals(RepNarrow.VisibleHismClusters,
      RepNarrow.Lod0Clusters + RepNarrow.Lod1Clusters + RepNarrow.Lod2Clusters);

    Scene.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGpuInstancedBatches.TestStudioHub127And50thMcpGpuInstancedBatchesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('gpu_instanced_batches', Entry));
  AssertEquals(407, Entry.PhaseNumber);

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
    AssertTrue(Pos('cge_build_gpu_instanced_batches', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_build_gpu_instanced_batches","arguments":{"domain":"packed_level","windStrength":0.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertEquals(144, PayloadObj.Integers['totalInstanceCount']);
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
  RegisterTest(TTestToolGpuInstancedBatches);
end.

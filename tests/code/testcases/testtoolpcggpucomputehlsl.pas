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

{ Automated tests for @link(ToolPcgGpuComputeHlsl) (Phase 468 — UE 5.5
  `PCG GPU Compute` & Custom HLSL Spawner Studio, 188 UE Studios). }
unit TestToolPcgGpuComputeHlsl;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPcgGpuComputeHlsl = class(TCastleTestCase)
  published
    procedure TestExecuteOnGpuZeroPcieReadbackAnd40xSpeedupVsCpuGraph;
    procedure TestGpuScatterPreview3dSceneAndMarkdownReport;
    procedure TestStudioHub188And111thMcpDispatchPcgGpuHlslKernelTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPcgGpuComputeHlsl, ToolStudioHub, ToolMcpServer;

procedure TTestToolPcgGpuComputeHlsl.TestExecuteOnGpuZeroPcieReadbackAnd40xSpeedupVsCpuGraph;
var
  Spn: TPcgGpuComputeHlslSpawner;
  RepGpu, RepHyb, RepCpu: TPcgGpuComputeReport;
begin
  Spn := TPcgGpuComputeHlslSpawner.Create;
  try
    Spn.Backend := pcbGpuIndirectZeroReadback;
    RepGpu := Spn.DispatchGpuGraph;
    AssertSameValue(0.0, RepGpu.PcieReadbackMB, 0.001);
    AssertTrue(RepGpu.SpeedupVsCpuX > 40.0);

    Spn.Backend := pcbHybridPartitionedReadback;
    RepHyb := Spn.DispatchGpuGraph;
    AssertTrue(RepHyb.PcieReadbackMB > 0.0);

    Spn.Backend := pcbLegacyCpuPointGraph;
    RepCpu := Spn.DispatchGpuGraph;
    AssertTrue(RepGpu.TotalFrameCostMs < RepCpu.TotalFrameCostMs);
  finally
    FreeAndNil(Spn);
  end;
end;

procedure TTestToolPcgGpuComputeHlsl.TestGpuScatterPreview3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Spn: TPcgGpuComputeHlslSpawner;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Spn := TPcgGpuComputeHlslSpawner.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Spn.SpawnGpuScatterPreviewInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 280);

    Md := TPcgGpuComputeHlslSpawner.BuildMarkdownReport(Spn.LastReport, Spn);
    AssertTrue(Pos('UPCGCustomHLSLSettings', Md) > 0);
  finally
    FreeAndNil(Spn);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPcgGpuComputeHlsl.TestStudioHub188And111thMcpDispatchPcgGpuHlslKernelTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pcg_gpu_compute_hlsl_spawner', Entry));
  AssertEquals(468, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_dispatch_pcg_gpu_hlsl_kernel","arguments":{"backend":"gpu_indirect"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['speedupVsCpuX'] > 40.0);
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
  RegisterTest(TTestToolPcgGpuComputeHlsl);

end.

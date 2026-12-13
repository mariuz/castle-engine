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

{ Automated tests for @link(ToolNiagaraVectorVmSimd) (Phase 496 — UE 5.5
  `VectorVM` (`FVectorVMOptimizeContext`) 4-Wide SIMD Optimizer Studio,
  216 Studios). }
unit TestToolNiagaraVectorVmSimd;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNiagaraVectorVmSimd = class(TCastleTestCase)
  published
    procedure TestFourWideFmaFusionAndL1TempRegisterCoalescing;
    procedure TestSimdParticleLanes3dSceneAndMarkdownReport;
    procedure TestStudioHub216And139thMcpVectorizeNiagaraVectorVmTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNiagaraVectorVmSimd, ToolStudioHub, ToolMcpServer;

procedure TTestToolNiagaraVectorVmSimd.TestFourWideFmaFusionAndL1TempRegisterCoalescing;
var
  Opt: TNiagaraVectorVmSimdOptimizer;
  RFma, RStd, RScal: TNiagaraVectorVmReport;
begin
  Opt := TNiagaraVectorVmSimdOptimizer.Create;
  try
    Opt.Mode := vvmNewExperimental4WideFmaCoalesced;
    RFma := Opt.EvaluateVectorVm;
    AssertTrue(RFma.ZeroL1RegisterSpill);
    AssertEquals(18, RFma.PeakTempRegisters);
    AssertTrue(RFma.TotalSimStepMs < 0.35);

    Opt.Mode := vvmStandard4WideNoFmaFusion;
    RStd := Opt.EvaluateVectorVm;
    AssertTrue(RFma.TotalSimStepMs < RStd.TotalSimStepMs * 0.50);

    Opt.Mode := vvmLegacyScalarUnoptimizedSpill;
    RScal := Opt.EvaluateVectorVm;
    AssertFalse(RScal.ZeroL1RegisterSpill);
    AssertTrue(RScal.TotalSimStepMs > 3.0);
  finally
    FreeAndNil(Opt);
  end;
end;

procedure TTestToolNiagaraVectorVmSimd.TestSimdParticleLanes3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Opt: TNiagaraVectorVmSimdOptimizer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Opt := TNiagaraVectorVmSimdOptimizer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Opt.SpawnSimdParticleLanesInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 300);

    Md := TNiagaraVectorVmSimdOptimizer.BuildMarkdownReport(Opt.LastReport, Opt);
    AssertTrue(Pos('FVectorVMOptimizeContext', Md) > 0);
  finally
    FreeAndNil(Opt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNiagaraVectorVmSimd.TestStudioHub216And139thMcpVectorizeNiagaraVectorVmTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('niagara_vectorvm_simd_optimizer', Entry));
  AssertEquals(496, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_vectorize_niagara_vectorvm","arguments":{"mode":"fma_coalesced"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['zeroL1RegisterSpill']);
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
  RegisterTest(TTestToolNiagaraVectorVmSimd);

end.

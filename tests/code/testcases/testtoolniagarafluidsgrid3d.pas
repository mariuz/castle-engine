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

{ Automated tests for @link(ToolNiagaraFluidsGrid3d) (Phase 436 — `Niagara
  Fluids` `Grid3D` Pressure-Jacobi Smoke Plume & `FLIP` Splash Tank Studio,
  `156` UE Studios & `79` MCP Tools). }
unit TestToolNiagaraFluidsGrid3d;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNiagaraFluidsGrid3d = class(TCastleTestCase)
  published
    procedure TestJacobiDivergenceProjectionAndFlipHybridTank;
    procedure TestNiagaraFluid3dSceneAndMarkdownReport;
    procedure TestStudioHub156And79thMcpSolveNiagaraGrid3dFluidsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNiagaraFluidsGrid3d, ToolStudioHub, ToolMcpServer;

procedure TTestToolNiagaraFluidsGrid3d.TestJacobiDivergenceProjectionAndFlipHybridTank;
var
  Sol: TNiagaraFluidsGrid3dSolver;
  RepGas, RepFlip: TNiagaraFluid3dReport;
begin
  Sol := TNiagaraFluidsGrid3dSolver.Create;
  try
    Sol.ActiveTemplate := nf3tGasBuoyantPyroPlume;
    Sol.JacobiIterations := 28;
    RepGas := Sol.SolveFluid3dStep;
    AssertTrue(RepGas.PostProjectDivergenceL2 < 0.01);
    AssertTrue(RepGas.ActiveFluidCellCount > 100);

    Sol.ActiveTemplate := nf3tFlipLiquidSplashTank;
    RepFlip := Sol.SolveFluid3dStep;
    AssertEquals(16384, RepFlip.FlipParticleCount);
    AssertSameValue(0.95, RepFlip.FlipToPicBlendRatio, 0.001);
  finally
    FreeAndNil(Sol);
  end;
end;

procedure TTestToolNiagaraFluidsGrid3d.TestNiagaraFluid3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sol: TNiagaraFluidsGrid3dSolver;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sol := TNiagaraFluidsGrid3dSolver.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sol.SpawnNiagaraFluid3dInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 500);

    Md := TNiagaraFluidsGrid3dSolver.BuildMarkdownReport(Sol.LastReport);
    AssertTrue(Pos('Pressure-Jacobi', Md) > 0);
  finally
    FreeAndNil(Sol);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNiagaraFluidsGrid3d.TestStudioHub156And79thMcpSolveNiagaraGrid3dFluidsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('niagara_fluids_flip_grid3d', Entry));
  AssertEquals(436, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_solve_niagara_grid3d_fluids","arguments":{"template":"flip_tank","jacobiIterations":30}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(16384, PayloadObj.Integers['flipParticleCount']);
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
  RegisterTest(TTestToolNiagaraFluidsGrid3d);

end.

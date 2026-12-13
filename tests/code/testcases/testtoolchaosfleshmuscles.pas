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

{ Automated tests for @link(ToolChaosFleshMuscles) (Phase 475 — UE 5.5
  `Chaos Flesh` Muscle-Fiber Contraction & Bulge Studio, 195 UE Studios). }
unit TestToolChaosFleshMuscles;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosFleshMuscles = class(TCastleTestCase)
  published
    procedure TestVolumePreservingHillMuscleBulgeVsNaiveLbsCollapse;
    procedure TestChaosFleshLimb3dSceneAndMarkdownReport;
    procedure TestStudioHub195And118thMcpContractChaosFleshMusclesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosFleshMuscles, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosFleshMuscles.TestVolumePreservingHillMuscleBulgeVsNaiveLbsCollapse;
var
  Sim: TChaosFleshMuscleSimulator;
  RepFlex, RepTri, RepLbs: TChaosFleshMuscleReport;
begin
  Sim := TChaosFleshMuscleSimulator.Create;
  try
    Sim.Pose := cfpFlexedBicepPeak115Deg;
    RepFlex := Sim.SolveMuscleContraction;
    AssertEquals(0, RepFlex.InvertedTetCount);
    AssertTrue(Abs(RepFlex.MeanVolumeDriftPct) < 0.25);
    AssertTrue(RepFlex.PeakSurfaceBulgeMm > 15.0);
    AssertTrue(Sim.GetMuscleGroup(0).RadialBulgeScale > 1.12);

    Sim.Pose := cfpEccentricTricepExtension;
    RepTri := Sim.SolveMuscleContraction;
    AssertTrue(Sim.GetMuscleGroup(2).RadialBulgeScale > Sim.GetMuscleGroup(0).RadialBulgeScale);

    Sim.Pose := cfpLinearDualQuatCollapseBaseline;
    RepLbs := Sim.SolveMuscleContraction;
    AssertTrue(RepLbs.MeanVolumeDriftPct < -15.0);
  finally
    FreeAndNil(Sim);
  end;
end;

procedure TTestToolChaosFleshMuscles.TestChaosFleshLimb3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sim: TChaosFleshMuscleSimulator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sim := TChaosFleshMuscleSimulator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sim.SpawnFleshLimbInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 160);

    Md := TChaosFleshMuscleSimulator.BuildMarkdownReport(Sim.LastReport, Sim);
    AssertTrue(Pos('UFleshAsset', Md) > 0);
  finally
    FreeAndNil(Sim);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosFleshMuscles.TestStudioHub195And118thMcpContractChaosFleshMusclesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_flesh_muscle_fiber_dmm', Entry));
  AssertEquals(475, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_contract_chaos_flesh_muscles","arguments":{"pose":"bicep_flex"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['invertedTetCount']);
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
  RegisterTest(TTestToolChaosFleshMuscles);

end.

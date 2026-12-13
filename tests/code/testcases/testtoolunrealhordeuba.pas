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

{ Automated tests for @link(ToolUnrealHordeUba) (Phase 430 — `Horde` BuildGraph
  DAG & `Unreal Build Accelerator` (`UBA`) Distributed Farm Studio, `150` UE
  Studios & `73` MCP Tools — Horizon 16 Finale). }
unit TestToolUnrealHordeUba;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolUnrealHordeUba = class(TCastleTestCase)
  published
    procedure TestBuildGraphTopologicalDagAndUbaDistributedSpeedup;
    procedure TestHordeUba3dClusterSceneAndMarkdownReport;
    procedure TestStudioHub150MilestoneAnd73rdMcpOrchestrateHordeUbaTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolUnrealHordeUba, ToolStudioHub, ToolMcpServer;

procedure TTestToolUnrealHordeUba.TestBuildGraphTopologicalDagAndUbaDistributedSpeedup;
var
  Orch: TUnrealHordeUbaOrchestrator;
  RepLocal, RepStudio, RepCloud: THordeUbaOrchestrationReport;
begin
  Orch := TUnrealHordeUbaOrchestrator.Create;
  try
    Orch.FarmPreset := uftpLocal16CoreOnly;
    RepLocal := Orch.OrchestrateBuildGraphAndUba;
    AssertEquals(6, RepLocal.BuildGraphNodeCount);
    AssertEquals(0, RepLocal.CyclicDependencyCount);
    AssertEquals(0, RepLocal.RemoteAgentCount);

    Orch.FarmPreset := uftpStudioCluster128Core8Nodes;
    RepStudio := Orch.OrchestrateBuildGraphAndUba;
    AssertEquals(8, RepStudio.RemoteAgentCount);
    AssertEquals(128, RepStudio.TotalLogicalCores);
    AssertTrue(RepStudio.SpeedupFactorX > 5.0);
    AssertTrue(RepStudio.DistributedWallSec < RepLocal.DistributedWallSec);

    Orch.FarmPreset := uftpCloudBurst256Core16Nodes;
    RepCloud := Orch.OrchestrateBuildGraphAndUba;
    AssertEquals(256, RepCloud.TotalLogicalCores);
    AssertTrue(RepCloud.SpeedupFactorX > RepStudio.SpeedupFactorX);
  finally
    FreeAndNil(Orch);
  end;
end;

procedure TTestToolUnrealHordeUba.TestHordeUba3dClusterSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Orch: TUnrealHordeUbaOrchestrator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Orch := TUnrealHordeUbaOrchestrator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Orch.SpawnHordeUbaClusterInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 350);

    Md := TUnrealHordeUbaOrchestrator.BuildMarkdownReport(Orch.LastReport, Orch);
    AssertTrue(Pos('Unreal Build Accelerator', Md) > 0);
  finally
    FreeAndNil(Orch);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolUnrealHordeUba.TestStudioHub150MilestoneAnd73rdMcpOrchestrateHordeUbaTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('unreal_horde_uba_ci', Entry));
  AssertEquals(430, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_orchestrate_horde_uba","arguments":{"farmPreset":"cloud_256","warmCache":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['cyclicDependencyCount']);
        AssertEquals(256, PayloadObj.Integers['totalLogicalCores']);
        AssertTrue(PayloadObj.Floats['speedupFactorX'] > 7.0);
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
  RegisterTest(TTestToolUnrealHordeUba);

end.

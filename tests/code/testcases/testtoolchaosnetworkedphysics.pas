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

{ Automated tests for @link(ToolChaosNetworkedPhysics) (Phase 477 — UE 5.5
  `Chaos Networked Physics` & `120Hz` Async Rewind Studio, 197 UE Studios &
  120th MCP Milestone). }
unit TestToolChaosNetworkedPhysics;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolChaosNetworkedPhysics = class(TCastleTestCase)
  published
    procedure TestIslandScoped120HzRewindSubCentimeterConvergenceAndLowCpu;
    procedure TestRollbackArena3dSceneAndMarkdownReport;
    procedure TestStudioHub197And120thMcpMilestoneResimulateNetworkedPhysicsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolChaosNetworkedPhysics, ToolStudioHub, ToolMcpServer;

procedure TTestToolChaosNetworkedPhysics.TestIslandScoped120HzRewindSubCentimeterConvergenceAndLowCpu;
var
  Rw: TChaosNetworkedPhysicsRewinder;
  RepIsl, RepFull, RepSnap: TChaosNetworkedPhysicsReport;
begin
  Rw := TChaosNetworkedPhysicsRewinder.Create;
  try
    Rw.Mode := nprIslandScoped120HzResim;
    RepIsl := Rw.EvaluateRewindResimulation;
    AssertEquals(120, RepIsl.FixedAsyncTickHz);
    AssertTrue(RepIsl.MaxCorrectionSnapCm < 0.5);
    AssertEquals(14, RepIsl.ResimulatedIslandBodies);

    Rw.Mode := nprFullWorldNaiveResim;
    RepFull := Rw.EvaluateRewindResimulation;
    AssertTrue(RepIsl.TotalResimCpuCostMs < RepFull.TotalResimCpuCostMs * 0.10);

    Rw.Mode := nprExtrapolatedRubberbandSnap;
    RepSnap := Rw.EvaluateRewindResimulation;
    AssertTrue(RepSnap.MaxCorrectionSnapCm > 50.0);
  finally
    FreeAndNil(Rw);
  end;
end;

procedure TTestToolChaosNetworkedPhysics.TestRollbackArena3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Rw: TChaosNetworkedPhysicsRewinder;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Rw := TChaosNetworkedPhysicsRewinder.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Rw.SpawnRollbackArenaInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 200);

    Md := TChaosNetworkedPhysicsRewinder.BuildMarkdownReport(Rw.LastReport, Rw);
    AssertTrue(Pos('UNetworkPhysicsComponent', Md) > 0);
  finally
    FreeAndNil(Rw);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolChaosNetworkedPhysics.TestStudioHub197And120thMcpMilestoneResimulateNetworkedPhysicsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('chaos_async_networked_physics', Entry));
  AssertEquals(477, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_resimulate_networked_physics","arguments":{"mode":"island_120hz"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(14, PayloadObj.Integers['resimulatedIslandBodies']);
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
  RegisterTest(TTestToolChaosNetworkedPhysics);

end.

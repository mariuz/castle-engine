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

{ Automated tests for @link(ToolMotionWarpingWindows) (Phase 438 — `Motion
  Warping` (`UMotionWarpingComponent`) Multi-Window Skew/Translation Sync-Point
  Studio, `158` UE Studios & `81` MCP Tools). }
unit TestToolMotionWarpingWindows;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMotionWarpingWindows = class(TCastleTestCase)
  published
    procedure TestSkewWarpZeroSyncPointErrorVsUnwarpedMiss;
    procedure TestMotionWarp3dArcSceneAndMarkdownReport;
    procedure TestStudioHub158And81stMcpWarpRootMotionSyncPointsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMotionWarpingWindows, ToolStudioHub, ToolMcpServer;

procedure TTestToolMotionWarpingWindows.TestSkewWarpZeroSyncPointErrorVsUnwarpedMiss;
var
  Sol: TMotionWarpingWindowSolver;
  RepWarp, RepUnwarped: TMotionWarpReport;
begin
  Sol := TMotionWarpingWindowSolver.Create;
  try
    Sol.TargetPreset := mwtpHighRooftopLeap360m;
    Sol.ModifierKind := mwmkSkewWarpZeroError;
    RepWarp := Sol.EvaluateMotionWarping;
    AssertEquals(3, RepWarp.WarpWindowCount);
    AssertSameValue(0.0, RepWarp.ApexSyncErrorMm, 0.05);
    AssertSameValue(0.0, RepWarp.LandingSyncErrorMm, 0.05);

    Sol.ModifierKind := mwmkUnwarpedAuthoredClip;
    RepUnwarped := Sol.EvaluateMotionWarping;
    AssertTrue(RepUnwarped.LandingSyncErrorMm > 1500.0);
  finally
    FreeAndNil(Sol);
  end;
end;

procedure TTestToolMotionWarpingWindows.TestMotionWarp3dArcSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sol: TMotionWarpingWindowSolver;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sol := TMotionWarpingWindowSolver.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Sol.SpawnMotionWarpArcInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 380);

    Md := TMotionWarpingWindowSolver.BuildMarkdownReport(Sol.LastReport, Sol);
    AssertTrue(Pos('UMotionWarpingComponent', Md) > 0);
  finally
    FreeAndNil(Sol);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMotionWarpingWindows.TestStudioHub158And81stMcpWarpRootMotionSyncPointsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('retargeted_root_motion_warping', Entry));
  AssertEquals(438, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_warp_root_motion_sync_points","arguments":{"target":"rooftop","skewWarp":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['landingSyncErrorMm'] < 0.1);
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
  RegisterTest(TTestToolMotionWarpingWindows);

end.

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

{ Automated tests for @link(ToolMotionDesignCloner) (Phase 433 — UE 5.5
  `Motion Design` (`Project Avalanche`) 3D Cloner & Effector Studio, `153` UE
  Studios & `76` MCP Tools). }
unit TestToolMotionDesignCloner;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMotionDesignCloner = class(TCastleTestCase)
  published
    procedure TestHoneycombPhyllotaxisLayoutsAndHermiteEffectorFalloff;
    procedure TestClonerBroadcast3dStageSceneAndMarkdownReport;
    procedure TestStudioHub153And76thMcpEvaluateAvaMotionClonerTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMotionDesignCloner, ToolStudioHub, ToolMcpServer;

procedure TTestToolMotionDesignCloner.TestHoneycombPhyllotaxisLayoutsAndHermiteEffectorFalloff;
var
  Eval: TMotionDesignClonerEvaluator;
  RepHex, RepSpiral: TAvaMotionClonerReport;
begin
  Eval := TMotionDesignClonerEvaluator.Create;
  try
    Eval.LayoutKind := aclkHoneycombHexGrid64;
    RepHex := Eval.EvaluateClonerAndEffectors;
    AssertEquals(64, RepHex.TotalCloneCount);
    AssertTrue(RepHex.AffectedCloneCount > 10);
    AssertTrue(RepHex.PeakEffectorWeight01 > 0.90);
    AssertTrue(RepHex.MaxCloneScale > 1.2);

    Eval.LayoutKind := aclkPhyllotaxisGoldenSpiral64;
    Eval.EffectorMode := aemkRadialVortexRipple;
    RepSpiral := Eval.EvaluateClonerAndEffectors;
    AssertEquals(64, RepSpiral.TotalCloneCount);
    AssertTrue(RepSpiral.MeanElevationLiftM > 0.15);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolMotionDesignCloner.TestClonerBroadcast3dStageSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TMotionDesignClonerEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TMotionDesignClonerEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnClonerBroadcastStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 500);

    Md := TMotionDesignClonerEvaluator.BuildMarkdownReport(Eval.LastReport, Eval);
    AssertTrue(Pos('UCEClonerComponent', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMotionDesignCloner.TestStudioHub153And76thMcpEvaluateAvaMotionClonerTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('motion_design_cloner_effectors', Entry));
  AssertEquals(433, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_ava_motion_cloner","arguments":{"layout":"spiral","effectorMode":"ripple"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(64, PayloadObj.Integers['totalCloneCount']);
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
  RegisterTest(TTestToolMotionDesignCloner);

end.

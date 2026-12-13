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

{ Automated tests for @link(ToolAnimationWarping) (Phase 471 — UE 5.5
  `Animation Warping` Orientation, Stride & Slope Studio, 191 UE Studios). }
unit TestToolAnimationWarping;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAnimationWarping = class(TCastleTestCase)
  published
    procedure TestZeroFootSlideSlopePelvisDropVsUnwarpedSkating;
    procedure TestSlopeLocomotion3dSceneAndMarkdownReport;
    procedure TestStudioHub191And114thMcpEvaluateAnimationWarpingTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAnimationWarping, ToolStudioHub, ToolMcpServer;

procedure TTestToolAnimationWarping.TestZeroFootSlideSlopePelvisDropVsUnwarpedSkating;
var
  Ev: TAnimationWarpingEvaluator;
  RepRamp, RepWalk, RepRaw: TAnimationWarpingReport;
begin
  Ev := TAnimationWarpingEvaluator.Create;
  try
    Ev.LocomotionCase := awcDiagonalSprintSlope22Deg;
    RepRamp := Ev.EvaluateWarpingStack;
    AssertTrue(RepRamp.ResidualFootSlideCmSec < 0.5);
    AssertTrue(RepRamp.PelvisZDropCm < -10.0);

    Ev.LocomotionCase := awcSlowWalkStrideScale055;
    RepWalk := Ev.EvaluateWarpingStack;
    AssertSameValue(0.55, RepWalk.StrideScaleFactor, 0.02);

    Ev.LocomotionCase := awcUnwarpedFootSlideBaseline;
    RepRaw := Ev.EvaluateWarpingStack;
    AssertTrue(RepRaw.ResidualFootSlideCmSec > 40.0);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolAnimationWarping.TestSlopeLocomotion3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TAnimationWarpingEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TAnimationWarpingEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnSlopeLocomotionInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 96);

    Md := TAnimationWarpingEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('AnimNode_OrientationWarping', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAnimationWarping.TestStudioHub191And114thMcpEvaluateAnimationWarpingTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('animation_warping_stride_slope', Entry));
  AssertEquals(471, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_animation_warping","arguments":{"case":"diagonal_ramp"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['residualFootSlideCmSec'] < 0.5);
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
  RegisterTest(TTestToolAnimationWarping);

end.

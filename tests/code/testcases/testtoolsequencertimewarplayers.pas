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

{ Automated tests for @link(ToolSequencerTimeWarpLayers) (Phase 448 —
  Sequencer Additive `Animation Layers`, `Time Warp` Play-Rate Curve & 3D
  `Motion Trail` Studio, `168` UE Studios & `91` MCP Tools). }
unit TestToolSequencerTimeWarpLayers;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSequencerTimeWarpLayers = class(TCastleTestCase)
  published
    procedure TestBulletTimePlayRateDilationAndAdditiveArcLift;
    procedure TestMotionTrail3dArcSceneAndMarkdownReport;
    procedure TestStudioHub168And91stMcpBlendSequencerAnimTimewarpTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSequencerTimeWarpLayers, ToolStudioHub, ToolMcpServer;

procedure TTestToolSequencerTimeWarpLayers.TestBulletTimePlayRateDilationAndAdditiveArcLift;
var
  Eval: TSequencerTimeWarpLayersEvaluator;
  RepAdd, RepBase: TSequencerTimeWarpReport;
begin
  Eval := TSequencerTimeWarpLayersEvaluator.Create;
  try
    Eval.TimeWarpPreset := stwpImpactBulletTimeSlowMo;
    Eval.AdditiveLayerEnabled := True;
    RepAdd := Eval.EvaluateSequencerTimeWarp;
    AssertTrue(RepAdd.MinPlayRateDilation < 0.25);
    AssertTrue(RepAdd.MaxPlayRateDilation > 1.40);
    AssertEquals(3, RepAdd.ActiveLayerCount);

    Eval.AdditiveLayerEnabled := False;
    RepBase := Eval.EvaluateSequencerTimeWarp;
    AssertTrue(RepAdd.PeakWristArcHeightM > RepBase.PeakWristArcHeightM + 0.30);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolSequencerTimeWarpLayers.TestMotionTrail3dArcSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TSequencerTimeWarpLayersEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TSequencerTimeWarpLayersEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnMotionTrailArcInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 200);

    Md := TSequencerTimeWarpLayersEvaluator.BuildMarkdownReport(Eval.LastReport, Eval);
    AssertTrue(Pos('UMovieSceneTimeWarpGetter', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSequencerTimeWarpLayers.TestStudioHub168And91stMcpBlendSequencerAnimTimewarpTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('sequencer_anim_layer_timewarp', Entry));
  AssertEquals(448, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_blend_sequencer_anim_timewarp","arguments":{"preset":"bullet_time","additiveLayer":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(3, PayloadObj.Integers['activeLayerCount']);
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
  RegisterTest(TTestToolSequencerTimeWarpLayers);

end.

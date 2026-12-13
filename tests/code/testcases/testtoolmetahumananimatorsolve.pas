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

{ Automated tests for @link(ToolMetaHumanAnimatorSolve) (Phase 462 — UE 5.5
  `MetaHuman Animator` & Audio `Speech2Face` Solver Studio, 182 UE Studios). }
unit TestToolMetaHumanAnimatorSolve;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMetaHumanAnimatorSolve = class(TCastleTestCase)
  published
    procedure TestStereoHmcSubHalfMmAccuracyAndAudioSpeech2FaceSpeed;
    procedure TestCaptureRig3dSceneAndMarkdownReport;
    procedure TestStudioHub182And105thMcpSolveMetaHumanAnimatorCaptureTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolMetaHumanAnimatorSolve, ToolStudioHub, ToolMcpServer;

procedure TTestToolMetaHumanAnimatorSolve.TestStereoHmcSubHalfMmAccuracyAndAudioSpeech2FaceSpeed;
var
  Slv: TMetaHumanAnimatorSolver;
  RepHmc, RepAudio, RepWeb: TMetaHumanAnimatorReport;
begin
  Slv := TMetaHumanAnimatorSolver.Create;
  try
    Slv.Source := mhsStereoHmcDepthCapture;
    RepHmc := Slv.SolvePerformance;
    AssertTrue(RepHmc.OverallLandmarkRmseMm < 0.45);
    AssertTrue(RepHmc.HeadStabilizationLock);

    Slv.Source := mhsAudioSpeech2FaceRealtime;
    RepAudio := Slv.SolvePerformance;
    AssertTrue(RepAudio.SolveSpeedRealtimeX > 100.0);
    AssertTrue(RepAudio.TongueArticulationPct > 95.0);

    Slv.Source := mhsMonoWebcamVideoTrack;
    RepWeb := Slv.SolvePerformance;
    AssertTrue(RepHmc.OverallLandmarkRmseMm < RepWeb.OverallLandmarkRmseMm);
  finally
    FreeAndNil(Slv);
  end;
end;

procedure TTestToolMetaHumanAnimatorSolve.TestCaptureRig3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Slv: TMetaHumanAnimatorSolver;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Slv := TMetaHumanAnimatorSolver.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Slv.SpawnCaptureRigInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TMetaHumanAnimatorSolver.BuildMarkdownReport(Slv.LastReport, Slv);
    AssertTrue(Pos('UMetaHumanPerformance', Md) > 0);
  finally
    FreeAndNil(Slv);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMetaHumanAnimatorSolve.TestStudioHub182And105thMcpSolveMetaHumanAnimatorCaptureTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('metahuman_animator_depth_solve', Entry));
  AssertEquals(462, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_solve_metahuman_animator_capture","arguments":{"source":"audio_speech2face"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['solveSpeedRealtimeX'] > 100.0);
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
  RegisterTest(TTestToolMetaHumanAnimatorSolve);

end.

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

{ Automated tests for @link(ToolAudioMotorSimRpm) (Phase 476 — UE 5.5
  `AudioMotorSim` & `MetaSound` 6-Speed Granular RPM Studio, 196 UE Studios). }
unit TestToolAudioMotorSimRpm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAudioMotorSimRpm = class(TCastleTestCase)
  published
    procedure TestSixSpeedGranularRpmTurboAndRevMatchDownshiftBlip;
    procedure TestDynoExhaust3dSceneAndMarkdownReport;
    procedure TestStudioHub196And119thMcpSynthesizeAudioMotorRpmTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAudioMotorSimRpm, ToolStudioHub, ToolMcpServer;

procedure TTestToolAudioMotorSimRpm.TestSixSpeedGranularRpmTurboAndRevMatchDownshiftBlip;
var
  Syn: TAudioMotorSimRpmSynthesizer;
  RepWot, RepBlip, RepLoop: TAudioMotorSimRpmReport;
begin
  Syn := TAudioMotorSimRpmSynthesizer.Create;
  try
    Syn.Profile := amdFullThrottleUpshiftTurbo;
    RepWot := Syn.SynthesizeMotorAcousticState;
    AssertTrue(RepWot.TurboBoostPsi > 15.0);
    AssertTrue(RepWot.FormantArtifactDistortionDb < -35.0);

    Syn.Profile := amdHeelToeDownshiftRevBlip;
    RepBlip := Syn.SynthesizeMotorAcousticState;
    AssertTrue(RepBlip.RevMatchThrottleBlipPct > 50.0);
    AssertTrue(RepBlip.ExhaustOverrunCrackleRateHz > 10.0);

    Syn.Profile := amdStaticPitchShiftLoopBaseline;
    RepLoop := Syn.SynthesizeMotorAcousticState;
    AssertTrue(RepWot.FormantArtifactDistortionDb < RepLoop.FormantArtifactDistortionDb - 25.0);
  finally
    FreeAndNil(Syn);
  end;
end;

procedure TTestToolAudioMotorSimRpm.TestDynoExhaust3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Syn: TAudioMotorSimRpmSynthesizer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Syn := TAudioMotorSimRpmSynthesizer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Syn.SpawnDynoExhaustRigInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TAudioMotorSimRpmSynthesizer.BuildMarkdownReport(Syn.LastReport, Syn);
    AssertTrue(Pos('UAudioMotorModelComponent', Md) > 0);
  finally
    FreeAndNil(Syn);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAudioMotorSimRpm.TestStudioHub196And119thMcpSynthesizeAudioMotorRpmTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('audio_motor_sim_granular_rpm', Entry));
  AssertEquals(476, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_synthesize_audio_motor_rpm","arguments":{"profile":"downshift_blip"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['revMatchThrottleBlipPct'] > 50.0);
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
  RegisterTest(TTestToolAudioMotorSimRpm);

end.

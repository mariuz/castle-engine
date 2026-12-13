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

{ Automated tests for @link(ToolAudioInsightsModulation) (Phase 444 — `Audio
  Insights` Voice Profiler & `Audio Modulation` `USoundControlBusMix` Matrix
  Studio, `164` UE Studios & `87` MCP Tools). }
unit TestToolAudioInsightsModulation;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAudioInsightsModulation = class(TCastleTestCase)
  published
    procedure TestControlBusMixLogarithmicLpfAndVoiceVirtualization;
    procedure TestAudioEmitter3dSceneAndMarkdownReport;
    procedure TestStudioHub164And87thMcpModulateAudioControlBusesTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAudioInsightsModulation, ToolStudioHub, ToolMcpServer;

procedure TTestToolAudioInsightsModulation.TestControlBusMixLogarithmicLpfAndVoiceVirtualization;
var
  Eval: TAudioInsightsModulationEvaluator;
  RepSub, RepExp: TAudioInsightsModulationReport;
begin
  Eval := TAudioInsightsModulationEvaluator.Create;
  try
    Eval.ActiveMix := ammpUnderwaterSubmersionMuffle;
    Eval.MaxPhysicalVoiceCap := 4;
    RepSub := Eval.EvaluateAudioInsightsFrame;
    AssertEquals(4, RepSub.PhysicalRenderedVoices);
    AssertEquals(4, RepSub.VirtualizedLoopVoices);
    AssertTrue(RepSub.FinalMasterLpfCutoffHz < 500.0);

    Eval.ActiveMix := ammpExplorationClearDynamicMix;
    RepExp := Eval.EvaluateAudioInsightsFrame;
    AssertSameValue(20000.0, RepExp.FinalMasterLpfCutoffHz, 1.0);
  finally
    FreeAndNil(Eval);
  end;
end;

procedure TTestToolAudioInsightsModulation.TestAudioEmitter3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Eval: TAudioInsightsModulationEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Eval := TAudioInsightsModulationEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Eval.SpawnAudioEmitterStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 80);

    Md := TAudioInsightsModulationEvaluator.BuildMarkdownReport(Eval.LastReport, Eval);
    AssertTrue(Pos('USoundControlBusMix', Md) > 0);
  finally
    FreeAndNil(Eval);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAudioInsightsModulation.TestStudioHub164And87thMcpModulateAudioControlBusesTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('audio_insights_modulation_matrix', Entry));
  AssertEquals(444, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_modulate_audio_control_buses","arguments":{"mix":"underwater","maxPhysicalVoices":5}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(5, PayloadObj.Integers['physicalRenderedVoices']);
        AssertEquals(3, PayloadObj.Integers['virtualizedLoopVoices']);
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
  RegisterTest(TTestToolAudioInsightsModulation);

end.

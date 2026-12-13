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

{ Automated tests for @link(ToolDaySequenceVault) (Phase 461 — UE 5.5
  `Day Sequence` & `CelestialVault` Spatial Modifier Studio, 181 UE Studios). }
unit TestToolDaySequenceVault;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolDaySequenceVault = class(TCastleTestCase)
  published
    procedure TestMidnightStarDomeVsSpatialModifierPriorityOverrides;
    procedure TestCelestialDome3dSceneAndMarkdownReport;
    procedure TestStudioHub181And104thMcpEvaluateDaySequenceVaultTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolDaySequenceVault, ToolStudioHub, ToolMcpServer;

procedure TTestToolDaySequenceVault.TestMidnightStarDomeVsSpatialModifierPriorityOverrides;
var
  Vlt: TDaySequenceCelestialVault;
  RepMid, RepSwamp, RepShrine: TDaySequenceVaultReport;
begin
  Vlt := TDaySequenceCelestialVault.Create;
  try
    Vlt.Scenario := dssOverworldMidnightVault;
    RepMid := Vlt.EvaluateVault;
    AssertTrue(RepMid.VisibleCatalogStars > 1000);
    AssertTrue(RepMid.SolarAltitudeDeg < -10.0);

    Vlt.Scenario := dssSwampModifierDuskBlend;
    RepSwamp := Vlt.EvaluateVault;
    AssertEquals('DSM_SunkenSwamp_PerpetualDusk', RepSwamp.DominantModifierName);
    AssertTrue(RepSwamp.DirectionalSunLux > RepMid.DirectionalSunLux);

    Vlt.Scenario := dssSolarShrineGoldenHour;
    RepShrine := Vlt.EvaluateVault;
    AssertEquals('DSM_SolarShrine_GoldenHour', RepShrine.DominantModifierName);
    AssertTrue(RepShrine.DirectionalSunLux > 40000.0);
    AssertEquals(0, RepShrine.VisibleCatalogStars);
  finally
    FreeAndNil(Vlt);
  end;
end;

procedure TTestToolDaySequenceVault.TestCelestialDome3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Vlt: TDaySequenceCelestialVault;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Vlt := TDaySequenceCelestialVault.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Vlt.SpawnCelestialDomeInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TDaySequenceCelestialVault.BuildMarkdownReport(Vlt.LastReport, Vlt);
    AssertTrue(Pos('UDaySequenceModifierComponent', Md) > 0);
  finally
    FreeAndNil(Vlt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolDaySequenceVault.TestStudioHub181And104thMcpEvaluateDaySequenceVaultTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('day_sequence_celestial_vault', Entry));
  AssertEquals(461, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_evaluate_day_sequence_vault","arguments":{"scenario":"solar_shrine"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['directionalSunLux'] > 40000.0);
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
  RegisterTest(TTestToolDaySequenceVault);

end.

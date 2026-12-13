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

{ Automated tests for @link(ToolModelingCageBaker) (Phase 456 — UE 5.5
  Modeling Mode `UBakeMeshAttributeMapsTool` Cage Map Baker Studio, `176` UE
  Studios & `99` MCP Tools). }
unit TestToolModelingCageBaker;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolModelingCageBaker = class(TCastleTestCase)
  published
    procedure TestOptimalCageZeroRayMissVsTightCageArtifactsAnd4KBentNormal;
    procedure TestCageEnvelope3dSceneAndMarkdownReport;
    procedure TestStudioHub176And99thMcpBakeHighToLowCageMapsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolModelingCageBaker, ToolStudioHub, ToolMcpServer;

procedure TTestToolModelingCageBaker.TestOptimalCageZeroRayMissVsTightCageArtifactsAnd4KBentNormal;
var
  Bkr: TModelingCageAttributeBaker;
  RepOpt, RepTight, Rep4K: TModelingCageBakeReport;
begin
  Bkr := TModelingCageAttributeBaker.Create;
  try
    Bkr.Preset := cbpOptimalInflatedCage35mm;
    RepOpt := Bkr.BakeHighToLowMaps;
    AssertSameValue(0.0, RepOpt.RayMissArtifactPct, 0.01);
    AssertEquals(4, RepOpt.BakedMapCount);

    Bkr.Preset := cbpUnderExtrudedTightCage4mm;
    RepTight := Bkr.BakeHighToLowMaps;
    AssertTrue(RepTight.RayMissArtifactPct > 5.0);

    Bkr.Preset := cbpUltra4KBentNormal64Rays;
    Rep4K := Bkr.BakeHighToLowMaps;
    AssertEquals(4096, Bkr.GetBakedMap(3).ResolutionPx);
    AssertEquals(64, Bkr.GetBakedMap(3).SamplesPerTexel);
    AssertTrue(Rep4K.TotalBakeTimeMs > RepOpt.TotalBakeTimeMs);
  finally
    FreeAndNil(Bkr);
  end;
end;

procedure TTestToolModelingCageBaker.TestCageEnvelope3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Bkr: TModelingCageAttributeBaker;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Bkr := TModelingCageAttributeBaker.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Bkr.SpawnCageEnvelopeInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 80);

    Md := TModelingCageAttributeBaker.BuildMarkdownReport(Bkr.LastReport, Bkr);
    AssertTrue(Pos('FMeshMapBaker', Md) > 0);
  finally
    FreeAndNil(Bkr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolModelingCageBaker.TestStudioHub176And99thMcpBakeHighToLowCageMapsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('modeling_cage_attribute_baker', Entry));
  AssertEquals(456, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_bake_high_to_low_cage_maps","arguments":{"preset":"optimal_cage"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertSameValue(0.0, PayloadObj.Floats['rayMissArtifactPct'], 0.01);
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
  RegisterTest(TTestToolModelingCageBaker);

end.

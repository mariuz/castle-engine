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

{ Automated tests for @link(ToolPcgBiomeCore) (Phase 413 — PCG Biome Core &
  Hierarchical Ecotone Grid Generator, `133` UE Studios & `56` MCP Tools). }
unit TestToolPcgBiomeCore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPcgBiomeCore = class(TCastleTestCase)
  published
    procedure TestPriorityOrderedBiomeWeightsPartitionOfUnityAndEcotones;
    procedure TestHierarchical64m16m4mSelfPruningAndShowcaseScene;
    procedure TestStudioHub133And56thMcpGeneratePcgBiomeCoreTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPcgBiomeCore, ToolStudioHub, ToolMcpServer;

procedure TTestToolPcgBiomeCore.TestPriorityOrderedBiomeWeightsPartitionOfUnityAndEcotones;
var
  Gen: TPcgBiomeCoreGenerator;
  SampVolc, SampAny: TPcgBiomeWeightSample;
  SumW: Single;
  B: TPcgBiomeKind;
  RepCrisp, RepWide: TPcgBiomeCoreReport;
begin
  Gen := TPcgBiomeCoreGenerator.Create;
  try
    { Weight vector sums strictly to 1.0 everywhere }
    SampAny := Gen.EvaluateBiomeWeightsAtXZ(-12.5, 8.2);
    SumW := 0.0;
    for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
    begin
      AssertTrue(SampAny.Weights[B] >= 0.0);
      SumW := SumW + SampAny.Weights[B];
    end;
    AssertSameValue(1.0, SumW, 1e-4);

    { Volcanic Priority 40 overrides crater center near (+18, -14) }
    SampVolc := Gen.EvaluateBiomeWeightsAtXZ(18.0, -14.0);
    AssertTrue(SampVolc.DominantBiome = pbkVolcanicObsidianClearing);
    AssertTrue(SampVolc.Weights[pbkVolcanicObsidianClearing] > 0.75);

    { Wider ecotone scale produces strictly more blended transition cells than crisp }
    Gen.EcotoneWidthScale := 0.45;
    RepCrisp := Gen.ExecuteHierarchicalBiomeGraph;
    Gen.EcotoneWidthScale := 1.85;
    RepWide := Gen.ExecuteHierarchicalBiomeGraph;
    AssertTrue(RepWide.EcotoneSampleRatioPercent > RepCrisp.EcotoneSampleRatioPercent);
  finally
    FreeAndNil(Gen);
  end;
end;

procedure TTestToolPcgBiomeCore.TestHierarchical64m16m4mSelfPruningAndShowcaseScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Gen: TPcgBiomeCoreGenerator;
  Rep: TPcgBiomeCoreReport;
  I, J: Integer;
  Dist, MinAllow: Single;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Gen := TPcgBiomeCoreGenerator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Rep := Gen.ExecuteHierarchicalBiomeGraph;
    AssertTrue(Rep.Grid64mCanopyCount > 0);
    AssertTrue(Rep.Grid16mUnderstoryCount > 0);
    AssertTrue(Rep.Grid4mGroundcoverCount > 0);
    AssertTrue(Rep.ParentTierPrunedCount > 0);
    AssertEquals(Rep.TotalPointsSpawned,
      Rep.Grid64mCanopyCount + Rep.Grid16mUnderstoryCount + Rep.Grid4mGroundcoverCount);

    { Zero pairwise exclusion violations across all 3 hierarchical tiers! }
    for I := 0 to High(Gen.Points) do
      for J := I + 1 to High(Gen.Points) do
      begin
        Dist := Hypot(Gen.Points[I].Position.X - Gen.Points[J].Position.X,
                      Gen.Points[I].Position.Z - Gen.Points[J].Position.Z);
        MinAllow := Gen.Points[I].ExclusionRadiusM + Gen.Points[J].ExclusionRadiusM - 1e-3;
        AssertTrue(Dist >= MinAllow);
      end;

    Scene := Gen.SpawnBiomeShowcaseInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    Md := TPcgBiomeCoreGenerator.BuildMarkdownReport(Rep);
    AssertTrue(Pos('UPCGBiomeCore', Md) > 0);
  finally
    FreeAndNil(Gen);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPcgBiomeCore.TestStudioHub133And56thMcpGeneratePcgBiomeCoreTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pcg_biome_core', Entry));
  AssertEquals(413, Entry.PhaseNumber);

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
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;
    AssertTrue(Pos('cge_generate_pcg_biome_core', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_generate_pcg_biome_core","arguments":{"seed":2026,"ecotoneScale":1.25}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertTrue(PayloadObj.Integers['totalPointsSpawned'] > 50);
        AssertTrue(PayloadObj.Integers['parentTierPrunedCount'] > 0);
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
  RegisterTest(TTestToolPcgBiomeCore);
end.

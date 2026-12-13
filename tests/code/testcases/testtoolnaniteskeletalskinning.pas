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

{ Automated tests for @link(ToolNaniteSkeletalSkinning) (Phase 453 — UE 5.5
  `Nanite Skeletal Mesh` `FNaniteSkinningSceneExtension` Studio, `173` UE
  Studios & `96` MCP Tools). }
unit TestToolNaniteSkeletalSkinning;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolNaniteSkeletalSkinning = class(TCastleTestCase)
  published
    procedure TestUnlimited12WeightsHierarchyCullingAndRigidFastPath;
    procedure TestNaniteSkeletal3dRigSceneAndMarkdownReport;
    procedure TestStudioHub173And96thMcpSkinNaniteSkeletalClustersTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolNaniteSkeletalSkinning, ToolStudioHub, ToolMcpServer;

procedure TTestToolNaniteSkeletalSkinning.TestUnlimited12WeightsHierarchyCullingAndRigidFastPath;
var
  Ev: TNaniteSkeletalSkinningEvaluator;
  RepHero, RepRigid: TNaniteSkeletalSkinningReport;
begin
  Ev := TNaniteSkeletalSkinningEvaluator.Create;
  try
    Ev.Preset := nsspHeroWyvernUnlimited12Weights;
    RepHero := Ev.EvaluateNaniteSkinning;
    AssertEquals(12, Ev.GetBoneGroup(4).MaxInfluencesPerVertex);
    AssertEquals(1, RepHero.AuthoredLodCountNeeded);
    AssertTrue(RepHero.CulledBoneHierarchyPct > 55.0);

    Ev.Preset := nsspRigidArmorZeroSkinFastPath;
    RepRigid := Ev.EvaluateNaniteSkinning;
    AssertTrue(RepRigid.RigidFastPathClusters > RepHero.RigidFastPathClusters);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolNaniteSkeletalSkinning.TestNaniteSkeletal3dRigSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TNaniteSkeletalSkinningEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TNaniteSkeletalSkinningEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnNaniteSkeletalRigInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 180);

    Md := TNaniteSkeletalSkinningEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('FNaniteSkinningSceneExtension', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolNaniteSkeletalSkinning.TestStudioHub173And96thMcpSkinNaniteSkeletalClustersTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('nanite_skeletal_mesh_skinning', Entry));
  AssertEquals(453, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_skin_nanite_skeletal_clusters","arguments":{"preset":"hero_wyvern"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['culledBoneHierarchyPct'] > 55.0);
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
  RegisterTest(TTestToolNaniteSkeletalSkinning);

end.

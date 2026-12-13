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

{ Automated tests for @link(ToolSkeletalMergeAnimSharing) (Phase 472 — UE 5.5
  `Skeletal Merging` & `Animation Sharing` Crowd Studio, 192 UE Studios). }
unit TestToolSkeletalMergeAnimSharing;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSkeletalMergeAnimSharing = class(TCastleTestCase)
  published
    procedure TestMergedMesh87PctDrawReductionAnd12MasterAnimSharing;
    procedure TestMergedCrowd3dSceneAndMarkdownReport;
    procedure TestStudioHub192And115thMcpMergeSkeletalAnimSharingTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSkeletalMergeAnimSharing, ToolStudioHub, ToolMcpServer;

procedure TTestToolSkeletalMergeAnimSharing.TestMergedMesh87PctDrawReductionAnd12MasterAnimSharing;
var
  Con: TSkeletalMergeAnimSharingConsolidator;
  RepOpt, RepLdr, RepNaive: TSkeletalMergeSharingReport;
begin
  Con := TSkeletalMergeAnimSharingConsolidator.Create;
  try
    Con.Mode := scmMergedMeshPlusAnimSharing;
    RepOpt := Con.ConsolidateCrowd;
    AssertEquals(240, RepOpt.SkinnedDrawCallsPerFrame);
    AssertEquals(12, RepOpt.EvaluatedAnimInstances);
    AssertTrue(RepOpt.DrawCallSavingsPct > 85.0);

    Con.Mode := scmLeaderPoseModularParts;
    RepLdr := Con.ConsolidateCrowd;
    AssertEquals(1920, RepLdr.SkinnedDrawCallsPerFrame);

    Con.Mode := scmUnmergedPerPawnAnimBp;
    RepNaive := Con.ConsolidateCrowd;
    AssertTrue(RepOpt.TotalSkeletalCpuMs < RepNaive.TotalSkeletalCpuMs * 0.1);
  finally
    FreeAndNil(Con);
  end;
end;

procedure TTestToolSkeletalMergeAnimSharing.TestMergedCrowd3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Con: TSkeletalMergeAnimSharingConsolidator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Con := TSkeletalMergeAnimSharingConsolidator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Con.SpawnMergedCrowdInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 200);

    Md := TSkeletalMergeAnimSharingConsolidator.BuildMarkdownReport(Con.LastReport, Con);
    AssertTrue(Pos('UAnimationSharingManager', Md) > 0);
  finally
    FreeAndNil(Con);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSkeletalMergeAnimSharing.TestStudioHub192And115thMcpMergeSkeletalAnimSharingTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('skeletal_mesh_merge_anim_sharing', Entry));
  AssertEquals(472, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_merge_skeletal_anim_sharing","arguments":{"mode":"merged_sharing"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(12, PayloadObj.Integers['evaluatedAnimInstances']);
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
  RegisterTest(TTestToolSkeletalMergeAnimSharing);

end.

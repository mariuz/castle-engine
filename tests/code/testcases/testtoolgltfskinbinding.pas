{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Automated tests for Phase 403 Direct glTF / X3D TSkinNode & TCastleScene
  Bone Hierarchy & Animation Clip Binding (ToolGltfSkinBinding, 123-Studio Hub,
  and 46th MCP tool cge_bind_gltf_skin_skeleton). }
unit TestToolGltfSkinBinding;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, CastleTester;

type
  TTestToolGltfSkinBinding = class(TCastleTestCase)
  published
    procedure TestProceduralGltfSkinNodeExtractionWeightsAndTimeSensors;
    procedure TestFourStudioLiveBindingAnimBpIkRetargetPhAtAndSockets;
    procedure TestUnified123StudioHubAnd46thMcpGltfSkinBindingTool;
  end;

implementation

uses
  FpJson, JsonParser,
  CastleVectors, CastleTransform, CastleScene, CastleViewport, X3DNodes,
  CastleAnimBlueprint, CastleIkRetargeter, CastlePhysicsAsset, CastleMeshEditor,
  ToolGltfSkinBinding, ToolStudioHub, ToolMcpServer;

procedure TTestToolGltfSkinBinding.TestProceduralGltfSkinNodeExtractionWeightsAndTimeSensors;
var
  OwnerComp: TComponent;
  Scene: TCastleScene;
  Rep: TGltfSkinInspectionReport;
begin
  OwnerComp := TComponent.Create(nil);
  try
    Scene := TGltfSkinSceneBinder.BuildProceduralGltfSkinnedHumanoidScene(
      OwnerComp, 'SK_TestPaladin', 1.25);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.RootNode <> nil);

    AssertTrue(TGltfSkinSceneBinder.InspectSceneSkinAndClips(Scene, Rep));
    AssertTrue(Rep.HasSkinNode);
    AssertEquals('SK_TestPaladin', Rep.SceneName);
    AssertEquals('Skin_PaladinHumanoid', Rep.SkinNodeName);
    AssertEquals(16, Length(Rep.Joints));
    AssertEquals(7, Rep.MappedChainCount);

    { Root Pelvis scaled by 1.25 -> 0.96 * 1.25 = 1.20m }
    AssertEquals('Pelvis', Rep.Joints[0].JointName);
    AssertEquals(-1, Rep.Joints[0].ParentJointIndex);
    AssertSameValue(1.20, Rep.PelvisRestHeightMeters, 0.01);

    { Hierarchy parent links & InverseBindMatrix exactness (< 0.05 mm drift) }
    AssertEquals(0, Rep.Joints[1].ParentJointIndex); { Spine_01 -> Pelvis }
    AssertEquals(2, Rep.Joints[5].ParentJointIndex); { UpperArm_L -> Chest }
    AssertTrue(Rep.MaxInverseBindDriftMm < 0.05);

    { Partition-of-unity skin weights (144 vertices, 0 out-of-bounds joint indices) }
    AssertEquals(1, Rep.SkinnedShapeCount);
    AssertEquals(144, Rep.SkinnedVertexCount);
    AssertEquals(144, Rep.ValidWeightPartitionVertices);
    AssertEquals(0, Rep.UnnormalizedWeightVertices);
    AssertEquals(0, Rep.OutOfBoundsJointIndexCount);

    { 3 playable TTimeSensorNode animation clips }
    AssertEquals(3, Length(Rep.Clips));
    AssertEquals('Anim_Idle_Breathe', Rep.Clips[0].ClipName);
    AssertEquals('Anim_Walk_Stride', Rep.Clips[1].ClipName);
    AssertEquals('Anim_Halberd_Slash', Rep.Clips[2].ClipName);
    AssertTrue(Scene.AnimationsList.IndexOf('Anim_Walk_Stride') >= 0);
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGltfSkinBinding.TestFourStudioLiveBindingAnimBpIkRetargetPhAtAndSockets;
var
  DesignOwner: TComponent;
  VP: TCastleViewport;
  Scene: TCastleScene;
  Rep: TGltfSkinInspectionReport;
  Bind: TGltfSkinBindSummary;
  PhAt: TCastlePhysicsAsset;
  MeshAsset: TCastleMeshEditorAsset;
  Retargeter: TCastleIkRetargeter;
  SkinNode: TSkinNode;
  ThighTf: TTransformNode;
  JsonStr, MdStr: String;
begin
  DesignOwner := TComponent.Create(nil);
  try
    VP := TCastleViewport.Create(DesignOwner);
    VP.Name := 'MainViewport';

    Scene := TGltfSkinSceneBinder.SpawnFullBoundCharacterPipelineInDesign(
      VP, DesignOwner, Rep, Bind, 1.25);
    AssertTrue(Scene <> nil);

    { 1. AnimBlueprint synced 3 clips & drove live TSkinNode joint rotations }
    AssertEquals(3, Bind.AnimBpSyncedClips);
    AssertTrue(Bind.AnimBpLiveJointsDriven >= 14);
    SkinNode := TGltfSkinSceneBinder.FindFirstSkinNode(Scene.RootNode);
    AssertTrue(SkinNode <> nil);
    ThighTf := SkinNode.FdJoints[11] as TTransformNode;
    AssertTrue('AnimBP pose wrote live axis-angle rotation onto Thigh_L',
      Abs(ThighTf.Rotation.W) > 0.001);

    { 2. IKRetargeter mapped all 7 chains & scaled stride to 1.25x }
    AssertEquals(7, Bind.IkRetargetMappedChains);
    AssertSameValue(1.25, Bind.IkRetargetStrideScale, 0.02);
    Retargeter := DesignOwner.FindComponent('RTG_GltfLiveBound') as TCastleIkRetargeter;
    AssertTrue(Retargeter <> nil);
    AssertSameValue(1.25, Retargeter.GlobalStrideScale, 0.02);

    { 3. PhAT auto-generated >= 14 bodies and >= 13 parent-child constraints }
    AssertTrue(Bind.PhAtGeneratedBodies >= 14);
    AssertTrue(Bind.PhAtGeneratedConstraints >= 13);
    PhAt := DesignOwner.FindComponent('PHYS_GltfLiveBound') as TCastlePhysicsAsset;
    AssertTrue(PhAt <> nil);
    AssertTrue(PhAt.FindBodyIndex('Pelvis') >= 0);
    AssertTrue(PhAt.FindBodyIndex('Head') >= 0);
    PhAt.StepSimulation(1.0 / 60.0);

    { 4. MeshEditor bound all 4 canonical USkeletalMeshSockets }
    AssertEquals(4, Bind.MeshGeneratedSockets);
    MeshAsset := DesignOwner.FindComponent('SKM_GltfLiveSockets') as TCastleMeshEditorAsset;
    AssertTrue(MeshAsset <> nil);
    AssertTrue(MeshAsset.IsSkeletalMesh);
    AssertTrue(MeshAsset.FindSocketIndex('Socket_Hand_R_Weapon') >= 0);
    AssertTrue(MeshAsset.FindSocketIndex('Socket_Head_Helm') >= 0);

    JsonStr := TGltfSkinSceneBinder.ExportBindingJson(Rep, Bind);
    AssertTrue(Pos('"Skin_PaladinHumanoid"', JsonStr) > 0);
    MdStr := TGltfSkinSceneBinder.BuildMarkdownReport(Rep, Bind);
    AssertTrue(Pos('4-Studio Live', MdStr) > 0);
  finally
    FreeAndNil(DesignOwner);
  end;
end;

procedure TTestToolGltfSkinBinding.TestUnified123StudioHubAnd46thMcpGltfSkinBindingTool;
var
  Entry: TStudioCatalogEntry;
  DesignOwner: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  JsonData: TJSONData;
  ToolsArr: TJSONArray;
begin
  AssertEquals(183, TStudioHubManager.StudioCount);
  AssertTrue(TStudioHubManager.FindStudioById('gltf_skin_binding', Entry));
  AssertEquals(403, Entry.PhaseNumber);

  DesignOwner := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(DesignOwner);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := DesignOwner;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    JsonData := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(JsonData).Objects['result'].Arrays['tools'];
      AssertEquals(106, ToolsArr.Count);
    finally
      FreeAndNil(JsonData);
    end;
    AssertTrue(Pos('cge_bind_gltf_skin_skeleton', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_bind_gltf_skin_skeleton","arguments":{"action":"spawn_and_bind","scaleFactor":1.15}}}');
    AssertTrue(Pos('Skin_PaladinHumanoid', CallResp) > 0);
    AssertTrue(Pos('phAtGeneratedBodies', CallResp) > 0);
  finally
    FreeAndNil(Server);
    FreeAndNil(DesignOwner);
  end;
end;

initialization
  RegisterTest(TTestToolGltfSkinBinding);
end.

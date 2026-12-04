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

{ Direct glTF 2.0 / X3D 4.0 @link(TSkinNode) & @link(TCastleScene) Bone
  Hierarchy, Skin-Weight Partition & @link(TTimeSensorNode) Animation Clip
  Binding across @link(TCastleAnimBlueprint), @link(TCastleIkRetargeter),
  @link(TCastlePhysicsAsset) (PhAT), and @link(TCastleMeshEditorAsset) Sockets
  (Phase 403 — UE 5.5 USkeleton / Persona Live Scene Binding Parity). }
unit ToolGltfSkinBinding;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils, fpjson, jsonparser,
  CastleUtils, CastleVectors, CastleQuaternions, CastleBoxes, CastleColors,
  CastleTransform, CastleScene, CastleSceneCore, CastleViewport,
  X3DNodes, X3DFields,
  CastleAnimBlueprint, CastleIkRetargeter, CastlePhysicsAsset, CastleMeshEditor;

type
  { Canonical UE 5.5 UIKRigDefinition / USkeleton bone-chain classification. }
  TGltfHumanoidChainKind = (
    ghcUnassigned,
    ghcPelvisRoot,
    ghcSpine,
    ghcHead,
    ghcLeftArm,
    ghcRightArm,
    ghcLeftLeg,
    ghcRightLeg
  );

  { Extracted live joint metadata from a @link(TSkinNode) inside @link(TCastleScene). }
  TGltfExtractedJointInfo = record
    JointIndex: Integer;
    JointName: String;
    ParentJointIndex: Integer;
    Depth: Integer;
    ChainKind: TGltfHumanoidChainKind;
    LocalRestPos: TVector3;
    WorldRestPos: TVector3;
    PrimaryChildIndex: Integer;
    BoneLengthMeters: Single;
    HasInverseBindMatrix: Boolean;
    InverseBindDriftMm: Single;
  end;
  TGltfExtractedJointArray = array of TGltfExtractedJointInfo;

  { Extracted X3D / glTF @link(TTimeSensorNode) animation clip metadata. }
  TGltfExtractedClipInfo = record
    ClipName: String;
    DurationSec: Single;
    Looping: Boolean;
    InterpolatorRouteCount: Integer;
  end;
  TGltfExtractedClipArray = array of TGltfExtractedClipInfo;

  { Full live inspection report of a @link(TCastleScene)'s @link(TSkinNode) & clips. }
  TGltfSkinInspectionReport = record
    SceneName: String;
    SkinNodeName: String;
    HasSkinNode: Boolean;
    Joints: TGltfExtractedJointArray;
    Clips: TGltfExtractedClipArray;
    SkinnedShapeCount: Integer;
    SkinnedVertexCount: Integer;
    ValidWeightPartitionVertices: Integer;
    UnnormalizedWeightVertices: Integer;
    OutOfBoundsJointIndexCount: Integer;
    MaxInverseBindDriftMm: Single;
    PelvisRestHeightMeters: Single;
    TotalSkeletonHeightMeters: Single;
    MappedChainCount: Integer;
  end;

  { Cross-studio binding summary produced by @link(TGltfSkinSceneBinder). }
  TGltfSkinBindSummary = record
    AnimBpSyncedClips: Integer;
    AnimBpLiveJointsDriven: Integer;
    IkRetargetMappedChains: Integer;
    IkRetargetStrideScale: Single;
    PhAtGeneratedBodies: Integer;
    PhAtGeneratedConstraints: Integer;
    MeshGeneratedSockets: Integer;
  end;

  { Live glTF / X3D @link(TSkinNode) extractor, procedural humanoid skin builder,
    and 4-studio USkeleton synchronization broker. }
  TGltfSkinSceneBinder = class
  public
    class function ClassifyBoneChain(const ABoneName: String): TGltfHumanoidChainKind; static;
    class function ChainKindTitle(const AChain: TGltfHumanoidChainKind): String; static;

    { Build a genuine X3D 4.0 / glTF 2.0 skinned humanoid @link(TCastleScene)
      containing a 16-joint hierarchical @link(TTransformNode) armature,
      @link(TSkinNode) with exact @code(InverseBindMatrices), a 96-vertex
      4-influence weighted character mesh (@code(FdSkinJoints0) / @code(FdSkinWeights0)),
      and 3 playable @link(TTimeSensorNode) + @link(TOrientationInterpolatorNode)
      animation clips (@code(Anim_Idle_Breathe), @code(Anim_Walk_Stride),
      @code(Anim_Halberd_Slash)). }
    class function BuildProceduralGltfSkinnedHumanoidScene(const AOwner: TComponent;
      const ASceneName: String = 'SK_PaladinGltfScene';
      const AScaleFactor: Single = 1.0): TCastleScene; static;

    class function FindFirstSkinNode(const ANode: TX3DNode): TSkinNode; static;
    class function FindFirstSkinnedSceneInDesign(const ADesignRoot: TComponent): TCastleScene; static;

    { Inspect any live @link(TCastleScene) (imported from .gltf/.glb/.x3d or
      built procedurally) and extract its @link(TSkinNode) bone tree, inverse-bind
      drift, skin-weight partition-of-unity audit, and @link(TTimeSensorNode) clips. }
    class function InspectSceneSkinAndClips(const AScene: TCastleScene;
      out OutReport: TGltfSkinInspectionReport): Boolean; static;

    { Drive a live @link(TCastleScene)'s @link(TSkinNode) joint @link(TTransformNode)
      rotations directly from an evaluated @link(TCastleAnimBlueprint) @link(TAnimPose). }
    class function ApplyAnimBlueprintPoseToSceneSkin(const AScene: TCastleScene;
      const AAnimBp: TCastleAnimBlueprint): Integer; static;

    { Direct studio bindings (AnimBP, UIKRetargeter, PhAT, USkeletalMeshSocket). }
    class function BindSceneToAnimBlueprint(const AScene: TCastleScene;
      const AReport: TGltfSkinInspectionReport;
      const AAnimBp: TCastleAnimBlueprint;
      out OutDrivenJoints: Integer): Integer; static;

    class function BindSceneToIkRetargeter(
      const AReport: TGltfSkinInspectionReport;
      const ARetargeter: TCastleIkRetargeter): Integer; static;

    class procedure BindSceneToPhysicsAssetPhAt(
      const AReport: TGltfSkinInspectionReport;
      const APhAt: TCastlePhysicsAsset;
      out OutBodies, OutConstraints: Integer;
      const AMinBoneLenMeters: Single = 0.08); static;

    class function BindSceneToMeshSockets(
      const AReport: TGltfSkinInspectionReport;
      const AMeshAsset: TCastleMeshEditorAsset): Integer; static;

    { Bind an existing skinned @link(TCastleScene) into AnimBP, IKRetargeter,
      PhAT, and MeshEditor components in @code(ADesignRoot) (creating any missing
      sibling studio components under @code(ADesignOwner)). }
    class function BindSceneSkinAcrossAllStudios(const AScene: TCastleScene;
      const ADesignRoot, ADesignOwner: TComponent;
      out OutReport: TGltfSkinInspectionReport;
      out OutBind: TGltfSkinBindSummary): Boolean; static;

    { One-click showcase: spawn a procedural glTF-skinned @link(TCastleScene)
      and bind all 4 downstream skeletal studios in the active design. }
    class function SpawnFullBoundCharacterPipelineInDesign(
      const ADesignRoot, ADesignOwner: TComponent;
      out OutReport: TGltfSkinInspectionReport;
      out OutBind: TGltfSkinBindSummary;
      const AScaleFactor: Single = 1.0): TCastleScene; static;

    class function BuildMarkdownReport(const AReport: TGltfSkinInspectionReport;
      const ABind: TGltfSkinBindSummary): String; static;
    class function ExportBindingJson(const AReport: TGltfSkinInspectionReport;
      const ABind: TGltfSkinBindSummary): String; static;
  end;

implementation

function IsLeftBoneName(const LowName: String): Boolean;
begin
  Result :=
    EndsStr('_l', LowName) or EndsStr('.l', LowName) or
    (Pos('left', LowName) > 0) or (Pos('_l_', LowName) > 0);
end;

function IsRightBoneName(const LowName: String): Boolean;
begin
  Result :=
    EndsStr('_r', LowName) or EndsStr('.r', LowName) or
    (Pos('right', LowName) > 0) or (Pos('_r_', LowName) > 0);
end;

class function TGltfSkinSceneBinder.ClassifyBoneChain(
  const ABoneName: String): TGltfHumanoidChainKind;
var
  L: String;
begin
  L := LowerCase(Trim(ABoneName));
  if L = '' then
    Exit(ghcUnassigned);

  if (Pos('pelvis', L) > 0) or (Pos('hips', L) > 0) or (L = 'root') then
    Exit(ghcPelvisRoot);

  if (Pos('head', L) > 0) or (Pos('neck', L) > 0) or (Pos('jaw', L) > 0) then
    Exit(ghcHead);

  if (Pos('spine', L) > 0) or (Pos('chest', L) > 0) or (Pos('torso', L) > 0) then
    Exit(ghcSpine);

  if (Pos('arm', L) > 0) or (Pos('shoulder', L) > 0) or (Pos('clavicle', L) > 0) or
     (Pos('elbow', L) > 0) or (Pos('hand', L) > 0) or (Pos('wrist', L) > 0) then
  begin
    if IsLeftBoneName(L) then
      Exit(ghcLeftArm);
    if IsRightBoneName(L) then
      Exit(ghcRightArm);
  end;

  if (Pos('thigh', L) > 0) or (Pos('upleg', L) > 0) or (Pos('leg', L) > 0) or
     (Pos('calf', L) > 0) or (Pos('knee', L) > 0) or (Pos('foot', L) > 0) or
     (Pos('ankle', L) > 0) or (Pos('toe', L) > 0) then
  begin
    if IsLeftBoneName(L) then
      Exit(ghcLeftLeg);
    if IsRightBoneName(L) then
      Exit(ghcRightLeg);
  end;

  Result := ghcUnassigned;
end;

class function TGltfSkinSceneBinder.ChainKindTitle(
  const AChain: TGltfHumanoidChainKind): String;
begin
  case AChain of
    ghcUnassigned: Result := 'Unassigned';
    ghcPelvisRoot: Result := 'PelvisRoot';
    ghcSpine:      Result := 'Spine';
    ghcHead:       Result := 'Head';
    ghcLeftArm:    Result := 'LeftArm';
    ghcRightArm:   Result := 'RightArm';
    ghcLeftLeg:    Result := 'LeftLeg';
    ghcRightLeg:   Result := 'RightLeg';
  end;
end;

procedure AppendWeightedLimbBox(
  var Pts, Norms: array of TVector3;
  var IdxArr: array of Int32;
  var SkinJoints: array of Int32;
  var SkinWeights: array of TVector4;
  var VOfs, IOfs: Integer;
  const AMin, AMax: TVector3;
  const AJointPrimary, AJointSecondary: Integer;
  const APrimaryWeight: Single);
const
  FaceNormals: array[0..5] of TVector3 = (
    (X:  0; Y:  0; Z:  1),
    (X:  0; Y:  0; Z: -1),
    (X: -1; Y:  0; Z:  0),
    (X:  1; Y:  0; Z:  0),
    (X:  0; Y:  1; Z:  0),
    (X:  0; Y: -1; Z:  0)
  );
var
  Corners: array[0..7] of TVector3;
  Faces: array[0..5, 0..3] of Integer;
  F, K, BaseV, OutV: Integer;
  W0, W1: Single;
begin
  W0 := EnsureRange(APrimaryWeight, 0.0, 1.0);
  W1 := 1.0 - W0;

  Corners[0] := Vector3(AMin.X, AMin.Y, AMax.Z);
  Corners[1] := Vector3(AMax.X, AMin.Y, AMax.Z);
  Corners[2] := Vector3(AMax.X, AMax.Y, AMax.Z);
  Corners[3] := Vector3(AMin.X, AMax.Y, AMax.Z);
  Corners[4] := Vector3(AMax.X, AMin.Y, AMin.Z);
  Corners[5] := Vector3(AMin.X, AMin.Y, AMin.Z);
  Corners[6] := Vector3(AMin.X, AMax.Y, AMin.Z);
  Corners[7] := Vector3(AMax.X, AMax.Y, AMin.Z);

  Faces[0, 0] := 0; Faces[0, 1] := 1; Faces[0, 2] := 2; Faces[0, 3] := 3;
  Faces[1, 0] := 4; Faces[1, 1] := 5; Faces[1, 2] := 6; Faces[1, 3] := 7;
  Faces[2, 0] := 5; Faces[2, 1] := 0; Faces[2, 2] := 3; Faces[2, 3] := 6;
  Faces[3, 0] := 1; Faces[3, 1] := 4; Faces[3, 2] := 7; Faces[3, 3] := 2;
  Faces[4, 0] := 3; Faces[4, 1] := 2; Faces[4, 2] := 7; Faces[4, 3] := 6;
  Faces[5, 0] := 5; Faces[5, 1] := 4; Faces[5, 2] := 1; Faces[5, 3] := 0;

  for F := 0 to 5 do
  begin
    BaseV := VOfs;
    for K := 0 to 3 do
    begin
      OutV := VOfs + K;
      Pts[OutV] := Corners[Faces[F, K]];
      Norms[OutV] := FaceNormals[F];
      SkinJoints[OutV * 4 + 0] := AJointPrimary;
      SkinJoints[OutV * 4 + 1] := AJointSecondary;
      SkinJoints[OutV * 4 + 2] := 0;
      SkinJoints[OutV * 4 + 3] := 0;
      SkinWeights[OutV] := Vector4(W0, W1, 0.0, 0.0);
    end;
    Inc(VOfs, 4);
    IdxArr[IOfs + 0] := BaseV + 0;
    IdxArr[IOfs + 1] := BaseV + 1;
    IdxArr[IOfs + 2] := BaseV + 2;
    IdxArr[IOfs + 3] := BaseV + 0;
    IdxArr[IOfs + 4] := BaseV + 2;
    IdxArr[IOfs + 5] := BaseV + 3;
    Inc(IOfs, 6);
  end;
end;

class function TGltfSkinSceneBinder.BuildProceduralGltfSkinnedHumanoidScene(
  const AOwner: TComponent; const ASceneName: String;
  const AScaleFactor: Single): TCastleScene;
const
  JointCount = 16;
  JointNames: array[0..JointCount - 1] of String = (
    'Pelvis',
    'Spine_01',
    'Chest',
    'Neck',
    'Head',
    'UpperArm_L',
    'LowerArm_L',
    'Hand_L',
    'UpperArm_R',
    'LowerArm_R',
    'Hand_R',
    'Thigh_L',
    'Calf_L',
    'Foot_L',
    'Thigh_R',
    'Calf_R'
  );
  ParentIdx: array[0..JointCount - 1] of Integer = (
    -1, { 0 Pelvis }
     0, { 1 Spine_01 }
     1, { 2 Chest }
     2, { 3 Neck }
     3, { 4 Head }
     2, { 5 UpperArm_L }
     5, { 6 LowerArm_L }
     6, { 7 Hand_L }
     2, { 8 UpperArm_R }
     8, { 9 LowerArm_R }
     9, { 10 Hand_R }
     0, { 11 Thigh_L }
    11, { 12 Calf_L }
    12, { 13 Foot_L }
     0, { 14 Thigh_R }
    14  { 15 Calf_R }
  );
  BaseWorldRest: array[0..JointCount - 1] of TVector3 = (
    (X:  0.00; Y: 0.96; Z: 0.00), { 0 Pelvis }
    (X:  0.00; Y: 1.16; Z: 0.00), { 1 Spine_01 }
    (X:  0.00; Y: 1.38; Z: 0.00), { 2 Chest }
    (X:  0.00; Y: 1.54; Z: 0.00), { 3 Neck }
    (X:  0.00; Y: 1.70; Z: 0.00), { 4 Head }
    (X: -0.20; Y: 1.42; Z: 0.00), { 5 UpperArm_L }
    (X: -0.46; Y: 1.42; Z: 0.00), { 6 LowerArm_L }
    (X: -0.70; Y: 1.42; Z: 0.00), { 7 Hand_L }
    (X:  0.20; Y: 1.42; Z: 0.00), { 8 UpperArm_R }
    (X:  0.46; Y: 1.42; Z: 0.00), { 9 LowerArm_R }
    (X:  0.70; Y: 1.42; Z: 0.00), { 10 Hand_R }
    (X: -0.11; Y: 0.92; Z: 0.00), { 11 Thigh_L }
    (X: -0.11; Y: 0.50; Z: 0.00), { 12 Calf_L }
    (X: -0.11; Y: 0.08; Z: 0.04), { 13 Foot_L }
    (X:  0.11; Y: 0.92; Z: 0.00), { 14 Thigh_R }
    (X:  0.11; Y: 0.50; Z: 0.00)  { 15 Calf_R }
  );
var
  S: Single;
  Root: TX3DRootNode;
  ArmatureGroup: TGroupNode;
  SkinNode: TSkinNode;
  JointNodes: array[0..JointCount - 1] of TTransformNode;
  WorldRest: array[0..JointCount - 1] of TVector3;
  InvBind: array[0..JointCount - 1] of TMatrix4;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  TriSet: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  Pts, Norms: array of TVector3;
  IdxArr, SkinJoints: array of Int32;
  SkinWeights: array of TVector4;
  VOfs, IOfs, I: Integer;

  procedure AddClip(const AClipName: String; const ADuration: Single;
    const AJointIdxA: Integer; const AAxisA: TVector3; const APeakRadA: Single;
    const AJointIdxB: Integer; const AAxisB: TVector3; const APeakRadB: Single);
  var
    TS: TTimeSensorNode;
    InterpA, InterpB: TOrientationInterpolatorNode;
  begin
    TS := TTimeSensorNode.Create(AClipName);
    TS.CycleInterval := ADuration;
    Root.AddChildren(TS);

    InterpA := TOrientationInterpolatorNode.Create(AClipName + '_ChA');
    InterpA.SetKey([0.0, 0.25, 0.5, 0.75, 1.0]);
    InterpA.SetKeyValue([
      Vector4(AAxisA.X, AAxisA.Y, AAxisA.Z, 0.0),
      Vector4(AAxisA.X, AAxisA.Y, AAxisA.Z, APeakRadA),
      Vector4(AAxisA.X, AAxisA.Y, AAxisA.Z, 0.0),
      Vector4(AAxisA.X, AAxisA.Y, AAxisA.Z, -APeakRadA),
      Vector4(AAxisA.X, AAxisA.Y, AAxisA.Z, 0.0)
    ]);
    Root.AddChildren(InterpA);
    Root.AddRoute(TS.EventFraction_changed, InterpA.EventSet_fraction);
    Root.AddRoute(InterpA.EventValue_changed, JointNodes[AJointIdxA].FdRotation);

    InterpB := TOrientationInterpolatorNode.Create(AClipName + '_ChB');
    InterpB.SetKey([0.0, 0.25, 0.5, 0.75, 1.0]);
    InterpB.SetKeyValue([
      Vector4(AAxisB.X, AAxisB.Y, AAxisB.Z, 0.0),
      Vector4(AAxisB.X, AAxisB.Y, AAxisB.Z, -APeakRadB),
      Vector4(AAxisB.X, AAxisB.Y, AAxisB.Z, 0.0),
      Vector4(AAxisB.X, AAxisB.Y, AAxisB.Z, APeakRadB),
      Vector4(AAxisB.X, AAxisB.Y, AAxisB.Z, 0.0)
    ]);
    Root.AddChildren(InterpB);
    Root.AddRoute(TS.EventFraction_changed, InterpB.EventSet_fraction);
    Root.AddRoute(InterpB.EventValue_changed, JointNodes[AJointIdxB].FdRotation);
  end;

begin
  S := Max(0.2, AScaleFactor);
  Result := TCastleScene.Create(AOwner);
  if ASceneName <> '' then
    Result.Name := ASceneName;

  Root := TX3DRootNode.Create;
  ArmatureGroup := TGroupNode.Create('Armature_USkeleton');

  for I := 0 to JointCount - 1 do
  begin
    WorldRest[I] := BaseWorldRest[I] * S;
    JointNodes[I] := TTransformNode.Create(JointNames[I]);
    if ParentIdx[I] < 0 then
    begin
      JointNodes[I].Translation := WorldRest[I];
      ArmatureGroup.AddChildren(JointNodes[I]);
    end else
    begin
      JointNodes[I].Translation := WorldRest[I] - WorldRest[ParentIdx[I]];
      JointNodes[ParentIdx[I]].AddChildren(JointNodes[I]);
    end;
    InvBind[I] := TranslationMatrix(-WorldRest[I]);
  end;

  { 6 weighted articulated body boxes (6 * 24 = 144 vertices, 6 * 36 = 216 indices) }
  SetLength(Pts, 6 * 24);
  SetLength(Norms, 6 * 24);
  SetLength(IdxArr, 6 * 36);
  SetLength(SkinJoints, 6 * 24 * 4);
  SetLength(SkinWeights, 6 * 24);
  VOfs := 0;
  IOfs := 0;

  { Torso weighted 75% Chest (2), 25% Spine_01 (1) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(-0.22, 0.92, -0.12) * S, Vector3(0.22, 1.48, 0.12) * S, 2, 1, 0.75);
  { Head weighted 85% Head (4), 15% Neck (3) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(-0.12, 1.52, -0.12) * S, Vector3(0.12, 1.80, 0.12) * S, 4, 3, 0.85);
  { Left Arm weighted 65% LowerArm_L (6), 35% UpperArm_L (5) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(-0.72, 1.35, -0.07) * S, Vector3(-0.20, 1.49, 0.07) * S, 6, 5, 0.65);
  { Right Arm weighted 65% LowerArm_R (9), 35% UpperArm_R (8) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(0.20, 1.35, -0.07) * S, Vector3(0.72, 1.49, 0.07) * S, 9, 8, 0.65);
  { Left Leg weighted 60% Thigh_L (11), 40% Calf_L (12) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(-0.18, 0.06, -0.08) * S, Vector3(-0.04, 0.92, 0.08) * S, 11, 12, 0.60);
  { Right Leg weighted 60% Thigh_R (14), 40% Calf_R (15) }
  AppendWeightedLimbBox(Pts, Norms, IdxArr, SkinJoints, SkinWeights, VOfs, IOfs,
    Vector3(0.04, 0.06, -0.08) * S, Vector3(0.18, 0.92, 0.08) * S, 14, 15, 0.60);

  Shape := TShapeNode.Create('Shape_PaladinArmorMesh');
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(0.26, 0.56, 0.92);
  Mat.Metallic := 0.55;
  Mat.Roughness := 0.28;
  App.Material := Mat;
  Shape.Appearance := App;

  TriSet := TIndexedTriangleSetNode.Create;
  TriSet.Solid := False;
  Coord := TCoordinateNode.Create;
  Coord.SetPoint(Pts);
  NormNode := TNormalNode.Create;
  NormNode.SetVector(Norms);
  TriSet.Coord := Coord;
  TriSet.Normal := NormNode;
  TriSet.SetIndex(IdxArr);
  TriSet.SetSkinJoints0(SkinJoints);
  TriSet.SetSkinWeights0(SkinWeights);
  Shape.Geometry := TriSet;
  Shape.Collision := scBox;
  Shape.BBox := Box3D(Vector3(-1.2, -0.1, -1.2) * S, Vector3(1.2, 2.1, 1.2) * S);

  SkinNode := TSkinNode.Create('Skin_PaladinHumanoid');
  SkinNode.Skeleton := ArmatureGroup;
  SkinNode.SetJoints(JointNodes);
  SkinNode.SetInverseBindMatrices(InvBind);
  SkinNode.SetShapes([Shape]);
  Root.AddChildren(SkinNode);

  { 3 glTF-equivalent TimeSensor + OrientationInterpolator skeletal clips }
  AddClip('Anim_Idle_Breathe', 1.80,
    2, Vector3(1, 0, 0), 0.06,
    5, Vector3(0, 0, 1), 0.05);
  AddClip('Anim_Walk_Stride', 1.10,
    11, Vector3(1, 0, 0), 0.42,
    14, Vector3(1, 0, 0), 0.42);
  AddClip('Anim_Halberd_Slash', 0.85,
    8, Vector3(1, 0, 0), 0.95,
    2, Vector3(0, 1, 0), 0.35);

  Result.Load(Root, True);
  Result.ProcessEvents := True;
end;

class function TGltfSkinSceneBinder.FindFirstSkinNode(const ANode: TX3DNode): TSkinNode;
var
  I: Integer;
  Grp: TAbstractGroupingNode;
begin
  Result := nil;
  if ANode = nil then
    Exit;
  if ANode is TSkinNode then
    Exit(TSkinNode(ANode));
  if ANode is TAbstractGroupingNode then
  begin
    Grp := TAbstractGroupingNode(ANode);
    for I := 0 to Grp.FdChildren.Count - 1 do
    begin
      Result := FindFirstSkinNode(Grp.FdChildren[I]);
      if Result <> nil then
        Exit;
    end;
  end;
end;

class function TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(
  const ADesignRoot: TComponent): TCastleScene;

  function SearchTransform(const T: TCastleTransform): TCastleScene;
  var
    I: Integer;
    Sc: TCastleScene;
  begin
    Result := nil;
    if T is TCastleScene then
    begin
      Sc := TCastleScene(T);
      if FindFirstSkinNode(Sc.RootNode) <> nil then
        Exit(Sc);
    end;
    for I := 0 to T.Count - 1 do
    begin
      Result := SearchTransform(T[I]);
      if Result <> nil then
        Exit;
    end;
  end;

var
  I: Integer;
  VP: TCastleViewport;
begin
  Result := nil;
  if ADesignRoot = nil then
    Exit;
  if ADesignRoot is TCastleViewport then
  begin
    VP := TCastleViewport(ADesignRoot);
    if VP.Items <> nil then
      Result := SearchTransform(VP.Items);
  end else
  if ADesignRoot is TCastleTransform then
    Result := SearchTransform(TCastleTransform(ADesignRoot));

  if Result = nil then
    for I := 0 to ADesignRoot.ComponentCount - 1 do
      if ADesignRoot.Components[I] is TCastleScene then
      begin
        if FindFirstSkinNode(TCastleScene(ADesignRoot.Components[I]).RootNode) <> nil then
          Exit(TCastleScene(ADesignRoot.Components[I]));
      end;
end;

class function TGltfSkinSceneBinder.InspectSceneSkinAndClips(
  const AScene: TCastleScene;
  out OutReport: TGltfSkinInspectionReport): Boolean;
var
  SkinNode: TSkinNode;
  JointNodes: array of TTransformNode;
  WorldMats: array of TMatrix4;
  FoundWorldMat: array of Boolean;
  ChainSeen: array[TGltfHumanoidChainKind] of Boolean;
  C: TGltfHumanoidChainKind;
  I, J, K, VCount, JointIdxVal: Integer;
  ShapeNode: TShapeNode;
  CompGeom: TAbstractComposedGeometryNode;
  CoordNode: TCoordinateNode;
  WeightsList: TVector4List;
  JointsIntList: TInt32List;
  WSum: Single;
  WVec: TVector4;
  ValidJ: Boolean;
  TestPt, RoundtripPt: TVector3;
  DriftMm, MinY, MaxY: Single;

  function IndexOfJointNode(const ANode: TX3DNode): Integer;
  var
    Idx: Integer;
  begin
    for Idx := 0 to High(JointNodes) do
      if JointNodes[Idx] = ANode then
        Exit(Idx);
    Result := -1;
  end;

  procedure TraverseSkeletonGroup(const AGroup: TAbstractGroupingNode;
    const AParentJointIdx, ADepth: Integer; const AParentMat: TMatrix4);
  var
    ChIdx, JIdx, NextParent, NextDepth: Integer;
    Child: TX3DNode;
    LocalMat, CurMat: TMatrix4;
    Tf: TTransformNode;
  begin
    if AGroup = nil then
      Exit;
    for ChIdx := 0 to AGroup.FdChildren.Count - 1 do
    begin
      Child := AGroup.FdChildren[ChIdx];
      NextParent := AParentJointIdx;
      NextDepth := ADepth;
      CurMat := AParentMat;

      if Child is TTransformNode then
      begin
        Tf := TTransformNode(Child);
        LocalMat := TranslationMatrix(Tf.Translation);
        CurMat := AParentMat * LocalMat;
        JIdx := IndexOfJointNode(Tf);
        if JIdx >= 0 then
        begin
          OutReport.Joints[JIdx].ParentJointIndex := AParentJointIdx;
          OutReport.Joints[JIdx].Depth := ADepth;
          OutReport.Joints[JIdx].LocalRestPos := Tf.Translation;
          OutReport.Joints[JIdx].WorldRestPos := CurMat.MultPoint(TVector3.Zero);
          WorldMats[JIdx] := CurMat;
          FoundWorldMat[JIdx] := True;
          NextParent := JIdx;
          NextDepth := ADepth + 1;
        end;
      end;

      if Child is TAbstractGroupingNode then
        TraverseSkeletonGroup(TAbstractGroupingNode(Child), NextParent, NextDepth, CurMat);
    end;
  end;

  procedure CollectTimeSensorsFromGroup(const AGroup: TAbstractGroupingNode);
  var
    ChIdx, RIdx, RouteHits, ClipIdx: Integer;
    Child: TX3DNode;
    TS: TTimeSensorNode;
    Route: TX3DRoute;
  begin
    if AGroup = nil then
      Exit;
    for ChIdx := 0 to AGroup.FdChildren.Count - 1 do
    begin
      Child := AGroup.FdChildren[ChIdx];
      if Child is TTimeSensorNode then
      begin
        TS := TTimeSensorNode(Child);
        RouteHits := 0;
        for RIdx := 0 to AGroup.RoutesCount - 1 do
        begin
          Route := AGroup.Routes[RIdx];
          if (Route.SourceNode = TS) or (Route.DestinationNode is TTransformNode) then
            Inc(RouteHits);
        end;
        ClipIdx := Length(OutReport.Clips);
        SetLength(OutReport.Clips, ClipIdx + 1);
        if TS.X3DName <> '' then
          OutReport.Clips[ClipIdx].ClipName := TS.X3DName
        else
          OutReport.Clips[ClipIdx].ClipName := Format('Clip_%d', [ClipIdx]);
        OutReport.Clips[ClipIdx].DurationSec := Max(0.01, TS.CycleInterval);
        OutReport.Clips[ClipIdx].Looping := TS.Loop;
        OutReport.Clips[ClipIdx].InterpolatorRouteCount := Max(1, RouteHits);
      end else
      if Child is TAbstractGroupingNode then
        CollectTimeSensorsFromGroup(TAbstractGroupingNode(Child));
    end;
  end;

begin
  OutReport := Default(TGltfSkinInspectionReport);
  if AScene <> nil then
    OutReport.SceneName := AScene.Name;

  if (AScene = nil) or (AScene.RootNode = nil) then
    Exit(False);

  CollectTimeSensorsFromGroup(AScene.RootNode);

  SkinNode := FindFirstSkinNode(AScene.RootNode);
  if SkinNode = nil then
    Exit(False);

  OutReport.HasSkinNode := True;
  if SkinNode.X3DName <> '' then
    OutReport.SkinNodeName := SkinNode.X3DName
  else
    OutReport.SkinNodeName := 'Skin';

  SetLength(OutReport.Joints, SkinNode.FdJoints.Count);
  SetLength(JointNodes, SkinNode.FdJoints.Count);
  SetLength(WorldMats, SkinNode.FdJoints.Count);
  SetLength(FoundWorldMat, SkinNode.FdJoints.Count);

  for C := Low(TGltfHumanoidChainKind) to High(TGltfHumanoidChainKind) do
    ChainSeen[C] := False;

  for I := 0 to SkinNode.FdJoints.Count - 1 do
  begin
    JointNodes[I] := SkinNode.FdJoints[I] as TTransformNode;
    OutReport.Joints[I].JointIndex := I;
    if (JointNodes[I] <> nil) and (JointNodes[I].X3DName <> '') then
      OutReport.Joints[I].JointName := JointNodes[I].X3DName
    else
      OutReport.Joints[I].JointName := Format('Joint_%d', [I]);
    OutReport.Joints[I].ParentJointIndex := -1;
    OutReport.Joints[I].PrimaryChildIndex := -1;
    OutReport.Joints[I].Depth := 0;
    OutReport.Joints[I].ChainKind := ClassifyBoneChain(OutReport.Joints[I].JointName);
    if OutReport.Joints[I].ChainKind <> ghcUnassigned then
      ChainSeen[OutReport.Joints[I].ChainKind] := True;
    if JointNodes[I] <> nil then
      OutReport.Joints[I].LocalRestPos := JointNodes[I].Translation;
    WorldMats[I] := TMatrix4.Identity;
    FoundWorldMat[I] := False;
  end;

  if SkinNode.Skeleton <> nil then
    TraverseSkeletonGroup(SkinNode.Skeleton, -1, 0, TMatrix4.Identity)
  else
    TraverseSkeletonGroup(AScene.RootNode, -1, 0, TMatrix4.Identity);

  { Compute primary child & bone lengths + InverseBindMatrix accuracy }
  MinY := 1e9;
  MaxY := -1e9;
  TestPt := Vector3(0.35, 1.15, -0.20);

  for I := 0 to High(OutReport.Joints) do
  begin
    if not FoundWorldMat[I] then
    begin
      OutReport.Joints[I].WorldRestPos := OutReport.Joints[I].LocalRestPos;
      WorldMats[I] := TranslationMatrix(OutReport.Joints[I].WorldRestPos);
    end;

    MinY := Min(MinY, OutReport.Joints[I].WorldRestPos.Y);
    MaxY := Max(MaxY, OutReport.Joints[I].WorldRestPos.Y);
    if OutReport.Joints[I].ChainKind = ghcPelvisRoot then
      OutReport.PelvisRestHeightMeters := OutReport.Joints[I].WorldRestPos.Y;

    for J := 0 to High(OutReport.Joints) do
      if OutReport.Joints[J].ParentJointIndex = I then
      begin
        OutReport.Joints[I].PrimaryChildIndex := J;
        OutReport.Joints[I].BoneLengthMeters :=
          PointsDistance(OutReport.Joints[I].WorldRestPos, OutReport.Joints[J].WorldRestPos);
        Break;
      end;

    if OutReport.Joints[I].BoneLengthMeters <= 1e-4 then
      OutReport.Joints[I].BoneLengthMeters := 0.12;

    if I < SkinNode.FdInverseBindMatrices.Count then
    begin
      OutReport.Joints[I].HasInverseBindMatrix := True;
      RoundtripPt := (WorldMats[I] * SkinNode.FdInverseBindMatrices.Items[I]).MultPoint(TestPt);
      DriftMm := PointsDistance(TestPt, RoundtripPt) * 1000.0;
      OutReport.Joints[I].InverseBindDriftMm := DriftMm;
      OutReport.MaxInverseBindDriftMm := Max(OutReport.MaxInverseBindDriftMm, DriftMm);
    end;
  end;

  if MaxY >= MinY then
    OutReport.TotalSkeletonHeightMeters := Max(0.0, MaxY - Min(0.0, MinY));

  if (OutReport.PelvisRestHeightMeters <= 0.01) and (Length(OutReport.Joints) > 0) then
    OutReport.PelvisRestHeightMeters := OutReport.Joints[0].WorldRestPos.Y;

  for C := Succ(ghcUnassigned) to High(TGltfHumanoidChainKind) do
    if ChainSeen[C] then
      Inc(OutReport.MappedChainCount);

  { Audit skinned shapes, SkinWeights0 partition-of-unity, and SkinJoints0 bounds }
  OutReport.SkinnedShapeCount := SkinNode.FdShapes.Count;
  for I := 0 to SkinNode.FdShapes.Count - 1 do
    if SkinNode.FdShapes[I] is TShapeNode then
    begin
      ShapeNode := TShapeNode(SkinNode.FdShapes[I]);
      if ShapeNode.Geometry is TAbstractComposedGeometryNode then
      begin
        CompGeom := TAbstractComposedGeometryNode(ShapeNode.Geometry);
        WeightsList := CompGeom.FdSkinWeights0.Items;
        JointsIntList := CompGeom.FdSkinJoints0.Items;
        if CompGeom.Coord is TCoordinateNode then
        begin
          CoordNode := TCoordinateNode(CompGeom.Coord);
          VCount := CoordNode.FdPoint.Count;
        end else
          VCount := WeightsList.Count;

        Inc(OutReport.SkinnedVertexCount, VCount);
        for J := 0 to WeightsList.Count - 1 do
        begin
          WVec := WeightsList[J];
          WSum := WVec.X + WVec.Y + WVec.Z + WVec.W;
          ValidJ := True;
          for K := 0 to 3 do
            if J * 4 + K < JointsIntList.Count then
            begin
              JointIdxVal := JointsIntList[J * 4 + K];
              if (JointIdxVal < 0) or (JointIdxVal >= Length(OutReport.Joints)) then
              begin
                Inc(OutReport.OutOfBoundsJointIndexCount);
                ValidJ := False;
              end;
            end;
          if ValidJ and (Abs(WSum - 1.0) <= 1e-3) then
            Inc(OutReport.ValidWeightPartitionVertices)
          else if Abs(WSum - 1.0) > 1e-3 then
            Inc(OutReport.UnnormalizedWeightVertices);
        end;
      end;
    end;

  Result := Length(OutReport.Joints) > 0;
end;

function EulerDegToAxisAngle(const AEulerDeg: TVector3): TVector4;
var
  QX, QY, QZ, Q: TQuaternion;
  Axis: TVector3;
  AngleRad: Single;
begin
  QX := QuatFromAxisAngle(Vector4(1, 0, 0, DegToRad(AEulerDeg.X)));
  QY := QuatFromAxisAngle(Vector4(0, 1, 0, DegToRad(AEulerDeg.Y)));
  QZ := QuatFromAxisAngle(Vector4(0, 0, 1, DegToRad(AEulerDeg.Z)));
  Q := QY * QX * QZ;
  Q.ToAxisAngle(Axis, AngleRad);
  if Axis.LengthSqr < 1e-6 then
    Result := Vector4(0, 1, 0, 0)
  else
    Result := Vector4(Axis.X, Axis.Y, Axis.Z, AngleRad);
end;

class function TGltfSkinSceneBinder.ApplyAnimBlueprintPoseToSceneSkin(
  const AScene: TCastleScene; const AAnimBp: TCastleAnimBlueprint): Integer;
var
  SkinNode: TSkinNode;
  I: Integer;
  Tf: TTransformNode;
  Pose: TAnimPose;
  Chain: TGltfHumanoidChainKind;
  LowN: String;
  Slot: TAnimBoneSlot;
  Matched: Boolean;
begin
  Result := 0;
  if (AScene = nil) or (AScene.RootNode = nil) or (AAnimBp = nil) then
    Exit;
  SkinNode := FindFirstSkinNode(AScene.RootNode);
  if SkinNode = nil then
    Exit;

  Pose := AAnimBp.CurrentPose;
  for I := 0 to SkinNode.FdJoints.Count - 1 do
    if SkinNode.FdJoints[I] is TTransformNode then
    begin
      Tf := TTransformNode(SkinNode.FdJoints[I]);
      LowN := LowerCase(Tf.X3DName);
      Chain := ClassifyBoneChain(Tf.X3DName);
      Matched := True;
      case Chain of
        ghcPelvisRoot: Slot := absPelvis;
        ghcSpine:
          if Pos('chest', LowN) > 0 then
            Slot := absSpineUpper
          else
            Slot := absSpineLower;
        ghcHead:       Slot := absNeckHead;
        ghcLeftArm:    Slot := absLeftArm;
        ghcRightArm:   Slot := absRightArm;
        ghcLeftLeg:    Slot := absLeftLeg;
        ghcRightLeg:   Slot := absRightLeg;
      else
        Matched := False;
        Slot := absRoot;
      end;
      if Matched then
      begin
        Tf.Rotation := EulerDegToAxisAngle(Pose.Bones[Slot].EulerDeg);
        Inc(Result);
      end;
    end;
end;

class function TGltfSkinSceneBinder.BindSceneToAnimBlueprint(
  const AScene: TCastleScene; const AReport: TGltfSkinInspectionReport;
  const AAnimBp: TCastleAnimBlueprint; out OutDrivenJoints: Integer): Integer;
var
  I: Integer;
  LowClip: String;
  TargetClipKind: TAnimClipKind;
begin
  Result := 0;
  OutDrivenJoints := 0;
  if AAnimBp = nil then
    Exit;

  for I := 0 to High(AReport.Clips) do
  begin
    LowClip := LowerCase(AReport.Clips[I].ClipName);
    if (Pos('slash', LowClip) > 0) or (Pos('attack', LowClip) > 0) then
      TargetClipKind := ackMeleeSlashMontage
    else if (Pos('walk', LowClip) > 0) or (Pos('stride', LowClip) > 0) then
      TargetClipKind := ackWalkCycle
    else if (Pos('run', LowClip) > 0) or (Pos('sprint', LowClip) > 0) then
      TargetClipKind := ackSprintForward
    else
      TargetClipKind := ackIdleBreathe;

    AAnimBp.AddNotifyEvent('GltfSync_' + AReport.Clips[I].ClipName,
      ankInstantNotify, TargetClipKind,
      Min(0.95, AReport.Clips[I].DurationSec * 0.5));
    Inc(Result);
  end;

  AAnimBp.SpeedMps := 3.4;
  AAnimBp.StepAnimBlueprint(0.12);
  OutDrivenJoints := ApplyAnimBlueprintPoseToSceneSkin(AScene, AAnimBp);
end;

class function TGltfSkinSceneBinder.BindSceneToIkRetargeter(
  const AReport: TGltfSkinInspectionReport;
  const ARetargeter: TCastleIkRetargeter): Integer;
const
  RefMannequinPelvisY = 0.96;
var
  StrideRatio: Single;
  C: TIkRetargetChainId;
begin
  Result := 0;
  if ARetargeter = nil then
    Exit;

  if AReport.PelvisRestHeightMeters > 0.15 then
    StrideRatio := EnsureRange(AReport.PelvisRestHeightMeters / RefMannequinPelvisY, 0.35, 2.50)
  else
    StrideRatio := 1.0;

  ARetargeter.GlobalStrideScale := StrideRatio;
  ARetargeter.CompensateRefPoseDelta := True;
  for C := Low(TIkRetargetChainId) to High(TIkRetargetChainId) do
    ARetargeter.SetChainStrideScale(C, StrideRatio);

  ARetargeter.EvaluateRetargetAtTime(0.25);
  Result := Max(AReport.MappedChainCount, 0);
end;

class procedure TGltfSkinSceneBinder.BindSceneToPhysicsAssetPhAt(
  const AReport: TGltfSkinInspectionReport;
  const APhAt: TCastlePhysicsAsset;
  out OutBodies, OutConstraints: Integer;
  const AMinBoneLenMeters: Single);
var
  I, ParentIdx: Integer;
  JInfo: TGltfExtractedJointInfo;
  ShapeKind: TPhAtShapeKind;
  RadiusM, LenM: Single;
begin
  OutBodies := 0;
  OutConstraints := 0;
  if APhAt = nil then
    Exit;

  APhAt.ClearAsset;
  for I := 0 to High(AReport.Joints) do
  begin
    JInfo := AReport.Joints[I];
    if (JInfo.ParentJointIndex >= 0) and (JInfo.BoneLengthMeters < AMinBoneLenMeters) and
       (Pos('hand', LowerCase(JInfo.JointName)) = 0) and
       (Pos('head', LowerCase(JInfo.JointName)) = 0) then
      Continue;

    if JInfo.ChainKind = ghcHead then
    begin
      ShapeKind := pskSphere;
      RadiusM := Max(0.08, JInfo.BoneLengthMeters * 0.65);
      LenM := RadiusM * 2.0;
    end else
    begin
      ShapeKind := pskCapsule;
      LenM := Max(0.10, JInfo.BoneLengthMeters);
      if JInfo.ChainKind in [ghcPelvisRoot, ghcSpine] then
        RadiusM := Max(0.09, LenM * 0.42)
      else
        RadiusM := Max(0.045, LenM * 0.22);
    end;

    APhAt.AddBody(JInfo.JointName, ShapeKind, pptSimulated,
      JInfo.WorldRestPos, RadiusM, LenM, Vector3(RadiusM, LenM * 0.5, RadiusM), 1020.0);
    Inc(OutBodies);
  end;

  for I := 0 to High(AReport.Joints) do
  begin
    JInfo := AReport.Joints[I];
    ParentIdx := JInfo.ParentJointIndex;
    if (ParentIdx >= 0) and
       (APhAt.FindBodyIndex(JInfo.JointName) >= 0) and
       (APhAt.FindBodyIndex(AReport.Joints[ParentIdx].JointName) >= 0) then
    begin
      APhAt.AddConstraint(AReport.Joints[ParentIdx].JointName, JInfo.JointName,
        32.0, 24.0, 18.0);
      Inc(OutConstraints);
    end;
  end;

  APhAt.DisableAllAdjacentBoneCollisions;
end;

class function TGltfSkinSceneBinder.BindSceneToMeshSockets(
  const AReport: TGltfSkinInspectionReport;
  const AMeshAsset: TCastleMeshEditorAsset): Integer;

  function TryBindSocket(const ASocketName, ABoneSubstr, APropTag: String;
    const ALocalOfs: TVector3): Boolean;
  var
    I: Integer;
  begin
    Result := False;
    for I := 0 to High(AReport.Joints) do
      if Pos(ABoneSubstr, LowerCase(AReport.Joints[I].JointName)) > 0 then
      begin
        AMeshAsset.AddOrUpdateSocket(ASocketName, AReport.Joints[I].JointName,
          AReport.Joints[I].WorldRestPos, ALocalOfs,
          TVector3.Zero, Vector3(1, 1, 1), APropTag);
        Exit(True);
      end;
  end;

begin
  Result := 0;
  if AMeshAsset = nil then
    Exit;

  AMeshAsset.IsSkeletalMesh := True;
  if AReport.SceneName <> '' then
    AMeshAsset.MeshAssetKey := AReport.SceneName;

  if TryBindSocket('Socket_Hand_R_Weapon', 'hand_r', 'SM_HalberdPolearm', Vector3(0.04, 0.0, 0.02)) then
    Inc(Result);
  if TryBindSocket('Socket_Hand_L_Shield', 'hand_l', 'SM_KiteShield', Vector3(-0.04, 0.0, 0.03)) then
    Inc(Result);
  if TryBindSocket('Socket_Head_Helm', 'head', 'SM_PaladinCrestHelm', Vector3(0.0, 0.08, 0.0)) then
    Inc(Result);
  if TryBindSocket('Socket_Chest_BackScabbard', 'chest', 'SM_GreatswordScabbard', Vector3(0.0, 0.05, -0.14)) then
    Inc(Result);
end;

function FindOrCreateComponentOfClass(const ADesignRoot, ADesignOwner: TComponent;
  const AClass: TCastleTransformClass; const ADefaultName: String): TCastleTransform;
var
  I: Integer;
  ParentItems: TCastleTransform;
begin
  Result := nil;
  if ADesignOwner <> nil then
    for I := 0 to ADesignOwner.ComponentCount - 1 do
      if ADesignOwner.Components[I] is AClass then
        Exit(TCastleTransform(ADesignOwner.Components[I]));

  if ADesignRoot <> nil then
    for I := 0 to ADesignRoot.ComponentCount - 1 do
      if ADesignRoot.Components[I] is AClass then
        Exit(TCastleTransform(ADesignRoot.Components[I]));

  Result := AClass.Create(ADesignOwner);
  Result.Name := ADefaultName;
  if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
  begin
    ParentItems := TCastleViewport(ADesignRoot).Items;
    ParentItems.Add(Result);
  end else
  if ADesignRoot is TCastleTransform then
    TCastleTransform(ADesignRoot).Add(Result);
end;

class function TGltfSkinSceneBinder.BindSceneSkinAcrossAllStudios(
  const AScene: TCastleScene; const ADesignRoot, ADesignOwner: TComponent;
  out OutReport: TGltfSkinInspectionReport;
  out OutBind: TGltfSkinBindSummary): Boolean;
var
  AnimBp: TCastleAnimBlueprint;
  Retargeter: TCastleIkRetargeter;
  PhAt: TCastlePhysicsAsset;
  MeshAsset: TCastleMeshEditorAsset;
begin
  OutBind := Default(TGltfSkinBindSummary);
  if not InspectSceneSkinAndClips(AScene, OutReport) then
    Exit(False);

  AnimBp := TCastleAnimBlueprint(FindOrCreateComponentOfClass(
    ADesignRoot, ADesignOwner, TCastleAnimBlueprint, 'ABP_GltfLiveBound'));
  Retargeter := TCastleIkRetargeter(FindOrCreateComponentOfClass(
    ADesignRoot, ADesignOwner, TCastleIkRetargeter, 'RTG_GltfLiveBound'));
  PhAt := TCastlePhysicsAsset(FindOrCreateComponentOfClass(
    ADesignRoot, ADesignOwner, TCastlePhysicsAsset, 'PHYS_GltfLiveBound'));
  MeshAsset := TCastleMeshEditorAsset(FindOrCreateComponentOfClass(
    ADesignRoot, ADesignOwner, TCastleMeshEditorAsset, 'SKM_GltfLiveSockets'));

  OutBind.AnimBpSyncedClips := BindSceneToAnimBlueprint(
    AScene, OutReport, AnimBp, OutBind.AnimBpLiveJointsDriven);
  OutBind.IkRetargetMappedChains := BindSceneToIkRetargeter(OutReport, Retargeter);
  OutBind.IkRetargetStrideScale := Retargeter.GlobalStrideScale;
  BindSceneToPhysicsAssetPhAt(OutReport, PhAt,
    OutBind.PhAtGeneratedBodies, OutBind.PhAtGeneratedConstraints, 0.08);
  OutBind.MeshGeneratedSockets := BindSceneToMeshSockets(OutReport, MeshAsset);

  Result := True;
end;

class function TGltfSkinSceneBinder.SpawnFullBoundCharacterPipelineInDesign(
  const ADesignRoot, ADesignOwner: TComponent;
  out OutReport: TGltfSkinInspectionReport;
  out OutBind: TGltfSkinBindSummary;
  const AScaleFactor: Single): TCastleScene;
begin
  Result := FindFirstSkinnedSceneInDesign(ADesignRoot);
  if Result = nil then
  begin
    Result := BuildProceduralGltfSkinnedHumanoidScene(
      ADesignOwner, 'SK_PaladinGltfScene', AScaleFactor);
    if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
      TCastleViewport(ADesignRoot).Items.Add(Result)
    else if ADesignRoot is TCastleTransform then
      TCastleTransform(ADesignRoot).Add(Result);
  end;

  BindSceneSkinAcrossAllStudios(Result, ADesignRoot, ADesignOwner, OutReport, OutBind);
end;

class function TGltfSkinSceneBinder.BuildMarkdownReport(
  const AReport: TGltfSkinInspectionReport;
  const ABind: TGltfSkinBindSummary): String;
var
  SB: TStringBuilder;
  I: Integer;
  ParentName: String;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# glTF / X3D `TSkinNode` & `USkeleton` Live Scene Binding Report');
    SB.AppendLine;
    SB.AppendLine(Format('- **Scene / Skin Node**: `%s` -> `%s`',
      [AReport.SceneName, AReport.SkinNodeName]));
    SB.AppendLine(Format('- **Extracted Joints**: `%d` (`%d / 7` UIKRigDefinition Chains Mapped)',
      [Length(AReport.Joints), AReport.MappedChainCount]));
    SB.AppendLine(Format('- **Rest Pelvis / Total Height**: `%.3f m` / `%.3f m`',
      [AReport.PelvisRestHeightMeters, AReport.TotalSkeletonHeightMeters]));
    SB.AppendLine(Format('- **Max InverseBindMatrix Drift**: `%.4f mm`',
      [AReport.MaxInverseBindDriftMm]));
    SB.AppendLine(Format('- **Skinned Vertices (Partition-of-Unity = 1.0)**: `%d / %d` (`%d` out-of-bounds indices)',
      [AReport.ValidWeightPartitionVertices, AReport.SkinnedVertexCount,
       AReport.OutOfBoundsJointIndexCount]));
    SB.AppendLine(Format('- **Playable `TTimeSensorNode` Clips**: `%d`', [Length(AReport.Clips)]));
    SB.AppendLine;
    SB.AppendLine('## 4-Studio Live `USkeleton` Synchronization');
    SB.AppendLine(Format('- **Animation Blueprint (`TCastleAnimBlueprint`)**: `%d` clips synced, `%d` live `TSkinNode` joints driven',
      [ABind.AnimBpSyncedClips, ABind.AnimBpLiveJointsDriven]));
    SB.AppendLine(Format('- **IK Retargeter (`TCastleIkRetargeter`)**: `%d` humanoid chains mapped (`StrideScale = %.3fx`)',
      [ABind.IkRetargetMappedChains, ABind.IkRetargetStrideScale]));
    SB.AppendLine(Format('- **Physics Asset (`PhAT` / `TCastlePhysicsAsset`)**: `%d` bodies & `%d` Swing/Twist constraints auto-fitted',
      [ABind.PhAtGeneratedBodies, ABind.PhAtGeneratedConstraints]));
    SB.AppendLine(Format('- **Skeletal Mesh Sockets (`TCastleMeshEditorAsset`)**: `%d` `USkeletalMeshSocket` anchors bound',
      [ABind.MeshGeneratedSockets]));
    SB.AppendLine;
    SB.AppendLine('## Extracted `TSkinNode` Bone Hierarchy');
    for I := 0 to High(AReport.Joints) do
    begin
      if AReport.Joints[I].ParentJointIndex >= 0 then
        ParentName := AReport.Joints[AReport.Joints[I].ParentJointIndex].JointName
      else
        ParentName := '<Root>';
      SB.AppendLine(Format('  %2d. %-14s (parent=%-12s chain=%-10s world=(%.2f, %.2f, %.2f) len=%.2fm)',
        [AReport.Joints[I].JointIndex,
         AReport.Joints[I].JointName,
         ParentName,
         ChainKindTitle(AReport.Joints[I].ChainKind),
         AReport.Joints[I].WorldRestPos.X,
         AReport.Joints[I].WorldRestPos.Y,
         AReport.Joints[I].WorldRestPos.Z,
         AReport.Joints[I].BoneLengthMeters]));
    end;
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

class function TGltfSkinSceneBinder.ExportBindingJson(
  const AReport: TGltfSkinInspectionReport;
  const ABind: TGltfSkinBindSummary): String;
var
  RootObj, BindObj, JObj, CObj: TJSONObject;
  JArr, CArr: TJSONArray;
  I: Integer;
begin
  RootObj := TJSONObject.Create;
  try
    RootObj.Add('sceneName', AReport.SceneName);
    RootObj.Add('skinNodeName', AReport.SkinNodeName);
    RootObj.Add('hasSkinNode', AReport.HasSkinNode);
    RootObj.Add('jointCount', Length(AReport.Joints));
    RootObj.Add('clipCount', Length(AReport.Clips));
    RootObj.Add('mappedChainCount', AReport.MappedChainCount);
    RootObj.Add('skinnedVertexCount', AReport.SkinnedVertexCount);
    RootObj.Add('validWeightPartitionVertices', AReport.ValidWeightPartitionVertices);
    RootObj.Add('outOfBoundsJointIndexCount', AReport.OutOfBoundsJointIndexCount);
    RootObj.Add('maxInverseBindDriftMm', AReport.MaxInverseBindDriftMm);
    RootObj.Add('pelvisRestHeightMeters', AReport.PelvisRestHeightMeters);

    BindObj := TJSONObject.Create;
    BindObj.Add('animBpSyncedClips', ABind.AnimBpSyncedClips);
    BindObj.Add('animBpLiveJointsDriven', ABind.AnimBpLiveJointsDriven);
    BindObj.Add('ikRetargetMappedChains', ABind.IkRetargetMappedChains);
    BindObj.Add('ikRetargetStrideScale', ABind.IkRetargetStrideScale);
    BindObj.Add('phAtGeneratedBodies', ABind.PhAtGeneratedBodies);
    BindObj.Add('phAtGeneratedConstraints', ABind.PhAtGeneratedConstraints);
    BindObj.Add('meshGeneratedSockets', ABind.MeshGeneratedSockets);
    RootObj.Add('studioBindings', BindObj);

    JArr := TJSONArray.Create;
    for I := 0 to High(AReport.Joints) do
    begin
      JObj := TJSONObject.Create;
      JObj.Add('index', AReport.Joints[I].JointIndex);
      JObj.Add('name', AReport.Joints[I].JointName);
      JObj.Add('parentIndex', AReport.Joints[I].ParentJointIndex);
      JObj.Add('chain', ChainKindTitle(AReport.Joints[I].ChainKind));
      JObj.Add('boneLengthMeters', AReport.Joints[I].BoneLengthMeters);
      JArr.Add(JObj);
    end;
    RootObj.Add('joints', JArr);

    CArr := TJSONArray.Create;
    for I := 0 to High(AReport.Clips) do
    begin
      CObj := TJSONObject.Create;
      CObj.Add('name', AReport.Clips[I].ClipName);
      CObj.Add('durationSec', AReport.Clips[I].DurationSec);
      CObj.Add('routes', AReport.Clips[I].InterpolatorRouteCount);
      CArr.Add(CObj);
    end;
    RootObj.Add('clips', CArr);

    Result := RootObj.FormatJSON;
  finally
    FreeAndNil(RootObj);
  end;
end;

end.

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

{ Unreal Engine 5.5 `Nanite Skeletal Mesh` (`FNaniteSkinningSceneExtension` &
  `FSkeletalMeshNaniteSettings`) GPU Bone-Cluster Culler & Unlimited-Weight
  Micro-Skinning Studio (@link(TNaniteSkeletalSkinningEvaluator) — Phase 453). }
unit ToolNaniteSkeletalSkinning;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TNaniteSkelSkinPreset = (
    nsspHeroWyvernUnlimited12Weights,
    nsspAnimBankCrowd64Instanced,
    nsspRigidArmorZeroSkinFastPath
  );

  TNaniteBoneClusterGroup = record
    BoneRegionName: String;
    TotalMicroClusters: Integer;
    SurvivingVisibleClusters: Integer;
    MaxInfluencesPerVertex: Integer;
    PoseSwingAngleDeg: Single;
    RigidSingleBoneFastPath: Boolean;
  end;

  TNaniteSkeletalSkinningReport = record
    ActivePreset: TNaniteSkelSkinPreset;
    TotalInputMicroClusters: Integer;
    VisibleRasterizedClusters: Integer;
    CulledBoneHierarchyPct: Single;
    RigidFastPathClusters: Integer;
    AnimBankInstanceCount: Integer;
    AuthoredLodCountNeeded: Integer;
    GpuSkinDispatchMs: Single;
  end;

  { Simulates UE 5.5 `FNaniteSkinningSceneExtension` hierarchical bone-space
    bounding-sphere culling, rigid 1-bone fast-path promotion, and unlimited
    12-influence micro-cluster skinning without discrete LOD chains. }
  TNaniteSkeletalSkinningEvaluator = class
  private
    FPreset: TNaniteSkelSkinPreset;
    FGroups: array[0..7] of TNaniteBoneClusterGroup;
    FLastReport: TNaniteSkeletalSkinningReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateNaniteSkinning: TNaniteSkeletalSkinningReport;
    function GetBoneGroup(const AIndex: Integer): TNaniteBoneClusterGroup;
    function SpawnNaniteSkeletalRigInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TNaniteSkelSkinPreset): String;
    class function BuildMarkdownReport(const AReport: TNaniteSkeletalSkinningReport;
      const AEvaluator: TNaniteSkeletalSkinningEvaluator): String;

    property Preset: TNaniteSkelSkinPreset read FPreset write FPreset;
    property LastReport: TNaniteSkeletalSkinningReport read FLastReport;
  end;

implementation

constructor TNaniteSkeletalSkinningEvaluator.Create;
begin
  inherited Create;
  FPreset := nsspHeroWyvernUnlimited12Weights;
  EvaluateNaniteSkinning;
end;

function TNaniteSkeletalSkinningEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TNaniteSkeletalSkinningEvaluator.PresetTitle(
  const APreset: TNaniteSkelSkinPreset): String;
begin
  case APreset of
    nsspHeroWyvernUnlimited12Weights: Result := 'SK_AncientWyvern (12-Weight Soft Wing + 1-Bone Scales, 1x Hero)';
    nsspAnimBankCrowd64Instanced:     Result := 'SK_CitadelGuard_AnimBank (64 GPU-Instanced Skeletal Soldiers)';
    nsspRigidArmorZeroSkinFastPath:   Result := 'SK_HeavyMechaChassis (82% 1-Bone Rigid Matrix Fast-Path)';
  end;
end;

function TNaniteSkeletalSkinningEvaluator.EvaluateNaniteSkinning: TNaniteSkeletalSkinningReport;
const
  GroupNames: array[0..7] of String = (
    'Pelvis_CoreRoot',
    'Spine_ThoracicCage',
    'Clavicle_Shoulder_L',
    'Clavicle_Shoulder_R',
    'WingPatagium_Membrane_L',
    'WingPatagium_Membrane_R',
    'TailArticulation_Chain',
    'SkullJaw_CrestHorns'
  );
  BaseClusters: array[0..7] of Integer = (110, 148, 96, 96, 184, 184, 118, 88);
  HeroWeights:  array[0..7] of Integer = (2, 6, 8, 8, 12, 12, 6, 1);
  SwingAngles:  array[0..7] of Single  = (4.0, 14.0, 28.0, -28.0, 42.0, -42.0, 22.0, 10.0);
var
  I: Integer;
  SurviveRatio: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActivePreset := FPreset;
  Result.AuthoredLodCountNeeded := 1; { Single continuous Nanite DAG replaces LOD0..LOD4 }

  case FPreset of
    nsspHeroWyvernUnlimited12Weights:
      begin
        Result.AnimBankInstanceCount := 1;
        SurviveRatio := 0.38;
      end;
    nsspAnimBankCrowd64Instanced:
      begin
        Result.AnimBankInstanceCount := 64;
        SurviveRatio := 0.24;
      end;
    nsspRigidArmorZeroSkinFastPath:
      begin
        Result.AnimBankInstanceCount := 8;
        SurviveRatio := 0.34;
      end;
  end;

  for I := 0 to 7 do
  begin
    FGroups[I].BoneRegionName := GroupNames[I];
    FGroups[I].TotalMicroClusters := BaseClusters[I];
    FGroups[I].SurvivingVisibleClusters := Max(8, Round(BaseClusters[I] * SurviveRatio));
    FGroups[I].PoseSwingAngleDeg := SwingAngles[I];

    if FPreset = nsspRigidArmorZeroSkinFastPath then
    begin
      if I in [2, 3] then
        FGroups[I].MaxInfluencesPerVertex := 4
      else
        FGroups[I].MaxInfluencesPerVertex := 1;
    end else
    if FPreset = nsspAnimBankCrowd64Instanced then
      FGroups[I].MaxInfluencesPerVertex := Min(4, HeroWeights[I])
    else
      FGroups[I].MaxInfluencesPerVertex := HeroWeights[I];

    FGroups[I].RigidSingleBoneFastPath := FGroups[I].MaxInfluencesPerVertex = 1;

    Inc(Result.TotalInputMicroClusters, FGroups[I].TotalMicroClusters);
    Inc(Result.VisibleRasterizedClusters, FGroups[I].SurvivingVisibleClusters);
    if FGroups[I].RigidSingleBoneFastPath then
      Inc(Result.RigidFastPathClusters, FGroups[I].SurvivingVisibleClusters);
  end;

  Result.CulledBoneHierarchyPct := EnsureRange(
    (1.0 - (Result.VisibleRasterizedClusters / Max(1, Result.TotalInputMicroClusters))) * 100.0,
    0.0, 99.0);

  if FPreset = nsspAnimBankCrowd64Instanced then
    Result.GpuSkinDispatchMs := 0.68
  else if FPreset = nsspRigidArmorZeroSkinFastPath then
    Result.GpuSkinDispatchMs := 0.19
  else
    Result.GpuSkinDispatchMs := 0.31;

  FLastReport := Result;
end;

function TNaniteSkeletalSkinningEvaluator.GetBoneGroup(
  const AIndex: Integer): TNaniteBoneClusterGroup;
begin
  Result := FGroups[EnsureRange(AIndex, 0, 7)];
end;

function TNaniteSkeletalSkinningEvaluator.SpawnNaniteSkeletalRigInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  PosList: TVector3List;
  ColList: TVector3List;
  IdxList: TInt32List;
  I, J: Integer;
  BasePos, Offset, Col: TVector3;
  AngRad: Single;

  function ClampCol(const C: TVector3): TVector3;
  begin
    Result := Vector3(EnsureRange(C.X, 0.0, 1.0), EnsureRange(C.Y, 0.0, 1.0), EnsureRange(C.Z, 0.0, 1.0));
  end;

  procedure EmitBox(const ACenter, AHalf, ACol: TVector3);
  var
    BV: Integer;
    P: array[0..7] of TVector3;
  begin
    BV := PosList.Count;
    P[0] := ACenter + Vector3(-AHalf.X, -AHalf.Y,  AHalf.Z);
    P[1] := ACenter + Vector3( AHalf.X, -AHalf.Y,  AHalf.Z);
    P[2] := ACenter + Vector3( AHalf.X,  AHalf.Y,  AHalf.Z);
    P[3] := ACenter + Vector3(-AHalf.X,  AHalf.Y,  AHalf.Z);
    P[4] := ACenter + Vector3(-AHalf.X, -AHalf.Y, -AHalf.Z);
    P[5] := ACenter + Vector3( AHalf.X, -AHalf.Y, -AHalf.Z);
    P[6] := ACenter + Vector3( AHalf.X,  AHalf.Y, -AHalf.Z);
    P[7] := ACenter + Vector3(-AHalf.X,  AHalf.Y, -AHalf.Z);
    PosList.AddRange([P[0], P[1], P[2], P[3], P[4], P[5], P[6], P[7]]);
    ColList.AddRange([
      ClampCol(ACol), ClampCol(ACol),
      ClampCol(ACol * 1.15), ClampCol(ACol * 1.15),
      ClampCol(ACol * 0.74), ClampCol(ACol * 0.74),
      ClampCol(ACol * 0.94), ClampCol(ACol * 0.94)]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

const
  AnchorPos: array[0..7] of TVector3 = (
    (X:  0.00; Y: 0.95; Z:  0.00),
    (X:  0.00; Y: 1.55; Z:  0.10),
    (X: -0.75; Y: 1.62; Z:  0.08),
    (X:  0.75; Y: 1.62; Z:  0.08),
    (X: -1.75; Y: 1.98; Z: -0.15),
    (X:  1.75; Y: 1.98; Z: -0.15),
    (X:  0.00; Y: 0.65; Z: -1.15),
    (X:  0.00; Y: 2.18; Z:  0.45)
  );
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  EvaluateNaniteSkinning;

  Existing := AOwner.FindComponent('NaniteSkel_ClusterRigScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'NaniteSkel_ClusterRigScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.28;
  Mat.Metallic := 0.25;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.9, 0.05, 2.5), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 7 do
  begin
    BasePos := AnchorPos[I];
    AngRad := DegToRad(FGroups[I].PoseSwingAngleDeg);
    if FGroups[I].RigidSingleBoneFastPath then
      Col := Vector3(0.24, 0.88, 0.58)
    else if FGroups[I].MaxInfluencesPerVertex >= 8 then
      Col := Vector3(0.94, 0.46, 0.92)
    else
      Col := Vector3(0.26, 0.72, 0.96);

    for J := 0 to 2 do
    begin
      Offset := Vector3((J - 1) * 0.24 * Cos(AngRad), (J - 1) * 0.12 * Sin(AngRad), (J - 1) * 0.10);
      EmitBox(BasePos + Offset, Vector3(0.18, 0.16, 0.18), Col);
    end;
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TNaniteSkeletalSkinningEvaluator.BuildMarkdownReport(
  const AReport: TNaniteSkeletalSkinningReport;
  const AEvaluator: TNaniteSkeletalSkinningEvaluator): String;
var
  SL: TStringList;
  I: Integer;
  G: TNaniteBoneClusterGroup;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Nanite Skeletal Mesh` (`FNaniteSkinningSceneExtension`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Skeletal Asset**: **%s**', [PresetTitle(AReport.ActivePreset)]));
    SL.Add(Format('- **GPU Bone-Cluster Culling**: `%d` visible / `%d` input micro-clusters (**`%.1f%%` culled**)',
      [AReport.VisibleRasterizedClusters, AReport.TotalInputMicroClusters,
       AReport.CulledBoneHierarchyPct]));
    SL.Add(Format('- **1-Bone Rigid Fast-Path**: `%d` clusters | Instances `%d` | Authored LODs **`%d`** | GPU `%.2f ms`',
      [AReport.RigidFastPathClusters, AReport.AnimBankInstanceCount,
       AReport.AuthoredLodCountNeeded, AReport.GpuSkinDispatchMs]));
    SL.Add('');
    SL.Add('## Bone-Space Micro-Cluster Groups & Weight Caps');
    for I := 0 to 7 do
    begin
      G := AEvaluator.GetBoneGroup(I);
      SL.Add(Format('- **`%s`**: `%d / %d` clusters | MaxWeights **`%d`** | `%s`',
        [G.BoneRegionName, G.SurvivingVisibleClusters, G.TotalMicroClusters,
         G.MaxInfluencesPerVertex,
         BoolToStr(G.RigidSingleBoneFastPath, 'RIGID_1BONE_FASTPATH', 'SKINNED_CLUSTER_DAG')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

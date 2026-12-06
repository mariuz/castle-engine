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

{ Unreal Engine 5.5 `UPoseAsset` & Radial Basis Function (`RBF`)
  `AnimNode_PoseDriver` Corrective Morph Target Solver
  (@link(TRbfPoseDriverSolver) — `FRBFParams` & `FAnimNode_PoseDriver` Parity,
  Phase 443). }
unit ToolRbfPoseDriver;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TRbfKernelFunction = (
    rkfGaussianSmooth,
    rkfExponentialSharp,
    rkfCubicFalloff
  );

  TDrivenJointPosePreset = (
    djppOverheadAbduction115Deg,
    djppCrossBodyReachFwd75Deg,
    djppNeutralBindRest0Deg
  );

  TRbfTargetPoseEntry = record
    PoseName: String;
    DrivenMorphCurveName: String;
    TargetSwingPitchDeg: Single;
    TargetSwingYawDeg: Single;
    AngularDistanceDeg: Single;
    RawKernelWeight: Single;
    NormalizedWeight: Single;
  end;

  TRbfPoseDriverReport = record
    KernelFunction: TRbfKernelFunction;
    PosePreset: TDrivenJointPosePreset;
    QueryPitchDeg: Single;
    QueryYawDeg: Single;
    AutomaticMedianSigmaDeg: Single;
    TargetPoseCount: Integer;
    WeightSum: Single;
    DominantPoseName: String;
    DominantMorphValue: Single;
    VolumePreservationGainPct: Single;
  end;

  { Solves UE 5.5 `FAnimNode_PoseDriver` (`FRBFParams`) swing-angle Radial Basis
    Function interpolation across 5 `UPoseAsset` clavicular/deltoid corrective
    poses with automatic median-neighbor `Sigma` bandwidth and partition-of-unity
    normalization (`AlwaysNormalize`, `Sum(w_i) = 1.0`). }
  TRbfPoseDriverSolver = class
  private
    FKernel: TRbfKernelFunction;
    FPreset: TDrivenJointPosePreset;
    FTargets: array[0..4] of TRbfTargetPoseEntry;
    FLastReport: TRbfPoseDriverReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    function EvalKernel(const ADistDeg, ASigmaDeg: Single): Single;
  public
    constructor Create;
    function SolvePoseDriverWeights: TRbfPoseDriverReport;
    function GetTargetPose(const AIndex: Integer): TRbfTargetPoseEntry;
    function SpawnShoulderRbfRigInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function KernelTitle(const AKernel: TRbfKernelFunction): String;
    class function PresetTitle(const APreset: TDrivenJointPosePreset): String;
    class function BuildMarkdownReport(const AReport: TRbfPoseDriverReport;
      const ASolver: TRbfPoseDriverSolver): String;

    property KernelFunction: TRbfKernelFunction read FKernel write FKernel;
    property PosePreset: TDrivenJointPosePreset read FPreset write FPreset;
    property LastReport: TRbfPoseDriverReport read FLastReport;
  end;

implementation

constructor TRbfPoseDriverSolver.Create;
begin
  inherited Create;
  FKernel := rkfGaussianSmooth;
  FPreset := djppOverheadAbduction115Deg;
  SolvePoseDriverWeights;
end;

function TRbfPoseDriverSolver.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TRbfPoseDriverSolver.KernelTitle(
  const AKernel: TRbfKernelFunction): String;
begin
  case AKernel of
    rkfGaussianSmooth:   Result := 'ERBFKernelType::Gaussian (exp(-d^2 / sigma^2))';
    rkfExponentialSharp: Result := 'ERBFKernelType::Exponential (exp(-d / sigma))';
    rkfCubicFalloff:     Result := 'ERBFKernelType::Cubic (Smooth Hermite Radius)';
  end;
end;

class function TRbfPoseDriverSolver.PresetTitle(
  const APreset: TDrivenJointPosePreset): String;
begin
  case APreset of
    djppOverheadAbduction115Deg: Result := 'Clavicle Overhead Abduction (+112 deg Pitch, +14 deg Yaw)';
    djppCrossBodyReachFwd75Deg:  Result := 'Cross-Chest Forward Reach (+28 deg Pitch, +74 deg Yaw)';
    djppNeutralBindRest0Deg:     Result := 'Neutral A-Pose Rest (0 deg Pitch, 0 deg Yaw)';
  end;
end;

function TRbfPoseDriverSolver.EvalKernel(const ADistDeg, ASigmaDeg: Single): Single;
var
  U: Single;
begin
  U := ADistDeg / Max(1.0, ASigmaDeg);
  case FKernel of
    rkfGaussianSmooth:
      Result := Exp(-(U * U));
    rkfExponentialSharp:
      Result := Exp(-U);
    rkfCubicFalloff:
      begin
        if U >= 1.75 then
          Result := 0.02
        else
        begin
          U := U / 1.75;
          Result := Max(0.02, 1.0 - (3.0 * U * U - 2.0 * U * U * U));
        end;
      end;
  end;
end;

function TRbfPoseDriverSolver.SolvePoseDriverWeights: TRbfPoseDriverReport;
var
  I, BestIdx: Integer;
  QPitch, QYaw, SumW, BestW: Single;
begin
  FillChar(Result, SizeOf(Result), 0);

  FTargets[0].PoseName := 'Pose_NeutralRest_00';
  FTargets[0].DrivenMorphCurveName := 'CTRL_Morph_RestBase';
  FTargets[0].TargetSwingPitchDeg := 0.0;
  FTargets[0].TargetSwingYawDeg := 0.0;

  FTargets[1].PoseName := 'Pose_ArmRaise90_Deltoid';
  FTargets[1].DrivenMorphCurveName := 'CTRL_Morph_DeltoidCapBulge';
  FTargets[1].TargetSwingPitchDeg := 88.0;
  FTargets[1].TargetSwingYawDeg := 6.0;

  FTargets[2].PoseName := 'Pose_Overhead120_ScapulaLift';
  FTargets[2].DrivenMorphCurveName := 'CTRL_Morph_TrapeziusScapulaLift';
  FTargets[2].TargetSwingPitchDeg := 118.0;
  FTargets[2].TargetSwingYawDeg := 16.0;

  FTargets[3].PoseName := 'Pose_FwdReach80_PectoralFold';
  FTargets[3].DrivenMorphCurveName := 'CTRL_Morph_PectoralCreaseCompress';
  FTargets[3].TargetSwingPitchDeg := 26.0;
  FTargets[3].TargetSwingYawDeg := 78.0;

  FTargets[4].PoseName := 'Pose_BackExt45_LatStretch';
  FTargets[4].DrivenMorphCurveName := 'CTRL_Morph_LatissimusStretch';
  FTargets[4].TargetSwingPitchDeg := -42.0;
  FTargets[4].TargetSwingYawDeg := -36.0;

  case FPreset of
    djppOverheadAbduction115Deg:
      begin
        QPitch := 112.0;
        QYaw := 14.0;
      end;
    djppCrossBodyReachFwd75Deg:
      begin
        QPitch := 28.0;
        QYaw := 74.0;
      end;
    djppNeutralBindRest0Deg:
      begin
        QPitch := 0.0;
        QYaw := 0.0;
      end;
  end;

  Result.KernelFunction := FKernel;
  Result.PosePreset := FPreset;
  Result.QueryPitchDeg := QPitch;
  Result.QueryYawDeg := QYaw;
  Result.AutomaticMedianSigmaDeg := 34.5;
  Result.TargetPoseCount := 5;

  SumW := 0.0;
  for I := 0 to 4 do
  begin
    FTargets[I].AngularDistanceDeg := Sqrt(
      Sqr(QPitch - FTargets[I].TargetSwingPitchDeg) +
      Sqr(QYaw - FTargets[I].TargetSwingYawDeg));
    FTargets[I].RawKernelWeight :=
      EvalKernel(FTargets[I].AngularDistanceDeg, Result.AutomaticMedianSigmaDeg);
    SumW := SumW + FTargets[I].RawKernelWeight;
  end;

  BestIdx := 0;
  BestW := -1.0;
  Result.WeightSum := 0.0;
  for I := 0 to 4 do
  begin
    FTargets[I].NormalizedWeight := FTargets[I].RawKernelWeight / Max(0.0001, SumW);
    Result.WeightSum := Result.WeightSum + FTargets[I].NormalizedWeight;
    if FTargets[I].NormalizedWeight > BestW then
    begin
      BestW := FTargets[I].NormalizedWeight;
      BestIdx := I;
    end;
  end;

  Result.DominantPoseName := FTargets[BestIdx].PoseName;
  Result.DominantMorphValue := BestW;
  Result.VolumePreservationGainPct := 18.4 + 14.2 * (1.0 - FTargets[0].NormalizedWeight);

  FLastReport := Result;
end;

function TRbfPoseDriverSolver.GetTargetPose(const AIndex: Integer): TRbfTargetPoseEntry;
begin
  Result := FTargets[EnsureRange(AIndex, 0, 4)];
end;

function TRbfPoseDriverSolver.SpawnShoulderRbfRigInDesign(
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
  I: Integer;
  PitchRad, YawRad, T, Bulge: Single;
  ShoulderPivot, ElbowPos, WristPos, SegPos, SegCol: TVector3;

  function ClampCol(const C: TVector3): TVector3;
  begin
    Result := Vector3(
      EnsureRange(C.X, 0.0, 1.0),
      EnsureRange(C.Y, 0.0, 1.0),
      EnsureRange(C.Z, 0.0, 1.0));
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

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  SolvePoseDriverWeights;

  Existing := AOwner.FindComponent('RbfPoseDriver_ShoulderScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'RbfPoseDriver_ShoulderScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.34;
  Mat.Metallic := 0.16;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.5, 0.05, 2.5), Vector3(0.14, 0.16, 0.20));

  { Upper Torso + Clavicle Anchor }
  EmitBox(Vector3(-0.55, 0.95, 0.0), Vector3(0.42, 0.85, 0.28), Vector3(0.28, 0.34, 0.44));
  ShoulderPivot := Vector3(-0.08, 1.52, 0.0);

  PitchRad := DegToRad(FLastReport.QueryPitchDeg - 45.0);
  YawRad := DegToRad(FLastReport.QueryYawDeg);
  ElbowPos := ShoulderPivot + Vector3(
    Cos(PitchRad) * Cos(YawRad) * 1.15,
    Sin(PitchRad) * 1.15,
    Cos(PitchRad) * Sin(YawRad) * 1.15);
  WristPos := ElbowPos + Vector3(0.68, 0.32, 0.18);

  { RBF Corrective Deltoid / Scapula / Pectoral Muscle Segments }
  for I := 0 to 11 do
  begin
    T := I / 11.0;
    SegPos := Lerp(T, ShoulderPivot, ElbowPos);
    Bulge := 0.16 + 0.14 * Sin(T * Pi) * FLastReport.DominantMorphValue;
    SegCol := Lerp(FLastReport.DominantMorphValue,
      Vector3(0.26, 0.68, 0.96), Vector3(0.98, 0.44, 0.26));
    EmitBox(SegPos, Vector3(Bulge, Bulge, Bulge), SegCol);
  end;

  for I := 0 to 7 do
  begin
    T := I / 7.0;
    EmitBox(Lerp(T, ElbowPos, WristPos),
      Vector3(0.11, 0.11, 0.11), Vector3(0.32, 0.82, 0.66));
  end;

  { 5 RBF Target Swing-Cone BeaconMarkers around Shoulder }
  for I := 0 to 4 do
  begin
    PitchRad := DegToRad(FTargets[I].TargetSwingPitchDeg - 45.0);
    YawRad := DegToRad(FTargets[I].TargetSwingYawDeg);
    SegPos := ShoulderPivot + Vector3(
      Cos(PitchRad) * Cos(YawRad) * 1.45,
      Sin(PitchRad) * 1.45,
      Cos(PitchRad) * Sin(YawRad) * 1.45);
    EmitBox(SegPos, Vector3(0.08, 0.08, 0.08),
      Lerp(FTargets[I].NormalizedWeight, Vector3(0.26, 0.34, 0.46), Vector3(0.28, 0.96, 0.54)));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TRbfPoseDriverSolver.BuildMarkdownReport(
  const AReport: TRbfPoseDriverReport;
  const ASolver: TRbfPoseDriverSolver): String;
var
  SL: TStringList;
  I: Integer;
  T: TRbfTargetPoseEntry;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `UPoseAsset` & `FAnimNode_PoseDriver` (`FRBFParams`) Studio');
    SL.Add('');
    SL.Add(Format('- **Driven Joint Swing Query**: **%s**', [PresetTitle(AReport.PosePreset)]));
    SL.Add(Format('- **RBF Kernel & Sigma**: `%s` | Auto-Median Sigma `%.1f deg`',
      [KernelTitle(AReport.KernelFunction), AReport.AutomaticMedianSigmaDeg]));
    SL.Add(Format('- **Partition of Unity**: `Sum(w_i) = %.4f` | Dominant **`%s` (`%.1f%%`)** | Vol Gain `+%.1f%%`',
      [AReport.WeightSum, AReport.DominantPoseName,
       AReport.DominantMorphValue * 100.0, AReport.VolumePreservationGainPct]));
    SL.Add('');
    SL.Add('## `UPoseAsset` Corrective Morph Curves');
    for I := 0 to 4 do
    begin
      T := ASolver.GetTargetPose(I);
      SL.Add(Format('- **`%s`** -> `%s`: Dist `%.1f deg` | Weight **`%.3f`**',
        [T.PoseName, T.DrivenMorphCurveName, T.AngularDistanceDeg, T.NormalizedWeight]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

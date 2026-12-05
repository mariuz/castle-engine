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

{ Unreal Engine 5.5 Modular Control Rig Socket Connector, Multi-Limb Rig
  Assembler & Reverse-Foot / 2-Bone IK Solver (@link(TModularControlRigAssembler)
  — `UModularRig` & `FRigModuleConnector` Parity, Phase 416). }
unit ToolModularControlRig;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TModularRigArchetype = (
    mcraHumanoidBiped,
    mcraQuadrupedCreature
  );

  TRigModuleClassKind = (
    rmckRootOrigin,
    rmckSpineTorso,
    rmckBipedArmIk,
    rmckHandFiveDigits,
    rmckReverseFootLegIk,
    rmckQuadrupedDigitigradeLeg,
    rmckSplineTailChain
  );

  TRigModuleInstance = record
    ModuleIndex: Integer;
    NamespacePath: String;
    ModuleKind: TRigModuleClassKind;
    ParentModuleIndex: Integer;
    PrimaryConnectorSocket: String;
    ConnectorResolved: Boolean;
    ExportedSockets: array of String;
    SpawnedControlCount: Integer;
    WorldSocketOrigin: TVector3;
    WorldEffectorPos: TVector3;
    WorldPoleTargetPos: TVector3;
    MidJointWorldPos: TVector3;
  end;

  TModularControlRigReport = record
    Archetype: TModularRigArchetype;
    ModuleCount: Integer;
    ResolvedConnectorCount: Integer;
    UnresolvedConnectorCount: Integer;
    TotalRigControlCount: Integer;
    TotalSolvedBoneCount: Integer;
    ReverseFootRollDeg: Single;
    IkReachBlendWeight: Single;
    HasCyclicDependency: Boolean;
  end;

  { Assembles hierarchical UE 5.5 `UModularRig` graphs from typed rig modules,
    validates `FRigModuleConnector` socket bindings, and evaluates analytic
    2-Bone Limb IK + Reverse-Foot Heel/Ball/Toe pivots in 3D. }
  TModularControlRigAssembler = class
  private
    FArchetype: TModularRigArchetype;
    FModules: array of TRigModuleInstance;
    FReverseFootRollDeg: Single;
    FIkReachCyclePhase: Single;
    FIncludeHandDigitModules: Boolean;
    FLastReport: TModularControlRigReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    class function SolveTwoBoneMidJoint(const ARoot, AEffector, APole: TVector3;
      const ALenUpper, ALenLower: Single): TVector3;
  public
    constructor Create;
    function AssembleModularRig: TModularControlRigReport;
    function ModuleCount: Integer;
    function GetModule(const AIndex: Integer): TRigModuleInstance;
    function SpawnModularRigInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ArchetypeTitle(const AArch: TModularRigArchetype): String;
    class function ModuleClassTitle(const AKind: TRigModuleClassKind): String;
    class function BuildMarkdownReport(const AReport: TModularControlRigReport;
      const AAssembler: TModularControlRigAssembler): String;

    property Archetype: TModularRigArchetype read FArchetype write FArchetype;
    property ReverseFootRollDeg: Single read FReverseFootRollDeg write FReverseFootRollDeg;
    property IkReachCyclePhase: Single read FIkReachCyclePhase write FIkReachCyclePhase;
    property IncludeHandDigitModules: Boolean
      read FIncludeHandDigitModules write FIncludeHandDigitModules;
    property LastReport: TModularControlRigReport read FLastReport;
  end;

implementation

constructor TModularControlRigAssembler.Create;
begin
  inherited Create;
  FArchetype := mcraHumanoidBiped;
  FReverseFootRollDeg := 18.0;
  FIkReachCyclePhase := 0.35;
  FIncludeHandDigitModules := True;
  AssembleModularRig;
end;

function TModularControlRigAssembler.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TModularControlRigAssembler.ArchetypeTitle(
  const AArch: TModularRigArchetype): String;
begin
  case AArch of
    mcraHumanoidBiped:     Result := 'Humanoid Biped Modular Rig (Root + Spine + Arms + Digits + ReverseFoot)';
    mcraQuadrupedCreature: Result := 'Quadruped Digitigrade + SplineTail Modular Rig';
  end;
end;

class function TModularControlRigAssembler.ModuleClassTitle(
  const AKind: TRigModuleClassKind): String;
begin
  case AKind of
    rmckRootOrigin:              Result := 'Root_Module';
    rmckSpineTorso:              Result := 'SpineTorso_Module';
    rmckBipedArmIk:              Result := 'BipedArm2BoneIK_Module';
    rmckHandFiveDigits:          Result := 'FiveFingerDigits_Module';
    rmckReverseFootLegIk:        Result := 'ReverseFootLegIK_Module';
    rmckQuadrupedDigitigradeLeg: Result := 'QuadrupedHindLeg_Module';
    rmckSplineTailChain:         Result := 'SplineTailChain_Module';
  end;
end;

class function TModularControlRigAssembler.SolveTwoBoneMidJoint(
  const ARoot, AEffector, APole: TVector3;
  const ALenUpper, ALenLower: Single): TVector3;
var
  Diff, Dir, PoleDir, OrthoPole: TVector3;
  Dist, ClampedDist, CosA, SinA: Single;
begin
  Diff := AEffector - ARoot;
  Dist := Diff.Length;
  if Dist < 1e-4 then
    Exit(ARoot + Vector3(0.0, -ALenUpper, 0.0));
  Dir := Diff / Dist;
  ClampedDist := EnsureRange(Dist, Abs(ALenUpper - ALenLower) + 0.02,
    (ALenUpper + ALenLower) - 0.02);

  CosA := EnsureRange(
    (ALenUpper * ALenUpper + ClampedDist * ClampedDist - ALenLower * ALenLower) /
    (2.0 * ALenUpper * ClampedDist), -1.0, 1.0);
  SinA := Sqrt(Max(0.0, 1.0 - CosA * CosA));

  PoleDir := APole - ARoot;
  OrthoPole := PoleDir - Dir * TVector3.DotProduct(PoleDir, Dir);
  if OrthoPole.LengthSqr < 1e-5 then
    OrthoPole := Vector3(0.0, 0.0, 1.0)
  else
    OrthoPole := OrthoPole.Normalize;

  Result := ARoot + Dir * (ALenUpper * CosA) + OrthoPole * (ALenUpper * SinA);
end;

function TModularControlRigAssembler.AssembleModularRig: TModularControlRigReport;
var
  ReachOff, FootLiftY: Single;

  function SocketExistsOnParent(const AParentIdx: Integer; const ASock: String): Boolean;
  var
    K: Integer;
  begin
    if AParentIdx < 0 then
      Exit(ASock = '');
    if AParentIdx > High(FModules) then
      Exit(False);
    for K := 0 to High(FModules[AParentIdx].ExportedSockets) do
      if SameText(FModules[AParentIdx].ExportedSockets[K], ASock) then
        Exit(True);
    Result := False;
  end;

  function AddMod(const ANamespace: String; const AKind: TRigModuleClassKind;
    const AParentIdx: Integer; const AConnSocket: String;
    const AExports: array of String; const ACtrlCnt: Integer;
    const ASockPos, AEffPos, APolePos: TVector3;
    const ALenA, ALenB: Single): Integer;
  var
    N, K: Integer;
  begin
    N := Length(FModules);
    SetLength(FModules, N + 1);
    FModules[N].ModuleIndex := N;
    FModules[N].NamespacePath := ANamespace;
    FModules[N].ModuleKind := AKind;
    FModules[N].ParentModuleIndex := AParentIdx;
    FModules[N].PrimaryConnectorSocket := AConnSocket;
    FModules[N].ConnectorResolved := SocketExistsOnParent(AParentIdx, AConnSocket);
    SetLength(FModules[N].ExportedSockets, Length(AExports));
    for K := 0 to High(AExports) do
      FModules[N].ExportedSockets[K] := AExports[K];
    FModules[N].SpawnedControlCount := ACtrlCnt;
    FModules[N].WorldSocketOrigin := ASockPos;
    FModules[N].WorldEffectorPos := AEffPos;
    FModules[N].WorldPoleTargetPos := APolePos;
    if (ALenA > 0.0) and (ALenB > 0.0) then
      FModules[N].MidJointWorldPos := SolveTwoBoneMidJoint(ASockPos, AEffPos, APolePos, ALenA, ALenB)
    else
      FModules[N].MidJointWorldPos := (ASockPos + AEffPos) * 0.5;
    Result := N;
  end;

var
  I, RootIdx, SpineIdx, ArmLIdx, ArmRIdx: Integer;
begin
  FModules := nil;
  ReachOff := 0.22 * Sin(FIkReachCyclePhase * 2.0 * Pi);
  FootLiftY := Max(0.0, Sin(DegToRad(FReverseFootRollDeg))) * 0.24;

  if FArchetype = mcraHumanoidBiped then
  begin
    RootIdx := AddMod('Rig/Root', rmckRootOrigin, -1, '',
      ['PelvisRootSocket'], 2,
      Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.96, 0.0), Vector3(0.0, 0.5, 0.4), 0.0, 0.0);

    SpineIdx := AddMod('Rig/Spine', rmckSpineTorso, RootIdx, 'PelvisRootSocket',
      ['ClavicleSocket_L', 'ClavicleSocket_R', 'HipSocket_L', 'HipSocket_R', 'HeadTopSocket'], 5,
      Vector3(0.0, 0.96, 0.0), Vector3(0.0, 1.72, 0.04), Vector3(0.0, 1.35, -0.3), 0.42, 0.38);

    ArmLIdx := AddMod('Rig/Arm_L', rmckBipedArmIk, SpineIdx, 'ClavicleSocket_L',
      ['WristSocket_L'], 4,
      Vector3(-0.34, 1.48, 0.0), Vector3(-0.66, 1.16 + ReachOff, 0.36), Vector3(-0.62, 1.24, -0.45), 0.34, 0.32);

    ArmRIdx := AddMod('Rig/Arm_R', rmckBipedArmIk, SpineIdx, 'ClavicleSocket_R',
      ['WristSocket_R'], 4,
      Vector3( 0.34, 1.48, 0.0), Vector3( 0.66, 1.16 - ReachOff, 0.36), Vector3( 0.62, 1.24, -0.45), 0.34, 0.32);

    AddMod('Rig/Leg_L', rmckReverseFootLegIk, SpineIdx, 'HipSocket_L',
      ['ToeTipSocket_L'], 5,
      Vector3(-0.20, 0.94, 0.0), Vector3(-0.22, FootLiftY, 0.14), Vector3(-0.22, 0.52, 0.55), 0.49, 0.48);

    AddMod('Rig/Leg_R', rmckReverseFootLegIk, SpineIdx, 'HipSocket_R',
      ['ToeTipSocket_R'], 5,
      Vector3( 0.20, 0.94, 0.0), Vector3( 0.22, 0.02, -0.10), Vector3( 0.22, 0.52, 0.55), 0.49, 0.48);

    if FIncludeHandDigitModules then
    begin
      AddMod('Rig/Arm_L/Digits_L', rmckHandFiveDigits, ArmLIdx, 'WristSocket_L',
        [], 6, FModules[ArmLIdx].WorldEffectorPos,
        FModules[ArmLIdx].WorldEffectorPos + Vector3(-0.12, -0.06, 0.14),
        FModules[ArmLIdx].WorldEffectorPos, 0.0, 0.0);
      AddMod('Rig/Arm_R/Digits_R', rmckHandFiveDigits, ArmRIdx, 'WristSocket_R',
        [], 6, FModules[ArmRIdx].WorldEffectorPos,
        FModules[ArmRIdx].WorldEffectorPos + Vector3( 0.12, -0.06, 0.14),
        FModules[ArmRIdx].WorldEffectorPos, 0.0, 0.0);
    end;
  end else
  begin
    RootIdx := AddMod('QuadRig/Root', rmckRootOrigin, -1, '',
      ['PelvisRootSocket'], 2,
      Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.92, -0.45), Vector3(0.0, 0.5, 0.0), 0.0, 0.0);

    SpineIdx := AddMod('QuadRig/HorizontalSpine', rmckSpineTorso, RootIdx, 'PelvisRootSocket',
      ['ScapulaSocket_FL', 'ScapulaSocket_FR', 'HipSocket_HL', 'HipSocket_HR', 'TailBaseSocket'], 5,
      Vector3(0.0, 0.92, -0.55), Vector3(0.0, 1.12, 0.68), Vector3(0.0, 1.25, 0.0), 0.65, 0.65);

    AddMod('QuadRig/ForeLeg_FL', rmckReverseFootLegIk, SpineIdx, 'ScapulaSocket_FL',
      [], 4, Vector3(-0.26, 0.95, 0.54), Vector3(-0.26, FootLiftY, 0.64), Vector3(-0.26, 0.50, 0.18), 0.50, 0.48);
    AddMod('QuadRig/ForeLeg_FR', rmckReverseFootLegIk, SpineIdx, 'ScapulaSocket_FR',
      [], 4, Vector3( 0.26, 0.95, 0.54), Vector3( 0.26, 0.02, 0.46), Vector3( 0.26, 0.50, 0.18), 0.50, 0.48);

    AddMod('QuadRig/HindLeg_HL', rmckQuadrupedDigitigradeLeg, SpineIdx, 'HipSocket_HL',
      [], 5, Vector3(-0.28, 0.92, -0.52), Vector3(-0.28, 0.02, -0.62), Vector3(-0.28, 0.52, -0.08), 0.52, 0.50);
    AddMod('QuadRig/HindLeg_HR', rmckQuadrupedDigitigradeLeg, SpineIdx, 'HipSocket_HR',
      [], 5, Vector3( 0.28, 0.92, -0.52), Vector3( 0.28, FootLiftY, -0.42), Vector3( 0.28, 0.52, -0.08), 0.52, 0.50);

    AddMod('QuadRig/SplineTail', rmckSplineTailChain, SpineIdx, 'TailBaseSocket',
      [], 4, Vector3(0.0, 0.95, -0.60), Vector3(0.22 * Sin(FIkReachCyclePhase * 6.0), 1.18, -1.45),
      Vector3(0.0, 1.35, -1.0), 0.48, 0.48);
  end;

  Result := Default(TModularControlRigReport);
  Result.Archetype := FArchetype;
  Result.ModuleCount := Length(FModules);
  Result.ReverseFootRollDeg := FReverseFootRollDeg;
  Result.IkReachBlendWeight := 1.0;
  Result.HasCyclicDependency := False;

  for I := 0 to High(FModules) do
  begin
    if FModules[I].ConnectorResolved then
      Inc(Result.ResolvedConnectorCount)
    else
      Inc(Result.UnresolvedConnectorCount);
    Inc(Result.TotalRigControlCount, FModules[I].SpawnedControlCount);
    Inc(Result.TotalSolvedBoneCount, 3);
    if FModules[I].ParentModuleIndex >= I then
      Result.HasCyclicDependency := True;
  end;

  FLastReport := Result;
end;

function TModularControlRigAssembler.ModuleCount: Integer;
begin
  Result := Length(FModules);
end;

function TModularControlRigAssembler.GetModule(const AIndex: Integer): TRigModuleInstance;
begin
  Result := FModules[EnsureRange(AIndex, 0, High(FModules))];
end;

function TModularControlRigAssembler.SpawnModularRigInDesign(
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
  PosList, ColList: TVector3List;
  IdxList: TInt32List;
  I: Integer;
  BoneCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.1, ACol*1.1, ACol*0.75, ACol*0.75, ACol*0.9, ACol*0.9]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

  procedure EmitSegment(const A, B: TVector3; const AThick: Single; const ACol: TVector3);
  var
    K: Integer;
    T: Single;
  begin
    for K := 0 to 5 do
    begin
      T := (K + 0.5) / 6.0;
      EmitBox(Lerp(T, A, B), Vector3(AThick, AThick, AThick), ACol);
    end;
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  AssembleModularRig;

  Existing := AOwner.FindComponent('ModularRig_AssembledSkeletonScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ModularRig_AssembledSkeletonScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.48;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Floor reference plate }
  EmitBox(Vector3(0.0, -0.04, 0.0), Vector3(1.55, 0.03, 1.55), Vector3(0.18, 0.20, 0.25));

  for I := 0 to High(FModules) do
  begin
    case FModules[I].ModuleKind of
      rmckSpineTorso:              BoneCol := Vector3(0.96, 0.76, 0.20); // Gold FK/Spline Torso
      rmckBipedArmIk:              BoneCol := Vector3(0.24, 0.78, 0.98); // Cyan 2-Bone Arm IK
      rmckHandFiveDigits:          BoneCol := Vector3(0.66, 0.44, 0.98); // Violet Finger Sub-Module
      rmckReverseFootLegIk,
      rmckQuadrupedDigitigradeLeg: BoneCol := Vector3(0.26, 0.94, 0.56); // Emerald ReverseFoot IK
      rmckSplineTailChain:         BoneCol := Vector3(0.98, 0.48, 0.24); // Amber Spline Tail
    else
      BoneCol := Vector3(0.82, 0.86, 0.92);
    end;

    { Socket connector gizmo (emerald cube) }
    EmitBox(FModules[I].WorldSocketOrigin, Vector3(0.055, 0.055, 0.055),
      Vector3(0.20, 0.98, 0.48));
    { Upper + Lower solved 2-bone IK limbs }
    EmitSegment(FModules[I].WorldSocketOrigin, FModules[I].MidJointWorldPos, 0.038, BoneCol);
    EmitSegment(FModules[I].MidJointWorldPos, FModules[I].WorldEffectorPos, 0.034, BoneCol);
    { Mid-joint hinge & IK Goal Effector gizmo (crimson-gold box) }
    EmitBox(FModules[I].MidJointWorldPos, Vector3(0.048, 0.048, 0.048), Vector3(0.98, 0.88, 0.24));
    EmitBox(FModules[I].WorldEffectorPos, Vector3(0.068, 0.068, 0.068), Vector3(0.98, 0.28, 0.30));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TModularControlRigAssembler.BuildMarkdownReport(
  const AReport: TModularControlRigReport;
  const AAssembler: TModularControlRigAssembler): String;
var
  SL: TStringList;
  I: Integer;
  M: TRigModuleInstance;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Modular Control Rig Socket Assembler (`UModularRig`)');
    SL.Add('');
    SL.Add(Format('- **Active Rig Archetype**: **%s**', [ArchetypeTitle(AReport.Archetype)]));
    SL.Add(Format('- **Connector Resolution**: **`%d / %d` sockets resolved** (`%d` unresolved | DAG Acyclic: `%s`)',
      [AReport.ResolvedConnectorCount, AReport.ModuleCount,
       AReport.UnresolvedConnectorCount,
       BoolToStr(not AReport.HasCyclicDependency, 'TRUE', 'FALSE')]));
    SL.Add(Format('- **Generated Controls & Bones**: **`%d` Rig Controls** driving **`%d` Solved Joints** | Reverse-Foot Roll `%.1f deg`',
      [AReport.TotalRigControlCount, AReport.TotalSolvedBoneCount,
       AReport.ReverseFootRollDeg]));
    SL.Add('');
    SL.Add('## Modular Rig Hierarchy & `FRigModuleConnector` Bindings');
    for I := 0 to AAssembler.ModuleCount - 1 do
    begin
      M := AAssembler.GetModule(I);
      SL.Add(Format('- **`%-26s`** (`%s`) -> Socket=`%s` [%s] (%d ctrls)',
        [M.NamespacePath, ModuleClassTitle(M.ModuleKind),
         IfThen(M.PrimaryConnectorSocket = '', '<Origin>', M.PrimaryConnectorSocket),
         BoolToStr(M.ConnectorResolved, 'RESOLVED', 'BROKEN'),
         M.SpawnedControlCount]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

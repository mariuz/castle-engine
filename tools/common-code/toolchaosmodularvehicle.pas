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

{ Unreal Engine 5.5 `Chaos Modular Vehicle` & `UClusterUnionComponent`
  Constructible Rigid-Body Weld / Detach & Parallel-Axis Inertia Solver
  (@link(TChaosModularVehicleSimulator) — `UClusterUnionComponent` &
  `UChaosModularVehicleComponent` Parity, Phase 434). }
unit ToolChaosModularVehicle;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TChaosModularRigPreset = (
    cmrpFullArmored8ModuleUnion,
    cmrpPortSideDetachedDamage,
    cmrpLightweightJetScout
  );

  TChaosModuleSocketRole = (
    cmsrChassisCore,
    cmsrPoweredWheel,
    cmsrVectoredThruster,
    cmsrPayloadTurret
  );

  TChaosUnionModulePart = record
    PartIndex: Integer;
    PartName: String;
    Role: TChaosModuleSocketRole;
    MassKg: Single;
    LocalOffsetM: TVector3;
    HalfExtentsM: TVector3;
    PropulsionForceN: Single;
    BreakStrainLimitKn: Single;
    AttachedToUnion: Boolean;
  end;

  TChaosModularClusterReport = record
    ActivePreset: TChaosModularRigPreset;
    TotalModules8: Integer;
    AttachedModuleCount: Integer;
    DetachedDebrisCount: Integer;
    TotalClusterMassKg: Single;
    CompositeCenterOfMass: TVector3;
    InertiaTensorDiagKgM2: TVector3;
    TotalPropulsionForceN: Single;
    ThrustToWeightRatio: Single;
    AsymmetricYawTorqueNm: Single;
  end;

  { Evaluates UE 5.5 `UClusterUnionComponent` live module welding/detachment,
    Steiner Parallel-Axis composite mass/inertia tensor updates, and asymmetric
    thruster yaw torque on `UChaosModularVehicleComponent` assemblies. }
  TChaosModularVehicleSimulator = class
  private
    FPreset: TChaosModularRigPreset;
    FParts: array[0..7] of TChaosUnionModulePart;
    FLastReport: TChaosModularClusterReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateClusterUnion: TChaosModularClusterReport;
    function GetModulePart(const AIndex: Integer): TChaosUnionModulePart;
    function SpawnModularClusterInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TChaosModularRigPreset): String;
    class function RoleTitle(const ARole: TChaosModuleSocketRole): String;
    class function BuildMarkdownReport(const AReport: TChaosModularClusterReport;
      const ASim: TChaosModularVehicleSimulator): String;

    property ActivePreset: TChaosModularRigPreset read FPreset write FPreset;
    property LastReport: TChaosModularClusterReport read FLastReport;
  end;

implementation

constructor TChaosModularVehicleSimulator.Create;
begin
  inherited Create;
  FPreset := cmrpFullArmored8ModuleUnion;
  EvaluateClusterUnion;
end;

function TChaosModularVehicleSimulator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TChaosModularVehicleSimulator.PresetTitle(
  const APreset: TChaosModularRigPreset): String;
begin
  case APreset of
    cmrpFullArmored8ModuleUnion: Result := 'Full 8-Module Armored ClusterUnion (Balanced)';
    cmrpPortSideDetachedDamage:  Result := 'Port Booster + FL Wheel Detached (Impact Breakoff)';
    cmrpLightweightJetScout:     Result := 'Lightweight 6-Module Jet Scout (Turret Stripped)';
  end;
end;

class function TChaosModularVehicleSimulator.RoleTitle(
  const ARole: TChaosModuleSocketRole): String;
begin
  case ARole of
    cmsrChassisCore:      Result := 'ChassisCore';
    cmsrPoweredWheel:     Result := 'PoweredWheel';
    cmsrVectoredThruster: Result := 'JetThruster';
    cmsrPayloadTurret:    Result := 'PayloadTurret';
  end;
end;

function TChaosModularVehicleSimulator.EvaluateClusterUnion: TChaosModularClusterReport;
var
  I: Integer;
  WeightedPos, R, BoxI: TVector3;
  M, Wx, Wy, Wz: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActivePreset := FPreset;
  Result.TotalModules8 := 8;

  { Define 8 Constructible Vehicle Modules }
  FParts[0].PartName := 'CoreChassis_Frame';
  FParts[0].Role := cmsrChassisCore;
  FParts[0].MassKg := 220.0;
  FParts[0].LocalOffsetM := Vector3(0.0, 0.55, 0.0);
  FParts[0].HalfExtentsM := Vector3(0.68, 0.24, 1.35);
  FParts[0].PropulsionForceN := 0.0;
  FParts[0].BreakStrainLimitKn := 999.0;
  FParts[0].AttachedToUnion := True;

  FParts[1].PartName := 'Wheel_FrontLeft';
  FParts[1].Role := cmsrPoweredWheel;
  FParts[1].MassKg := 38.0;
  FParts[1].LocalOffsetM := Vector3(-0.92, 0.34, -0.98);
  FParts[1].HalfExtentsM := Vector3(0.18, 0.34, 0.34);
  FParts[1].PropulsionForceN := 1450.0;
  FParts[1].BreakStrainLimitKn := 42.0;
  FParts[1].AttachedToUnion := FPreset <> cmrpPortSideDetachedDamage;

  FParts[2].PartName := 'Wheel_FrontRight';
  FParts[2].Role := cmsrPoweredWheel;
  FParts[2].MassKg := 38.0;
  FParts[2].LocalOffsetM := Vector3( 0.92, 0.34, -0.98);
  FParts[2].HalfExtentsM := Vector3(0.18, 0.34, 0.34);
  FParts[2].PropulsionForceN := 1450.0;
  FParts[2].BreakStrainLimitKn := 42.0;
  FParts[2].AttachedToUnion := True;

  FParts[3].PartName := 'Wheel_RearLeft';
  FParts[3].Role := cmsrPoweredWheel;
  FParts[3].MassKg := 42.0;
  FParts[3].LocalOffsetM := Vector3(-0.92, 0.34,  0.98);
  FParts[3].HalfExtentsM := Vector3(0.20, 0.34, 0.34);
  FParts[3].PropulsionForceN := 1650.0;
  FParts[3].BreakStrainLimitKn := 48.0;
  FParts[3].AttachedToUnion := True;

  FParts[4].PartName := 'Wheel_RearRight';
  FParts[4].Role := cmsrPoweredWheel;
  FParts[4].MassKg := 42.0;
  FParts[4].LocalOffsetM := Vector3( 0.92, 0.34,  0.98);
  FParts[4].HalfExtentsM := Vector3(0.20, 0.34, 0.34);
  FParts[4].PropulsionForceN := 1650.0;
  FParts[4].BreakStrainLimitKn := 48.0;
  FParts[4].AttachedToUnion := True;

  FParts[5].PartName := 'Thruster_PortPod';
  FParts[5].Role := cmsrVectoredThruster;
  FParts[5].MassKg := 74.0;
  FParts[5].LocalOffsetM := Vector3(-0.98, 0.78,  0.65);
  FParts[5].HalfExtentsM := Vector3(0.24, 0.22, 0.58);
  FParts[5].PropulsionForceN := 3200.0;
  FParts[5].BreakStrainLimitKn := 36.0;
  FParts[5].AttachedToUnion := FPreset <> cmrpPortSideDetachedDamage;

  FParts[6].PartName := 'Thruster_StarboardPod';
  FParts[6].Role := cmsrVectoredThruster;
  FParts[6].MassKg := 74.0;
  FParts[6].LocalOffsetM := Vector3( 0.98, 0.78,  0.65);
  FParts[6].HalfExtentsM := Vector3(0.24, 0.22, 0.58);
  FParts[6].PropulsionForceN := 3200.0;
  FParts[6].BreakStrainLimitKn := 36.0;
  FParts[6].AttachedToUnion := True;

  FParts[7].PartName := 'Dorsal_RadarBattery';
  FParts[7].Role := cmsrPayloadTurret;
  FParts[7].MassKg := 112.0;
  FParts[7].LocalOffsetM := Vector3(0.0, 1.06, -0.10);
  FParts[7].HalfExtentsM := Vector3(0.42, 0.28, 0.48);
  FParts[7].PropulsionForceN := 0.0;
  FParts[7].BreakStrainLimitKn := 55.0;
  FParts[7].AttachedToUnion := FPreset <> cmrpLightweightJetScout;

  { 1. Composite Mass & Center of Mass }
  WeightedPos := TVector3.Zero;
  for I := 0 to 7 do
  begin
    FParts[I].PartIndex := I;
    if FParts[I].AttachedToUnion then
    begin
      Inc(Result.AttachedModuleCount);
      Result.TotalClusterMassKg := Result.TotalClusterMassKg + FParts[I].MassKg;
      WeightedPos := WeightedPos + (FParts[I].LocalOffsetM * FParts[I].MassKg);
      Result.TotalPropulsionForceN := Result.TotalPropulsionForceN + FParts[I].PropulsionForceN;
    end else
      Inc(Result.DetachedDebrisCount);
  end;

  if Result.TotalClusterMassKg > 0.01 then
    Result.CompositeCenterOfMass := WeightedPos / Result.TotalClusterMassKg;

  { 2. Steiner Parallel-Axis Theorem Diagonal Inertia Tensor + Yaw Torque }
  for I := 0 to 7 do
    if FParts[I].AttachedToUnion then
    begin
      M := FParts[I].MassKg;
      Wx := FParts[I].HalfExtentsM.X * 2.0;
      Wy := FParts[I].HalfExtentsM.Y * 2.0;
      Wz := FParts[I].HalfExtentsM.Z * 2.0;
      BoxI := Vector3(
        (M / 12.0) * (Wy * Wy + Wz * Wz),
        (M / 12.0) * (Wx * Wx + Wz * Wz),
        (M / 12.0) * (Wx * Wx + Wy * Wy));
      R := FParts[I].LocalOffsetM - Result.CompositeCenterOfMass;
      Result.InertiaTensorDiagKgM2 := Result.InertiaTensorDiagKgM2 + BoxI + Vector3(
        M * (R.Y * R.Y + R.Z * R.Z),
        M * (R.X * R.X + R.Z * R.Z),
        M * (R.X * R.X + R.Y * R.Y));

      { Forward -Z propulsion creates yaw torque around Y proportional to lever arm R.X }
      Result.AsymmetricYawTorqueNm :=
        Result.AsymmetricYawTorqueNm + R.X * FParts[I].PropulsionForceN;
    end;

  Result.ThrustToWeightRatio :=
    Result.TotalPropulsionForceN / Max(1.0, Result.TotalClusterMassKg * 9.81);

  FLastReport := Result;
end;

function TChaosModularVehicleSimulator.GetModulePart(
  const AIndex: Integer): TChaosUnionModulePart;
begin
  Result := FParts[EnsureRange(AIndex, 0, 7)];
end;

function TChaosModularVehicleSimulator.SpawnModularClusterInDesign(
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
  DrawPos, PartCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.15, ACol*1.15, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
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

  EvaluateClusterUnion;

  Existing := AOwner.FindComponent('Chaos_ModularVehicleClusterScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Chaos_ModularVehicleClusterScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.34;
  Mat.Metallic := 0.22;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.1, 0.05, 3.1), Vector3(0.14, 0.15, 0.19));

  for I := 0 to 7 do
  begin
    if FParts[I].AttachedToUnion then
    begin
      DrawPos := FParts[I].LocalOffsetM;
      case FParts[I].Role of
        cmsrChassisCore:      PartCol := Vector3(0.28, 0.56, 0.90);
        cmsrPoweredWheel:     PartCol := Vector3(0.26, 0.28, 0.34);
        cmsrVectoredThruster: PartCol := Vector3(0.20, 0.86, 0.68);
        cmsrPayloadTurret:    PartCol := Vector3(0.92, 0.68, 0.22);
      end;
    end else
    begin
      { Detached Debris Resting Offset on Proving-Ground Floor }
      DrawPos := Vector3(FParts[I].LocalOffsetM.X * 1.85, 0.22, FParts[I].LocalOffsetM.Z + 0.55);
      PartCol := Vector3(0.84, 0.32, 0.28);
    end;
    EmitBox(DrawPos, FParts[I].HalfExtentsM, PartCol);
  end;

  { Composite Center-of-Mass Golden Crosshair Marker }
  EmitBox(FLastReport.CompositeCenterOfMass + Vector3(0, 0.72, 0),
    Vector3(0.13, 0.13, 0.13), Vector3(0.98, 0.88, 0.20));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TChaosModularVehicleSimulator.BuildMarkdownReport(
  const AReport: TChaosModularClusterReport;
  const ASim: TChaosModularVehicleSimulator): String;
var
  SL: TStringList;
  I: Integer;
  Pt: TChaosUnionModulePart;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Chaos Modular Vehicle` & `UClusterUnionComponent` Studio');
    SL.Add('');
    SL.Add(Format('- **Active Cluster Assembly**: **%s**', [PresetTitle(AReport.ActivePreset)]));
    SL.Add(Format('- **Union Topology**: `%d / %d` welded modules (`%d` detached debris) | Mass **`%.1f kg`**',
      [AReport.AttachedModuleCount, AReport.TotalModules8,
       AReport.DetachedDebrisCount, AReport.TotalClusterMassKg]));
    SL.Add(Format('- **Composite Center of Mass**: `(%.3f, %.3f, %.3f) m`',
      [AReport.CompositeCenterOfMass.X, AReport.CompositeCenterOfMass.Y, AReport.CompositeCenterOfMass.Z]));
    SL.Add(Format('- **Steiner Inertia Tensor `Diag(I)`**: `(%.1f, %.1f, %.1f) kg*m^2`',
      [AReport.InertiaTensorDiagKgM2.X, AReport.InertiaTensorDiagKgM2.Y, AReport.InertiaTensorDiagKgM2.Z]));
    SL.Add(Format('- **Propulsion & Stability**: Thrust `%.0f N` (`T/W = %.2f`) | Asymmetric Yaw Torque **`%.1f N*m`**',
      [AReport.TotalPropulsionForceN, AReport.ThrustToWeightRatio, AReport.AsymmetricYawTorqueNm]));
    SL.Add('');
    SL.Add('## Modular Socket Parts');
    for I := 0 to 7 do
    begin
      Pt := ASim.GetModulePart(I);
      SL.Add(Format('- **`%s`** (`%s`): `%.0f kg` | Thrust `%.0f N` | State=`%s`',
        [Pt.PartName, RoleTitle(Pt.Role), Pt.MassKg, Pt.PropulsionForceN,
         BoolToStr(Pt.AttachedToUnion, 'WELDED', 'DETACHED')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

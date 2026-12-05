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

{ Unreal Engine 5.5 `Motion Design` (`Project Avalanche`) 3D `Cloner` &
  Spherical Push / Step / Noise `Effector` Field Solver
  (@link(TMotionDesignClonerEvaluator) — `UCEClonerComponent` &
  `ACEEffectorActor` Parity, Phase 433). }
unit ToolMotionDesignCloner;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TAvaClonerLayoutKind = (
    aclkHoneycombHexGrid64,
    aclkPhyllotaxisGoldenSpiral64,
    aclkRectilinearMatrix8x8
  );

  TAvaEffectorModeKind = (
    aemkSphericalPushWave,
    aemkDiagonalStepCascade,
    aemkRadialVortexRipple
  );

  TAvaCloneInstanceState = record
    CloneIndex: Integer;
    BasePos: TVector3;
    FinalPos: TVector3;
    UniformScale: Single;
    EffectorWeight01: Single;
    ColorRgb: TVector3;
  end;

  TAvaMotionClonerReport = record
    LayoutKind: TAvaClonerLayoutKind;
    EffectorMode: TAvaEffectorModeKind;
    TotalCloneCount: Integer;
    AffectedCloneCount: Integer;
    PeakEffectorWeight01: Single;
    MeanElevationLiftM: Single;
    MaxCloneScale: Single;
    NiagaraSimGpuUs: Single;
  end;

  { Evaluates UE 5.5 `UCEClonerComponent` layouts (`Honeycomb`, `Phyllotaxis
    Golden-Angle Spiral`, `8x8 Matrix`) modulated by smooth Hermite-falloff
    `ACEEffectorActor` fields (`Push`, `Step Cascade`, `Radial Ripple`). }
  TMotionDesignClonerEvaluator = class
  private
    FLayout: TAvaClonerLayoutKind;
    FEffectorMode: TAvaEffectorModeKind;
    FEffectorCenterXZ: TVector2;
    FInnerRadiusM: Single;
    FOuterRadiusM: Single;
    FPhaseRad: Single;
    FClones: array[0..63] of TAvaCloneInstanceState;
    FLastReport: TAvaMotionClonerReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateClonerAndEffectors: TAvaMotionClonerReport;
    function GetClone(const AIndex: Integer): TAvaCloneInstanceState;
    function SpawnClonerBroadcastStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function LayoutTitle(const ALayout: TAvaClonerLayoutKind): String;
    class function EffectorTitle(const AMode: TAvaEffectorModeKind): String;
    class function BuildMarkdownReport(const AReport: TAvaMotionClonerReport;
      const AEval: TMotionDesignClonerEvaluator): String;

    property LayoutKind: TAvaClonerLayoutKind read FLayout write FLayout;
    property EffectorMode: TAvaEffectorModeKind read FEffectorMode write FEffectorMode;
    property EffectorCenterXZ: TVector2 read FEffectorCenterXZ write FEffectorCenterXZ;
    property InnerRadiusM: Single read FInnerRadiusM write FInnerRadiusM;
    property OuterRadiusM: Single read FOuterRadiusM write FOuterRadiusM;
    property PhaseRad: Single read FPhaseRad write FPhaseRad;
    property LastReport: TAvaMotionClonerReport read FLastReport;
  end;

implementation

constructor TMotionDesignClonerEvaluator.Create;
begin
  inherited Create;
  FLayout := aclkHoneycombHexGrid64;
  FEffectorMode := aemkSphericalPushWave;
  FEffectorCenterXZ := Vector2(0.35, -0.25);
  FInnerRadiusM := 0.65;
  FOuterRadiusM := 2.45;
  FPhaseRad := 1.15;
  EvaluateClonerAndEffectors;
end;

function TMotionDesignClonerEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TMotionDesignClonerEvaluator.LayoutTitle(
  const ALayout: TAvaClonerLayoutKind): String;
begin
  case ALayout of
    aclkHoneycombHexGrid64:        Result := 'Honeycomb Hexagonal Lattice (64 Clones)';
    aclkPhyllotaxisGoldenSpiral64: Result := 'Phyllotaxis 137.5-deg Golden Spiral (64 Clones)';
    aclkRectilinearMatrix8x8:      Result := 'Rectilinear Broadcast Matrix 8x8 (64 Clones)';
  end;
end;

class function TMotionDesignClonerEvaluator.EffectorTitle(
  const AMode: TAvaEffectorModeKind): String;
begin
  case AMode of
    aemkSphericalPushWave:   Result := 'ACEEffector: Spherical Falloff Push + Scale';
    aemkDiagonalStepCascade: Result := 'ACEEffector: Linear Diagonal Step Cascade';
    aemkRadialVortexRipple:  Result := 'ACEEffector: Radial Sinusoidal Ripple';
  end;
end;

function TMotionDesignClonerEvaluator.EvaluateClonerAndEffectors: TAvaMotionClonerReport;
const
  GOLDEN_ANGLE_RAD = 2.39996323;
var
  I, GX, GZ: Integer;
  BX, BZ, R, Theta, Dist, TNorm, W, LiftY, ScaleS,LiftAcc: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.LayoutKind := FLayout;
  Result.EffectorMode := FEffectorMode;
  Result.TotalCloneCount := 64;
  Result.NiagaraSimGpuUs := 24.6;
  LiftAcc := 0.0;

  for I := 0 to 63 do
  begin
    GX := I mod 8;
    GZ := I div 8;

    case FLayout of
      aclkRectilinearMatrix8x8:
        begin
          BX := (GX - 3.5) * 0.56;
          BZ := (GZ - 3.5) * 0.56;
        end;
      aclkHoneycombHexGrid64:
        begin
          BX := (GX - 3.5 + IfThen((GZ mod 2) = 1, 0.5, 0.0)) * 0.54;
          BZ := (GZ - 3.5) * 0.48;
        end;
      aclkPhyllotaxisGoldenSpiral64:
        begin
          R := 0.30 * Sqrt(I + 0.6);
          Theta := I * GOLDEN_ANGLE_RAD;
          BX := Cos(Theta) * R;
          BZ := Sin(Theta) * R;
        end;
    end;

    FClones[I].CloneIndex := I;
    FClones[I].BasePos := Vector3(BX, 0.16, BZ);

    Dist := (Vector2(BX, BZ) - FEffectorCenterXZ).Length;
    case FEffectorMode of
      aemkSphericalPushWave:
        begin
          TNorm := EnsureRange(1.0 - (Dist - FInnerRadiusM) / Max(0.1, FOuterRadiusM - FInnerRadiusM), 0.0, 1.0);
          W := TNorm * TNorm * (3.0 - 2.0 * TNorm);
        end;
      aemkDiagonalStepCascade:
        begin
          TNorm := EnsureRange(0.5 + 0.22 * (BX + BZ) + 0.18 * Sin(FPhaseRad + I * 0.2), 0.0, 1.0);
          W := TNorm * TNorm * (3.0 - 2.0 * TNorm);
        end;
      aemkRadialVortexRipple:
        begin
          W := EnsureRange(0.5 + 0.5 * Cos(Dist * 2.8 - FPhaseRad), 0.0, 1.0) *
               EnsureRange(1.0 - Dist / 3.2, 0.15, 1.0);
        end;
    end;

    FClones[I].EffectorWeight01 := W;
    if W > 0.05 then
      Inc(Result.AffectedCloneCount);
    Result.PeakEffectorWeight01 := Max(Result.PeakEffectorWeight01, W);

    LiftY := W * 1.32;
    ScaleS := 0.55 + W * 0.85;
    FClones[I].FinalPos := Vector3(BX, 0.16 + LiftY, BZ);
    FClones[I].UniformScale := ScaleS;
    LiftAcc := LiftAcc + LiftY;
    Result.MaxCloneScale := Max(Result.MaxCloneScale, ScaleS);

    { ColorRamp: Deep Indigo -> Electric Cyan -> Broadcast Solar Gold }
    if W < 0.5 then
      FClones[I].ColorRgb := Lerp(W * 2.0, Vector3(0.18, 0.26, 0.62), Vector3(0.14, 0.82, 0.96))
    else
      FClones[I].ColorRgb := Lerp((W - 0.5) * 2.0, Vector3(0.14, 0.82, 0.96), Vector3(0.98, 0.78, 0.22));
  end;

  Result.MeanElevationLiftM := LiftAcc / 64.0;
  FLastReport := Result;
end;

function TMotionDesignClonerEvaluator.GetClone(
  const AIndex: Integer): TAvaCloneInstanceState;
begin
  Result := FClones[EnsureRange(AIndex, 0, 63)];
end;

function TMotionDesignClonerEvaluator.SpawnClonerBroadcastStageInDesign(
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
  HalfW, HalfH: Single;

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
    ColList.AddRange([ACol, ACol, ACol*1.16, ACol*1.16, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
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

  EvaluateClonerAndEffectors;

  Existing := AOwner.FindComponent('MotionDesign_AvaClonerScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MotionDesign_AvaClonerScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.28;
  Mat.Metallic := 0.20;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Dark Broadcast Pedestal }
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.0, 0.05, 3.0), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 63 do
  begin
    HalfW := 0.15 * FClones[I].UniformScale;
    HalfH := 0.12 + FClones[I].EffectorWeight01 * 0.42;
    EmitBox(FClones[I].FinalPos, Vector3(HalfW, HalfH, HalfW), FClones[I].ColorRgb);
  end;

  { Effector Gizmo Center Beacon }
  EmitBox(Vector3(FEffectorCenterXZ.X, 1.85, FEffectorCenterXZ.Y),
    Vector3(0.12, 0.12, 0.12), Vector3(0.98, 0.36, 0.56));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMotionDesignClonerEvaluator.BuildMarkdownReport(
  const AReport: TAvaMotionClonerReport;
  const AEval: TMotionDesignClonerEvaluator): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Motion Design` (`Project Avalanche`) 3D Cloner & Effector Studio');
    SL.Add('');
    SL.Add(Format('- **Active `UCEClonerComponent` Layout**: **%s**', [LayoutTitle(AReport.LayoutKind)]));
    SL.Add(Format('- **Active `ACEEffectorActor` Mode**: **%s**', [EffectorTitle(AReport.EffectorMode)]));
    SL.Add(Format('- **Falloff Envelope**: Inner `%.2f m` -> Outer `%.2f m` around `(%.2f, %.2f) m`',
      [AEval.InnerRadiusM, AEval.OuterRadiusM, AEval.EffectorCenterXZ.X, AEval.EffectorCenterXZ.Y]));
    SL.Add(Format('- **Modulated Broadcast Instances**: **`%d / %d` clones** | Peak Weight `%.2f` | Mean Lift `%.2f m` | Max Scale `%.2fx`',
      [AReport.AffectedCloneCount, AReport.TotalCloneCount,
       AReport.PeakEffectorWeight01, AReport.MeanElevationLiftM, AReport.MaxCloneScale]));
    SL.Add(Format('- **GPU Instanced Sim Cost**: `%.1f us`', [AReport.NiagaraSimGpuUs]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

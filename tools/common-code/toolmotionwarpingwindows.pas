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

{ Unreal Engine 5.5 `Motion Warping` Multi-Window `SkewWarp` Root-Motion
  Sync-Point Solver (@link(TMotionWarpingWindowSolver) —
  `UMotionWarpingComponent` & `URootMotionModifier_SkewWarp` Parity,
  Phase 438). }
unit ToolMotionWarpingWindows;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TMotionWarpTargetPreset = (
    mwtpAngledWallMantle285m,
    mwtpShortBarricadeVault125m,
    mwtpHighRooftopLeap360m
  );

  TMotionWarpModifierKind = (
    mwmkSkewWarpZeroError,
    mwmkUnwarpedAuthoredClip
  );

  TMotionWarpWindowSpan = record
    WindowIndex: Integer;
    NotifyName: String;
    SyncPointName: String;
    StartSec: Single;
    EndSec: Single;
    TargetPos: TVector3;
    TargetYawDeg: Single;
  end;

  TMotionWarpReport = record
    TargetPreset: TMotionWarpTargetPreset;
    ModifierKind: TMotionWarpModifierKind;
    WarpWindowCount: Integer;
    SampleCount: Integer;
    AuthoredClipDistanceM: Single;
    WarpedArcLengthM: Single;
    ApexSyncErrorMm: Single;
    LandingSyncErrorMm: Single;
    FinalYawDeg: Single;
  end;

  { Evaluates 3 `UAnimNotifyState_MotionWarping` windows (`Approach`,
    `ApexHandPlant`, `LandingSync`) using `URootMotionModifier_SkewWarp` vs
    unwarped root-motion extraction. }
  TMotionWarpingWindowSolver = class
  private
    FPreset: TMotionWarpTargetPreset;
    FModifier: TMotionWarpModifierKind;
    FWindows: array[0..2] of TMotionWarpWindowSpan;
    FAuthoredPts: array[0..24] of TVector3;
    FWarpedPts: array[0..24] of TVector3;
    FLastReport: TMotionWarpReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateMotionWarping: TMotionWarpReport;
    function GetWindow(const AIndex: Integer): TMotionWarpWindowSpan;
    function GetAuthoredSample(const AIndex: Integer): TVector3;
    function GetWarpedSample(const AIndex: Integer): TVector3;
    function SpawnMotionWarpArcInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TMotionWarpTargetPreset): String;
    class function ModifierTitle(const AMod: TMotionWarpModifierKind): String;
    class function BuildMarkdownReport(const AReport: TMotionWarpReport;
      const ASolver: TMotionWarpingWindowSolver): String;

    property TargetPreset: TMotionWarpTargetPreset read FPreset write FPreset;
    property ModifierKind: TMotionWarpModifierKind read FModifier write FModifier;
    property LastReport: TMotionWarpReport read FLastReport;
  end;

implementation

constructor TMotionWarpingWindowSolver.Create;
begin
  inherited Create;
  FPreset := mwtpAngledWallMantle285m;
  FModifier := mwmkSkewWarpZeroError;
  EvaluateMotionWarping;
end;

function TMotionWarpingWindowSolver.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TMotionWarpingWindowSolver.PresetTitle(
  const APreset: TMotionWarpTargetPreset): String;
begin
  case APreset of
    mwtpAngledWallMantle285m:    Result := 'Angled Wall Mantle (Dist 2.85m, Yaw +32 deg)';
    mwtpShortBarricadeVault125m: Result := 'Close Barricade Vault (Compressed 1.25m)';
    mwtpHighRooftopLeap360m:     Result := 'High Rooftop Gap Leap (Dist 3.60m, +1.15m Elev)';
  end;
end;

class function TMotionWarpingWindowSolver.ModifierTitle(
  const AMod: TMotionWarpModifierKind): String;
begin
  case AMod of
    mwmkSkewWarpZeroError:    Result := 'URootMotionModifier_SkewWarp (Exact Sync)';
    mwmkUnwarpedAuthoredClip: Result := 'Unwarped Authored Clip (1.80m Straight)';
  end;
end;

function TMotionWarpingWindowSolver.EvaluateMotionWarping: TMotionWarpReport;
var
  I: Integer;
  T, U: Single;
  ApexTarget, LandTarget, AuthApex, AuthLand: TVector3;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.TargetPreset := FPreset;
  Result.ModifierKind := FModifier;
  Result.WarpWindowCount := 3;
  Result.SampleCount := 25;
  Result.AuthoredClipDistanceM := 1.80;

  case FPreset of
    mwtpAngledWallMantle285m:
      begin
        ApexTarget := Vector3(0.42, 1.18, 1.48);
        LandTarget := Vector3(0.88, 0.00, 2.72);
        Result.FinalYawDeg := 32.0;
      end;
    mwtpShortBarricadeVault125m:
      begin
        ApexTarget := Vector3(0.00, 0.92, 0.62);
        LandTarget := Vector3(0.00, 0.00, 1.25);
        Result.FinalYawDeg := 0.0;
      end;
    mwtpHighRooftopLeap360m:
      begin
        ApexTarget := Vector3(-0.25, 1.72, 1.85);
        LandTarget := Vector3(-0.45, 1.15, 3.55);
        Result.FinalYawDeg := -14.0;
      end;
  end;

  FWindows[0].WindowIndex := 0;
  FWindows[0].NotifyName := 'ANS_MotionWarp_Approach';
  FWindows[0].SyncPointName := 'Sync_TakeoffToe';
  FWindows[0].StartSec := 0.00;
  FWindows[0].EndSec := 0.36;
  FWindows[0].TargetPos := ApexTarget * 0.42;
  FWindows[0].TargetYawDeg := Result.FinalYawDeg * 0.35;

  FWindows[1].WindowIndex := 1;
  FWindows[1].NotifyName := 'ANS_MotionWarp_ApexHandPlant';
  FWindows[1].SyncPointName := 'Sync_LedgeApex';
  FWindows[1].StartSec := 0.36;
  FWindows[1].EndSec := 0.72;
  FWindows[1].TargetPos := ApexTarget;
  FWindows[1].TargetYawDeg := Result.FinalYawDeg * 0.75;

  FWindows[2].WindowIndex := 2;
  FWindows[2].NotifyName := 'ANS_MotionWarp_LandingContact';
  FWindows[2].SyncPointName := 'Sync_LandingPlant';
  FWindows[2].StartSec := 0.72;
  FWindows[2].EndSec := 1.10;
  FWindows[2].TargetPos := LandTarget;
  FWindows[2].TargetYawDeg := Result.FinalYawDeg;

  AuthApex := Vector3(0.0, 0.96, 0.90);
  AuthLand := Vector3(0.0, 0.00, 1.80);

  for I := 0 to 24 do
  begin
    T := I / 24.0;
    FAuthoredPts[I] := Vector3(
      0.0,
      Sin(T * Pi) * 0.96,
      T * 1.80);

    if FModifier = mwmkUnwarpedAuthoredClip then
      FWarpedPts[I] := FAuthoredPts[I]
    else
    begin
      if I <= 12 then
      begin
        U := I / 12.0;
        FWarpedPts[I] := Vector3(
          ApexTarget.X * (U * U * (3.0 - 2.0 * U)),
          Sin(U * 0.5 * Pi) * ApexTarget.Y,
          ApexTarget.Z * U);
      end else
      begin
        U := (I - 12) / 12.0;
        FWarpedPts[I] := Vector3(
          Lerp(U, ApexTarget.X, LandTarget.X),
          Lerp(U * U, ApexTarget.Y, LandTarget.Y),
          Lerp(U, ApexTarget.Z, LandTarget.Z));
      end;
    end;

    if I > 0 then
      Result.WarpedArcLengthM :=
        Result.WarpedArcLengthM + (FWarpedPts[I] - FWarpedPts[I - 1]).Length;
  end;

  if FModifier = mwmkUnwarpedAuthoredClip then
  begin
    Result.ApexSyncErrorMm := (AuthApex - ApexTarget).Length * 1000.0;
    Result.LandingSyncErrorMm := (AuthLand - LandTarget).Length * 1000.0;
  end else
  begin
    Result.ApexSyncErrorMm := (FWarpedPts[12] - ApexTarget).Length * 1000.0;
    Result.LandingSyncErrorMm := (FWarpedPts[24] - LandTarget).Length * 1000.0;
  end;

  FLastReport := Result;
end;

function TMotionWarpingWindowSolver.GetWindow(
  const AIndex: Integer): TMotionWarpWindowSpan;
begin
  Result := FWindows[EnsureRange(AIndex, 0, 2)];
end;

function TMotionWarpingWindowSolver.GetAuthoredSample(
  const AIndex: Integer): TVector3;
begin
  Result := FAuthoredPts[EnsureRange(AIndex, 0, 24)];
end;

function TMotionWarpingWindowSolver.GetWarpedSample(
  const AIndex: Integer): TVector3;
begin
  Result := FWarpedPts[EnsureRange(AIndex, 0, 24)];
end;

function TMotionWarpingWindowSolver.SpawnMotionWarpArcInDesign(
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
  ZBias: TVector3;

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

  EvaluateMotionWarping;

  Existing := AOwner.FindComponent('MotionWarping_SyncArcScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MotionWarping_SyncArcScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.36;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  ZBias := Vector3(0.0, 0.0, -1.65);
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.8, 0.05, 3.2), Vector3(0.14, 0.16, 0.20));

  { Obstacle Wall / Vault Ledge + Landing Sync Pad }
  EmitBox(FWindows[1].TargetPos * Vector3(1, 0.5, 1) + ZBias,
    Vector3(0.75, FWindows[1].TargetPos.Y * 0.5, 0.20), Vector3(0.28, 0.34, 0.44));
  EmitBox(FWindows[2].TargetPos + ZBias + Vector3(0, 0.03, 0),
    Vector3(0.38, 0.03, 0.38), Vector3(0.22, 0.88, 0.54));

  { Authored Gray Reference Trajectory vs Warped Cyan/Gold Trajectory }
  for I := 0 to 24 do
  begin
    EmitBox(FAuthoredPts[I] + ZBias, Vector3(0.05, 0.05, 0.05), Vector3(0.45, 0.48, 0.54));
    EmitBox(FWarpedPts[I] + ZBias, Vector3(0.08, 0.08, 0.08),
      Lerp(I / 24.0, Vector3(0.22, 0.78, 0.98), Vector3(0.98, 0.78, 0.22)));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMotionWarpingWindowSolver.BuildMarkdownReport(
  const AReport: TMotionWarpReport;
  const ASolver: TMotionWarpingWindowSolver): String;
var
  SL: TStringList;
  I: Integer;
  W: TMotionWarpWindowSpan;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Motion Warping` (`UMotionWarpingComponent`) Sync-Point Studio');
    SL.Add('');
    SL.Add(Format('- **Dynamic World Target**: **%s**', [PresetTitle(AReport.TargetPreset)]));
    SL.Add(Format('- **Root-Motion Modifier**: **%s**', [ModifierTitle(AReport.ModifierKind)]));
    SL.Add(Format('- **Sync-Point Residual Error**: Apex **`%.2f mm`** | Landing **`%.2f mm`** | Warped Arc `%.2f m`',
      [AReport.ApexSyncErrorMm, AReport.LandingSyncErrorMm, AReport.WarpedArcLengthM]));
    SL.Add('');
    SL.Add('## `UAnimNotifyState_MotionWarping` Windows');
    for I := 0 to 2 do
    begin
      W := ASolver.GetWindow(I);
      SL.Add(Format('- **`%s`** (`%.2fs..%.2fs` -> `%s`): Target `(%.2f, %.2f, %.2f) m` | Yaw `%.1f deg`',
        [W.NotifyName, W.StartSec, W.EndSec, W.SyncPointName,
         W.TargetPos.X, W.TargetPos.Y, W.TargetPos.Z, W.TargetYawDeg]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

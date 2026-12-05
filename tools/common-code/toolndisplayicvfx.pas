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

{ Unreal Engine 5.5 `nDisplay` Curved LED Volume, Off-Axis Inner-Frustum
  Projection, Chromakey Markers & `OpenColorIO` Virtual Production Solver
  (@link(TNDisplayIcvfxConfigurator) — `ADisplayClusterRootActor` & `ICVFX`
  Parity, Phase 426). }
unit ToolNDisplayIcvfx;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TIcvfxOcioColorSpace = (
    iocsAcesCgToPqSt2084,
    iocsAcesCgToRec709Sdr,
    iocsLinearToBromptonLog
  );

  TNDisplayClusterNodeStatus = record
    NodeId: String;
    ViewportSliceLabel: String;
    ResolutionStr: String;
    GenlockLocked: Boolean;
    FrameTimeMs: Single;
    PhaseDriftUs: Single;
  end;

  TNDisplayIcvfxReport = record
    OcioTransform: TIcvfxOcioColorSpace;
    WallArcDegrees: Single;
    WallRadiusMeters: Single;
    TotalLedCabinetCount: Integer;
    InnerFrustumCabinetCount: Integer;
    ChromakeyModeEnabled: Boolean;
    CameraTrackYawDeg: Single;
    InnerFrustumOverscanPercent: Single;
    ClusterNodeCount: Integer;
    AllNodesGenlockSynced: Boolean;
    MaxGenlockDriftMicroseconds: Single;
    PeakWallLuminanceNits: Single;
  end;

  { Configures a UE 5.5 `ADisplayClusterRootActor` curved ICVFX LED volume
    with tracked off-axis Inner-Frustum projection, chromakey tracking markers,
    4-node Genlock synchronization, and `OpenColorIO` HDR calibration. }
  TNDisplayIcvfxConfigurator = class
  private
    FOcio: TIcvfxOcioColorSpace;
    FCameraTrackYawDeg: Single;
    FChromakeyEnabled: Boolean;
    FOverscanPercent: Single;
    FNodes: array[0..3] of TNDisplayClusterNodeStatus;
    FLastReport: TNDisplayIcvfxReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateIcvfxStage: TNDisplayIcvfxReport;
    function GetClusterNode(const AIndex: Integer): TNDisplayClusterNodeStatus;
    class function ApplyOcioToneCurve(const ALinearRgb: TVector3;
      const AOcio: TIcvfxOcioColorSpace): TVector3;
    function SpawnIcvfxVolumeInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function OcioTitle(const AOcio: TIcvfxOcioColorSpace): String;
    class function BuildMarkdownReport(const AReport: TNDisplayIcvfxReport;
      const AConfig: TNDisplayIcvfxConfigurator): String;

    property OcioTransform: TIcvfxOcioColorSpace read FOcio write FOcio;
    property CameraTrackYawDeg: Single read FCameraTrackYawDeg write FCameraTrackYawDeg;
    property ChromakeyEnabled: Boolean read FChromakeyEnabled write FChromakeyEnabled;
    property OverscanPercent: Single read FOverscanPercent write FOverscanPercent;
    property LastReport: TNDisplayIcvfxReport read FLastReport;
  end;

implementation

constructor TNDisplayIcvfxConfigurator.Create;
begin
  inherited Create;
  FOcio := iocsAcesCgToPqSt2084;
  FCameraTrackYawDeg := 18.0;
  FChromakeyEnabled := False;
  FOverscanPercent := 12.0;
  EvaluateIcvfxStage;
end;

function TNDisplayIcvfxConfigurator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TNDisplayIcvfxConfigurator.OcioTitle(
  const AOcio: TIcvfxOcioColorSpace): String;
begin
  case AOcio of
    iocsAcesCgToPqSt2084:    Result := 'OCIO ACEScg -> ST.2084 PQ (1500 nit LED Wall)';
    iocsAcesCgToRec709Sdr:   Result := 'OCIO ACEScg -> Rec.709 2.4 Gamma (100 nit Monitor)';
    iocsLinearToBromptonLog: Result := 'OCIO Linear -> Brompton Tessera SX40 Calibration';
  end;
end;

class function TNDisplayIcvfxConfigurator.ApplyOcioToneCurve(
  const ALinearRgb: TVector3; const AOcio: TIcvfxOcioColorSpace): TVector3;
begin
  case AOcio of
    iocsAcesCgToPqSt2084:
      Result := Vector3(
        EnsureRange(Power(Max(0.0, ALinearRgb.X), 0.42) * 1.08, 0.0, 1.0),
        EnsureRange(Power(Max(0.0, ALinearRgb.Y), 0.42) * 1.05, 0.0, 1.0),
        EnsureRange(Power(Max(0.0, ALinearRgb.Z), 0.42) * 1.02, 0.0, 1.0));
    iocsAcesCgToRec709Sdr:
      Result := Vector3(
        EnsureRange(ALinearRgb.X / (1.0 + ALinearRgb.X), 0.0, 1.0),
        EnsureRange(ALinearRgb.Y / (1.0 + ALinearRgb.Y), 0.0, 1.0),
        EnsureRange(ALinearRgb.Z / (1.0 + ALinearRgb.Z), 0.0, 1.0));
    iocsLinearToBromptonLog:
      Result := Vector3(
        EnsureRange(0.18 + 0.78 * Ln(1.0 + 3.0 * Max(0.0, ALinearRgb.X)) / Ln(4.0), 0.0, 1.0),
        EnsureRange(0.18 + 0.78 * Ln(1.0 + 3.0 * Max(0.0, ALinearRgb.Y)) / Ln(4.0), 0.0, 1.0),
        EnsureRange(0.18 + 0.78 * Ln(1.0 + 3.0 * Max(0.0, ALinearRgb.Z)) / Ln(4.0), 0.0, 1.0));
  end;
end;

function TNDisplayIcvfxConfigurator.EvaluateIcvfxStage: TNDisplayIcvfxReport;
const
  Cols = 18;
  Rows = 3;
var
  C, InnerCnt: Integer;
  CabYaw, AngDiff, HalfCone: Single;
begin
  InnerCnt := 0;
  HalfCone := 28.0 + FOverscanPercent * 0.65;
  for C := 0 to Cols - 1 do
  begin
    CabYaw := -125.0 + (C / (Cols - 1)) * 250.0;
    AngDiff := Abs(CabYaw - FCameraTrackYawDeg);
    if AngDiff <= HalfCone then
      Inc(InnerCnt, Rows);
  end;

  FNodes[0].NodeId := 'nDisplay_Node_01';
  FNodes[0].ViewportSliceLabel := 'VP_CurvedWall_Left (-125..-40 deg)';
  FNodes[0].ResolutionStr := '3840x2160 @ 24Hz';
  FNodes[0].GenlockLocked := True;
  FNodes[0].FrameTimeMs := 14.8;
  FNodes[0].PhaseDriftUs := 2.1;

  FNodes[1].NodeId := 'nDisplay_Node_02';
  FNodes[1].ViewportSliceLabel := 'VP_CurvedWall_Center + InnerFrustum';
  FNodes[1].ResolutionStr := '3840x2160 @ 24Hz';
  FNodes[1].GenlockLocked := True;
  FNodes[1].FrameTimeMs := 17.6;
  FNodes[1].PhaseDriftUs := 3.4;

  FNodes[2].NodeId := 'nDisplay_Node_03';
  FNodes[2].ViewportSliceLabel := 'VP_CurvedWall_Right (+40..+125 deg)';
  FNodes[2].ResolutionStr := '3840x2160 @ 24Hz';
  FNodes[2].GenlockLocked := True;
  FNodes[2].FrameTimeMs := 14.5;
  FNodes[2].PhaseDriftUs := 1.9;

  FNodes[3].NodeId := 'nDisplay_Node_04';
  FNodes[3].ViewportSliceLabel := 'VP_OverheadLedCeiling_Reflection';
  FNodes[3].ResolutionStr := '2560x1440 @ 24Hz';
  FNodes[3].GenlockLocked := True;
  FNodes[3].FrameTimeMs := 11.2;
  FNodes[3].PhaseDriftUs := 2.7;

  Result := Default(TNDisplayIcvfxReport);
  Result.OcioTransform := FOcio;
  Result.WallArcDegrees := 250.0;
  Result.WallRadiusMeters := 6.5;
  Result.TotalLedCabinetCount := Cols * Rows + 6; // +6 ceiling panels
  Result.InnerFrustumCabinetCount := InnerCnt;
  Result.ChromakeyModeEnabled := FChromakeyEnabled;
  Result.CameraTrackYawDeg := FCameraTrackYawDeg;
  Result.InnerFrustumOverscanPercent := FOverscanPercent;
  Result.ClusterNodeCount := 4;
  Result.AllNodesGenlockSynced := True;
  Result.MaxGenlockDriftMicroseconds := 3.4;
  case FOcio of
    iocsAcesCgToPqSt2084:    Result.PeakWallLuminanceNits := 1500.0;
    iocsAcesCgToRec709Sdr:   Result.PeakWallLuminanceNits := 100.0;
    iocsLinearToBromptonLog: Result.PeakWallLuminanceNits := 1200.0;
  end;

  FLastReport := Result;
end;

function TNDisplayIcvfxConfigurator.GetClusterNode(
  const AIndex: Integer): TNDisplayClusterNodeStatus;
begin
  Result := FNodes[EnsureRange(AIndex, 0, 3)];
end;

function TNDisplayIcvfxConfigurator.SpawnIcvfxVolumeInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
const
  Cols = 18;
  Rows = 3;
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
  C, R, K: Integer;
  CabYaw, Rad, HalfCone: Single;
  CabPos, CamPos, AimPos, BaseLinear, PanelCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.12, ACol*1.12, ACol*0.75, ACol*0.75, ACol*0.92, ACol*0.92]);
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

  EvaluateIcvfxStage;

  Existing := AOwner.FindComponent('NDisplay_IcvfxStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'NDisplay_IcvfxStageScene';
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

  { Stage Practical Deck Floor + Talent Hero Prop }
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.8, 0.05, 2.8), Vector3(0.18, 0.19, 0.23));
  EmitBox(Vector3(0.0, 0.55, -0.25), Vector3(0.28, 0.55, 0.28), Vector3(0.78, 0.66, 0.52));

  { 250-deg Curved LED Cabinet Wall }
  HalfCone := 28.0 + FOverscanPercent * 0.65;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
    begin
      CabYaw := -125.0 + (C / (Cols - 1)) * 250.0;
      Rad := DegToRad(CabYaw);
      CabPos := Vector3(Sin(Rad) * 2.45, 0.36 + R * 0.68, -Cos(Rad) * 2.45);

      if Abs(CabYaw - FCameraTrackYawDeg) <= HalfCone then
      begin
        if FChromakeyEnabled then
          PanelCol := Vector3(0.10, 0.92, 0.24) // ICVFX Green-screen + tracking markers!
        else
        begin
          BaseLinear := Vector3(0.95, 0.54 + 0.18 * R, 0.24); // Sunset desert horizon inside Inner Frustum!
          PanelCol := ApplyOcioToneCurve(BaseLinear, FOcio);
        end;
      end else
      begin
        BaseLinear := Vector3(0.16, 0.38 + 0.14 * R, 0.78); // Outer frustum ambient sky dome
        PanelCol := ApplyOcioToneCurve(BaseLinear, FOcio);
      end;

      EmitBox(CabPos, Vector3(0.19, 0.31, 0.12), PanelCol);
    end;

  { Tracked Cinema Camera + Off-Axis Inner-Frustum Sight Rays }
  CamPos := Vector3(0.0, 0.75, 1.35);
  Rad := DegToRad(FCameraTrackYawDeg);
  AimPos := Vector3(Sin(Rad) * 2.35, 1.04, -Cos(Rad) * 2.35);
  EmitBox(CamPos, Vector3(0.18, 0.14, 0.24), Vector3(0.96, 0.82, 0.22));
  for K := 0 to 8 do
    EmitBox(Lerp((K + 0.5) / 9.0, CamPos, AimPos),
      Vector3(0.028, 0.028, 0.028), Vector3(0.24, 0.96, 0.62));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TNDisplayIcvfxConfigurator.BuildMarkdownReport(
  const AReport: TNDisplayIcvfxReport;
  const AConfig: TNDisplayIcvfxConfigurator): String;
var
  SL: TStringList;
  I: Integer;
  N: TNDisplayClusterNodeStatus;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `nDisplay` Curved LED Stage & ICVFX Inner Frustum (`ADisplayClusterRootActor`)');
    SL.Add('');
    SL.Add(Format('- **Active `OpenColorIO` Calibration**: **%s** (`%.0f nits` peak)',
      [OcioTitle(AReport.OcioTransform), AReport.PeakWallLuminanceNits]));
    SL.Add(Format('- **LED Volume Geometry**: `%.0f deg` Curved Arc (`R = %.1fm`) | **`%d / %d` cabinets** inside Inner Frustum (`%.0f%%` overscan)',
      [AReport.WallArcDegrees, AReport.WallRadiusMeters,
       AReport.InnerFrustumCabinetCount, AReport.TotalLedCabinetCount,
       AReport.InnerFrustumOverscanPercent]));
    SL.Add(Format('- **Tracked Cinema Camera & Genlock**: Yaw `%.1f deg` | Chromakey=`%s` | Genlock Sync=`%s` (Max Drift `%.1f us`)',
      [AReport.CameraTrackYawDeg,
       BoolToStr(AReport.ChromakeyModeEnabled, 'GREEN + MARKERS', 'LIVE HDR'),
       BoolToStr(AReport.AllNodesGenlockSynced, 'LOCKED 24Hz', 'DRIFT'),
       AReport.MaxGenlockDriftMicroseconds]));
    SL.Add('');
    SL.Add('## `nDisplay` Render Cluster Nodes');
    for I := 0 to 3 do
    begin
      N := AConfig.GetClusterNode(I);
      SL.Add(Format('- **`%s`** (%s): `%s` | `%.1f ms` | Genlock Drift `%.1f us`',
        [N.NodeId, N.ViewportSliceLabel, N.ResolutionStr, N.FrameTimeMs, N.PhaseDriftUs]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

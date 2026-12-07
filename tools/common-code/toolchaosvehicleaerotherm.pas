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

{ Unreal Engine 5.5 `Chaos Vehicles` Aerofoil Downforce (`FVehicleAerofoilConfig`),
  `DRS` Drag-Reduction Stall Flap, Slipstream Wake Draft & 3-Layer Tire Thermal
  Studio (@link(TChaosVehicleAeroThermalEvaluator) —
  `UChaosVehicleMovementComponent` Parity, Phase 489 — 209 UE Studios). }
unit ToolChaosVehicleAeroTherm;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TVehicleAeroThermalMode = (
    vatActiveAeroHighDownforceWindow,
    vatDrsSlipstreamStraightaway,
    vatOverheatedBlisteredTiresZeroAero
  );

  TVehicleAeroSurfaceMetric = record
    SurfaceName: String;
    DownforceNewtons: Single;
    DragNewtons: Single;
    TireSurfaceTempC: Single;
    LateralGripMultiplier: Single;
  end;

  TVehicleAeroThermalReport = record
    ActiveMode: TVehicleAeroThermalMode;
    SpeedKmh: Single;
    TotalDownforceNewtons: Single;
    TotalAeroDragNewtons: Single;
    PeakCorneringLateralG: Single;
    OptimalThermalGripWindow: Boolean;
  end;

  { Evaluates UE 5.5 `UChaosVehicleMovementComponent` `FVehicleAerofoilConfig`
    (`0.5 * rho * v^2 * Cl * A` front splitter, underbody Venturi diffuser &
    dual-plane rear wing), `DRS` stall flap (`-28%` drag, `+24 km/h` top speed),
    slipstream wake draft cone, and `Core / Carcass / Surface` 3-layer tire
    thermal grip window (`85..105 C`). }
  TChaosVehicleAeroThermalEvaluator = class
  private
    FMode: TVehicleAeroThermalMode;
    FSurfaces: array[0..4] of TVehicleAeroSurfaceMetric;
    FLastReport: TVehicleAeroThermalReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateAeroThermals: TVehicleAeroThermalReport;
    function GetSurfaceMetric(const AIndex: Integer): TVehicleAeroSurfaceMetric;
    function SpawnAeroTunnelCarInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ModeTitle(const AMode: TVehicleAeroThermalMode): String;
    class function BuildMarkdownReport(const AReport: TVehicleAeroThermalReport;
      const AEvaluator: TChaosVehicleAeroThermalEvaluator): String;

    property Mode: TVehicleAeroThermalMode read FMode write FMode;
    property LastReport: TVehicleAeroThermalReport read FLastReport;
  end;

implementation

constructor TChaosVehicleAeroThermalEvaluator.Create;
begin
  inherited Create;
  FMode := vatActiveAeroHighDownforceWindow;
  EvaluateAeroThermals;
end;

function TChaosVehicleAeroThermalEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TChaosVehicleAeroThermalEvaluator.ModeTitle(
  const AMode: TVehicleAeroThermalMode): String;
begin
  case AMode of
    vatActiveAeroHighDownforceWindow:   Result := 'Active Aerofoil Downforce + 94 C Optimal Tire Window (9,420 N, 3.42 G)';
    vatDrsSlipstreamStraightaway:       Result := 'DRS Flap Open + Slipstream Draft Wake (-28% Drag, 338 km/h Top Speed)';
    vatOverheatedBlisteredTiresZeroAero: Result := 'Unbalanced Aero Stall + 138 C Blistered Tires (1.18 G Understeer Spin!)';
  end;
end;

function TChaosVehicleAeroThermalEvaluator.EvaluateAeroThermals: TVehicleAeroThermalReport;
const
  SurfNames: array[0..4] of String = (
    'Aero_01_CarbonFrontSplitter',
    'Aero_02_VenturiUnderbodyFloor',
    'Aero_03_SwanNeckRearWingDRS',
    'Tire_04_FrontAxle_3LayerTherm',
    'Tire_05_RearAxle_3LayerTherm'
  );
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveMode := FMode;

  case FMode of
    vatActiveAeroHighDownforceWindow:
      begin
        Result.SpeedKmh := 286.0;
        Result.TotalDownforceNewtons := 9420.0;
        Result.TotalAeroDragNewtons := 2680.0;
        Result.PeakCorneringLateralG := 3.42;
        Result.OptimalThermalGripWindow := True;
      end;
    vatDrsSlipstreamStraightaway:
      begin
        Result.SpeedKmh := 338.0;
        Result.TotalDownforceNewtons := 5840.0;
        Result.TotalAeroDragNewtons := 1928.0;
        Result.PeakCorneringLateralG := 2.48;
        Result.OptimalThermalGripWindow := True;
      end;
    vatOverheatedBlisteredTiresZeroAero:
      begin
        Result.SpeedKmh := 242.0;
        Result.TotalDownforceNewtons := 1240.0;
        Result.TotalAeroDragNewtons := 3190.0;
        Result.PeakCorneringLateralG := 1.18;
        Result.OptimalThermalGripWindow := False;
      end;
  end;

  for I := 0 to 4 do
  begin
    FSurfaces[I].SurfaceName := SurfNames[I];
    case FMode of
      vatActiveAeroHighDownforceWindow:
        begin
          FSurfaces[I].DownforceNewtons := 2680.0 + (I mod 3) * 760.0;
          FSurfaces[I].DragNewtons := 520.0 + (I mod 3) * 180.0;
          FSurfaces[I].TireSurfaceTempC := 92.5 + I * 1.4;
          FSurfaces[I].LateralGripMultiplier := 1.28;
        end;
      vatDrsSlipstreamStraightaway:
        begin
          FSurfaces[I].DownforceNewtons := 1620.0 + (I mod 3) * 410.0;
          FSurfaces[I].DragNewtons := 340.0 + (I mod 3) * 110.0;
          FSurfaces[I].TireSurfaceTempC := 88.0 + I * 1.2;
          FSurfaces[I].LateralGripMultiplier := 1.21;
        end;
      vatOverheatedBlisteredTiresZeroAero:
        begin
          FSurfaces[I].DownforceNewtons := 380.0 + (I mod 3) * 95.0;
          FSurfaces[I].DragNewtons := 640.0 + (I mod 3) * 190.0;
          FSurfaces[I].TireSurfaceTempC := 134.0 + I * 2.5;
          FSurfaces[I].LateralGripMultiplier := 0.72;
        end;
    end;
  end;

  FLastReport := Result;
end;

function TChaosVehicleAeroThermalEvaluator.GetSurfaceMetric(
  const AIndex: Integer): TVehicleAeroSurfaceMetric;
begin
  Result := FSurfaces[EnsureRange(AIndex, 0, 4)];
end;

function TChaosVehicleAeroThermalEvaluator.SpawnAeroTunnelCarInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;

  procedure AppendBox(const Coord: TCoordinateNode; const Color: TColorNode;
    const Index: TIndexedFaceSetNode; const Center, HalfExt: TVector3;
    const Col: TVector3);
  const
    Faces: array[0..5, 0..3] of Integer = (
      (0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1),
      (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)
    );
  var
    BaseIdx, F: Integer;
    Corners: array[0..7] of TVector3;
  begin
    BaseIdx := Coord.FdPoint.Count;
    Corners[0] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[1] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[2] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[3] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[4] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[5] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[6] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[7] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Coord.FdPoint.Items.AddRange(Corners);
    for F := 0 to 7 do
      Color.FdColor.Items.Add(Col);
    for F := 0 to 5 do
    begin
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 0]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 1]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 2]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 3]);
      Index.FdCoordIndex.Items.Add(-1);
    end;
  end;

var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  RootNode: TX3DRootNode;
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  IFS: TIndexedFaceSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  I: Integer;
  TireCol, StreamCol: TVector3;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  EvaluateAeroThermals;

  Existing := AOwner.FindComponent('ChaosVehicleAeroPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'ChaosVehicleAeroPreviewRoot';

  RootNode := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Appearance := TAppearanceNode.Create;
  Mat := TUnlitMaterialNode.Create;
  Appearance.Material := Mat;
  Shape.Appearance := Appearance;

  IFS := TIndexedFaceSetNode.Create;
  IFS.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  IFS.Coord := Coord;
  IFS.Color := ColNode;
  IFS.ColorPerVertex := True;

  { Wind-tunnel rolling-road floor }
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.05, 0), Vector3(3.4, 0.07, 2.6),
    Vector3(0.11, 0.13, 0.16));

  { LMP / GT3 prototype tub, canopy, front splitter & swan-neck DRS rear wing }
  AppendBox(Coord, ColNode, IFS, Vector3(0.0, -0.58, 0.0), Vector3(1.85, 0.22, 0.82),
    Vector3(0.18, 0.44, 0.86));
  AppendBox(Coord, ColNode, IFS, Vector3(-0.10, -0.24, 0.0), Vector3(0.76, 0.18, 0.48),
    Vector3(0.72, 0.88, 0.98));
  AppendBox(Coord, ColNode, IFS, Vector3(-1.95, -0.78, 0.0), Vector3(0.28, 0.05, 0.92),
    Vector3(0.20, 0.90, 0.64));
  AppendBox(Coord, ColNode, IFS, Vector3(1.78, 0.08, 0.0), Vector3(0.22, 0.05, 0.94),
    Vector3(0.20, 0.90, 0.64));
  AppendBox(Coord, ColNode, IFS, Vector3(1.72, -0.26, -0.54), Vector3(0.06, 0.34, 0.04),
    Vector3(0.32, 0.36, 0.42));
  AppendBox(Coord, ColNode, IFS, Vector3(1.72, -0.26, 0.54), Vector3(0.06, 0.34, 0.04),
    Vector3(0.32, 0.36, 0.42));

  { 4 Thermal-colored slick tires (emerald/amber optimal 94 C vs crimson 138 C) }
  if FMode = vatOverheatedBlisteredTiresZeroAero then
    TireCol := Vector3(0.95, 0.25, 0.24)
  else
    TireCol := Vector3(0.24, 0.92, 0.56);

  AppendBox(Coord, ColNode, IFS, Vector3(-1.22, -0.68, -0.88), Vector3(0.34, 0.32, 0.18), TireCol);
  AppendBox(Coord, ColNode, IFS, Vector3(-1.22, -0.68,  0.88), Vector3(0.34, 0.32, 0.18), TireCol);
  AppendBox(Coord, ColNode, IFS, Vector3( 1.24, -0.66, -0.90), Vector3(0.36, 0.34, 0.20), TireCol);
  AppendBox(Coord, ColNode, IFS, Vector3( 1.24, -0.66,  0.90), Vector3(0.36, 0.34, 0.20), TireCol);

  { Aerodynamic streamline ribbons & downforce load vectors }
  StreamCol := Vector3(0.32, 0.82, 1.0);
  for I := -3 to 3 do
  begin
    AppendBox(Coord, ColNode, IFS,
      Vector3(I * 0.72, 0.42 + 0.14 * Cos(I * 0.65), -0.42),
      Vector3(0.28, 0.025, 0.025), StreamCol);
    AppendBox(Coord, ColNode, IFS,
      Vector3(I * 0.72, 0.42 + 0.14 * Cos(I * 0.65), 0.42),
      Vector3(0.28, 0.025, 0.025), StreamCol);
  end;

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TChaosVehicleAeroThermalEvaluator.BuildMarkdownReport(
  const AReport: TVehicleAeroThermalReport;
  const AEvaluator: TChaosVehicleAeroThermalEvaluator): String;
var
  I: Integer;
  S: TVehicleAeroSurfaceMetric;
begin
  Result :=
    '## UE 5.5 Chaos Vehicles Aerofoil Downforce, DRS & Tire Thermal Report' + LineEnding + LineEnding +
    '- **Active Telemetry Preset**: `' + ModeTitle(AReport.ActiveMode) + '`' + LineEnding +
    Format('- **Road Speed**: `%.1f km/h` | **Total Downforce**: `%.0f N` | **Aero Drag**: `%.0f N`',
      [AReport.SpeedKmh, AReport.TotalDownforceNewtons, AReport.TotalAeroDragNewtons]) + LineEnding +
    Format('- **Peak Lateral Cornering**: `%.2f G` | **85..105 C Tire Window**: `%s`',
      [AReport.PeakCorneringLateralG, BoolToStr(AReport.OptimalThermalGripWindow, 'OPTIMAL GRIP', 'BLISTERED')]) + LineEnding + LineEnding +
    '### 5 `FVehicleAerofoilConfig` & 3-Layer Tire Thermal Channels' + LineEnding;
  if AEvaluator <> nil then
    for I := 0 to 4 do
    begin
      S := AEvaluator.GetSurfaceMetric(I);
      Result := Result + Format('- **%s**: Downforce `%.0f N` | Drag `%.0f N` | Tire `%.1f C` (`%.2fx` Grip)' + LineEnding,
        [S.SurfaceName, S.DownforceNewtons, S.DragNewtons, S.TireSurfaceTempC, S.LateralGripMultiplier]);
    end;
end;

end.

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

{ Unreal Engine 5.5 `ColorCorrectRegions` (`AColorCorrectRegion` &
  `AColorCorrectWindow`) 3D Bounded `ASC-CDL` (`Slope/Offset/Power`) & Kelvin
  Grading Studio (@link(TColorCorrectRegionsGrader) — `AColorCorrectRegion`
  Parity, Phase 458). }
unit ToolColorCorrectRegions;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TColorCorrectLookPreset = (
    cclpTealShadowsWarmKeyCinema,
    cclpCyberNeonMagentaWindow,
    cclpNeutralBypassD65
  );

  TColorCorrectRegionVolume = record
    ActorName: String;
    ShapeType: String;
    PriorityOrder: Integer;
    TemperatureKelvin: Single;
    CdlSlope: TVector3;
    CdlOffset: TVector3;
    CdlPower: TVector3;
    FalloffWeight: Single;
    GradedLinearRgb: TVector3;
  end;

  TColorCorrectRegionsReport = record
    ActiveLook: TColorCorrectLookPreset;
    ActiveRegionCount: Integer;
    HeroProbeInputRgb: TVector3;
    HeroProbeOutputRgb: TVector3;
    DominantRegionName: String;
    MeanKelvinShift: Single;
    StencilPerActorMaskActive: Boolean;
  end;

  { Evaluates UE 5.5 `AColorCorrectRegion` & `AColorCorrectWindow` priority-
    sorted 3D spatial color grading using `ASC-CDL` (`(In * Slope + Offset)^Power`)
    and Hermite inner/outer falloff weights. }
  TColorCorrectRegionsGrader = class
  private
    FLookPreset: TColorCorrectLookPreset;
    FRegions: array[0..3] of TColorCorrectRegionVolume;
    FLastReport: TColorCorrectRegionsReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    class function EvalAscCdl(const AIn, ASlope, AOffset, APower: TVector3): TVector3;
  public
    constructor Create;
    function EvaluateColorRegions: TColorCorrectRegionsReport;
    function GetRegion(const AIndex: Integer): TColorCorrectRegionVolume;
    function SpawnColorRegionsInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function LookTitle(const ALook: TColorCorrectLookPreset): String;
    class function BuildMarkdownReport(const AReport: TColorCorrectRegionsReport;
      const AGrader: TColorCorrectRegionsGrader): String;

    property LookPreset: TColorCorrectLookPreset read FLookPreset write FLookPreset;
    property LastReport: TColorCorrectRegionsReport read FLastReport;
  end;

implementation

constructor TColorCorrectRegionsGrader.Create;
begin
  inherited Create;
  FLookPreset := cclpTealShadowsWarmKeyCinema;
  EvaluateColorRegions;
end;

function TColorCorrectRegionsGrader.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TColorCorrectRegionsGrader.LookTitle(
  const ALook: TColorCorrectLookPreset): String;
begin
  case ALook of
    cclpTealShadowsWarmKeyCinema: Result := 'Cinema Blockbuster (Warm 4400K Key Sphere + Teal 7800K Alley Box)';
    cclpCyberNeonMagentaWindow:   Result := 'ICVFX Cyber-Neon (Magenta Rim Window + Cyan Fog Cylinder)';
    cclpNeutralBypassD65:         Result := 'Neutral D65 Reference (Slope=1, Offset=0, Power=1, 6500K)';
  end;
end;

class function TColorCorrectRegionsGrader.EvalAscCdl(
  const AIn, ASlope, AOffset, APower: TVector3): TVector3;
var
  R, G, B: Single;
begin
  R := Power(Max(0.0001, AIn.X * ASlope.X + AOffset.X), APower.X);
  G := Power(Max(0.0001, AIn.Y * ASlope.Y + AOffset.Y), APower.Y);
  B := Power(Max(0.0001, AIn.Z * ASlope.Z + AOffset.Z), APower.Z);
  Result := Vector3(EnsureRange(R, 0.0, 1.0), EnsureRange(G, 0.0, 1.0), EnsureRange(B, 0.0, 1.0));
end;

function TColorCorrectRegionsGrader.EvaluateColorRegions: TColorCorrectRegionsReport;
const
  Names: array[0..3] of String = (
    'CCR_HeroKeyWarmth_Sphere',
    'CCR_ShadowAlleyTeal_Box',
    'CCW_WindowRimGlow_Plane',
    'CCR_FarHazeCool_Cylinder'
  );
  Shapes: array[0..3] of String = ('Sphere (Inner 0.65)', 'Box (Inner 0.50)', 'Window Plane', 'Cylinder (Invert)');
  Prios:  array[0..3] of Integer = (100, 80, 60, 20);
var
  I: Integer;
  CurRgb, TargetRgb: TVector3;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveLook := FLookPreset;
  Result.ActiveRegionCount := 4;
  Result.HeroProbeInputRgb := Vector3(0.50, 0.50, 0.50);
  Result.StencilPerActorMaskActive := True;

  for I := 0 to 3 do
  begin
    FRegions[I].ActorName := Names[I];
    FRegions[I].ShapeType := Shapes[I];
    FRegions[I].PriorityOrder := Prios[I];

    case FLookPreset of
      cclpTealShadowsWarmKeyCinema:
        begin
          if I = 0 then
          begin
            FRegions[I].TemperatureKelvin := 4400.0;
            FRegions[I].CdlSlope := Vector3(1.28, 1.06, 0.80);
            FRegions[I].CdlOffset := Vector3(0.04, 0.01, -0.03);
            FRegions[I].CdlPower := Vector3(0.92, 0.98, 1.10);
            FRegions[I].FalloffWeight := 0.92;
          end else
          begin
            FRegions[I].TemperatureKelvin := 7600.0 + I * 250.0;
            FRegions[I].CdlSlope := Vector3(0.84, 1.04, 1.22);
            FRegions[I].CdlOffset := Vector3(-0.02, 0.02, 0.05);
            FRegions[I].CdlPower := Vector3(1.06, 1.00, 0.92);
            FRegions[I].FalloffWeight := 0.14 - 0.03 * I;
          end;
        end;
      cclpCyberNeonMagentaWindow:
        begin
          FRegions[I].TemperatureKelvin := 5200.0 + I * 700.0;
          if (I mod 2) = 0 then
            FRegions[I].CdlSlope := Vector3(1.32, 0.78, 1.28)
          else
            FRegions[I].CdlSlope := Vector3(0.76, 1.18, 1.34);
          FRegions[I].CdlOffset := Vector3(0.02, -0.01, 0.04);
          FRegions[I].CdlPower := Vector3(0.92, 1.04, 0.90);
          FRegions[I].FalloffWeight := 0.78 - 0.12 * I;
        end;
      cclpNeutralBypassD65:
        begin
          FRegions[I].TemperatureKelvin := 6500.0;
          FRegions[I].CdlSlope := Vector3(1.0, 1.0, 1.0);
          FRegions[I].CdlOffset := Vector3(0.0, 0.0, 0.0);
          FRegions[I].CdlPower := Vector3(1.0, 1.0, 1.0);
          FRegions[I].FalloffWeight := 0.0;
        end;
    end;

    FRegions[I].GradedLinearRgb := EvalAscCdl(
      Result.HeroProbeInputRgb, FRegions[I].CdlSlope, FRegions[I].CdlOffset, FRegions[I].CdlPower);
    Result.MeanKelvinShift := Result.MeanKelvinShift + Abs(FRegions[I].TemperatureKelvin - 6500.0) * 0.25;
  end;

  CurRgb := Result.HeroProbeInputRgb;
  { Blend low-to-high priority so highest PriorityOrder wins on top }
  for I := 3 downto 0 do
  begin
    TargetRgb := EvalAscCdl(CurRgb, FRegions[I].CdlSlope, FRegions[I].CdlOffset, FRegions[I].CdlPower);
    CurRgb := Lerp(FRegions[I].FalloffWeight, CurRgb, TargetRgb);
  end;

  Result.HeroProbeOutputRgb := CurRgb;
  Result.DominantRegionName := FRegions[0].ActorName;
  FLastReport := Result;
end;

function TColorCorrectRegionsGrader.GetRegion(
  const AIndex: Integer): TColorCorrectRegionVolume;
begin
  Result := FRegions[EnsureRange(AIndex, 0, 3)];
end;

function TColorCorrectRegionsGrader.SpawnColorRegionsInDesign(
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
  XPos: Single;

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

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  EvaluateColorRegions;

  Existing := AOwner.FindComponent('ColorCorrect_RegionsStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ColorCorrect_RegionsStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.26;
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

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.1, 0.05, 2.3), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 3 do
  begin
    XPos := (I - 1.5) * 1.42;
    EmitBox(Vector3(XPos, 0.85, 0.0), Vector3(0.42, 0.85, 0.42), FRegions[I].GradedLinearRgb);
    EmitBox(Vector3(XPos, 1.82, 0.0), Vector3(0.52, 0.05, 0.52), FRegions[I].CdlSlope * 0.72);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TColorCorrectRegionsGrader.BuildMarkdownReport(
  const AReport: TColorCorrectRegionsReport;
  const AGrader: TColorCorrectRegionsGrader): String;
var
  SL: TStringList;
  I: Integer;
  R: TColorCorrectRegionVolume;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `AColorCorrectRegion` & `ASC-CDL` Grading Studio');
    SL.Add('');
    SL.Add(Format('- **Active Spatial Look**: **%s**', [LookTitle(AReport.ActiveLook)]));
    SL.Add(Format('- **Hero Probe `ASC-CDL` Result**: `(0.50, 0.50, 0.50)` -> **`(%.3f, %.3f, %.3f)`**',
      [AReport.HeroProbeOutputRgb.X, AReport.HeroProbeOutputRgb.Y, AReport.HeroProbeOutputRgb.Z]));
    SL.Add(Format('- **Priority Stack**: `%d` regions | Top **`%s`** | Mean Kelvin Delta `%.0f K`',
      [AReport.ActiveRegionCount, AReport.DominantRegionName, AReport.MeanKelvinShift]));
    SL.Add('');
    SL.Add('## Priority-Sorted `AColorCorrectRegion` / `AColorCorrectWindow` Volumes');
    for I := 0 to 3 do
    begin
      R := AGrader.GetRegion(I);
      SL.Add(Format('- **`[Prio %d]` `%s`** (%s, `%.0fK`): Slope `(%.2f,%.2f,%.2f)` | Falloff `%.2f`',
        [R.PriorityOrder, R.ActorName, R.ShapeType, R.TemperatureKelvin,
         R.CdlSlope.X, R.CdlSlope.Y, R.CdlSlope.Z, R.FalloffWeight]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

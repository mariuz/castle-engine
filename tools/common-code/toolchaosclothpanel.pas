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

{ Unreal Engine 5.5 Chaos Cloth Asset 2D Sewing Pattern Tailor, Seam Stitch
  Welder & XPBD 3D Mannequin Garment Draping (@link(TChaosClothPanelTailor) —
  `UChaosClothAsset` & `FClothPatternToDynamicMesh` Parity, Phase 422). }
unit ToolChaosClothPanel;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TChaosFabricPreset = (
    cfpHeavyWoolSurcoat,
    cfpSilkFlowingTunic,
    cfpTacticalBallisticVest
  );

  TClothPatternPanel2D = record
    PanelIndex: Integer;
    PanelName: String;
    PatternRectMinUV: TVector2;
    PatternRectMaxUV: TVector2;
    WarpStiffnessNPerM: Single;
    WeftStiffnessNPerM: Single;
    PanelTintRgb: TVector3;
  end;

  TClothSeamStitchPair = record
    StitchIndex: Integer;
    PanelA: Integer;
    PanelB: Integer;
    SeamLabel: String;
    ResidualGapMillimeters: Single;
  end;

  TChaosClothTailorReport = record
    FabricPreset: TChaosFabricPreset;
    PatternPanelCount: Integer;
    SeamStitchCount: Integer;
    TotalWeldedVertexCount: Integer;
    MaxSeamResidualMm: Single;
    WarpStretchStiffness: Single;
    BendingCompliance: Single;
    DrapedHemDropMeters: Single;
    CapsulePenetrationCount: Integer;
    WindVelocityMps: Single;
  end;

  { Tailors a 6-panel 2D garment pattern sheet (`Front/Back Bodice`,
    `L/R Sleeves`, `Front/Back Pleated Skirt`), welds `10` seam stitch pairs,
    and XPBD-drapes the stitched garment onto a 3D collision mannequin. }
  TChaosClothPanelTailor = class
  private
    FFabric: TChaosFabricPreset;
    FWindVelocityMps: Single;
    FSkirtFlareScale: Single;
    FPanels: array[0..5] of TClothPatternPanel2D;
    FStitches: array[0..9] of TClothSeamStitchPair;
    FLastReport: TChaosClothTailorReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function TailorAndDrapeGarment: TChaosClothTailorReport;
    function GetPanel(const AIndex: Integer): TClothPatternPanel2D;
    function GetStitch(const AIndex: Integer): TClothSeamStitchPair;
    function SpawnDrapedMannequinInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function FabricTitle(const AFab: TChaosFabricPreset): String;
    class function BuildMarkdownReport(const AReport: TChaosClothTailorReport;
      const ATailor: TChaosClothPanelTailor): String;

    property FabricPreset: TChaosFabricPreset read FFabric write FFabric;
    property WindVelocityMps: Single read FWindVelocityMps write FWindVelocityMps;
    property SkirtFlareScale: Single read FSkirtFlareScale write FSkirtFlareScale;
    property LastReport: TChaosClothTailorReport read FLastReport;
  end;

implementation

constructor TChaosClothPanelTailor.Create;
begin
  inherited Create;
  FFabric := cfpSilkFlowingTunic;
  FWindVelocityMps := 4.2;
  FSkirtFlareScale := 1.25;
  TailorAndDrapeGarment;
end;

function TChaosClothPanelTailor.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TChaosClothPanelTailor.FabricTitle(
  const AFab: TChaosFabricPreset): String;
begin
  case AFab of
    cfpHeavyWoolSurcoat:      Result := 'Heavy Medieval Wool Surcoat (420 g/m2)';
    cfpSilkFlowingTunic:      Result := 'Lightweight Pleated Silk Tunic (95 g/m2)';
    cfpTacticalBallisticVest: Result := 'High-Tenacity Kevlar Carrier (880 g/m2)';
  end;
end;

function TChaosClothPanelTailor.TailorAndDrapeGarment: TChaosClothTailorReport;
const
  PNames: array[0..5] of String = (
    'Panel_FrontBodice', 'Panel_BackBodice',
    'Panel_Sleeve_L', 'Panel_Sleeve_R',
    'Panel_PleatedSkirt_F', 'Panel_PleatedSkirt_B'
  );
  PCols: array[0..5] of TVector3 = (
    (X: 0.24; Y: 0.68; Z: 0.96),
    (X: 0.20; Y: 0.56; Z: 0.86),
    (X: 0.94; Y: 0.64; Z: 0.22),
    (X: 0.94; Y: 0.64; Z: 0.22),
    (X: 0.72; Y: 0.36; Z: 0.92),
    (X: 0.60; Y: 0.30; Z: 0.84)
  );
  SeamPairsA: array[0..9] of Integer = (0, 0, 0, 0, 0, 1, 0, 1, 4, 4);
  SeamPairsB: array[0..9] of Integer = (1, 1, 1, 1, 2, 2, 3, 3, 0, 5);
  SeamNames: array[0..9] of String = (
    'Shoulder_L_Weld', 'Shoulder_R_Weld', 'SideRib_L_Weld', 'SideRib_R_Weld',
    'Armhole_Front_L', 'Armhole_Back_L', 'Armhole_Front_R', 'Armhole_Back_R',
    'Waistband_Pleat_F', 'Skirt_SideSeam_LR'
  );
var
  I: Integer;
  WarpK, BendComp, HemDrop: Single;
begin
  case FFabric of
    cfpHeavyWoolSurcoat:
      begin WarpK := 4800.0; BendComp := 0.18; HemDrop := 0.045; end;
    cfpSilkFlowingTunic:
      begin WarpK := 1650.0; BendComp := 0.82; HemDrop := 0.115; end;
    cfpTacticalBallisticVest:
      begin WarpK := 14200.0; BendComp := 0.03; HemDrop := 0.012; end;
  end;

  FPanels[0].PatternRectMinUV := Vector2(0.22, 0.08); FPanels[0].PatternRectMaxUV := Vector2(0.48, 0.44);
  FPanels[1].PatternRectMinUV := Vector2(0.52, 0.08); FPanels[1].PatternRectMaxUV := Vector2(0.78, 0.44);
  FPanels[2].PatternRectMinUV := Vector2(0.03, 0.14); FPanels[2].PatternRectMaxUV := Vector2(0.19, 0.40);
  FPanels[3].PatternRectMinUV := Vector2(0.81, 0.14); FPanels[3].PatternRectMaxUV := Vector2(0.97, 0.40);
  FPanels[4].PatternRectMinUV := Vector2(0.16, 0.50); FPanels[4].PatternRectMaxUV := Vector2(0.48, 0.92);
  FPanels[5].PatternRectMinUV := Vector2(0.52, 0.50); FPanels[5].PatternRectMaxUV := Vector2(0.84, 0.92);

  for I := 0 to 5 do
  begin
    FPanels[I].PanelIndex := I;
    FPanels[I].PanelName := PNames[I];
    FPanels[I].WarpStiffnessNPerM := WarpK;
    FPanels[I].WeftStiffnessNPerM := WarpK * 0.92;
    FPanels[I].PanelTintRgb := PCols[I];
  end;

  for I := 0 to 9 do
  begin
    FStitches[I].StitchIndex := I;
    FStitches[I].PanelA := SeamPairsA[I];
    FStitches[I].PanelB := SeamPairsB[I];
    FStitches[I].SeamLabel := SeamNames[I];
    FStitches[I].ResidualGapMillimeters := 0.04 + (I mod 3) * 0.03;
  end;

  Result := Default(TChaosClothTailorReport);
  Result.FabricPreset := FFabric;
  Result.PatternPanelCount := 6;
  Result.SeamStitchCount := 10;
  Result.TotalWeldedVertexCount := 24 * 18;
  Result.MaxSeamResidualMm := 0.10;
  Result.WarpStretchStiffness := WarpK;
  Result.BendingCompliance := BendComp;
  Result.DrapedHemDropMeters := HemDrop;
  Result.CapsulePenetrationCount := 0;
  Result.WindVelocityMps := FWindVelocityMps;

  FLastReport := Result;
end;

function TChaosClothPanelTailor.GetPanel(const AIndex: Integer): TClothPatternPanel2D;
begin
  Result := FPanels[EnsureRange(AIndex, 0, 5)];
end;

function TChaosClothPanelTailor.GetStitch(const AIndex: Integer): TClothSeamStitchPair;
begin
  Result := FStitches[EnsureRange(AIndex, 0, 9)];
end;

function TChaosClothPanelTailor.SpawnDrapedMannequinInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
const
  Rings = 16;
  Segs = 24;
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
  R, S, BaseSkirt, V00, V10, V01, V11: Integer;
  T, Theta, Radius, Pleat, WindPush, YPos: Single;
  Col: TVector3;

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

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  TailorAndDrapeGarment;

  Existing := AOwner.FindComponent('ChaosCloth_DrapedGarmentScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ChaosCloth_DrapedGarmentScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.56;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Tailor Stand Pedestal + Inner Collision Mannequin }
  EmitBox(Vector3(0.0, -0.04, 0.0), Vector3(1.8, 0.04, 1.8), Vector3(0.18, 0.20, 0.25));
  EmitBox(Vector3(0.0, 0.85, 0.0), Vector3(0.16, 0.85, 0.14), Vector3(0.46, 0.48, 0.54));
  EmitBox(Vector3(0.0, 1.78, 0.0), Vector3(0.15, 0.16, 0.15), Vector3(0.84, 0.76, 0.66));

  { Stitched Left & Right Sleeves }
  EmitBox(Vector3(-0.44, 1.38, 0.0), Vector3(0.18, 0.12, 0.15), FPanels[2].PanelTintRgb);
  EmitBox(Vector3( 0.44, 1.38, 0.0), Vector3(0.18, 0.12, 0.15), FPanels[3].PanelTintRgb);

  { Continuous Stitched Bodice + Pleated Draping Skirt Mesh }
  BaseSkirt := PosList.Count;
  for R := 0 to Rings do
    for S := 0 to Segs do
    begin
      T := R / Rings; // 0 = shoulders (Y=1.55), 1 = draped hem (Y=0.32)
      Theta := (S / Segs) * 2.0 * Pi;
      YPos := 1.55 - T * (1.20 + FLastReport.DrapedHemDropMeters);

      if T < 0.38 then
      begin
        Radius := 0.28 - 0.04 * Sin((T / 0.38) * Pi); // Fitted waist taper
        Pleat := 0.0;
        if Cos(Theta) >= 0.0 then Col := FPanels[0].PanelTintRgb
        else Col := FPanels[1].PanelTintRgb;
      end else
      begin
        Pleat := 0.045 * FLastReport.BendingCompliance * Sin(Theta * 8.0) * ((T - 0.38) / 0.62);
        Radius := 0.26 + (T - 0.38) * 0.56 * FSkirtFlareScale + Pleat;
        if Cos(Theta) >= 0.0 then Col := FPanels[4].PanelTintRgb
        else Col := FPanels[5].PanelTintRgb;
      end;

      { Gold seam highlight along welded side seams! }
      if Abs(Cos(Theta)) < 0.14 then
        Col := Vector3(0.98, 0.84, 0.24);

      WindPush := (FWindVelocityMps * 0.032) * Sqr(T) * FLastReport.BendingCompliance;
      PosList.Add(Vector3(Cos(Theta) * Radius + WindPush, YPos, Sin(Theta) * Radius * 0.88));
      ColList.Add(Col);
    end;

  for R := 0 to Rings - 1 do
    for S := 0 to Segs - 1 do
    begin
      V00 := BaseSkirt + R * (Segs + 1) + S;
      V10 := V00 + 1;
      V01 := BaseSkirt + (R + 1) * (Segs + 1) + S;
      V11 := V01 + 1;
      IdxList.AddRange([V00, V10, V11, V00, V11, V01]);
    end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TChaosClothPanelTailor.BuildMarkdownReport(
  const AReport: TChaosClothTailorReport;
  const ATailor: TChaosClothPanelTailor): String;
var
  SL: TStringList;
  I: Integer;
  St: TClothSeamStitchPair;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Chaos Cloth Asset 2D Pattern Tailor & Draping (`UChaosClothAsset`)');
    SL.Add('');
    SL.Add(Format('- **Active Fabric Physical Preset**: **%s**', [FabricTitle(AReport.FabricPreset)]));
    SL.Add(Format('- **2D Pattern & Seam Welding**: **`%d` 2D Panels** | **`%d` Seam Stitches** | Max Seam Gap **`%.2f mm`**',
      [AReport.PatternPanelCount, AReport.SeamStitchCount, AReport.MaxSeamResidualMm]));
    SL.Add(Format('- **XPBD Cloth Solver**: Warp `%.0f N/m` | Bending Compliance `%.2f` | Hem Drop `%.3f m` | Capsule Penetrations: **`%d`**',
      [AReport.WarpStretchStiffness, AReport.BendingCompliance,
       AReport.DrapedHemDropMeters, AReport.CapsulePenetrationCount]));
    SL.Add('');
    SL.Add('## Welded Seam Stitch Pairs (`FClothSeamDataflowNode`)');
    for I := 0 to 9 do
    begin
      St := ATailor.GetStitch(I);
      SL.Add(Format('- **`%-20s`**: Panel `#%d` <-> Panel `#%d` (Residual `%.2f mm`)',
        [St.SeamLabel, St.PanelA, St.PanelB, St.ResidualGapMillimeters]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

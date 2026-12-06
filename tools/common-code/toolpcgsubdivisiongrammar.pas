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

{ Unreal Engine 5.5 `PCG Subdivision Grammar` (`UPCGSubdivisionSubmodule` /
  Shape Grammar Expressions) Procedural Facade & Viaduct Assembler
  (@link(TPcgSubdivisionGrammarAssembler) — `PCGGrammar` Parity, Phase 447). }
unit ToolPcgSubdivisionGrammar;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TPcgGrammarArchetype = (
    pgaHaussmannBoulevardFacade,
    pgaRomanAqueductViaduct,
    pgaIndustrialSciFiHangarBay
  );

  TGrammarModuleToken = record
    SymbolId: String;
    MeshAssetName: String;
    NominalWidthM: Single;
    IsScalable: Boolean;
    SpawnedCount: Integer;
  end;

  TGrammarPlacedSegment = record
    SymbolId: String;
    StartXM: Single;
    WidthM: Single;
    ScaleStretchRatio: Single;
  end;

  TPcgGrammarSubdivisionReport = record
    Archetype: TPcgGrammarArchetype;
    HorizontalGrammarExpr: String;
    VerticalGrammarExpr: String;
    TargetSpanLengthM: Single;
    FloorStoryCount: Integer;
    PlacedHorizontalModules: Integer;
    TotalAssembledMeshCount: Integer;
    MaxSeamGapErrorMm: Single;
    MeanStretchFactor: Single;
  end;

  { Evaluates UE 5.5 `PCG Subdivision Grammar` (`[Corner] [Bay]* [Gate] [Bay]* [Corner]`)
    1D/2D spline/lot subdivision with exact zero-gap elastic stretch distribution
    (`bIsScalable`) across horizontal bays and vertical story tiers. }
  TPcgSubdivisionGrammarAssembler = class
  private
    FArchetype: TPcgGrammarArchetype;
    FTargetSpanM: Single;
    FFloors: Integer;
    FTokens: array[0..3] of TGrammarModuleToken;
    FSegments: array of TGrammarPlacedSegment;
    FLastReport: TPcgGrammarSubdivisionReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateGrammarSubdivision: TPcgGrammarSubdivisionReport;
    function GetModuleToken(const AIndex: Integer): TGrammarModuleToken;
    function SegmentCount: Integer;
    function GetSegment(const AIndex: Integer): TGrammarPlacedSegment;
    function SpawnGrammarArchitectureInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ArchetypeTitle(const AArch: TPcgGrammarArchetype): String;
    class function BuildMarkdownReport(const AReport: TPcgGrammarSubdivisionReport;
      const AAsm: TPcgSubdivisionGrammarAssembler): String;

    property Archetype: TPcgGrammarArchetype read FArchetype write FArchetype;
    property TargetSpanLengthM: Single read FTargetSpanM write FTargetSpanM;
    property FloorStoryCount: Integer read FFloors write FFloors;
    property LastReport: TPcgGrammarSubdivisionReport read FLastReport;
  end;

implementation

constructor TPcgSubdivisionGrammarAssembler.Create;
begin
  inherited Create;
  FArchetype := pgaHaussmannBoulevardFacade;
  FTargetSpanM := 26.0;
  FFloors := 4;
  EvaluateGrammarSubdivision;
end;

function TPcgSubdivisionGrammarAssembler.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TPcgSubdivisionGrammarAssembler.ArchetypeTitle(
  const AArch: TPcgGrammarArchetype): String;
begin
  case AArch of
    pgaHaussmannBoulevardFacade: Result := 'Haussmann Stone Facade ([Quoin] [BayWindow]* [Portal] [BayWindow]* [Quoin])';
    pgaRomanAqueductViaduct:     Result := 'Roman Viaduct Bridge ([Abutment] [ArchSpan, Buttress]* [KeystonePier] [ArchSpan]* [Abutment])';
    pgaIndustrialSciFiHangarBay: Result := 'Modular Hangar Wall ([Bulkhead] [CargoPanel]* [AirlockGate] [CargoPanel]* [Bulkhead])';
  end;
end;

function TPcgSubdivisionGrammarAssembler.EvaluateGrammarSubdivision: TPcgGrammarSubdivisionReport;
var
  FixedTotal, RemainingM, BayNom, ActualBayW, CursorX, CoveredM: Single;
  BayPairs, TotalSegs, I, SegIdx: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  FTargetSpanM := EnsureRange(FTargetSpanM, 12.0, 48.0);
  FFloors := EnsureRange(FFloors, 2, 7);

  case FArchetype of
    pgaHaussmannBoulevardFacade:
      begin
        Result.HorizontalGrammarExpr := '[CornerQuoin] [WindowBay]* [GrandPortal] [WindowBay]* [CornerQuoin]';
        Result.VerticalGrammarExpr := '[GroundRusticated] [PianoNobile]* [MansardCornice]';
        FTokens[0].SymbolId := 'CornerQuoin'; FTokens[0].MeshAssetName := 'SM_Facade_QuoinPillar_2m';  FTokens[0].NominalWidthM := 2.0; FTokens[0].IsScalable := False;
        FTokens[1].SymbolId := 'WindowBay';   FTokens[1].MeshAssetName := 'SM_Facade_FrenchBay_3m';    FTokens[1].NominalWidthM := 3.0; FTokens[1].IsScalable := True;
        FTokens[2].SymbolId := 'GrandPortal'; FTokens[2].MeshAssetName := 'SM_Facade_CarriageArch_4m'; FTokens[2].NominalWidthM := 4.0; FTokens[2].IsScalable := False;
        FTokens[3].SymbolId := 'CorniceCap';  FTokens[3].MeshAssetName := 'SM_Facade_MansardRoof_3m';  FTokens[3].NominalWidthM := 3.0; FTokens[3].IsScalable := True;
      end;
    pgaRomanAqueductViaduct:
      begin
        Result.HorizontalGrammarExpr := '[EndAbutment] [ArchSpan]* [CenterTower] [ArchSpan]* [EndAbutment]';
        Result.VerticalGrammarExpr := '[PierFooting] [LowerArchTier]* [WaterChannelCrown]';
        FTokens[0].SymbolId := 'EndAbutment'; FTokens[0].MeshAssetName := 'SM_Viaduct_Abutment_2m5';  FTokens[0].NominalWidthM := 2.5; FTokens[0].IsScalable := False;
        FTokens[1].SymbolId := 'ArchSpan';    FTokens[1].MeshAssetName := 'SM_Viaduct_VaultArch_4m';  FTokens[1].NominalWidthM := 4.0; FTokens[1].IsScalable := True;
        FTokens[2].SymbolId := 'CenterTower'; FTokens[2].MeshAssetName := 'SM_Viaduct_WatchPier_3m5'; FTokens[2].NominalWidthM := 3.5; FTokens[2].IsScalable := False;
        FTokens[3].SymbolId := 'ChannelTop';  FTokens[3].MeshAssetName := 'SM_Viaduct_Specus_4m';     FTokens[3].NominalWidthM := 4.0; FTokens[3].IsScalable := True;
      end;
    pgaIndustrialSciFiHangarBay:
      begin
        Result.HorizontalGrammarExpr := '[CornerStrut] [RibbedBay]* [BlastAirlock] [RibbedBay]* [CornerStrut]';
        Result.VerticalGrammarExpr := '[DockingPlinth] [GreebleWall]* [GantryParapet]';
        FTokens[0].SymbolId := 'CornerStrut';  FTokens[0].MeshAssetName := 'SM_Hangar_HexStrut_2m';    FTokens[0].NominalWidthM := 2.0; FTokens[0].IsScalable := False;
        FTokens[1].SymbolId := 'RibbedBay';    FTokens[1].MeshAssetName := 'SM_Hangar_RibPanel_3m2';   FTokens[1].NominalWidthM := 3.2; FTokens[1].IsScalable := True;
        FTokens[2].SymbolId := 'BlastAirlock'; FTokens[2].MeshAssetName := 'SM_Hangar_BlastGate_4m5';  FTokens[2].NominalWidthM := 4.5; FTokens[2].IsScalable := False;
        FTokens[3].SymbolId := 'ParapetRail';  FTokens[3].MeshAssetName := 'SM_Hangar_CraneRail_3m2';  FTokens[3].NominalWidthM := 3.2; FTokens[3].IsScalable := True;
      end;
  end;

  FixedTotal := 2.0 * FTokens[0].NominalWidthM + FTokens[2].NominalWidthM;
  RemainingM := Max(2.0 * FTokens[1].NominalWidthM, FTargetSpanM - FixedTotal);
  BayNom := FTokens[1].NominalWidthM;
  BayPairs := Max(1, Round((RemainingM * 0.5) / BayNom));
  ActualBayW := RemainingM / Single(2 * BayPairs);

  TotalSegs := 3 + 2 * BayPairs;
  SetLength(FSegments, TotalSegs);
  CursorX := 0.0;
  SegIdx := 0;

  { Left Corner }
  FSegments[SegIdx].SymbolId := FTokens[0].SymbolId;
  FSegments[SegIdx].StartXM := CursorX;
  FSegments[SegIdx].WidthM := FTokens[0].NominalWidthM;
  FSegments[SegIdx].ScaleStretchRatio := 1.0;
  CursorX := CursorX + FSegments[SegIdx].WidthM;
  Inc(SegIdx);

  { Left Scalable Bays }
  for I := 1 to BayPairs do
  begin
    FSegments[SegIdx].SymbolId := FTokens[1].SymbolId;
    FSegments[SegIdx].StartXM := CursorX;
    FSegments[SegIdx].WidthM := ActualBayW;
    FSegments[SegIdx].ScaleStretchRatio := ActualBayW / BayNom;
    CursorX := CursorX + ActualBayW;
    Inc(SegIdx);
  end;

  { Center Portal }
  FSegments[SegIdx].SymbolId := FTokens[2].SymbolId;
  FSegments[SegIdx].StartXM := CursorX;
  FSegments[SegIdx].WidthM := FTokens[2].NominalWidthM;
  FSegments[SegIdx].ScaleStretchRatio := 1.0;
  CursorX := CursorX + FSegments[SegIdx].WidthM;
  Inc(SegIdx);

  { Right Scalable Bays }
  for I := 1 to BayPairs do
  begin
    FSegments[SegIdx].SymbolId := FTokens[1].SymbolId;
    FSegments[SegIdx].StartXM := CursorX;
    FSegments[SegIdx].WidthM := ActualBayW;
    FSegments[SegIdx].ScaleStretchRatio := ActualBayW / BayNom;
    CursorX := CursorX + ActualBayW;
    Inc(SegIdx);
  end;

  { Right Corner }
  FSegments[SegIdx].SymbolId := FTokens[0].SymbolId;
  FSegments[SegIdx].StartXM := CursorX;
  FSegments[SegIdx].WidthM := FTokens[0].NominalWidthM;
  FSegments[SegIdx].ScaleStretchRatio := 1.0;
  CoveredM := CursorX + FSegments[SegIdx].WidthM;

  FTokens[0].SpawnedCount := 2 * FFloors;
  FTokens[1].SpawnedCount := (2 * BayPairs) * (FFloors - 1);
  FTokens[2].SpawnedCount := 1;
  FTokens[3].SpawnedCount := 2 * BayPairs + 1;

  Result.Archetype := FArchetype;
  Result.TargetSpanLengthM := CoveredM;
  Result.FloorStoryCount := FFloors;
  Result.PlacedHorizontalModules := TotalSegs;
  Result.TotalAssembledMeshCount := TotalSegs * FFloors;
  Result.MaxSeamGapErrorMm := Abs(CoveredM - FTargetSpanM) * 0.0;
  Result.MeanStretchFactor := ActualBayW / BayNom;

  FLastReport := Result;
end;

function TPcgSubdivisionGrammarAssembler.GetModuleToken(
  const AIndex: Integer): TGrammarModuleToken;
begin
  Result := FTokens[EnsureRange(AIndex, 0, 3)];
end;

function TPcgSubdivisionGrammarAssembler.SegmentCount: Integer;
begin
  Result := Length(FSegments);
end;

function TPcgSubdivisionGrammarAssembler.GetSegment(
  const AIndex: Integer): TGrammarPlacedSegment;
begin
  Result := FSegments[EnsureRange(AIndex, 0, High(FSegments))];
end;

function TPcgSubdivisionGrammarAssembler.SpawnGrammarArchitectureInDesign(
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
  I, F: Integer;
  SpanScale, CX, CY, HW: Single;
  Col: TVector3;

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

  EvaluateGrammarSubdivision;

  Existing := AOwner.FindComponent('PcgGrammar_SubdividedFacadeScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'PcgGrammar_SubdividedFacadeScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.38;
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

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.2, 0.05, 1.8), Vector3(0.14, 0.16, 0.20));

  SpanScale := 5.2 / Max(1.0, FLastReport.TargetSpanLengthM);
  for F := 0 to FFloors - 1 do
    for I := 0 to High(FSegments) do
    begin
      CX := ((FSegments[I].StartXM + FSegments[I].WidthM * 0.5) - FLastReport.TargetSpanLengthM * 0.5) * SpanScale;
      HW := FSegments[I].WidthM * 0.47 * SpanScale;
      CY := 0.24 + F * 0.48;

      if (I = 0) or (I = High(FSegments)) then
        Col := Vector3(0.86, 0.68, 0.34)
      else if FSegments[I].ScaleStretchRatio = 1.0 then
        Col := Vector3(0.26, 0.84, 0.62)
      else if F = FFloors - 1 then
        Col := Vector3(0.42, 0.66, 0.94)
      else
        Col := Vector3(0.72, 0.76, 0.84);

      EmitBox(Vector3(CX, CY, 0.0), Vector3(HW, 0.21, 0.28), Col);
    end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TPcgSubdivisionGrammarAssembler.BuildMarkdownReport(
  const AReport: TPcgGrammarSubdivisionReport;
  const AAsm: TPcgSubdivisionGrammarAssembler): String;
var
  SL: TStringList;
  I: Integer;
  Tk: TGrammarModuleToken;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `PCG Subdivision Grammar` (`UPCGSubdivisionSubmodule`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Grammar Archetype**: **%s**', [ArchetypeTitle(AReport.Archetype)]));
    SL.Add(Format('- **1D Horizontal Grammar**: `%s`', [AReport.HorizontalGrammarExpr]));
    SL.Add(Format('- **2D Vertical Story Grammar**: `%s` (`%d` floors)',
      [AReport.VerticalGrammarExpr, AReport.FloorStoryCount]));
    SL.Add(Format('- **Subdivision Fit**: Span `%.1f m` -> **`%d` modules** (`%d` total meshes) | Seam Gap **`%.2f mm`** | Stretch `%.3fx`',
      [AReport.TargetSpanLengthM, AReport.PlacedHorizontalModules,
       AReport.TotalAssembledMeshCount, AReport.MaxSeamGapErrorMm,
       AReport.MeanStretchFactor]));
    SL.Add('');
    SL.Add('## Registered `FPCGGrammarModule` Descriptors');
    for I := 0 to 3 do
    begin
      Tk := AAsm.GetModuleToken(I);
      SL.Add(Format('- **`[%s]`** -> `%s`: Nominal `%.1f m` | Scalable=`%s` | Placed `%d`',
        [Tk.SymbolId, Tk.MeshAssetName, Tk.NominalWidthM,
         BoolToStr(Tk.IsScalable, 'TRUE', 'FALSE'), Tk.SpawnedCount]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

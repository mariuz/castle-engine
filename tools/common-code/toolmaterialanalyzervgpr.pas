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

{ Unreal Engine 5.5 `Material Analyzer` (`SMaterialAnalyzer`) Static-Switch
  Permutation Reducer & `Shader Statistics` (`VGPR` Wave Occupancy) Studio
  (@link(TMaterialAnalyzerVgprOptimizer) — `SMaterialAnalyzer` &
  `SShaderStatistics` Parity, Phase 469 — 189 UE Studios). }
unit ToolMaterialAnalyzerVgpr;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TMaterialAnalyzerMode = (
    mamUnoptimizedSwitchExplosion,
    mamConsolidatedDynamicUniforms,
    mamHalfFloatVgprWaveBoost
  );

  TMaterialInstanceSwitchGroup = record
    GroupLabel: String;
    ChildInstanceCount: Integer;
    UniqueShaderMaps: Integer;
    AllocatedVgprs: Integer;
    SimdWaveOccupancyPct: Single;
  end;

  TMaterialAnalyzerVgprReport = record
    ActiveMode: TMaterialAnalyzerMode;
    TotalChildInstances: Integer;
    CompiledPermutations: Integer;
    ShaderBytecodeMB: Single;
    PermutationReductionPct: Single;
    PeakVgprCount: Integer;
    MeanSimdOccupancyPct: Single;
  end;

  { Simulates UE 5.5 `Window -> Developer Tools -> Material Analyzer`
    (`SMaterialAnalyzer`) & `Shader Statistics` (`VGPR / SGPR` occupancy). }
  TMaterialAnalyzerVgprOptimizer = class
  private
    FMode: TMaterialAnalyzerMode;
    FGroups: array[0..4] of TMaterialInstanceSwitchGroup;
    FLastReport: TMaterialAnalyzerVgprReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function AnalyzePermutations: TMaterialAnalyzerVgprReport;
    function GetSwitchGroup(const AIndex: Integer): TMaterialInstanceSwitchGroup;
    function SpawnOccupancyTowersInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ModeTitle(const AMode: TMaterialAnalyzerMode): String;
    class function BuildMarkdownReport(const AReport: TMaterialAnalyzerVgprReport;
      const AOptimizer: TMaterialAnalyzerVgprOptimizer): String;

    property Mode: TMaterialAnalyzerMode read FMode write FMode;
    property LastReport: TMaterialAnalyzerVgprReport read FLastReport;
  end;

implementation

constructor TMaterialAnalyzerVgprOptimizer.Create;
begin
  inherited Create;
  FMode := mamConsolidatedDynamicUniforms;
  AnalyzePermutations;
end;

function TMaterialAnalyzerVgprOptimizer.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TMaterialAnalyzerVgprOptimizer.ModeTitle(
  const AMode: TMaterialAnalyzerMode): String;
begin
  case AMode of
    mamUnoptimizedSwitchExplosion:  Result := 'Raw 6-Bool StaticSwitch Tree (64 ShaderMaps, 112 VGPRs, 25% Waves)';
    mamConsolidatedDynamicUniforms: Result := 'SMaterialAnalyzer Dynamic-Branch Fix (6 ShaderMaps, 90.6% Saved)';
    mamHalfFloatVgprWaveBoost:      Result := ' Consolidated + min16float Half-Precision (44 VGPRs, 75% SIMD Waves)';
  end;
end;

function TMaterialAnalyzerVgprOptimizer.AnalyzePermutations: TMaterialAnalyzerVgprReport;
const
  Names: array[0..4] of String = (
    'MI_MasterArch_WallMasonry',
    'MI_MasterArch_WetCobble',
    'MI_MasterArch_SnowyRoof',
    'MI_MasterArch_MossyTrim',
    'MI_MasterArch_TriplanarRock'
  );
  InstCounts: array[0..4] of Integer = (42, 36, 28, 31, 23);
var
  I: Integer;
  SumOcc: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveMode := FMode;
  SumOcc := 0.0;

  for I := 0 to 4 do
  begin
    FGroups[I].GroupLabel := Names[I];
    FGroups[I].ChildInstanceCount := InstCounts[I];
    Result.TotalChildInstances := Result.TotalChildInstances + InstCounts[I];

    case FMode of
      mamUnoptimizedSwitchExplosion:
        begin
          if I < 4 then FGroups[I].UniqueShaderMaps := 13 else FGroups[I].UniqueShaderMaps := 12;
          FGroups[I].AllocatedVgprs := 104 + I * 2;
          FGroups[I].SimdWaveOccupancyPct := 25.0;
        end;
      mamConsolidatedDynamicUniforms:
        begin
          if I = 4 then FGroups[I].UniqueShaderMaps := 2 else FGroups[I].UniqueShaderMaps := 1;
          FGroups[I].AllocatedVgprs := 64 + I * 2;
          FGroups[I].SimdWaveOccupancyPct := 50.0;
        end;
      mamHalfFloatVgprWaveBoost:
        begin
          if I = 4 then FGroups[I].UniqueShaderMaps := 2 else FGroups[I].UniqueShaderMaps := 1;
          FGroups[I].AllocatedVgprs := 40 + I;
          FGroups[I].SimdWaveOccupancyPct := 75.0;
        end;
    end;

    Result.CompiledPermutations := Result.CompiledPermutations + FGroups[I].UniqueShaderMaps;
    if FGroups[I].AllocatedVgprs > Result.PeakVgprCount then
      Result.PeakVgprCount := FGroups[I].AllocatedVgprs;
    SumOcc := SumOcc + FGroups[I].SimdWaveOccupancyPct;
  end;

  Result.ShaderBytecodeMB := Result.CompiledPermutations * 1.35;
  Result.PermutationReductionPct := EnsureRange(
    (1.0 - (Result.CompiledPermutations / 64.0)) * 100.0, 0.0, 98.0);
  Result.MeanSimdOccupancyPct := SumOcc / 5.0;

  FLastReport := Result;
end;

function TMaterialAnalyzerVgprOptimizer.GetSwitchGroup(
  const AIndex: Integer): TMaterialInstanceSwitchGroup;
begin
  Result := FGroups[EnsureRange(AIndex, 0, 4)];
end;

function TMaterialAnalyzerVgprOptimizer.SpawnOccupancyTowersInDesign(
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
  HBar: Single;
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

  AnalyzePermutations;

  Existing := AOwner.FindComponent('MaterialAnalyzer_VgprScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MaterialAnalyzer_VgprScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.26;
  Mat.Metallic := 0.28;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.9, 0.05, 2.2), Vector3(0.12, 0.14, 0.18));

  for I := 0 to 4 do
  begin
    HBar := EnsureRange(FGroups[I].SimdWaveOccupancyPct / 38.0, 0.45, 2.15);
    if FGroups[I].AllocatedVgprs >= 96 then
      Col := Vector3(0.96, 0.28, 0.32)
    else if FGroups[I].AllocatedVgprs <= 48 then
      Col := Vector3(0.24, 0.90, 0.62)
    else
      Col := Vector3(0.28, 0.74, 0.96);
    EmitBox(Vector3((I - 2.0) * 1.05, HBar * 0.5, 0.0), Vector3(0.36, HBar * 0.5, 0.36), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMaterialAnalyzerVgprOptimizer.BuildMarkdownReport(
  const AReport: TMaterialAnalyzerVgprReport;
  const AOptimizer: TMaterialAnalyzerVgprOptimizer): String;
var
  SL: TStringList;
  I: Integer;
  G: TMaterialInstanceSwitchGroup;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Material Analyzer` & `Shader Statistics` (`VGPR`) Studio');
    SL.Add('');
    SL.Add(Format('- **Active Optimization Pass**: **%s**', [ModeTitle(AReport.ActiveMode)]));
    SL.Add(Format('- **Compiled Permutations**: **`%d`** (`%.1f%%` reduction) | Bytecode `%.1f MB`',
      [AReport.CompiledPermutations, AReport.PermutationReductionPct, AReport.ShaderBytecodeMB]));
    SL.Add(Format('- **Register Pressure & SIMD Waves**: Peak **`%d` VGPRs** | **`%.0f%%` Active Waves**',
      [AReport.PeakVgprCount, AReport.MeanSimdOccupancyPct]));
    SL.Add('');
    SL.Add('## `SMaterialAnalyzer` Static-Switch Hierarchy & Wave Occupancy');
    for I := 0 to 4 do
    begin
      G := AOptimizer.GetSwitchGroup(I);
      SL.Add(Format('- **`%s`** (`%d` MIs): **`%d` ShaderMaps** | **`%d` VGPRs** | Occupancy **`%.0f%%`**',
        [G.GroupLabel, G.ChildInstanceCount, G.UniqueShaderMaps, G.AllocatedVgprs, G.SimdWaveOccupancyPct]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

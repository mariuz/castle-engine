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

{ Unreal Engine 5.5 Modeling Mode `UBakeMeshAttributeMapsTool` & `FMeshMapBaker`
  High-to-Low Poly Cage Raycast Map Baker Studio
  (@link(TModelingCageAttributeBaker) — `UBakeMeshAttributeMapsTool` Parity,
  Phase 456). }
unit ToolModelingCageBaker;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TCageBakePreset = (
    cbpOptimalInflatedCage35mm,
    cbpUnderExtrudedTightCage4mm,
    cbpUltra4KBentNormal64Rays
  );

  TBakedAttributeMapChannel = record
    MapAssetName: String;
    BakerPassType: String;
    ResolutionPx: Integer;
    SamplesPerTexel: Integer;
    ValidHitPct: Single;
    BakePassTimeMs: Single;
  end;

  TModelingCageBakeReport = record
    ActivePreset: TCageBakePreset;
    HighPolyTriangles: Integer;
    LowPolyTriangles: Integer;
    CageOffsetMm: Single;
    UvGutterDilationPx: Integer;
    RayMissArtifactPct: Single;
    TotalBakeTimeMs: Single;
    BakedMapCount: Integer;
  end;

  { Simulates UE 5.5 Modeling Mode `UBakeMeshAttributeMapsTool` (`FMeshMapBaker`)
    cage-offset raycasting from a 2.4M-tri sculpt onto a 4.8K-tri game mesh
    across MikkTSpace Normal, Curvature, SSS Thickness, and Bent-Normal maps. }
  TModelingCageAttributeBaker = class
  private
    FPreset: TCageBakePreset;
    FMaps: array[0..3] of TBakedAttributeMapChannel;
    FLastReport: TModelingCageBakeReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function BakeHighToLowMaps: TModelingCageBakeReport;
    function GetBakedMap(const AIndex: Integer): TBakedAttributeMapChannel;
    function SpawnCageEnvelopeInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PresetTitle(const APreset: TCageBakePreset): String;
    class function BuildMarkdownReport(const AReport: TModelingCageBakeReport;
      const ABaker: TModelingCageAttributeBaker): String;

    property Preset: TCageBakePreset read FPreset write FPreset;
    property LastReport: TModelingCageBakeReport read FLastReport;
  end;

implementation

constructor TModelingCageAttributeBaker.Create;
begin
  inherited Create;
  FPreset := cbpOptimalInflatedCage35mm;
  BakeHighToLowMaps;
end;

function TModelingCageAttributeBaker.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TModelingCageAttributeBaker.PresetTitle(
  const APreset: TCageBakePreset): String;
begin
  case APreset of
    cbpOptimalInflatedCage35mm:   Result := '2048px Optimal Cage (+35mm Offset, 4px Gutter, 0% Miss)';
    cbpUnderExtrudedTightCage4mm: Result := '2048px Tight Cage (+4mm Offset -> 6.8% Crest Ray-Miss!)';
    cbpUltra4KBentNormal64Rays:   Result := '4096px Cinema 64-Ray BentNormal + SSS Thickness Pass';
  end;
end;

function TModelingCageAttributeBaker.BakeHighToLowMaps: TModelingCageBakeReport;
const
  MapNames: array[0..3] of String = (
    'T_Reliquary_TangentNormal_BC5',
    'T_Reliquary_MeanCurvature_R8',
    'T_Reliquary_SubsurfaceThick_R8',
    'T_Reliquary_BentNormal_BC5'
  );
  PassTypes: array[0..3] of String = (
    'FMeshNormalMapBaker (MikkTSpace)',
    'FMeshCurvatureMapBaker (Edge/Cavity)',
    'FMeshThicknessBaker (Inward 120-deg Cone)',
    'FMeshBentNormalBaker (Cosine Hemisphere)'
  );
var
  I, ResPx, BaseSamples: Integer;
  HitPct, MultMs: Single;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActivePreset := FPreset;
  Result.HighPolyTriangles := 2400000;
  Result.LowPolyTriangles := 4800;
  Result.BakedMapCount := 4;
  Result.UvGutterDilationPx := 4;

  case FPreset of
    cbpOptimalInflatedCage35mm:
      begin
        ResPx := 2048;
        Result.CageOffsetMm := 35.0;
        Result.RayMissArtifactPct := 0.0;
        HitPct := 100.0;
        BaseSamples := 16;
        MultMs := 1.0;
      end;
    cbpUnderExtrudedTightCage4mm:
      begin
        ResPx := 2048;
        Result.CageOffsetMm := 4.0;
        Result.RayMissArtifactPct := 6.8;
        HitPct := 93.2;
        BaseSamples := 16;
        MultMs := 0.95;
      end;
    cbpUltra4KBentNormal64Rays:
      begin
        ResPx := 4096;
        Result.CageOffsetMm := 38.0;
        Result.RayMissArtifactPct := 0.0;
        HitPct := 100.0;
        BaseSamples := 64;
        MultMs := 3.4;
      end;
  end;

  for I := 0 to 3 do
  begin
    FMaps[I].MapAssetName := MapNames[I];
    FMaps[I].BakerPassType := PassTypes[I];
    FMaps[I].ResolutionPx := ResPx;
    if I <= 1 then
      FMaps[I].SamplesPerTexel := 4
    else
      FMaps[I].SamplesPerTexel := BaseSamples;
    FMaps[I].ValidHitPct := HitPct;
    FMaps[I].BakePassTimeMs := (18.5 + I * 26.0) * MultMs;
    Result.TotalBakeTimeMs := Result.TotalBakeTimeMs + FMaps[I].BakePassTimeMs;
  end;

  FLastReport := Result;
end;

function TModelingCageAttributeBaker.GetBakedMap(
  const AIndex: Integer): TBakedAttributeMapChannel;
begin
  Result := FMaps[EnsureRange(AIndex, 0, 3)];
end;

function TModelingCageAttributeBaker.SpawnCageEnvelopeInDesign(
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
  CageHalf: Single;
  CageCol: TVector3;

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

  BakeHighToLowMaps;

  Existing := AOwner.FindComponent('ModelingBake_CageEnvelopeScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ModelingBake_CageEnvelopeScene';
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

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.6, 0.05, 2.6), Vector3(0.12, 0.14, 0.18));

  { Inner High-Detail Sculpt Core + Relief Finials }
  EmitBox(Vector3(0.0, 1.05, 0.0), Vector3(0.78, 0.88, 0.78), Vector3(0.52, 0.56, 0.98));
  for I := 0 to 3 do
    EmitBox(
      Vector3(Cos(I * 0.5 * Pi) * 0.86, 1.15, Sin(I * 0.5 * Pi) * 0.86),
      Vector3(0.18, 0.42, 0.18),
      Vector3(0.76, 0.48, 0.94));

  { Outer Extruded Projection Cage Struts }
  CageHalf := 0.82 + (FLastReport.CageOffsetMm / 120.0);
  if FLastReport.RayMissArtifactPct > 0.1 then
    CageCol := Vector3(0.96, 0.28, 0.30)
  else
    CageCol := Vector3(0.24, 0.90, 0.62);

  for I := 0 to 3 do
    EmitBox(
      Vector3(Cos((I + 0.5) * 0.5 * Pi) * CageHalf, 1.08, Sin((I + 0.5) * 0.5 * Pi) * CageHalf),
      Vector3(0.06, 1.02, 0.06),
      CageCol);
  EmitBox(Vector3(0.0, 2.12, 0.0), Vector3(CageHalf, 0.05, CageHalf), CageCol);

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TModelingCageAttributeBaker.BuildMarkdownReport(
  const AReport: TModelingCageBakeReport;
  const ABaker: TModelingCageAttributeBaker): String;
var
  SL: TStringList;
  I: Integer;
  M: TBakedAttributeMapChannel;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Modeling Mode `UBakeMeshAttributeMapsTool` Cage Baker');
    SL.Add('');
    SL.Add(Format('- **Active Cage Profile**: **%s**', [PresetTitle(AReport.ActivePreset)]));
    SL.Add(Format('- **Mesh Reduction Ratio**: `2,400,000` High-Poly tris -> **`4,800` Low-Poly tris** (`500:1`)', []));
    SL.Add(Format('- **Cage Offset & Ray Hits**: **`+%.1f mm`** | Gutter `%d px` | Ray-Miss **`%.1f%%`** | Total `%.1f ms`',
      [AReport.CageOffsetMm, AReport.UvGutterDilationPx,
       AReport.RayMissArtifactPct, AReport.TotalBakeTimeMs]));
    SL.Add('');
    SL.Add('## `FMeshMapBaker` Output Texture Channels');
    for I := 0 to 3 do
    begin
      M := ABaker.GetBakedMap(I);
      SL.Add(Format('- **`%s`** (`%dx%d`, `%d` spp): %s | Valid **`%.1f%%`** (`%.1f ms`)',
        [M.MapAssetName, M.ResolutionPx, M.ResolutionPx, M.SamplesPerTexel,
         M.BakerPassType, M.ValidHitPct, M.BakePassTimeMs]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

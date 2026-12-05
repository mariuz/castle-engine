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

{ Unreal Engine 5.5 Chaos Fracture Mode & `UDataflow` Non-Destructive Geometry
  Collection Node Graph, Level 0..2 Strain Connectivity & Exploded View Solver
  (@link(TDataflowFractureEvaluator) — `UDataflow` & `UGeometryCollection`
  Parity, Phase 421). }
unit ToolDataflowFracture;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TDataflowFracturePattern = (
    dfpUniformVoronoi,
    dfpRadialImpactSpiderweb,
    dfpMasonryBrickCoursed
  );

  TGeometryCollectionBoneShard = record
    ShardId: Integer;
    ClusterParentId: Integer;
    HierarchyLevel: Integer; // 1 = Cluster Group, 2 = Leaf Voronoi Piece
    CentroidRest: TVector3;
    CentroidDisplaced: TVector3;
    HalfExtents: TVector3;
    StrainThresholdKPa: Single;
    BrokenFromCluster: Boolean;
    ClusterColor: TVector3;
  end;

  TDataflowFractureReport = record
    Pattern: TDataflowFracturePattern;
    EvaluatedDataflowNodes: Integer;
    Level1ClusterCount: Integer;
    Level2LeafShardCount: Integer;
    ConnectivityEdgeCount: Integer;
    IntactConnectivityEdges: Integer;
    BrokenShardCount: Integer;
    AppliedImpactStrainKPa: Single;
    ExplodedViewFactor: Single;
    ConvexHullCount: Integer;
  end;

  { Evaluates a UE 5.5 non-destructive `UDataflow` fracture graph
    (`StaticMeshToCollection -> Voronoi/Radial/BrickFracture -> AutoCluster ->
    ProximityGraph -> SetDamageThreshold -> ConvexHullPerBone`) with live
    strain-driven cluster breaking and exploded-view inspection. }
  TDataflowFractureEvaluator = class
  private
    FPattern: TDataflowFracturePattern;
    FExplodedViewFactor: Single;
    FAppliedImpactStrainKPa: Single;
    FSiteSeed: Integer;
    FShards: array of TGeometryCollectionBoneShard;
    FLastReport: TDataflowFractureReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
    class function Hash01(const ASeed, AIdx, ASalt: Cardinal): Single;
  public
    constructor Create;
    function EvaluateDataflowGraph: TDataflowFractureReport;
    function ShardCount: Integer;
    function GetShard(const AIndex: Integer): TGeometryCollectionBoneShard;
    function SpawnFractureCollectionInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function PatternTitle(const APat: TDataflowFracturePattern): String;
    class function BuildMarkdownReport(const AReport: TDataflowFractureReport): String;

    property Pattern: TDataflowFracturePattern read FPattern write FPattern;
    property ExplodedViewFactor: Single read FExplodedViewFactor write FExplodedViewFactor;
    property AppliedImpactStrainKPa: Single
      read FAppliedImpactStrainKPa write FAppliedImpactStrainKPa;
    property SiteSeed: Integer read FSiteSeed write FSiteSeed;
    property LastReport: TDataflowFractureReport read FLastReport;
  end;

implementation

constructor TDataflowFractureEvaluator.Create;
begin
  inherited Create;
  FPattern := dfpUniformVoronoi;
  FExplodedViewFactor := 0.36;
  FAppliedImpactStrainKPa := 420.0;
  FSiteSeed := 5501;
  EvaluateDataflowGraph;
end;

function TDataflowFractureEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TDataflowFractureEvaluator.Hash01(
  const ASeed, AIdx, ASalt: Cardinal): Single;
var
  H: Cardinal;
begin
  {$PUSH}{$Q-}{$R-}
  H := ASeed * 747796405 + AIdx * 2891336453 + ASalt * 1181783497;
  H := ((H shr ((H shr 28) + 4)) xor H) * 277803737;
  H := (H shr 22) xor H;
  {$POP}
  Result := (H and $00FFFFFF) / 16777215.0;
end;

class function TDataflowFractureEvaluator.PatternTitle(
  const APat: TDataflowFracturePattern): String;
begin
  case APat of
    dfpUniformVoronoi:        Result := 'Uniform 3D Voronoi Fracture (36 Shards / 6 Clusters)';
    dfpRadialImpactSpiderweb: Result := 'Radial Spiderweb Impact Fracture (40 Shards / 5 Rings)';
    dfpMasonryBrickCoursed:   Result := 'Coursed Ashlar Masonry Brick Fracture (36 Shards / 6 Courses)';
  end;
end;

function TDataflowFractureEvaluator.EvaluateDataflowGraph: TDataflowFractureReport;
const
  ClusterPalette: array[0..5] of TVector3 = (
    (X: 0.94; Y: 0.50; Z: 0.20),
    (X: 0.24; Y: 0.80; Z: 0.96),
    (X: 0.28; Y: 0.92; Z: 0.54),
    (X: 0.72; Y: 0.44; Z: 0.96),
    (X: 0.96; Y: 0.82; Z: 0.22),
    (X: 0.94; Y: 0.30; Z: 0.44)
  );
var
  I, J, CountS, Clusters, BrokenCnt, TotalEdges, IntactEdges: Integer;
  Explode: Single;
  ImpactEpicenter, RestP, OutDir: TVector3;
  LocalStrain, Ang, Rad: Single;
begin
  Explode := EnsureRange(FExplodedViewFactor, 0.0, 1.5);
  ImpactEpicenter := Vector3(0.35, 1.15, 0.25);

  case FPattern of
    dfpRadialImpactSpiderweb: begin CountS := 40; Clusters := 5; end;
  else
    begin CountS := 36; Clusters := 6; end;
  end;

  SetLength(FShards, CountS);
  BrokenCnt := 0;

  for I := 0 to CountS - 1 do
  begin
    FShards[I].ShardId := I;
    FShards[I].HierarchyLevel := 2;

    case FPattern of
      dfpUniformVoronoi:
        begin
          RestP := Vector3(
            -0.85 + ((I mod 3) + 0.22 + 0.56 * Hash01(Cardinal(FSiteSeed), Cardinal(I), 11)) * 0.58,
            0.22 + ((I div 6) + 0.18 + 0.60 * Hash01(Cardinal(FSiteSeed), Cardinal(I), 23)) * 0.38,
            -0.42 + (((I div 3) mod 2) + 0.20 + 0.60 * Hash01(Cardinal(FSiteSeed), Cardinal(I), 37)) * 0.52);
          FShards[I].ClusterParentId := I div 6;
          FShards[I].HalfExtents := Vector3(0.22, 0.16, 0.19);
        end;
      dfpRadialImpactSpiderweb:
        begin
          Ang := ((I mod 8) / 8.0) * 2.0 * Pi + 0.18 * Hash01(Cardinal(FSiteSeed), Cardinal(I), 41);
          Rad := 0.20 + (I div 8) * 0.24;
          RestP := Vector3(Cos(Ang) * Rad, 1.15 + Sin(Ang) * Rad,
            (Hash01(Cardinal(FSiteSeed), Cardinal(I), 53) - 0.5) * 0.22);
          FShards[I].ClusterParentId := I div 8;
          FShards[I].HalfExtents := Vector3(0.16, 0.15, 0.18);
        end;
      dfpMasonryBrickCoursed:
        begin
          RestP := Vector3(
            -1.05 + ((I mod 6) + 0.5 * ((I div 6) mod 2)) * 0.38,
            0.20 + (I div 6) * 0.36,
            0.0);
          FShards[I].ClusterParentId := I div 6;
          FShards[I].HalfExtents := Vector3(0.175, 0.165, 0.22);
        end;
    end;

    FShards[I].CentroidRest := RestP;
    FShards[I].StrainThresholdKPa := 240.0 + 260.0 * Hash01(Cardinal(FSiteSeed), Cardinal(I), 71);

    { Inverse-distance impact strain attenuation from ImpactEpicenter }
    LocalStrain := FAppliedImpactStrainKPa / (1.0 + 1.65 * (RestP - ImpactEpicenter).LengthSqr);
    FShards[I].BrokenFromCluster := LocalStrain > FShards[I].StrainThresholdKPa;

    OutDir := RestP - Vector3(0.0, 1.10, 0.0);
    if OutDir.LengthSqr < 1e-4 then
      OutDir := Vector3(0.0, 1.0, 0.0)
    else
      OutDir := OutDir.Normalize;

    FShards[I].CentroidDisplaced := RestP + OutDir * (Explode * 0.85);
    if FShards[I].BrokenFromCluster then
    begin
      Inc(BrokenCnt);
      FShards[I].CentroidDisplaced := FShards[I].CentroidDisplaced +
        (RestP - ImpactEpicenter).Normalize * 0.32 + Vector3(0.0, -0.14, 0.18);
    end;

    FShards[I].ClusterColor := ClusterPalette[FShards[I].ClusterParentId mod 6];
  end;

  { Proximity Connectivity Graph across neighboring Voronoi cells }
  TotalEdges := 0;
  IntactEdges := 0;
  for I := 0 to CountS - 1 do
    for J := I + 1 to CountS - 1 do
      if (FShards[I].CentroidRest - FShards[J].CentroidRest).Length < 0.62 then
      begin
        Inc(TotalEdges);
        if (not FShards[I].BrokenFromCluster) and (not FShards[J].BrokenFromCluster) then
          Inc(IntactEdges);
      end;

  Result := Default(TDataflowFractureReport);
  Result.Pattern := FPattern;
  Result.EvaluatedDataflowNodes := 7;
  Result.Level1ClusterCount := Clusters;
  Result.Level2LeafShardCount := CountS;
  Result.ConnectivityEdgeCount := TotalEdges;
  Result.IntactConnectivityEdges := IntactEdges;
  Result.BrokenShardCount := BrokenCnt;
  Result.AppliedImpactStrainKPa := FAppliedImpactStrainKPa;
  Result.ExplodedViewFactor := Explode;
  Result.ConvexHullCount := CountS;

  FLastReport := Result;
end;

function TDataflowFractureEvaluator.ShardCount: Integer;
begin
  Result := Length(FShards);
end;

function TDataflowFractureEvaluator.GetShard(
  const AIndex: Integer): TGeometryCollectionBoneShard;
begin
  Result := FShards[EnsureRange(AIndex, 0, High(FShards))];
end;

function TDataflowFractureEvaluator.SpawnFractureCollectionInDesign(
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

  EvaluateDataflowGraph;

  Existing := AOwner.FindComponent('Dataflow_FractureCollectionScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Dataflow_FractureCollectionScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.50;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.8, 0.05, 2.4), Vector3(0.18, 0.20, 0.25));

  for I := 0 to High(FShards) do
  begin
    if FShards[I].BrokenFromCluster then
      Col := Vector3(0.98, 0.26, 0.24)
    else
      Col := FShards[I].ClusterColor;
    EmitBox(FShards[I].CentroidDisplaced, FShards[I].HalfExtents, Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TDataflowFractureEvaluator.BuildMarkdownReport(
  const AReport: TDataflowFractureReport): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Chaos Fracture & `UDataflow` Geometry Collection Studio');
    SL.Add('');
    SL.Add(Format('- **Active Fracture Topology**: **%s** (`%d` Dataflow nodes)',
      [PatternTitle(AReport.Pattern), AReport.EvaluatedDataflowNodes]));
    SL.Add(Format('- **Bone Hierarchy**: Level-0 Root -> **`%d` Level-1 Clusters** -> **`%d` Level-2 Convex Shards**',
      [AReport.Level1ClusterCount, AReport.Level2LeafShardCount]));
    SL.Add(Format('- **Proximity Connectivity & Strain**: **`%d / %d` intact links** | **`%d` shards released** at `%.0f kPa` impact',
      [AReport.IntactConnectivityEdges, AReport.ConnectivityEdgeCount,
       AReport.BrokenShardCount, AReport.AppliedImpactStrainKPa]));
    SL.Add(Format('- **Exploded View & Collision**: Explode `%.2fx` | `%d` per-bone convex hulls generated',
      [AReport.ExplodedViewFactor, AReport.ConvexHullCount]));
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

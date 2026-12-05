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

{ Unreal Engine 5.5 Chaos Fracture & `UDataflow` Geometry Collection Node
  Graph Studio (@link(TDataflowFractureForm) — `UGeometryCollection` Parity,
  Phase 421). }
unit FormDataflowFracture;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolDataflowFracture;

type
  TDataflowFractureModifiedCallback = procedure(const UndoComment: String) of object;

  TDataflowFractureForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TDataflowFractureModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TDataflowFractureEvaluator;
    FLastReport: TDataflowFractureReport;

    FLblSummary: TLabel;
    FPaintDag: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildFractureScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintDataflowDagAndConnectivity(Sender: TObject);

    procedure BtnVoronoiClick(Sender: TObject);
    procedure BtnRadialClick(Sender: TObject);
    procedure BtnBrickClick(Sender: TObject);
    procedure BtnCycleExplodeClick(Sender: TObject);
    procedure BtnImpactSpikeClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TDataflowFractureModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TDataflowFractureForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TDataflowFractureModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TDataflowFractureEvaluator.Create;

  Caption := 'UE 5.5 Chaos Fracture & UDataflow Geometry Collection Studio (Phase 421)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildFractureScene;
  RefreshView;
end;

destructor TDataflowFractureForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TDataflowFractureForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TDataflowFractureForm.BuildUi;
var
  PnlToolbar, PnlHeader, PnlBody, PnlCenter: TPanel;
  LblTitle: TLabel;
  BtnClose: TButton;

  procedure AddBtn(const ACaption: String; const AHandler: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := PnlToolbar;
    B.Left := 10000 + PnlToolbar.ControlCount * 170;
    B.Align := alLeft;
    B.AutoSize := True;
    B.BorderSpacing.Around := 4;
    B.Caption := ACaption;
    B.OnClick := AHandler;
  end;

begin
  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 32, 34);

  AddBtn('Uniform Voronoi', @BtnVoronoiClick);
  AddBtn('Radial Spiderweb', @BtnRadialClick);
  AddBtn('Masonry Brick', @BtnBrickClick);
  AddBtn('Cycle Exploded View', @BtnCycleExplodeClick);
  AddBtn('Spike Strain (850 kPa)', @BtnImpactSpikeClick);
  AddBtn('Copy Dataflow Report', @BtnCopyReportClick);

  BtnClose := TButton.Create(Self);
  BtnClose.Parent := PnlToolbar;
  BtnClose.Align := alRight;
  BtnClose.AutoSize := True;
  BtnClose.BorderSpacing.Around := 4;
  BtnClose.Caption := 'Close';
  BtnClose.ModalResult := mrClose;

  PnlHeader := TPanel.Create(Self);
  PnlHeader.Parent := Self;
  PnlHeader.Align := alTop;
  PnlHeader.Height := 50;
  PnlHeader.BevelOuter := bvNone;
  PnlHeader.Color := RGBToColor(20, 20, 22);

  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := PnlHeader;
  LblTitle.Align := alTop;
  LblTitle.ShowAccelChar := False;
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 Chaos Fracture + UDataflow Geometry Collection — Non-Destructive Voronoi/Radial/Brick DAG + Level 0..2 Strain Clusters';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.ShowAccelChar := False;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(96, 222, 152);
  FLblSummary.Caption := 'Ready.';

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(16, 16, 18);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 480;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 540;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 495;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(18, 20, 24);

  FPaintDag := TPaintBox.Create(Self);
  FPaintDag.Parent := PnlCenter;
  FPaintDag.Align := alClient;
  FPaintDag.OnPaint := @PaintDataflowDagAndConnectivity;

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBody;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssAutoBoth;
  FMemoReport.Font.Name := 'Monospace';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(16, 16, 18);
  FMemoReport.Font.Color := RGBToColor(218, 224, 234);
end;

procedure TDataflowFractureForm.RebuildFractureScene;
begin
  FLastReport := FEval.EvaluateDataflowGraph;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnFractureCollectionInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.8, 2.3, 3.8),
      Vector3(-0.54, -0.26, -0.80).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnFractureCollectionInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Dataflow Fracture Graph');
  end;
end;

procedure TDataflowFractureForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | L1 Clusters: %d | L2 Shards: %d | Intact Links: %d/%d | Released: %d (%.0f kPa) | Explode: %.2fx',
    [TDataflowFractureEvaluator.PatternTitle(FLastReport.Pattern),
     FLastReport.Level1ClusterCount,
     FLastReport.Level2LeafShardCount,
     FLastReport.IntactConnectivityEdges,
     FLastReport.ConnectivityEdgeCount,
     FLastReport.BrokenShardCount,
     FLastReport.AppliedImpactStrainKPa,
     FLastReport.ExplodedViewFactor]);

  FMemoReport.Lines.Text :=
    TDataflowFractureEvaluator.BuildMarkdownReport(FLastReport);
  FPaintDag.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TDataflowFractureForm.PaintDataflowDagAndConnectivity(Sender: TObject);
const
  DagTitles: array[0..6] of String = (
    'MeshToCollection', 'VoronoiSites3D', 'FractureCutter',
    'AutoClusterL1', 'ProximityGraph', 'StrainThresholds', 'ConvexHullsOut'
  );
var
  C: TCanvas;
  W, H, I, NX, NY, YCursor, BarW: Integer;
  S: TGeometryCollectionBoneShard;
begin
  C := FPaintDag.Canvas;
  W := FPaintDag.Width;
  H := FPaintDag.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'UDataflow Non-Destructive Geometry Collection Graph (7 Nodes):');

  for I := 0 to 6 do
  begin
    NX := 18 + (I mod 3) * 156;
    NY := 36 + (I div 3) * 58;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 33, 42);
    C.Pen.Color := RGBToColor(246, 152, 58);
    C.Rectangle(NX, NY, NX + 144, NY + 44);
    C.Brush.Color := RGBToColor(246, 152, 58);
    C.FillRect(NX, NY, NX + 144, NY + 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(240, 244, 250);
    C.TextOut(NX + 8, NY + 14, Format('%d. %s', [I + 1, DagTitles[I]]));
  end;

  YCursor := 222;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, Format(
    'UGeometryCollection Bone Hierarchy (Intact %d/%d Links | %d Broken):',
    [FLastReport.IntactConnectivityEdges, FLastReport.ConnectivityEdgeCount,
     FLastReport.BrokenShardCount]));
  Inc(YCursor, 24);

  C.Font.Style := [];
  for I := 0 to Min(FEval.ShardCount - 1, 18) do
  begin
    if YCursor > H - 22 then Break;
    S := FEval.GetShard(I);
    C.Brush.Style := bsSolid;
    if S.BrokenFromCluster then
      C.Brush.Color := RGBToColor(244, 72, 68)
    else
      C.Brush.Color := RGBToColor(
        Round(S.ClusterColor.X * 240),
        Round(S.ClusterColor.Y * 240),
        Round(S.ClusterColor.Z * 240));
    C.FillRect(18, YCursor + 3, 32, YCursor + 15);

    BarW := Round(EnsureRange(S.StrainThresholdKPa / 520.0, 0.1, 1.0) * 110);
    C.Brush.Color := RGBToColor(44, 86, 128);
    C.FillRect(38, YCursor + 3, 38 + BarW, YCursor + 15);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(218, 226, 238);
    C.TextOut(156, YCursor, Format(
      'Bone_%02d -> Cluster_L1_%d | Thresh: %3.0f kPa | %s',
      [S.ShardId, S.ClusterParentId, S.StrainThresholdKPa,
       BoolToStr(S.BrokenFromCluster, 'SHATTERED', 'INTACT')]));
    Inc(YCursor, 21);
  end;
end;

procedure TDataflowFractureForm.BtnVoronoiClick(Sender: TObject);
begin
  FEval.Pattern := dfpUniformVoronoi;
  RebuildFractureScene;
  RefreshView;
end;

procedure TDataflowFractureForm.BtnRadialClick(Sender: TObject);
begin
  FEval.Pattern := dfpRadialImpactSpiderweb;
  RebuildFractureScene;
  RefreshView;
end;

procedure TDataflowFractureForm.BtnBrickClick(Sender: TObject);
begin
  FEval.Pattern := dfpMasonryBrickCoursed;
  RebuildFractureScene;
  RefreshView;
end;

procedure TDataflowFractureForm.BtnCycleExplodeClick(Sender: TObject);
begin
  if FEval.ExplodedViewFactor >= 0.85 then
    FEval.ExplodedViewFactor := 0.0
  else
    FEval.ExplodedViewFactor := FEval.ExplodedViewFactor + 0.30;
  RebuildFractureScene;
  RefreshView;
end;

procedure TDataflowFractureForm.BtnImpactSpikeClick(Sender: TObject);
begin
  if FEval.AppliedImpactStrainKPa > 700.0 then
    FEval.AppliedImpactStrainKPa := 180.0
  else
    FEval.AppliedImpactStrainKPa := 850.0;
  RebuildFractureScene;
  RefreshView;
end;

procedure TDataflowFractureForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

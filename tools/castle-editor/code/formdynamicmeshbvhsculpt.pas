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

{ Unreal Engine 5.5 `GeometryCore` `FDynamicMesh3` Spatial `AABBTree` &
  Real-Time Boolean Crater Sculpt Studio (@link(TDynamicMeshBvhSculptForm) —
  Phase 488, 208 UE Studios). }
unit FormDynamicMeshBvhSculpt;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolDynamicMeshBvhSculpt;

type
  TDynamicMeshBvhSculptModifiedCallback = procedure(const UndoComment: String) of object;

  TDynamicMeshBvhSculptForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TDynamicMeshBvhSculptModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSculptor: TDynamicMeshBvhSculptor;
    FLastReport: TDynamicMeshBvhSculptReport;

    FLblSummary: TLabel;
    FPaintBvh: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildSculptScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBvhBooleanStamps(Sender: TObject);

    procedure BtnIncrementalBvhClick(Sender: TObject);
    procedure BtnFullBvhRebuildClick(Sender: TObject);
    procedure BtnLegacyProcMeshClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TDynamicMeshBvhSculptModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TDynamicMeshBvhSculptForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TDynamicMeshBvhSculptModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSculptor := TDynamicMeshBvhSculptor.Create;

  Caption := 'UE 5.5 GeometryCore FDynamicMesh3 & AABBTree Boolean Sculpt Studio (Phase 488 — 208 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildSculptScene;
  RefreshView;
end;

destructor TDynamicMeshBvhSculptForm.Destroy;
begin
  FreeAndNil(FSculptor);
  inherited Destroy;
end;

procedure TDynamicMeshBvhSculptForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TDynamicMeshBvhSculptForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 210;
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

  AddBtn('Incremental AABBTree + FastWinding (0.62 ms)', @BtnIncrementalBvhClick);
  AddBtn('Full BVH Rebuild (4.15 ms)', @BtnFullBvhRebuildClick);
  AddBtn('Legacy ProceduralMesh Copy (19.4 ms!)', @BtnLegacyProcMeshClick);
  AddBtn('Copy DynamicMesh BVH Report', @BtnCopyReportClick);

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
    'UE 5.5 GeometryCore (FDynamicMesh3 + FDynamicMeshAABBTree3) — Sub-Millisecond Runtime Boolean Sculpt';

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
  FViewportHost.Width := 485;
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

  FPaintBvh := TPaintBox.Create(Self);
  FPaintBvh.Parent := PnlCenter;
  FPaintBvh.Align := alClient;
  FPaintBvh.OnPaint := @PaintBvhBooleanStamps;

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

procedure TDynamicMeshBvhSculptForm.RebuildSculptScene;
begin
  FLastReport := FSculptor.EvaluateDynamicSculpt;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSculptor.SpawnCrateredWallInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 0.65, 5.15),
      Vector3(-0.08, -0.14, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSculptor.SpawnCrateredWallInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Sculpt FDynamicMesh3 Boolean Crater');
  end;
end;

procedure TDynamicMeshBvhSculptForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Dirty: %d / %d Tris | Partial VBO: %.0f KB | Open Cracks: %d | Boolean Step: %.2f ms',
    [FLastReport.DirtyRegionTriangles,
     FLastReport.TotalMeshTriangles,
     FLastReport.GpuSectionPartialUploadKb,
     FLastReport.NonManifoldEdgesAfterBoolean,
     FLastReport.RuntimeBooleanStepMs]);

  FMemoReport.Lines.Text := TDynamicMeshBvhSculptor.BuildMarkdownReport(FLastReport, FSculptor);
  FPaintBvh.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TDynamicMeshBvhSculptForm.PaintBvhBooleanStamps(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  R: TDynamicMeshSculptRegion;
begin
  C := FPaintBvh.Canvas;
  W := FPaintBvh.Width;
  H := FPaintBvh.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FDynamicMeshAABBTree3 5 Localized Boolean Stamps:');

  for I := 0 to 4 do
  begin
    R := FSculptor.GetSculptRegion(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not R.WindingNumberSignClean then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Dirty Tris]', [R.StampLabel, R.TouchedTriangles]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Refit BVH Leaves: %d | FastWinding Watertight: %s',
      [R.RefitBvhLeaves, BoolToStr(R.WindingNumberSignClean, 'YES (0 Cracks)', 'NO (Open Seam!)')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Runtime Boolean Stamp Time: %.3f ms', [R.StampSolveMs]));

    BarW := Round(EnsureRange(1.0 - (R.StampSolveMs / 4.2), 0.14, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not R.WindingNumberSignClean then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TDynamicMeshBvhSculptForm.BtnIncrementalBvhClick(Sender: TObject);
begin
  FSculptor.Mode := dmsIncrementalAabbSubtreeBoolean;
  RebuildSculptScene;
  RefreshView;
end;

procedure TDynamicMeshBvhSculptForm.BtnFullBvhRebuildClick(Sender: TObject);
begin
  FSculptor.Mode := dmsFullMeshBvhRebuildBoolean;
  RebuildSculptScene;
  RefreshView;
end;

procedure TDynamicMeshBvhSculptForm.BtnLegacyProcMeshClick(Sender: TObject);
begin
  FSculptor.Mode := dmsLegacyProceduralMeshFullCopy;
  RebuildSculptScene;
  RefreshView;
end;

procedure TDynamicMeshBvhSculptForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

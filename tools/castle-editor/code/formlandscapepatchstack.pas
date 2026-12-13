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

{ Unreal Engine 5.5 `Landscape Patch` (`ULandscapePatchManager`) Non-Destructive
  Blueprint Height/Weight Superposition Stack Studio
  (@link(TLandscapePatchStackForm) — Phase 495, 215 UE Studios). }
unit FormLandscapePatchStack;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolLandscapePatchStack;

type
  TLandscapePatchStackModifiedCallback = procedure(const UndoComment: String) of object;

  TLandscapePatchStackForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TLandscapePatchStackModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEvaluator: TLandscapePatchStackEvaluator;
    FLastReport: TLandscapePatchStackReport;

    FLblSummary: TLabel;
    FPaintPatches: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPatchScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPatchStack(Sender: TObject);

    procedure BtnPriorityStackClick(Sender: TObject);
    procedure BtnCircleFlattenClick(Sender: TObject);
    procedure BtnDestructiveGapClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TLandscapePatchStackModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TLandscapePatchStackForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TLandscapePatchStackModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEvaluator := TLandscapePatchStackEvaluator.Create;

  Caption := 'UE 5.5 Landscape Patch (ULandscapePatchManager) Non-Destructive Stack Studio (Phase 495 — 215 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPatchScene;
  RefreshView;
end;

destructor TLandscapePatchStackForm.Destroy;
begin
  FreeAndNil(FEvaluator);
  inherited Destroy;
end;

procedure TLandscapePatchStackForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TLandscapePatchStackForm.BuildUi;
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

  AddBtn('Texture + Circle Patch Stack (0.0 cm Gap)', @BtnPriorityStackClick);
  AddBtn('Circle Height Pads Only (0.21 ms)', @BtnCircleFlattenClick);
  AddBtn('Destructive Sculpt (48.5 cm Gap!)', @BtnDestructiveGapClick);
  AddBtn('Copy Landscape Patch Report', @BtnCopyReportClick);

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
    'UE 5.5 Landscape Patch (ULandscapePatchManager) — Actor-Attached Non-Destructive Height & Weightmap Stack';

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

  FPaintPatches := TPaintBox.Create(Self);
  FPaintPatches.Parent := PnlCenter;
  FPaintPatches.Align := alClient;
  FPaintPatches.OnPaint := @PaintPatchStack;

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

procedure TLandscapePatchStackForm.RebuildPatchScene;
begin
  FLastReport := FEvaluator.EvaluatePatchStack;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEvaluator.SpawnPatchedTerrainSettlementInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(-3.25, 2.55, 3.85),
      Vector3(0.56, -0.44, -0.70).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEvaluator.SpawnPatchedTerrainSettlementInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Apply Landscape Patch Stack');
  end;
end;

procedure TLandscapePatchStackForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Patches: %d | Dirty Tiles: %d | GPU Composite: %.2f ms | Foundation Gap: %.1f cm | Mode: %s',
    [FLastReport.ActivePatchCount,
     FLastReport.DirtyHeightmapTiles,
     FLastReport.GpuBrushCompositeMs,
     FLastReport.FoundationGapErrorCm,
     BoolToStr(FLastReport.NonDestructiveReversible, 'NON-DESTRUCTIVE', 'FLOATING SEAM!')]);

  FMemoReport.Lines.Text := TLandscapePatchStackEvaluator.BuildMarkdownReport(FLastReport, FEvaluator);
  FPaintPatches.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TLandscapePatchStackForm.PaintPatchStack(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  P: TLandscapePatchEntryStats;
begin
  C := FPaintPatches.Canvas;
  W := FPaintPatches.Width;
  H := FPaintPatches.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'ULandscapePatchManager 5 Priority-Ordered Patches:');

  for I := 0 to 4 do
  begin
    P := FEvaluator.GetPatchEntry(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not P.ReversibleClean then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [Prio %d]', [P.PatchComponentName, P.PriorityOrder]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Cosine Falloff Margin: %.1f m  |  Quads: %d',
      [P.FalloffMarginMeters, P.TouchedQuadCount]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Blueprint Actor Move/Delete Reversible: %s',
      [BoolToStr(P.ReversibleClean, 'YES (Auto-Rebuilds Tile)', 'NO (Baked Destruction!)')]));

    BarW := Round(EnsureRange(P.PriorityOrder / 200.0, 0.25, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not P.ReversibleClean then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TLandscapePatchStackForm.BtnPriorityStackClick(Sender: TObject);
begin
  FEvaluator.Mode := lpsNonDestructivePriorityPatchStack;
  RebuildPatchScene;
  RefreshView;
end;

procedure TLandscapePatchStackForm.BtnCircleFlattenClick(Sender: TObject);
begin
  FEvaluator.Mode := lpsCirclePadFlattenOnlyMode;
  RebuildPatchScene;
  RefreshView;
end;

procedure TLandscapePatchStackForm.BtnDestructiveGapClick(Sender: TObject);
begin
  FEvaluator.Mode := lpsDestructiveBakedHeightSeamTear;
  RebuildPatchScene;
  RefreshView;
end;

procedure TLandscapePatchStackForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

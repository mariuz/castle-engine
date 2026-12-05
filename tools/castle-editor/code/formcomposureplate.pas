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

{ Unreal Engine 5.5 `Composure` Real-Time Media Plate, Despill Chromakey & CG
  Holdout Compositor Studio (@link(TComposurePlateForm) —
  `ACompositingElement` Parity, Phase 432). }
unit FormComposurePlate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolComposurePlate;

type
  TComposurePlateModifiedCallback = procedure(const UndoComment: String) of object;

  TComposurePlateForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TComposurePlateModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FComp: TComposurePlateCompositor;
    FLastReport: TComposureCompositeReport;

    FLblSummary: TLabel;
    FPaintComp: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildComposureScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCompositePreviewAndLayers(Sender: TObject);

    procedure BtnCycleViewPassClick(Sender: TObject);
    procedure BtnToggleBackingClick(Sender: TObject);
    procedure BtnToggleDespillClick(Sender: TObject);
    procedure BtnToggleLensStMapClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TComposurePlateModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TComposurePlateForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TComposurePlateModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FComp := TComposurePlateCompositor.Create;

  Caption := 'UE 5.5 Composure Real-Time Media Plate, Despill Chromakey & CG Holdout Studio (Phase 432)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildComposureScene;
  RefreshView;
end;

destructor TComposurePlateForm.Destroy;
begin
  FreeAndNil(FComp);
  inherited Destroy;
end;

procedure TComposurePlateForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TComposurePlateForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 175;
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

  AddBtn('Cycle Comp / Matte / Raw', @BtnCycleViewPassClick);
  AddBtn('Green / Blue Screen', @BtnToggleBackingClick);
  AddBtn('Toggle Spill Suppress', @BtnToggleDespillClick);
  AddBtn('Toggle Lens STMap', @BtnToggleLensStMapClick);
  AddBtn('Copy Comp Report', @BtnCopyReportClick);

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
    'UE 5.5 Composure VFX Studio (ACompositingElement) — SDI MediaPlate ChromaKeyer, Luma Despill, Lens STMap + CG Holdout';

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

  FPaintComp := TPaintBox.Create(Self);
  FPaintComp.Parent := PnlCenter;
  FPaintComp.Align := alClient;
  FPaintComp.OnPaint := @PaintCompositePreviewAndLayers;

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

procedure TComposurePlateForm.RebuildComposureScene;
begin
  FLastReport := FComp.EvaluateComposureShot;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FComp.SpawnComposureStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.55, 4.45),
      Vector3(0.0, -0.34, -0.94).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FComp.SpawnComposureStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Composite Composure Media Plate');
  end;
end;

procedure TComposurePlateForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Matte: %.1f%% | Residual Spill: %.2f%% | Lens Err: %.2f px | GPU: %.2f ms',
    [TComposurePlateCompositor.BackingTitle(FLastReport.KeyBacking),
     FLastReport.ForegroundMatteCoveragePct,
     FLastReport.ResidualChromaSpillPct,
     FLastReport.MaxLensRegistrationErrPx,
     FLastReport.TotalCompGpuMs]);

  FMemoReport.Lines.Text :=
    TComposurePlateCompositor.BuildMarkdownReport(FLastReport, FComp);
  FPaintComp.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TComposurePlateForm.PaintCompositePreviewAndLayers(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, TileW, TileH, LeftX, TopY, I, YCursor: Integer;
  Pix: TVector3;
  Ly: TComposureLayerCard;
begin
  C := FPaintComp.Canvas;
  W := FPaintComp.Width;
  H := FPaintComp.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  LeftX := 22;
  TopY := 38;
  TileW := 28;
  TileH := 25;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(LeftX, 10, TComposurePlateCompositor.ViewPassTitle(FLastReport.ViewPass));

  for GY := 0 to 9 do
    for GX := 0 to 15 do
    begin
      Pix := FComp.SamplePreviewTileRgb(GX, GY);
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(
        EnsureRange(Round(Pix.X * 255), 0, 255),
        EnsureRange(Round(Pix.Y * 255), 0, 255),
        EnsureRange(Round(Pix.Z * 255), 0, 255));
      C.FillRect(LeftX + GX * TileW, TopY + GY * TileH,
                 LeftX + (GX + 1) * TileW - 1, TopY + (GY + 1) * TileH - 1);
    end;

  YCursor := TopY + 10 * TileH + 22;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(LeftX, YCursor, 'ACompositingElement Shot Tree (4 Real-Time GPU Passes):');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    if YCursor > H - 46 then Break;
    Ly := FComp.GetLayerCard(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 44);
    C.Pen.Color := RGBToColor(68, 158, 242);
    C.Rectangle(LeftX, YCursor, W - 22, YCursor + 48);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 250);
    C.TextOut(LeftX + 10, YCursor + 6, Format('[L%d] %s (%s)',
      [Ly.LayerIndex, Ly.ElementName, Ly.ElementClass]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(108, 224, 166);
    C.TextOut(LeftX + 10, YCursor + 25, Format('%s | Pass Budget: %.2f ms',
      [Ly.BlendOp, Ly.GpuPassMs]));
    Inc(YCursor, 56);
  end;
end;

procedure TComposurePlateForm.BtnCycleViewPassClick(Sender: TObject);
begin
  case FComp.ViewPass of
    cvpmFinalCgOverPlateComp: FComp.ViewPass := cvpmExtractedAlphaMatte;
    cvpmExtractedAlphaMatte:  FComp.ViewPass := cvpmRawUnkeyedMediaPlate;
    cvpmRawUnkeyedMediaPlate: FComp.ViewPass := cvpmFinalCgOverPlateComp;
  end;
  RebuildComposureScene;
  RefreshView;
end;

procedure TComposurePlateForm.BtnToggleBackingClick(Sender: TObject);
begin
  if FComp.KeyBacking = ckbkEmeraldGreenScreen then
    FComp.KeyBacking := ckbkCobaltBlueScreen
  else
    FComp.KeyBacking := ckbkEmeraldGreenScreen;
  RebuildComposureScene;
  RefreshView;
end;

procedure TComposurePlateForm.BtnToggleDespillClick(Sender: TObject);
begin
  FComp.DespillEnabled := not FComp.DespillEnabled;
  RebuildComposureScene;
  RefreshView;
end;

procedure TComposurePlateForm.BtnToggleLensStMapClick(Sender: TObject);
begin
  FComp.LensDistortionEnabled := not FComp.LensDistortionEnabled;
  RebuildComposureScene;
  RefreshView;
end;

procedure TComposurePlateForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

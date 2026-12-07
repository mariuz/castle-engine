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

{ Unreal Engine 5.5 `Temporal Super Resolution` (`TSR` / `r.TSR.*`)
  `1080p -> 4K` History Resurrection & Anti-Ghosting Upscaler Studio
  (@link(TTemporalSuperResForm) — Phase 481, 201 UE Studios). }
unit FormTemporalSuperRes;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolTemporalSuperRes;

type
  TTemporalSuperResModifiedCallback = procedure(const UndoComment: String) of object;

  TTemporalSuperResForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TTemporalSuperResModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FUpscaler: TTemporalSuperResUpscaler;
    FLastReport: TTemporalSuperResReport;

    FLblSummary: TLabel;
    FPaintTsr: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildTsrScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintHaltonJitterAndTsrPasses(Sender: TObject);

    procedure BtnTsr50PerfClick(Sender: TObject);
    procedure BtnTsr67QualClick(Sender: TObject);
    procedure BtnLegacyTaauClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TTemporalSuperResModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TTemporalSuperResForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TTemporalSuperResModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FUpscaler := TTemporalSuperResUpscaler.Create;

  Caption := 'UE 5.5 Temporal Super Resolution (TSR 1080p -> 4K) Studio (Phase 481 — 201 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildTsrScene;
  RefreshView;
end;

destructor TTemporalSuperResForm.Destroy;
begin
  FreeAndNil(FUpscaler);
  inherited Destroy;
end;

procedure TTemporalSuperResForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TTemporalSuperResForm.BuildUi;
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

  AddBtn('TSR 50% (1080p->4K, 41.8 dB)', @BtnTsr50PerfClick);
  AddBtn('TSR 67% Quality (1440p->4K, 44.6 dB)', @BtnTsr67QualClick);
  AddBtn('Legacy Gen4 TAAU (14.8 px Ghost!)', @BtnLegacyTaauClick);
  AddBtn('Copy TSR Upscaler Report', @BtnCopyReportClick);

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
    'UE 5.5 Temporal Super Resolution (r.TSR.*) — 200% 4K History Resurrection & Disocclusion Anti-Ghosting';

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

  FPaintTsr := TPaintBox.Create(Self);
  FPaintTsr.Parent := PnlCenter;
  FPaintTsr.Align := alClient;
  FPaintTsr.OnPaint := @PaintHaltonJitterAndTsrPasses;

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

procedure TTemporalSuperResForm.RebuildTsrScene;
begin
  FLastReport := FUpscaler.EvaluateTsrUpscale;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FUpscaler.SpawnTsrTestBenchInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.65, 0.85, 4.95),
      Vector3(-0.12, -0.18, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FUpscaler.SpawnTsrTestBenchInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate TSR 1080p->4K Upscaler');
  end;
end;

procedure TTemporalSuperResForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s -> 4K | PSNR: %.1f dB | Ghost Trail: %.2f px | Thin Detail: %.1f%% | GPU: %.2f ms',
    [FLastReport.InputResolution,
     FLastReport.PsnrVsNative4kDb,
     FLastReport.DisocclusionGhostTrailPx,
     FLastReport.ThinWireframeRetentionPct,
     FLastReport.TotalTsrGpuCostMs]);

  FMemoReport.Lines.Text := TTemporalSuperResUpscaler.BuildMarkdownReport(FLastReport, FUpscaler);
  FPaintTsr.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TTemporalSuperResForm.PaintHaltonJitterAndTsrPasses(Sender: TObject);
const
  HaltonX: array[0..7] of Single = (0.50, 0.25, 0.75, 0.125, 0.625, 0.375, 0.875, 0.0625);
  HaltonY: array[0..7] of Single = (0.33, 0.67, 0.11, 0.44, 0.78, 0.22, 0.56, 0.89);
var
  C: TCanvas;
  W, H, J, JX, JY, RowTop, BarW, I: Integer;
  S: TTsrPassTimingStage;
begin
  C := FPaintTsr.Canvas;
  W := FPaintTsr.Width;
  H := FPaintTsr.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, 'Halton(2,3) 8-Phase Subpixel Jitter -> 4K Grid:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 34);
  C.Pen.Color := RGBToColor(56, 70, 86);
  C.Rectangle(16, 38, W - 16, 148);

  for J := 0 to 7 do
  begin
    JX := 36 + Round(HaltonX[J] * (W - 92));
    JY := 50 + Round(HaltonY[J] * 84);
    C.Brush.Color := RGBToColor(86, 214, 248);
    C.Pen.Color := RGBToColor(20, 24, 28);
    C.Ellipse(JX - 5, JY - 5, JX + 5, JY + 5);
  end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 164, 'ITemporalUpscaler 5-Pass Compute Pipeline:');

  for I := 0 to 4 do
  begin
    S := FUpscaler.GetPassStage(I);
    RowTop := 192 + I * 90;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if S.ResurrectedThinDetailPct < 10.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 192, 142);
    C.Rectangle(16, RowTop, W - 16, RowTop + 78);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(24, RowTop + 8, Format('%s  [%s]', [S.PassName, S.DispatchGrid]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(24, RowTop + 28, Format('Ghost Reject: %.1f%% | Resurrection: %.1f%% | GPU: %.2f ms',
      [S.RejectedDisocclusionPct, S.ResurrectedThinDetailPct, S.PassGpuTimeMs]));

    BarW := Round(EnsureRange(S.RejectedDisocclusionPct / 100.0, 0.14, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    if S.ResurrectedThinDetailPct < 10.0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 54, 24 + BarW, RowTop + 66);
    C.Pen.Style := psSolid;
  end;
end;

procedure TTemporalSuperResForm.BtnTsr50PerfClick(Sender: TObject);
begin
  FUpscaler.Preset := tqpNative4kFrom1080pPerformance;
  RebuildTsrScene;
  RefreshView;
end;

procedure TTemporalSuperResForm.BtnTsr67QualClick(Sender: TObject);
begin
  FUpscaler.Preset := tqpCinematic4kFrom1440pQuality;
  RebuildTsrScene;
  RefreshView;
end;

procedure TTemporalSuperResForm.BtnLegacyTaauClick(Sender: TObject);
begin
  FUpscaler.Preset := tqpLegacyTaaUpscalesGhosting;
  RebuildTsrScene;
  RefreshView;
end;

procedure TTemporalSuperResForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

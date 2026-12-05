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

{ Unreal Engine 5.5 Session Frontend Functional Tests, Latent Specs &
  Ground-Truth Image Diff Studio (@link(TFunctionalTestFrontendForm) —
  `AFunctionalTest` Parity — Horizon 15 Finale, Phase 420). }
unit FormFunctionalTestFrontend;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolFunctionalTestFrontend;

type
  TFunctionalTestFrontendModifiedCallback = procedure(const UndoComment: String) of object;

  TFunctionalTestFrontendForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TFunctionalTestFrontendModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FRunner: TFunctionalTestFrontendRunner;
    FLastReport: TFunctionalTestSuiteReport;

    FLblSummary: TLabel;
    FPaintFrontend: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildTestSuite;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSpecsAndGroundTruthHeatmap(Sender: TObject);

    procedure BtnRunCleanSuiteClick(Sender: TObject);
    procedure BtnInjectRegressionClick(Sender: TObject);
    procedure BtnStrictToleranceClick(Sender: TObject);
    procedure BtnRelaxedToleranceClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TFunctionalTestFrontendModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TFunctionalTestFrontendForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TFunctionalTestFrontendModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FRunner := TFunctionalTestFrontendRunner.Create;

  Caption := 'UE 5.5 Session Frontend Functional Tests & Ground-Truth Image Diff Studio (Phase 420 — Horizon 15 Finale)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildTestSuite;
  RefreshView;
end;

destructor TFunctionalTestFrontendForm.Destroy;
begin
  FreeAndNil(FRunner);
  inherited Destroy;
end;

procedure TFunctionalTestFrontendForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TFunctionalTestFrontendForm.BuildUi;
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

  AddBtn('Run All Specs (Clean)', @BtnRunCleanSuiteClick);
  AddBtn('Simulate Shader Regression', @BtnInjectRegressionClick);
  AddBtn('Strict Tol (0.015)', @BtnStrictToleranceClick);
  AddBtn('Default Tol (0.025)', @BtnRelaxedToleranceClick);
  AddBtn('Copy Frontend Report', @BtnCopyReportClick);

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
    'UE 5.5 Session Frontend Functional Tests (AFunctionalTest) — Latent BDD Runner + Ground-Truth RMSE / PSNR / SSIM Image Diff';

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

  FPaintFrontend := TPaintBox.Create(Self);
  FPaintFrontend.Parent := PnlCenter;
  FPaintFrontend.Align := alClient;
  FPaintFrontend.OnPaint := @PaintSpecsAndGroundTruthHeatmap;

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

procedure TFunctionalTestFrontendForm.RebuildTestSuite;
begin
  FLastReport := FRunner.RunFunctionalTestSuite;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FRunner.SpawnFunctionalTestArenaInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.8, 3.6, 4.4),
      Vector3(-0.55, -0.46, -0.69).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FRunner.SpawnFunctionalTestArenaInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Run Functional Test Suite');
  end;
end;

procedure TFunctionalTestFrontendForm.RefreshView;
begin
  if FLastReport.SuiteAllGreen then
    FLblSummary.Font.Color := RGBToColor(96, 228, 152)
  else
    FLblSummary.Font.Color := RGBToColor(252, 108, 108);

  FLblSummary.Caption := Format(
    'Specs: %d/%d Passed (%.1fms) | Ground-Truth RMSE: %.4f | PSNR: %.1f dB | SSIM: %.4f | Failed Pixels: %.1f%%',
    [FLastReport.PassedSpecCount, FLastReport.TotalSpecCount,
     FLastReport.TotalExecutionMs, FLastReport.ImageRmse01,
     FLastReport.ImagePsnrDb, FLastReport.ImageSsim01,
     FLastReport.FailedPixelRatioPercent]);

  FMemoReport.Lines.Text :=
    TFunctionalTestFrontendRunner.BuildMarkdownReport(FLastReport, FRunner);
  FPaintFrontend.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TFunctionalTestFrontendForm.PaintSpecsAndGroundTruthHeatmap(Sender: TObject);
var
  C: TCanvas;
  W, H, I, YCursor, GX, GY, CellW, CellH, LeftCand, LeftDiff: Integer;
  S: TFuncTestSpecResult;
  ColV: TVector3;
  DiffV: Single;
begin
  C := FPaintFrontend.Canvas;
  W := FPaintFrontend.Width;
  H := FPaintFrontend.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'Session Frontend Automation Tree (AFunctionalTest Latent Specs):');

  YCursor := 36;
  for I := 0 to 7 do
  begin
    S := FRunner.GetSpecResult(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 38);
    C.Pen.Color := RGBToColor(54, 62, 76);
    C.Rectangle(18, YCursor, W - 18, YCursor + 34);

    if S.Verdict = ftvFailedRegression then
      C.Brush.Color := RGBToColor(238, 64, 72)
    else
      C.Brush.Color := RGBToColor(54, 214, 126);
    C.FillRect(22, YCursor + 6, 36, YCursor + 28);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(236, 240, 248);
    C.TextOut(44, YCursor + 3, S.SpecPath);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(178, 196, 220);
    C.TextOut(44, YCursor + 18, Format('%s  |  %s',
      [TFunctionalTestFrontendRunner.VerdictTitle(S.Verdict), S.AssertionDetail]));
    Inc(YCursor, 39);
  end;

  { Side-by-Side Candidate Render vs. Pixel-Tolerance Diff Heatmap }
  Inc(YCursor, 12);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(248, 204, 82);
  C.TextOut(18, YCursor, 'Candidate Render Buffer           vs.    Per-Pixel Tolerance Diff Heatmap:');
  Inc(YCursor, 24);

  CellW := 6;
  CellH := 7;
  LeftCand := 18;
  LeftDiff := 256;
  for GY := 0 to GtGridH - 1 do
    for GX := 0 to GtGridW - 1 do
    begin
      if YCursor + (GY + 1) * CellH > H - 10 then Continue;
      ColV := FRunner.GetCandidateColor(GX, GY);
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(
        EnsureRange(Round(ColV.X * 255), 0, 255),
        EnsureRange(Round(ColV.Y * 255), 0, 255),
        EnsureRange(Round(ColV.Z * 255), 0, 255));
      C.FillRect(LeftCand + GX * CellW, YCursor + GY * CellH,
                 LeftCand + (GX + 1) * CellW, YCursor + (GY + 1) * CellH);

      DiffV := FRunner.GetDiffSample(GX, GY);
      if DiffV > FLastReport.PixelTolerance01 then
        C.Brush.Color := RGBToColor(250, 56, 64)
      else
        C.Brush.Color := RGBToColor(24, 68, 44);
      C.FillRect(LeftDiff + GX * CellW, YCursor + GY * CellH,
                 LeftDiff + (GX + 1) * CellW, YCursor + (GY + 1) * CellH);
    end;
end;

procedure TFunctionalTestFrontendForm.BtnRunCleanSuiteClick(Sender: TObject);
begin
  FRunner.InjectShaderRegression := False;
  RebuildTestSuite;
  RefreshView;
end;

procedure TFunctionalTestFrontendForm.BtnInjectRegressionClick(Sender: TObject);
begin
  FRunner.InjectShaderRegression := True;
  RebuildTestSuite;
  RefreshView;
end;

procedure TFunctionalTestFrontendForm.BtnStrictToleranceClick(Sender: TObject);
begin
  FRunner.PixelTolerance01 := 0.015;
  RebuildTestSuite;
  RefreshView;
end;

procedure TFunctionalTestFrontendForm.BtnRelaxedToleranceClick(Sender: TObject);
begin
  FRunner.PixelTolerance01 := 0.025;
  RebuildTestSuite;
  RefreshView;
end;

procedure TFunctionalTestFrontendForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

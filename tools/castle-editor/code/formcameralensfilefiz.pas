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

{ Unreal Engine 5.5 `Camera Calibration` & `ULensFile` Checkerboard Intrinsics,
  `FIZ` Encoder LUT & Nodal Offset Studio (@link(TCameraLensFileFizForm) —
  Phase 478, 198 UE Studios). }
unit FormCameraLensFileFiz;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolCameraLensFileFiz;

type
  TCameraLensFileFizModifiedCallback = procedure(const UndoComment: String) of object;

  TCameraLensFileFizForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TCameraLensFileFizModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FCalib: TCameraLensFileFizCalibrator;
    FLastReport: TCameraLensFileFizReport;

    FLblSummary: TLabel;
    FPaintLens: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildLensScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBrownConradyGridAndFizTable(Sender: TObject);

    procedure BtnAnamorphicFizClick(Sender: TObject);
    procedure BtnSphericalPrimeClick(Sender: TObject);
    procedure BtnUncalibratedPinholeClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TCameraLensFileFizModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TCameraLensFileFizForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TCameraLensFileFizModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FCalib := TCameraLensFileFizCalibrator.Create;

  Caption := 'UE 5.5 Camera Calibration & ULensFile FIZ / Nodal Offset Studio (Phase 478)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildLensScene;
  RefreshView;
end;

destructor TCameraLensFileFizForm.Destroy;
begin
  FreeAndNil(FCalib);
  inherited Destroy;
end;

procedure TCameraLensFileFizForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TCameraLensFileFizForm.BuildUi;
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

  AddBtn('2x Anamorphic 35-105mm FIZ (0.21 px)', @BtnAnamorphicFizClick);
  AddBtn('24mm T1.4 Wide Prime (0.16 px)', @BtnSphericalPrimeClick);
  AddBtn('Uncalibrated Pinhole (19.8 px Swim!)', @BtnUncalibratedPinholeClick);
  AddBtn('Copy ULensFile FIZ Report', @BtnCopyReportClick);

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
    'UE 5.5 Camera Calibration & ULensFile — Brown-Conrady STMap, 2D (Focus x Zoom) FIZ & NodalPointOffset';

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

  FPaintLens := TPaintBox.Create(Self);
  FPaintLens.Parent := PnlCenter;
  FPaintLens.Align := alClient;
  FPaintLens.OnPaint := @PaintBrownConradyGridAndFizTable;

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

procedure TCameraLensFileFizForm.RebuildLensScene;
begin
  FLastReport := FCalib.CalibrateLensFile;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FCalib.SpawnCalibrationStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.85, 1.45, 4.35),
      Vector3(-0.54, -0.24, -0.81).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FCalib.SpawnCalibrationStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Calibrate ULensFile FIZ & Nodal Offset');
  end;
end;

procedure TCameraLensFileFizForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Captures: %d | Squeeze: %.1fx | RMSE: %.2f px | Edge Parallax: %.2f px | STMap GPU: %.2f ms',
    [FLastReport.CheckerboardCapturesSolved,
     FLastReport.AnamorphicSqueezeFactor,
     FLastReport.MeanReprojectionRmsePx,
     FLastReport.CgPlateEdgeParallaxPx,
     FLastReport.StMapGpuUndistortMs]);

  FMemoReport.Lines.Text := TCameraLensFileFizCalibrator.BuildMarkdownReport(FLastReport, FCalib);
  FPaintLens.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TCameraLensFileFizForm.PaintBrownConradyGridAndFizTable(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, X0, Y0, X1, Y1, RowTop, BarW, I: Integer;
  NX, NY, R2, Warp: Single;
  S: TLensFizSamplePoint;
begin
  C := FPaintLens.Canvas;
  W := FPaintLens.Width;
  H := FPaintLens.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, '256x256 RG32F STMap Barrel -> Pincushion Warp Field:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 34);
  C.Pen.Color := RGBToColor(52, 66, 82);
  C.Rectangle(16, 38, W - 16, 186);

  C.Pen.Color := RGBToColor(86, 204, 242);
  for GY := 0 to 5 do
    for GX := 0 to 9 do
    begin
      NX := (GX / 9.0) * 2.0 - 1.0;
      NY := (GY / 5.0) * 2.0 - 1.0;
      R2 := NX * NX + NY * NY;
      Warp := 1.0 - 0.14 * R2;
      X0 := (W div 2) + Round(NX * Warp * ((W - 64) * 0.48));
      Y0 := 112 + Round(NY * Warp * 64);
      if GX < 9 then
      begin
        NX := ((GX + 1) / 9.0) * 2.0 - 1.0;
        Warp := 1.0 - 0.14 * (NX * NX + NY * NY);
        X1 := (W div 2) + Round(NX * Warp * ((W - 64) * 0.48));
        Y1 := 112 + Round(NY * Warp * 64);
        C.Line(X0, Y0, X1, Y1);
      end;
    end;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(16, 200, '2D (Focus x Zoom) FIZ & FNodalPointOffset LUT (5 Stops):');

  for I := 0 to 4 do
  begin
    S := FCalib.GetFizSample(I);
    RowTop := 228 + I * 82;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if S.ReprojectionRmsePx > 2.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 186, 142);
    C.Rectangle(16, RowTop, W - 16, RowTop + 70);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(24, RowTop + 8, Format('Zoom %.0f mm @ Focus %.1f m  [RMSE %.2f px]',
      [S.ZoomFocalMm, S.FocusDistanceM, S.ReprojectionRmsePx]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(24, RowTop + 28, Format('Brown-Conrady k1=%.3f, k2=%.3f | Nodal Entrance +%.1f cm',
      [S.RadialK1, S.RadialK2, S.NodalEntranceZOffsetCm]));

    BarW := Round(EnsureRange(S.NodalEntranceZOffsetCm / 12.5, 0.10, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    if S.ReprojectionRmsePx > 2.0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(92, 214, 168);
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 50, 24 + BarW, RowTop + 59);
    C.Pen.Style := psSolid;
  end;
end;

procedure TCameraLensFileFizForm.BtnAnamorphicFizClick(Sender: TObject);
begin
  FCalib.Profile := clcAnamorphic35To105FizLut;
  RebuildLensScene;
  RefreshView;
end;

procedure TCameraLensFileFizForm.BtnSphericalPrimeClick(Sender: TObject);
begin
  FCalib.Profile := clcSphericalPrime24MmWide;
  RebuildLensScene;
  RefreshView;
end;

procedure TCameraLensFileFizForm.BtnUncalibratedPinholeClick(Sender: TObject);
begin
  FCalib.Profile := clcUncalibratedPinholeParallax;
  RebuildLensScene;
  RefreshView;
end;

procedure TCameraLensFileFizForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

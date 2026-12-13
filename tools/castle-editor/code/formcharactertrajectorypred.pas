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

{ Unreal Engine 5.5 `Motion Trajectory` (`UCharacterTrajectoryComponent`)
  `2.0s` Past/Future Spring-Damper Velocity & Facing Predictor Studio
  (@link(TCharacterTrajectoryPredForm) — Phase 493, 213 UE Studios). }
unit FormCharacterTrajectoryPred;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolCharacterTrajectoryPred;

type
  TCharacterTrajectoryPredModifiedCallback = procedure(const UndoComment: String) of object;

  TCharacterTrajectoryPredForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TCharacterTrajectoryPredModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPredictor: TCharacterTrajectoryPredictor;
    FLastReport: TCharacterTrajectoryReport;

    FLblSummary: TLabel;
    FPaintTraj: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildTrajectoryScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintTrajectorySamples(Sender: TObject);

    procedure BtnSpringDamperClick(Sender: TObject);
    procedure BtnStrafeFacingClick(Sender: TObject);
    procedure BtnLinearOvershootClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TCharacterTrajectoryPredModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TCharacterTrajectoryPredForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TCharacterTrajectoryPredModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPredictor := TCharacterTrajectoryPredictor.Create;

  Caption := 'UE 5.5 Motion Trajectory (UCharacterTrajectoryComponent) Past/Future Predictor Studio (Phase 493 — 213 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildTrajectoryScene;
  RefreshView;
end;

destructor TCharacterTrajectoryPredForm.Destroy;
begin
  FreeAndNil(FPredictor);
  inherited Destroy;
end;

procedure TCharacterTrajectoryPredForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TCharacterTrajectoryPredForm.BuildUi;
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

  AddBtn('Spring-Damper Arc (1.4 cm Error)', @BtnSpringDamperClick);
  AddBtn('Strafe-Lock Facing (1.9 cm Error)', @BtnStrafeFacingClick);
  AddBtn('Linear Extrapolation (68.4 cm Overshoot!)', @BtnLinearOvershootClick);
  AddBtn('Copy Trajectory Report', @BtnCopyReportClick);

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
    'UE 5.5 Motion Trajectory (UCharacterTrajectoryComponent) — -1.0s Past History & +1.2s Spring-Damper Predictor';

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

  FPaintTraj := TPaintBox.Create(Self);
  FPaintTraj.Parent := PnlCenter;
  FPaintTraj.Align := alClient;
  FPaintTraj.OnPaint := @PaintTrajectorySamples;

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

procedure TCharacterTrajectoryPredForm.RebuildTrajectoryScene;
begin
  FLastReport := FPredictor.EvaluateTrajectory;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPredictor.SpawnTrajectoryRibbonInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.75, 4.35),
      Vector3(0.0, -0.54, -0.84).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FPredictor.SpawnTrajectoryRibbonInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Predict Character Motion Trajectory');
  end;
end;

procedure TCharacterTrajectoryPredForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Samples: %d (-%.1fs..+%.1fs) | Apex Turn Overshoot: %.2f cm | Integrator: %s',
    [FLastReport.TotalTrajectorySamples,
     FLastReport.PastWindowSec,
     FLastReport.FutureWindowSec,
     FLastReport.ApexTurnOvershootCm,
     BoolToStr(FLastReport.TrajectoryArcSmooth, 'CRITICALLY DAMPED C2', 'WALL OVERSHOOT!')]);

  FMemoReport.Lines.Text := TCharacterTrajectoryPredictor.BuildMarkdownReport(FLastReport, FPredictor);
  FPaintTraj.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TCharacterTrajectoryPredForm.PaintTrajectorySamples(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TTrajectoryHorizonSample;
  SignPrefix: String;
begin
  C := FPaintTraj.Canvas;
  W := FPaintTraj.Width;
  H := FPaintTraj.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FPoseSearchQueryTrajectory 5 Past/Future Samples:');

  for I := 0 to 4 do
  begin
    S := FPredictor.GetHorizonSample(I);
    if S.TimeOffsetSec >= 0 then SignPrefix := '+' else SignPrefix := '';
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not FLastReport.TrajectoryArcSmooth then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%s%.2f s]', [S.HorizonLabel, SignPrefix, S.TimeOffsetSec]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Velocity: %.0f cm/s  |  Facing Yaw: %.1f deg',
      [S.PredictedSpeedCms, S.FacingYawDeg]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Plant / Apex Prediction Error: %.2f cm', [S.PredictionErrorCm]));

    BarW := Round(EnsureRange(1.0 - (S.PredictionErrorCm / 72.0), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not FLastReport.TrajectoryArcSmooth then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TCharacterTrajectoryPredForm.BtnSpringDamperClick(Sender: TObject);
begin
  FPredictor.Mode := ctpSpringDamperBankingArc;
  RebuildTrajectoryScene;
  RefreshView;
end;

procedure TCharacterTrajectoryPredForm.BtnStrafeFacingClick(Sender: TObject);
begin
  FPredictor.Mode := ctpStrafeLockTargetFacing;
  RebuildTrajectoryScene;
  RefreshView;
end;

procedure TCharacterTrajectoryPredForm.BtnLinearOvershootClick(Sender: TObject);
begin
  FPredictor.Mode := ctpLinearExtrapolationOvershoot;
  RebuildTrajectoryScene;
  RefreshView;
end;

procedure TCharacterTrajectoryPredForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

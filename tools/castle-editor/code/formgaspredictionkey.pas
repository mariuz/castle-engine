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

{ Unreal Engine 5.5 `Gameplay Ability System` (`GAS`) `FPredictionKey`
  Speculative Activation & Montage Rollback Studio
  (@link(TGasPredictionKeyForm) — Phase 484, 204 UE Studios). }
unit FormGasPredictionKey;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGasPredictionKey;

type
  TGasPredictionKeyModifiedCallback = procedure(const UndoComment: String) of object;

  TGasPredictionKeyForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGasPredictionKeyModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TGasPredictionKeyEvaluator;
    FLastReport: TGasPredictionKeyReport;

    FLblSummary: TLabel;
    FPaintKeys: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGasPredScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPredictionWindowSteps(Sender: TObject);

    procedure BtnConfirmedZeroLagClick(Sender: TObject);
    procedure BtnRejectedRollbackClick(Sender: TObject);
    procedure BtnUnpredictedWaitClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGasPredictionKeyModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TGasPredictionKeyForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGasPredictionKeyModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TGasPredictionKeyEvaluator.Create;

  Caption := 'UE 5.5 GAS FPredictionKey Speculative Activation & Rollback Studio (Phase 484 — 204 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGasPredScene;
  RefreshView;
end;

destructor TGasPredictionKeyForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TGasPredictionKeyForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGasPredictionKeyForm.BuildUi;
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

  AddBtn('Confirmed @ 110ms RTT (0.0 ms Lag)', @BtnConfirmedZeroLagClick);
  AddBtn('Server Reject -> Atomic Rollback', @BtnRejectedRollbackClick);
  AddBtn('No Prediction (110.0 ms Input Lag!)', @BtnUnpredictedWaitClick);
  AddBtn('Copy GAS Prediction Report', @BtnCopyReportClick);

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
    'UE 5.5 Gameplay Ability System (FPredictionKey) — FScopedPredictionWindow & Montage/Attribute Rollback';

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

  FPaintKeys := TPaintBox.Create(Self);
  FPaintKeys.Parent := PnlCenter;
  FPaintKeys.Align := alClient;
  FPaintKeys.OnPaint := @PaintPredictionWindowSteps;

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

procedure TGasPredictionKeyForm.RebuildGasPredScene;
begin
  FLastReport := FEval.EvaluatePredictionWindow;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnPredictionTimelineInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 2.25, 5.15),
      Vector3(-0.08, -0.38, -0.92).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnPredictionTimelineInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate GAS FPredictionKey Window');
  end;
end;

procedure TGasPredictionKeyForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'RTT: %.0f ms | Input Lag: %.1f ms | Keys: %d | Rollbacks: %d | Reconciled Mana: %.0f',
    [FLastReport.NetworkRttMs,
     FLastReport.PerceivedInputLagMs,
     FLastReport.ActivePredictionKeys,
     FLastReport.RolledBackMontages,
     FLastReport.FinalReconciledMana]);

  FMemoReport.Lines.Text := TGasPredictionKeyEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintKeys.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGasPredictionKeyForm.PaintPredictionWindowSteps(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TGasPredictionChainStep;
begin
  C := FPaintKeys.Canvas;
  W := FPaintKeys.Width;
  H := FPaintKeys.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FScopedPredictionWindow 5-Key Dependency Chain:');

  for I := 0 to 4 do
  begin
    S := FEval.GetChainStep(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if FLastReport.PerceivedInputLagMs > 50.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else if FLastReport.RolledBackMontages > 0 then
      C.Pen.Color := RGBToColor(242, 178, 68)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, S.WindowStepLabel);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Client Predicted Mana: %.0f -> Authoritative: %.0f',
      [S.ClientPredictedMana, S.AuthoritativeMana]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, 'Reconciliation Status: ' + S.ReconcileState);

    BarW := Round((S.AuthoritativeMana / 100.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if FLastReport.RolledBackMontages > 0 then
      C.Brush.Color := RGBToColor(242, 178, 68)
    else
      C.Brush.Color := RGBToColor(78, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TGasPredictionKeyForm.BtnConfirmedZeroLagClick(Sender: TObject);
begin
  FEval.Scenario := gpsServerConfirmedZeroLag;
  RebuildGasPredScene;
  RefreshView;
end;

procedure TGasPredictionKeyForm.BtnRejectedRollbackClick(Sender: TObject);
begin
  FEval.Scenario := gpsServerRejectedCleanRollback;
  RebuildGasPredScene;
  RefreshView;
end;

procedure TGasPredictionKeyForm.BtnUnpredictedWaitClick(Sender: TObject);
begin
  FEval.Scenario := gpsUnpredictedServerWaitLag;
  RebuildGasPredScene;
  RefreshView;
end;

procedure TGasPredictionKeyForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

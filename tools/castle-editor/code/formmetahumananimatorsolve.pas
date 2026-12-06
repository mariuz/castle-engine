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

{ Unreal Engine 5.5 `MetaHuman Animator` (`UMetaHumanPerformance`),
  Conformal `UMetaHumanIdentity` & Audio `Speech2Face` Solver Studio
  (@link(TMetaHumanAnimatorSolveForm) — Phase 462, 182 UE Studios). }
unit FormMetaHumanAnimatorSolve;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMetaHumanAnimatorSolve;

type
  TMetaHumanAnimatorSolveModifiedCallback = procedure(const UndoComment: String) of object;

  TMetaHumanAnimatorSolveForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMetaHumanAnimatorSolveModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSolver: TMetaHumanAnimatorSolver;
    FLastReport: TMetaHumanAnimatorReport;

    FLblSummary: TLabel;
    FPaintSolve: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRigScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRegionResiduals(Sender: TObject);

    procedure BtnStereoHmcDepthClick(Sender: TObject);
    procedure BtnAudioSpeech2FaceClick(Sender: TObject);
    procedure BtnMonoWebcamVideoClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMetaHumanAnimatorSolveModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMetaHumanAnimatorSolveForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMetaHumanAnimatorSolveModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSolver := TMetaHumanAnimatorSolver.Create;

  Caption := 'UE 5.5 MetaHuman Animator Depth & Audio Speech2Face Studio (UMetaHumanPerformance — Phase 462)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRigScene;
  RefreshView;
end;

destructor TMetaHumanAnimatorSolveForm.Destroy;
begin
  FreeAndNil(FSolver);
  inherited Destroy;
end;

procedure TMetaHumanAnimatorSolveForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMetaHumanAnimatorSolveForm.BuildUi;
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

  AddBtn('Stereo HMC RGB-D Solve (0.34 mm)', @BtnStereoHmcDepthClick);
  AddBtn('UE 5.5 Audio Speech2Face + Tongue', @BtnAudioSpeech2FaceClick);
  AddBtn('Mono Webcam Live Contour', @BtnMonoWebcamVideoClick);
  AddBtn('Copy Performance Report', @BtnCopyReportClick);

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
    'UE 5.5 MetaHuman Animator — Conformal UMetaHumanIdentity RGB-D + Audio Speech2Face Solver';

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

  FPaintSolve := TPaintBox.Create(Self);
  FPaintSolve.Parent := PnlCenter;
  FPaintSolve.Align := alClient;
  FPaintSolve.OnPaint := @PaintRegionResiduals;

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

procedure TMetaHumanAnimatorSolveForm.RebuildRigScene;
begin
  FLastReport := FSolver.SolvePerformance;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSolver.SpawnCaptureRigInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.55, 1.95, 4.15),
      Vector3(-0.12, -0.14, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSolver.SpawnCaptureRigInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Solve MetaHuman Animator Performance');
  end;
end;

procedure TMetaHumanAnimatorSolveForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Landmark RMSE: %.2f mm | Speed: %.1fx Realtime | Tongue Fit: %.1f%% | Channels: %d',
    [FLastReport.OverallLandmarkRmseMm,
     FLastReport.SolveSpeedRealtimeX,
     FLastReport.TongueArticulationPct,
     FLastReport.ActiveRigLogicChannels]);

  FMemoReport.Lines.Text :=
    TMetaHumanAnimatorSolver.BuildMarkdownReport(FLastReport, FSolver);
  FPaintSolve.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMetaHumanAnimatorSolveForm.PaintRegionResiduals(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  R: TMetaHumanRegionSolve;
begin
  C := FPaintSolve.Canvas;
  W := FPaintSolve.Width;
  H := FPaintSolve.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'UMetaHumanIdentity 6-Region Landmark Fit & Activation:');
  Inc(YCursor, 28);

  for I := 0 to 5 do
  begin
    R := FSolver.GetRegionSolve(I);
    C.Brush.Style := bsSolid;
    if R.LandmarkRmseMm <= 0.45 then
    begin
      C.Brush.Color := RGBToColor(22, 40, 32);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 174, 242);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 90);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  [%d RigLogic Ctrls]', [R.RegionName, R.ActiveControlCount]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, Format('Landmark Reproj RMSE: %.2f mm  |  Head Lock: Stabilized',
      [R.LandmarkRmseMm]));
    C.TextOut(28, YCursor + 46, Format('Peak Expression Activation: %.1f%%',
      [R.PeakActivationPct]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 68, W - 32, YCursor + 80);
    BarW := Round(EnsureRange(R.PeakActivationPct / 100.0, 0.05, 1.0) * (W - 60));
    if R.LandmarkRmseMm <= 0.45 then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 68, 28 + BarW, YCursor + 80);

    Inc(YCursor, 100);
  end;
end;

procedure TMetaHumanAnimatorSolveForm.BtnStereoHmcDepthClick(Sender: TObject);
begin
  FSolver.Source := mhsStereoHmcDepthCapture;
  RebuildRigScene;
  RefreshView;
end;

procedure TMetaHumanAnimatorSolveForm.BtnAudioSpeech2FaceClick(Sender: TObject);
begin
  FSolver.Source := mhsAudioSpeech2FaceRealtime;
  RebuildRigScene;
  RefreshView;
end;

procedure TMetaHumanAnimatorSolveForm.BtnMonoWebcamVideoClick(Sender: TObject);
begin
  FSolver.Source := mhsMonoWebcamVideoTrack;
  RebuildRigScene;
  RefreshView;
end;

procedure TMetaHumanAnimatorSolveForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

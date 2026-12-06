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

{ Unreal Engine 5.5 `Motion Warping` (`UMotionWarpingComponent`) Multi-Window
  Skew/Translation Sync-Point Studio (@link(TMotionWarpingWindowsForm) —
  Phase 438). }
unit FormMotionWarpingWindows;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMotionWarpingWindows;

type
  TMotionWarpingWindowsModifiedCallback = procedure(const UndoComment: String) of object;

  TMotionWarpingWindowsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMotionWarpingWindowsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSolver: TMotionWarpingWindowSolver;
    FLastReport: TMotionWarpReport;

    FLblSummary: TLabel;
    FPaintWarp: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildWarpScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintTrajectoryAndNotifyTrack(Sender: TObject);

    procedure BtnCycleTargetClick(Sender: TObject);
    procedure BtnToggleModifierClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMotionWarpingWindowsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMotionWarpingWindowsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMotionWarpingWindowsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSolver := TMotionWarpingWindowSolver.Create;

  Caption := 'UE 5.5 Motion Warping Multi-Window SkewWarp Sync-Point Studio (Phase 438)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildWarpScene;
  RefreshView;
end;

destructor TMotionWarpingWindowsForm.Destroy;
begin
  FreeAndNil(FSolver);
  inherited Destroy;
end;

procedure TMotionWarpingWindowsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMotionWarpingWindowsForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 215;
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

  AddBtn('Cycle Mantle / Vault / Rooftop', @BtnCycleTargetClick);
  AddBtn('Toggle SkewWarp vs Unwarped', @BtnToggleModifierClick);
  AddBtn('Copy MotionWarp Report', @BtnCopyReportClick);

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
    'UE 5.5 Motion Warping Studio (UMotionWarpingComponent / SkewWarp) — 3-Window AnimNotifyState Sync-Points + Zero-Error Landing';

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

  FPaintWarp := TPaintBox.Create(Self);
  FPaintWarp.Parent := PnlCenter;
  FPaintWarp.Align := alClient;
  FPaintWarp.OnPaint := @PaintTrajectoryAndNotifyTrack;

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

procedure TMotionWarpingWindowsForm.RebuildWarpScene;
begin
  FLastReport := FSolver.EvaluateMotionWarping;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSolver.SpawnMotionWarpArcInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.35, 2.35, 2.85),
      Vector3(-0.74, -0.36, -0.57).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSolver.SpawnMotionWarpArcInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Warp Root-Motion Sync Points');
  end;
end;

procedure TMotionWarpingWindowsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | %s | Apex Err: %.2f mm | Landing Err: %.2f mm | Arc: %.2f m',
    [TMotionWarpingWindowSolver.PresetTitle(FLastReport.TargetPreset),
     TMotionWarpingWindowSolver.ModifierTitle(FLastReport.ModifierKind),
     FLastReport.ApexSyncErrorMm,
     FLastReport.LandingSyncErrorMm,
     FLastReport.WarpedArcLengthM]);

  FMemoReport.Lines.Text :=
    TMotionWarpingWindowSolver.BuildMarkdownReport(FLastReport, FSolver);
  FPaintWarp.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMotionWarpingWindowsForm.PaintTrajectoryAndNotifyTrack(Sender: TObject);
var
  C: TCanvas;
  W, H, BaseX, BaseY, I, X0, Y0, X1, Y1, TrackLeft, TrackW, BX0, BX1, YCursor: Integer;
  PA0, PA1, PW0, PW1: TVector3;
  Win: TMotionWarpWindowSpan;
begin
  C := FPaintWarp.Canvas;
  W := FPaintWarp.Width;
  H := FPaintWarp.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  BaseX := 42;
  BaseY := 275;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, 'Side-View Root-Motion Curve: Authored (Gray) vs SkewWarp (Cyan):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(18, 36, W - 18, 305);

  C.ClipRect := Rect(19, 37, W - 19, 304);
  C.Clipping := True;

  { Draw Authored Gray Curve + SkewWarped Cyan Curve }
  for I := 0 to 23 do
  begin
    PA0 := FSolver.GetAuthoredSample(I);
    PA1 := FSolver.GetAuthoredSample(I + 1);
    PW0 := FSolver.GetWarpedSample(I);
    PW1 := FSolver.GetWarpedSample(I + 1);

    C.Pen.Width := 2;
    C.Pen.Color := RGBToColor(116, 126, 142);
    X0 := BaseX + Round(PA0.Z * 108.0); Y0 := BaseY - Round(PA0.Y * 115.0);
    X1 := BaseX + Round(PA1.Z * 108.0); Y1 := BaseY - Round(PA1.Y * 115.0);
    C.Line(X0, Y0, X1, Y1);

    C.Pen.Width := 3;
    C.Pen.Color := RGBToColor(68, 214, 252);
    X0 := BaseX + Round(PW0.Z * 108.0); Y0 := BaseY - Round(PW0.Y * 115.0);
    X1 := BaseX + Round(PW1.Z * 108.0); Y1 := BaseY - Round(PW1.Y * 115.0);
    C.Line(X0, Y0, X1, Y1);
  end;
  C.Pen.Width := 1;
  C.Clipping := False;

  { AnimMontage MotionWarping Notify Track }
  YCursor := 326;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'AnimMontage UAnimNotifyState_MotionWarping Timeline (0.00..1.10s):');
  Inc(YCursor, 26);

  TrackLeft := 22;
  TrackW := W - 44;

  for I := 0 to 2 do
  begin
    Win := FSolver.GetWindow(I);
    BX0 := TrackLeft + Round((Win.StartSec / 1.10) * TrackW);
    BX1 := TrackLeft + Round((Win.EndSec / 1.10) * TrackW);

    C.Brush.Style := bsSolid;
    case I of
      0: C.Brush.Color := RGBToColor(46, 118, 198);
      1: C.Brush.Color := RGBToColor(218, 146, 44);
      2: C.Brush.Color := RGBToColor(48, 178, 114);
    end;
    C.Pen.Color := RGBToColor(230, 238, 248);
    C.Rectangle(BX0, YCursor, BX1 - 2, YCursor + 48);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(246, 248, 252);
    C.TextOut(BX0 + 6, YCursor + 6, Win.SyncPointName);
    C.Font.Style := [];
    C.TextOut(BX0 + 6, YCursor + 25, Format('%.2f..%.2fs', [Win.StartSec, Win.EndSec]));
  end;

  Inc(YCursor, 68);
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(224, 232, 244);
  C.TextOut(18, YCursor, Format(
    'Apex Residual: %.2f mm  |  Landing Residual: %.2f mm  |  Target Yaw: %.1f deg',
    [FLastReport.ApexSyncErrorMm, FLastReport.LandingSyncErrorMm, FLastReport.FinalYawDeg]));
end;

procedure TMotionWarpingWindowsForm.BtnCycleTargetClick(Sender: TObject);
begin
  case FSolver.TargetPreset of
    mwtpAngledWallMantle285m:    FSolver.TargetPreset := mwtpShortBarricadeVault125m;
    mwtpShortBarricadeVault125m: FSolver.TargetPreset := mwtpHighRooftopLeap360m;
    mwtpHighRooftopLeap360m:     FSolver.TargetPreset := mwtpAngledWallMantle285m;
  end;
  RebuildWarpScene;
  RefreshView;
end;

procedure TMotionWarpingWindowsForm.BtnToggleModifierClick(Sender: TObject);
begin
  if FSolver.ModifierKind = mwmkSkewWarpZeroError then
    FSolver.ModifierKind := mwmkUnwarpedAuthoredClip
  else
    FSolver.ModifierKind := mwmkSkewWarpZeroError;
  RebuildWarpScene;
  RefreshView;
end;

procedure TMotionWarpingWindowsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

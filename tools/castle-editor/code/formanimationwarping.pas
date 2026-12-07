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

{ Unreal Engine 5.5 `Animation Warping` (`OrientationWarping`, `StrideWarping`,
  `SlopeWarping` & `FootPlacement`) Procedural Locomotion Studio
  (@link(TAnimationWarpingForm) — Phase 471, 191 UE Studios). }
unit FormAnimationWarping;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAnimationWarping;

type
  TAnimationWarpingModifiedCallback = procedure(const UndoComment: String) of object;

  TAnimationWarpingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAnimationWarpingModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TAnimationWarpingEvaluator;
    FLastReport: TAnimationWarpingReport;

    FLblSummary: TLabel;
    FPaintStages: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildWarpScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWarpingStages(Sender: TObject);

    procedure BtnDiagonalSlopeSprintClick(Sender: TObject);
    procedure BtnAnalogWalkStrideClick(Sender: TObject);
    procedure BtnUnwarpedSkateClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAnimationWarpingModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAnimationWarpingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAnimationWarpingModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TAnimationWarpingEvaluator.Create;

  Caption := 'UE 5.5 Animation Warping Orientation, Stride & Slope Studio (AnimationWarping — Phase 471)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildWarpScene;
  RefreshView;
end;

destructor TAnimationWarpingForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TAnimationWarpingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAnimationWarpingForm.BuildUi;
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

  AddBtn('Diagonal Sprint + 22-deg Ramp', @BtnDiagonalSlopeSprintClick);
  AddBtn('0.55x Analog Walk StrideWarp', @BtnAnalogWalkStrideClick);
  AddBtn('Compare Unwarped Foot-Skate!', @BtnUnwarpedSkateClick);
  AddBtn('Copy AnimWarping Report', @BtnCopyReportClick);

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
    'UE 5.5 Animation Warping — OrientationWarping + StrideWarping + SlopeWarping + FootPlacement';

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

  FPaintStages := TPaintBox.Create(Self);
  FPaintStages.Parent := PnlCenter;
  FPaintStages.Align := alClient;
  FPaintStages.OnPaint := @PaintWarpingStages;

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

procedure TAnimationWarpingForm.RebuildWarpScene;
begin
  FLastReport := FEval.EvaluateWarpingStack;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnSlopeLocomotionInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.65, 2.30, 4.95),
      Vector3(-0.12, -0.22, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnSlopeLocomotionInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Animation Warping Stack');
  end;
end;

procedure TAnimationWarpingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Heading: %.1f deg | Stride: %.2fx | Slope: %.1f deg (Pelvis %.1f cm) | Foot-Slide: %.2f cm/s',
    [FLastReport.LocomotionAngleDeg,
     FLastReport.StrideScaleFactor,
     FLastReport.TerrainSlopeDeg,
     FLastReport.PelvisZDropCm,
     FLastReport.ResidualFootSlideCmSec]);

  FMemoReport.Lines.Text :=
    TAnimationWarpingEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintStages.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAnimationWarpingForm.PaintWarpingStages(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  S: TAnimWarpingNodeStage;
begin
  C := FPaintStages.Canvas;
  W := FPaintStages.Width;
  H := FPaintStages.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 16;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'Procedural AnimGraph Warping Nodes (4-Clip 360-deg):');
  Inc(YCursor, 32);

  for I := 0 to 3 do
  begin
    S := FEval.GetNodeStage(I);
    C.Brush.Style := bsSolid;
    if not S.ZeroFootSlideGuard then
    begin
      C.Brush.Color := RGBToColor(58, 24, 28);
      C.Pen.Color := RGBToColor(248, 84, 88);
    end else
    begin
      C.Brush.Color := RGBToColor(22, 40, 32);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 124);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 12, Format('Stage %d: %s  [Alpha %.2f]', [I + 1, S.NodeName, S.ActiveAlpha]));

    C.Font.Style := [];
    if not S.ZeroFootSlideGuard then
      C.Font.Color := RGBToColor(252, 134, 134)
    else
      C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 36, Format('Bone Chain: %s', [S.TargetChainDesc]));
    C.TextOut(28, YCursor + 58, Format('Solved Delta: %s', [S.CorrectionDeltaDesc]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 88, W - 32, YCursor + 104);
    BarW := Round(EnsureRange(S.ActiveAlpha, 0.08, 1.0) * (W - 60));
    if not S.ZeroFootSlideGuard then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 88, 28 + BarW, YCursor + 104);

    Inc(YCursor, 138);
  end;
end;

procedure TAnimationWarpingForm.BtnDiagonalSlopeSprintClick(Sender: TObject);
begin
  FEval.LocomotionCase := awcDiagonalSprintSlope22Deg;
  RebuildWarpScene;
  RefreshView;
end;

procedure TAnimationWarpingForm.BtnAnalogWalkStrideClick(Sender: TObject);
begin
  FEval.LocomotionCase := awcSlowWalkStrideScale055;
  RebuildWarpScene;
  RefreshView;
end;

procedure TAnimationWarpingForm.BtnUnwarpedSkateClick(Sender: TObject);
begin
  FEval.LocomotionCase := awcUnwarpedFootSlideBaseline;
  RebuildWarpScene;
  RefreshView;
end;

procedure TAnimationWarpingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

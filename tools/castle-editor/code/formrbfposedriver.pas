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

{ Unreal Engine 5.5 `UPoseAsset` & Radial Basis Function (`RBF`)
  `AnimNode_PoseDriver` Corrective Morph Studio (@link(TRbfPoseDriverForm) —
  Phase 443). }
unit FormRbfPoseDriver;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolRbfPoseDriver;

type
  TRbfPoseDriverModifiedCallback = procedure(const UndoComment: String) of object;

  TRbfPoseDriverForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TRbfPoseDriverModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSolver: TRbfPoseDriverSolver;
    FLastReport: TRbfPoseDriverReport;

    FLblSummary: TLabel;
    FPaintRbf: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRbfScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSwingConeAndMorphWeights(Sender: TObject);

    procedure BtnCyclePoseClick(Sender: TObject);
    procedure BtnCycleKernelClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TRbfPoseDriverModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TRbfPoseDriverForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TRbfPoseDriverModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSolver := TRbfPoseDriverSolver.Create;

  Caption := 'UE 5.5 UPoseAsset & RBF AnimNode_PoseDriver Corrective Morph Studio (Phase 443)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRbfScene;
  RefreshView;
end;

destructor TRbfPoseDriverForm.Destroy;
begin
  FreeAndNil(FSolver);
  inherited Destroy;
end;

procedure TRbfPoseDriverForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TRbfPoseDriverForm.BuildUi;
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

  AddBtn('Cycle Clavicle Swing Pose', @BtnCyclePoseClick);
  AddBtn('Cycle RBF Kernel (Gaussian/Exp/Cubic)', @BtnCycleKernelClick);
  AddBtn('Copy RBF PoseDriver Report', @BtnCopyReportClick);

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
    'UE 5.5 UPoseAsset + AnimNode_PoseDriver (FRBFParams) — Swing-Cone RBF Kernel + Corrective Morph Targets';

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

  FPaintRbf := TPaintBox.Create(Self);
  FPaintRbf.Parent := PnlCenter;
  FPaintRbf.Align := alClient;
  FPaintRbf.OnPaint := @PaintSwingConeAndMorphWeights;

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

procedure TRbfPoseDriverForm.RebuildRbfScene;
begin
  FLastReport := FSolver.SolvePoseDriverWeights;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSolver.SpawnShoulderRbfRigInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.35, 2.05, 4.15),
      Vector3(-0.08, -0.18, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSolver.SpawnShoulderRbfRigInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Solve RBF PoseDriver Morphs');
  end;
end;

procedure TRbfPoseDriverForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Dominant: %s (%.1f%%) | Sum(w)=%.3f | Vol +%.1f%%',
    [TRbfPoseDriverSolver.KernelTitle(FLastReport.KernelFunction),
     FLastReport.DominantPoseName,
     FLastReport.DominantMorphValue * 100.0,
     FLastReport.WeightSum,
     FLastReport.VolumePreservationGainPct]);

  FMemoReport.Lines.Text :=
    TRbfPoseDriverSolver.BuildMarkdownReport(FLastReport, FSolver);
  FPaintRbf.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TRbfPoseDriverForm.PaintSwingConeAndMorphWeights(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, I, PX, PY, QX, QY, SigR, BarW, YCursor: Integer;
  Tp: TRbfTargetPoseEntry;
begin
  C := FPaintRbf.Canvas;
  W := FPaintRbf.Width;
  H := FPaintRbf.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '2D Swing-Space RBF Map (Yaw vs Pitch, Sigma Radius):');

  CX := W div 2;
  CY := 178;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(20, 36, W - 20, 314);

  C.ClipRect := Rect(21, 37, W - 21, 313);
  C.Clipping := True;

  SigR := Round(FLastReport.AutomaticMedianSigmaDeg * 1.35);
  for I := 0 to 4 do
  begin
    Tp := FSolver.GetTargetPose(I);
    PX := CX + Round(Tp.TargetSwingYawDeg * 1.75);
    PY := CY + 36 - Round(Tp.TargetSwingPitchDeg * 1.25);

    C.Brush.Style := bsClear;
    C.Pen.Color := RGBToColor(52, 118, 178);
    C.Ellipse(PX - SigR, PY - SigR, PX + SigR, PY + SigR);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      Round(48 + 190 * Tp.NormalizedWeight),
      Round(148 + 90 * Tp.NormalizedWeight),
      Round(236 - 140 * Tp.NormalizedWeight));
    C.Pen.Color := RGBToColor(238, 244, 252);
    C.Ellipse(PX - 8, PY - 8, PX + 8, PY + 8);
  end;

  { Current Swing Query Crosshair }
  QX := CX + Round(FLastReport.QueryYawDeg * 1.75);
  QY := CY + 36 - Round(FLastReport.QueryPitchDeg * 1.25);
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(255, 218, 58);
  C.Line(QX - 12, QY, QX + 12, QY);
  C.Line(QX, QY - 12, QX, QY + 12);
  C.Pen.Width := 1;
  C.Clipping := False;

  YCursor := 332;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'Normalized UPoseAsset Morph Target Curve Weights:');
  Inc(YCursor, 26);

  for I := 0 to 4 do
  begin
    Tp := FSolver.GetTargetPose(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 42);
    C.Pen.Color := RGBToColor(54, 128, 198);
    C.Rectangle(18, YCursor, W - 18, YCursor + 52);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 244, 252);
    C.TextOut(28, YCursor + 6, Format('%s  ->  %.1f%% (Dist: %.1f deg)',
      [Tp.DrivenMorphCurveName, Tp.NormalizedWeight * 100.0, Tp.AngularDistanceDeg]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 30, W - 32, YCursor + 42);
    BarW := Round(EnsureRange(Tp.NormalizedWeight, 0.01, 1.0) * (W - 60));
    C.Brush.Color := RGBToColor(64, 218, 148);
    C.FillRect(28, YCursor + 30, 28 + BarW, YCursor + 42);

    Inc(YCursor, 60);
  end;
end;

procedure TRbfPoseDriverForm.BtnCyclePoseClick(Sender: TObject);
begin
  case FSolver.PosePreset of
    djppOverheadAbduction115Deg: FSolver.PosePreset := djppCrossBodyReachFwd75Deg;
    djppCrossBodyReachFwd75Deg:  FSolver.PosePreset := djppNeutralBindRest0Deg;
    djppNeutralBindRest0Deg:     FSolver.PosePreset := djppOverheadAbduction115Deg;
  end;
  RebuildRbfScene;
  RefreshView;
end;

procedure TRbfPoseDriverForm.BtnCycleKernelClick(Sender: TObject);
begin
  case FSolver.KernelFunction of
    rkfGaussianSmooth:   FSolver.KernelFunction := rkfExponentialSharp;
    rkfExponentialSharp: FSolver.KernelFunction := rkfCubicFalloff;
    rkfCubicFalloff:     FSolver.KernelFunction := rkfGaussianSmooth;
  end;
  RebuildRbfScene;
  RefreshView;
end;

procedure TRbfPoseDriverForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

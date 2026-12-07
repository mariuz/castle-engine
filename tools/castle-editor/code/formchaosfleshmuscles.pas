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

{ Unreal Engine 5.5 `Chaos Flesh` (`UFleshAsset`) Volume-Preserving Muscle-Fiber
  Activation & Surface Bulge Studio (@link(TChaosFleshMusclesForm) — Phase 475,
  195 UE Studios). }
unit FormChaosFleshMuscles;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosFleshMuscles;

type
  TChaosFleshMusclesModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosFleshMusclesForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosFleshMusclesModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSim: TChaosFleshMuscleSimulator;
    FLastReport: TChaosFleshMuscleReport;

    FLblSummary: TLabel;
    FPaintMuscles: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildFleshScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintMuscleFiberCards(Sender: TObject);

    procedure BtnFlexedBicepClick(Sender: TObject);
    procedure BtnTricepStrikeClick(Sender: TObject);
    procedure BtnNaiveLbsCollapseClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosFleshMusclesModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosFleshMusclesForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosFleshMusclesModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSim := TChaosFleshMuscleSimulator.Create;

  Caption := 'UE 5.5 Chaos Flesh (UFleshAsset) Muscle-Fiber Contraction & Bulge Studio (Phase 475)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildFleshScene;
  RefreshView;
end;

destructor TChaosFleshMusclesForm.Destroy;
begin
  FreeAndNil(FSim);
  inherited Destroy;
end;

procedure TChaosFleshMusclesForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosFleshMusclesForm.BuildUi;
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

  AddBtn('115-deg Bicep Peak (+18.6 mm Bulge)', @BtnFlexedBicepClick);
  AddBtn('Eccentric Tricep Strike (+13.4 mm)', @BtnTricepStrikeClick);
  AddBtn('Naive LBS Skinning (-18.4% Collapse!)', @BtnNaiveLbsCollapseClick);
  AddBtn('Copy Chaos Flesh Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Flesh (UFleshAsset) — Volume-Preserving Hill Muscle-Fiber Contraction & Radial Surface Bulge';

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

  FPaintMuscles := TPaintBox.Create(Self);
  FPaintMuscles.Parent := PnlCenter;
  FPaintMuscles.Align := alClient;
  FPaintMuscles.OnPaint := @PaintMuscleFiberCards;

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

procedure TChaosFleshMusclesForm.RebuildFleshScene;
begin
  FLastReport := FSim.SolveMuscleContraction;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSim.SpawnFleshLimbInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(-0.35, 1.45, 4.45),
      Vector3(0.05, -0.24, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSim.SpawnFleshLimbInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Solve Chaos Flesh Muscle Contraction');
  end;
end;

procedure TChaosFleshMusclesForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Tets: %d | Bulge: %.1f mm | Vol Drift (det F=1): %.2f%% | Inverted Tets: %d | XPBD: %.2f ms',
    [FLastReport.TotalTetrahedra,
     FLastReport.PeakSurfaceBulgeMm,
     FLastReport.MeanVolumeDriftPct,
     FLastReport.InvertedTetCount,
     FLastReport.XpbdSubstepTimeMs]);

  FMemoReport.Lines.Text := TChaosFleshMuscleSimulator.BuildMarkdownReport(FLastReport, FSim);
  FPaintMuscles.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosFleshMusclesForm.PaintMuscleFiberCards(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  M: TFleshMuscleGroupSolve;
begin
  C := FPaintMuscles.Canvas;
  W := FPaintMuscles.Width;
  H := FPaintMuscles.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'UFleshAsset 5-Muscle Hill Fiber Solves (det(F)=1 Bulge):');

  for I := 0 to 4 do
  begin
    M := FSim.GetMuscleGroup(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 28, 34);
    if M.VolumeDriftPct < -1.0 then
      C.Pen.Color := RGBToColor(214, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 178, 128);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Tets]', [M.MuscleGroupName, M.TetrahedraCount]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Activation: %.2f | Fiber Lambda: %.2f | Radial Bulge: %.2fx',
      [M.ActivationAlpha, M.FiberLambdaShortening, M.RadialBulgeScale]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Quasi-Incompressible Volume Drift: %.2f%%', [M.VolumeDriftPct]));

    BarW := Round(EnsureRange(M.RadialBulgeScale / 1.25, 0.12, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if M.VolumeDriftPct < -1.0 then
      C.Brush.Color := RGBToColor(214, 78, 78)
    else
      C.Brush.Color := RGBToColor(228, 86, 98);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TChaosFleshMusclesForm.BtnFlexedBicepClick(Sender: TObject);
begin
  FSim.Pose := cfpFlexedBicepPeak115Deg;
  RebuildFleshScene;
  RefreshView;
end;

procedure TChaosFleshMusclesForm.BtnTricepStrikeClick(Sender: TObject);
begin
  FSim.Pose := cfpEccentricTricepExtension;
  RebuildFleshScene;
  RefreshView;
end;

procedure TChaosFleshMusclesForm.BtnNaiveLbsCollapseClick(Sender: TObject);
begin
  FSim.Pose := cfpLinearDualQuatCollapseBaseline;
  RebuildFleshScene;
  RefreshView;
end;

procedure TChaosFleshMusclesForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

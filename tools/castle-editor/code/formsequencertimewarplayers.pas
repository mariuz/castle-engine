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

{ Unreal Engine 5.5 Sequencer Additive `Animation Layers`, `Time Warp`
  Play-Rate Curve & 3D `Motion Trail` Studio
  (@link(TSequencerTimeWarpLayersForm) — Phase 448). }
unit FormSequencerTimeWarpLayers;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSequencerTimeWarpLayers;

type
  TSequencerTimeWarpLayersModifiedCallback = procedure(const UndoComment: String) of object;

  TSequencerTimeWarpLayersForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSequencerTimeWarpLayersModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TSequencerTimeWarpLayersEvaluator;
    FLastReport: TSequencerTimeWarpReport;

    FLblSummary: TLabel;
    FPaintWarp: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildTimeWarpScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintTimeWarpCurveAndAnimLayers(Sender: TObject);

    procedure BtnCycleTimeWarpClick(Sender: TObject);
    procedure BtnToggleAdditiveClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSequencerTimeWarpLayersModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSequencerTimeWarpLayersForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSequencerTimeWarpLayersModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TSequencerTimeWarpLayersEvaluator.Create;

  Caption := 'UE 5.5 Sequencer Time Warp, Additive Anim Layers & 3D Motion Trail Studio (Phase 448)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildTimeWarpScene;
  RefreshView;
end;

destructor TSequencerTimeWarpLayersForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TSequencerTimeWarpLayersForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSequencerTimeWarpLayersForm.BuildUi;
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

  AddBtn('Cycle TimeWarp Play-Rate Curve', @BtnCycleTimeWarpClick);
  AddBtn('Toggle Additive Strike Layer', @BtnToggleAdditiveClick);
  AddBtn('Copy Sequencer TimeWarp Report', @BtnCopyReportClick);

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
    'UE 5.5 Sequencer Time Warp (UMovieSceneTimeWarpGetter) + Additive Anim Layers + 3D Motion Trail';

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
  FPaintWarp.OnPaint := @PaintTimeWarpCurveAndAnimLayers;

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

procedure TSequencerTimeWarpLayersForm.RebuildTimeWarpScene;
begin
  FLastReport := FEval.EvaluateSequencerTimeWarp;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnMotionTrailArcInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.15, 4.95),
      Vector3(0.0, -0.18, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnMotionTrailArcInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Blend Sequencer TimeWarp & Anim Layers');
  end;
end;

procedure TSequencerTimeWarpLayersForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'PlayRate: %.2fx..%.2fx | Peak Arc: %.2f m | Active Layers: %d / 3',
    [FLastReport.MinPlayRateDilation,
     FLastReport.MaxPlayRateDilation,
     FLastReport.PeakWristArcHeightM,
     FLastReport.ActiveLayerCount]);

  FMemoReport.Lines.Text :=
    TSequencerTimeWarpLayersEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintWarp.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSequencerTimeWarpLayersForm.PaintTimeWarpCurveAndAnimLayers(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BoxL, BoxW, X0, Y0, X1, Y1, BarW, YCursor: Integer;
  Ly: TSequencerAnimEditLayer;
begin
  C := FPaintWarp.Canvas;
  W := FPaintWarp.Width;
  H := FPaintWarp.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  BoxL := 20;
  BoxW := W - 40;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(BoxL, 10, 'UMovieSceneTimeWarpGetter Play-Rate Curve (0.15x .. 2.25x):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(BoxL, 36, BoxL + BoxW, 286);

  C.ClipRect := Rect(BoxL + 1, 37, BoxL + BoxW - 1, 285);
  C.Clipping := True;

  { 1.0x Nominal Play-Rate Reference Line }
  C.Pen.Color := RGBToColor(68, 78, 96);
  C.Line(BoxL + 6, 280 - Round((1.0 / 2.4) * 230), BoxL + BoxW - 6, 280 - Round((1.0 / 2.4) * 230));

  C.Pen.Width := 3;
  C.Pen.Color := RGBToColor(68, 214, 252);
  for I := 0 to 23 do
  begin
    X0 := BoxL + 8 + Round((I / 24.0) * (BoxW - 16));
    Y0 := 280 - Round((FEval.GetTrailPlayRate(I) / 2.4) * 230);
    X1 := BoxL + 8 + Round(((I + 1) / 24.0) * (BoxW - 16));
    Y1 := 280 - Round((FEval.GetTrailPlayRate(I + 1) / 2.4) * 230);
    C.Line(X0, Y0, X1, Y1);
  end;
  C.Pen.Width := 1;
  C.Clipping := False;

  YCursor := 308;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(BoxL, YCursor, 'Sequencer Non-Destructive Animation Edit Layers:');
  Inc(YCursor, 26);

  for I := 0 to 2 do
  begin
    Ly := FEval.GetAnimLayer(I);
    C.Brush.Style := bsSolid;
    if Ly.IsMuted then
    begin
      C.Brush.Color := RGBToColor(30, 32, 38);
      C.Pen.Color := RGBToColor(84, 92, 108);
    end else
    begin
      C.Brush.Color := RGBToColor(26, 36, 48);
      C.Pen.Color := RGBToColor(64, 178, 246);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 78);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  [%s]', [Ly.LayerName, Ly.BlendModeTitle]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(192, 210, 232);
    C.TextOut(28, YCursor + 26, Format('Weight: %.2f  |  Keys: %d  |  Status: %s',
      [Ly.WeightAlpha, Ly.KeyCount, BoolToStr(Ly.IsMuted, 'MUTED', 'ACTIVE')]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 52, W - 32, YCursor + 64);
    BarW := Round(EnsureRange(Ly.WeightAlpha, 0.02, 1.0) * (W - 60));
    C.Brush.Color := RGBToColor(62, 218, 148);
    C.FillRect(28, YCursor + 52, 28 + BarW, YCursor + 64);

    Inc(YCursor, 88);
  end;
end;

procedure TSequencerTimeWarpLayersForm.BtnCycleTimeWarpClick(Sender: TObject);
begin
  case FEval.TimeWarpPreset of
    stwpImpactBulletTimeSlowMo:   FEval.TimeWarpPreset := stwpEaseInAccelerandoWhip;
    stwpEaseInAccelerandoWhip:    FEval.TimeWarpPreset := stwpConstantLinear1xPlayRate;
    stwpConstantLinear1xPlayRate: FEval.TimeWarpPreset := stwpImpactBulletTimeSlowMo;
  end;
  RebuildTimeWarpScene;
  RefreshView;
end;

procedure TSequencerTimeWarpLayersForm.BtnToggleAdditiveClick(Sender: TObject);
begin
  FEval.AdditiveLayerEnabled := not FEval.AdditiveLayerEnabled;
  RebuildTimeWarpScene;
  RefreshView;
end;

procedure TSequencerTimeWarpLayersForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

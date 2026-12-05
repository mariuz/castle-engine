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

{ Unreal Engine 5.5 `Motion Design` (`Project Avalanche`) 3D Cloner &
  Push/Noise/Step Effector Studio (@link(TMotionDesignClonerForm) —
  `UCEClonerComponent` Parity, Phase 433). }
unit FormMotionDesignCloner;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMotionDesignCloner;

type
  TMotionDesignClonerModifiedCallback = procedure(const UndoComment: String) of object;

  TMotionDesignClonerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMotionDesignClonerModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TMotionDesignClonerEvaluator;
    FLastReport: TAvaMotionClonerReport;

    FLblSummary: TLabel;
    FPaintCloner: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildClonerScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintClonerFieldAndEnvelope(Sender: TObject);

    procedure BtnCycleLayoutClick(Sender: TObject);
    procedure BtnCycleEffectorClick(Sender: TObject);
    procedure BtnOrbitEffectorClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMotionDesignClonerModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMotionDesignClonerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMotionDesignClonerModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TMotionDesignClonerEvaluator.Create;

  Caption := 'UE 5.5 Motion Design (Project Avalanche) 3D Cloner & Effector Studio (Phase 433)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildClonerScene;
  RefreshView;
end;

destructor TMotionDesignClonerForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TMotionDesignClonerForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMotionDesignClonerForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 185;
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

  AddBtn('Cycle Hex / Spiral / Grid', @BtnCycleLayoutClick);
  AddBtn('Cycle Push / Step / Ripple', @BtnCycleEffectorClick);
  AddBtn('Sweep Effector Phase', @BtnOrbitEffectorClick);
  AddBtn('Copy Avalanche Report', @BtnCopyReportClick);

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
    'UE 5.5 Motion Design (Project Avalanche) — UCEClonerComponent (Hex / Phyllotaxis / 8x8) + ACEEffectorActor Falloff';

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

  FPaintCloner := TPaintBox.Create(Self);
  FPaintCloner.Parent := PnlCenter;
  FPaintCloner.Align := alClient;
  FPaintCloner.OnPaint := @PaintClonerFieldAndEnvelope;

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

procedure TMotionDesignClonerForm.RebuildClonerScene;
begin
  FLastReport := FEval.EvaluateClonerAndEffectors;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnClonerBroadcastStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.85, 4.65),
      Vector3(0.0, -0.60, -0.80).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnClonerBroadcastStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Motion Design Cloner & Effectors');
  end;
end;

procedure TMotionDesignClonerForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | %s | Affected: %d/%d | Mean Lift: %.2fm | Max Scale: %.2fx',
    [TMotionDesignClonerEvaluator.LayoutTitle(FLastReport.LayoutKind),
     TMotionDesignClonerEvaluator.EffectorTitle(FLastReport.EffectorMode),
     FLastReport.AffectedCloneCount,
     FLastReport.TotalCloneCount,
     FLastReport.MeanElevationLiftM,
     FLastReport.MaxCloneScale]);

  FMemoReport.Lines.Text :=
    TMotionDesignClonerEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintCloner.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMotionDesignClonerForm.PaintClonerFieldAndEnvelope(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, I, PX, PY, RadPx, EX, EY, RIn, ROut, YCursor: Integer;
  ScalePx: Single;
  Cl: TAvaCloneInstanceState;
begin
  C := FPaintCloner.Canvas;
  W := FPaintCloner.Width;
  H := FPaintCloner.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  CX := W div 2;
  CY := 230;
  ScalePx := 68.0;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '2D Cloner Instance Field + ACEEffectorActor Inner/Outer Falloff:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(CX - 195, CY - 190, CX + 195, CY + 190);

  { Draw Inner/Outer Spherical Falloff Rings }
  EX := CX + Round(FEval.EffectorCenterXZ.X * ScalePx);
  EY := CY + Round(FEval.EffectorCenterXZ.Y * ScalePx);
  RIn := Round(FEval.InnerRadiusM * ScalePx);
  ROut := Round(FEval.OuterRadiusM * ScalePx);

  C.Brush.Style := bsClear;
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(246, 92, 148);
  C.Ellipse(EX - RIn, EY - RIn, EX + RIn, EY + RIn);
  C.Pen.Color := RGBToColor(92, 168, 246);
  C.Ellipse(EX - ROut, EY - ROut, EX + ROut, EY + ROut);
  C.Pen.Width := 1;

  for I := 0 to 63 do
  begin
    Cl := FEval.GetClone(I);
    PX := CX + Round(Cl.BasePos.X * ScalePx);
    PY := CY + Round(Cl.BasePos.Z * ScalePx);
    RadPx := 4 + Round(Cl.EffectorWeight01 * 7.0);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      EnsureRange(Round(Cl.ColorRgb.X * 255), 0, 255),
      EnsureRange(Round(Cl.ColorRgb.Y * 255), 0, 255),
      EnsureRange(Round(Cl.ColorRgb.Z * 255), 0, 255));
    C.Pen.Color := RGBToColor(16, 18, 22);
    C.Ellipse(PX - RadPx, PY - RadPx, PX + RadPx, PY + RadPx);
  end;

  YCursor := CY + 206;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'Hermite Effector Weight Histogram (Sample Clones #0..#7):');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 7 do
  begin
    if YCursor > H - 22 then Break;
    Cl := FEval.GetClone(I * 8 + 3);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 34, 44);
    C.FillRect(160, YCursor + 2, 390, YCursor + 16);
    C.Brush.Color := RGBToColor(
      EnsureRange(Round(Cl.ColorRgb.X * 255), 0, 255),
      EnsureRange(Round(Cl.ColorRgb.Y * 255), 0, 255),
      EnsureRange(Round(Cl.ColorRgb.Z * 255), 0, 255));
    C.FillRect(160, YCursor + 2, 160 + Round(Cl.EffectorWeight01 * 230), YCursor + 16);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(224, 232, 244);
    C.TextOut(18, YCursor + 1, Format('Clone #%02d (w=%.2f)', [Cl.CloneIndex, Cl.EffectorWeight01]));
    C.TextOut(398, YCursor + 1, Format('Y=%.2fm', [Cl.FinalPos.Y]));
    Inc(YCursor, 22);
  end;
end;

procedure TMotionDesignClonerForm.BtnCycleLayoutClick(Sender: TObject);
begin
  case FEval.LayoutKind of
    aclkHoneycombHexGrid64:        FEval.LayoutKind := aclkPhyllotaxisGoldenSpiral64;
    aclkPhyllotaxisGoldenSpiral64: FEval.LayoutKind := aclkRectilinearMatrix8x8;
    aclkRectilinearMatrix8x8:      FEval.LayoutKind := aclkHoneycombHexGrid64;
  end;
  RebuildClonerScene;
  RefreshView;
end;

procedure TMotionDesignClonerForm.BtnCycleEffectorClick(Sender: TObject);
begin
  case FEval.EffectorMode of
    aemkSphericalPushWave:   FEval.EffectorMode := aemkDiagonalStepCascade;
    aemkDiagonalStepCascade: FEval.EffectorMode := aemkRadialVortexRipple;
    aemkRadialVortexRipple:  FEval.EffectorMode := aemkSphericalPushWave;
  end;
  RebuildClonerScene;
  RefreshView;
end;

procedure TMotionDesignClonerForm.BtnOrbitEffectorClick(Sender: TObject);
begin
  FEval.PhaseRad := FEval.PhaseRad + 0.85;
  FEval.EffectorCenterXZ := Vector2(Cos(FEval.PhaseRad) * 0.75, Sin(FEval.PhaseRad) * 0.75);
  RebuildClonerScene;
  RefreshView;
end;

procedure TMotionDesignClonerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

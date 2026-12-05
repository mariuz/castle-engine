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

{ Unreal Engine 5.5 Gameplay Camera System Node Evaluator & `FCameraBlendStack`
  Director Studio (@link(TGameplayCameraSystemForm) — `UCameraAsset` Parity,
  Phase 417). }
unit FormGameplayCameraSystem;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGameplayCameraSystem;

type
  TGameplayCameraSystemModifiedCallback = procedure(const UndoComment: String) of object;

  TGameplayCameraSystemForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGameplayCameraSystemModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TGameplayCameraSystemEvaluator;
    FLastReport: TGameplayCameraEvalReport;

    FLblSummary: TLabel;
    FPaintStack: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCameraStage;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCameraNodeDagAndBlendStack(Sender: TObject);

    procedure BtnExplorationClick(Sender: TObject);
    procedure BtnCombatClick(Sender: TObject);
    procedure BtnAdsZoomClick(Sender: TObject);
    procedure BtnSprintChaseClick(Sender: TObject);
    procedure BtnToggleWallClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGameplayCameraSystemModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TGameplayCameraSystemForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGameplayCameraSystemModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TGameplayCameraSystemEvaluator.Create;

  Caption := 'UE 5.5 Gameplay Camera System Node Evaluator & BlendStack Director Studio (UCameraAsset — Phase 417)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCameraStage;
  RefreshView;
end;

destructor TGameplayCameraSystemForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TGameplayCameraSystemForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGameplayCameraSystemForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 170;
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

  AddBtn('Exploration (78 FOV)', @BtnExplorationClick);
  AddBtn('Combat Lock (68 FOV)', @BtnCombatClick);
  AddBtn('ADS Zoom (46 FOV)', @BtnAdsZoomClick);
  AddBtn('Sprint Wide (94 FOV)', @BtnSprintChaseClick);
  AddBtn('Toggle Wall Whisker', @BtnToggleWallClick);
  AddBtn('Copy Camera Report', @BtnCopyReportClick);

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
    'UE 5.5 Gameplay Camera System (UCameraAsset) — BoomArm -> Framing -> CriticalDamper -> Whisker CollisionPush -> BlendStack';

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
  FViewportHost.Width := 480;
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

  FPaintStack := TPaintBox.Create(Self);
  FPaintStack.Parent := PnlCenter;
  FPaintStack.Align := alClient;
  FPaintStack.OnPaint := @PaintCameraNodeDagAndBlendStack;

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

procedure TGameplayCameraSystemForm.RebuildCameraStage;
begin
  FLastReport := FEval.EvaluateCameraSystem;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnCameraStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(4.6, 3.6, 3.8),
      Vector3(-0.68, -0.40, -0.61).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnCameraStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Gameplay Camera System');
  end;
end;

procedure TGameplayCameraSystemForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | FOV: %.1f deg | Arm: %.2fm (Raw %.2fm) | Whisker Push: %s (-%.2fm) | BlendSum: %.2f',
    [TGameplayCameraSystemEvaluator.RigModeTitle(FLastReport.ActiveDirectorMode),
     FLastReport.BlendedFieldOfViewDeg,
     FLastReport.EffectiveArmLengthM,
     FLastReport.RawUnoccludedArmLengthM,
     BoolToStr(FLastReport.CollisionPushActive, 'ACTIVE', 'CLEAR'),
     FLastReport.CollisionPushCompressionM,
     FLastReport.BlendWeightSum]);

  FMemoReport.Lines.Text :=
    TGameplayCameraSystemEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintStack.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGameplayCameraSystemForm.PaintCameraNodeDagAndBlendStack(Sender: TObject);
const
  NodeLabels: array[0..5] of String = (
    'BoomArm', 'ShoulderFrame', 'CritDamper',
    'WhiskerPush', 'FovLens', 'BlendStack'
  );
var
  C: TCanvas;
  W, H, I, NX, NY, BarW, YCursor: Integer;
  E: TCameraBlendStackEntry;
begin
  C := FPaintStack.Canvas;
  W := FPaintStack.Width;
  H := FPaintStack.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Section 1: 6-Node UCameraRigAsset Evaluation Pipeline }
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'UCameraRigAsset 6-Node Evaluation Pipeline (UE 5.5):');

  for I := 0 to 5 do
  begin
    NX := 18 + (I mod 3) * 156;
    NY := 38 + (I div 3) * 76;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 33, 42);
    if (I = 3) and FLastReport.CollisionPushActive then
      C.Pen.Color := RGBToColor(248, 114, 68)
    else
      C.Pen.Color := RGBToColor(68, 186, 248);
    C.Rectangle(NX, NY, NX + 142, NY + 54);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(240, 244, 250);
    C.TextOut(NX + 10, NY + 8, Format('%d. %s', [I + 1, NodeLabels[I]]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(138, 214, 248);
    case I of
      0: C.TextOut(NX + 10, NY + 29, Format('Raw %.2fm', [FLastReport.RawUnoccludedArmLengthM]));
      1: C.TextOut(NX + 10, NY + 29, 'DeadZone OK');
      2: C.TextOut(NX + 10, NY + 29, 'Zeta = 1.0');
      3: C.TextOut(NX + 10, NY + 29, Format('Safe %.2fm', [FLastReport.EffectiveArmLengthM]));
      4: C.TextOut(NX + 10, NY + 29, Format('%.1f deg', [FLastReport.BlendedFieldOfViewDeg]));
      5: C.TextOut(NX + 10, NY + 29, Format('Sum = %.2f', [FLastReport.BlendWeightSum]));
    end;
  end;

  { Section 2: FCameraBlendStack Priority & Weight Bars }
  YCursor := 204;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'FCameraBlendStack Active Priority Layers (SmoothStep Hermite):');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    E := FEval.GetStackEntry(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 38);
    C.Pen.Color := RGBToColor(58, 66, 82);
    C.Rectangle(18, YCursor, W - 18, YCursor + 66);

    BarW := Round(E.NormalizedBlendWeight * (W - 60));
    if BarW > 2 then
    begin
      C.Brush.Color := RGBToColor(46, 186, 118);
      C.FillRect(22, YCursor + 42, 22 + BarW, YCursor + 58);
    end;

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 248);
    C.TextOut(26, YCursor + 6, Format('%s  [Priority %d]  —  Weight %.1f%%',
      [E.RigName, E.DirectorPriority, E.NormalizedBlendWeight * 100.0]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 202, 224);
    C.TextOut(26, YCursor + 24, Format('TargetArm: %.2fm | FOV: %.0f deg | CriticalOmega: %.1f rad/s',
      [E.TargetArmLengthM, E.FieldOfViewDeg, E.CriticalDampingOmega]));

    Inc(YCursor, 76);
  end;
end;

procedure TGameplayCameraSystemForm.BtnExplorationClick(Sender: TObject);
begin
  FEval.ActiveMode := gcrmExplorationOrbit;
  RebuildCameraStage;
  RefreshView;
end;

procedure TGameplayCameraSystemForm.BtnCombatClick(Sender: TObject);
begin
  FEval.ActiveMode := gcrmCombatLockOn;
  RebuildCameraStage;
  RefreshView;
end;

procedure TGameplayCameraSystemForm.BtnAdsZoomClick(Sender: TObject);
begin
  FEval.ActiveMode := gcrmOverShoulderAds;
  RebuildCameraStage;
  RefreshView;
end;

procedure TGameplayCameraSystemForm.BtnSprintChaseClick(Sender: TObject);
begin
  FEval.ActiveMode := gcrmSprintWideChase;
  RebuildCameraStage;
  RefreshView;
end;

procedure TGameplayCameraSystemForm.BtnToggleWallClick(Sender: TObject);
begin
  FEval.EnableWallObstruction := not FEval.EnableWallObstruction;
  RebuildCameraStage;
  RefreshView;
end;

procedure TGameplayCameraSystemForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

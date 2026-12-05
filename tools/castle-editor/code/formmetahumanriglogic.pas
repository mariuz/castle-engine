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

{ Unreal Engine 5.5 MetaHuman Facial ControlBoard, 52-FACS Blendshapes &
  `RigLogic` Wrinkle Studio (@link(TMetaHumanRigLogicForm) —
  `CTRL_expressions` Parity, Phase 415). }
unit FormMetaHumanRigLogic;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMetaHumanRigLogic;

type
  TMetaHumanRigLogicModifiedCallback = procedure(const UndoComment: String) of object;

  TMetaHumanRigLogicForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMetaHumanRigLogicModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSolver: TMetaHumanRigLogicSolver;
    FLastReport: TMetaHumanRigLogicReport;

    FLblSummary: TLabel;
    FPaintRigBoard: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildHeadRig;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintControlBoardAndFacsBars(Sender: TObject);

    procedure BtnPresetSmileClick(Sender: TObject);
    procedure BtnPresetSnarlClick(Sender: TObject);
    procedure BtnPresetAstonishedClick(Sender: TObject);
    procedure BtnPresetVisemeOOClick(Sender: TObject);
    procedure BtnToggleWrinkleHeatClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMetaHumanRigLogicModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMetaHumanRigLogicForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMetaHumanRigLogicModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSolver := TMetaHumanRigLogicSolver.Create;

  Caption := 'UE 5.5 MetaHuman Facial ControlBoard & RigLogic 52-FACS Studio (Phase 415)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildHeadRig;
  RefreshView;
end;

destructor TMetaHumanRigLogicForm.Destroy;
begin
  FreeAndNil(FSolver);
  inherited Destroy;
end;

procedure TMetaHumanRigLogicForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMetaHumanRigLogicForm.BuildUi;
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

  AddBtn('Joyful Smile', @BtnPresetSmileClick);
  AddBtn('Fierce Snarl', @BtnPresetSnarlClick);
  AddBtn('Astonished Jaw', @BtnPresetAstonishedClick);
  AddBtn('Viseme "OO"', @BtnPresetVisemeOOClick);
  AddBtn('Toggle Wrinkle Heat', @BtnToggleWrinkleHeatClick);
  AddBtn('Copy DNA Report', @BtnCopyReportClick);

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
    'UE 5.5 MetaHuman Facial ControlBoard — CTRL_expressions Rig, 52 ARKit/FACS Channels, PSD Combos & 3-Zone Wrinkle Masks';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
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

  FPaintRigBoard := TPaintBox.Create(Self);
  FPaintRigBoard.Parent := PnlCenter;
  FPaintRigBoard.Align := alClient;
  FPaintRigBoard.OnPaint := @PaintControlBoardAndFacsBars;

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

procedure TMetaHumanRigLogicForm.RebuildHeadRig;
begin
  FLastReport := FSolver.EvaluateRigLogic;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSolver.SpawnMetaHumanHeadInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.85, 1.52, 3.25),
      Vector3(-0.25, -0.06, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSolver.SpawnMetaHumanHeadInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate MetaHuman RigLogic');
  end;
end;

procedure TMetaHumanRigLogicForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Active FACS: %d/%d (%d PSD) | Jaw %.1f deg | Wrinkles: Brow %.0f%% / Crows %.0f%% / Naso %.0f%%',
    [TMetaHumanRigLogicSolver.PresetTitle(FLastReport.ActivePreset),
     FLastReport.ActiveFacsChannelCount,
     FLastReport.TotalFacsChannelCount,
     FLastReport.ActivePsdComboCount,
     FLastReport.JawPitchDegrees,
     FLastReport.WrinkleZoneWeights[mhwzForeheadBrow] * 100.0,
     FLastReport.WrinkleZoneWeights[mhwzCrowsFeetSquint] * 100.0,
     FLastReport.WrinkleZoneWeights[mhwzNasolabialChin] * 100.0]);

  FMemoReport.Lines.Text :=
    TMetaHumanRigLogicSolver.BuildMarkdownReport(FLastReport, FSolver);
  FPaintRigBoard.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMetaHumanRigLogicForm.PaintControlBoardAndFacsBars(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, I, Shown, YCursor, BarW: Integer;
  Ctrl: TMetaHumanCtrlRigState;
  Ch: TMetaHumanFacsChannel;
  Z: TMetaHumanWrinkleZone;

  procedure DrawSliderSlot(const AX, AY, AHalfH: Integer; const ANormVal: Single;
    const ALabel: String);
  var
    KnobY: Integer;
  begin
    C.Pen.Color := RGBToColor(96, 178, 248);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 32, 42);
    C.Rectangle(AX - 6, AY - AHalfH, AX + 6, AY + AHalfH);
    KnobY := AY - Round(EnsureRange(ANormVal, -1.0, 1.0) * (AHalfH - 5));
    C.Brush.Color := RGBToColor(250, 198, 56);
    C.Ellipse(AX - 8, KnobY - 6, AX + 8, KnobY + 6);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(186, 204, 228);
    C.TextOut(AX - 24, AY + AHalfH + 4, ALabel);
  end;

begin
  C := FPaintRigBoard.Canvas;
  W := FPaintRigBoard.Width;
  H := FPaintRigBoard.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  Ctrl := FSolver.CtrlState;

  { Top half: UE 5.5 CTRL_expressions 2D Wireframe Rig ControlBoard }
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'CTRL_expressions Facial Rig Board (UE 5.5 MetaHuman .dna):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 27, 34);
  C.Pen.Color := RGBToColor(62, 74, 92);
  C.Rectangle(18, 34, W - 18, 300);

  CX := W div 2;
  CY := 162;

  { Stylized facial wireframe contour }
  C.Brush.Style := bsClear;
  C.Pen.Color := RGBToColor(72, 132, 192);
  C.Ellipse(CX - 92, CY - 114, CX + 92, CY + 118);

  DrawSliderSlot(CX - 54, CY - 68, 22, Ctrl.BrowLeftUpDown, 'Brow_L');
  DrawSliderSlot(CX + 54, CY - 68, 22, Ctrl.BrowRightUpDown, 'Brow_R');
  DrawSliderSlot(CX - 135, CY - 28, 24, Ctrl.EyeBlinkLeft * 2.0 - 1.0, 'Blink_L');
  DrawSliderSlot(CX + 135, CY - 28, 24, Ctrl.EyeBlinkRight * 2.0 - 1.0, 'Blink_R');
  DrawSliderSlot(CX, CY - 6, 20, Ctrl.NoseWrinkleSneer * 2.0 - 1.0, 'Sneer');
  DrawSliderSlot(CX - 118, CY + 48, 26, Ctrl.SmileFrownLeft, 'Corner_L');
  DrawSliderSlot(CX + 118, CY + 48, 26, Ctrl.SmileFrownRight, 'Corner_R');
  DrawSliderSlot(CX, CY + 68, 26, -Ctrl.JawOpen, 'JawOpen');
  DrawSliderSlot(CX + 185, CY + 16, 30, Ctrl.MouthFunnelPucker, 'Pucker');

  { Middle section: 3-Zone Wrinkle Map Meters }
  YCursor := 312;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(248, 168, 92);
  C.TextOut(18, YCursor, 'RigLogic 3-Zone Dynamic Wrinkle Normal Masks:');
  Inc(YCursor, 22);
  C.Font.Style := [];
  for Z := Low(TMetaHumanWrinkleZone) to High(TMetaHumanWrinkleZone) do
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 38, 46);
    C.FillRect(18, YCursor + 2, 198, YCursor + 16);
    BarW := Round(FLastReport.WrinkleZoneWeights[Z] * 180);
    C.Brush.Color := RGBToColor(242, 108, 56);
    C.FillRect(18, YCursor + 2, 18 + BarW, YCursor + 16);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(222, 228, 238);
    C.TextOut(208, YCursor, Format('%s (%.0f%%)',
      [TMetaHumanRigLogicSolver.WrinkleZoneTitle(Z),
       FLastReport.WrinkleZoneWeights[Z] * 100.0]));
    Inc(YCursor, 21);
  end;

  { Bottom section: Top Active 52-FACS Action Unit Channels }
  Inc(YCursor, 8);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 228, 154);
  C.TextOut(18, YCursor, 'Active 52-ARKit / FACS Blendshape Matrix (PSD-Corrected):');
  Inc(YCursor, 22);
  C.Font.Style := [];
  Shown := 0;
  for I := 0 to MetaHumanFacsCount - 1 do
  begin
    Ch := FSolver.GetFacsChannel(I);
    if Ch.PsdCorrectedWeight < 0.12 then Continue;
    if (YCursor > H - 22) or (Shown >= 12) then Break;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(32, 36, 44);
    C.FillRect(18, YCursor + 3, 178, YCursor + 15);
    BarW := Round(Ch.PsdCorrectedWeight * 160);
    C.Brush.Color := RGBToColor(58, 206, 134);
    C.FillRect(18, YCursor + 3, 18 + BarW, YCursor + 15);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(218, 226, 238);
    C.TextOut(188, YCursor, Format('%-20s [%s]  PSD=%.2f (Raw %.2f)',
      [Ch.ArkitName, Ch.ActionUnitCode, Ch.PsdCorrectedWeight, Ch.RawWeight]));
    Inc(YCursor, 20);
    Inc(Shown);
  end;
end;

procedure TMetaHumanRigLogicForm.BtnPresetSmileClick(Sender: TObject);
begin
  FSolver.ApplyExpressionPreset(mhpkJoyfulSmile);
  RebuildHeadRig;
  RefreshView;
end;

procedure TMetaHumanRigLogicForm.BtnPresetSnarlClick(Sender: TObject);
begin
  FSolver.ApplyExpressionPreset(mhpkFierceSnarl);
  RebuildHeadRig;
  RefreshView;
end;

procedure TMetaHumanRigLogicForm.BtnPresetAstonishedClick(Sender: TObject);
begin
  FSolver.ApplyExpressionPreset(mhpkAstonishedJawOpen);
  RebuildHeadRig;
  RefreshView;
end;

procedure TMetaHumanRigLogicForm.BtnPresetVisemeOOClick(Sender: TObject);
begin
  FSolver.ApplyExpressionPreset(mhpkVisemePhonemeOO);
  RebuildHeadRig;
  RefreshView;
end;

procedure TMetaHumanRigLogicForm.BtnToggleWrinkleHeatClick(Sender: TObject);
begin
  FSolver.ShowWrinkleHeatOverlay := not FSolver.ShowWrinkleHeatOverlay;
  RebuildHeadRig;
  RefreshView;
end;

procedure TMetaHumanRigLogicForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

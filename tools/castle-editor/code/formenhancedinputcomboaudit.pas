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

{ Unreal Engine 5.5 `Enhanced Input` (`UInputTriggerCombo` &
  `UPlayerMappableKeySettings`) Chord/Combo & Keybind Conflict Auditor Studio
  (@link(TEnhancedInputComboAuditForm) — Phase 497, 217 UE Studios &
  140th MCP Milestone!). }
unit FormEnhancedInputComboAudit;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolEnhancedInputComboAudit;

type
  TEnhancedInputComboAuditModifiedCallback = procedure(const UndoComment: String) of object;

  TEnhancedInputComboAuditForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TEnhancedInputComboAuditModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAuditor: TEnhancedInputComboAuditor;
    FLastReport: TEnhancedInputComboReport;

    FLblSummary: TLabel;
    FPaintCombos: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildComboScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintComboSteps(Sender: TObject);

    procedure BtnCleanChordsClick(Sender: TObject);
    procedure BtnDualProfileClick(Sender: TObject);
    procedure BtnCollisionFailClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TEnhancedInputComboAuditModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TEnhancedInputComboAuditForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TEnhancedInputComboAuditModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAuditor := TEnhancedInputComboAuditor.Create;

  Caption := 'UE 5.5 Enhanced Input (UInputTriggerCombo) Chord & Keybind Auditor Studio (Phase 497 — 217 Studios / 140th MCP!)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildComboScene;
  RefreshView;
end;

destructor TEnhancedInputComboAuditForm.Destroy;
begin
  FreeAndNil(FAuditor);
  inherited Destroy;
end;

procedure TEnhancedInputComboAuditForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TEnhancedInputComboAuditForm.BuildUi;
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

  AddBtn('Chorded IMC Priorities (0 Collisions)', @BtnCleanChordsClick);
  AddBtn('Dual KBM + Gamepad UserSettings', @BtnDualProfileClick);
  AddBtn('Unchorded Key Shadowing (6 Collisions!)', @BtnCollisionFailClick);
  AddBtn('Copy Input Combo Audit Report', @BtnCopyReportClick);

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
    'UE 5.5 Enhanced Input (UInputTriggerCombo + UserSettings) — Combo Chains & Remap Conflict Auditor (140th MCP!)';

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

  FPaintCombos := TPaintBox.Create(Self);
  FPaintCombos.Parent := PnlCenter;
  FPaintCombos.Align := alClient;
  FPaintCombos.OnPaint := @PaintComboSteps;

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

procedure TEnhancedInputComboAuditForm.RebuildComboScene;
begin
  FLastReport := FAuditor.AuditInputCombos;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAuditor.SpawnComboChordDeckInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 1.95, 4.35),
      Vector3(0.0, -0.44, -0.90).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAuditor.SpawnComboChordDeckInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit Enhanced Input Combos');
  end;
end;

procedure TEnhancedInputComboAuditForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Combo Steps: %d | Mappable Slots: %d | Collisions: %d | Cancel Mask: %s | Gate: %s',
    [FLastReport.TotalComboSteps,
     FLastReport.MappableKeySlots,
     FLastReport.DetectedBindingCollisions,
     BoolToStr(FLastReport.CancelActionMaskClean, 'CLEAN', 'UNMASKED!'),
     BoolToStr(FLastReport.KeymapShipReady, '140th MCP SHIP READY', 'BLOCKED!')]);

  FMemoReport.Lines.Text := TEnhancedInputComboAuditor.BuildMarkdownReport(FLastReport, FAuditor);
  FPaintCombos.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TEnhancedInputComboAuditForm.PaintComboSteps(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  R: TInputComboStepAuditRow;
begin
  C := FPaintCombos.Canvas;
  W := FPaintCombos.Width;
  H := FPaintCombos.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FInputComboStepData 5 Chord & Cancel Steps:');

  for I := 0 to 4 do
  begin
    R := FAuditor.GetComboRow(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if R.StepConflictCount > 0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [IMC Prio %d]', [R.ComboStepName, R.MappingContextPriority]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('TimeToPressKey Window: %.2f s  |  ConsumeLower: %s',
      [R.TimeToPressWindowSec, BoolToStr(R.ConsumeLowerPriority, 'TRUE', 'FALSE')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Mappable Keybind Collisions: %d', [R.StepConflictCount]));

    BarW := Round(EnsureRange(1.0 - (R.StepConflictCount * 0.35), 0.20, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if R.StepConflictCount > 0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TEnhancedInputComboAuditForm.BtnCleanChordsClick(Sender: TObject);
begin
  FAuditor.Mode := eicCleanChordPrioritiesZeroConflict;
  RebuildComboScene;
  RefreshView;
end;

procedure TEnhancedInputComboAuditForm.BtnDualProfileClick(Sender: TObject);
begin
  FAuditor.Mode := eicGamepadKbmDualProfileVerified;
  RebuildComboScene;
  RefreshView;
end;

procedure TEnhancedInputComboAuditForm.BtnCollisionFailClick(Sender: TObject);
begin
  FAuditor.Mode := eicAmbiguousUnchordedKeyCollision;
  RebuildComboScene;
  RefreshView;
end;

procedure TEnhancedInputComboAuditForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `Automation Driver` (`IAutomationDriver` / `By::Id`)
  Headless Slate UI Locator & `WCAG 2.1 AA` Crawler Studio
  (@link(TAutomationDriverSlateForm) — Horizon 22 Finale: 210 UE Studios &
  133 MCP Tools, Phase 490). }
unit FormAutomationDriverSlate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAutomationDriverSlate;

type
  TAutomationDriverSlateModifiedCallback = procedure(const UndoComment: String) of object;

  TAutomationDriverSlateForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAutomationDriverSlateModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FRunner: TSlateAutomationDriverRunner;
    FLastReport: TSlateAutomationDriverReport;

    FLblSummary: TLabel;
    FPaintLocators: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildDriverScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintLocatorSteps(Sender: TObject);

    procedure BtnByIdSemanticPassClick(Sender: TObject);
    procedure BtnGamepadFocusAuditClick(Sender: TObject);
    procedure BtnFocusTrapFailClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAutomationDriverSlateModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAutomationDriverSlateForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAutomationDriverSlateModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FRunner := TSlateAutomationDriverRunner.Create;

  Caption := 'UE 5.5 Automation Driver (IAutomationDriver / By::Id) Slate UI & WCAG Studio (Phase 490 — 210 UE Studios Milestone!)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildDriverScene;
  RefreshView;
end;

destructor TAutomationDriverSlateForm.Destroy;
begin
  FreeAndNil(FRunner);
  inherited Destroy;
end;

procedure TAutomationDriverSlateForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAutomationDriverSlateForm.BuildUi;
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

  AddBtn('By::Id + WCAG 7.8:1 PASS (210 Studios)', @BtnByIdSemanticPassClick);
  AddBtn('Gamepad Chord + Focus Cycle PASS', @BtnGamepadFocusAuditClick);
  AddBtn('Fragile Pixel + Focus Trap BLOCKED', @BtnFocusTrapFailClick);
  AddBtn('Copy Automation Driver Report', @BtnCopyReportClick);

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
    'UE 5.5 Automation Driver (IAutomationDriver) — Headless By::Id Slate UI Locators & WCAG 2.1 AA Crawler (210 Studios!)';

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

  FPaintLocators := TPaintBox.Create(Self);
  FPaintLocators.Parent := PnlCenter;
  FPaintLocators.Align := alClient;
  FPaintLocators.OnPaint := @PaintLocatorSteps;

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

procedure TAutomationDriverSlateForm.RebuildDriverScene;
begin
  FLastReport := FRunner.RunAutomationSpec;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FRunner.SpawnSlateWidgetAuditTreeInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.55, 0.55, 5.25),
      Vector3(-0.10, -0.10, -0.99).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FRunner.SpawnSlateWidgetAuditTreeInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Run Slate Automation Driver Spec');
  end;
end;

procedure TAutomationDriverSlateForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Steps: %d / %d | Focus Traps: %d | Min WCAG Contrast: %.2f : 1 | Gate: %s',
    [FLastReport.PassedSteps,
     FLastReport.ExecutedSteps,
     FLastReport.FocusTrapViolations,
     FLastReport.MinWcagContrastRatio,
     BoolToStr(FLastReport.SuiteGatePassed, '210 STUDIOS MILESTONE GREEN', 'BLOCKED (TRAP / CONTRAST)')]);

  FMemoReport.Lines.Text := TSlateAutomationDriverRunner.BuildMarkdownReport(FLastReport, FRunner);
  FPaintLocators.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAutomationDriverSlateForm.PaintLocatorSteps(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TSlateLocatorStepResult;
begin
  C := FPaintLocators.Canvas;
  W := FPaintLocators.Width;
  H := FPaintLocators.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'IAutomationDriver By::Id & WCAG 2.1 AA Steps:');

  for I := 0 to 4 do
  begin
    S := FRunner.GetLocatorStep(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if S.FocusTrapDetected then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, S.StepLocator);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Matched: %d Widget  |  WCAG Contrast: %.2f : 1',
      [S.ResolvedElements, S.ContrastRatioLuminance]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Focus Trap: %s  |  Action Latency: %.2f ms',
      [BoolToStr(S.FocusTrapDetected, 'TRAP DETECTED!', '0 (Clean)'), S.StepDurationMs]));

    BarW := Round(EnsureRange(S.ContrastRatioLuminance / 11.0, 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if S.FocusTrapDetected then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TAutomationDriverSlateForm.BtnByIdSemanticPassClick(Sender: TObject);
begin
  FRunner.Spec := sadSemanticByIdAndWcagPass;
  RebuildDriverScene;
  RefreshView;
end;

procedure TAutomationDriverSlateForm.BtnGamepadFocusAuditClick(Sender: TObject);
begin
  FRunner.Spec := sadGamepadChordFocusCycleAudit;
  RebuildDriverScene;
  RefreshView;
end;

procedure TAutomationDriverSlateForm.BtnFocusTrapFailClick(Sender: TObject);
begin
  FRunner.Spec := sadFragilePixelCoordAndFocusTrapFail;
  RebuildDriverScene;
  RefreshView;
end;

procedure TAutomationDriverSlateForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `CommonLoadingScreen` (`ULoadingScreenManager`) & Slate
  Movie-Thread Holdout Blocker Studio (@link(TCommonLoadingScreenForm) —
  Phase 486, 206 UE Studios). }
unit FormCommonLoadingScreen;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolCommonLoadingScreen;

type
  TCommonLoadingScreenModifiedCallback = procedure(const UndoComment: String) of object;

  TCommonLoadingScreenForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TCommonLoadingScreenModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FOrch: TCommonLoadingScreenOrchestrator;
    FLastReport: TCommonLoadingScreenReport;

    FLblSummary: TLabel;
    FPaintBlockers: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildLoadScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintLoadingBlockerChecklist(Sender: TObject);

    procedure BtnFullHoldoutClick(Sender: TObject);
    procedure BtnSkipWarmupClick(Sender: TObject);
    procedure BtnPrematureFadeClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TCommonLoadingScreenModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TCommonLoadingScreenForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TCommonLoadingScreenModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOrch := TCommonLoadingScreenOrchestrator.Create;

  Caption := 'UE 5.5 CommonLoadingScreen & Slate Movie-Thread Holdout Studio (Phase 486 — 206 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildLoadScene;
  RefreshView;
end;

destructor TCommonLoadingScreenForm.Destroy;
begin
  FreeAndNil(FOrch);
  inherited Destroy;
end;

procedure TCommonLoadingScreenForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TCommonLoadingScreenForm.BuildUi;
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

  AddBtn('Full Gate + 0.25s Holdout (0 Pop-In)', @BtnFullHoldoutClick);
  AddBtn('Skip PSO/Mip Gate (18 Blurry Mips)', @BtnSkipWarmupClick);
  AddBtn('Premature Curtain Drop (89.4 ms Hitch!)', @BtnPrematureFadeClick);
  AddBtn('Copy CommonLoadingScreen Report', @BtnCopyReportClick);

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
    'UE 5.5 CommonLoadingScreen (ULoadingScreenManager) — ILoadingProcessInterface & 60Hz IGameMoviePlayer';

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

  FPaintBlockers := TPaintBox.Create(Self);
  FPaintBlockers.Parent := PnlCenter;
  FPaintBlockers.Align := alClient;
  FPaintBlockers.OnPaint := @PaintLoadingBlockerChecklist;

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

procedure TCommonLoadingScreenForm.RebuildLoadScene;
begin
  FLastReport := FOrch.OrchestrateLoadingTransition;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FOrch.SpawnLoadingPortalInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 0.85, 4.95),
      Vector3(-0.08, -0.16, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FOrch.SpawnLoadingPortalInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Orchestrate CommonLoadingScreen Holdout');
  end;
end;

procedure TCommonLoadingScreenForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'MovieThread: %d Hz | Hold: %.2f s | Pop-In Assets: %d | Post-Fade First Frame: %.1f ms',
    [FLastReport.SlateMovieThreadHz,
     FLastReport.TotalTransitionTimeSec,
     FLastReport.UnstreamedMipPopInCount,
     FLastReport.FirstFrameHitchAfterFadeMs]);

  FMemoReport.Lines.Text := TCommonLoadingScreenOrchestrator.BuildMarkdownReport(FLastReport, FOrch);
  FPaintBlockers.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TCommonLoadingScreenForm.PaintLoadingBlockerChecklist(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  B: TLoadingProcessBlockerState;
begin
  C := FPaintBlockers.Canvas;
  W := FPaintBlockers.Width;
  H := FPaintBlockers.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'ILoadingProcessInterface 5-Subsystem Curtain Blockers:');

  for I := 0 to 4 do
  begin
    B := FOrch.GetBlockerState(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if B.IsBlockingDismissal then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%.0f%% | %.2f s]',
      [B.SubsystemName, B.CompletionPct, B.HoldTimeSec]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, 'Reason: ' + B.BlockerReason);

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, 'ShouldShowLoadingScreen: ' +
      BoolToStr(B.IsBlockingDismissal, 'TRUE (UNREADY POP-IN!)', 'FALSE (READY TO REVEAL)'));

    BarW := Round(EnsureRange(B.CompletionPct / 100.0, 0.14, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if B.IsBlockingDismissal then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(78, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TCommonLoadingScreenForm.BtnFullHoldoutClick(Sender: TObject);
begin
  FOrch.Policy := clhAllSubsystemsReadyPlusHoldout;
  RebuildLoadScene;
  RefreshView;
end;

procedure TCommonLoadingScreenForm.BtnSkipWarmupClick(Sender: TObject);
begin
  FOrch.Policy := clhSkipShaderAndTextureWarmup;
  RebuildLoadScene;
  RefreshView;
end;

procedure TCommonLoadingScreenForm.BtnPrematureFadeClick(Sender: TObject);
begin
  FOrch.Policy := clhPrematureMapLoadCameraPopIn;
  RebuildLoadScene;
  RefreshView;
end;

procedure TCommonLoadingScreenForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

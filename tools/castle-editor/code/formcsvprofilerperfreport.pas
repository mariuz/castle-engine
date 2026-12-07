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

{ Unreal Engine 5.5 `CSV Profiler` (`FCsvProfiler`) & `PerfReportTool`
  Percentile Regression Diff & **Historic 200-UE-Studio Milestone** Studio
  (@link(TCsvProfilerPerfReportForm) — Phase 480, **200 UE Studios**). }
unit FormCsvProfilerPerfReport;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolCsvProfilerPerfReport;

type
  TCsvProfilerPerfReportModifiedCallback = procedure(const UndoComment: String) of object;

  TCsvProfilerPerfReportForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TCsvProfilerPerfReportModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FGate: TCsvProfilerPerfReportGate;
    FLastReport: TCsvProfilerPerfReport;

    FLblSummary: TLabel;
    FPaintCsv: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCsvScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPerfReportPercentiles(Sender: TObject);

    procedure BtnCl200GreenClick(Sender: TObject);
    procedure BtnRhiWarningClick(Sender: TObject);
    procedure BtnRegressedBlockedClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TCsvProfilerPerfReportModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TCsvProfilerPerfReportForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TCsvProfilerPerfReportModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FGate := TCsvProfilerPerfReportGate.Create;

  Caption := 'UE 5.5 CSV Profiler & PerfReportTool Regression Gate Studio (Phase 480 — 200 UE Studios Milestone!)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCsvScene;
  RefreshView;
end;

destructor TCsvProfilerPerfReportForm.Destroy;
begin
  FreeAndNil(FGate);
  inherited Destroy;
end;

procedure TCsvProfilerPerfReportForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TCsvProfilerPerfReportForm.BuildUi;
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

  AddBtn('CL#480200 Green Gate (P99 14.82 ms)', @BtnCl200GreenClick);
  AddBtn('Borderline RHI Spike (P99 16.45 ms)', @BtnRhiWarningClick);
  AddBtn('Regressed Hitch (P99 26.80 ms — BLOCK!)', @BtnRegressedBlockedClick);
  AddBtn('Copy PerfReportTool Audit', @BtnCopyReportClick);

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
    'UE 5.5 CSV Profiler (FCsvProfiler) & PerfReportTool — 3,600-Frame P50/P95/P99 Gate (200 UE Studios Milestone!)';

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

  FPaintCsv := TPaintBox.Create(Self);
  FPaintCsv.Parent := PnlCenter;
  FPaintCsv.Align := alClient;
  FPaintCsv.OnPaint := @PaintPerfReportPercentiles;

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

procedure TCsvProfilerPerfReportForm.RebuildCsvScene;
begin
  FLastReport := FGate.AuditCsvPerfCapture;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FGate.SpawnPerfTelemetryBarsInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.10, 2.25, 5.35),
      Vector3(-0.48, -0.34, -0.81).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FGate.SpawnPerfTelemetryBarsInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit CSV Profiler PerfReportTool Gate');
  end;
end;

procedure TCsvProfilerPerfReportForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Gate: %s | 3,600 Frames | P50: %.2f ms | P95: %.2f ms | P99: %.2f ms (Budget 16.67 ms) | Missed VSync: %d',
    [BoolToStr(FLastReport.GatePassed, 'PASS (200 Studios!)', 'BLOCKED!'),
     FLastReport.CandidateFrameP50Ms,
     FLastReport.CandidateFrameP95Ms,
     FLastReport.CandidateFrameP99Ms,
     FLastReport.MissedVSyncFrames]);

  FMemoReport.Lines.Text := TCsvProfilerPerfReportGate.BuildMarkdownReport(FLastReport, FGate);
  FPaintCsv.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TCsvProfilerPerfReportForm.PaintPerfReportPercentiles(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarP50, BarP99, BudgetX, I: Integer;
  T: TCsvThreadPercentileTrack;
  DeltaSign: String;
begin
  C := FPaintCsv.Canvas;
  W := FPaintCsv.Width;
  H := FPaintCsv.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'PerfReportTool P50 / P95 / P99 Diff vs 16.67 ms VSync:');

  BudgetX := 26 + Round((16.67 / 28.0) * (W - 60));

  for I := 0 to 4 do
  begin
    T := FGate.GetPercentileTrack(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if T.CandidateP99Ms > 16.67 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(84, 198, 142);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    if T.RegressionDeltaPct >= 0.0 then DeltaSign := '+' else DeltaSign := '';

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 8, Format('%s  [Delta %s%.1f%% vs Base]',
      [T.StatTrackName, DeltaSign, T.RegressionDeltaPct]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 30, Format('P50: %.2f ms | P95: %.2f ms | P99: %.2f ms (Base %.2f ms)',
      [T.CandidateP50Ms, T.CandidateP95Ms, T.CandidateP99Ms, T.BaselineP99Ms]));

    BarP99 := Round(EnsureRange(T.CandidateP99Ms / 28.0, 0.08, 1.0) * (W - 60));
    BarP50 := Round(EnsureRange(T.CandidateP50Ms / 28.0, 0.06, 1.0) * (W - 60));

    C.Brush.Style := bsSolid;
    if T.CandidateP99Ms > 16.67 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 198, 142);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 58, 26 + BarP99, RowTop + 72);

    C.Brush.Color := RGBToColor(78, 196, 248);
    C.Rectangle(26, RowTop + 76, 26 + BarP50, RowTop + 88);

    { Gold 16.67 ms 60Hz VSync budget marker }
    C.Pen.Style := psSolid;
    C.Pen.Color := RGBToColor(248, 202, 72);
    C.Line(BudgetX, RowTop + 52, BudgetX, RowTop + 92);
  end;
end;

procedure TCsvProfilerPerfReportForm.BtnCl200GreenClick(Sender: TObject);
begin
  FGate.Run := cprOptimizedCl200GreenGate;
  RebuildCsvScene;
  RefreshView;
end;

procedure TCsvProfilerPerfReportForm.BtnRhiWarningClick(Sender: TObject);
begin
  FGate.Run := cprMinorRhiSpikeWarning;
  RebuildCsvScene;
  RefreshView;
end;

procedure TCsvProfilerPerfReportForm.BtnRegressedBlockedClick(Sender: TObject);
begin
  FGate.Run := cprRegressedPsoHitchBlocked;
  RebuildCsvScene;
  RefreshView;
end;

procedure TCsvProfilerPerfReportForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

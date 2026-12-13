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

{ Unreal Engine 5.5 `TaskGraph` & `LowLevelTasks::FScheduler` Worker-Thread
  Critical-Path & Work-Stealing Profiler Studio
  (@link(TTaskGraphSchedulerProfForm) — Phase 499, 219 UE Studios). }
unit FormTaskGraphSchedulerProf;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolTaskGraphSchedulerProf;

type
  TTaskGraphSchedulerProfModifiedCallback = procedure(const UndoComment: String) of object;

  TTaskGraphSchedulerProfForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TTaskGraphSchedulerProfModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FProfiler: TTaskGraphSchedulerProfiler;
    FLastReport: TTaskGraphSchedulerReport;

    FLblSummary: TLabel;
    FPaintDag: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildDagScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWorkerLanes(Sender: TObject);

    procedure BtnWorkStealingClick(Sender: TObject);
    procedure BtnNoRetractionClick(Sender: TObject);
    procedure BtnLegacyContentionClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TTaskGraphSchedulerProfModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TTaskGraphSchedulerProfForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TTaskGraphSchedulerProfModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FProfiler := TTaskGraphSchedulerProfiler.Create;

  Caption := 'UE 5.5 TaskGraph & LowLevelTasks::FScheduler Critical-Path Profiler Studio (Phase 499 — 219 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildDagScene;
  RefreshView;
end;

destructor TTaskGraphSchedulerProfForm.Destroy;
begin
  FreeAndNil(FProfiler);
  inherited Destroy;
end;

procedure TTaskGraphSchedulerProfForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TTaskGraphSchedulerProfForm.BuildUi;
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

  AddBtn('FScheduler Work-Stealing (2.14 ms)', @BtnWorkStealingClick);
  AddBtn('Pool Without Retraction (3.48 ms)', @BtnNoRetractionClick);
  AddBtn('Global Queue Mutex (11.8 ms Stall!)', @BtnLegacyContentionClick);
  AddBtn('Copy TaskGraph Scheduler Report', @BtnCopyReportClick);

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
    'UE 5.5 TaskGraph (UE::Tasks::Launch + LowLevelTasks::FScheduler) — Local Deque Work-Stealing & Critical Path';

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

  FPaintDag := TPaintBox.Create(Self);
  FPaintDag.Parent := PnlCenter;
  FPaintDag.Align := alClient;
  FPaintDag.OnPaint := @PaintWorkerLanes;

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

procedure TTaskGraphSchedulerProfForm.RebuildDagScene;
begin
  FLastReport := FProfiler.EvaluateScheduler;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FProfiler.SpawnWorkerGanttDagInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.25, 0.55, 5.35),
      Vector3(-0.05, -0.10, -0.99).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FProfiler.SpawnWorkerGanttDagInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Profile TaskGraph Scheduler DAG');
  end;
end;

procedure TTaskGraphSchedulerProfForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Workers: %d | Tasks: %d/f | Critical Path: %.2f ms | Worker Util: %.1f%% | BusyWait: %s',
    [FLastReport.WorkerThreadCount,
     FLastReport.TotalDispatchedTasks,
     FLastReport.FrameCriticalPathMs,
     FLastReport.WorkerUtilizationPct,
     BoolToStr(FLastReport.BusyWaitContentionFree, 'ZERO CONTENTION', 'STARVATION STALL!')]);

  FMemoReport.Lines.Text := TTaskGraphSchedulerProfiler.BuildMarkdownReport(FLastReport, FProfiler);
  FPaintDag.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TTaskGraphSchedulerProfForm.PaintWorkerLanes(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  L: TTaskGraphWorkerLaneMetric;
begin
  C := FPaintDag.Canvas;
  W := FPaintDag.Width;
  H := FPaintDag.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'LowLevelTasks::FScheduler 5 Worker Deque Swimlanes:');

  for I := 0 to 4 do
  begin
    L := FProfiler.GetWorkerLane(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not L.ZeroDeadlockRetraction then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Tasks]', [L.WorkerLaneName, L.ExecutedTasksCount]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Local LIFO + Steal Efficiency: %.1f%%  |  Retract: %s',
      [L.WorkStealHitsPct, BoolToStr(L.ZeroDeadlockRetraction, 'Inline Safe', 'Blocked!')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Critical-Path Wait Stall: %.2f ms', [L.CriticalPathWaitMs]));

    BarW := Round(EnsureRange(L.WorkStealHitsPct / 100.0, 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not L.ZeroDeadlockRetraction then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TTaskGraphSchedulerProfForm.BtnWorkStealingClick(Sender: TObject);
begin
  FProfiler.Mode := tgsLowLevelTasksWorkStealingInline;
  RebuildDagScene;
  RefreshView;
end;

procedure TTaskGraphSchedulerProfForm.BtnNoRetractionClick(Sender: TObject);
begin
  FProfiler.Mode := tgsStandardWorkerPoolNoInline;
  RebuildDagScene;
  RefreshView;
end;

procedure TTaskGraphSchedulerProfForm.BtnLegacyContentionClick(Sender: TObject);
begin
  FProfiler.Mode := tgsLegacyGlobalQueueMutexContention;
  RebuildDagScene;
  RefreshView;
end;

procedure TTaskGraphSchedulerProfForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

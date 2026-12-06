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

{ Unreal Engine 5.5 `AnimNext` (`UAnimNextModule`, `UAnimNextWorkspace` &
  `FAnimNextSchedule`) Data-Oriented Worker-Thread Pose Schedule Studio
  (@link(TAnimNextScheduleForm) — Phase 457, **100th MCP Tool Milestone**). }
unit FormAnimNextSchedule;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAnimNextSchedule;

type
  TAnimNextModifiedCallback = procedure(const UndoComment: String) of object;

  TAnimNextScheduleForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAnimNextModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FExec: TAnimNextScheduleExecutor;
    FLastReport: TAnimNextScheduleReport;

    FLblSummary: TLabel;
    FPaintAnimNext: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildAnimNextScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWorkerScheduleLanes(Sender: TObject);

    procedure BtnParallel8WorkerClick(Sender: TObject);
    procedure BtnLodSubsetClick(Sender: TObject);
    procedure BtnLegacyMainThreadClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAnimNextModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAnimNextScheduleForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAnimNextModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FExec := TAnimNextScheduleExecutor.Create;

  Caption := 'UE 5.5 AnimNext (UAnimNextModule & FAnimNextSchedule) Studio — 100 MCP Tools (Phase 457)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildAnimNextScene;
  RefreshView;
end;

destructor TAnimNextScheduleForm.Destroy;
begin
  FreeAndNil(FExec);
  inherited Destroy;
end;

procedure TAnimNextScheduleForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAnimNextScheduleForm.BuildUi;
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

  AddBtn('8-Worker Parallel Schedule', @BtnParallel8WorkerClick);
  AddBtn('FLODPoseStack LOD2 Subset', @BtnLodSubsetClick);
  AddBtn('Legacy GameThread Serial', @BtnLegacyMainThreadClick);
  AddBtn('Copy AnimNext Report', @BtnCopyReportClick);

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
    'UE 5.5 AnimNext (UAnimNextWorkspace + FAnimNextSchedule) — Worker-Thread FDecorator DAG + 100th MCP Tool';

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

  FPaintAnimNext := TPaintBox.Create(Self);
  FPaintAnimNext.Parent := PnlCenter;
  FPaintAnimNext.Align := alClient;
  FPaintAnimNext.OnPaint := @PaintWorkerScheduleLanes;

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

procedure TAnimNextScheduleForm.RebuildAnimNextScene;
begin
  FLastReport := FExec.ExecuteAnimNextSchedule;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FExec.SpawnAnimNextWorkerStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.45, 3.35, 4.95),
      Vector3(-0.50, -0.46, -0.73).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FExec.SpawnAnimNextWorkerStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Execute AnimNext Pose Schedule');
  end;
end;

procedure TAnimNextScheduleForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'GameThread: %.2f ms (%.1f%% Saved) | Wall: %.2f ms | Workers: %d | Rigs: %d',
    [FLastReport.GameThreadOverheadMs,
     FLastReport.GameThreadSavedPct,
     FLastReport.ParallelWallClockMs,
     FLastReport.WorkerThreadsActive,
     FLastReport.EvaluatedRigCount]);

  FMemoReport.Lines.Text :=
    TAnimNextScheduleExecutor.BuildMarkdownReport(FLastReport, FExec);
  FPaintAnimNext.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAnimNextScheduleForm.PaintWorkerScheduleLanes(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  T: TAnimNextTaskStage;
begin
  C := FPaintAnimNext.Canvas;
  W := FPaintAnimNext.Width;
  H := FPaintAnimNext.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'FAnimNextSchedule Worker-Thread FDecorator Task Graph:');
  Inc(YCursor, 28);

  for I := 0 to 5 do
  begin
    T := FExec.GetTaskStage(I);
    C.Brush.Style := bsSolid;
    if not T.RunsOffGameThread then
    begin
      C.Brush.Color := RGBToColor(54, 24, 28);
      C.Pen.Color := RGBToColor(248, 82, 86);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 186, 248);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 90);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('[Stage %d]  %s', [I, T.TaskName]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, T.DecoratorStackDesc);
    C.TextOut(28, YCursor + 46, Format('Thread: %s  |  Duration: %.0f us',
      [BoolToStr(T.RunsOffGameThread, Format('TaskGraph Worker #%d', [T.WorkerThreadSlot]), 'GameThread (Blocking!)'),
       T.TaskDurationUs]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 68, W - 32, YCursor + 80);
    BarW := Round(EnsureRange(T.TaskDurationUs / 220.0, 0.08, 1.0) * (W - 60));
    if not T.RunsOffGameThread then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 68, 28 + BarW, YCursor + 80);

    Inc(YCursor, 100);
  end;
end;

procedure TAnimNextScheduleForm.BtnParallel8WorkerClick(Sender: TObject);
begin
  FExec.Preset := anspWorkerThread8CoreParallel;
  RebuildAnimNextScene;
  RefreshView;
end;

procedure TAnimNextScheduleForm.BtnLodSubsetClick(Sender: TObject);
begin
  FExec.Preset := anspLodBoneSubsetHalfRate;
  RebuildAnimNextScene;
  RefreshView;
end;

procedure TAnimNextScheduleForm.BtnLegacyMainThreadClick(Sender: TObject);
begin
  FExec.Preset := anspLegacyMainThreadBottleneck;
  RebuildAnimNextScene;
  RefreshView;
end;

procedure TAnimNextScheduleForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

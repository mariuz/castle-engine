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

{ Unreal Engine 5.5 `Rewind Debugger` (`SRewindDebugger` / `IRewindDebugger`)
  Multi-Track Animation, Inertialization & `PoseSearch` Insights Scrubber Studio
  (@link(TRewindDebuggerTraceForm) — Phase 464, 184 UE Studios). }
unit FormRewindDebuggerTrace;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolRewindDebuggerTrace;

type
  TRewindDebuggerTraceModifiedCallback = procedure(const UndoComment: String) of object;

  TRewindDebuggerTraceForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TRewindDebuggerTraceModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FTrace: TRewindDebuggerAnimTrace;
    FLastReport: TRewindDebuggerTraceReport;

    FLblSummary: TLabel;
    FPaintTimeline: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPoseScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRewindTracks(Sender: TObject);

    procedure BtnInertialSmoothClick(Sender: TObject);
    procedure BtnRawPopFrame142Click(Sender: TObject);
    procedure BtnPoseSearchPivotClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TRewindDebuggerTraceModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TRewindDebuggerTraceForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TRewindDebuggerTraceModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FTrace := TRewindDebuggerAnimTrace.Create;

  Caption := 'UE 5.5 Rewind Debugger Multi-Track Animation & PoseSearch Studio (SRewindDebugger — Phase 464)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPoseScene;
  RefreshView;
end;

destructor TRewindDebuggerTraceForm.Destroy;
begin
  FreeAndNil(FTrace);
  inherited Destroy;
end;

procedure TRewindDebuggerTraceForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TRewindDebuggerTraceForm.BuildUi;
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

  AddBtn('Frame 148: Inertialized Blend (0 Pops)', @BtnInertialSmoothClick);
  AddBtn('Frame 142: Catch Pose-Pop Anomaly!', @BtnRawPopFrame142Click);
  AddBtn('Frame 210: PoseSearch 180 Pivot', @BtnPoseSearchPivotClick);
  AddBtn('Copy Rewind Trace Report', @BtnCopyReportClick);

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
    'UE 5.5 Rewind Debugger (SRewindDebugger) — Frame-Accurate AnimInstance, Inertialization + PoseSearch Trace';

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

  FPaintTimeline := TPaintBox.Create(Self);
  FPaintTimeline.Parent := PnlCenter;
  FPaintTimeline.Align := alClient;
  FPaintTimeline.OnPaint := @PaintRewindTracks;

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

procedure TRewindDebuggerTraceForm.RebuildPoseScene;
begin
  FLastReport := FTrace.ScrubTraceFrame;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FTrace.SpawnScrubbedPoseInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.60, 2.05, 4.55),
      Vector3(-0.12, -0.20, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FTrace.SpawnScrubbedPoseInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Scrub Rewind Debugger Animation Trace');
  end;
end;

procedure TRewindDebuggerTraceForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Playhead: Frame %d (%.2fs) | Max Vel: %.1f deg/f | PoseSearch Cost: %.2f | Pops: %d',
    [FLastReport.ScrubFrameIndex,
     FLastReport.ScrubTimeSec,
     FLastReport.MaxBoneAngularVelDegFrame,
     FLastReport.PoseSearchDbCost,
     FLastReport.DetectedPopAnomalies]);

  FMemoReport.Lines.Text :=
    TRewindDebuggerAnimTrace.BuildMarkdownReport(FLastReport, FTrace);
  FPaintTimeline.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TRewindDebuggerTraceForm.PaintRewindTracks(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, PlayX, YCursor: Integer;
  T: TRewindDebuggerTrackRow;
begin
  C := FPaintTimeline.Canvas;
  W := FPaintTimeline.Width;
  H := FPaintTimeline.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'SRewindDebugger Synchronized TraceServices Tracks:');
  Inc(YCursor, 28);

  PlayX := 28 + Round((FLastReport.ScrubFrameIndex / 300.0) * (W - 60));

  for I := 0 to 5 do
  begin
    T := FTrace.GetTrackRow(I);
    C.Brush.Style := bsSolid;
    if T.PopAnomalyFlag then
    begin
      C.Brush.Color := RGBToColor(58, 24, 28);
      C.Pen.Color := RGBToColor(248, 84, 88);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 174, 242);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 90);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  [%s]', [T.TrackLabel, T.ProviderKind]));

    C.Font.Style := [];
    if T.PopAnomalyFlag then
      C.Font.Color := RGBToColor(252, 134, 134)
    else
      C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, T.ActiveValueDesc);
    C.TextOut(28, YCursor + 46, Format('Scrub Frame: %d / 300  |  Weight / Activity: %.0f%%',
      [FLastReport.ScrubFrameIndex, T.NormalizedHeat * 100.0]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 68, W - 32, YCursor + 80);
    BarW := Round(EnsureRange(T.NormalizedHeat, 0.05, 1.0) * (W - 60));
    if T.PopAnomalyFlag then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 68, 28 + BarW, YCursor + 80);

    { Playhead needle }
    C.Brush.Color := RGBToColor(255, 224, 92);
    C.FillRect(PlayX - 1, YCursor + 64, PlayX + 2, YCursor + 84);

    Inc(YCursor, 100);
  end;
end;

procedure TRewindDebuggerTraceForm.BtnInertialSmoothClick(Sender: TObject);
begin
  FTrace.Bookmark := rsbInertializationSmoothBlend;
  RebuildPoseScene;
  RefreshView;
end;

procedure TRewindDebuggerTraceForm.BtnRawPopFrame142Click(Sender: TObject);
begin
  FTrace.Bookmark := rsbRawSnapPopAnomalyFrame142;
  RebuildPoseScene;
  RefreshView;
end;

procedure TRewindDebuggerTraceForm.BtnPoseSearchPivotClick(Sender: TObject);
begin
  FTrace.Bookmark := rsbPoseSearchPivotMatchFrame210;
  RebuildPoseScene;
  RefreshView;
end;

procedure TRewindDebuggerTraceForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

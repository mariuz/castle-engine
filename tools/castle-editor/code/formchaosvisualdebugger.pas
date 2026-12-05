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

{ Unreal Engine 5.5 Chaos Visual Debugger (`CVD`) Frame Scrubber, Contact
  Manifolds & Scene Query Studio (@link(TChaosVisualDebuggerForm) —
  `SChaosVDMainTab` Parity, Phase 414). }
unit FormChaosVisualDebugger;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosVisualDebugger;

type
  TChaosVisualDebuggerModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosVisualDebuggerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosVisualDebuggerModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FCvd: TChaosVisualDebuggerRecorder;
    FLastSummary: TCvdTraceSummaryReport;

    FLblSummary: TLabel;
    FPaintCvd: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure ScrubToFrame(const AFrameIdx: Integer);
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCvdTimelineAndManifolds(Sender: TObject);
    procedure PaintCvdMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);

    procedure BtnScrubPreImpactClick(Sender: TObject);
    procedure BtnScrubImpactClick(Sender: TObject);
    procedure BtnStepNextFrameClick(Sender: TObject);
    procedure BtnScrubSettledClick(Sender: TObject);
    procedure BtnToggleOverlaysClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosVisualDebuggerModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosVisualDebuggerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosVisualDebuggerModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FCvd := TChaosVisualDebuggerRecorder.Create;

  Caption := 'UE 5.5 Chaos Visual Debugger (CVD) — Solver Timeline, Contact Manifolds & Scene Queries (Phase 414)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  ScrubToFrame(15);
end;

destructor TChaosVisualDebuggerForm.Destroy;
begin
  FreeAndNil(FCvd);
  inherited Destroy;
end;

procedure TChaosVisualDebuggerForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosVisualDebuggerForm.BuildUi;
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

  AddBtn('Pre-Impact (F08)', @BtnScrubPreImpactClick);
  AddBtn('Impact Peak (F15)', @BtnScrubImpactClick);
  AddBtn('Step +1 Frame', @BtnStepNextFrameClick);
  AddBtn('Settled Sleep (F52)', @BtnScrubSettledClick);
  AddBtn('Toggle SQ / Impulses', @BtnToggleOverlaysClick);
  AddBtn('Copy CVD Report', @BtnCopyReportClick);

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
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 Chaos Visual Debugger (CVD) — PBDRigids Evolution Timeline, Awake/Sleeping Islands, Contact Impulses & SQ Traces';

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

  FPaintCvd := TPaintBox.Create(Self);
  FPaintCvd.Parent := PnlCenter;
  FPaintCvd.Align := alClient;
  FPaintCvd.OnPaint := @PaintCvdTimelineAndManifolds;
  FPaintCvd.OnMouseDown := @PaintCvdMouseDown;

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

procedure TChaosVisualDebuggerForm.ScrubToFrame(const AFrameIdx: Integer);
begin
  FLastSummary := FCvd.InspectFrame(AFrameIdx);

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FCvd.SpawnFrameVisualizerInDesign(FLastSummary.InspectedFrameIndex,
      FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.4, 3.1, 5.4),
      Vector3(-0.46, -0.34, -0.82).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FCvd.SpawnFrameVisualizerInDesign(FLastSummary.InspectedFrameIndex,
      FDesignRoot, FDesignOwner);
    NotifyModified('Scrub Chaos Visual Debugger Frame');
  end;

  RefreshView;
end;

procedure TChaosVisualDebuggerForm.RefreshView;
var
  Snap: TCvdFrameSnapshot;
begin
  Snap := FCvd.GetFrameSnapshot(FLastSummary.InspectedFrameIndex);
  FLblSummary.Caption := Format(
    'Frame #%d/%d (%.3fs | %.2fms) | Awake: %d (%d Isl) | Sleeping: %d (%d Isl) | Contacts: %d (Peak %.1f Ns) | SQ Hits: %d/%d',
    [FLastSummary.InspectedFrameIndex,
     FLastSummary.RecordedFrameCount - 1,
     FLastSummary.InspectedSimTimeSec,
     FLastSummary.InspectedSolverStepMs,
     FLastSummary.AwakeBodyCount,
     FLastSummary.ActiveIslandCount,
     FLastSummary.SleepingBodyCount,
     FLastSummary.SleepingIslandCount,
     FLastSummary.ContactManifoldCount,
     FLastSummary.PeakNormalImpulseNs,
     FLastSummary.BlockingQueryHitCount,
     FLastSummary.SceneQueryCount]);

  FMemoReport.Lines.Text :=
    TChaosVisualDebuggerRecorder.BuildMarkdownReport(FLastSummary, Snap);
  FPaintCvd.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosVisualDebuggerForm.PaintCvdMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  TrackL, TrackW, ChosenF: Integer;
begin
  TrackL := 20;
  TrackW := Max(60, FPaintCvd.Width - 40);
  if (Y >= 34) and (Y <= 185) and (FCvd.FrameCount > 1) then
  begin
    ChosenF := Round(((X - TrackL) / TrackW) * (FCvd.FrameCount - 1));
    ScrubToFrame(EnsureRange(ChosenF, 0, FCvd.FrameCount - 1));
  end;
end;

procedure TChaosVisualDebuggerForm.PaintCvdTimelineAndManifolds(Sender: TObject);
var
  C: TCanvas;
  W, H, TrackL, TrackW, BarW, F, TotalF, X0, BarH, CurX, YCursor: Integer;
  Snap, CurSnap: TCvdFrameSnapshot;
  B: Integer;
  BadgeCol: TColor;
begin
  C := FPaintCvd.Canvas;
  W := FPaintCvd.Width;
  H := FPaintCvd.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  TotalF := FCvd.FrameCount;
  if TotalF <= 0 then Exit;
  CurSnap := FCvd.GetFrameSnapshot(FLastSummary.InspectedFrameIndex);

  TrackL := 20;
  TrackW := Max(120, W - 40);

  { Section 1: 60-Frame Solver Impulse & Awake-Island Timeline Scrubber }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.Brush.Style := bsClear;
  C.TextOut(TrackL, 10, 'CVD Solver Evolution Timeline (Click Any Frame to Scrub):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(26, 29, 36);
  C.Pen.Color := RGBToColor(58, 64, 78);
  C.Rectangle(TrackL, 34, TrackL + TrackW, 178);

  BarW := Max(3, TrackW div TotalF - 1);
  for F := 0 to TotalF - 1 do
  begin
    Snap := FCvd.GetFrameSnapshot(F);
    X0 := TrackL + Round((F / Max(1, TotalF - 1)) * (TrackW - BarW - 4)) + 2;

    { Bottom stacked bar: Awake bodies (amber) vs Sleeping bodies (royal blue) }
    BarH := Round((Snap.SleepingBodyCount / 10.0) * 44);
    C.Brush.Color := RGBToColor(54, 104, 216);
    C.FillRect(X0, 174 - BarH, X0 + BarW, 174);

    C.Brush.Color := RGBToColor(238, 134, 44);
    C.FillRect(X0, 174 - BarH - Round((Snap.AwakeBodyCount / 10.0) * 44), X0 + BarW, 174 - BarH);

    { Upper impulse spike trace (lime/emerald) }
    BarH := Round(EnsureRange(Snap.PeakNormalImpulseNs / 430.0, 0.0, 1.0) * 52);
    if BarH > 1 then
    begin
      C.Brush.Color := RGBToColor(62, 232, 118);
      C.FillRect(X0, 92 - BarH, X0 + BarW, 92);
    end;
  end;

  { Current Playhead Cursor }
  CurX := TrackL + Round((CurSnap.FrameIndex / Max(1, TotalF - 1)) * (TrackW - 4)) + 2;
  C.Pen.Color := RGBToColor(255, 72, 72);
  C.Pen.Width := 2;
  C.MoveTo(CurX, 30);
  C.LineTo(CurX, 182);
  C.Pen.Width := 1;

  { Section 2: Rigid Body Island & Sleep State Inspector }
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(TrackL, 194, Format('PBDRigids Body & Island Inspector (Frame #%d):', [CurSnap.FrameIndex]));

  YCursor := 218;
  C.Font.Style := [];
  for B := 0 to Min(High(CurSnap.Bodies), 9) do
  begin
    case CurSnap.Bodies[B].SimState of
      cbsStatic:          BadgeCol := RGBToColor(110, 118, 132);
      cbsDynamicSleeping: BadgeCol := RGBToColor(68, 128, 242);
      cbsDynamicAwake:    BadgeCol := RGBToColor(244, 146, 52);
    else
      BadgeCol := RGBToColor(160, 160, 170);
    end;
    C.Brush.Style := bsSolid;
    C.Brush.Color := BadgeCol;
    C.FillRect(TrackL, YCursor + 2, TrackL + 12, YCursor + 16);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(218, 224, 236);
    C.TextOut(TrackL + 18, YCursor, Format('#%d %-24s | Isl:%2d | %-18s | |v|=%.2f m/s',
      [CurSnap.Bodies[B].BodyId,
       CurSnap.Bodies[B].BodyName,
       CurSnap.Bodies[B].IslandId,
       TChaosVisualDebuggerRecorder.BodyStateTitle(CurSnap.Bodies[B].SimState),
       CurSnap.Bodies[B].LinearVelocity.Length]));
    Inc(YCursor, 21);
  end;

  { Section 3: Contact Manifold Impulses & Scene Queries }
  Inc(YCursor, 8);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(96, 232, 148);
  C.TextOut(TrackL, YCursor, Format(
    'Active Contact Manifolds (%d) & Recorded SQ Traces (%d):',
    [Length(CurSnap.Contacts), Length(CurSnap.SceneQueries)]));
  Inc(YCursor, 22);

  C.Font.Style := [];
  for B := 0 to Min(High(CurSnap.Contacts), 4) do
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(42, 198, 98);
    BarW := Round(EnsureRange(CurSnap.Contacts[B].NormalImpulseNs / 430.0, 0.06, 1.0) * 150);
    C.FillRect(TrackL, YCursor + 3, TrackL + BarW, YCursor + 15);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(220, 230, 225);
    C.TextOut(TrackL + 160, YCursor, Format(
      'B%d<->B%d | Jn=%.1f Ns | Jt=%.1f Ns | Pen=%.1f mm',
      [CurSnap.Contacts[B].BodyIdA,
       CurSnap.Contacts[B].BodyIdB,
       CurSnap.Contacts[B].NormalImpulseNs,
       CurSnap.Contacts[B].TangentFrictionImpulseNs,
       CurSnap.Contacts[B].PenetrationDepthMm]));
    Inc(YCursor, 20);
  end;

  Inc(YCursor, 6);
  for B := 0 to High(CurSnap.SceneQueries) do
  begin
    if YCursor > H - 22 then Break;
    C.Font.Color := RGBToColor(130, 214, 252);
    C.TextOut(TrackL, YCursor, Format(
      '[SQ] %s (%s) -> Hit:%s (Body #%d, %.1f us)',
      [TChaosVisualDebuggerRecorder.QueryKindTitle(CurSnap.SceneQueries[B].QueryKind),
       CurSnap.SceneQueries[B].TraceChannel,
       BoolToStr(CurSnap.SceneQueries[B].BlockingHit, 'BLOCK', 'CLEAR'),
       CurSnap.SceneQueries[B].HitBodyId,
       CurSnap.SceneQueries[B].DurationMicroseconds]));
    Inc(YCursor, 20);
  end;
end;

procedure TChaosVisualDebuggerForm.BtnScrubPreImpactClick(Sender: TObject);
begin
  ScrubToFrame(8);
end;

procedure TChaosVisualDebuggerForm.BtnScrubImpactClick(Sender: TObject);
begin
  ScrubToFrame(15);
end;

procedure TChaosVisualDebuggerForm.BtnStepNextFrameClick(Sender: TObject);
begin
  ScrubToFrame((FLastSummary.InspectedFrameIndex + 1) mod Max(1, FCvd.FrameCount));
end;

procedure TChaosVisualDebuggerForm.BtnScrubSettledClick(Sender: TObject);
begin
  ScrubToFrame(52);
end;

procedure TChaosVisualDebuggerForm.BtnToggleOverlaysClick(Sender: TObject);
begin
  FCvd.ShowSceneQueriesOverlay := not FCvd.ShowSceneQueriesOverlay;
  ScrubToFrame(FLastSummary.InspectedFrameIndex);
end;

procedure TChaosVisualDebuggerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

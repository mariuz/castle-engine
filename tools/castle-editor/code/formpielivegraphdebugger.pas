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

{ Unreal Engine 5.5 Play-In-Editor (PIE) Bi-Directional Blueprint, Behavior Tree,
  StateTree & AnimBP Live Wire Debugger Studio (@link(TPieLiveGraphDebuggerForm)). }
unit FormPieLiveGraphDebugger;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, StrUtils,
  Forms, Controls, Graphics, ExtCtrls, StdCtrls, Clipbrd,
  CastleTransform, CastleStringUtils,
  CastleBlueprint, CastleBehaviorTree, CastleStateTree, CastleAnimBlueprint,
  ToolPieLiveGraphDebugger;

type
  TPieDebuggerModifiedCallback = procedure(const UndoComment: String) of object;

  TPieLiveGraphDebuggerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPieDebuggerModifiedCallback;
    FSession: TPieLiveGraphDebuggerSession;
    FAlertToggleState: Boolean;

    FTopBar: TPanel;
    FBtnSpawnSandbox: TButton;
    FBtnStepPie: TButton;
    FBtnTriggerOverlapBp: TButton;
    FBtnContinueF5: TButton;
    FBtnStepOverF10: TButton;
    FBtnToggleBtAlert: TButton;
    FBtnCopyReport: TButton;
    FBtnClose: TButton;

    FHeaderPanel: TPanel;
    FLblTitle: TLabel;
    FLblTelemetry: TLabel;

    FBodyPanel: TPanel;
    FCanvasBox: TPaintBox;
    FRightSplitter: TSplitter;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RefreshUi;
    procedure NotifyModified;

    procedure HandleSpawnSandboxClick(Sender: TObject);
    procedure HandleStepPieClick(Sender: TObject);
    procedure HandleTriggerOverlapBpClick(Sender: TObject);
    procedure HandleContinueF5Click(Sender: TObject);
    procedure HandleStepOverF10Click(Sender: TObject);
    procedure HandleToggleBtAlertClick(Sender: TObject);
    procedure HandleCopyReportClick(Sender: TObject);
    procedure HandleCanvasPaint(Sender: TObject);
    procedure HandleCanvasMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPieDebuggerModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPieLiveGraphDebuggerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPieDebuggerModifiedCallback);
begin
  inherited CreateNew(AOwner);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSession := TPieLiveGraphDebuggerSession.Create;

  Caption := 'UE 5.5 Play-In-Editor (PIE) Live Multi-Graph Wire Debugger — Blueprint, BehaviorTree, StateTree & AnimBP';
  Position := poScreenCenter;
  Width := 1360;
  Height := 820;
  Color := RGBToColor(24, 24, 24);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;

  if (FDesignRoot <> nil) and (FSession.AttachToDesignRoot(FDesignRoot) = 0) and
     (FDesignOwner <> nil) then
  begin
    SpawnMultiGraphPieDebugSandboxInDesign(FDesignRoot, FDesignOwner, FSession);
    NotifyModified;
  end;

  RefreshUi;
end;

destructor TPieLiveGraphDebuggerForm.Destroy;
begin
  FreeAndNil(FSession);
  inherited Destroy;
end;

procedure TPieLiveGraphDebuggerForm.NotifyModified;
begin
  if Assigned(FOnModified) then
    FOnModified('PIE Live Wire Debugger');
end;

procedure TPieLiveGraphDebuggerForm.BuildUi;

  function MakeToolbarButton(const ACaption, AHint: String;
    const AOnClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := FTopBar;
    Result.Align := alLeft;
    Result.AutoSize := True;
    Result.BorderSpacing.Around := 4;
    Result.Caption := ACaption;
    Result.Hint := AHint;
    Result.ShowHint := True;
    Result.OnClick := AOnClick;
  end;

begin
  FTopBar := TPanel.Create(Self);
  FTopBar.Parent := Self;
  FTopBar.Align := alTop;
  FTopBar.Height := 40;
  FTopBar.BevelOuter := bvNone;
  FTopBar.Color := RGBToColor(32, 32, 32);

  FBtnSpawnSandbox := MakeToolbarButton('+ Spawn 4-Graph PIE Rig',
    'Spawn synchronized BP_GuardController + BT_GuardTactical + ST_SquadCommander + ABP_GuardLocomotion rig',
    @HandleSpawnSandboxClick);
  FBtnStepPie := MakeToolbarButton('Play / Step PIE Frame',
    'Advance live PIE simulation tick across Blueprint, BehaviorTree, StateTree & AnimBP',
    @HandleStepPieClick);
  FBtnTriggerOverlapBp := MakeToolbarButton('Trigger Overlap (Hit F9 Breakpoint)',
    'Fire ActorBeginOverlap on BP_GuardController to hit the armed F9 breakpoint on EG_BranchAlert',
    @HandleTriggerOverlapBpClick);
  FBtnContinueF5 := MakeToolbarButton('Continue (F5)',
    'Resume PIE execution past active F9 Node or Conditional Data Breakpoint',
    @HandleContinueF5Click);
  FBtnStepOverF10 := MakeToolbarButton('Step Frame (F10)',
    'Resume if paused and step exactly one controlled PIE simulation frame',
    @HandleStepOverF10Click);
  FBtnToggleBtAlert := MakeToolbarButton('Toggle BT Sight Abort',
    'Toggle Blackboard HasLineOfSight & StateTree AlertLevel to fire live Decorator Observer Abort preemption',
    @HandleToggleBtAlertClick);
  FBtnCopyReport := MakeToolbarButton('Copy Trace Report',
    'Copy full PIE multi-graph call stack, wire heat pulses, pin watches, and vislog history to clipboard',
    @HandleCopyReportClick);

  FBtnClose := TButton.Create(Self);
  FBtnClose.Parent := FTopBar;
  FBtnClose.Align := alRight;
  FBtnClose.AutoSize := True;
  FBtnClose.BorderSpacing.Around := 4;
  FBtnClose.Caption := 'Close';
  FBtnClose.ModalResult := mrClose;

  FHeaderPanel := TPanel.Create(Self);
  FHeaderPanel.Parent := Self;
  FHeaderPanel.Align := alTop;
  FHeaderPanel.Height := 50;
  FHeaderPanel.BevelOuter := bvNone;
  FHeaderPanel.Color := RGBToColor(20, 20, 20);

  FLblTitle := TLabel.Create(Self);
  FLblTitle.Parent := FHeaderPanel;
  FLblTitle.Left := 12;
  FLblTitle.Top := 6;
  FLblTitle.Font.Style := [fsBold];
  FLblTitle.Font.Color := RGBToColor(242, 245, 250);
  FLblTitle.Caption :=
    'UE 5.5 FKismetDebugUtilities + FGameplayDebugger + Visual Logger — Synchronized 4-Graph PIE Wire Debugger';

  FLblTelemetry := TLabel.Create(Self);
  FLblTelemetry.Parent := FHeaderPanel;
  FLblTelemetry.Left := 12;
  FLblTelemetry.Top := 27;
  FLblTelemetry.Font.Color := RGBToColor(112, 190, 255);
  FLblTelemetry.Caption := 'Ready.';

  FBodyPanel := TPanel.Create(Self);
  FBodyPanel.Parent := Self;
  FBodyPanel.Align := alClient;
  FBodyPanel.BevelOuter := bvNone;
  FBodyPanel.Color := RGBToColor(17, 17, 17);

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := FBodyPanel;
  FMemoReport.Align := alRight;
  FMemoReport.Width := 420;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssBoth;
  FMemoReport.Color := RGBToColor(18, 18, 18);
  FMemoReport.Font.Name := 'Monospace';
  FMemoReport.Font.Size := 9;
  FMemoReport.Font.Color := RGBToColor(218, 224, 234);

  FRightSplitter := TSplitter.Create(Self);
  FRightSplitter.Parent := FBodyPanel;
  FRightSplitter.Align := alRight;
  FRightSplitter.Width := 4;
  FRightSplitter.Color := RGBToColor(12, 12, 12);

  FCanvasBox := TPaintBox.Create(Self);
  FCanvasBox.Parent := FBodyPanel;
  FCanvasBox.Align := alClient;
  FCanvasBox.OnPaint := @HandleCanvasPaint;
  FCanvasBox.OnMouseDown := @HandleCanvasMouseDown;
end;

procedure TPieLiveGraphDebuggerForm.RefreshUi;
begin
  if FSession.SessionState = pdsRunning then
    FLblTelemetry.Font.Color := RGBToColor(78, 214, 128)
  else
    FLblTelemetry.Font.Color := RGBToColor(255, 110, 96);

  FLblTelemetry.Caption := Format(
    '%s | Frame #%d (%.2fs) | Glowing Wires: %d | Pin Watches: %d | VisLog Frames: %d%s',
    [TPieLiveGraphDebuggerSession.SessionStateDisplayName(FSession.SessionState),
     FSession.FrameIndex,
     FSession.SimTimeSec,
     FSession.ActiveGlowingWireCount(0.05),
     Length(FSession.PinWatches),
     Length(FSession.FrameHistory),
     IfThen(FSession.PauseReasonSummary <> '', ' | ' + FSession.PauseReasonSummary, '')]);

  FMemoReport.Lines.Text := FSession.BuildDiagnosticReport;
  FCanvasBox.Invalidate;
end;

procedure TPieLiveGraphDebuggerForm.HandleSpawnSandboxClick(Sender: TObject);
begin
  if (FDesignRoot = nil) or (FDesignOwner = nil) then Exit;
  SpawnMultiGraphPieDebugSandboxInDesign(FDesignRoot, FDesignOwner, FSession);
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleStepPieClick(Sender: TObject);
begin
  FSession.StepPieFrame(1.0 / 30.0);
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleTriggerOverlapBpClick(Sender: TObject);
begin
  FSession.TriggerOverlapEventInPie('PlayerIntruder_0');
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleContinueF5Click(Sender: TObject);
begin
  FSession.ResumeContinueF5;
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleStepOverF10Click(Sender: TObject);
begin
  FSession.StepSingleFrameF10(1.0 / 30.0);
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleToggleBtAlertClick(Sender: TObject);
begin
  FAlertToggleState := not FAlertToggleState;
  FSession.TriggerBehaviorTreeAlertStimulus(FAlertToggleState);
  NotifyModified;
  RefreshUi;
end;

procedure TPieLiveGraphDebuggerForm.HandleCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FSession.BuildDiagnosticReport;
end;

procedure TPieLiveGraphDebuggerForm.HandleCanvasMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  ScrubTop, HistCnt, Idx: Integer;
  Snap: TPieFrameHistorySnapshot;
begin
  ScrubTop := FCanvasBox.ClientHeight - 78;
  HistCnt := Length(FSession.FrameHistory);
  if (Y >= ScrubTop) and (HistCnt > 0) and (FCanvasBox.ClientWidth > 40) then
  begin
    Idx := EnsureRange(((X - 20) * HistCnt) div Max(1, FCanvasBox.ClientWidth - 40),
      0, HistCnt - 1);
    if FSession.ScrubHistoryFrame(Idx, Snap) then
      FCanvasBox.Invalidate;
  end;
end;

procedure TPieLiveGraphDebuggerForm.HandleCanvasPaint(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, MidX, TopSplitY, ScrubTop: Integer;

  procedure DrawKismetGrid(const R: TRect);
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(20, 20, 20);
    C.FillRect(R);

    C.Pen.Style := psSolid;
    C.Pen.Width := 1;
    C.Pen.Color := RGBToColor(28, 28, 28);
    GX := R.Left + 16;
    while GX < R.Right do
    begin
      C.Line(GX, R.Top, GX, R.Bottom);
      Inc(GX, 16);
    end;
    GY := R.Top + 16;
    while GY < R.Bottom do
    begin
      C.Line(R.Left, GY, R.Right, GY);
      Inc(GY, 16);
    end;

    C.Pen.Color := RGBToColor(38, 38, 38);
    GX := R.Left + 64;
    while GX < R.Right do
    begin
      C.Line(GX, R.Top, GX, R.Bottom);
      Inc(GX, 64);
    end;
    GY := R.Top + 64;
    while GY < R.Bottom do
    begin
      C.Line(R.Left, GY, R.Right, GY);
      Inc(GY, 64);
    end;

    C.Pen.Color := RGBToColor(52, 52, 52);
    C.Brush.Style := bsClear;
    C.Rectangle(R);
  end;

  procedure DrawGlowingWire(const X1, Y1, X2, Y2: Integer;
    const Heat01: Single; const BaseColor: TColor);
  var
    GlowCol: TColor;
  begin
    if Heat01 >= 0.08 then
    begin
      GlowCol := RGBToColor(
        EnsureRange(Round(95 + 160 * Heat01), 0, 255),
        EnsureRange(Round(65 + 115 * Heat01), 0, 255),
        EnsureRange(Round(20 + 25 * Heat01), 0, 255));
      C.Pen.Color := GlowCol;
      C.Pen.Width := Max(2, Round(2 + 3 * Heat01));
      C.Line(X1, Y1, X2, Y2);

      { UE5 animated pulse bead along the active wire }
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(255, 220, 110);
      C.Pen.Width := 1;
      C.Ellipse(
        Round(X1 + (X2 - X1) * (1.0 - 0.55 * Heat01)) - 4,
        Round(Y1 + (Y2 - Y1) * (1.0 - 0.55 * Heat01)) - 4,
        Round(X1 + (X2 - X1) * (1.0 - 0.55 * Heat01)) + 4,
        Round(Y1 + (Y2 - Y1) * (1.0 - 0.55 * Heat01)) + 4);
    end else
    begin
      C.Pen.Color := BaseColor;
      C.Pen.Width := 2;
      C.Line(X1, Y1, X2, Y2);
    end;
    C.Pen.Width := 1;
  end;

  procedure DrawGraphNodeCard(const X, Y, NW, NH: Integer;
    const HeaderCol: TColor; const Title, SubText: String;
    const HasBp, IsPausedHere, IsActive: Boolean);
  begin
    if IsPausedHere then
    begin
      C.Brush.Style := bsClear;
      C.Pen.Color := RGBToColor(255, 72, 72);
      C.Pen.Width := 3;
      C.RoundRect(X - 4, Y - 4, X + NW + 4, Y + NH + 4, 10, 10);
      C.Pen.Width := 1;
    end else
    if IsActive then
    begin
      C.Brush.Style := bsClear;
      C.Pen.Color := RGBToColor(255, 164, 38);
      C.Pen.Width := 2;
      C.RoundRect(X - 2, Y - 2, X + NW + 2, Y + NH + 2, 8, 8);
      C.Pen.Width := 1;
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(30, 32, 36);
    C.Pen.Color := RGBToColor(70, 74, 82);
    C.RoundRect(X, Y, X + NW, Y + NH, 6, 6);

    C.Brush.Color := HeaderCol;
    C.Pen.Color := HeaderCol;
    C.RoundRect(X + 1, Y + 1, X + NW - 1, Y + 20, 5, 5);

    if HasBp then
    begin
      { UE5 Crimson F9 Breakpoint Octagon Dot }
      C.Brush.Color := RGBToColor(228, 48, 48);
      C.Pen.Color := RGBToColor(255, 195, 195);
      C.Ellipse(X + NW - 16, Y + 4, X + NW - 4, Y + 16);
    end;

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(X + 7, Y + 3, Title);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 196, 210);
    C.TextOut(X + 7, Y + 24, SubText);
  end;

  procedure DrawBlueprintQuadrant(const R: TRect);
  var
    Bp: TCastleBlueprint;
    HeatTick, HeatOverlap, HeatBranch, YawDeg: Single;
    SpinWatch, AlertWatch, BpStatusStr: String;
  begin
    DrawKismetGrid(R);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 36, 48);
    C.FillRect(Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Top + 24));
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(115, 192, 255);
    C.TextOut(R.Left + 10, R.Top + 4,
      '1. BLUEPRINT EVENTGRAPH LIVE WIRES & F9 BREAKPOINT (FKismetDebugUtilities)');
    C.Font.Style := [];

    Bp := FSession.AttachedBlueprint;
    if Bp <> nil then
      YawDeg := Bp.YawDegreesAccum
    else
      YawDeg := 0.0;
    if (Bp <> nil) and Bp.IsPausedAtBreakpoint then
      BpStatusStr := 'HIT @ ' + Bp.PausedNodeId
    else
      BpStatusStr := 'Armed (F9)';
    HeatTick := FSession.FindWirePulseIntensity(pgdBlueprint, 'EG_Tick', 'EG_RotYaw');
    HeatOverlap := FSession.FindWirePulseIntensity(pgdBlueprint, 'EG_Overlap', 'EG_SetAlerted');
    HeatBranch := FSession.FindWirePulseIntensity(pgdBlueprint, 'EG_SetAlerted', 'EG_BranchAlert');
    SpinWatch := FSession.FindPinWatchText(pgdBlueprint, 'SpinSpeedDeg');
    AlertWatch := FSession.FindPinWatchText(pgdBlueprint, 'IsAlerted');
    if SpinWatch = '' then SpinWatch := '55.0';
    if AlertWatch = '' then AlertWatch := 'False';

    { Top Tick Execution Chain }
    DrawGlowingWire(R.Left + 132, R.Top + 62, R.Left + 216, R.Top + 62,
      HeatTick, RGBToColor(185, 185, 185));
    DrawGlowingWire(R.Left + 132, R.Top + 118, R.Left + 216, R.Top + 76,
      HeatTick, RGBToColor(86, 200, 120));

    DrawGraphNodeCard(R.Left + 16, R.Top + 40, 116, 46,
      RGBToColor(156, 38, 38), 'Event Tick', 'Dt = 0.033s',
      False, False, HeatTick > 0.2);
    DrawGraphNodeCard(R.Left + 16, R.Top + 96, 116, 44,
      RGBToColor(38, 108, 66), 'Get SpinSpeed', 'Val = ' + SpinWatch,
      False, False, HeatTick > 0.2);
    DrawGraphNodeCard(R.Left + 216, R.Top + 40, 152, 50,
      RGBToColor(38, 86, 156), 'AddLocalRotYaw',
      Format('Yaw = %.1f deg', [YawDeg]),
      False, False, HeatTick > 0.2);

    { Bottom Overlap + F9 Breakpoint Chain }
    DrawGlowingWire(R.Left + 132, R.Top + 186, R.Left + 166, R.Top + 186,
      HeatOverlap, RGBToColor(185, 185, 185));
    DrawGlowingWire(R.Left + 282, R.Top + 186, R.Left + 314, R.Top + 186,
      HeatBranch, RGBToColor(185, 185, 185));

    DrawGraphNodeCard(R.Left + 16, R.Top + 162, 116, 48,
      RGBToColor(156, 38, 38), 'BeginOverlap', 'PlayerIntruder',
      False, False, HeatOverlap > 0.2);
    DrawGraphNodeCard(R.Left + 166, R.Top + 162, 116, 48,
      RGBToColor(44, 114, 96), 'Set IsAlerted', 'Watch: ' + AlertWatch,
      False, False, HeatOverlap > 0.2);
    DrawGraphNodeCard(R.Left + 314, R.Top + 162, 124, 48,
      RGBToColor(92, 92, 98), 'Branch [F9]', 'Cond = ' + AlertWatch,
      True,
      (Bp <> nil) and Bp.IsPausedAtBreakpoint and SameText(Bp.PausedNodeId, 'EG_BranchAlert'),
      HeatBranch > 0.2);

    { UE5 Pin Watch Hover Tooltip Pill }
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 34, 24);
    C.Pen.Color := RGBToColor(112, 198, 92);
    C.RoundRect(R.Left + 16, R.Bottom - 34, R.Right - 16, R.Bottom - 8, 6, 6);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(196, 242, 172);
    C.TextOut(R.Left + 24, R.Bottom - 28,
      Format('Pin Watch Tooltip: IsAlerted=%s | SpinSpeedDeg=%s | Breakpoint=%s',
        [AlertWatch, SpinWatch, BpStatusStr]));
  end;

  procedure DrawBehaviorTreeQuadrant(const R: TRect);
  var
    Bt: TCastleBehaviorTree;
    LosWatch, LeafId: String;
    Aborts: Integer;
    AlertActive: Boolean;
  begin
    DrawKismetGrid(R);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(38, 30, 48);
    C.FillRect(Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Top + 24));
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(204, 152, 255);
    C.TextOut(R.Left + 10, R.Top + 4,
      '2. BEHAVIOR TREE & BLACKBOARD OBSERVER ABORTS (UBehaviorTree)');
    C.Font.Style := [];

    Bt := FSession.AttachedBehaviorTree;
    LosWatch := FSession.FindPinWatchText(pgdBehaviorTree, 'HasLineOfSight');
    AlertActive := SameText(LosWatch, 'true');
    if Bt <> nil then
    begin
      LeafId := Bt.RunningLeafNodeId;
      Aborts := Bt.AbortCount;
    end else
    begin
      LeafId := 'BT_PatrolMove';
      Aborts := 0;
    end;

    DrawGlowingWire((R.Left + R.Right) div 2, R.Top + 82, R.Left + 104, R.Top + 132,
      Math.IfThen(AlertActive, 1.0, 0.0), RGBToColor(96, 96, 96));
    DrawGlowingWire((R.Left + R.Right) div 2, R.Top + 82, R.Right - 114, R.Top + 132,
      Math.IfThen(not AlertActive, 0.95, 0.15), RGBToColor(96, 96, 96));

    DrawGraphNodeCard((R.Left + R.Right) div 2 - 74, R.Top + 36, 148, 46,
      RGBToColor(78, 62, 112), 'Selector [Root]', 'Service: Sense 0.25s',
      False, False, True);
    DrawGraphNodeCard(R.Left + 24, R.Top + 132, 164, 54,
      RGBToColor(42, 108, 148), '[#1] Chase Intruder', 'Abort: LowerPriority',
      False, False, AlertActive);
    DrawGraphNodeCard(R.Right - 196, R.Top + 132, 172, 54,
      RGBToColor(98, 56, 138), '[#2] Patrol Route',
      IfThen(AlertActive, '[PREEMPTED BY ABORT]', '[RUNNING LEAF]'),
      False, False, not AlertActive);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 26, 34);
    C.Pen.Color := RGBToColor(138, 108, 196);
    C.RoundRect(R.Left + 16, R.Bottom - 34, R.Right - 16, R.Bottom - 8, 6, 6);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(224, 206, 255);
    C.TextOut(R.Left + 24, R.Bottom - 28,
      Format('Blackboard: HasLineOfSight=%s | ActiveLeaf=%s | ObserverAborts=%d',
        [IfThen(LosWatch <> '', LosWatch, 'false'), LeafId, Aborts]));
  end;

  procedure DrawStateTreeAndAnimStrip(const R: TRect);
  var
    StPath, StTask, AnimState, AnimSpd: String;
  begin
    DrawKismetGrid(R);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 38, 38);
    C.FillRect(Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Top + 24));
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(96, 226, 196);
    C.TextOut(R.Left + 10, R.Top + 4,
      '3. STATETREE ACTIVE LINEAGE  &  4. ANIMBLUEPRINT POSE DAG EVALUATION HEAT');
    C.Font.Style := [];

    StPath := FSession.FindPinWatchText(pgdStateTree, 'StateTree.ActivePath');
    StTask := FSession.FindPinWatchText(pgdStateTree, 'StateTree.TaskAction');
    AnimState := FSession.FindPinWatchText(pgdAnimBlueprint, 'AnimBP.LocomotionState');
    AnimSpd := FSession.FindPinWatchText(pgdAnimBlueprint, 'AnimBP.SpeedMps');
    if StPath = '' then StPath := 'Root -> Patrol';
    if StTask = '' then StTask := 'FollowWaypoints';
    if AnimState = '' then AnimState := 'WalkRun';
    if AnimSpd = '' then AnimSpd := '1.80';

    { StateTree Lineage }
    DrawGlowingWire(R.Left + 176, R.Top + 66, R.Left + 224, R.Top + 66, 0.95, RGBToColor(90, 90, 90));
    DrawGraphNodeCard(R.Left + 16, R.Top + 40, 160, 52,
      RGBToColor(36, 108, 102), 'StateTree Active Path', StPath,
      False, False, True);
    DrawGraphNodeCard(R.Left + 224, R.Top + 40, 174, 52,
      RGBToColor(44, 122, 86), 'Active State Task', StTask,
      False, False, True);

    { AnimBP Pose Wires }
    DrawGlowingWire(MidX + 168, R.Top + 66, MidX + 216, R.Top + 66, 1.0, RGBToColor(240, 160, 70));
    DrawGraphNodeCard(MidX + 12, R.Top + 40, 156, 52,
      RGBToColor(138, 86, 32), 'Locomotion FSM',
      Format('%s (%s m/s)', [AnimState, AnimSpd]),
      False, False, True);
    DrawGraphNodeCard(MidX + 216, R.Top + 40, 172, 52,
      RGBToColor(156, 62, 42), 'Output Pose [Eval x1]', 'UpperBody + FootIK Active',
      False, False, True);
  end;

  procedure DrawVisLogTimeline(const R: TRect);
  var
    HistCnt, I, BarX, BarW: Integer;
    Snap: TPieFrameHistorySnapshot;
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(18, 20, 24);
    C.Pen.Color := RGBToColor(54, 58, 66);
    C.Rectangle(R);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(245, 186, 72);
    C.TextOut(R.Left + 10, R.Top + 6,
      'UE 5.5 VISUAL LOGGER (vislog) FRAME RING-BUFFER TIMELINE — Click Any Frame Bar to Scrub');
    C.Font.Style := [];

    HistCnt := Length(FSession.FrameHistory);
    if HistCnt = 0 then Exit;

    BarW := Max(6, (R.Right - R.Left - 32) div Max(1, HistCnt));
    for I := 0 to HistCnt - 1 do
    begin
      Snap := FSession.FrameHistory[I];
      BarX := R.Left + 16 + I * BarW;
      if BarX + BarW - 2 > R.Right - 12 then Break;

      C.Brush.Style := bsSolid;
      if Snap.SessionState <> pdsRunning then
        C.Brush.Color := RGBToColor(224, 62, 62)
      else if I = FSession.ScrubbedHistoryIndex then
        C.Brush.Color := RGBToColor(14, 132, 248)
      else
        C.Brush.Color := RGBToColor(46, 156, 98);
      C.Pen.Color := RGBToColor(24, 24, 24);
      C.Rectangle(BarX, R.Top + 28, BarX + Max(4, BarW - 2), R.Bottom - 22);
    end;

    if (FSession.ScrubbedHistoryIndex >= 0) and
       (FSession.ScrubbedHistoryIndex < HistCnt) then
      Snap := FSession.FrameHistory[FSession.ScrubbedHistoryIndex]
    else
      Snap := FSession.FrameHistory[HistCnt - 1];

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(208, 216, 228);
    C.TextOut(R.Left + 12, R.Bottom - 19, Snap.SummaryLine);
  end;

begin
  C := FCanvasBox.Canvas;
  W := FCanvasBox.ClientWidth;
  H := FCanvasBox.ClientHeight;
  if (W < 80) or (H < 80) then Exit;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(15, 15, 15);
  C.FillRect(Rect(0, 0, W, H));

  MidX := W div 2;
  ScrubTop := Max(220, H - 76);
  TopSplitY := Max(140, (ScrubTop - 24) * 65 div 100);

  DrawBlueprintQuadrant(Rect(8, 8, MidX - 4, TopSplitY));
  DrawBehaviorTreeQuadrant(Rect(MidX + 4, 8, W - 8, TopSplitY));
  DrawStateTreeAndAnimStrip(Rect(8, TopSplitY + 8, W - 8, ScrubTop - 8));
  DrawVisLogTimeline(Rect(8, ScrubTop, W - 8, H - 6));
end;

end.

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

{ Real-Time Play-In-Editor (PIE) Bi-Directional Blueprint, Behavior Tree,
  StateTree & AnimBP Live Wire Debugger (Unreal Engine 5.5
  @code(FKismetDebugUtilities) / @code(FGameplayDebugger) /
  @code(FVisualLogger) / @code(FAnimBlueprintDebugData) parity, Phase 406).

  Couples live Play-In-Editor simulation instances of:
  @unorderedList(
    @item(@link(TCastleBlueprint): Live execution wire pulse tracking from
      @code(ActiveExecTrace), live variable & pin hover value watch from
      @code(Variables) and @code(WatchTrace), @code(F9) node breakpoint hit
      detection (@code(IsPausedAtBreakpoint) / @code(PausedNodeId)), and
      @code(F5) Continue / @code(F10) Single-Frame Step-Over control.)
    @item(@link(TCastleBehaviorTree): Active parent-to-child composite/task
      branch execution wires, @code([Running]) leaf highlight, Blackboard
      key-value live watch, and Decorator Observer Abort preemption tracking.)
    @item(@link(TCastleStateTreeBehavior): Root-to-leaf active state path
      lineage wires, active task action watch, and transition counter.)
    @item(@link(TCastleAnimBlueprint): Per-tick @code(EvalCountThisTick) pose
      link heat pulses, active locomotion state watch, and frame-accurate
      @code(TriggeredNotifies) capture.)
  )
  into a unified PIE debugging session with decaying wire heat pulses,
  conditional Pin/Blackboard Data Breakpoints, Debug Object instance filtering,
  and a 240-frame Visual Logger (@code(vislog)) ring-buffer timeline scrubber. }
unit ToolPieLiveGraphDebugger;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, StrUtils,
  CastleVectors, CastleTransform, CastleUIControls, CastleViewport, CastleUtils,
  CastleBlueprint, CastleBehaviorTree, CastleStateTree, CastleAnimBlueprint;

type
  { Graph subsystem domain tracked inside a unified PIE debug session. }
  TPieGraphDomain = (
    pgdBlueprint,
    pgdBehaviorTree,
    pgdStateTree,
    pgdAnimBlueprint
  );

  { Live execution / pause state of the Play-In-Editor debugger session. }
  TPieDebugSessionState = (
    pdsRunning,
    pdsPausedAtNodeBreakpoint,
    pdsPausedAtDataBreakpoint
  );

  { Animated execution / pose / state wire pulse with smooth decay heat. }
  TPieWirePulseEntry = record
    Domain: TPieGraphDomain;
    OwnerName: String;
    FromNodeId: String;
    FromPinIndex: Integer;
    ToNodeId: String;
    ToPinIndex: Integer;
    PulseIntensity01: Single;
    FireCountTotal: Integer;
    LastFiredFrame: Integer;
    StatusBadge: String;
  end;
  TPieWirePulseEntryArray = array of TPieWirePulseEntry;

  { Live watched Blueprint variable, pin evaluation, Blackboard key, or AnimBP parameter. }
  TPiePinWatchEntry = record
    Domain: TPieGraphDomain;
    OwnerName: String;
    KeyOrPinName: String;
    PinTypeName: String;
    LiveValueText: String;
    PreviousValueText: String;
    LastChangedFrame: Integer;
    HasDataBreakpoint: Boolean;
  end;
  TPiePinWatchEntryArray = array of TPiePinWatchEntry;

  { Conditional data watchpoint pausing PIE when a watched value matches. }
  TPieDataBreakpointRule = record
    Enabled: Boolean;
    Domain: TPieGraphDomain;
    KeyOrPinName: String;
    ExpectedValueSubstring: String;
    HitCount: Integer;
  end;
  TPieDataBreakpointRuleArray = array of TPieDataBreakpointRule;

  { Per-frame ring-buffer snapshot for UE5 Visual Logger (vislog) scrubbing. }
  TPieFrameHistorySnapshot = record
    FrameIndex: Integer;
    SimTimeSec: Single;
    SessionState: TPieDebugSessionState;
    ActiveWireCount: Integer;
    BpPausedNodeId: String;
    BpLastExecWire: String;
    BtRunningLeafId: String;
    BtAbortCount: Integer;
    StateTreeActivePath: String;
    AnimActiveState: String;
    AnimEvaluatedNodes: Integer;
    SummaryLine: String;
  end;
  TPieFrameHistorySnapshotArray = array of TPieFrameHistorySnapshot;

  { Unified Play-In-Editor Bi-Directional Multi-Graph Live Wire Debugger. }
  TPieLiveGraphDebuggerSession = class
  public
    const
      MaxHistoryFrames = 240;
      DefaultPulseDecaySec = 1.0;
  private
    FDesignRoot: TComponent;
    FDebugObjectFilter: String;
    FSyncCrossGraphSignals: Boolean;
    FPulseDecayDurationSec: Single;

    FAttachedBlueprint: TCastleBlueprint;
    FAttachedBehaviorTree: TCastleBehaviorTree;
    FAttachedStateTree: TCastleStateTreeBehavior;
    FAttachedAnimBlueprint: TCastleAnimBlueprint;

    FSessionState: TPieDebugSessionState;
    FPauseReasonSummary: String;
    FFrameIndex: Integer;
    FSimTimeSec: Single;
    FScrubbedHistoryIndex: Integer;

    FWirePulses: TPieWirePulseEntryArray;
    FPinWatches: TPiePinWatchEntryArray;
    FDataBreakpoints: TPieDataBreakpointRuleArray;
    FFrameHistory: TPieFrameHistorySnapshotArray;
    FCallStackLines: TStringList;
    FEventLogLines: TStringList;

    function MatchesDebugFilter(const AComp: TCastleTransform): Boolean;
    procedure DecayWirePulses(const ADeltaSec: Single);
    procedure RecordWirePulse(const ADomain: TPieGraphDomain;
      const AOwnerName, AFromNodeId: String; const AFromPin: Integer;
      const AToNodeId: String; const AToPin: Integer;
      const AStatusBadge: String);
    procedure UpsertPinWatch(const ADomain: TPieGraphDomain;
      const AOwnerName, AKeyOrPinName, APinTypeName, ALiveValueText: String);
    procedure HarvestBlueprintTraces;
    procedure HarvestBehaviorTreeState;
    procedure HarvestStateTreeState;
    procedure HarvestAnimBlueprintState;
    procedure CoupleCrossGraphSignals;
    procedure RebuildCallStack;
    procedure CheckBreakpointsAfterActivity;
    procedure AppendHistorySnapshot(const ANote: String = '');
  public
    constructor Create;
    destructor Destroy; override;

    class function DomainDisplayName(const ADomain: TPieGraphDomain): String; static;
    class function SessionStateDisplayName(const AState: TPieDebugSessionState): String; static;

    { Discover and attach to live Blueprint, BehaviorTree, StateTree, and
      AnimBlueprint instances under ADesignRoot matching ADebugObjectFilter. }
    function AttachToDesignRoot(const ADesignRoot: TComponent;
      const ADebugObjectFilter: String = ''): Integer;

    { Reset transient frame counters, wire heat pulses, and Visual Logger history. }
    procedure ResetDebugHistory;

    { Refresh live wire pulses and pin watches from current component states
      without advancing simulation time. }
    procedure CaptureImmediateSnapshot(const ANote: String = 'Snapshot');

    { Advance Play-In-Editor simulation by ADeltaSec when pdsRunning. Returns
      False if session is currently frozen at an F9 or Data breakpoint. }
    function StepPieFrame(const ADeltaSec: Single = 1.0 / 30.0): Boolean;

    { Fire an ActorBeginOverlap event on the attached Blueprint during PIE
      and immediately harvest wire pulses and check F9 breakpoints. }
    function TriggerOverlapEventInPie(const AOtherActorName: String = 'PlayerPawn_0'): Boolean;

    { Toggle Blackboard HasLineOfSight + StateTree AlertLevel in PIE to
      demonstrate live Decorator Observer Abort preemption & state transition. }
    function TriggerBehaviorTreeAlertStimulus(const AAlerted: Boolean): Boolean;

    { Toggle an F9 node breakpoint on the attached TCastleBlueprint. }
    function ToggleBlueprintNodeBreakpoint(const ANodeId: String): Boolean;

    { Register or update a conditional Pin / Blackboard Data Breakpoint. }
    function AddOrUpdateDataBreakpoint(const ADomain: TPieGraphDomain;
      const AKeyOrPinName, AExpectedValueSubstring: String): Integer;
    procedure ClearDataBreakpoints;

    { UE5 F5 Continue: resume from node or data breakpoint back to pdsRunning. }
    function ResumeContinueF5: Boolean;

    { UE5 F10 Step Over: if paused, resume past current breakpoint and step
      exactly one controlled PIE tick. }
    function StepSingleFrameF10(const ADeltaSec: Single = 1.0 / 30.0): Boolean;

    { Scrub Visual Logger history ring buffer (0..HistoryCount-1, or -1 = Live). }
    function ScrubHistoryFrame(const AHistoryIndex: Integer;
      out OutSnapshot: TPieFrameHistorySnapshot): Boolean;

    function ActiveGlowingWireCount(const AMinIntensity: Single = 0.05): Integer;
    function FindWirePulseIntensity(const ADomain: TPieGraphDomain;
      const AFromNodeId, AToNodeId: String): Single;
    function FindPinWatchText(const ADomain: TPieGraphDomain;
      const AKeyOrPinName: String): String;
    function BuildDiagnosticReport: String;

    property DesignRoot: TComponent read FDesignRoot;
    property DebugObjectFilter: String read FDebugObjectFilter write FDebugObjectFilter;
    property SyncCrossGraphSignals: Boolean read FSyncCrossGraphSignals write FSyncCrossGraphSignals;
    property PulseDecayDurationSec: Single read FPulseDecayDurationSec write FPulseDecayDurationSec;

    property AttachedBlueprint: TCastleBlueprint read FAttachedBlueprint;
    property AttachedBehaviorTree: TCastleBehaviorTree read FAttachedBehaviorTree;
    property AttachedStateTree: TCastleStateTreeBehavior read FAttachedStateTree;
    property AttachedAnimBlueprint: TCastleAnimBlueprint read FAttachedAnimBlueprint;

    property SessionState: TPieDebugSessionState read FSessionState;
    property PauseReasonSummary: String read FPauseReasonSummary;
    property FrameIndex: Integer read FFrameIndex;
    property SimTimeSec: Single read FSimTimeSec;
    property ScrubbedHistoryIndex: Integer read FScrubbedHistoryIndex;

    property WirePulses: TPieWirePulseEntryArray read FWirePulses;
    property PinWatches: TPiePinWatchEntryArray read FPinWatches;
    property DataBreakpoints: TPieDataBreakpointRuleArray read FDataBreakpoints;
    property FrameHistory: TPieFrameHistorySnapshotArray read FFrameHistory;
    property CallStackLines: TStringList read FCallStackLines;
    property EventLogLines: TStringList read FEventLogLines;
  end;

{ Spawn a synchronized 4-graph Tactical Guard PIE sandbox rig under ADesignRoot
  containing BP_GuardController (with F9 breakpoint armed on EG_BranchAlert),
  BT_GuardTactical (Observer Aborts), ST_SquadCommander (StateTree), and
  ABP_GuardLocomotion (3D articulated AnimGraph rig), attach ASession, and run
  initial BeginPlay + warm-up ticks so live golden wires glow immediately. }
function SpawnMultiGraphPieDebugSandboxInDesign(
  const ADesignRoot: TComponent; const AOwner: TComponent;
  const ASession: TPieLiveGraphDebuggerSession = nil): TCastleTransform;

implementation

function ResolveWorldTransformRoot(const ADesignRoot: TComponent): TCastleTransform;
var
  I: Integer;
  UI: TCastleUserInterface;
begin
  Result := nil;
  if ADesignRoot = nil then Exit;
  if ADesignRoot is TCastleTransform then
    Exit(TCastleTransform(ADesignRoot));
  if ADesignRoot is TCastleViewport then
    Exit(TCastleViewport(ADesignRoot).Items);
  if ADesignRoot is TCastleUserInterface then
  begin
    UI := TCastleUserInterface(ADesignRoot);
    for I := 0 to UI.ControlsCount - 1 do
    begin
      Result := ResolveWorldTransformRoot(UI.Controls[I]);
      if Result <> nil then Exit;
    end;
  end;
end;

{ Helper to parse 'FromNodeId:OutPin->ToNodeId:InPin' emitted by TCastleBlueprint }
function ParseBlueprintExecTraceWire(const ATraceLine: String;
  out OutFromNode: String; out OutFromPin: Integer;
  out OutToNode: String; out OutToPin: Integer): Boolean;
var
  ArrowPos, ColonPos1, ColonPos2: SizeInt;
  LeftPart, RightPart: String;
begin
  Result := False;
  OutFromNode := '';
  OutFromPin := 0;
  OutToNode := '';
  OutToPin := 0;
  ArrowPos := Pos('->', ATraceLine);
  if ArrowPos <= 1 then Exit;

  LeftPart := Copy(ATraceLine, 1, ArrowPos - 1);
  RightPart := Copy(ATraceLine, ArrowPos + 2, MaxInt);

  ColonPos1 := Pos(':', LeftPart);
  if ColonPos1 > 1 then
  begin
    OutFromNode := Copy(LeftPart, 1, ColonPos1 - 1);
    OutFromPin := StrToIntDef(Copy(LeftPart, ColonPos1 + 1, MaxInt), 0);
  end else
    OutFromNode := LeftPart;

  ColonPos2 := Pos(':', RightPart);
  if ColonPos2 > 1 then
  begin
    OutToNode := Copy(RightPart, 1, ColonPos2 - 1);
    OutToPin := StrToIntDef(Copy(RightPart, ColonPos2 + 1, MaxInt), 0);
  end else
    OutToNode := RightPart;

  Result := (OutFromNode <> '') and (OutToNode <> '');
end;

{ TPieLiveGraphDebuggerSession ----------------------------------------------- }

constructor TPieLiveGraphDebuggerSession.Create;
begin
  inherited Create;
  FSyncCrossGraphSignals := True;
  FPulseDecayDurationSec := DefaultPulseDecaySec;
  FSessionState := pdsRunning;
  FScrubbedHistoryIndex := -1;
  FCallStackLines := TStringList.Create;
  FEventLogLines := TStringList.Create;
end;

destructor TPieLiveGraphDebuggerSession.Destroy;
begin
  FreeAndNil(FEventLogLines);
  FreeAndNil(FCallStackLines);
  inherited Destroy;
end;

class function TPieLiveGraphDebuggerSession.DomainDisplayName(
  const ADomain: TPieGraphDomain): String;
begin
  case ADomain of
    pgdBlueprint:     Result := 'Blueprint (Kismet VM)';
    pgdBehaviorTree:  Result := 'BehaviorTree + Blackboard';
    pgdStateTree:     Result := 'StateTree Hierarchical FSM';
    pgdAnimBlueprint: Result := 'AnimBlueprint Pose DAG';
  end;
end;

class function TPieLiveGraphDebuggerSession.SessionStateDisplayName(
  const AState: TPieDebugSessionState): String;
begin
  case AState of
    pdsRunning:                Result := 'PIE RUNNING (Live Wire Streaming)';
    pdsPausedAtNodeBreakpoint: Result := 'PAUSED AT F9 NODE BREAKPOINT';
    pdsPausedAtDataBreakpoint: Result := 'PAUSED AT CONDITIONAL DATA BREAKPOINT';
  end;
end;

function TPieLiveGraphDebuggerSession.MatchesDebugFilter(
  const AComp: TCastleTransform): Boolean;
var
  F: String;
  Cur: TCastleTransform;
begin
  F := Trim(FDebugObjectFilter);
  if F = '' then Exit(True);
  Cur := AComp;
  while Cur <> nil do
  begin
    if Pos(LowerCase(F), LowerCase(Cur.Name)) > 0 then
      Exit(True);
    Cur := Cur.Parent;
  end;
  Result := False;
end;

function TPieLiveGraphDebuggerSession.AttachToDesignRoot(
  const ADesignRoot: TComponent;
  const ADebugObjectFilter: String): Integer;

  procedure ScanRecursive(const AParent: TCastleTransform);
  var
    I: Integer;
    Child: TCastleTransform;
    Beh: TCastleBehavior;
  begin
    if AParent = nil then Exit;
    if MatchesDebugFilter(AParent) then
    begin
      if (FAttachedBlueprint = nil) and (AParent is TCastleBlueprint) then
        FAttachedBlueprint := TCastleBlueprint(AParent)
      else if (FAttachedBehaviorTree = nil) and (AParent is TCastleBehaviorTree) then
        FAttachedBehaviorTree := TCastleBehaviorTree(AParent)
      else if (FAttachedAnimBlueprint = nil) and (AParent is TCastleAnimBlueprint) then
        FAttachedAnimBlueprint := TCastleAnimBlueprint(AParent);

      if FAttachedStateTree = nil then
        for I := 0 to AParent.BehaviorsCount - 1 do
        begin
          Beh := AParent.Behaviors[I];
          if Beh is TCastleStateTreeBehavior then
          begin
            FAttachedStateTree := TCastleStateTreeBehavior(Beh);
            Break;
          end;
        end;
    end;
    for I := 0 to AParent.Count - 1 do
    begin
      Child := AParent.Items[I];
      ScanRecursive(Child);
    end;
  end;

begin
  FDesignRoot := ADesignRoot;
  FDebugObjectFilter := ADebugObjectFilter;
  FAttachedBlueprint := nil;
  FAttachedBehaviorTree := nil;
  FAttachedStateTree := nil;
  FAttachedAnimBlueprint := nil;

  ScanRecursive(ResolveWorldTransformRoot(ADesignRoot));

  Result := 0;
  if FAttachedBlueprint <> nil then Inc(Result);
  if FAttachedBehaviorTree <> nil then Inc(Result);
  if FAttachedStateTree <> nil then Inc(Result);
  if FAttachedAnimBlueprint <> nil then Inc(Result);

  ResetDebugHistory;
  if Result > 0 then
    CaptureImmediateSnapshot('Attached');
end;

procedure TPieLiveGraphDebuggerSession.ResetDebugHistory;
begin
  FSessionState := pdsRunning;
  FPauseReasonSummary := '';
  FFrameIndex := 0;
  FSimTimeSec := 0.0;
  FScrubbedHistoryIndex := -1;
  SetLength(FWirePulses, 0);
  SetLength(FPinWatches, 0);
  SetLength(FFrameHistory, 0);
  FCallStackLines.Clear;
  FEventLogLines.Clear;
end;

procedure TPieLiveGraphDebuggerSession.DecayWirePulses(const ADeltaSec: Single);
var
  I: Integer;
  DecayStep: Single;
begin
  DecayStep := ADeltaSec / Max(0.05, FPulseDecayDurationSec);
  for I := 0 to High(FWirePulses) do
    FWirePulses[I].PulseIntensity01 := Max(0.0, FWirePulses[I].PulseIntensity01 - DecayStep);
end;

procedure TPieLiveGraphDebuggerSession.RecordWirePulse(
  const ADomain: TPieGraphDomain;
  const AOwnerName, AFromNodeId: String; const AFromPin: Integer;
  const AToNodeId: String; const AToPin: Integer;
  const AStatusBadge: String);
var
  I, N: Integer;
begin
  if (AFromNodeId = '') or (AToNodeId = '') then Exit;
  for I := 0 to High(FWirePulses) do
    if (FWirePulses[I].Domain = ADomain) and
       SameText(FWirePulses[I].FromNodeId, AFromNodeId) and
       (FWirePulses[I].FromPinIndex = AFromPin) and
       SameText(FWirePulses[I].ToNodeId, AToNodeId) and
       (FWirePulses[I].ToPinIndex = AToPin) then
    begin
      FWirePulses[I].OwnerName := AOwnerName;
      FWirePulses[I].PulseIntensity01 := 1.0;
      Inc(FWirePulses[I].FireCountTotal);
      FWirePulses[I].LastFiredFrame := FFrameIndex;
      FWirePulses[I].StatusBadge := AStatusBadge;
      Exit;
    end;

  N := Length(FWirePulses);
  SetLength(FWirePulses, N + 1);
  FWirePulses[N].Domain := ADomain;
  FWirePulses[N].OwnerName := AOwnerName;
  FWirePulses[N].FromNodeId := AFromNodeId;
  FWirePulses[N].FromPinIndex := AFromPin;
  FWirePulses[N].ToNodeId := AToNodeId;
  FWirePulses[N].ToPinIndex := AToPin;
  FWirePulses[N].PulseIntensity01 := 1.0;
  FWirePulses[N].FireCountTotal := 1;
  FWirePulses[N].LastFiredFrame := FFrameIndex;
  FWirePulses[N].StatusBadge := AStatusBadge;
end;

procedure TPieLiveGraphDebuggerSession.UpsertPinWatch(
  const ADomain: TPieGraphDomain;
  const AOwnerName, AKeyOrPinName, APinTypeName, ALiveValueText: String);
var
  I, R, N: Integer;
  HasDataBp: Boolean;
begin
  HasDataBp := False;
  for R := 0 to High(FDataBreakpoints) do
    if FDataBreakpoints[R].Enabled and
       (FDataBreakpoints[R].Domain = ADomain) and
       SameText(FDataBreakpoints[R].KeyOrPinName, AKeyOrPinName) then
    begin
      HasDataBp := True;
      Break;
    end;

  for I := 0 to High(FPinWatches) do
    if (FPinWatches[I].Domain = ADomain) and
       SameText(FPinWatches[I].KeyOrPinName, AKeyOrPinName) then
    begin
      FPinWatches[I].OwnerName := AOwnerName;
      FPinWatches[I].PinTypeName := APinTypeName;
      FPinWatches[I].HasDataBreakpoint := HasDataBp;
      if FPinWatches[I].LiveValueText <> ALiveValueText then
      begin
        FPinWatches[I].PreviousValueText := FPinWatches[I].LiveValueText;
        FPinWatches[I].LiveValueText := ALiveValueText;
        FPinWatches[I].LastChangedFrame := FFrameIndex;
      end;
      Exit;
    end;

  N := Length(FPinWatches);
  SetLength(FPinWatches, N + 1);
  FPinWatches[N].Domain := ADomain;
  FPinWatches[N].OwnerName := AOwnerName;
  FPinWatches[N].KeyOrPinName := AKeyOrPinName;
  FPinWatches[N].PinTypeName := APinTypeName;
  FPinWatches[N].LiveValueText := ALiveValueText;
  FPinWatches[N].PreviousValueText := ALiveValueText;
  FPinWatches[N].LastChangedFrame := FFrameIndex;
  FPinWatches[N].HasDataBreakpoint := HasDataBp;
end;

procedure TPieLiveGraphDebuggerSession.HarvestBlueprintTraces;
var
  I, FromPin, ToPin: Integer;
  FromNode, ToNode, OwnerNm, Line, KeyPart, ValPart: String;
  EqPos: SizeInt;
begin
  if FAttachedBlueprint = nil then Exit;
  OwnerNm := FAttachedBlueprint.Name;
  if OwnerNm = '' then OwnerNm := FAttachedBlueprint.BlueprintClassName;

  for I := 0 to FAttachedBlueprint.ActiveExecTrace.Count - 1 do
    if ParseBlueprintExecTraceWire(FAttachedBlueprint.ActiveExecTrace[I],
         FromNode, FromPin, ToNode, ToPin) then
      RecordWirePulse(pgdBlueprint, OwnerNm, FromNode, FromPin, ToNode, ToPin, 'Exec');

  { Also highlight pure data wires feeding any node that fired on this frame }
  for I := 0 to High(FAttachedBlueprint.DataLinks) do
    if FindWirePulseIntensity(pgdBlueprint, '', FAttachedBlueprint.DataLinks[I].ToNodeId) > 0.95 then
      RecordWirePulse(pgdBlueprint, OwnerNm,
        FAttachedBlueprint.DataLinks[I].FromNodeId,
        FAttachedBlueprint.DataLinks[I].FromDataPin,
        FAttachedBlueprint.DataLinks[I].ToNodeId,
        FAttachedBlueprint.DataLinks[I].ToDataPin, 'PureData');

  for I := 0 to High(FAttachedBlueprint.Variables) do
    UpsertPinWatch(pgdBlueprint, OwnerNm,
      FAttachedBlueprint.Variables[I].VarName,
      TCastleBlueprint.PinTypeName(FAttachedBlueprint.Variables[I].VarType),
      FAttachedBlueprint.Variables[I].CurrentValue.AsText);

  for I := 0 to FAttachedBlueprint.WatchTrace.Count - 1 do
  begin
    Line := FAttachedBlueprint.WatchTrace[I];
    EqPos := Pos('=', Line);
    if (EqPos > 2) and (Line[1] <> '[') then
    begin
      KeyPart := Trim(Copy(Line, 1, EqPos - 1));
      if (Length(KeyPart) > 0) and (KeyPart[Length(KeyPart)] = ':') then
        Delete(KeyPart, Length(KeyPart), 1);
      KeyPart := Trim(KeyPart);
      ValPart := Trim(Copy(Line, EqPos + 1, MaxInt));
      UpsertPinWatch(pgdBlueprint, OwnerNm, KeyPart, 'PinWatch', ValPart);
    end;
  end;
end;

procedure TPieLiveGraphDebuggerSession.HarvestBehaviorTreeState;
var
  I: Integer;
  N: TBehaviorTreeNode;
  OwnerNm, Badge: String;
begin
  if FAttachedBehaviorTree = nil then Exit;
  OwnerNm := FAttachedBehaviorTree.Name;
  if OwnerNm = '' then OwnerNm := 'BehaviorTree';

  for I := 0 to High(FAttachedBehaviorTree.Nodes) do
  begin
    N := FAttachedBehaviorTree.Nodes[I];
    if (N.ParentNodeId <> '') and (N.LastStatus in [btsRunning, btsSucceeded]) then
    begin
      if N.LastStatus = btsRunning then
        Badge := 'Running'
      else
        Badge := 'Succeeded';
      RecordWirePulse(pgdBehaviorTree, OwnerNm,
        N.ParentNodeId, 0, N.NodeId, N.ExecutionIndex, Badge);
    end;
  end;

  for I := 0 to High(FAttachedBehaviorTree.Blackboard) do
    UpsertPinWatch(pgdBehaviorTree, OwnerNm,
      FAttachedBehaviorTree.Blackboard[I].KeyName,
      'Blackboard',
      FAttachedBehaviorTree.Blackboard[I].ValueAsText);

  UpsertPinWatch(pgdBehaviorTree, OwnerNm, 'BT.RunningLeaf', 'NodeId',
    FAttachedBehaviorTree.RunningLeafNodeId);
  UpsertPinWatch(pgdBehaviorTree, OwnerNm, 'BT.ObserverAborts', 'Integer',
    IntToStr(FAttachedBehaviorTree.AbortCount));
end;

procedure TPieLiveGraphDebuggerSession.HarvestStateTreeState;
var
  I: Integer;
  NodeRec, ParentRec: TStateTreeNode;
  OwnerNm: String;
begin
  if FAttachedStateTree = nil then Exit;
  OwnerNm := FAttachedStateTree.Name;
  if OwnerNm = '' then OwnerNm := 'StateTree';

  for I := 0 to FAttachedStateTree.NodeCount - 1 do
    if FAttachedStateTree.IsNodeInActivePath(I) then
    begin
      NodeRec := FAttachedStateTree.GetNode(I);
      if (NodeRec.ParentIndex >= 0) and (NodeRec.ParentIndex < FAttachedStateTree.NodeCount) then
      begin
        ParentRec := FAttachedStateTree.GetNode(NodeRec.ParentIndex);
        RecordWirePulse(pgdStateTree, OwnerNm,
          ParentRec.Name, 0, NodeRec.Name, I, 'ActiveState');
      end;
    end;

  UpsertPinWatch(pgdStateTree, OwnerNm, 'StateTree.ActivePath', 'StatePath',
    FAttachedStateTree.ActiveStatePath);
  UpsertPinWatch(pgdStateTree, OwnerNm, 'StateTree.TaskAction', 'Task',
    FAttachedStateTree.ActiveTaskAction);
  UpsertPinWatch(pgdStateTree, OwnerNm, 'StateTree.Transitions', 'Integer',
    IntToStr(FAttachedStateTree.TransitionCount));
end;

procedure TPieLiveGraphDebuggerSession.HarvestAnimBlueprintState;
var
  I: Integer;
  AN: TAnimGraphNode;
  OwnerNm: String;
begin
  if FAttachedAnimBlueprint = nil then Exit;
  OwnerNm := FAttachedAnimBlueprint.Name;
  if OwnerNm = '' then OwnerNm := 'AnimBlueprint';

  for I := 0 to High(FAttachedAnimBlueprint.Nodes) do
  begin
    AN := FAttachedAnimBlueprint.Nodes[I];
    if AN.EvalCountThisTick > 0 then
    begin
      if AN.InputPoseNode0 <> '' then
        RecordWirePulse(pgdAnimBlueprint, OwnerNm,
          AN.InputPoseNode0, 0, AN.NodeId, 0,
          Format('PoseEval x%d', [AN.EvalCountThisTick]));
      if AN.InputPoseNode1 <> '' then
        RecordWirePulse(pgdAnimBlueprint, OwnerNm,
          AN.InputPoseNode1, 0, AN.NodeId, 1,
          Format('BlendEval x%d', [AN.EvalCountThisTick]));
    end;
  end;

  UpsertPinWatch(pgdAnimBlueprint, OwnerNm, 'AnimBP.LocomotionState', 'State',
    FAttachedAnimBlueprint.ActiveLocomotionState);
  UpsertPinWatch(pgdAnimBlueprint, OwnerNm, 'AnimBP.SpeedMps', 'Single',
    FormatDot('%.2f', [FAttachedAnimBlueprint.SpeedMps]));
  UpsertPinWatch(pgdAnimBlueprint, OwnerNm, 'AnimBP.PlayheadSec', 'Single',
    FormatDot('%.2f', [FAttachedAnimBlueprint.PlayheadTimeSec]));
  if FAttachedAnimBlueprint.TriggeredNotifies.Count > 0 then
    UpsertPinWatch(pgdAnimBlueprint, OwnerNm, 'AnimBP.LastNotify', 'AnimNotify',
      FAttachedAnimBlueprint.TriggeredNotifies[FAttachedAnimBlueprint.TriggeredNotifies.Count - 1]);
end;

procedure TPieLiveGraphDebuggerSession.CoupleCrossGraphSignals;
var
  AlertVal, SpeedVal: TBlueprintValue;
  IsAlerted: Boolean;
  TargetSpeed: Single;
begin
  if not FSyncCrossGraphSignals then Exit;

  IsAlerted := False;
  if (FAttachedBlueprint <> nil) and
     FAttachedBlueprint.GetVariableValue('IsAlerted', AlertVal) then
    IsAlerted := AlertVal.BoolVal
  else if FAttachedBehaviorTree <> nil then
    IsAlerted := FAttachedBehaviorTree.GetBlackboardBool('HasLineOfSight', False);

  if FAttachedBehaviorTree <> nil then
    FAttachedBehaviorTree.SetBlackboardBool('HasLineOfSight', IsAlerted);

  if FAttachedStateTree <> nil then
  begin
    if IsAlerted then
      FAttachedStateTree.SetParam('AlertLevel', 0.90)
    else
      FAttachedStateTree.SetParam('AlertLevel', 0.15);
  end;

  if FAttachedAnimBlueprint <> nil then
  begin
    if IsAlerted then
    begin
      TargetSpeed := 5.4;
      FAttachedAnimBlueprint.UpperBodyAimWeight := 1.0;
    end else
    begin
      TargetSpeed := 1.8;
      if (FAttachedBlueprint <> nil) and
         FAttachedBlueprint.GetVariableValue('PatrolSpeedMps', SpeedVal) then
        TargetSpeed := SpeedVal.FloatVal;
      FAttachedAnimBlueprint.UpperBodyAimWeight := 0.25;
    end;
    FAttachedAnimBlueprint.SpeedMps := TargetSpeed;
  end;
end;

procedure TPieLiveGraphDebuggerSession.RebuildCallStack;
var
  I: Integer;
begin
  FCallStackLines.Clear;
  FCallStackLines.Add(Format('[Frame #%d | t=%.3fs] %s',
    [FFrameIndex, FSimTimeSec, SessionStateDisplayName(FSessionState)]));

  if (FAttachedBlueprint <> nil) and FAttachedBlueprint.IsPausedAtBreakpoint then
    FCallStackLines.Add(Format('  #0 [F9 BREAKPOINT] %s :: %s (EventGraph)',
      [FAttachedBlueprint.BlueprintClassName, FAttachedBlueprint.PausedNodeId]));

  if FAttachedBlueprint <> nil then
    for I := FAttachedBlueprint.ActiveExecTrace.Count - 1 downto
             Max(0, FAttachedBlueprint.ActiveExecTrace.Count - 4) do
      FCallStackLines.Add('  [BP Wire] ' + FAttachedBlueprint.ActiveExecTrace[I]);

  if FAttachedBehaviorTree <> nil then
    FCallStackLines.Add(Format('  [BT Leaf] %s (Ticks=%d, Aborts=%d, Services=%d)',
      [FAttachedBehaviorTree.RunningLeafNodeId,
       FAttachedBehaviorTree.TotalTickCount,
       FAttachedBehaviorTree.AbortCount,
       FAttachedBehaviorTree.ServiceTickCount]));

  if FAttachedStateTree <> nil then
    FCallStackLines.Add(Format('  [StateTree] %s -> Task="%s" (Transitions=%d)',
      [FAttachedStateTree.ActiveStatePath,
       FAttachedStateTree.ActiveTaskAction,
       FAttachedStateTree.TransitionCount]));

  if FAttachedAnimBlueprint <> nil then
    FCallStackLines.Add(Format('  [AnimBP] State="%s" Speed=%.2f m/s Playhead=%.2fs',
      [FAttachedAnimBlueprint.ActiveLocomotionState,
       FAttachedAnimBlueprint.SpeedMps,
       FAttachedAnimBlueprint.PlayheadTimeSec]));
end;

procedure TPieLiveGraphDebuggerSession.CheckBreakpointsAfterActivity;
var
  R, W: Integer;
begin
  { 1. Hardware/VM F9 Node Breakpoint on TCastleBlueprint }
  if (FAttachedBlueprint <> nil) and FAttachedBlueprint.IsPausedAtBreakpoint then
  begin
    FSessionState := pdsPausedAtNodeBreakpoint;
    FPauseReasonSummary := Format('Hit F9 Node Breakpoint on %s.%s',
      [FAttachedBlueprint.BlueprintClassName, FAttachedBlueprint.PausedNodeId]);
    FEventLogLines.Add(Format('[Frame %d] %s', [FFrameIndex, FPauseReasonSummary]));
    RebuildCallStack;
    Exit;
  end;

  { 2. Conditional Pin / Blackboard Data Breakpoints }
  for R := 0 to High(FDataBreakpoints) do
    if FDataBreakpoints[R].Enabled then
      for W := 0 to High(FPinWatches) do
        if (FPinWatches[W].Domain = FDataBreakpoints[R].Domain) and
           SameText(FPinWatches[W].KeyOrPinName, FDataBreakpoints[R].KeyOrPinName) and
           (FPinWatches[W].LastChangedFrame = FFrameIndex) and
           ((FDataBreakpoints[R].ExpectedValueSubstring = '') or
            (Pos(LowerCase(FDataBreakpoints[R].ExpectedValueSubstring),
                 LowerCase(FPinWatches[W].LiveValueText)) > 0)) then
        begin
          Inc(FDataBreakpoints[R].HitCount);
          FSessionState := pdsPausedAtDataBreakpoint;
          FPauseReasonSummary := Format(
            'Hit Conditional Data Breakpoint: %s = "%s" (was "%s")',
            [FPinWatches[W].KeyOrPinName,
             FPinWatches[W].LiveValueText,
             FPinWatches[W].PreviousValueText]);
          FEventLogLines.Add(Format('[Frame %d] %s', [FFrameIndex, FPauseReasonSummary]));
          RebuildCallStack;
          Exit;
        end;
end;

procedure TPieLiveGraphDebuggerSession.AppendHistorySnapshot(const ANote: String);
var
  Snap: TPieFrameHistorySnapshot;
  I, EvalCnt: Integer;
begin
  Snap := Default(TPieFrameHistorySnapshot);
  Snap.FrameIndex := FFrameIndex;
  Snap.SimTimeSec := FSimTimeSec;
  Snap.SessionState := FSessionState;
  Snap.ActiveWireCount := ActiveGlowingWireCount(0.20);

  if FAttachedBlueprint <> nil then
  begin
    Snap.BpPausedNodeId := FAttachedBlueprint.PausedNodeId;
    if FAttachedBlueprint.ActiveExecTrace.Count > 0 then
      Snap.BpLastExecWire :=
        FAttachedBlueprint.ActiveExecTrace[FAttachedBlueprint.ActiveExecTrace.Count - 1];
  end;

  if FAttachedBehaviorTree <> nil then
  begin
    Snap.BtRunningLeafId := FAttachedBehaviorTree.RunningLeafNodeId;
    Snap.BtAbortCount := FAttachedBehaviorTree.AbortCount;
  end;

  if FAttachedStateTree <> nil then
    Snap.StateTreeActivePath := FAttachedStateTree.ActiveStatePath;

  if FAttachedAnimBlueprint <> nil then
  begin
    Snap.AnimActiveState := FAttachedAnimBlueprint.ActiveLocomotionState;
    EvalCnt := 0;
    for I := 0 to High(FAttachedAnimBlueprint.Nodes) do
      if FAttachedAnimBlueprint.Nodes[I].EvalCountThisTick > 0 then
        Inc(EvalCnt);
    Snap.AnimEvaluatedNodes := EvalCnt;
  end;

  Snap.SummaryLine := Format(
    'F#%d (%.2fs) | Wires:%d | BP:%s | BT:%s (Aborts:%d) | ST:%s | Anim:%s %s',
    [Snap.FrameIndex, Snap.SimTimeSec, Snap.ActiveWireCount,
      IfThen(Snap.BpPausedNodeId <> '', 'PAUSED@' + Snap.BpPausedNodeId,
       IfThen(Snap.BpLastExecWire <> '', Snap.BpLastExecWire, 'Idle')),
     IfThen(Snap.BtRunningLeafId <> '', Snap.BtRunningLeafId, '-'),
     Snap.BtAbortCount,
     IfThen(Snap.StateTreeActivePath <> '', Snap.StateTreeActivePath, '-'),
     IfThen(Snap.AnimActiveState <> '', Snap.AnimActiveState, '-'),
     IfThen(ANote <> '', '[' + ANote + ']', '')]);

  if Length(FFrameHistory) >= MaxHistoryFrames then
  begin
    for I := 0 to High(FFrameHistory) - 1 do
      FFrameHistory[I] := FFrameHistory[I + 1];
    FFrameHistory[High(FFrameHistory)] := Snap;
  end else
  begin
    I := Length(FFrameHistory);
    SetLength(FFrameHistory, I + 1);
    FFrameHistory[I] := Snap;
  end;
end;

procedure TPieLiveGraphDebuggerSession.CaptureImmediateSnapshot(const ANote: String);
begin
  HarvestBlueprintTraces;
  HarvestBehaviorTreeState;
  HarvestStateTreeState;
  HarvestAnimBlueprintState;
  CheckBreakpointsAfterActivity;
  RebuildCallStack;
  AppendHistorySnapshot(ANote);
end;

function TPieLiveGraphDebuggerSession.StepPieFrame(const ADeltaSec: Single): Boolean;
var
  Dt: Single;
begin
  if FSessionState <> pdsRunning then
    Exit(False);

  Dt := Max(0.001, ADeltaSec);
  Inc(FFrameIndex);
  FSimTimeSec := FSimTimeSec + Dt;
  FScrubbedHistoryIndex := -1;

  DecayWirePulses(Dt);

  if FAttachedBlueprint <> nil then
    FAttachedBlueprint.StepBlueprintTick(Dt);

  CoupleCrossGraphSignals;

  { Only advance downstream AI/Anim graphs if Blueprint didn't freeze mid-tick }
  if (FAttachedBlueprint = nil) or (not FAttachedBlueprint.IsPausedAtBreakpoint) then
  begin
    if FAttachedBehaviorTree <> nil then
      FAttachedBehaviorTree.TickBehaviorTree(Dt);
    if FAttachedStateTree <> nil then
      FAttachedStateTree.StepTree(Dt);
    if FAttachedAnimBlueprint <> nil then
      FAttachedAnimBlueprint.StepAnimBlueprint(Dt);
  end;

  HarvestBlueprintTraces;
  HarvestBehaviorTreeState;
  HarvestStateTreeState;
  HarvestAnimBlueprintState;
  CheckBreakpointsAfterActivity;
  RebuildCallStack;
  AppendHistorySnapshot;

  Result := True;
end;

function TPieLiveGraphDebuggerSession.TriggerOverlapEventInPie(
  const AOtherActorName: String): Boolean;
begin
  if FAttachedBlueprint = nil then Exit(False);
  Inc(FFrameIndex);
  FScrubbedHistoryIndex := -1;

  FAttachedBlueprint.ExecuteActorBeginOverlap(AOtherActorName);
  CoupleCrossGraphSignals;
  HarvestBlueprintTraces;
  HarvestBehaviorTreeState;
  HarvestStateTreeState;
  HarvestAnimBlueprintState;
  CheckBreakpointsAfterActivity;
  RebuildCallStack;
  AppendHistorySnapshot('BeginOverlap:' + AOtherActorName);
  Result := True;
end;

function TPieLiveGraphDebuggerSession.TriggerBehaviorTreeAlertStimulus(
  const AAlerted: Boolean): Boolean;
begin
  Result := (FAttachedBehaviorTree <> nil) or (FAttachedBlueprint <> nil) or
            (FAttachedStateTree <> nil);
  if not Result then Exit;

  if FAttachedBlueprint <> nil then
    FAttachedBlueprint.SetVariableBool('IsAlerted', AAlerted);
  if FAttachedBehaviorTree <> nil then
    FAttachedBehaviorTree.SetBlackboardBool('HasLineOfSight', AAlerted);
  if FAttachedStateTree <> nil then
  begin
    if AAlerted then
      FAttachedStateTree.SetParam('AlertLevel', 0.95)
    else
      FAttachedStateTree.SetParam('AlertLevel', 0.10);
  end;

  { If running, immediately tick AI + Anim graphs so Observer Abort preemption fires }
  if FSessionState = pdsRunning then
    StepPieFrame(1.0 / 30.0)
  else
    CaptureImmediateSnapshot('StimulusChanged');
end;

function TPieLiveGraphDebuggerSession.ToggleBlueprintNodeBreakpoint(
  const ANodeId: String): Boolean;
begin
  Result := (FAttachedBlueprint <> nil) and
            FAttachedBlueprint.ToggleNodeBreakpoint(ANodeId);
  if Result then
    FEventLogLines.Add(Format('[Breakpoint] Toggled F9 on %s', [ANodeId]));
end;

function TPieLiveGraphDebuggerSession.AddOrUpdateDataBreakpoint(
  const ADomain: TPieGraphDomain;
  const AKeyOrPinName, AExpectedValueSubstring: String): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FDataBreakpoints) do
    if (FDataBreakpoints[I].Domain = ADomain) and
       SameText(FDataBreakpoints[I].KeyOrPinName, AKeyOrPinName) then
    begin
      FDataBreakpoints[I].Enabled := True;
      FDataBreakpoints[I].ExpectedValueSubstring := AExpectedValueSubstring;
      Result := I;
      Exit;
    end;

  Result := Length(FDataBreakpoints);
  SetLength(FDataBreakpoints, Result + 1);
  FDataBreakpoints[Result].Enabled := True;
  FDataBreakpoints[Result].Domain := ADomain;
  FDataBreakpoints[Result].KeyOrPinName := AKeyOrPinName;
  FDataBreakpoints[Result].ExpectedValueSubstring := AExpectedValueSubstring;
  FDataBreakpoints[Result].HitCount := 0;
end;

procedure TPieLiveGraphDebuggerSession.ClearDataBreakpoints;
begin
  SetLength(FDataBreakpoints, 0);
end;

function TPieLiveGraphDebuggerSession.ResumeContinueF5: Boolean;
begin
  if FSessionState = pdsRunning then Exit(False);

  FSessionState := pdsRunning;
  FPauseReasonSummary := '';

  if (FAttachedBlueprint <> nil) and FAttachedBlueprint.IsPausedAtBreakpoint then
  begin
    FAttachedBlueprint.ResumeFromBreakpoint;
    CoupleCrossGraphSignals;
    HarvestBlueprintTraces;
    CheckBreakpointsAfterActivity;
  end;

  RebuildCallStack;
  AppendHistorySnapshot('ContinueF5');
  Result := True;
end;

function TPieLiveGraphDebuggerSession.StepSingleFrameF10(
  const ADeltaSec: Single): Boolean;
begin
  if FSessionState <> pdsRunning then
    ResumeContinueF5;
  if FSessionState = pdsRunning then
    Result := StepPieFrame(ADeltaSec)
  else
    Result := True;
end;

function TPieLiveGraphDebuggerSession.ScrubHistoryFrame(
  const AHistoryIndex: Integer;
  out OutSnapshot: TPieFrameHistorySnapshot): Boolean;
begin
  OutSnapshot := Default(TPieFrameHistorySnapshot);
  if AHistoryIndex < 0 then
  begin
    FScrubbedHistoryIndex := -1;
    if Length(FFrameHistory) > 0 then
      OutSnapshot := FFrameHistory[High(FFrameHistory)];
    Exit(Length(FFrameHistory) > 0);
  end;
  if AHistoryIndex > High(FFrameHistory) then
    Exit(False);
  FScrubbedHistoryIndex := AHistoryIndex;
  OutSnapshot := FFrameHistory[AHistoryIndex];
  Result := True;
end;

function TPieLiveGraphDebuggerSession.ActiveGlowingWireCount(
  const AMinIntensity: Single): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FWirePulses) do
    if FWirePulses[I].PulseIntensity01 >= AMinIntensity then
      Inc(Result);
end;

function TPieLiveGraphDebuggerSession.FindWirePulseIntensity(
  const ADomain: TPieGraphDomain;
  const AFromNodeId, AToNodeId: String): Single;
var
  I: Integer;
begin
  Result := 0.0;
  for I := 0 to High(FWirePulses) do
    if (FWirePulses[I].Domain = ADomain) and
       ((AFromNodeId = '') or SameText(FWirePulses[I].FromNodeId, AFromNodeId)) and
       ((AToNodeId = '') or SameText(FWirePulses[I].ToNodeId, AToNodeId)) then
      Result := Max(Result, FWirePulses[I].PulseIntensity01);
end;

function TPieLiveGraphDebuggerSession.FindPinWatchText(
  const ADomain: TPieGraphDomain; const AKeyOrPinName: String): String;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FPinWatches) do
    if (FPinWatches[I].Domain = ADomain) and
       SameText(FPinWatches[I].KeyOrPinName, AKeyOrPinName) then
      Exit(FPinWatches[I].LiveValueText);
end;

function TPieLiveGraphDebuggerSession.BuildDiagnosticReport: String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('=== UE 5.5 PIE Live Multi-Graph Wire Debugger Report ===');
    SL.Add(Format('Session State    : %s', [SessionStateDisplayName(FSessionState)]));
    if FPauseReasonSummary <> '' then
      SL.Add(Format('Pause Reason     : %s', [FPauseReasonSummary]));
    SL.Add(Format('PIE Frame / Time : #%d (%.3f s) | History Ring: %d/%d frames',
      [FFrameIndex, FSimTimeSec, Length(FFrameHistory), MaxHistoryFrames]));
    SL.Add(Format('Debug Filter     : "%s" | Cross-Graph Signal Sync: %s',
      [IfThen(FDebugObjectFilter <> '', FDebugObjectFilter, '<All PIE Instances>'),
       BoolToStr(FSyncCrossGraphSignals, 'ON', 'OFF')]));
    SL.Add(Format('Glowing Wires    : %d active / %d total recorded | Pin Watches: %d',
      [ActiveGlowingWireCount(0.05), Length(FWirePulses), Length(FPinWatches)]));
    SL.Add('');

    SL.Add('--- Call Stack & Multi-Graph Execution Cursor ---');
    for I := 0 to FCallStackLines.Count - 1 do
      SL.Add(FCallStackLines[I]);
    SL.Add('');

    SL.Add('--- Active Wire Heat Pulses (Intensity > 0.05) ---');
    for I := 0 to High(FWirePulses) do
      if FWirePulses[I].PulseIntensity01 >= 0.05 then
        SL.Add(Format('  [%s] %s:%d -> %s:%d | Heat=%.0f%% | Fires=%d | %s',
          [DomainDisplayName(FWirePulses[I].Domain),
           FWirePulses[I].FromNodeId, FWirePulses[I].FromPinIndex,
           FWirePulses[I].ToNodeId, FWirePulses[I].ToPinIndex,
           FWirePulses[I].PulseIntensity01 * 100.0,
           FWirePulses[I].FireCountTotal,
           FWirePulses[I].StatusBadge]));
    SL.Add('');

    SL.Add('--- Live Pin, Variable & Blackboard Watch Table ---');
    for I := 0 to High(FPinWatches) do
      SL.Add(Format('  %s[%s] %s (%s) = %s  (changed F#%d)',
        [IfThen(FPinWatches[I].HasDataBreakpoint, '[DATA-BP] ', ''),
         FPinWatches[I].OwnerName,
         FPinWatches[I].KeyOrPinName,
         FPinWatches[I].PinTypeName,
         FPinWatches[I].LiveValueText,
         FPinWatches[I].LastChangedFrame]));
    SL.Add('');

    SL.Add('--- Visual Logger (vislog) Recent Frame Timeline ---');
    for I := Max(0, Length(FFrameHistory) - 8) to High(FFrameHistory) do
      SL.Add('  ' + FFrameHistory[I].SummaryLine);

    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

{ Sandbox Builder ------------------------------------------------------------ }

function SpawnMultiGraphPieDebugSandboxInDesign(
  const ADesignRoot: TComponent; const AOwner: TComponent;
  const ASession: TPieLiveGraphDebuggerSession): TCastleTransform;
var
  Existing: TComponent;
  WorldRoot, GuardRoot: TCastleTransform;
  Bp: TCastleBlueprint;
  Bt: TCastleBehaviorTree;
  St: TCastleStateTreeBehavior;
  Abp: TCastleAnimBlueprint;
  N: TBlueprintNode;
begin
  Result := nil;
  WorldRoot := ResolveWorldTransformRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  Existing := AOwner.FindComponent('PIE_TacticalGuardActor');
  if Existing is TCastleTransform then
    FreeAndNil(Existing);

  GuardRoot := TCastleTransform.Create(AOwner);
  GuardRoot.Name := 'PIE_TacticalGuardActor';
  WorldRoot.Add(GuardRoot);

  { 1. Blueprint Controller with Patrol Spin Tick + Overlap Alert Branch [F9 Breakpoint] }
  Bp := TCastleBlueprint.Create(AOwner);
  Bp.Name := 'BP_GuardController';
  Bp.Preset := bppCustom;
  Bp.ClearAllGraphs;
  Bp.BlueprintClassName := 'BP_GuardController';
  Bp.BreakpointsEnabled := True;

  Bp.AddOrUpdateVariable('IsAlerted', bptBool, TBlueprintValue.FromBool(False), True, 'AI');
  Bp.AddOrUpdateVariable('PatrolSpeedMps', bptFloat, TBlueprintValue.FromFloat(1.85), True, 'Movement');
  Bp.AddOrUpdateVariable('SpinSpeedDeg', bptFloat, TBlueprintValue.FromFloat(55.0), True, 'Movement');

  { EventBeginPlay -> PrintString }
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_Begin', bgkEventGraph, bnkEventBeginPlay, 40, 48));
  N := TCastleBlueprint.MakeDefaultNode('EG_InitPrint', bgkEventGraph, bnkPrintString, 260, 48);
  N.DefaultStr0 := 'Guard PIE Multi-Graph Rig Armed';
  Bp.AddOrUpdateNode(N);
  Bp.ConnectExec(bgkEventGraph, 'EG_Begin', 0, 'EG_InitPrint', 0);

  { EventTick -> SpinSpeedDeg * Dt -> AddLocalRotationYaw }
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_Tick', bgkEventGraph, bnkEventTick, 40, 152));
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_GetSpin', bgkEventGraph, bnkGetVariable, 40, 245, 'SpinSpeedDeg'));
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_MulYaw', bgkEventGraph, bnkMultiplyFloat, 250, 200));
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_RotYaw', bgkEventGraph, bnkAddLocalRotationYaw, 470, 152));
  Bp.ConnectExec(bgkEventGraph, 'EG_Tick', 0, 'EG_RotYaw', 0);
  Bp.ConnectData(bgkEventGraph, 'EG_Tick', 0, 'EG_MulYaw', 0);
  Bp.ConnectData(bgkEventGraph, 'EG_GetSpin', 0, 'EG_MulYaw', 1);
  Bp.ConnectData(bgkEventGraph, 'EG_MulYaw', 0, 'EG_RotYaw', 0);

  { EventBeginOverlap -> Set IsAlerted=True -> [F9 Breakpoint] Branch -> AlertPrint }
  Bp.AddOrUpdateNode(TCastleBlueprint.MakeDefaultNode('EG_Overlap', bgkEventGraph, bnkEventBeginOverlap, 40, 340));
  N := TCastleBlueprint.MakeDefaultNode('EG_SetAlerted', bgkEventGraph, bnkSetVariable, 250, 340, 'IsAlerted');
  N.DefaultBool0 := True;
  Bp.AddOrUpdateNode(N);
  N := TCastleBlueprint.MakeDefaultNode('EG_BranchAlert', bgkEventGraph, bnkBranch, 470, 340);
  N.HasBreakpoint := True; { Armed F9 node breakpoint ready for PIE hit! }
  Bp.AddOrUpdateNode(N);
  N := TCastleBlueprint.MakeDefaultNode('EG_AlertPrint', bgkEventGraph, bnkPrintString, 690, 340);
  N.DefaultStr0 := 'INTRUDER DETECTED - Escalating BT & StateTree!';
  Bp.AddOrUpdateNode(N);

  Bp.ConnectExec(bgkEventGraph, 'EG_Overlap', 0, 'EG_SetAlerted', 0);
  Bp.ConnectExec(bgkEventGraph, 'EG_SetAlerted', 0, 'EG_BranchAlert', 0);
  Bp.ConnectData(bgkEventGraph, 'EG_SetAlerted', 0, 'EG_BranchAlert', 0);
  Bp.ConnectExec(bgkEventGraph, 'EG_BranchAlert', 0, 'EG_AlertPrint', 0);
  Bp.CompileBlueprint;
  GuardRoot.Add(Bp);

  { 2. BehaviorTree with Tactical Observer Aborts }
  Bt := TCastleBehaviorTree.Create(AOwner);
  Bt.Name := 'BT_GuardTactical';
  Bt.Translation := Vector3(-1.8, 0.0, 0.0);
  Bt.Preset := btpTacticalGuardObserverAborts;
  Bt.ValidateBehaviorTree;
  GuardRoot.Add(Bt);

  { 3. Hierarchical StateTree Squad Behavior }
  St := TCastleStateTreeBehavior.Create(AOwner);
  St.Name := 'ST_SquadCommander';
  St.AutoStepInUpdate := False;
  St.Preset := stpTacticalGuardSquad;
  St.RestartFromRoot;
  GuardRoot.AddBehavior(St);

  { 4. Articulated 3D AnimBlueprint Pose Rig }
  Abp := TCastleAnimBlueprint.Create(AOwner);
  Abp.Name := 'ABP_GuardLocomotion';
  Abp.Translation := Vector3(1.4, 0.0, 0.0);
  Abp.Preset := abpLocomotionUpperBodyAimAndFootIk;
  Abp.ValidateAnimGraph;
  GuardRoot.Add(Abp);

  Bp.ExecuteBeginPlay;

  if ASession <> nil then
  begin
    ASession.AttachToDesignRoot(ADesignRoot, 'PIE_TacticalGuardActor');
    ASession.StepPieFrame(1.0 / 30.0);
    ASession.StepPieFrame(1.0 / 30.0);
  end;

  Result := GuardRoot;
end;

end.

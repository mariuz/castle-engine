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

{ Unreal Engine 5.5 `ZoneGraph` Pedestrian Cubic-Bezier Lanes &
  `MassSmartObject` Atomic Slot Reservation Solver
  (@link(TZoneGraphSmartObjectSimulator) — `AZoneShape`, `FZoneGraphStorage` &
  `UMassSmartObjectHandler` Parity, Phase 428). }
unit ToolZoneGraphSmartObjects;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TZoneTrafficSignalMode = (
    ztsWalkCrosswalkOpen,
    ztsVehiclePriorityHold,
    ztsRushHourPlazaSurge
  );

  TSmartObjectSlotState = (
    sossFree,
    sossClaimedApproach,
    sossOccupiedActive,
    sossCooldownRelease
  );

  TZoneBezierLane = record
    LaneIndex: Integer;
    LaneName: String;
    LaneWidthM: Single;
    IsCrosswalk: Boolean;
    TagPassable: Boolean;
    P0, P1, P2, P3: TVector3;
    ArcLengthM: Single;
  end;

  TSmartObjectSlotRecord = record
    SlotHandleId: Integer;
    StationName: String;
    ActivityTag: String;
    WorldPos: TVector3;
    ForwardDir: TVector3;
    State: TSmartObjectSlotState;
    ClaimantEntityId: Integer;
    RemainingUseSec: Single;
  end;

  TMassPedestrianAgent = record
    EntityId: Integer;
    LaneIndex: Integer;
    SplineT: Single;
    SpeedMps: Single;
    WorldPos: TVector3;
    ClaimedSlotHandle: Integer;
    WaitingAtCrosswalk: Boolean;
  end;

  TZoneGraphSmartObjectReport = record
    TrafficMode: TZoneTrafficSignalMode;
    TotalBezierLanes: Integer;
    OpenCrosswalkLanes: Integer;
    TotalSmartObjectSlots: Integer;
    ClaimedOrOccupiedSlots: Integer;
    SlotConflictCount: Integer;
    ActivePedestrianCount: Integer;
    WaitingAtRedSignalCount: Integer;
    TotalNetworkArcLengthM: Single;
    MeanPedestrianSpeedMps: Single;
  end;

  { Evaluates cubic Bezier `AZoneShape` sidewalk/crosswalk lanes, tag-gated
    intersection signals, and conflict-free `UMassSmartObjectHandler` slot
    claim/use/release lifecycles across `24` `MassEntity` pedestrians. }
  TZoneGraphSmartObjectSimulator = class
  private
    FTrafficMode: TZoneTrafficSignalMode;
    FSimTimeSec: Single;
    FLanes: array[0..7] of TZoneBezierLane;
    FSlots: array[0..11] of TSmartObjectSlotRecord;
    FAgents: array[0..23] of TMassPedestrianAgent;
    FLastReport: TZoneGraphSmartObjectReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    class function EvalCubicBezier(const P0, P1, P2, P3: TVector3; const T: Single): TVector3;
    class function EvalCubicBezierTangent(const P0, P1, P2, P3: TVector3; const T: Single): TVector3;

    function SimulateZoneGraphStep: TZoneGraphSmartObjectReport;
    function GetLane(const AIndex: Integer): TZoneBezierLane;
    function GetSlot(const AIndex: Integer): TSmartObjectSlotRecord;
    function GetAgent(const AIndex: Integer): TMassPedestrianAgent;
    function SpawnZoneGraphPlazaInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function TrafficModeTitle(const AMode: TZoneTrafficSignalMode): String;
    class function SlotStateTitle(const AState: TSmartObjectSlotState): String;
    class function BuildMarkdownReport(const AReport: TZoneGraphSmartObjectReport;
      const ASim: TZoneGraphSmartObjectSimulator): String;

    property TrafficMode: TZoneTrafficSignalMode read FTrafficMode write FTrafficMode;
    property SimTimeSec: Single read FSimTimeSec write FSimTimeSec;
    property LastReport: TZoneGraphSmartObjectReport read FLastReport;
  end;

implementation

constructor TZoneGraphSmartObjectSimulator.Create;
begin
  inherited Create;
  FTrafficMode := ztsWalkCrosswalkOpen;
  FSimTimeSec := 4.2;
  SimulateZoneGraphStep;
end;

function TZoneGraphSmartObjectSimulator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TZoneGraphSmartObjectSimulator.EvalCubicBezier(
  const P0, P1, P2, P3: TVector3; const T: Single): TVector3;
var
  U, UU, UUU, TT, TTT: Single;
begin
  U := 1.0 - EnsureRange(T, 0.0, 1.0);
  TT := EnsureRange(T, 0.0, 1.0) * EnsureRange(T, 0.0, 1.0);
  UU := U * U;
  UUU := UU * U;
  TTT := TT * EnsureRange(T, 0.0, 1.0);
  Result := (P0 * UUU) + (P1 * (3.0 * UU * EnsureRange(T, 0.0, 1.0))) +
            (P2 * (3.0 * U * TT)) + (P3 * TTT);
end;

class function TZoneGraphSmartObjectSimulator.EvalCubicBezierTangent(
  const P0, P1, P2, P3: TVector3; const T: Single): TVector3;
var
  ClampedT, U: Single;
  Raw: TVector3;
begin
  ClampedT := EnsureRange(T, 0.0, 1.0);
  U := 1.0 - ClampedT;
  Raw := ((P1 - P0) * (3.0 * U * U)) +
         ((P2 - P1) * (6.0 * U * ClampedT)) +
         ((P3 - P2) * (3.0 * ClampedT * ClampedT));
  if Raw.LengthSqr > 1e-6 then
    Result := Raw.Normalize
  else
    Result := Vector3(0, 0, 1);
end;

class function TZoneGraphSmartObjectSimulator.TrafficModeTitle(
  const AMode: TZoneTrafficSignalMode): String;
begin
  case AMode of
    ztsWalkCrosswalkOpen:   Result := 'WALK Signal Green (Crosswalk Tag Open)';
    ztsVehiclePriorityHold: Result := 'DON''T WALK Red Hold (Crosswalk Tag Blocked)';
    ztsRushHourPlazaSurge:  Result := 'Rush-Hour Plaza Surge (High SmartObject Demand)';
  end;
end;

class function TZoneGraphSmartObjectSimulator.SlotStateTitle(
  const AState: TSmartObjectSlotState): String;
begin
  case AState of
    sossFree:            Result := 'Free';
    sossClaimedApproach: Result := 'Claimed';
    sossOccupiedActive:  Result := 'Occupied';
    sossCooldownRelease: Result := 'Cooldown';
  end;
end;

function TZoneGraphSmartObjectSimulator.SimulateZoneGraphStep: TZoneGraphSmartObjectReport;
const
  STATION_NAMES: array[0..2] of String = (
    'SO_ParkBench_North', 'SO_CoffeeKiosk_East', 'SO_TransitShelter_West'
  );
  ACTIVITY_TAGS: array[0..2] of String = (
    'Activity.SitRead', 'Activity.OrderEspresso', 'Activity.CheckTransitMap'
  );
var
  I, K, SIdx, LocalSlot, TargetSlot, ClaimCount: Integer;
  CrosswalkOpen: Boolean;
  PrevPt, CurPt: TVector3;
  AccLen, SpeedSum, RawT: Single;
  SlotOwnerCheck: array[0..11] of Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.TrafficMode := FTrafficMode;
  CrosswalkOpen := FTrafficMode <> ztsVehiclePriorityHold;

  { 1. Build 8 Cubic Bezier AZoneShape Lanes (4 Sidewalk + 2 Crosswalk + 2 Plaza Arcs) }
  FLanes[0].P0 := Vector3(-2.6, 0.04, -2.4); FLanes[0].P1 := Vector3(-1.0, 0.04, -2.55);
  FLanes[0].P2 := Vector3( 1.0, 0.04, -2.55); FLanes[0].P3 := Vector3( 2.6, 0.04, -2.4);
  FLanes[0].LaneName := 'Sidewalk_North_EB'; FLanes[0].IsCrosswalk := False;

  FLanes[1].P0 := Vector3( 2.6, 0.04,  2.4); FLanes[1].P1 := Vector3( 1.0, 0.04,  2.55);
  FLanes[1].P2 := Vector3(-1.0, 0.04,  2.55); FLanes[1].P3 := Vector3(-2.6, 0.04,  2.4);
  FLanes[1].LaneName := 'Sidewalk_South_WB'; FLanes[1].IsCrosswalk := False;

  FLanes[2].P0 := Vector3(-2.55, 0.04,  2.3); FLanes[2].P1 := Vector3(-2.70, 0.04,  0.8);
  FLanes[2].P2 := Vector3(-2.70, 0.04, -0.8); FLanes[2].P3 := Vector3(-2.55, 0.04, -2.3);
  FLanes[2].LaneName := 'Sidewalk_West_NB'; FLanes[2].IsCrosswalk := False;

  FLanes[3].P0 := Vector3( 2.55, 0.04, -2.3); FLanes[3].P1 := Vector3( 2.70, 0.04, -0.8);
  FLanes[3].P2 := Vector3( 2.70, 0.04,  0.8); FLanes[3].P3 := Vector3( 2.55, 0.04,  2.3);
  FLanes[3].LaneName := 'Sidewalk_East_SB'; FLanes[3].IsCrosswalk := False;

  FLanes[4].P0 := Vector3(-0.75, 0.04, -2.35); FLanes[4].P1 := Vector3(-0.75, 0.04, -0.80);
  FLanes[4].P2 := Vector3(-0.75, 0.04,  0.80); FLanes[4].P3 := Vector3(-0.75, 0.04,  2.35);
  FLanes[4].LaneName := 'Crosswalk_CenterWest'; FLanes[4].IsCrosswalk := True;

  FLanes[5].P0 := Vector3( 0.75, 0.04,  2.35); FLanes[5].P1 := Vector3( 0.75, 0.04,  0.80);
  FLanes[5].P2 := Vector3( 0.75, 0.04, -0.80); FLanes[5].P3 := Vector3( 0.75, 0.04, -2.35);
  FLanes[5].LaneName := 'Crosswalk_CenterEast'; FLanes[5].IsCrosswalk := True;

  FLanes[6].P0 := Vector3(-2.45, 0.04, -2.25); FLanes[6].P1 := Vector3(-1.45, 0.04, -1.25);
  FLanes[6].P2 := Vector3(-1.25, 0.04, -1.45); FLanes[6].P3 := Vector3(-0.35, 0.04, -2.25);
  FLanes[6].LaneName := 'PlazaArc_NorthWest'; FLanes[6].IsCrosswalk := False;

  FLanes[7].P0 := Vector3( 2.45, 0.04,  2.25); FLanes[7].P1 := Vector3( 1.45, 0.04,  1.25);
  FLanes[7].P2 := Vector3( 1.25, 0.04,  1.45); FLanes[7].P3 := Vector3( 0.35, 0.04,  2.25);
  FLanes[7].LaneName := 'PlazaArc_SouthEast'; FLanes[7].IsCrosswalk := False;

  Result.TotalBezierLanes := 8;
  for I := 0 to 7 do
  begin
    FLanes[I].LaneIndex := I;
    FLanes[I].LaneWidthM := 1.40;
    FLanes[I].TagPassable := (not FLanes[I].IsCrosswalk) or CrosswalkOpen;
    if FLanes[I].IsCrosswalk and FLanes[I].TagPassable then
      Inc(Result.OpenCrosswalkLanes);

    AccLen := 0.0;
    PrevPt := FLanes[I].P0;
    for K := 1 to 16 do
    begin
      CurPt := EvalCubicBezier(FLanes[I].P0, FLanes[I].P1, FLanes[I].P2, FLanes[I].P3, K / 16.0);
      AccLen := AccLen + (CurPt - PrevPt).Length;
      PrevPt := CurPt;
    end;
    FLanes[I].ArcLengthM := AccLen;
    Result.TotalNetworkArcLengthM := Result.TotalNetworkArcLengthM + AccLen;
  end;

  { 2. Initialize 12 USmartObjectDefinition Slots across 3 Plaza Stations }
  for I := 0 to 11 do
  begin
    SIdx := I div 4;
    LocalSlot := I mod 4;
    FSlots[I].SlotHandleId := 100 + I;
    FSlots[I].StationName := STATION_NAMES[SIdx];
    FSlots[I].ActivityTag := ACTIVITY_TAGS[SIdx];
    FSlots[I].State := sossFree;
    FSlots[I].ClaimantEntityId := -1;
    FSlots[I].RemainingUseSec := 0.0;
    SlotOwnerCheck[I] := -1;

    case SIdx of
      0: begin
           FSlots[I].WorldPos := Vector3(-1.35 + LocalSlot * 0.52, 0.06, -2.92);
           FSlots[I].ForwardDir := Vector3(0, 0, 1);
         end;
      1: begin
           FSlots[I].WorldPos := Vector3(2.96, 0.06, -0.85 + LocalSlot * 0.56);
           FSlots[I].ForwardDir := Vector3(-1, 0, 0);
         end;
    else
      begin
        FSlots[I].WorldPos := Vector3(-2.96, 0.06, -0.85 + LocalSlot * 0.56);
        FSlots[I].ForwardDir := Vector3(1, 0, 0);
      end;
    end;
  end;
  Result.TotalSmartObjectSlots := 12;

  { 3. Advance 24 MassEntity Pedestrians + Conflict-Free Atomic Slot Claims }
  Result.ActivePedestrianCount := 24;
  ClaimCount := IfThen(FTrafficMode = ztsRushHourPlazaSurge, 11, 8);
  SpeedSum := 0.0;

  for I := 0 to 23 do
  begin
    FAgents[I].EntityId := 1000 + I;
    FAgents[I].LaneIndex := I mod 8;
    FAgents[I].ClaimedSlotHandle := -1;
    FAgents[I].WaitingAtCrosswalk := False;

    if I < ClaimCount then
    begin
      TargetSlot := I;
      if SlotOwnerCheck[TargetSlot] = -1 then
      begin
        SlotOwnerCheck[TargetSlot] := FAgents[I].EntityId;
        FSlots[TargetSlot].ClaimantEntityId := FAgents[I].EntityId;
        FAgents[I].ClaimedSlotHandle := FSlots[TargetSlot].SlotHandleId;
        if (I mod 3) = 0 then
        begin
          FSlots[TargetSlot].State := sossClaimedApproach;
          FSlots[TargetSlot].RemainingUseSec := 6.5;
          RawT := Frac(0.18 * I + FSimTimeSec * 0.14);
          FAgents[I].SplineT := RawT;
          FAgents[I].SpeedMps := 1.38;
          FAgents[I].WorldPos := Lerp(0.65,
            EvalCubicBezier(FLanes[FAgents[I].LaneIndex].P0, FLanes[FAgents[I].LaneIndex].P1,
                            FLanes[FAgents[I].LaneIndex].P2, FLanes[FAgents[I].LaneIndex].P3, RawT),
            FSlots[TargetSlot].WorldPos);
        end else
        begin
          FSlots[TargetSlot].State := sossOccupiedActive;
          FSlots[TargetSlot].RemainingUseSec := 4.2 + (I mod 4) * 1.3;
          FAgents[I].SplineT := 0.5;
          FAgents[I].SpeedMps := 0.0;
          FAgents[I].WorldPos := FSlots[TargetSlot].WorldPos;
        end;
        Inc(Result.ClaimedOrOccupiedSlots);
      end else
        Inc(Result.SlotConflictCount);
    end else
    begin
      RawT := Frac(0.11 * I + FSimTimeSec * 0.19);
      if FLanes[FAgents[I].LaneIndex].IsCrosswalk and (not CrosswalkOpen) then
      begin
        { Curbside queue stop before blocked crosswalk ZoneGraph tag }
        FAgents[I].SplineT := EnsureRange(0.06 + (I mod 3) * 0.05, 0.04, 0.18);
        FAgents[I].SpeedMps := 0.0;
        FAgents[I].WaitingAtCrosswalk := True;
        Inc(Result.WaitingAtRedSignalCount);
      end else
      begin
        FAgents[I].SplineT := RawT;
        FAgents[I].SpeedMps := IfThen(FTrafficMode = ztsRushHourPlazaSurge, 1.62, 1.34);
      end;
      FAgents[I].WorldPos := EvalCubicBezier(
        FLanes[FAgents[I].LaneIndex].P0, FLanes[FAgents[I].LaneIndex].P1,
        FLanes[FAgents[I].LaneIndex].P2, FLanes[FAgents[I].LaneIndex].P3,
        FAgents[I].SplineT);
    end;
    SpeedSum := SpeedSum + FAgents[I].SpeedMps;
  end;

  Result.MeanPedestrianSpeedMps := SpeedSum / 24.0;
  FLastReport := Result;
end;

function TZoneGraphSmartObjectSimulator.GetLane(const AIndex: Integer): TZoneBezierLane;
begin
  Result := FLanes[EnsureRange(AIndex, 0, 7)];
end;

function TZoneGraphSmartObjectSimulator.GetSlot(const AIndex: Integer): TSmartObjectSlotRecord;
begin
  Result := FSlots[EnsureRange(AIndex, 0, 11)];
end;

function TZoneGraphSmartObjectSimulator.GetAgent(const AIndex: Integer): TMassPedestrianAgent;
begin
  Result := FAgents[EnsureRange(AIndex, 0, 23)];
end;

function TZoneGraphSmartObjectSimulator.SpawnZoneGraphPlazaInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  PosList, ColList: TVector3List;
  IdxList: TInt32List;
  I, K: Integer;
  LaneCol, SlotCol, AgentCol, Pt: TVector3;

  procedure EmitBox(const ACenter, AHalf, ACol: TVector3);
  var
    BV: Integer;
    P: array[0..7] of TVector3;
  begin
    BV := PosList.Count;
    P[0] := ACenter + Vector3(-AHalf.X, -AHalf.Y,  AHalf.Z);
    P[1] := ACenter + Vector3( AHalf.X, -AHalf.Y,  AHalf.Z);
    P[2] := ACenter + Vector3( AHalf.X,  AHalf.Y,  AHalf.Z);
    P[3] := ACenter + Vector3(-AHalf.X,  AHalf.Y,  AHalf.Z);
    P[4] := ACenter + Vector3(-AHalf.X, -AHalf.Y, -AHalf.Z);
    P[5] := ACenter + Vector3( AHalf.X, -AHalf.Y, -AHalf.Z);
    P[6] := ACenter + Vector3( AHalf.X,  AHalf.Y, -AHalf.Z);
    P[7] := ACenter + Vector3(-AHalf.X,  AHalf.Y, -AHalf.Z);
    PosList.AddRange([P[0], P[1], P[2], P[3], P[4], P[5], P[6], P[7]]);
    ColList.AddRange([ACol, ACol, ACol*1.14, ACol*1.14, ACol*0.76, ACol*0.76, ACol*0.95, ACol*0.95]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  SimulateZoneGraphStep;

  Existing := AOwner.FindComponent('ZoneGraph_SmartObjectPlazaScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'ZoneGraph_SmartObjectPlazaScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.42;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Asphalt Roadway + Raised Granite Sidewalk Blocks }
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.45, 0.05, 3.45), Vector3(0.14, 0.15, 0.18));
  EmitBox(Vector3(0.0, 0.01, -2.75), Vector3(3.35, 0.03, 0.62), Vector3(0.24, 0.26, 0.30));
  EmitBox(Vector3(0.0, 0.01,  2.75), Vector3(3.35, 0.03, 0.62), Vector3(0.24, 0.26, 0.30));

  { 8 Cubic Bezier AZoneShape Lane Ribbons }
  for I := 0 to 7 do
  begin
    if FLanes[I].IsCrosswalk then
    begin
      if FLanes[I].TagPassable then
        LaneCol := Vector3(0.20, 0.88, 0.56)
      else
        LaneCol := Vector3(0.92, 0.28, 0.26);
    end else
      LaneCol := Vector3(0.22, 0.62, 0.96);

    for K := 0 to 13 do
    begin
      Pt := EvalCubicBezier(FLanes[I].P0, FLanes[I].P1, FLanes[I].P2, FLanes[I].P3, (K + 0.5) / 14.0);
      EmitBox(Pt, Vector3(0.13, 0.02, 0.13), LaneCol);
    end;
  end;

  { 12 USmartObjectDefinition Stations & Slot Markers }
  for I := 0 to 11 do
  begin
    case FSlots[I].State of
      sossFree:            SlotCol := Vector3(0.32, 0.82, 0.48);
      sossClaimedApproach: SlotCol := Vector3(0.96, 0.76, 0.22);
      sossOccupiedActive:  SlotCol := Vector3(0.94, 0.42, 0.20);
    else
      SlotCol := Vector3(0.45, 0.52, 0.68);
    end;
    EmitBox(FSlots[I].WorldPos + Vector3(0, 0.08, 0), Vector3(0.18, 0.10, 0.18), SlotCol);
  end;

  { 24 MassEntity Pedestrian Agents }
  for I := 0 to 23 do
  begin
    if FAgents[I].ClaimedSlotHandle >= 0 then
      AgentCol := Vector3(0.98, 0.78, 0.24)
    else if FAgents[I].WaitingAtCrosswalk then
      AgentCol := Vector3(0.96, 0.32, 0.32)
    else
      AgentCol := Vector3(0.34, 0.86, 0.98);
    EmitBox(FAgents[I].WorldPos + Vector3(0, 0.28, 0), Vector3(0.09, 0.26, 0.09), AgentCol);
    EmitBox(FAgents[I].WorldPos + Vector3(0, 0.62, 0), Vector3(0.07, 0.07, 0.07), AgentCol * 1.12);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TZoneGraphSmartObjectSimulator.BuildMarkdownReport(
  const AReport: TZoneGraphSmartObjectReport;
  const ASim: TZoneGraphSmartObjectSimulator): String;
var
  SL: TStringList;
  I: Integer;
  SlotRec: TSmartObjectSlotRecord;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `ZoneGraph` Pedestrian Lanes & `MassSmartObject` Studio (`AZoneShape`)');
    SL.Add('');
    SL.Add(Format('- **Intersection Signal Policy**: **%s**', [TrafficModeTitle(AReport.TrafficMode)]));
    SL.Add(Format('- **Cubic Bezier Network**: `%d` `AZoneShape` lanes (`%.1f m` arc length | `%d` open crosswalks)',
      [AReport.TotalBezierLanes, AReport.TotalNetworkArcLengthM, AReport.OpenCrosswalkLanes]));
    SL.Add(Format('- **`USmartObjectDefinition` Audit**: `%d / %d` slots claimed/occupied | **`%d` reservation conflicts**',
      [AReport.ClaimedOrOccupiedSlots, AReport.TotalSmartObjectSlots, AReport.SlotConflictCount]));
    SL.Add(Format('- **`MassEntity` Crowd**: `%d` pedestrians | `%d` curbside waiting | Mean speed `%.2f m/s`',
      [AReport.ActivePedestrianCount, AReport.WaitingAtRedSignalCount, AReport.MeanPedestrianSpeedMps]));
    SL.Add('');
    SL.Add('## `UMassSmartObjectHandler` Slot Table');
    for I := 0 to 11 do
    begin
      SlotRec := ASim.GetSlot(I);
      SL.Add(Format('- **Slot `#%d` (`%s`)**: `%s` | State **%s** | Claimant `%d` (`%.1f s` rem)',
        [SlotRec.SlotHandleId, SlotRec.StationName, SlotRec.ActivityTag,
         SlotStateTitle(SlotRec.State), SlotRec.ClaimantEntityId, SlotRec.RemainingUseSec]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

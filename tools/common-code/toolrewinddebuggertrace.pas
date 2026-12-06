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
  (@link(TRewindDebuggerAnimTrace) — `SRewindDebugger` Parity, Phase 464 —
  184 UE Studios). }
unit ToolRewindDebuggerTrace;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TRewindScrubBookmark = (
    rsbInertializationSmoothBlend,
    rsbRawSnapPopAnomalyFrame142,
    rsbPoseSearchPivotMatchFrame210
  );

  TRewindDebuggerTrackRow = record
    TrackLabel: String;
    ProviderKind: String;
    ActiveValueDesc: String;
    NormalizedHeat: Single;
    PopAnomalyFlag: Boolean;
  end;

  TRewindDebuggerTraceReport = record
    ActiveBookmark: TRewindScrubBookmark;
    ScrubFrameIndex: Integer;
    ScrubTimeSec: Single;
    MaxBoneAngularVelDegFrame: Single;
    PoseSearchDbCost: Single;
    InertializationWeight: Single;
    DetectedPopAnomalies: Integer;
    RingBufferSizeMB: Single;
  end;

  { Simulates UE 5.5 `Window -> Animation -> Rewind Debugger` (`SRewindDebugger`)
    scrubbing synchronized `TraceServices` animation tracks frame-by-frame. }
  TRewindDebuggerAnimTrace = class
  private
    FBookmark: TRewindScrubBookmark;
    FTracks: array[0..5] of TRewindDebuggerTrackRow;
    FLastReport: TRewindDebuggerTraceReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function ScrubTraceFrame: TRewindDebuggerTraceReport;
    function GetTrackRow(const AIndex: Integer): TRewindDebuggerTrackRow;
    function SpawnScrubbedPoseInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BookmarkTitle(const ABookmark: TRewindScrubBookmark): String;
    class function BuildMarkdownReport(const AReport: TRewindDebuggerTraceReport;
      const ATrace: TRewindDebuggerAnimTrace): String;

    property Bookmark: TRewindScrubBookmark read FBookmark write FBookmark;
    property LastReport: TRewindDebuggerTraceReport read FLastReport;
  end;

implementation

constructor TRewindDebuggerAnimTrace.Create;
begin
  inherited Create;
  FBookmark := rsbInertializationSmoothBlend;
  ScrubTraceFrame;
end;

function TRewindDebuggerAnimTrace.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TRewindDebuggerAnimTrace.BookmarkTitle(
  const ABookmark: TRewindScrubBookmark): String;
begin
  case ABookmark of
    rsbInertializationSmoothBlend:   Result := 'Frame 148 (2.47s): Inertialization Smooth Decay (0 Pose Pops)';
    rsbRawSnapPopAnomalyFrame142:    Result := 'Frame 142 (2.37s): Unblended Montage Interrupt (26.4 deg/f Pop!)';
    rsbPoseSearchPivotMatchFrame210: Result := 'Frame 210 (3.50s): PoseSearch 180-deg Plant-Pivot Match (Cost 0.14)';
  end;
end;

function TRewindDebuggerAnimTrace.ScrubTraceFrame: TRewindDebuggerTraceReport;
const
  Labels: array[0..5] of String = (
    'AnimInstance_HeroLocomotion',
    'Slot_UpperBodyMontage',
    'Node_InertializationDecay',
    'Node_PoseSearchDatabase',
    'Node_FootPlacementPelvisIK',
    'Track_AnimNotifyEvents'
  );
  Kinds: array[0..5] of String = (
    'StateMachine',
    'AnimMontage',
    'Inertialization',
    'PoseSearchCost',
    'LegIK/Pelvis',
    'NotifyQueue'
  );
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveBookmark := FBookmark;
  Result.RingBufferSizeMB := 28.4;

  for I := 0 to 5 do
  begin
    FTracks[I].TrackLabel := Labels[I];
    FTracks[I].ProviderKind := Kinds[I];
    FTracks[I].PopAnomalyFlag := False;
  end;

  case FBookmark of
    rsbInertializationSmoothBlend:
      begin
        Result.ScrubFrameIndex := 148;
        Result.ScrubTimeSec := 148.0 / 60.0;
        Result.MaxBoneAngularVelDegFrame := 3.8;
        Result.PoseSearchDbCost := 0.22;
        Result.InertializationWeight := 0.64;
        Result.DetectedPopAnomalies := 0;

        FTracks[0].ActiveValueDesc := 'State: CombatRun_Fwd (1.00)';
        FTracks[1].ActiveValueDesc := 'AM_ParryRiposte BlendOut (0.36)';
        FTracks[2].ActiveValueDesc := 'Cubic Decay Active (0.64, 3.8 deg/f)';
        FTracks[3].ActiveValueDesc := 'PSD_LocomotionSet #42 (Cost 0.22)';
        FTracks[4].ActiveValueDesc := 'Pelvis Z: -2.4 cm | LFoot Lock: 1.0';
        FTracks[5].ActiveValueDesc := 'AnimNotify_SwordTrailOff';

        FTracks[0].NormalizedHeat := 0.85;
        FTracks[1].NormalizedHeat := 0.36;
        FTracks[2].NormalizedHeat := 0.64;
        FTracks[3].NormalizedHeat := 0.78;
        FTracks[4].NormalizedHeat := 0.55;
        FTracks[5].NormalizedHeat := 0.42;
      end;
    rsbRawSnapPopAnomalyFrame142:
      begin
        Result.ScrubFrameIndex := 142;
        Result.ScrubTimeSec := 142.0 / 60.0;
        Result.MaxBoneAngularVelDegFrame := 26.4;
        Result.PoseSearchDbCost := 1.48;
        Result.InertializationWeight := 0.0;
        Result.DetectedPopAnomalies := 1;

        FTracks[0].ActiveValueDesc := 'State: HardCut -> DodgeRoll (1.00)';
        FTracks[1].ActiveValueDesc := 'AM_HeavySlash Aborted (0.00 -> Snap!)';
        FTracks[2].ActiveValueDesc := 'MISSING INERTIALIZATION (26.4 deg/f!)';
        FTracks[2].PopAnomalyFlag := True;
        FTracks[3].ActiveValueDesc := 'PSD_DodgeDB Discontinuity (Cost 1.48)';
        FTracks[4].ActiveValueDesc := 'Pelvis Z Jump: +11.2 cm';
        FTracks[5].ActiveValueDesc := 'AnimNotify_HitCancel';

        FTracks[0].NormalizedHeat := 0.92;
        FTracks[1].NormalizedHeat := 0.96;
        FTracks[2].NormalizedHeat := 1.00;
        FTracks[3].NormalizedHeat := 0.88;
        FTracks[4].NormalizedHeat := 0.84;
        FTracks[5].NormalizedHeat := 0.60;
      end;
    rsbPoseSearchPivotMatchFrame210:
      begin
        Result.ScrubFrameIndex := 210;
        Result.ScrubTimeSec := 210.0 / 60.0;
        Result.MaxBoneAngularVelDegFrame := 4.2;
        Result.PoseSearchDbCost := 0.14;
        Result.InertializationWeight := 0.48;
        Result.DetectedPopAnomalies := 0;

        FTracks[0].ActiveValueDesc := 'State: MotionMatched_Pivot180 (1.00)';
        FTracks[1].ActiveValueDesc := 'Slot Idle (0.00)';
        FTracks[2].ActiveValueDesc := 'PoseSearch Inertial Blend (0.48)';
        FTracks[3].ActiveValueDesc := 'PSD_PlantPivot_R_180 (Cost 0.14 Optimal)';
        FTracks[4].ActiveValueDesc := 'RFoot Plant Pivot Pin: 1.00';
        FTracks[5].ActiveValueDesc := 'AnimNotify_PivotScuffDust';

        FTracks[0].NormalizedHeat := 0.90;
        FTracks[1].NormalizedHeat := 0.12;
        FTracks[2].NormalizedHeat := 0.48;
        FTracks[3].NormalizedHeat := 0.94;
        FTracks[4].NormalizedHeat := 0.88;
        FTracks[5].NormalizedHeat := 0.52;
      end;
  end;

  FLastReport := Result;
end;

function TRewindDebuggerAnimTrace.GetTrackRow(
  const AIndex: Integer): TRewindDebuggerTrackRow;
begin
  Result := FTracks[EnsureRange(AIndex, 0, 5)];
end;

function TRewindDebuggerAnimTrace.SpawnScrubbedPoseInDesign(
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
  PosList: TVector3List;
  ColList: TVector3List;
  IdxList: TInt32List;
  I: Integer;
  TFrac, XArc, YArc: Single;
  Col: TVector3;

  function ClampCol(const C: TVector3): TVector3;
  begin
    Result := Vector3(EnsureRange(C.X, 0.0, 1.0), EnsureRange(C.Y, 0.0, 1.0), EnsureRange(C.Z, 0.0, 1.0));
  end;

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
    ColList.AddRange([
      ClampCol(ACol), ClampCol(ACol),
      ClampCol(ACol * 1.15), ClampCol(ACol * 1.15),
      ClampCol(ACol * 0.74), ClampCol(ACol * 0.74),
      ClampCol(ACol * 0.94), ClampCol(ACol * 0.94)]);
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

  ScrubTraceFrame;

  Existing := AOwner.FindComponent('RewindDebugger_PoseTraceScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'RewindDebugger_PoseTraceScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.28;
  Mat.Metallic := 0.24;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(2.9, 0.05, 2.2), Vector3(0.12, 0.14, 0.18));

  { Articulated scrubbed character pose + 10-frame trajectory breadcrumbs }
  if FLastReport.DetectedPopAnomalies > 0 then
    Col := Vector3(0.96, 0.28, 0.32)
  else
    Col := Vector3(0.24, 0.90, 0.62);

  EmitBox(Vector3(0.0, 0.95, 0.0), Vector3(0.24, 0.42, 0.16), Col);
  EmitBox(Vector3(0.0, 1.58, 0.0), Vector3(0.16, 0.16, 0.16), Col * 1.08);
  EmitBox(Vector3(-0.16, 0.32, 0.08), Vector3(0.09, 0.32, 0.09), Vector3(0.32, 0.74, 0.98));
  EmitBox(Vector3( 0.16, 0.32, -0.08), Vector3(0.09, 0.32, 0.09), Vector3(0.32, 0.74, 0.98));

  for I := 0 to 9 do
  begin
    TFrac := (I - 4.5) * 0.48;
    XArc := TFrac;
    YArc := 1.05 + 0.22 * Sin(I * 0.65);
    if (FLastReport.DetectedPopAnomalies > 0) and (I = 5) then
      EmitBox(Vector3(XArc, YArc + 0.38, 0.35), Vector3(0.10, 0.10, 0.10), Vector3(0.98, 0.26, 0.30))
    else
      EmitBox(Vector3(XArc, YArc, 0.35), Vector3(0.07, 0.07, 0.07), Vector3(0.30, 0.80, 0.98));
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TRewindDebuggerAnimTrace.BuildMarkdownReport(
  const AReport: TRewindDebuggerTraceReport;
  const ATrace: TRewindDebuggerAnimTrace): String;
var
  SL: TStringList;
  I: Integer;
  T: TRewindDebuggerTrackRow;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Rewind Debugger` (`SRewindDebugger`) Trace Scrubber Studio');
    SL.Add('');
    SL.Add(Format('- **Scrub Playhead**: **%s**', [BookmarkTitle(AReport.ActiveBookmark)]));
    SL.Add(Format('- **Angular Velocity & Pops**: **`%.1f deg/frame`** | Pose Pops: **`%d`**',
      [AReport.MaxBoneAngularVelDegFrame, AReport.DetectedPopAnomalies]));
    SL.Add(Format('- **PoseSearch & Inertialization**: Cost **`%.2f`** | Blend **`%.2f`** | Buffer `%.1f MB`',
      [AReport.PoseSearchDbCost, AReport.InertializationWeight, AReport.RingBufferSizeMB]));
    SL.Add('');
    SL.Add('## Synchronized `TraceServices` Animation Tracks');
    for I := 0 to 5 do
    begin
      T := ATrace.GetTrackRow(I);
      SL.Add(Format('- **`%s`** (`%s`): **%s**%s',
        [T.TrackLabel, T.ProviderKind, T.ActiveValueDesc,
         BoolToStr(T.PopAnomalyFlag, ' [POP ANOMALY]', '')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

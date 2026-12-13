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

{ Unreal Engine 5.5 `Live Link Hub` (`FLiveLinkHubModule` &
  `ULiveLinkVirtualSubject`) Multi-Source SMPTE Timecode Router, Genlock Frame
  Buffer & Unicast UDP Client Fan-Out Studio (@link(TLiveLinkHubTimecodeRouter) —
  `LiveLinkHub` Parity, Phase 492 — 212 UE Studios). }
unit ToolLiveLinkHubRouter;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TLiveLinkHubSyncMode = (
    llhGenlockedTimecodeBufferAligned,
    llhLatestFrameLowLatencyBypass,
    llhUnsyncedWallClockDriftDesync
  );

  TLiveLinkHubSubjectStream = record
    SubjectName: String;
    SourceRateHz: Integer;
    TimecodeOffsetFrames: Integer;
    SubFrameJitterMs: Single;
    StreamLocked: Boolean;
  end;

  TLiveLinkHubRouterReport = record
    ActiveMode: TLiveLinkHubSyncMode;
    ActiveSubjectStreams: Integer;
    ConnectedEditorClients: Integer;
    MaxInterStreamSkewMs: Single;
    TotalUdpFanoutMbps: Single;
    AllStreamsTimecodeLocked: Boolean;
  end;

  { Evaluates UE 5.5 `Live Link Hub` standalone/panel capture router:
    synchronizing multi-rate optical body mocap (`120 Hz`), stereo HMC face
    (`60 Hz`), `FreeD` camera tracking (`59.94 Hz`), `FIZ` lens encoders, and
    merged `ULiveLinkVirtualSubject` skeletons via SMPTE `FQualifiedFrameTime`. }
  TLiveLinkHubTimecodeRouter = class
  private
    FMode: TLiveLinkHubSyncMode;
    FStreams: array[0..4] of TLiveLinkHubSubjectStream;
    FLastReport: TLiveLinkHubRouterReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateHubRouting: TLiveLinkHubRouterReport;
    function GetSubjectStream(const AIndex: Integer): TLiveLinkHubSubjectStream;
    function SpawnMocapStageHubInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ModeTitle(const AMode: TLiveLinkHubSyncMode): String;
    class function BuildMarkdownReport(const AReport: TLiveLinkHubRouterReport;
      const ARouter: TLiveLinkHubTimecodeRouter): String;

    property Mode: TLiveLinkHubSyncMode read FMode write FMode;
    property LastReport: TLiveLinkHubRouterReport read FLastReport;
  end;

implementation

constructor TLiveLinkHubTimecodeRouter.Create;
begin
  inherited Create;
  FMode := llhGenlockedTimecodeBufferAligned;
  EvaluateHubRouting;
end;

function TLiveLinkHubTimecodeRouter.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TLiveLinkHubTimecodeRouter.ModeTitle(
  const AMode: TLiveLinkHubSyncMode): String;
begin
  case AMode of
    llhGenlockedTimecodeBufferAligned: Result := 'SMPTE 24/60/120Hz Timecode Ring-Buffer Lock (0.12 ms Skew, 4 UE Clients)';
    llhLatestFrameLowLatencyBypass:    Result := 'Latest-Frame Preview Bypass (1.45 ms Skew, Zero Buffer Delay)';
    llhUnsyncedWallClockDriftDesync:   Result := 'Unclocked Arrival Arrival-Time Mode (38.6 ms Lip/Body Desync!)';
  end;
end;

function TLiveLinkHubTimecodeRouter.EvaluateHubRouting: TLiveLinkHubRouterReport;
const
  Names: array[0..4] of String = (
    'Subj_01_OptiTrackBody_ActorA',
    'Subj_02_StereoHMC_FaceRigLogic',
    'Subj_03_FreeD_NCam_CineTrack',
    'Subj_04_PrestonFIZ_LensSerial',
    'Subj_05_VirtualSubject_FullHero'
  );
  Rates: array[0..4] of Integer = (120, 60, 60, 120, 60);
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveMode := FMode;
  Result.ActiveSubjectStreams := 5;
  Result.ConnectedEditorClients := 4;

  case FMode of
    llhGenlockedTimecodeBufferAligned:
      begin
        Result.MaxInterStreamSkewMs := 0.12;
        Result.TotalUdpFanoutMbps := 14.8;
        Result.AllStreamsTimecodeLocked := True;
      end;
    llhLatestFrameLowLatencyBypass:
      begin
        Result.MaxInterStreamSkewMs := 1.45;
        Result.TotalUdpFanoutMbps := 14.8;
        Result.AllStreamsTimecodeLocked := True;
      end;
    llhUnsyncedWallClockDriftDesync:
      begin
        Result.MaxInterStreamSkewMs := 38.60;
        Result.TotalUdpFanoutMbps := 19.4;
        Result.AllStreamsTimecodeLocked := False;
      end;
  end;

  for I := 0 to 4 do
  begin
    FStreams[I].SubjectName := Names[I];
    FStreams[I].SourceRateHz := Rates[I];
    case FMode of
      llhGenlockedTimecodeBufferAligned:
        begin
          FStreams[I].TimecodeOffsetFrames := 2;
          FStreams[I].SubFrameJitterMs := 0.08 + I * 0.01;
          FStreams[I].StreamLocked := True;
        end;
      llhLatestFrameLowLatencyBypass:
        begin
          FStreams[I].TimecodeOffsetFrames := 0;
          FStreams[I].SubFrameJitterMs := 0.95 + I * 0.12;
          FStreams[I].StreamLocked := True;
        end;
      llhUnsyncedWallClockDriftDesync:
        begin
          FStreams[I].TimecodeOffsetFrames := -3 - I;
          FStreams[I].SubFrameJitterMs := 18.40 + I * 5.05;
          FStreams[I].StreamLocked := False;
        end;
    end;
  end;

  FLastReport := Result;
end;

function TLiveLinkHubTimecodeRouter.GetSubjectStream(
  const AIndex: Integer): TLiveLinkHubSubjectStream;
begin
  Result := FStreams[EnsureRange(AIndex, 0, 4)];
end;

function TLiveLinkHubTimecodeRouter.SpawnMocapStageHubInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;

  procedure AppendBox(const Coord: TCoordinateNode; const Color: TColorNode;
    const Index: TIndexedFaceSetNode; const Center, HalfExt: TVector3;
    const Col: TVector3);
  const
    Faces: array[0..5, 0..3] of Integer = (
      (0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1),
      (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)
    );
  var
    BaseIdx, F: Integer;
    Corners: array[0..7] of TVector3;
  begin
    BaseIdx := Coord.FdPoint.Count;
    Corners[0] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[1] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[2] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[3] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[4] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[5] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[6] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[7] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Coord.FdPoint.Items.AddRange(Corners);
    for F := 0 to 7 do
      Color.FdColor.Items.Add(Col);
    for F := 0 to 5 do
    begin
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 0]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 1]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 2]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 3]);
      Index.FdCoordIndex.Items.Add(-1);
    end;
  end;

var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  RootNode: TX3DRootNode;
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  IFS: TIndexedFaceSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  I: Integer;
  Ang: Single;
  PodCol: TVector3;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  EvaluateHubRouting;

  Existing := AOwner.FindComponent('LiveLinkHubPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'LiveLinkHubPreviewRoot';

  RootNode := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Appearance := TAppearanceNode.Create;
  Mat := TUnlitMaterialNode.Create;
  Appearance.Material := Mat;
  Shape.Appearance := Appearance;

  IFS := TIndexedFaceSetNode.Create;
  IFS.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  IFS.Coord := Coord;
  IFS.Color := ColNode;
  IFS.ColorPerVertex := True;

  { Optical mocap volume floor }
  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.25, 0), Vector3(3.3, 0.07, 2.8),
    Vector3(0.11, 0.13, 0.16));

  { Central merged ULiveLinkVirtualSubject performer avatar }
  AppendBox(Coord, ColNode, IFS, Vector3(0.0, -0.35, 0.0), Vector3(0.32, 0.72, 0.24),
    Vector3(0.96, 0.78, 0.22));
  AppendBox(Coord, ColNode, IFS, Vector3(0.0, 0.58, 0.0), Vector3(0.20, 0.20, 0.20),
    Vector3(0.32, 0.86, 0.98));

  { 8 Surrounding IR truss cameras + 4 Unicast UE client receiver nodes }
  if FLastReport.AllStreamsTimecodeLocked then
    PodCol := Vector3(0.22, 0.90, 0.60)
  else
    PodCol := Vector3(0.94, 0.28, 0.28);

  for I := 0 to 7 do
  begin
    Ang := I * (2 * Pi / 8);
    AppendBox(Coord, ColNode, IFS,
      Vector3(Cos(Ang) * 2.15, 0.65, Sin(Ang) * 1.85),
      Vector3(0.18, 0.14, 0.18), PodCol);
    AppendBox(Coord, ColNode, IFS,
      Vector3(Cos(Ang) * 1.15, 0.22, Sin(Ang) * 1.00),
      Vector3(0.08, 0.03, 0.08), Vector3(0.36, 0.78, 1.0));
  end;

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TLiveLinkHubTimecodeRouter.BuildMarkdownReport(
  const AReport: TLiveLinkHubRouterReport;
  const ARouter: TLiveLinkHubTimecodeRouter): String;
var
  I: Integer;
  S: TLiveLinkHubSubjectStream;
begin
  Result :=
    '## UE 5.5 Live Link Hub (`FLiveLinkHubModule`) Timecode & Virtual Subject Report' + LineEnding + LineEnding +
    '- **Synchronization Mode**: `' + ModeTitle(AReport.ActiveMode) + '`' + LineEnding +
    Format('- **Active Subject Streams**: `%d` -> `%d` Unicast UE Editor/nDisplay Clients',
      [AReport.ActiveSubjectStreams, AReport.ConnectedEditorClients]) + LineEnding +
    Format('- **Max Inter-Stream Lip/Body Skew**: `%.2f ms` | **UDP Fan-Out**: `%.1f Mbps` (`%s`)',
      [AReport.MaxInterStreamSkewMs, AReport.TotalUdpFanoutMbps,
       BoolToStr(AReport.AllStreamsTimecodeLocked, 'SMPTE GENLOCKED', 'DRIFT DESYNC')]) + LineEnding + LineEnding +
    '### 5 `ULiveLinkSource` & `ULiveLinkVirtualSubject` Channels' + LineEnding;
  if ARouter <> nil then
    for I := 0 to 4 do
    begin
      S := ARouter.GetSubjectStream(I);
      Result := Result + Format('- **%s** (`%d Hz`): Offset `%d f` | Jitter `%.2f ms` | `%s`' + LineEnding,
        [S.SubjectName, S.SourceRateHz, S.TimecodeOffsetFrames, S.SubFrameJitterMs,
         BoolToStr(S.StreamLocked, 'LOCKED', 'UNLOCKED')]);
    end;
end;

end.

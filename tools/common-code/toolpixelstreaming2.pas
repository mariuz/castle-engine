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

{ Unreal Engine 5.5 Pixel Streaming 2 WebRTC Adaptive Bitrate (`ABR`),
  Multi-Peer SFU Telemetry & Normalized Browser Input Back-Projection
  (@link(TPixelStreaming2Session) — `UPixelStreaming2Plugin` &
  `UPixelStreaming2Input` Parity, Phase 419). }
unit ToolPixelStreaming2;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TPixelStreamNetworkProfile = (
    psnpLanFiber50Mbps,
    psnpWifi5G18Mbps,
    psnpCongested4GLossy,
    psnpFreezeFrameSnapshot
  );

  TPixelStreamCodecKind = (
    psckAv1HardwareNvenc,
    psckH264LowLatency
  );

  TWebRtcPeerSession = record
    PeerId: String;
    RoleLabel: String;
    HasInputControl: Boolean;
    RttMs: Single;
    JitterMs: Single;
    NegotiatedBitrateMbps: Single;
  end;

  TPixelStreaming2Report = record
    NetworkProfile: TPixelStreamNetworkProfile;
    ActiveCodec: TPixelStreamCodecKind;
    ConnectedPeerCount: Integer;
    StreamWidthPx: Integer;
    StreamHeightPx: Integer;
    TargetFps: Integer;
    TargetBitrateMbps: Single;
    QuantizationParameterQp: Integer;
    PacketLossPercent: Single;
    GlassToGlassLatencyMs: Single;
    FreezeFrameActive: Boolean;
    NormalizedCursorUV: TVector2;
    BackProjectedWorldHit: TVector3;
    DataChannelEventsHandled: Integer;
  end;

  { Simulates UE 5.5's rewritten `PixelStreaming2` WebRTC native C++/Epic RTC
    media pipeline: GCC congestion ABR scaling, `AV1`/`H.264` QP adaptation,
    `FreezeFrame`, multi-peer SFU routing, and normalized `[0..1]` browser
    touch/mouse back-projection onto the 3D viewport ground plane. }
  TPixelStreaming2Session = class
  private
    FProfile: TPixelStreamNetworkProfile;
    FCodec: TPixelStreamCodecKind;
    FCursorUV: TVector2;
    FPeers: array[0..2] of TWebRtcPeerSession;
    FLastReport: TPixelStreaming2Report;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateWebRtcStream: TPixelStreaming2Report;
    function BackProjectBrowserUvToFloor(const ANormUV: TVector2): TVector3;
    function GetPeer(const AIndex: Integer): TWebRtcPeerSession;
    function SpawnPixelStreamStageInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ProfileTitle(const AProf: TPixelStreamNetworkProfile): String;
    class function CodecTitle(const ACodec: TPixelStreamCodecKind): String;
    class function BuildMarkdownReport(const AReport: TPixelStreaming2Report;
      const ASession: TPixelStreaming2Session): String;

    property NetworkProfile: TPixelStreamNetworkProfile read FProfile write FProfile;
    property ActiveCodec: TPixelStreamCodecKind read FCodec write FCodec;
    property NormalizedCursorUV: TVector2 read FCursorUV write FCursorUV;
    property LastReport: TPixelStreaming2Report read FLastReport;
  end;

implementation

constructor TPixelStreaming2Session.Create;
begin
  inherited Create;
  FProfile := psnpWifi5G18Mbps;
  FCodec := psckAv1HardwareNvenc;
  FCursorUV := Vector2(0.62, 0.44);
  EvaluateWebRtcStream;
end;

function TPixelStreaming2Session.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TPixelStreaming2Session.ProfileTitle(
  const AProf: TPixelStreamNetworkProfile): String;
begin
  case AProf of
    psnpLanFiber50Mbps:      Result := 'Studio LAN Fiber (1080p60, 42 Mbps, 4ms RTT)';
    psnpWifi5G18Mbps:        Result := '5G / Wi-Fi 6 Client (1080p60, 16.5 Mbps, 21ms RTT)';
    psnpCongested4GLossy:    Result := 'Congested 4G ABR Downscale (720p30, 3.8 Mbps, 3.6% Loss)';
    psnpFreezeFrameSnapshot: Result := 'FreezeFrame Paused Poster Overlay (0.15 Mbps KeepAlive)';
  end;
end;

class function TPixelStreaming2Session.CodecTitle(
  const ACodec: TPixelStreamCodecKind): String;
begin
  case ACodec of
    psckAv1HardwareNvenc: Result := 'AV1 Hardware NVENC (UE 5.5 Default)';
    psckH264LowLatency:   Result := 'H.264 Constrained Baseline Ultra-Low-Latency';
  end;
end;

function TPixelStreaming2Session.BackProjectBrowserUvToFloor(
  const ANormUV: TVector2): TVector3;
var
  U, V, NdcX, NdcY, T: Single;
  CamEye, CamFwd, CamRight, CamUp, RayDir: TVector3;
begin
  U := EnsureRange(ANormUV.X, 0.0, 1.0);
  V := EnsureRange(ANormUV.Y, 0.0, 1.0);
  NdcX := (U * 2.0 - 1.0);
  NdcY := (1.0 - V * 2.0); // Browser top-left Y=0 -> OpenGL +Y up!

  CamEye := Vector3(0.0, 2.85, 3.90);
  CamFwd := Vector3(0.0, -0.58, -0.81).Normalize;
  CamRight := Vector3(1.0, 0.0, 0.0);
  CamUp := TVector3.CrossProduct(CamRight, CamFwd).Normalize;

  RayDir := (CamFwd + CamRight * (NdcX * 0.78) + CamUp * (NdcY * 0.46)).Normalize;
  if Abs(RayDir.Y) < 1e-4 then
    Exit(Vector3(NdcX * 2.0, 0.0, 0.0));
  T := -CamEye.Y / RayDir.Y;
  T := EnsureRange(T, 0.5, 12.0);
  Result := CamEye + RayDir * T;
  Result.Y := 0.0;
end;

function TPixelStreaming2Session.EvaluateWebRtcStream: TPixelStreaming2Report;
var
  CodecEfficiency: Single;
begin
  CodecEfficiency := IfThen(FCodec = psckAv1HardwareNvenc, 0.78, 1.0);

  Result := Default(TPixelStreaming2Report);
  Result.NetworkProfile := FProfile;
  Result.ActiveCodec := FCodec;
  Result.ConnectedPeerCount := 3;
  Result.NormalizedCursorUV := FCursorUV;
  Result.BackProjectedWorldHit := BackProjectBrowserUvToFloor(FCursorUV);
  Result.DataChannelEventsHandled := 148;

  case FProfile of
    psnpLanFiber50Mbps:
      begin
        Result.StreamWidthPx := 1920;
        Result.StreamHeightPx := 1080;
        Result.TargetFps := 60;
        Result.TargetBitrateMbps := 42.0 * CodecEfficiency;
        Result.QuantizationParameterQp := 18;
        Result.PacketLossPercent := 0.05;
        Result.GlassToGlassLatencyMs := 14.2;
        Result.FreezeFrameActive := False;
      end;
    psnpWifi5G18Mbps:
      begin
        Result.StreamWidthPx := 1920;
        Result.StreamHeightPx := 1080;
        Result.TargetFps := 60;
        Result.TargetBitrateMbps := 16.8 * CodecEfficiency;
        Result.QuantizationParameterQp := 24;
        Result.PacketLossPercent := 0.45;
        Result.GlassToGlassLatencyMs := 34.5;
        Result.FreezeFrameActive := False;
      end;
    psnpCongested4GLossy:
      begin
        Result.StreamWidthPx := 1280;
        Result.StreamHeightPx := 720;
        Result.TargetFps := 30;
        Result.TargetBitrateMbps := 3.8 * CodecEfficiency;
        Result.QuantizationParameterQp := 35;
        Result.PacketLossPercent := 3.60;
        Result.GlassToGlassLatencyMs := 98.4;
        Result.FreezeFrameActive := False;
      end;
    psnpFreezeFrameSnapshot:
      begin
        Result.StreamWidthPx := 1920;
        Result.StreamHeightPx := 1080;
        Result.TargetFps := 1;
        Result.TargetBitrateMbps := 0.15;
        Result.QuantizationParameterQp := 20;
        Result.PacketLossPercent := 0.0;
        Result.GlassToGlassLatencyMs := 22.0;
        Result.FreezeFrameActive := True;
      end;
  end;

  FPeers[0].PeerId := 'webrtc-peer-01';
  FPeers[0].RoleLabel := 'Desktop Chrome (Interactive Input Owner)';
  FPeers[0].HasInputControl := True;
  FPeers[0].RttMs := Max(4.0, Result.GlassToGlassLatencyMs * 0.55);
  FPeers[0].JitterMs := 1.8 + Result.PacketLossPercent * 2.2;
  FPeers[0].NegotiatedBitrateMbps := Result.TargetBitrateMbps;

  FPeers[1].PeerId := 'webrtc-peer-02';
  FPeers[1].RoleLabel := 'iPad Safari SFU Spectator (Touch ReadOnly)';
  FPeers[1].HasInputControl := False;
  FPeers[1].RttMs := FPeers[0].RttMs + 9.5;
  FPeers[1].JitterMs := FPeers[0].JitterMs + 1.4;
  FPeers[1].NegotiatedBitrateMbps := Result.TargetBitrateMbps * 0.75;

  FPeers[2].PeerId := 'webrtc-peer-03';
  FPeers[2].RoleLabel := 'Producer Review Portal (SFU Simulcast Low)';
  FPeers[2].HasInputControl := False;
  FPeers[2].RttMs := FPeers[0].RttMs + 18.0;
  FPeers[2].JitterMs := FPeers[0].JitterMs + 2.1;
  FPeers[2].NegotiatedBitrateMbps := Max(0.15, Result.TargetBitrateMbps * 0.45);

  FLastReport := Result;
end;

function TPixelStreaming2Session.GetPeer(const AIndex: Integer): TWebRtcPeerSession;
begin
  Result := FPeers[EnsureRange(AIndex, 0, 2)];
end;

function TPixelStreaming2Session.SpawnPixelStreamStageInDesign(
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
  CamEye, HitPt: TVector3;
  K: Integer;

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
    ColList.AddRange([ACol, ACol, ACol*1.12, ACol*1.12, ACol*0.75, ACol*0.75, ACol*0.92, ACol*0.92]);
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

  EvaluateWebRtcStream;

  Existing := AOwner.FindComponent('PixelStream2_WebRtcStageScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'PixelStream2_WebRtcStageScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.48;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Interactive WebRTC Broadcast Stage + Props }
  EmitBox(Vector3(0.0, -0.05, 0.0), Vector3(3.2, 0.05, 3.0), Vector3(0.18, 0.21, 0.27));
  EmitBox(Vector3(-1.15, 0.55, -0.65), Vector3(0.42, 0.55, 0.42), Vector3(0.24, 0.72, 0.96));
  EmitBox(Vector3( 0.95, 0.72, -0.85), Vector3(0.38, 0.72, 0.38), Vector3(0.92, 0.48, 0.22));
  EmitBox(Vector3( 0.0,  0.40,  0.35), Vector3(0.46, 0.40, 0.46), Vector3(0.64, 0.40, 0.94));

  { Broadcast WebRTC Encoder Camera + Back-Projected Browser Touch Ray }
  CamEye := Vector3(0.0, 2.85, 3.90);
  HitPt := FLastReport.BackProjectedWorldHit;
  EmitBox(CamEye, Vector3(0.20, 0.14, 0.24), Vector3(0.22, 0.94, 0.56));
  for K := 0 to 9 do
    EmitBox(Lerp((K + 0.5) / 10.0, CamEye, HitPt),
      Vector3(0.032, 0.032, 0.032), Vector3(0.98, 0.88, 0.22));
  EmitBox(HitPt + Vector3(0.0, 0.10, 0.0), Vector3(0.18, 0.10, 0.18), Vector3(0.98, 0.24, 0.28));

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TPixelStreaming2Session.BuildMarkdownReport(
  const AReport: TPixelStreaming2Report;
  const ASession: TPixelStreaming2Session): String;
var
  SL: TStringList;
  I: Integer;
  P: TWebRtcPeerSession;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Pixel Streaming 2 & WebRTC ABR Studio (`UPixelStreaming2Plugin`)');
    SL.Add('');
    SL.Add(Format('- **Network Congestion Profile**: **%s**', [ProfileTitle(AReport.NetworkProfile)]));
    SL.Add(Format('- **Hardware Encoder**: **%s** | `%dx%d @ %d fps` | Bitrate **`%.2f Mbps`** | QP `%d`',
      [CodecTitle(AReport.ActiveCodec), AReport.StreamWidthPx, AReport.StreamHeightPx,
       AReport.TargetFps, AReport.TargetBitrateMbps, AReport.QuantizationParameterQp]));
    SL.Add(Format('- **Transport & Latency**: Glass-to-Glass **`%.1f ms`** | Packet Loss `%.2f%%` | FreezeFrame=`%s`',
      [AReport.GlassToGlassLatencyMs, AReport.PacketLossPercent,
       BoolToStr(AReport.FreezeFrameActive, 'ACTIVE', 'LIVE')]));
    SL.Add(Format('- **DataChannel Input Back-Projection**: Browser UV `(%.2f, %.2f)` -> World Hit `(%.2f, %.2f, %.2f)`',
      [AReport.NormalizedCursorUV.X, AReport.NormalizedCursorUV.Y,
       AReport.BackProjectedWorldHit.X, AReport.BackProjectedWorldHit.Y,
       AReport.BackProjectedWorldHit.Z]));
    SL.Add('');
    SL.Add('## Connected SFU WebRTC Peers');
    for I := 0 to 2 do
    begin
      P := ASession.GetPeer(I);
      SL.Add(Format('- **`%s`** (%s): `%.2f Mbps` | RTT `%.1f ms` | Jitter `%.1f ms` | Input=`%s`',
        [P.PeerId, P.RoleLabel, P.NegotiatedBitrateMbps, P.RttMs, P.JitterMs,
         BoolToStr(P.HasInputControl, 'OWNER', 'VIEW')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

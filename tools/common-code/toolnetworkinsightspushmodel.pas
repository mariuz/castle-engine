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

{ Unreal Engine 5.5 `Network Insights` (`FNetworkingInsightsModule` / `UNetTrace`)
  Packet Bit-Bunch Analyzer & `PushModel` Dirty-Property Profiler Studio
  (@link(TNetworkInsightsPushModelProfiler) — `FNetworkingInsightsModule` &
  `PushModel` Parity, Phase 466 — 186 UE Studios). }
unit ToolNetworkInsightsPushModel;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TNetworkTraceProfile = (
    ntpPushModelDirtyBitPacked,
    ntpLegacyPollingPropertyCompare,
    ntpRpcBurstMtuSaturation
  );

  TNetPacketBunchSlice = record
    BunchChannelName: String;
    PayloadBits: Integer;
    ShareOfPacketPct: Single;
    PushModelDirtyCount: Integer;
    MtuOverflowFlag: Boolean;
  end;

  TNetworkInsightsTraceReport = record
    ActiveProfile: TNetworkTraceProfile;
    ConnectedClients: Integer;
    ServerReplicationCpuMs: Single;
    PushModelCpuSavingsPct: Single;
    MeanPacketBytes: Integer;
    TotalPacketBits: Integer;
    MtuFragmentedPackets: Integer;
  end;

  { Simulates UE 5.5 `Network Insights` (`Packet Content View` + `Net Stats`)
    profiling bit-packed `UNetConnection` bunches and `PushModel` CPU savings. }
  TNetworkInsightsPushModelProfiler = class
  private
    FProfile: TNetworkTraceProfile;
    FBunches: array[0..4] of TNetPacketBunchSlice;
    FLastReport: TNetworkInsightsTraceReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function ProfileNetTrace: TNetworkInsightsTraceReport;
    function GetBunchSlice(const AIndex: Integer): TNetPacketBunchSlice;
    function SpawnPacketStreamsInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ProfileTitle(const AProfile: TNetworkTraceProfile): String;
    class function BuildMarkdownReport(const AReport: TNetworkInsightsTraceReport;
      const AProfiler: TNetworkInsightsPushModelProfiler): String;

    property Profile: TNetworkTraceProfile read FProfile write FProfile;
    property LastReport: TNetworkInsightsTraceReport read FLastReport;
  end;

implementation

constructor TNetworkInsightsPushModelProfiler.Create;
begin
  inherited Create;
  FProfile := ntpPushModelDirtyBitPacked;
  ProfileNetTrace;
end;

function TNetworkInsightsPushModelProfiler.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TNetworkInsightsPushModelProfiler.ProfileTitle(
  const AProfile: TNetworkTraceProfile): String;
begin
  case AProfile of
    ntpPushModelDirtyBitPacked:      Result := 'PushModel MARK_PROPERTY_DIRTY (0.22 ms Server CPU, 0 MTU Splits)';
    ntpLegacyPollingPropertyCompare: Result := 'Legacy Shadow-State Property Polling (2.08 ms Server CPU Overhead)';
    ntpRpcBurstMtuSaturation:        Result := 'Unreliable/Reliable Multicast RPC Flood (1,480 B > 1,200 B MTU!)';
  end;
end;

function TNetworkInsightsPushModelProfiler.ProfileNetTrace: TNetworkInsightsTraceReport;
const
  ChanNames: array[0..4] of String = (
    'PacketHeader_SeqAckHistory',
    'CharacterMovement_QuantizedTraj',
    'PushModel_ReplicatedAttributes',
    'FastArraySerializer_Inventory',
    'MulticastRPC_GameplayEvents'
  );
var
  I, SumBits: Integer;
  BitsArr: array[0..4] of Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveProfile := FProfile;
  Result.ConnectedClients := 64;

  case FProfile of
    ntpPushModelDirtyBitPacked:
      begin
        BitsArr[0] := 112;
        BitsArr[1] := 1840;
        BitsArr[2] := 640;
        BitsArr[3] := 420;
        BitsArr[4] := 540;
        Result.ServerReplicationCpuMs := 0.22;
        Result.PushModelCpuSavingsPct := (1.0 - (0.22 / 2.08)) * 100.0;
        Result.MtuFragmentedPackets := 0;
      end;
    ntpLegacyPollingPropertyCompare:
      begin
        BitsArr[0] := 112;
        BitsArr[1] := 1840;
        BitsArr[2] := 1480;
        BitsArr[3] := 680;
        BitsArr[4] := 540;
        Result.ServerReplicationCpuMs := 2.08;
        Result.PushModelCpuSavingsPct := 0.0;
        Result.MtuFragmentedPackets := 0;
      end;
    ntpRpcBurstMtuSaturation:
      begin
        BitsArr[0] := 112;
        BitsArr[1] := 1960;
        BitsArr[2] := 920;
        BitsArr[3] := 840;
        BitsArr[4] := 8016;
        Result.ServerReplicationCpuMs := 0.48;
        Result.PushModelCpuSavingsPct := (1.0 - (0.48 / 2.08)) * 100.0;
        Result.MtuFragmentedPackets := 14;
      end;
  end;

  SumBits := 0;
  for I := 0 to 4 do
    SumBits := SumBits + BitsArr[I];

  Result.TotalPacketBits := SumBits;
  Result.MeanPacketBytes := (SumBits + 7) div 8;

  for I := 0 to 4 do
  begin
    FBunches[I].BunchChannelName := ChanNames[I];
    FBunches[I].PayloadBits := BitsArr[I];
    FBunches[I].ShareOfPacketPct := (BitsArr[I] / Max(1, SumBits)) * 100.0;
    FBunches[I].PushModelDirtyCount := 4 + I * 3;
    FBunches[I].MtuOverflowFlag := (FProfile = ntpRpcBurstMtuSaturation) and (I = 4);
  end;

  FLastReport := Result;
end;

function TNetworkInsightsPushModelProfiler.GetBunchSlice(
  const AIndex: Integer): TNetPacketBunchSlice;
begin
  Result := FBunches[EnsureRange(AIndex, 0, 4)];
end;

function TNetworkInsightsPushModelProfiler.SpawnPacketStreamsInDesign(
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
  HBar: Single;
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

  ProfileNetTrace;

  Existing := AOwner.FindComponent('NetworkInsights_PushModelScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'NetworkInsights_PushModelScene';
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

  for I := 0 to 4 do
  begin
    HBar := EnsureRange(FBunches[I].PayloadBits / 2200.0, 0.18, 2.35);
    if FBunches[I].MtuOverflowFlag then
      Col := Vector3(0.96, 0.28, 0.32)
    else if I = 2 then
      Col := Vector3(0.24, 0.90, 0.62)
    else
      Col := Vector3(0.28, 0.74, 0.96);
    EmitBox(Vector3((I - 2.0) * 1.05, HBar * 0.5, 0.0), Vector3(0.36, HBar * 0.5, 0.36), Col);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TNetworkInsightsPushModelProfiler.BuildMarkdownReport(
  const AReport: TNetworkInsightsTraceReport;
  const AProfiler: TNetworkInsightsPushModelProfiler): String;
var
  SL: TStringList;
  I: Integer;
  B: TNetPacketBunchSlice;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Network Insights` (`UNetTrace`) & `PushModel` Studio');
    SL.Add('');
    SL.Add(Format('- **Active Replication Mode**: **%s**', [ProfileTitle(AReport.ActiveProfile)]));
    SL.Add(Format('- **Server Replication CPU (`%d` Clients)**: **`%.2f ms`** (`%.1f%%` PushModel savings)',
      [AReport.ConnectedClients, AReport.ServerReplicationCpuMs, AReport.PushModelCpuSavingsPct]));
    SL.Add(Format('- **Packet Bitstream**: **`%d` bits (`%d B`)** | MTU Splits: **`%d`**',
      [AReport.TotalPacketBits, AReport.MeanPacketBytes, AReport.MtuFragmentedPackets]));
    SL.Add('');
    SL.Add('## `Packet Content View` Bit-Level Bunch Breakdown');
    for I := 0 to 4 do
    begin
      B := AProfiler.GetBunchSlice(I);
      SL.Add(Format('- **`%s`**: **`%d` bits** (`%.1f%%`) | Dirty Props `%d`%s',
        [B.BunchChannelName, B.PayloadBits, B.ShareOfPacketPct, B.PushModelDirtyCount,
         BoolToStr(B.MtuOverflowFlag, ' [MTU FRAGMENTED!]', '')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

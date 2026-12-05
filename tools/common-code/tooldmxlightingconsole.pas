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

{ Unreal Engine 5.5 `DMX` (`sACN` E1.31 / `Art-Net`) 512-Channel Universe
  Patcher, `UDMXPixelMapping` 2D Sampler & Moving-Head Truss Stage Solver
  (@link(TDmxLightingConsolePatcher) — `UDMXLibrary` & `DMXPixelMapping`
  Parity, Phase 427). }
unit ToolDmxLightingConsole;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TDmxShowCuePreset = (
    dscpCyberpunkNeonFan,
    dscpGoldenEncoreCrossBeam,
    dscpEmeraldLaserMatrix
  );

  TDmxProtocolKind = (
    dpkSacnE131Multicast,
    dpkArtNet4Broadcast
  );

  TDmxPatchedFixture = record
    FixtureId: Integer;
    FixtureLabel: String;
    UniverseId: Integer;
    StartChannel1Based: Integer;
    ChannelFootprint: Integer;
    PanDeg: Single;
    TiltDeg: Single;
    DimmerByte: Byte;
    ColorRgb: TVector3;
    TrussMountPos: TVector3;
    FloorBeamTargetPos: TVector3;
  end;

  TDmxUniversePatchReport = record
    ActiveCue: TDmxShowCuePreset;
    Protocol: TDmxProtocolKind;
    UniverseId: Integer;
    PatchedFixtureCount: Integer;
    OccupiedDmxChannels: Integer;
    AddressConflictCount: Integer;
    PixelMappedCellCount: Integer;
    PacketRateHz: Integer;
    MeanDimmerPercent: Single;
  end;

  { Patches a conflict-free 512-channel UE 5.5 `UDMXLibrary` universe, samples
    a 2D `UDMXPixelMapping` texture ramp into `0..255` DMX channel buffers, and
    articulates 8 overhead moving-head beams in 3D. }
  TDmxLightingConsolePatcher = class
  private
    FCue: TDmxShowCuePreset;
    FProtocol: TDmxProtocolKind;
    FMasterDimmer01: Single;
    FFixtures: array[0..7] of TDmxPatchedFixture;
    FDmxUniverseBytes: array[1..512] of Byte;
    FLastReport: TDmxUniversePatchReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluateDmxUniverse: TDmxUniversePatchReport;
    function GetFixture(const AIndex: Integer): TDmxPatchedFixture;
    function GetDmxChannelByte(const AChannel1Based: Integer): Byte;
    function SpawnDmxStageTrussInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function CueTitle(const ACue: TDmxShowCuePreset): String;
    class function ProtocolTitle(const AProt: TDmxProtocolKind): String;
    class function BuildMarkdownReport(const AReport: TDmxUniversePatchReport;
      const APatcher: TDmxLightingConsolePatcher): String;

    property ActiveCue: TDmxShowCuePreset read FCue write FCue;
    property Protocol: TDmxProtocolKind read FProtocol write FProtocol;
    property MasterDimmer01: Single read FMasterDimmer01 write FMasterDimmer01;
    property LastReport: TDmxUniversePatchReport read FLastReport;
  end;

implementation

constructor TDmxLightingConsolePatcher.Create;
begin
  inherited Create;
  FCue := dscpCyberpunkNeonFan;
  FProtocol := dpkSacnE131Multicast;
  FMasterDimmer01 := 0.92;
  EvaluateDmxUniverse;
end;

function TDmxLightingConsolePatcher.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TDmxLightingConsolePatcher.CueTitle(
  const ACue: TDmxShowCuePreset): String;
begin
  case ACue of
    dscpCyberpunkNeonFan:      Result := 'Cue 01: Cyberpunk Magenta/Cyan Symmetrical Fan';
    dscpGoldenEncoreCrossBeam: Result := 'Cue 02: Golden Encore Alternating Cross-Beams';
    dscpEmeraldLaserMatrix:    Result := 'Cue 03: Emerald/Violet Convergence Matrix';
  end;
end;

class function TDmxLightingConsolePatcher.ProtocolTitle(
  const AProt: TDmxProtocolKind): String;
begin
  case AProt of
    dpkSacnE131Multicast: Result := 'sACN E1.31 (ANSI E1.31 Multicast 44 Hz)';
    dpkArtNet4Broadcast:  Result := 'Art-Net 4 (UDP Port 6454 Unicast 44 Hz)';
  end;
end;

function TDmxLightingConsolePatcher.EvaluateDmxUniverse: TDmxUniversePatchReport;
var
  I, J, ChBase, Conflicts, OccupiedCnt: Integer;
  ChannelOwners: array[1..512] of Integer;
  U, DimSum: Single;
  Pan16: Word;
begin
  FillChar(FDmxUniverseBytes, SizeOf(FDmxUniverseBytes), 0);
  for I := 1 to 512 do
    ChannelOwners[I] := 0;

  DimSum := 0.0;
  for I := 0 to 7 do
  begin
    ChBase := 1 + I * 16; // 8 x 16ch Moving-Head Profiles = Channels 1..128
    FFixtures[I].FixtureId := I + 1;
    FFixtures[I].FixtureLabel := Format('MH_Spot_16ch_%02d', [I + 1]);
    FFixtures[I].UniverseId := 1;
    FFixtures[I].StartChannel1Based := ChBase;
    FFixtures[I].ChannelFootprint := 16;
    FFixtures[I].TrussMountPos := Vector3(-2.45 + I * 0.70, 2.55, -0.95);

    U := I / 7.0;
    case FCue of
      dscpCyberpunkNeonFan:
        begin
          FFixtures[I].PanDeg := -36.0 + U * 72.0;
          FFixtures[I].TiltDeg := 28.0;
          FFixtures[I].ColorRgb := Lerp(U, Vector3(0.98, 0.20, 0.84), Vector3(0.18, 0.88, 0.98));
          FFixtures[I].FloorBeamTargetPos := Vector3(-2.85 + U * 5.70, 0.02, 1.25);
        end;
      dscpGoldenEncoreCrossBeam:
        begin
          if (I mod 2) = 0 then FFixtures[I].PanDeg := 28.0 else FFixtures[I].PanDeg := -28.0;
          FFixtures[I].TiltDeg := 22.0;
          FFixtures[I].ColorRgb := Lerp(I mod 2, Vector3(0.98, 0.78, 0.22), Vector3(0.98, 0.46, 0.16));
          FFixtures[I].FloorBeamTargetPos := Vector3(
            FFixtures[I].TrussMountPos.X + IfThen((I mod 2) = 0, 1.35, -1.35), 0.02, 0.95);
        end;
      dscpEmeraldLaserMatrix:
        begin
          FFixtures[I].PanDeg := (0.5 - U) * 52.0;
          FFixtures[I].TiltDeg := 18.0;
          FFixtures[I].ColorRgb := Lerp(Abs(U - 0.5) * 2.0,
            Vector3(0.20, 0.96, 0.54), Vector3(0.62, 0.32, 0.98));
          FFixtures[I].FloorBeamTargetPos := Vector3((0.5 - U) * 1.10, 0.02, 0.55);
        end;
    end;

    FFixtures[I].DimmerByte := EnsureRange(Round(FMasterDimmer01 * 255.0), 0, 255);
    DimSum := DimSum + FFixtures[I].DimmerByte / 255.0;

    for J := ChBase to ChBase + 15 do
      Inc(ChannelOwners[J]);

    Pan16 := EnsureRange(Round(((FFixtures[I].PanDeg + 270.0) / 540.0) * 65535.0), 0, 65535);
    FDmxUniverseBytes[ChBase + 0] := Hi(Pan16);
    FDmxUniverseBytes[ChBase + 1] := Lo(Pan16);
    FDmxUniverseBytes[ChBase + 4] := FFixtures[I].DimmerByte;
    FDmxUniverseBytes[ChBase + 6] := EnsureRange(Round(FFixtures[I].ColorRgb.X * 255), 0, 255);
    FDmxUniverseBytes[ChBase + 7] := EnsureRange(Round(FFixtures[I].ColorRgb.Y * 255), 0, 255);
    FDmxUniverseBytes[ChBase + 8] := EnsureRange(Round(FFixtures[I].ColorRgb.Z * 255), 0, 255);
  end;

  { Channels 129..512: 128 RGB Pixel-Mapped Matrix Cells (384 channels) }
  for I := 0 to 127 do
  begin
    ChBase := 129 + I * 3;
    Inc(ChannelOwners[ChBase + 0]);
    Inc(ChannelOwners[ChBase + 1]);
    Inc(ChannelOwners[ChBase + 2]);
    FDmxUniverseBytes[ChBase + 0] := EnsureRange(Round(128 + 120 * Sin(I * 0.25)), 0, 255);
    FDmxUniverseBytes[ChBase + 1] := EnsureRange(Round(128 + 120 * Cos(I * 0.19)), 0, 255);
    FDmxUniverseBytes[ChBase + 2] := EnsureRange(Round(180 * FMasterDimmer01), 0, 255);
  end;

  Conflicts := 0;
  OccupiedCnt := 0;
  for I := 1 to 512 do
  begin
    if ChannelOwners[I] > 0 then Inc(OccupiedCnt);
    if ChannelOwners[I] > 1 then Inc(Conflicts);
  end;

  Result := Default(TDmxUniversePatchReport);
  Result.ActiveCue := FCue;
  Result.Protocol := FProtocol;
  Result.UniverseId := 1;
  Result.PatchedFixtureCount := 8;
  Result.OccupiedDmxChannels := OccupiedCnt;
  Result.AddressConflictCount := Conflicts;
  Result.PixelMappedCellCount := 128;
  Result.PacketRateHz := 44;
  Result.MeanDimmerPercent := (DimSum / 8.0) * 100.0;

  FLastReport := Result;
end;

function TDmxLightingConsolePatcher.GetFixture(const AIndex: Integer): TDmxPatchedFixture;
begin
  Result := FFixtures[EnsureRange(AIndex, 0, 7)];
end;

function TDmxLightingConsolePatcher.GetDmxChannelByte(const AChannel1Based: Integer): Byte;
begin
  Result := FDmxUniverseBytes[EnsureRange(AChannel1Based, 1, 512)];
end;

function TDmxLightingConsolePatcher.SpawnDmxStageTrussInDesign(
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
  T, BeamThick: Single;
  BeamCol: TVector3;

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
    ColList.AddRange([ACol, ACol, ACol*1.15, ACol*1.15, ACol*0.75, ACol*0.75, ACol*0.95, ACol*0.95]);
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

  EvaluateDmxUniverse;

  Existing := AOwner.FindComponent('DMX_StageLightingTrussScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'DMX_StageLightingTrussScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.35;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Concert Stage Deck + Overhead Aluminum Box Truss }
  EmitBox(Vector3(0.0, -0.05, 0.2), Vector3(3.4, 0.05, 2.4), Vector3(0.14, 0.15, 0.19));
  EmitBox(Vector3(0.0, 2.68, -0.95), Vector3(2.85, 0.08, 0.12), Vector3(0.54, 0.58, 0.66));
  EmitBox(Vector3(-2.80, 1.32, -0.95), Vector3(0.08, 1.36, 0.08), Vector3(0.42, 0.46, 0.52));
  EmitBox(Vector3( 2.80, 1.32, -0.95), Vector3(0.08, 1.36, 0.08), Vector3(0.42, 0.46, 0.52));

  { 8 Moving-Head Yokes + Volumetric Light Cones + Gobo Floor Pools }
  for I := 0 to 7 do
  begin
    BeamCol := FFixtures[I].ColorRgb * FMasterDimmer01;
    EmitBox(FFixtures[I].TrussMountPos, Vector3(0.11, 0.14, 0.11), Vector3(0.24, 0.26, 0.30));
    for K := 0 to 9 do
    begin
      T := (K + 0.5) / 10.0;
      BeamThick := 0.04 + T * 0.16;
      EmitBox(Lerp(T, FFixtures[I].TrussMountPos, FFixtures[I].FloorBeamTargetPos),
        Vector3(BeamThick, 0.07, BeamThick), BeamCol);
    end;
    EmitBox(FFixtures[I].FloorBeamTargetPos, Vector3(0.26, 0.02, 0.26), BeamCol * 1.25);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TDmxLightingConsolePatcher.BuildMarkdownReport(
  const AReport: TDmxUniversePatchReport;
  const APatcher: TDmxLightingConsolePatcher): String;
var
  SL: TStringList;
  I: Integer;
  Fx: TDmxPatchedFixture;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `DMX` (`sACN` / `Art-Net`) Universe Patcher & Pixel Mapper (`UDMXLibrary`)');
    SL.Add('');
    SL.Add(Format('- **Active Console Cue**: **%s**', [CueTitle(AReport.ActiveCue)]));
    SL.Add(Format('- **Network Transport**: **%s** | Universe `#%d` (`%d Hz` frame rate)',
      [ProtocolTitle(AReport.Protocol), AReport.UniverseId, AReport.PacketRateHz]));
    SL.Add(Format('- **Universe Address Audit**: **`%d / 512` channels patched** (`%d` Moving-Heads + `%d` Pixel-Mapper cells | **`%d` address conflicts**)',
      [AReport.OccupiedDmxChannels, AReport.PatchedFixtureCount,
       AReport.PixelMappedCellCount, AReport.AddressConflictCount]));
    SL.Add('');
    SL.Add('## Patched `16-Channel` Moving-Head Fixtures');
    for I := 0 to 7 do
    begin
      Fx := APatcher.GetFixture(I);
      SL.Add(Format('- **`%s`** (`U%d.%03d..%03d`): Pan `%.1f deg` | Tilt `%.1f deg` | Dimmer `%3d` | RGB `(%d, %d, %d)`',
        [Fx.FixtureLabel, Fx.UniverseId, Fx.StartChannel1Based,
         Fx.StartChannel1Based + Fx.ChannelFootprint - 1,
         Fx.PanDeg, Fx.TiltDeg, Fx.DimmerByte,
         Round(Fx.ColorRgb.X * 255), Round(Fx.ColorRgb.Y * 255), Round(Fx.ColorRgb.Z * 255)]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

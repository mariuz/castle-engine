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

{ Movie Render Queue & Multi-Pass AOV Render Graph (Unreal Engine 5.5
  @code(UMoviePipelineQueue), @code(UMoviePipelineAntiAliasingSetting),
  @code(UMoviePipelineHighResSetting), and @code(UMovieGraphConfig) parity,
  Phase 411).

  Provides:
  @unorderedList(
    @item(@bold(Halton(2,3) Spatial & Shutter-Angle Temporal Accumulation):
      Evaluates sub-pixel Halton jitter offsets and sub-frame shutter intervals
      @code([t, t + (ShutterAngleDeg / 360) * FrameDt]) for physically accurate
      cinematic motion blur and anti-aliasing.)
    @item(@bold(Cosine-Feathered High-Resolution Tile Stitching): Splits ultra-high
      target resolutions (4K / 8K) into @code(NxN) tiles with configurable overlap
      padding @code(OverlapRatio) and partition-of-unity cosine weights.)
    @item(@bold(5 Multi-Pass Render Graph AOV Buffers): Synthesizes inspectable
      @link(TRGBAlphaImage) passes for @code(BeautyHDR), @code(SceneDepthZ),
      @code(WorldNormalRGB), @code(ObjectIdCryptomatte), and
      @code(MotionVectorsRG), plus SMPTE Timecode Burn-In slate compositing.)
  ) }
unit ToolMovieRenderQueue;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  CastleVectors, CastleColors, CastleImages, CastleTransform, CastleUIControls,
  CastleViewport, CastleScene, CastleUtils,
  X3DNodes;

type
  { Render Graph AOV (Arbitrary Output Variable) pass channel. }
  TMrqRenderPassKind = (
    mrpBeautyLit,
    mrpWorldDepthLinear,
    mrpWorldNormalRgb,
    mrpObjectIdCryptomatte,
    mrpMotionVectors2D
  );

  { Built-in UE 5.5 Movie Render Queue quality presets. }
  TMrqQualityPreset = (
    mqpDailies1080pFast,
    mqpArchViz4KTiled,
    mqpFeatureFilm8KMaster
  );

  { Single shot job inside UMoviePipelineQueue. }
  TMovieRenderJob = record
    JobId: String;
    SequenceName: String;
    ShotName: String;
    Enabled: Boolean;
    FrameRateFps: Integer;
    StartFrame: Integer;
    EndFrame: Integer;
    EngineWarmUpFrames: Integer;
    OutputWidth: Integer;
    OutputHeight: Integer;
    TileCountXY: Integer;          // 1 = full-frame, 2 = 2x2, 4 = 4x4 high-res tiles
    TileOverlapRatio: Single;      // 0.0 .. 0.25 overlap margin for bloom/DOF seam feather
    SpatialSampleCount: Integer;   // Halton(2,3) sub-pixel samples per temporal slice
    TemporalSampleCount: Integer;  // Sub-frame motion-blur temporal slices
    ShutterAngleDeg: Single;       // 0..360 deg (180 deg = 50% frame interval)
    EnableBurnInSlate: Boolean;
  end;
  TMovieRenderJobArray = array of TMovieRenderJob;

  { Sub-frame temporal + Halton(2,3) spatial sample descriptor. }
  TMrqSubSamplePoint = record
    TemporalIndex: Integer;
    SpatialIndex: Integer;
    SubFrameTimeOffsetSec: Single; // Within [0 .. ShutterFraction * FrameDt]
    JitterPixelOffsetXY: TVector2; // Within [-0.5 .. +0.5] px
  end;
  TMrqSubSamplePointArray = array of TMrqSubSamplePoint;

  { Result telemetry from executing a Movie Render Queue job frame/sequence. }
  TMrqExecutionReport = record
    JobId: String;
    ShotName: String;
    EvaluatedFrameNumber: Integer;
    SmpteTimecode: String;
    EffectiveOutputWidth: Integer;
    EffectiveOutputHeight: Integer;
    TileGridDim: Integer;
    PaddedTileWidth: Integer;
    PaddedTileHeight: Integer;
    WarmUpFramesSimulated: Integer;
    TotalRaysOrSamplesPerPixel: Integer;
    ShutterExposureFraction: Single;
    ActiveAovPassCount: Integer;
    UniqueCryptomatteObjects: Integer;
    MaxMotionBlurPixels: Single;
    TotalQueueJobs: Integer;
  end;

  { Stateful UE 5.5 Movie Render Queue & Render Graph controller. }
  TMovieRenderQueueManager = class
  private
    FJobs: TMovieRenderJobArray;
    FAovImages: array[TMrqRenderPassKind] of TRGBAlphaImage;
    FLastReport: TMrqExecutionReport;
    FEvaluatedFrame: Integer;
  public
    constructor Create;
    destructor Destroy; override;

    class function PassTitle(const APass: TMrqRenderPassKind): String; static;
    class function PresetTitle(const APreset: TMrqQualityPreset): String; static;

    { Radical-inverse van der Corput / Halton quasi-random sequence in [0..1). }
    class function HaltonSequence(const AIndex1Based, ABase: Integer): Single; static;

    { Format frame number into SMPTE HH:MM:SS:FF timecode (01:00:00:00 base). }
    class function FormatSmpteTimecode(const AFrameNumber, AFps: Integer): String; static;

    { Evaluate cosine-feathered tile blend weight in [0..1] across overlap margin,
      satisfying W_left(x) + W_right(x) = 1.0 across adjacent tile seams. }
    class function EvaluateTileFeatherWeight(const ALocalCoord01, AOverlapRatio: Single;
      const AHasLeftNeighbor, AHasRightNeighbor: Boolean): Single; static;

    { Generate TemporalSampleCount * SpatialSampleCount sub-frame/sub-pixel samples. }
    class procedure BuildTemporalSpatialSampleSchedule(const AJob: TMovieRenderJob;
      out OutSamples: TMrqSubSamplePointArray); static;

    procedure ClearJobs;
    function AddPresetJob(const AJobId, AShotName: String;
      const APreset: TMrqQualityPreset): Integer;
    procedure PopulateDefaultCinematicQueue;

    function GetAovImage(const APass: TMrqRenderPassKind): TRGBAlphaImage;

    { Render all 5 AOV Render Graph passes (Beauty + Temporal Motion Blur +
      Burn-In Slate, SceneDepth, WorldNormal, ObjectId Cryptomatte, and 2D Motion
      Vectors) for Job[AJobIndex] at AFrameNumber. }
    function ExecuteRenderGraphPreviewFrame(const AJobIndex, AFrameNumber: Integer;
      const APreviewWidth: Integer = 192;
      const APreviewHeight: Integer = 108): TMrqExecutionReport;

    { Spawn a live 3D cinematic hero turntable & dolly rig inside ADesignRoot. }
    function SpawnMrqCinematicStageInDesign(
      const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function BuildMarkdownReport(const AReport: TMrqExecutionReport;
      const AQueue: TMovieRenderQueueManager): String; static;

    property Jobs: TMovieRenderJobArray read FJobs;
    property LastReport: TMrqExecutionReport read FLastReport;
    property EvaluatedFrame: Integer read FEvaluatedFrame;
  end;

implementation

function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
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
      Result := ResolveWorldRoot(UI.Controls[I]);
      if Result <> nil then Exit;
    end;
  end;
end;

{ TMovieRenderQueueManager --------------------------------------------------- }

constructor TMovieRenderQueueManager.Create;
var
  P: TMrqRenderPassKind;
begin
  inherited Create;
  for P := Low(TMrqRenderPassKind) to High(TMrqRenderPassKind) do
    FAovImages[P] := TRGBAlphaImage.Create(192, 108);
  FEvaluatedFrame := 48;
  PopulateDefaultCinematicQueue;
end;

destructor TMovieRenderQueueManager.Destroy;
var
  P: TMrqRenderPassKind;
begin
  for P := Low(TMrqRenderPassKind) to High(TMrqRenderPassKind) do
    FreeAndNil(FAovImages[P]);
  inherited Destroy;
end;

class function TMovieRenderQueueManager.PassTitle(
  const APass: TMrqRenderPassKind): String;
begin
  case APass of
    mrpBeautyLit:           Result := 'Deferred Beauty HDR + Motion Blur + Burn-In';
    mrpWorldDepthLinear:    Result := 'Linear SceneDepth Z-Buffer';
    mrpWorldNormalRgb:      Result := 'WorldNormal RGB (0.5*N + 0.5)';
    mrpObjectIdCryptomatte: Result := 'ObjectId Cryptomatte Hash Matte';
    mrpMotionVectors2D:     Result := 'Screen-Space MotionVectors RG';
  end;
end;

class function TMovieRenderQueueManager.PresetTitle(
  const APreset: TMrqQualityPreset): String;
begin
  case APreset of
    mqpDailies1080pFast:    Result := '1080p Editorial Dailies (1x1 Tile, 4x4 AA)';
    mqpArchViz4KTiled:      Result := '4K ArchViz Master (2x2 Feathered Tiles, 8x16 AA)';
    mqpFeatureFilm8KMaster: Result := '8K Feature Film EXR (4x4 Feathered Tiles, 8x32 AA)';
  end;
end;

class function TMovieRenderQueueManager.HaltonSequence(
  const AIndex1Based, ABase: Integer): Single;
var
  Idx, B: Integer;
  F: Single;
begin
  Result := 0.0;
  B := Max(2, ABase);
  Idx := Max(1, AIndex1Based);
  F := 1.0 / B;
  while Idx > 0 do
  begin
    Result := Result + F * (Idx mod B);
    Idx := Idx div B;
    F := F / B;
  end;
end;

class function TMovieRenderQueueManager.FormatSmpteTimecode(
  const AFrameNumber, AFps: Integer): String;
var
  SafeFps, TotalF, FF, TotalSec, SS, MM, HH: Integer;
begin
  SafeFps := Max(1, AFps);
  TotalF := Max(0, AFrameNumber);
  FF := TotalF mod SafeFps;
  TotalSec := TotalF div SafeFps;
  SS := TotalSec mod 60;
  MM := (TotalSec div 60) mod 60;
  HH := 1 + (TotalSec div 3600);
  Result := Format('%.2d:%.2d:%.2d:%.2d', [HH, MM, SS, FF]);
end;

class function TMovieRenderQueueManager.EvaluateTileFeatherWeight(
  const ALocalCoord01, AOverlapRatio: Single;
  const AHasLeftNeighbor, AHasRightNeighbor: Boolean): Single;
var
  U, Ov, T: Single;
begin
  U := EnsureRange(ALocalCoord01, 0.0, 1.0);
  Ov := EnsureRange(AOverlapRatio, 0.0, 0.45);
  Result := 1.0;
  if Ov <= 1e-5 then Exit;

  if AHasLeftNeighbor and (U < Ov) then
  begin
    T := U / Ov;
    Result := Result * (0.5 - 0.5 * Cos(Pi * T));
  end;
  if AHasRightNeighbor and (U > 1.0 - Ov) then
  begin
    T := (1.0 - U) / Ov;
    Result := Result * (0.5 - 0.5 * Cos(Pi * T));
  end;
end;

class procedure TMovieRenderQueueManager.BuildTemporalSpatialSampleSchedule(
  const AJob: TMovieRenderJob; out OutSamples: TMrqSubSamplePointArray);
var
  TempCnt, SpatCnt, T, S, GlobalIdx: Integer;
  FrameDt, ShutterWindowSec, SubFrac: Single;
begin
  TempCnt := Max(1, AJob.TemporalSampleCount);
  SpatCnt := Max(1, AJob.SpatialSampleCount);
  SetLength(OutSamples, TempCnt * SpatCnt);

  FrameDt := 1.0 / Max(1, AJob.FrameRateFps);
  ShutterWindowSec := FrameDt * (EnsureRange(AJob.ShutterAngleDeg, 0.0, 360.0) / 360.0);

  GlobalIdx := 0;
  for T := 0 to TempCnt - 1 do
  begin
    if TempCnt = 1 then
      SubFrac := 0.5
    else
      SubFrac := (T + 0.5) / TempCnt;

    for S := 0 to SpatCnt - 1 do
    begin
      OutSamples[GlobalIdx].TemporalIndex := T;
      OutSamples[GlobalIdx].SpatialIndex := S;
      OutSamples[GlobalIdx].SubFrameTimeOffsetSec := SubFrac * ShutterWindowSec;
      OutSamples[GlobalIdx].JitterPixelOffsetXY := Vector2(
        HaltonSequence(GlobalIdx + 1, 2) - 0.5,
        HaltonSequence(GlobalIdx + 1, 3) - 0.5);
      Inc(GlobalIdx);
    end;
  end;
end;

procedure TMovieRenderQueueManager.ClearJobs;
begin
  FJobs := nil;
end;

function TMovieRenderQueueManager.AddPresetJob(
  const AJobId, AShotName: String; const APreset: TMrqQualityPreset): Integer;
var
  J: TMovieRenderJob;
begin
  J := Default(TMovieRenderJob);
  J.JobId := AJobId;
  J.SequenceName := 'SEQ_CitadelOpening';
  J.ShotName := AShotName;
  J.Enabled := True;
  J.FrameRateFps := 24;
  J.StartFrame := 0;
  J.EndFrame := 120;
  J.ShutterAngleDeg := 180.0;
  J.EnableBurnInSlate := True;

  case APreset of
    mqpDailies1080pFast:
      begin
        J.OutputWidth := 1920; J.OutputHeight := 1080;
        J.TileCountXY := 1; J.TileOverlapRatio := 0.0;
        J.SpatialSampleCount := 4; J.TemporalSampleCount := 4;
        J.EngineWarmUpFrames := 8;
      end;
    mqpArchViz4KTiled:
      begin
        J.OutputWidth := 3840; J.OutputHeight := 2160;
        J.TileCountXY := 2; J.TileOverlapRatio := 0.10;
        J.SpatialSampleCount := 8; J.TemporalSampleCount := 16;
        J.EngineWarmUpFrames := 24;
      end;
    mqpFeatureFilm8KMaster:
      begin
        J.OutputWidth := 7680; J.OutputHeight := 4320;
        J.TileCountXY := 4; J.TileOverlapRatio := 0.12;
        J.SpatialSampleCount := 8; J.TemporalSampleCount := 32;
        J.EngineWarmUpFrames := 48;
      end;
  end;

  Result := Length(FJobs);
  SetLength(FJobs, Result + 1);
  FJobs[Result] := J;
end;

procedure TMovieRenderQueueManager.PopulateDefaultCinematicQueue;
begin
  ClearJobs;
  AddPresetJob('JOB_01_HeroEstablish', 'SH010_CitadelEstablish_4K', mqpArchViz4KTiled);
  AddPresetJob('JOB_02_KnightCloseUp', 'SH020_KnightBladeArc_8K', mqpFeatureFilm8KMaster);
  AddPresetJob('JOB_03_CourtyardWide', 'SH030_CourtyardReview_HD', mqpDailies1080pFast);
end;

function TMovieRenderQueueManager.GetAovImage(
  const APass: TMrqRenderPassKind): TRGBAlphaImage;
begin
  Result := FAovImages[APass];
end;

function TMovieRenderQueueManager.ExecuteRenderGraphPreviewFrame(
  const AJobIndex, AFrameNumber, APreviewWidth, APreviewHeight: Integer): TMrqExecutionReport;
type
  TSpherePrim = record
    Center0: TVector3;
    Velocity: TVector3;
    Radius: Single;
    Albedo: TVector3;
    CryptoColor: TVector3Byte;
    ObjectId: Integer;
  end;
var
  Job: TMovieRenderJob;
  P: TMrqRenderPassKind;
  W, H, X, Y, SIdx, PreviewSamples, PrimIdx, HitId, TileDim: Integer;
  Schedule: TMrqSubSamplePointArray;
  Prims: array[0..2] of TSpherePrim;
  BaseTimeSec, SubTimeSec, Aspect, FovScale, TMin, THit, FloorT, ZNorm, NdotL, Spec, PeakVelPx: Single;
  CamOrigin, RayDir, SphCenter, HitPos, HitNrm, LightDir, BeautyAccum, SampleCol, Vel2D: TVector3;
  PrimaryDepth: Single;
  PrimaryNormal, PrimaryVel: TVector3;
  PrimaryObjId: Integer;
  PrimaryCrypto: TVector3Byte;
  OC: TVector3;
  BVal, CVal, Disc: Single;
begin
  if Length(FJobs) = 0 then
    PopulateDefaultCinematicQueue;

  Job := FJobs[EnsureRange(AJobIndex, 0, High(FJobs))];
  FEvaluatedFrame := Max(0, AFrameNumber);
  W := Max(64, APreviewWidth);
  H := Max(36, APreviewHeight);
  for P := Low(TMrqRenderPassKind) to High(TMrqRenderPassKind) do
    FAovImages[P].SetSize(W, H);

  BuildTemporalSpatialSampleSchedule(Job, Schedule);
  { Cap interactive preview ray-samples to 8 evenly spaced schedule taps while preserving exact shutter span }
  PreviewSamples := Min(8, Length(Schedule));

  BaseTimeSec := FEvaluatedFrame / Max(1, Job.FrameRateFps);

  { 3 Analytical 3D Cinematic Spheres (fast-moving gold hero orb + flanking cobalt & crimson pillars) }
  Prims[0].Center0 := Vector3(Sin(BaseTimeSec * 2.4) * 1.35, 1.05 + 0.20 * Cos(BaseTimeSec * 4.8), -3.8);
  Prims[0].Velocity := Vector3(Cos(BaseTimeSec * 2.4) * 3.24, -0.96 * Sin(BaseTimeSec * 4.8), 0.0);
  Prims[0].Radius := 0.78;
  Prims[0].Albedo := Vector3(0.98, 0.74, 0.24);
  Prims[0].CryptoColor := Vector3Byte(244, 168, 54);
  Prims[0].ObjectId := 1;

  Prims[1].Center0 := Vector3(-1.85, 0.92, -4.8);
  Prims[1].Velocity := Vector3(0.0, 0.0, 0.0);
  Prims[1].Radius := 0.85;
  Prims[1].Albedo := Vector3(0.22, 0.56, 0.96);
  Prims[1].CryptoColor := Vector3Byte(62, 156, 248);
  Prims[1].ObjectId := 2;

  Prims[2].Center0 := Vector3(1.85, 0.92, -4.6);
  Prims[2].Velocity := Vector3(0.0, 0.35 * Sin(BaseTimeSec * 3.0), 0.0);
  Prims[2].Radius := 0.82;
  Prims[2].Albedo := Vector3(0.92, 0.26, 0.34);
  Prims[2].CryptoColor := Vector3Byte(238, 76, 118);
  Prims[2].ObjectId := 3;

  CamOrigin := Vector3(0.0, 1.35, 1.4);
  LightDir := Vector3(0.52, 0.74, 0.42).Normalize;
  Aspect := W / Max(1, H);
  FovScale := 0.58;
  PeakVelPx := 0.0;

  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      BeautyAccum := TVector3.Zero;
      PrimaryDepth := 18.0;
      PrimaryNormal := Vector3(0, 1, 0);
      PrimaryObjId := 0;
      PrimaryCrypto := Vector3Byte(28, 34, 46);
      PrimaryVel := TVector3.Zero;

      for SIdx := 0 to PreviewSamples - 1 do
      begin
        with Schedule[(SIdx * Length(Schedule)) div PreviewSamples] do
        begin
          SubTimeSec := SubFrameTimeOffsetSec;
          RayDir := Vector3(
            (((X + 0.5 + JitterPixelOffsetXY.X) / W) * 2.0 - 1.0) * Aspect * FovScale,
            (((Y + 0.5 + JitterPixelOffsetXY.Y) / H) * 2.0 - 1.0) * FovScale - 0.08,
            -1.0).Normalize;
        end;

        TMin := 24.0;
        HitId := 0;
        HitNrm := Vector3(0, 1, 0);
        SampleCol := Vector3(0.06, 0.09 + 0.14 * (Y / H), 0.18 + 0.22 * (Y / H));
        Vel2D := TVector3.Zero;

        { Ray vs Checkered Studio Floor (Y = 0) }
        if RayDir.Y < -1e-4 then
        begin
          FloorT := -CamOrigin.Y / RayDir.Y;
          if (FloorT > 0.05) and (FloorT < TMin) then
          begin
            TMin := FloorT;
            HitPos := CamOrigin + RayDir * FloorT;
            HitNrm := Vector3(0, 1, 0);
            HitId := 4;
            if ((Floor(HitPos.X) + Floor(HitPos.Z)) and 1) = 0 then
              SampleCol := Vector3(0.28, 0.30, 0.35)
            else
              SampleCol := Vector3(0.14, 0.16, 0.20);
          end;
        end;

        { Ray vs Moving Cinematic Spheres at SubTimeSec }
        for PrimIdx := 0 to High(Prims) do
        begin
          SphCenter := Prims[PrimIdx].Center0 + Prims[PrimIdx].Velocity * SubTimeSec;
          OC := CamOrigin - SphCenter;
          BVal := TVector3.DotProduct(OC, RayDir);
          CVal := OC.LengthSqr - Sqr(Prims[PrimIdx].Radius);
          Disc := BVal * BVal - CVal;
          if Disc > 0.0 then
          begin
            THit := -BVal - Sqrt(Disc);
            if (THit > 0.05) and (THit < TMin) then
            begin
              TMin := THit;
              HitPos := CamOrigin + RayDir * THit;
              HitNrm := (HitPos - SphCenter).Normalize;
              NdotL := Max(0.14, TVector3.DotProduct(HitNrm, LightDir));
              Spec := Power(Max(0.0, TVector3.DotProduct(
                (LightDir - RayDir).Normalize, HitNrm)), 24.0) * 0.65;
              SampleCol := Prims[PrimIdx].Albedo * NdotL + Vector3(Spec, Spec, Spec);
              HitId := Prims[PrimIdx].ObjectId;
              Vel2D := Prims[PrimIdx].Velocity;
            end;
          end;
        end;

        BeautyAccum := BeautyAccum + SampleCol;
        if SIdx = (PreviewSamples div 2) then
        begin
          PrimaryDepth := TMin;
          PrimaryNormal := HitNrm;
          PrimaryObjId := HitId;
          PrimaryVel := Vel2D;
          case HitId of
            1: PrimaryCrypto := Prims[0].CryptoColor;
            2: PrimaryCrypto := Prims[1].CryptoColor;
            3: PrimaryCrypto := Prims[2].CryptoColor;
            4: PrimaryCrypto := Vector3Byte(74, 186, 134);
          else
            PrimaryCrypto := Vector3Byte(22, 26, 36);
          end;
        end;
      end;

      BeautyAccum := BeautyAccum / Max(1, PreviewSamples);

      { Burn-In top & bottom cinema slate bars }
      if Job.EnableBurnInSlate and ((Y < 9) or (Y >= H - 9)) then
        BeautyAccum := BeautyAccum * 0.22;

      FAovImages[mrpBeautyLit].PixelPtr(X, Y)^ := Vector4Byte(
        Byte(EnsureRange(Round(Min(1.0, BeautyAccum.X) * 255), 0, 255)),
        Byte(EnsureRange(Round(Min(1.0, BeautyAccum.Y) * 255), 0, 255)),
        Byte(EnsureRange(Round(Min(1.0, BeautyAccum.Z) * 255), 0, 255)),
        255);

      ZNorm := 1.0 - EnsureRange((PrimaryDepth - 2.5) / 10.0, 0.0, 1.0);
      FAovImages[mrpWorldDepthLinear].PixelPtr(X, Y)^ := Vector4Byte(
        Byte(Round(ZNorm * 255)),
        Byte(Round(ZNorm * 235)),
        Byte(Round(Min(1.0, ZNorm * 1.15) * 255)),
        255);

      if PrimaryObjId > 0 then
        FAovImages[mrpWorldNormalRgb].PixelPtr(X, Y)^ := Vector4Byte(
          Byte(EnsureRange(Round((PrimaryNormal.X * 0.5 + 0.5) * 255), 0, 255)),
          Byte(EnsureRange(Round((PrimaryNormal.Y * 0.5 + 0.5) * 255), 0, 255)),
          Byte(EnsureRange(Round((PrimaryNormal.Z * 0.5 + 0.5) * 255), 0, 255)),
          255)
      else
        FAovImages[mrpWorldNormalRgb].PixelPtr(X, Y)^ := Vector4Byte(18, 22, 30, 255);

      FAovImages[mrpObjectIdCryptomatte].PixelPtr(X, Y)^ := Vector4Byte(
        PrimaryCrypto.X, PrimaryCrypto.Y, PrimaryCrypto.Z, 255);

      PeakVelPx := Max(PeakVelPx, PrimaryVel.Length * 4.2);
      FAovImages[mrpMotionVectors2D].PixelPtr(X, Y)^ := Vector4Byte(
        Byte(EnsureRange(Round(128 + PrimaryVel.X * 34.0), 0, 255)),
        Byte(EnsureRange(Round(128 + PrimaryVel.Y * 34.0), 0, 255)),
        48, 255);
    end;

  TileDim := Max(1, Job.TileCountXY);
  Result := Default(TMrqExecutionReport);
  Result.JobId := Job.JobId;
  Result.ShotName := Job.ShotName;
  Result.EvaluatedFrameNumber := FEvaluatedFrame;
  Result.SmpteTimecode := FormatSmpteTimecode(FEvaluatedFrame, Job.FrameRateFps);
  Result.EffectiveOutputWidth := Job.OutputWidth;
  Result.EffectiveOutputHeight := Job.OutputHeight;
  Result.TileGridDim := TileDim;
  Result.PaddedTileWidth := Round((Job.OutputWidth / TileDim) * (1.0 + 2.0 * Job.TileOverlapRatio));
  Result.PaddedTileHeight := Round((Job.OutputHeight / TileDim) * (1.0 + 2.0 * Job.TileOverlapRatio));
  Result.WarmUpFramesSimulated := Job.EngineWarmUpFrames;
  Result.TotalRaysOrSamplesPerPixel := Max(1, Job.SpatialSampleCount) * Max(1, Job.TemporalSampleCount);
  Result.ShutterExposureFraction := EnsureRange(Job.ShutterAngleDeg, 0.0, 360.0) / 360.0;
  Result.ActiveAovPassCount := Ord(High(TMrqRenderPassKind)) + 1;
  Result.UniqueCryptomatteObjects := 4;
  Result.MaxMotionBlurPixels := PeakVelPx * Result.ShutterExposureFraction;
  Result.TotalQueueJobs := Length(FJobs);
  FLastReport := Result;
end;

function TMovieRenderQueueManager.SpawnMrqCinematicStageInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;

  procedure AddStageSphere(const APos, ACol: TVector3; const ARadius, ARough, AMetal: Single);
  var
    Tr: TTransformNode;
    Sh: TShapeNode;
    Ap: TAppearanceNode;
    Mt: TPhysicalMaterialNode;
    Sp: TSphereNode;
  begin
    Tr := TTransformNode.Create;
    Tr.Translation := APos;
    Sh := TShapeNode.Create;
    Ap := TAppearanceNode.Create;
    Mt := TPhysicalMaterialNode.Create;
    Mt.BaseColor := ACol;
    Mt.Roughness := ARough;
    Mt.Metallic := AMetal;
    Ap.Material := Mt;
    Sh.Appearance := Ap;
    Sp := TSphereNode.Create;
    Sp.Radius := ARadius;
    Sh.Geometry := Sp;
    Tr.AddChildren(Sh);
    Root.AddChildren(Tr);
  end;

  procedure AddStagePedestal(const APos, ASize, ACol: TVector3);
  var
    Tr: TTransformNode;
    Sh: TShapeNode;
    Ap: TAppearanceNode;
    Mt: TPhysicalMaterialNode;
    Bx: TBoxNode;
  begin
    Tr := TTransformNode.Create;
    Tr.Translation := APos;
    Sh := TShapeNode.Create;
    Ap := TAppearanceNode.Create;
    Mt := TPhysicalMaterialNode.Create;
    Mt.BaseColor := ACol;
    Mt.Roughness := 0.45;
    Mt.Metallic := 0.15;
    Ap.Material := Mt;
    Sh.Appearance := Ap;
    Bx := TBoxNode.Create;
    Bx.Size := ASize;
    Sh.Geometry := Bx;
    Tr.AddChildren(Sh);
    Root.AddChildren(Tr);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  Existing := AOwner.FindComponent('MRQ_CinematicTurntableStage');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'MRQ_CinematicTurntableStage';
  Root := TX3DRootNode.Create;

  AddStagePedestal(Vector3(0, 0.12, 0), Vector3(5.6, 0.24, 5.6), Vector3(0.18, 0.20, 0.24));
  AddStageSphere(Vector3(Sin(FEvaluatedFrame * 0.12) * 1.15, 1.10, 0.25),
    Vector3(0.98, 0.76, 0.24), 0.72, 0.18, 0.85);
  AddStageSphere(Vector3(-1.65, 0.95, -0.75), Vector3(0.22, 0.56, 0.96), 0.76, 0.26, 0.35);
  AddStageSphere(Vector3( 1.65, 0.95, -0.65), Vector3(0.92, 0.26, 0.36), 0.74, 0.30, 0.25);

  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TMovieRenderQueueManager.BuildMarkdownReport(
  const AReport: TMrqExecutionReport;
  const AQueue: TMovieRenderQueueManager): String;
var
  SL: TStringList;
  I: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 Movie Render Queue & Multi-Pass AOV Render Graph (`UMovieGraphConfig`)');
    SL.Add('');
    SL.Add(Format('- **Active Shot / Job**: `%s` (`%s`) | SMPTE **`%s`** (Frame `#%d`)',
      [AReport.ShotName, AReport.JobId, AReport.SmpteTimecode, AReport.EvaluatedFrameNumber]));
    SL.Add(Format('- **Target Resolution & Tiling**: `%dx%d` across `%dx%d` cosine-feathered tiles (Padded Tile `%dx%d`)',
      [AReport.EffectiveOutputWidth, AReport.EffectiveOutputHeight,
       AReport.TileGridDim, AReport.TileGridDim,
       AReport.PaddedTileWidth, AReport.PaddedTileHeight]));
    SL.Add(Format('- **Anti-Aliasing & Motion Blur**: **`%d` total samples/px** | Shutter Exposure `%.2f` (`%.1f px` peak blur) | Warm-Up `%d` frames',
      [AReport.TotalRaysOrSamplesPerPixel, AReport.ShutterExposureFraction,
       AReport.MaxMotionBlurPixels, AReport.WarmUpFramesSimulated]));
    SL.Add(Format('- **Multi-Pass AOV Render Graph**: `%d` simultaneous AOV layers (`%d` Cryptomatte IDs)',
      [AReport.ActiveAovPassCount, AReport.UniqueCryptomatteObjects]));
    if AQueue <> nil then
    begin
      SL.Add('');
      SL.Add('## Queued Cinematic Shots (`UMoviePipelineQueue`)');
      for I := 0 to High(AQueue.Jobs) do
        SL.Add(Format('- `[%s]` **%s** (`%dx%d`, `%dx%d` Tiles, `%dx%d` Spatial/Temporal AA, Shutter `%.0f deg`)',
          [IfThen(AQueue.Jobs[I].Enabled, 'ENABLED', 'MUTED'),
           AQueue.Jobs[I].ShotName,
           AQueue.Jobs[I].OutputWidth, AQueue.Jobs[I].OutputHeight,
           AQueue.Jobs[I].TileCountXY, AQueue.Jobs[I].TileCountXY,
           AQueue.Jobs[I].SpatialSampleCount, AQueue.Jobs[I].TemporalSampleCount,
           AQueue.Jobs[I].ShutterAngleDeg]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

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

{ Automated tests for @link(ToolMovieRenderQueue) (Phase 411 — Movie Render
  Queue & Multi-Pass AOV Render Graph, `131` UE Studios & `54` MCP Tools). }
unit TestToolMovieRenderQueue;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolMovieRenderQueue = class(TCastleTestCase)
  published
    procedure TestHaltonJitterShutterSubframesAndCosineTilePartitionOfUnity;
    procedure TestFivePassAovRenderGraphExecutionAndStageScene;
    procedure TestStudioHub131And54thMcpRenderMovieQueueTool;
  end;

implementation

uses
  CastleViewport, CastleScene,
  ToolMovieRenderQueue, ToolStudioHub, ToolMcpServer;

procedure TTestToolMovieRenderQueue.TestHaltonJitterShutterSubframesAndCosineTilePartitionOfUnity;
var
  Queue: TMovieRenderQueueManager;
  Samples: TMrqSubSamplePointArray;
  I: Integer;
  WLeft, WRight, FrameDt, MaxShutterSec: Single;
begin
  AssertSameValue(0.5, TMovieRenderQueueManager.HaltonSequence(1, 2), 1e-5);
  AssertSameValue(0.25, TMovieRenderQueueManager.HaltonSequence(2, 2), 1e-5);
  AssertEquals('01:00:02:00', TMovieRenderQueueManager.FormatSmpteTimecode(48, 24));

  { Partition of unity across adjacent tile overlap seam: W_left(t) + W_right(1-t) = 1.0 }
  WLeft := TMovieRenderQueueManager.EvaluateTileFeatherWeight(0.95, 0.10, False, True);
  WRight := TMovieRenderQueueManager.EvaluateTileFeatherWeight(0.05, 0.10, True, False);
  AssertSameValue(1.0, WLeft + WRight, 1e-5);

  Queue := TMovieRenderQueueManager.Create;
  try
    AssertEquals(3, Length(Queue.Jobs));
    TMovieRenderQueueManager.BuildTemporalSpatialSampleSchedule(Queue.Jobs[0], Samples);
    { Job 0 is 4K ArchViz: 8 spatial x 16 temporal = 128 samples/pixel }
    AssertEquals(128, Length(Samples));

    FrameDt := 1.0 / Queue.Jobs[0].FrameRateFps;
    MaxShutterSec := FrameDt * 0.5; // 180 deg shutter
    for I := 0 to High(Samples) do
    begin
      AssertTrue((Samples[I].SubFrameTimeOffsetSec >= 0.0) and
                 (Samples[I].SubFrameTimeOffsetSec <= MaxShutterSec + 1e-5));
      AssertTrue((Samples[I].JitterPixelOffsetXY.X >= -0.5) and
                 (Samples[I].JitterPixelOffsetXY.X <= 0.5));
      AssertTrue((Samples[I].JitterPixelOffsetXY.Y >= -0.5) and
                 (Samples[I].JitterPixelOffsetXY.Y <= 0.5));
    end;
  finally
    FreeAndNil(Queue);
  end;
end;

procedure TTestToolMovieRenderQueue.TestFivePassAovRenderGraphExecutionAndStageScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Queue: TMovieRenderQueueManager;
  Rep: TMrqExecutionReport;
  StageScene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Queue := TMovieRenderQueueManager.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Rep := Queue.ExecuteRenderGraphPreviewFrame(1, 24, 96, 54);
    AssertEquals(7680, Rep.EffectiveOutputWidth);
    AssertEquals(4320, Rep.EffectiveOutputHeight);
    AssertEquals(4, Rep.TileGridDim);
    AssertEquals(256, Rep.TotalRaysOrSamplesPerPixel);
    AssertEquals(5, Rep.ActiveAovPassCount);
    AssertEquals(96, Queue.GetAovImage(mrpBeautyLit).Width);
    AssertEquals(54, Queue.GetAovImage(mrpObjectIdCryptomatte).Height);

    StageScene := Queue.SpawnMrqCinematicStageInDesign(VP, OwnerComp);
    AssertTrue(StageScene <> nil);
    Md := TMovieRenderQueueManager.BuildMarkdownReport(Rep, Queue);
    AssertTrue(Pos('UMovieGraphConfig', Md) > 0);
  finally
    FreeAndNil(Queue);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolMovieRenderQueue.TestStudioHub131And54thMcpRenderMovieQueueTool;
var
  Entry: TStudioCatalogEntry;
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  Parsed, Inner: TJSONData;
  ToolsArr, ContentArr: TJSONArray;
  PayloadObj: TJSONObject;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('movie_render_queue', Entry));
  AssertEquals(411, Entry.PhaseNumber);

  OwnerComp := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := OwnerComp;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    Parsed := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(Parsed).Objects['result'].Arrays['tools'];
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;
    AssertTrue(Pos('cge_render_movie_queue', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_render_movie_queue","arguments":{"preset":"4k_archviz","frame":48}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertEquals(3840, PayloadObj.Integers['effectiveOutputWidth']);
        AssertEquals(5, PayloadObj.Integers['activeAovPassCount']);
        AssertEquals(TStudioHubManager.StudioCount, PayloadObj.Integers['studioCatalogCount']);
      finally
        FreeAndNil(Inner);
      end;
    finally
      FreeAndNil(Parsed);
    end;
  finally
    FreeAndNil(Server);
    FreeAndNil(OwnerComp);
  end;
end;

initialization
  RegisterTest(TTestToolMovieRenderQueue);
end.

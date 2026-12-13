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

{ Automated tests for @link(ToolPixelStreaming2) (Phase 419 — UE 5.5 Pixel
  Streaming 2 WebRTC ABR & Browser Input Back-Projection Studio, `139` UE
  Studios & `62` MCP Tools). }
unit TestToolPixelStreaming2;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPixelStreaming2 = class(TCastleTestCase)
  published
    procedure TestWebRtcAbrCongestionScalingAv1EfficiencyAndFreezeFrame;
    procedure TestBrowserNormalizedUvBackProjectionAnd3dStageScene;
    procedure TestStudioHub139And62ndMcpStreamPixelWebrtcTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPixelStreaming2, ToolStudioHub, ToolMcpServer;

procedure TTestToolPixelStreaming2.TestWebRtcAbrCongestionScalingAv1EfficiencyAndFreezeFrame;
var
  Sess: TPixelStreaming2Session;
  RepFiberAv1, RepFiberH264, Rep4G, RepFreeze: TPixelStreaming2Report;
begin
  Sess := TPixelStreaming2Session.Create;
  try
    Sess.NetworkProfile := psnpLanFiber50Mbps;
    Sess.ActiveCodec := psckAv1HardwareNvenc;
    RepFiberAv1 := Sess.EvaluateWebRtcStream;

    Sess.ActiveCodec := psckH264LowLatency;
    RepFiberH264 := Sess.EvaluateWebRtcStream;
    AssertTrue(RepFiberAv1.TargetBitrateMbps < RepFiberH264.TargetBitrateMbps);
    AssertEquals(1920, RepFiberAv1.StreamWidthPx);

    Sess.NetworkProfile := psnpCongested4GLossy;
    Rep4G := Sess.EvaluateWebRtcStream;
    AssertEquals(1280, Rep4G.StreamWidthPx);
    AssertEquals(30, Rep4G.TargetFps);
    AssertTrue(Rep4G.QuantizationParameterQp > RepFiberH264.QuantizationParameterQp);

    Sess.NetworkProfile := psnpFreezeFrameSnapshot;
    RepFreeze := Sess.EvaluateWebRtcStream;
    AssertTrue(RepFreeze.FreezeFrameActive);
    AssertTrue(RepFreeze.TargetBitrateMbps < 0.5);
  finally
    FreeAndNil(Sess);
  end;
end;

procedure TTestToolPixelStreaming2.TestBrowserNormalizedUvBackProjectionAnd3dStageScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Sess: TPixelStreaming2Session;
  HitLeft, HitRight: TVector3;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Sess := TPixelStreaming2Session.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    HitLeft := Sess.BackProjectBrowserUvToFloor(Vector2(0.15, 0.50));
    HitRight := Sess.BackProjectBrowserUvToFloor(Vector2(0.85, 0.50));
    AssertTrue(HitLeft.X < 0.0);
    AssertTrue(HitRight.X > 0.0);
    AssertSameValue(0.0, HitLeft.Y, 1e-4);

    Scene := Sess.SpawnPixelStreamStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 80);

    Md := TPixelStreaming2Session.BuildMarkdownReport(Sess.LastReport, Sess);
    AssertTrue(Pos('UPixelStreaming2Plugin', Md) > 0);
  finally
    FreeAndNil(Sess);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPixelStreaming2.TestStudioHub139And62ndMcpStreamPixelWebrtcTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pixel_streaming_2', Entry));
  AssertEquals(419, Entry.PhaseNumber);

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
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_pixel_webrtc","arguments":{"networkProfile":"4g","cursorU":0.75,"cursorV":0.40}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(1280, PayloadObj.Integers['streamWidthPx']);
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
  RegisterTest(TTestToolPixelStreaming2);

end.

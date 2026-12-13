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

{ Automated tests for @link(ToolElectraImgMediaExr) (Phase 459 — UE 5.5
  `Electra` & `ImgMedia` `UImgMediaSource` Tiled OpenEXR Mip Streamer Studio,
  `179` UE Studios & `102` MCP Tools). }
unit TestToolElectraImgMediaExr;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolElectraImgMediaExr = class(TCastleTestCase)
  published
    procedure TestSmartExrMipBandwidthSavingsZeroDropsVsUnmipmappedStall;
    procedure TestMediaScreens3dStageSceneAndMarkdownReport;
    procedure TestStudioHub179And102ndMcpStreamImgMediaExrMipsTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolElectraImgMediaExr, ToolStudioHub, ToolMcpServer;

procedure TTestToolElectraImgMediaExr.TestSmartExrMipBandwidthSavingsZeroDropsVsUnmipmappedStall;
var
  Strm: TElectraImgMediaExrStreamer;
  RepSmart, RepNaive: TElectraImgMediaReport;
begin
  Strm := TElectraImgMediaExrStreamer.Create;
  try
    Strm.Preset := imspSmartCameraDistanceMipTiles;
    RepSmart := Strm.StreamImgMediaSequence;
    AssertEquals(0, RepSmart.DroppedExrFrames);
    AssertTrue(RepSmart.BandwidthSavedPct > 75.0);
    AssertTrue(RepSmart.AvPtsSyncDriftMs < 1.0);

    Strm.Preset := imspNaiveFull4KUnmipmappedStall;
    RepNaive := Strm.StreamImgMediaSequence;
    AssertTrue(RepNaive.DroppedExrFrames > 0);
    AssertTrue(RepNaive.TotalDiskReadMBps > RepSmart.TotalDiskReadMBps);
  finally
    FreeAndNil(Strm);
  end;
end;

procedure TTestToolElectraImgMediaExr.TestMediaScreens3dStageSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Strm: TElectraImgMediaExrStreamer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Strm := TElectraImgMediaExrStreamer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Strm.SpawnMediaScreensInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 64);

    Md := TElectraImgMediaExrStreamer.BuildMarkdownReport(Strm.LastReport, Strm);
    AssertTrue(Pos('UImgMediaSource', Md) > 0);
  finally
    FreeAndNil(Strm);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolElectraImgMediaExr.TestStudioHub179And102ndMcpStreamImgMediaExrMipsTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('electra_imgmedia_exr_streamer', Entry));
  AssertEquals(459, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_imgmedia_exr_mips","arguments":{"preset":"smart_mips"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['droppedExrFrames']);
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
  RegisterTest(TTestToolElectraImgMediaExr);

end.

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

{ Automated tests for @link(ToolSparseVolumeTexVdb) (Phase 474 — UE 5.5
  `Sparse Volume Textures` OpenVDB Page-Table Streamer Studio, 194 UE Studios). }
unit TestToolSparseVolumeTexVdb;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSparseVolumeTexVdb = class(TCastleTestCase)
  published
    procedure TestSparseBrick91PctEmptyVoxelSavingsVsDense3dVolume;
    procedure TestSparseVdbPlume3dSceneAndMarkdownReport;
    procedure TestStudioHub194And117thMcpStreamSparseVolumeVdbTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSparseVolumeTexVdb, ToolStudioHub, ToolMcpServer;

procedure TTestToolSparseVolumeTexVdb.TestSparseBrick91PctEmptyVoxelSavingsVsDense3dVolume;
var
  St: TSparseVolumeTexVdbStreamer;
  RepSparse, RepLocked, RepDense: TSparseVolumeVdbReport;
begin
  St := TSparseVolumeTexVdbStreamer.Create;
  try
    St.Mode := svsSparseBrickMipStreamer;
    RepSparse := St.StreamVdbSequence;
    AssertTrue(RepSparse.EmptyVoxelSavingsPct > 90.0);
    AssertTrue(RepSparse.ResidentVramMb < 75.0);

    St.Mode := svsResidentMipZeroLocked;
    RepLocked := St.StreamVdbSequence;
    AssertTrue(RepLocked.ResidentVramMb > RepSparse.ResidentVramMb);

    St.Mode := svsNaiveDense3dVolumeTexture;
    RepDense := St.StreamVdbSequence;
    AssertTrue(RepSparse.ResidentVramMb < RepDense.ResidentVramMb * 0.10);
  finally
    FreeAndNil(St);
  end;
end;

procedure TTestToolSparseVolumeTexVdb.TestSparseVdbPlume3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  St: TSparseVolumeTexVdbStreamer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  St := TSparseVolumeTexVdbStreamer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := St.SpawnSparseVdbBricksInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 400);

    Md := TSparseVolumeTexVdbStreamer.BuildMarkdownReport(St.LastReport, St);
    AssertTrue(Pos('UAnimatedSparseVolumeTexture', Md) > 0);
  finally
    FreeAndNil(St);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSparseVolumeTexVdb.TestStudioHub194And117thMcpStreamSparseVolumeVdbTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('sparse_volume_texture_vdb_streamer', Entry));
  AssertEquals(474, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_stream_sparse_volume_vdb","arguments":{"mode":"sparse_mips"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['emptyVoxelSavingsPct'] > 90.0);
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
  RegisterTest(TTestToolSparseVolumeTexVdb);

end.

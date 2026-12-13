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

{ Automated tests for @link(ToolAssetAuditPakchunk) (Phase 460 — UE 5.5
  `Asset Audit` & `UPrimaryAssetLabel` `pakchunk0..5` Partitioner Studio,
  Horizon 19 Finale: **180 UE Studios & 103 MCP Tools**). }
unit TestToolAssetAuditPakchunk;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAssetAuditPakchunk = class(TCastleTestCase)
  published
    procedure TestHardReferenceChunk0LeakDetectionAndSoftObjectPtrPlayGoReduction;
    procedure TestPakchunkContainers3dSceneAndMarkdownReport;
    procedure TestStudioHub180MilestoneAnd103rdMcpPartitionAssetPakchunksTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolAssetAuditPakchunk, ToolStudioHub, ToolMcpServer;

procedure TTestToolAssetAuditPakchunk.TestHardReferenceChunk0LeakDetectionAndSoftObjectPtrPlayGoReduction;
var
  Prt: TAssetAuditPakchunkPartitioner;
  RepLeak, RepClean, RepCdn: TAssetAuditPakchunkReport;
begin
  Prt := TAssetAuditPakchunkPartitioner.Create;
  try
    Prt.Mode := pamHardRefLeakIntoChunk0;
    RepLeak := Prt.AuditPakchunkPartition;
    AssertEquals(2, RepLeak.CrossChunkLeakCount);
    AssertSameValue(2480.0, RepLeak.LeakedIntoChunk0MB, 0.5);

    Prt.Mode := pamSoftObjectPtrCleanSplit;
    RepClean := Prt.AuditPakchunkPartition;
    AssertEquals(0, RepClean.CrossChunkLeakCount);
    AssertTrue(RepClean.PlayGoReductionPct > 58.0);
    AssertTrue(RepClean.InitialPlayGoChunk0MB < RepLeak.InitialPlayGoChunk0MB);

    Prt.Mode := pamChunkDownloaderHttpDelta;
    RepCdn := Prt.AuditPakchunkPartition;
    AssertTrue(RepCdn.HttpDeltaPatchMB > 100.0);
  finally
    FreeAndNil(Prt);
  end;
end;

procedure TTestToolAssetAuditPakchunk.TestPakchunkContainers3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Prt: TAssetAuditPakchunkPartitioner;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Prt := TAssetAuditPakchunkPartitioner.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Prt.SpawnPakchunkContainersInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 56);

    Md := TAssetAuditPakchunkPartitioner.BuildMarkdownReport(Prt.LastReport, Prt);
    AssertTrue(Pos('UPrimaryAssetLabel', Md) > 0);
  finally
    FreeAndNil(Prt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolAssetAuditPakchunk.TestStudioHub180MilestoneAnd103rdMcpPartitionAssetPakchunksTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('asset_audit_pakchunk_partitioner', Entry));
  AssertEquals(460, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_partition_asset_pakchunks","arguments":{"mode":"clean_softptr"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['crossChunkLeakCount']);
        AssertTrue(PayloadObj.Floats['playGoReductionPct'] > 58.0);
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
  RegisterTest(TTestToolAssetAuditPakchunk);

end.

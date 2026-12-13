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

{ Automated tests for @link(ToolInstancedStructBag) (Phase 455 — UE 5.5
  `CoreUObject` `FInstancedStruct` & `FInstancedPropertyBag` Studio, `175` UE
  Studios & `98` MCP Tools). }
unit TestToolInstancedStructBag;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolInstancedStructBag = class(TCastleTestCase)
  published
    procedure TestZeroGcContiguousPackingGuidSchemaCoercionVsHeapScatter;
    procedure TestContiguousStruct3dSceneAndMarkdownReport;
    procedure TestStudioHub175And98thMcpPackInstancedStructBagTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolInstancedStructBag, ToolStudioHub, ToolMcpServer;

procedure TTestToolInstancedStructBag.TestZeroGcContiguousPackingGuidSchemaCoercionVsHeapScatter;
var
  Pkr: TInstancedStructPropertyBagPacker;
  RepInline, RepLegacy: TInstancedStructBagReport;
begin
  Pkr := TInstancedStructPropertyBagPacker.Create;
  try
    Pkr.Mode := ismContiguousInlineStructStream;
    RepInline := Pkr.PackInstancedStructBag;
    AssertEquals(384, RepInline.ContiguousBufferBytes);
    AssertEquals(6, RepInline.CpuCacheLinesTouched);
    AssertEquals(0, RepInline.GcTrackedUObjectCount);
    AssertEquals(0, RepInline.DataLossFieldCount);
    AssertTrue(RepInline.EvalThroughputSpeedupX > 5.0);

    Pkr.Mode := ismLegacyHeapUObjectComparison;
    RepLegacy := Pkr.PackInstancedStructBag;
    AssertEquals(8, RepLegacy.GcTrackedUObjectCount);
    AssertTrue(RepLegacy.CpuCacheLinesTouched > RepInline.CpuCacheLinesTouched);
  finally
    FreeAndNil(Pkr);
  end;
end;

procedure TTestToolInstancedStructBag.TestContiguousStruct3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Pkr: TInstancedStructPropertyBagPacker;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Pkr := TInstancedStructPropertyBagPacker.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Pkr.SpawnContiguousStructBlocksInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 72);

    Md := TInstancedStructPropertyBagPacker.BuildMarkdownReport(Pkr.LastReport, Pkr);
    AssertTrue(Pos('FInstancedPropertyBag', Md) > 0);
  finally
    FreeAndNil(Pkr);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolInstancedStructBag.TestStudioHub175And98thMcpPackInstancedStructBagTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('instanced_struct_property_bag', Entry));
  AssertEquals(455, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_pack_instanced_struct_bag","arguments":{"mode":"inline_stream"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(0, PayloadObj.Integers['gcTrackedUObjectCount']);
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
  RegisterTest(TTestToolInstancedStructBag);

end.

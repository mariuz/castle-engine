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

{ Automated tests for @link(ToolWorldPartition2dGrid) (Phase 429 — World
  Partition 2D Editor Map, Region Loader & Multi-Grid Previewer Studio, `149`
  UE Studios & `72` MCP Tools). }
unit TestToolWorldPartition2dGrid;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolWorldPartition2dGrid = class(TCastleTestCase)
  published
    procedure TestMarqueeLoadRegionMultiGridHlodAndVelocityCapsuleSavings;
    procedure TestWorldPartition3dGridSceneAndMarkdownReport;
    procedure TestStudioHub149And72ndMcpAuditWorldPartitionGridTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolWorldPartition2dGrid, ToolStudioHub, ToolMcpServer;

procedure TTestToolWorldPartition2dGrid.TestMarqueeLoadRegionMultiGridHlodAndVelocityCapsuleSavings;
var
  Aud: TWorldPartition2dGridAuditor;
  RepPinned, RepUnpinned: TWp2dGridAuditReport;
begin
  Aud := TWorldPartition2dGridAuditor.Create;
  try
    Aud.SetMarqueePinnedRegion(0, 0, 2, 2, True);
    RepPinned := Aud.EvaluateWorldPartitionGrid;
    AssertEquals(64, RepPinned.TotalCells64);
    AssertTrue(RepPinned.EditorPinnedCellCount > 0);
    AssertTrue(RepPinned.StreamingActiveCellCount > 0);
    AssertTrue(RepPinned.HlodVistaCellCount > 0);
    AssertTrue(RepPinned.MemorySavedPercent > 55.0);

    Aud.MarqueePinEnabled := False;
    RepUnpinned := Aud.EvaluateWorldPartitionGrid;
    AssertEquals(0, RepUnpinned.EditorPinnedCellCount);
    AssertTrue(RepUnpinned.ResidentMemoryMB < RepPinned.ResidentMemoryMB);
  finally
    FreeAndNil(Aud);
  end;
end;

procedure TTestToolWorldPartition2dGrid.TestWorldPartition3dGridSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Aud: TWorldPartition2dGridAuditor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Aud := TWorldPartition2dGridAuditor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Aud.SpawnWorldPartitionGridInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 450);

    Md := TWorldPartition2dGridAuditor.BuildMarkdownReport(Aud.LastReport, Aud);
    AssertTrue(Pos('SWorldPartitionEditorGrid2D', Md) > 0);
  finally
    FreeAndNil(Aud);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolWorldPartition2dGrid.TestStudioHub149And72ndMcpAuditWorldPartitionGridTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('world_partition_2d_grid', Entry));
  AssertEquals(429, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_audit_world_partition_grid","arguments":{"gridLayer":"combined","marqueePin":true,"loadingRangeM":220.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['memorySavedPercent'] > 55.0);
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
  RegisterTest(TTestToolWorldPartition2dGrid);

end.

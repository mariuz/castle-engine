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

{ Automated tests for @link(ToolSvtVirtualTexturePool) (Phase 451 — UE 5.5
  Streaming Virtual Texturing `UVirtualTexture2D` & `UDIM` Physical Pool
  Studio, `171` UE Studios & `94` MCP Tools). }
unit TestToolSvtVirtualTexturePool;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSvtVirtualTexturePool = class(TCastleTestCase)
  published
    procedure TestUdimFeedbackMipSelectionVramSavingsAndPoolScaleRelief;
    procedure TestSvtUdimMatrix3dSceneAndMarkdownReport;
    procedure TestStudioHub171And94thMcpAuditSvtVirtualTexturePoolTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSvtVirtualTexturePool, ToolStudioHub, ToolMcpServer;

procedure TTestToolSvtVirtualTexturePool.TestUdimFeedbackMipSelectionVramSavingsAndPoolScaleRelief;
var
  Aud: TSvtVirtualTexturePoolAuditor;
  RepHero, RepThrash, RepScaled: TSvtVirtualTexturePoolReport;
begin
  Aud := TSvtVirtualTexturePoolAuditor.Create;
  try
    Aud.Scenario := sfsCloseUpHero1001to1004Mip0;
    Aud.PoolSizeScale := 1.0;
    RepHero := Aud.AuditSvtPool;
    AssertEquals(0, Aud.GetUdimTile(0).ResidentMip);
    AssertEquals(0, RepHero.MipDropThrashCount);
    AssertTrue(RepHero.VramSavedPct > 90.0);

    Aud.Scenario := sfsPoolOverflowEvictionThrash;
    Aud.PoolSizeScale := 1.0;
    RepThrash := Aud.AuditSvtPool;
    AssertTrue(RepThrash.MipDropThrashCount >= 2);

    Aud.PoolSizeScale := 2.0;
    RepScaled := Aud.AuditSvtPool;
    AssertEquals(0, RepScaled.MipDropThrashCount);
  finally
    FreeAndNil(Aud);
  end;
end;

procedure TTestToolSvtVirtualTexturePool.TestSvtUdimMatrix3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Aud: TSvtVirtualTexturePoolAuditor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Aud := TSvtVirtualTexturePoolAuditor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Aud.SpawnSvtUdimMatrixInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 120);

    Md := TSvtVirtualTexturePoolAuditor.BuildMarkdownReport(Aud.LastReport, Aud);
    AssertTrue(Pos('FVirtualTextureSystem', Md) > 0);
  finally
    FreeAndNil(Aud);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSvtVirtualTexturePool.TestStudioHub171And94thMcpAuditSvtVirtualTexturePoolTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('virtual_texture_streaming_mip_pool', Entry));
  AssertEquals(451, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_audit_svt_virtual_texture_pool","arguments":{"scenario":"closeup_hero","poolScale":1.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['vramSavedPct'] > 90.0);
        AssertEquals(0, PayloadObj.Integers['mipDropThrashCount']);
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
  RegisterTest(TTestToolSvtVirtualTexturePool);

end.

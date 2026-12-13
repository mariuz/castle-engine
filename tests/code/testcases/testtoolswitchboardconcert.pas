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

{ Automated tests for @link(ToolSwitchboardConcert) (Phase 465 — UE 5.5
  `Switchboard` & `Multi-User Editing` `ConcertSync` Studio, 185 UE Studios). }
unit TestToolSwitchboardConcert;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolSwitchboardConcert = class(TCastleTestCase)
  published
    procedure TestSubMicrosecondPtpLockVsUnlockedDriftAndConcertPersist;
    procedure TestClusterStage3dSceneAndMarkdownReport;
    procedure TestStudioHub185And108thMcpOrchestrateSwitchboardConcertTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolSwitchboardConcert, ToolStudioHub, ToolMcpServer;

procedure TTestToolSwitchboardConcert.TestSubMicrosecondPtpLockVsUnlockedDriftAndConcertPersist;
var
  Cnc: TSwitchboardMultiUserConcert;
  RepLock, RepDrift, RepCommit: TSwitchboardConcertReport;
begin
  Cnc := TSwitchboardMultiUserConcert.Create;
  try
    Cnc.Mode := scmPtpQuadroSyncLocked;
    RepLock := Cnc.AuditClusterSync;
    AssertTrue(RepLock.MaxPtpJitterUs < 0.50);
    AssertEquals(0, RepLock.FrameTearRiskCount);

    Cnc.Mode := scmUnlockedRenderDrift;
    RepDrift := Cnc.AuditClusterSync;
    AssertTrue(RepDrift.FrameTearRiskCount > 0);
    AssertTrue(RepDrift.MaxPtpJitterUs > 5000.0);

    Cnc.Mode := scmConcertPersistSessionCommit;
    RepCommit := Cnc.AuditClusterSync;
    AssertEquals(128, RepCommit.ConcertLedgerTransactions);
    AssertEquals(0, RepCommit.PackageLockConflicts);
  finally
    FreeAndNil(Cnc);
  end;
end;

procedure TTestToolSwitchboardConcert.TestClusterStage3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Cnc: TSwitchboardMultiUserConcert;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Cnc := TSwitchboardMultiUserConcert.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Cnc.SpawnClusterStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 48);

    Md := TSwitchboardMultiUserConcert.BuildMarkdownReport(Cnc.LastReport, Cnc);
    AssertTrue(Pos('ConcertSync', Md) > 0);
  finally
    FreeAndNil(Cnc);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSwitchboardConcert.TestStudioHub185And108thMcpOrchestrateSwitchboardConcertTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('switchboard_multiuser_concert', Entry));
  AssertEquals(465, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_orchestrate_switchboard_concert","arguments":{"mode":"persist_commit"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(128, PayloadObj.Integers['concertLedgerTransactions']);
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
  RegisterTest(TTestToolSwitchboardConcert);

end.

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

{ Automated tests for @link(ToolEnhancedInputComboAudit) (Phase 497 — UE 5.5
  `Enhanced Input` `UInputTriggerCombo` & Keybind Auditor Studio, 217 Studios &
  140th MCP Milestone!). }
unit TestToolEnhancedInputComboAudit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolEnhancedInputComboAudit = class(TCastleTestCase)
  published
    procedure TestChordedComboPriorityGateVsUnchordedKeyCollisions;
    procedure TestComboChordDeck3dSceneAndMarkdownReport;
    procedure TestStudioHub217And140thMcpMilestoneAuditEnhancedInputCombosTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolEnhancedInputComboAudit, ToolStudioHub, ToolMcpServer;

procedure TTestToolEnhancedInputComboAudit.TestChordedComboPriorityGateVsUnchordedKeyCollisions;
var
  Au: TEnhancedInputComboAuditor;
  RClean, RDual, RCol: TEnhancedInputComboReport;
begin
  Au := TEnhancedInputComboAuditor.Create;
  try
    Au.Mode := eicCleanChordPrioritiesZeroConflict;
    RClean := Au.AuditInputCombos;
    AssertTrue(RClean.KeymapShipReady);
    AssertEquals(0, RClean.DetectedBindingCollisions);
    AssertEquals(48, RClean.MappableKeySlots);

    Au.Mode := eicGamepadKbmDualProfileVerified;
    RDual := Au.AuditInputCombos;
    AssertTrue(RDual.KeymapShipReady);

    Au.Mode := eicAmbiguousUnchordedKeyCollision;
    RCol := Au.AuditInputCombos;
    AssertFalse(RCol.KeymapShipReady);
    AssertTrue(RCol.DetectedBindingCollisions > 0);
  finally
    FreeAndNil(Au);
  end;
end;

procedure TTestToolEnhancedInputComboAudit.TestComboChordDeck3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Au: TEnhancedInputComboAuditor;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Au := TEnhancedInputComboAuditor.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Au.SpawnComboChordDeckInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 112);

    Md := TEnhancedInputComboAuditor.BuildMarkdownReport(Au.LastReport, Au);
    AssertTrue(Pos('UInputTriggerCombo', Md) > 0);
  finally
    FreeAndNil(Au);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolEnhancedInputComboAudit.TestStudioHub217And140thMcpMilestoneAuditEnhancedInputCombosTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('enhanced_input_combo_keybind_auditor', Entry));
  AssertEquals(497, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_audit_enhanced_input_combos","arguments":{"mode":"clean_chords"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['keymapShipReady']);
        AssertEquals(0, PayloadObj.Integers['detectedBindingCollisions']);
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
  RegisterTest(TTestToolEnhancedInputComboAudit);

end.

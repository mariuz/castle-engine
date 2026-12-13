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

{ Automated tests for @link(ToolDataValidationGate) (Phase 446 — `Data
  Validation` `UEditorValidatorBase` Asset Rule Auditor & Pre-Submit Changelist
  Gate Studio, `166` UE Studios & `89` MCP Tools). }
unit TestToolDataValidationGate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolDataValidationGate = class(TCastleTestCase)
  published
    procedure TestStrictSubmitBlockAndOneClickAutoFixUnblock;
    procedure TestDataValidation3dGateSceneAndMarkdownReport;
    procedure TestStudioHub166And89thMcpValidateAssetChangelistTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolDataValidationGate, ToolStudioHub, ToolMcpServer;

procedure TTestToolDataValidationGate.TestStrictSubmitBlockAndOneClickAutoFixUnblock;
var
  Gate: TDataValidationChangelistGate;
  RepRaw, RepFixed: TDataValidationReport;
begin
  Gate := TDataValidationChangelistGate.Create;
  try
    Gate.ActiveRuleSet := dvrsPreSubmitStrictGate;
    RepRaw := Gate.ValidateChangelistAssets;
    AssertEquals(2, RepRaw.InvalidErrorCount);
    AssertFalse(RepRaw.ChangelistCanSubmit);

    Gate.ActiveRuleSet := dvrsAutoFixedCleanChangelist;
    RepFixed := Gate.ValidateChangelistAssets;
    AssertEquals(0, RepFixed.InvalidErrorCount);
    AssertEquals(3, RepFixed.AutoFixedAssetCount);
    AssertTrue(RepFixed.ChangelistCanSubmit);
  finally
    FreeAndNil(Gate);
  end;
end;

procedure TTestToolDataValidationGate.TestDataValidation3dGateSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Gate: TDataValidationChangelistGate;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Gate := TDataValidationChangelistGate.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Gate.SpawnValidationPillarsInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 96);

    Md := TDataValidationChangelistGate.BuildMarkdownReport(Gate.LastReport, Gate);
    AssertTrue(Pos('UEditorValidatorBase', Md) > 0);
  finally
    FreeAndNil(Gate);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolDataValidationGate.TestStudioHub166And89thMcpValidateAssetChangelistTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('data_validation_changelist_gate', Entry));
  AssertEquals(446, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_validate_asset_changelist","arguments":{"autoFix":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['changelistCanSubmit']);
        AssertEquals(3, PayloadObj.Integers['autoFixedAssetCount']);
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
  RegisterTest(TTestToolDataValidationGate);

end.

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

{ Automated tests for @link(ToolLandscapePatchStack) (Phase 495 — UE 5.5
  `Landscape Patch` (`ULandscapePatchManager`) Non-Destructive Stack Studio,
  215 Studios). }
unit TestToolLandscapePatchStack;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolLandscapePatchStack = class(TCastleTestCase)
  published
    procedure TestNonDestructiveActorPatchStackVsDestructiveFoundationGap;
    procedure TestPatchedTerrainSettlement3dSceneAndMarkdownReport;
    procedure TestStudioHub215And138thMcpApplyLandscapePatchStackTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolLandscapePatchStack, ToolStudioHub, ToolMcpServer;

procedure TTestToolLandscapePatchStack.TestNonDestructiveActorPatchStackVsDestructiveFoundationGap;
var
  Ev: TLandscapePatchStackEvaluator;
  RStack, RCirc, RDest: TLandscapePatchStackReport;
begin
  Ev := TLandscapePatchStackEvaluator.Create;
  try
    Ev.Mode := lpsNonDestructivePriorityPatchStack;
    RStack := Ev.EvaluatePatchStack;
    AssertTrue(RStack.NonDestructiveReversible);
    AssertEquals(5, RStack.ActivePatchCount);
    AssertSameValue(0.0, RStack.FoundationGapErrorCm, 0.01);

    Ev.Mode := lpsCirclePadFlattenOnlyMode;
    RCirc := Ev.EvaluatePatchStack;
    AssertTrue(RCirc.NonDestructiveReversible);

    Ev.Mode := lpsDestructiveBakedHeightSeamTear;
    RDest := Ev.EvaluatePatchStack;
    AssertFalse(RDest.NonDestructiveReversible);
    AssertTrue(RDest.FoundationGapErrorCm > 30.0);
  finally
    FreeAndNil(Ev);
  end;
end;

procedure TTestToolLandscapePatchStack.TestPatchedTerrainSettlement3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Ev: TLandscapePatchStackEvaluator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Ev := TLandscapePatchStackEvaluator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Ev.SpawnPatchedTerrainSettlementInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 500);

    Md := TLandscapePatchStackEvaluator.BuildMarkdownReport(Ev.LastReport, Ev);
    AssertTrue(Pos('ULandscapePatchManager', Md) > 0);
  finally
    FreeAndNil(Ev);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolLandscapePatchStack.TestStudioHub215And138thMcpApplyLandscapePatchStackTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('landscape_patch_nondestructive_stack', Entry));
  AssertEquals(495, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_apply_landscape_patch_stack","arguments":{"mode":"priority_stack"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Booleans['nonDestructiveReversible']);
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
  RegisterTest(TTestToolLandscapePatchStack);

end.

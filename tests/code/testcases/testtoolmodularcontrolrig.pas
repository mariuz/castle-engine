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

{ Automated tests for @link(ToolModularControlRig) (Phase 416 — Modular
  Control Rig Socket Connector & Multi-Limb Rig Assembler, `136` UE Studios &
  `59` MCP Tools). }
unit TestToolModularControlRig;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolModularControlRig = class(TCastleTestCase)
  published
    procedure TestHumanoidAndQuadrupedSocketConnectorResolutionAndAcyclicDag;
    procedure TestAnalytic2BoneIkReverseFootRollAnd3dModularRigScene;
    procedure TestStudioHub136And59thMcpAssembleModularControlRigTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolModularControlRig, ToolStudioHub, ToolMcpServer;

procedure TTestToolModularControlRig.TestHumanoidAndQuadrupedSocketConnectorResolutionAndAcyclicDag;
var
  AsmRig: TModularControlRigAssembler;
  RepHuman, RepNoDigits, RepQuad: TModularControlRigReport;
begin
  AsmRig := TModularControlRigAssembler.Create;
  try
    AsmRig.Archetype := mcraHumanoidBiped;
    AsmRig.IncludeHandDigitModules := True;
    RepHuman := AsmRig.AssembleModularRig;
    AssertEquals(8, RepHuman.ModuleCount);
    AssertEquals(8, RepHuman.ResolvedConnectorCount);
    AssertEquals(0, RepHuman.UnresolvedConnectorCount);
    AssertFalse(RepHuman.HasCyclicDependency);
    AssertTrue(RepHuman.TotalRigControlCount >= 35);

    AsmRig.IncludeHandDigitModules := False;
    RepNoDigits := AsmRig.AssembleModularRig;
    AssertEquals(6, RepNoDigits.ModuleCount);
    AssertEquals(6, RepNoDigits.ResolvedConnectorCount);

    AsmRig.Archetype := mcraQuadrupedCreature;
    RepQuad := AsmRig.AssembleModularRig;
    AssertEquals(7, RepQuad.ModuleCount);
    AssertEquals(7, RepQuad.ResolvedConnectorCount);
    AssertEquals(0, RepQuad.UnresolvedConnectorCount);
    AssertFalse(RepQuad.HasCyclicDependency);
  finally
    FreeAndNil(AsmRig);
  end;
end;

procedure TTestToolModularControlRig.TestAnalytic2BoneIkReverseFootRollAnd3dModularRigScene;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  AsmRig: TModularControlRigAssembler;
  KneeFlat, KneeRolled: TVector3;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  AsmRig := TModularControlRigAssembler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    AsmRig.ReverseFootRollDeg := 0.0;
    AsmRig.AssembleModularRig;
    KneeFlat := AsmRig.GetModule(4).MidJointWorldPos;

    AsmRig.ReverseFootRollDeg := 30.0;
    AsmRig.AssembleModularRig;
    KneeRolled := AsmRig.GetModule(4).MidJointWorldPos;
    AssertTrue((KneeFlat - KneeRolled).Length > 0.02);

    Scene := AsmRig.SpawnModularRigInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 100);

    Md := TModularControlRigAssembler.BuildMarkdownReport(AsmRig.LastReport, AsmRig);
    AssertTrue(Pos('UModularRig', Md) > 0);
  finally
    FreeAndNil(AsmRig);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolModularControlRig.TestStudioHub136And59thMcpAssembleModularControlRigTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('modular_control_rig', Entry));
  AssertEquals(416, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_assemble_modular_control_rig","arguments":{"archetype":"quadruped","footRollDeg":22.0}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(7, PayloadObj.Integers['moduleCount']);
        AssertEquals(0, PayloadObj.Integers['unresolvedConnectorCount']);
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
  RegisterTest(TTestToolModularControlRig);

end.

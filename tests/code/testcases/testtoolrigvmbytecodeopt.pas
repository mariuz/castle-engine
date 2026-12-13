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

{ Automated tests for @link(ToolRigVmBytecodeOpt) (Phase 479 — UE 5.5
  `RigVM` Bytecode AST Optimizer Studio, 199 UE Studios & 501 `*TestTool*`
  Tests Milestone). }
unit TestToolRigVmBytecodeOpt;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolRigVmBytecodeOpt = class(TCastleTestCase)
  published
    procedure TestAstConstantFoldingLazyBranchAnd69PctOpcodePruning;
    procedure TestRigVmAst3dSceneAndMarkdownReport;
    procedure TestStudioHub199And122ndMcpCompileRigVmBytecodeTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolRigVmBytecodeOpt, ToolStudioHub, ToolMcpServer;

procedure TTestToolRigVmBytecodeOpt.TestAstConstantFoldingLazyBranchAnd69PctOpcodePruning;
var
  Opt: TRigVmBytecodeAstOptimizer;
  RepFull, RepFold, RepDbg: TRigVmBytecodeOptReport;
begin
  Opt := TRigVmBytecodeAstOptimizer.Create;
  try
    Opt.OptLevel := rvoFullAstFoldLazyBranch;
    RepFull := Opt.CompileRigVmAst;
    AssertEquals(118, RepFull.FinalEmittedOpcodes);
    AssertTrue(RepFull.OpcodeReductionPct > 65.0);

    Opt.OptLevel := rvoConstantFoldOnlyNoLazy;
    RepFold := Opt.CompileRigVmAst;
    AssertTrue(RepFull.FinalEmittedOpcodes < RepFold.FinalEmittedOpcodes);

    Opt.OptLevel := rvoUnoptimizedDebugBytecode;
    RepDbg := Opt.CompileRigVmAst;
    AssertTrue(RepFull.PerCharacterExecMicroSec < RepDbg.PerCharacterExecMicroSec * 0.30);
  finally
    FreeAndNil(Opt);
  end;
end;

procedure TTestToolRigVmBytecodeOpt.TestRigVmAst3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Opt: TRigVmBytecodeAstOptimizer;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Opt := TRigVmBytecodeAstOptimizer.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Opt.SpawnRigVmAstGraphInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 160);

    Md := TRigVmBytecodeAstOptimizer.BuildMarkdownReport(Opt.LastReport, Opt);
    AssertTrue(Pos('FRigVMByteCode', Md) > 0);
  finally
    FreeAndNil(Opt);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRigVmBytecodeOpt.TestStudioHub199And122ndMcpCompileRigVmBytecodeTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('rigvm_bytecode_ast_optimizer', Entry));
  AssertEquals(479, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_compile_rigvm_bytecode","arguments":{"opt":"full_ast_lazy"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertEquals(118, PayloadObj.Integers['finalEmittedOpcodes']);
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
  RegisterTest(TTestToolRigVmBytecodeOpt);

end.

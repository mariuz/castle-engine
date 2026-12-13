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

{ Automated tests for @link(ToolPcgSubdivisionGrammar) (Phase 447 — `PCG
  Subdivision Grammar` Shape-Grammar Facade & Viaduct Studio, `167` UE Studios
  & `90` MCP Tools). }
unit TestToolPcgSubdivisionGrammar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolPcgSubdivisionGrammar = class(TCastleTestCase)
  published
    procedure TestZeroGapElasticGrammarSubdivisionAcrossSpans;
    procedure TestGrammarFacade3dSceneAndMarkdownReport;
    procedure TestStudioHub167And90thMcpSubdividePcgGrammarFacadeTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolPcgSubdivisionGrammar, ToolStudioHub, ToolMcpServer;

procedure TTestToolPcgSubdivisionGrammar.TestZeroGapElasticGrammarSubdivisionAcrossSpans;
var
  AsmG: TPcgSubdivisionGrammarAssembler;
  Rep26, Rep38: TPcgGrammarSubdivisionReport;
begin
  AsmG := TPcgSubdivisionGrammarAssembler.Create;
  try
    AsmG.Archetype := pgaHaussmannBoulevardFacade;
    AsmG.TargetSpanLengthM := 26.0;
    AsmG.FloorStoryCount := 4;
    Rep26 := AsmG.EvaluateGrammarSubdivision;
    AssertSameValue(26.0, Rep26.TargetSpanLengthM, 0.001);
    AssertSameValue(0.0, Rep26.MaxSeamGapErrorMm, 0.001);
    AssertTrue(Rep26.TotalAssembledMeshCount >= 28);

    AsmG.Archetype := pgaRomanAqueductViaduct;
    AsmG.TargetSpanLengthM := 38.0;
    Rep38 := AsmG.EvaluateGrammarSubdivision;
    AssertSameValue(38.0, Rep38.TargetSpanLengthM, 0.001);
    AssertTrue(Rep38.PlacedHorizontalModules > Rep26.PlacedHorizontalModules - 2);
  finally
    FreeAndNil(AsmG);
  end;
end;

procedure TTestToolPcgSubdivisionGrammar.TestGrammarFacade3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  AsmG: TPcgSubdivisionGrammarAssembler;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  AsmG := TPcgSubdivisionGrammarAssembler.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := AsmG.SpawnGrammarArchitectureInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount > 200);

    Md := TPcgSubdivisionGrammarAssembler.BuildMarkdownReport(AsmG.LastReport, AsmG);
    AssertTrue(Pos('UPCGSubdivisionSubmodule', Md) > 0);
  finally
    FreeAndNil(AsmG);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolPcgSubdivisionGrammar.TestStudioHub167And90thMcpSubdividePcgGrammarFacadeTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('pcg_surface_grammar_subdivision', Entry));
  AssertEquals(447, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_subdivide_pcg_grammar_facade","arguments":{"archetype":"viaduct","spanLengthM":34.0,"floors":5}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertSameValue(34.0, PayloadObj.Floats['targetSpanLengthM'], 0.01);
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
  RegisterTest(TTestToolPcgSubdivisionGrammar);

end.

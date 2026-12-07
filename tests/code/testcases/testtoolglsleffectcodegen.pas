{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Automated tests for Phase 405 Live GLSL TEffectNode Composable Shader Codegen
  for Material Graph, Material Instances, Substrate & MPC
  (ToolGlslEffectCodegen, 125-Studio Hub, and 48th MCP tool
  cge_compile_glsl_effect). }
unit TestToolGlslEffectCodegen;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, CastleTester;

type
  TTestToolGlslEffectCodegen = class(TCastleTestCase)
  published
    procedure TestMaterialInstanceStaticSwitchPermutationVsZeroRecompileMpcUniforms;
    procedure TestSubstrateMultiSlabAndMaterialGraphLiveEffectNodeAttachment;
    procedure TestUnified125StudioHubAnd48thMcpCompileGlslEffectTool;
  end;

implementation

uses
  FpJson, JsonParser,
  CastleVectors, CastleTransform, CastleScene, CastleViewport, X3DNodes, X3DFields,
  CastleMaterialInstance, CastleSubstrateMaterial, CastleMaterialGraph,
  ToolGlslEffectCodegen, ToolStudioHub, ToolMcpServer;

procedure TTestToolGlslEffectCodegen.TestMaterialInstanceStaticSwitchPermutationVsZeroRecompileMpcUniforms;
var
  OwnerComp: TComponent;
  Scene: TCastleScene;
  Mpc: TCastleMaterialParameterCollection;
  ParentMi, ChildMi: TCastleMaterialInstance;
  Handle: TCompiledGlslEffectHandle;
  Rep1, Rep2, Rep3: TGlslCodegenReport;
  InitialEffectPtr: TEffectNode;
  WetField: TX3DField;
begin
  OwnerComp := TComponent.Create(nil);
  Handle := TCompiledGlslEffectHandle.Create;
  try
    Scene := TGlslEffectCodegenCompiler.BuildProceduralGlslShaderBallScene(
      OwnerComp, 'SM_TestShaderBall');
    Mpc := TCastleMaterialParameterCollection.Create(OwnerComp);
    Mpc.ApplyPreset(mpcpClearNoonDry);

    ParentMi := TCastleMaterialInstance.Create(OwnerComp);
    ParentMi.ApplyPreset(mipSciFiTitaniumTrim);

    ChildMi := TCastleMaterialInstance.Create(OwnerComp);
    ChildMi.ParentInstance := ParentMi;
    ChildMi.ParameterCollection := Mpc;
    ChildMi.SetStaticSwitchParameterValue('bUseWeatheringMPC', True);

    { 1. Initial compile creates GLSL TEffectNode (CompileCount = 1, FastUpdate = 0) }
    TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
      Handle, ChildMi, Mpc, 0.0);
    Rep1 := TGlslEffectCodegenCompiler.AttachHandleToScene(Handle, Scene);
    AssertEquals(1, Rep1.PermutationCompileCount);
    AssertEquals(0, Rep1.UniformFastUpdateCount);
    AssertEquals(1, Rep1.AttachedAppearanceCount);
    AssertTrue(Rep1.HasMainTexturePlug);
    AssertTrue(Rep1.HasMetallicRoughnessPlug);
    AssertTrue(Rep1.HasLightingApplyPlug);
    InitialEffectPtr := Handle.EffectNode;
    AssertTrue(InitialEffectPtr <> nil);

    { 2. Changing Scalar overrides & MPC GlobalWetness updates AddCustomField WITHOUT recompiling! }
    Mpc.GlobalWetness := 0.88;
    ChildMi.SetScalarParameterValue('ClearCoat', 0.92);
    TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
      Handle, ChildMi, Mpc, 0.5);
    Rep2 := TGlslEffectCodegenCompiler.AttachHandleToScene(Handle, Scene);
    AssertEquals(1, Rep2.PermutationCompileCount);
    AssertEquals(1, Rep2.UniformFastUpdateCount);
    AssertTrue('Same TEffectNode instance preserved on fast uniform update',
      Handle.EffectNode = InitialEffectPtr);
    WetField := Handle.EffectNode.Field('u_mpc_wetness', False);
    AssertTrue(WetField is TSFFloat);
    AssertSameValue(0.88, TSFFloat(WetField).Value, 0.01);

    { 3. Flipping a StaticSwitch (bTwoSidedFoliage) triggers a new shader-map permutation (CompileCount = 2)! }
    ChildMi.SetStaticSwitchParameterValue('bTwoSidedFoliage', True);
    TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
      Handle, ChildMi, Mpc, 1.0);
    Rep3 := TGlslEffectCodegenCompiler.AttachHandleToScene(Handle, Scene);
    AssertEquals(2, Rep3.PermutationCompileCount);
    AssertTrue(Rep3.PermutationMaskHex <> Rep1.PermutationMaskHex);
    AssertTrue(Pos('PLUG_vertex_object_space_change', Handle.VertexShaderGlsl) > 0);

    Scene.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGlslEffectCodegen.TestSubstrateMultiSlabAndMaterialGraphLiveEffectNodeAttachment;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Scene: TCastleScene;
  Handle: TCompiledGlslEffectHandle;
  RepSub, RepGraph: TGlslCodegenReport;
  JsonStr, MdStr: String;
begin
  OwnerComp := TComponent.Create(nil);
  Handle := TCompiledGlslEffectHandle.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    { 1. Substrate Beer-Lambert & Thin-Film Scarab GLSL compilation }
    Scene := TGlslEffectCodegenCompiler.SpawnGlslShaderShowcaseInDesign(
      VP, OwnerComp, Handle, gcskSubstrateMultiSlab, RepSub);
    AssertTrue(Scene <> nil);
    AssertEquals('SUBSTRATE_SLAB_V1', RepSub.PermutationMaskHex);
    AssertTrue(Pos('beerLambert', Handle.FragmentShaderGlsl) > 0);
    AssertTrue(Pos('u_sub_thin_film_nm', Handle.FragmentShaderGlsl) > 0);
    AssertEquals(1, RepSub.AttachedAppearanceCount);

    { 2. MaterialGraph Molten Lava DAG + MPC compilation }
    TGlslEffectCodegenCompiler.SpawnGlslShaderShowcaseInDesign(
      VP, OwnerComp, Handle, gcskMaterialGraphAndMpc, RepGraph);
    AssertTrue(Pos('MATGRAPH_DAG_', RepGraph.PermutationMaskHex) = 1);
    AssertTrue(RepGraph.HasMainTexturePlug);
    AssertTrue(RepGraph.HasMetallicRoughnessPlug);

    JsonStr := TGlslEffectCodegenCompiler.ExportCodegenJson(RepGraph);
    AssertTrue(Pos('SM_GlslEffectShaderBall', JsonStr) > 0);
    MdStr := TGlslEffectCodegenCompiler.BuildMarkdownReport(RepGraph, Handle);
    AssertTrue(Pos('PLUG_main_texture_apply', MdStr) > 0);

    Scene.SetEffects([]);
  finally
    FreeAndNil(Handle);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolGlslEffectCodegen.TestUnified125StudioHubAnd48thMcpCompileGlslEffectTool;
var
  Entry: TStudioCatalogEntry;
  DesignOwner: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  JsonData: TJSONData;
  ToolsArr: TJSONArray;
begin
  AssertEquals(193, TStudioHubManager.StudioCount);
  AssertTrue(TStudioHubManager.FindStudioById('glsl_effect_codegen', Entry));
  AssertEquals(405, Entry.PhaseNumber);

  DesignOwner := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(DesignOwner);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := DesignOwner;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    JsonData := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(JsonData).Objects['result'].Arrays['tools'];
      AssertEquals(116, ToolsArr.Count);
    finally
      FreeAndNil(JsonData);
    end;
    AssertTrue(Pos('cge_compile_glsl_effect', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_compile_glsl_effect","arguments":{"source":"substrate"}}}');
    AssertTrue(Pos('SUBSTRATE_SLAB_V1', CallResp) > 0);
    AssertTrue(Pos('SM_GlslEffectShaderBall', CallResp) > 0);
  finally
    FreeAndNil(Server);
    FreeAndNil(DesignOwner);
  end;
end;

initialization
  RegisterTest(TTestToolGlslEffectCodegen);
end.

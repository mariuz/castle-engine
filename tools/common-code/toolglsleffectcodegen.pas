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

{ Live GLSL @link(TEffectNode) / @link(TEffectPartNode) Composable Shader
  Codegen & Zero-Recompile Uniform Bridge compiling @link(TCastleMaterialInstance)
  (@code(FStaticParameterSet) Static Switch permutations + Parent/Child
  overrides), @link(TCastleMaterialParameterCollection) (@code(MPC) global
  weather/look-dev uniforms), @link(TCastleSubstrateMaterial) (Beer-Lambert
  clear-coat, Airy thin-film iridescence & velvet fuzz slabs), and
  @link(TCastleMaterialGraph) DAGs directly onto @link(TAppearanceNode) /
  @link(TCastleScene) in the 3D viewport
  (Phase 405 — UE 5.5 FHLSLMaterialTranslator & FMaterialShaderMap Parity). }
unit ToolGlslEffectCodegen;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils, fpjson, jsonparser,
  CastleUtils, CastleStringUtils, CastleVectors, CastleColors, CastleRenderOptions,
  CastleTransform, CastleScene, CastleViewport,
  X3DNodes, X3DFields,
  CastleMaterialInstance, CastleSubstrateMaterial, CastleMaterialGraph;

type
  { Source material subsystem driving a compiled @link(TEffectNode). }
  TGlslCodegenSourceKind = (
    gcskMaterialInstanceAndMpc,
    gcskSubstrateMultiSlab,
    gcskMaterialGraphAndMpc
  );

  { Live compiled X3D @link(TEffectNode) bundle + cached custom uniform fields
    enabling zero-recompile scalar/vector & MPC updates on @link(TCastleScene). }
  TCompiledGlslEffectHandle = class
  private
    FSourceKind: TGlslCodegenSourceKind;
    FPermutationMaskHex: String;
    FPermutationCompileCount: Integer;
    FUniformFastUpdateCount: Integer;
    FVertexShaderGlsl: String;
    FFragmentShaderGlsl: String;
    FEffectNode: TEffectNode;

    { Cached X3D dynamic uniform fields (updated via Send without GLSL recompile!) }
    FFdBaseColor: TSFVec4f;
    FFdMetallic: TSFFloat;
    FFdRoughness: TSFFloat;
    FFdClearCoat: TSFFloat;
    FFdUvTiling: TSFFloat;
    FFdEmissive: TSFVec3f;
    FFdMpcWetness: TSFFloat;
    FFdMpcSnow: TSFFloat;
    FFdMpcWind: TSFFloat;
    FFdMpcPulsePhase: TSFFloat;
    FFdTime: TSFFloat;

    { Cached Substrate dynamic uniform fields }
    FFdSubBaseAlbedo: TSFVec3f;
    FFdSubTopCoatIor: TSFFloat;
    FFdSubThicknessUm: TSFFloat;
    FFdSubCoatTint: TSFVec3f;
    FFdSubThinFilmNm: TSFFloat;
    FFdSubFuzzCov: TSFFloat;
    FFdSubFuzzCol: TSFVec3f;
  public
    constructor Create;
    destructor Destroy; override;
    procedure ReleaseEffectNode;

    property SourceKind: TGlslCodegenSourceKind read FSourceKind;
    property PermutationMaskHex: String read FPermutationMaskHex;
    property PermutationCompileCount: Integer read FPermutationCompileCount;
    property UniformFastUpdateCount: Integer read FUniformFastUpdateCount;
    property VertexShaderGlsl: String read FVertexShaderGlsl;
    property FragmentShaderGlsl: String read FFragmentShaderGlsl;
    property EffectNode: TEffectNode read FEffectNode;
  end;

  { Summary diagnostics returned by @link(TGlslEffectCodegenCompiler). }
  TGlslCodegenReport = record
    TargetSceneName: String;
    SourceKind: TGlslCodegenSourceKind;
    PermutationMaskHex: String;
    PermutationCompileCount: Integer;
    UniformFastUpdateCount: Integer;
    CustomUniformCount: Integer;
    VertexGlslLineCount: Integer;
    FragmentGlslLineCount: Integer;
    HasMainTexturePlug: Boolean;
    HasMetallicRoughnessPlug: Boolean;
    HasLightingApplyPlug: Boolean;
    HasVertexObjectPlug: Boolean;
    AttachedAppearanceCount: Integer;
  end;

  { UE 5.5 FHLSLMaterialTranslator-inspired CGE @link(TEffectNode) GLSL compiler. }
  TGlslEffectCodegenCompiler = class
  public
    class function SourceKindTitle(const AKind: TGlslCodegenSourceKind): String; static;

    { Build a high-tessellation UV shader-ball @link(TCastleScene) (`32x16`
      latitude/longitude sphere with `TPhysicalMaterialNode`) for live GPU GLSL
      look-dev inspection. }
    class function BuildProceduralGlslShaderBallScene(const AOwner: TComponent;
      const ASceneName: String = 'SM_GlslEffectShaderBall'): TCastleScene; static;

    { Compile or fast-update a @link(TCastleMaterialInstance) + @link(TCastleMaterialParameterCollection)
      into @code(AHandle). Recompiles GLSL ONLY when @code(StaticSwitchMaskHex)
      changes; scalar/vector/MPC tweaks update uniforms with 0 recompiles! }
    class procedure CompileOrUpdateMaterialInstanceEffect(
      const AHandle: TCompiledGlslEffectHandle;
      const AInstance: TCastleMaterialInstance;
      const AMpc: TCastleMaterialParameterCollection;
      const ATimeSec: Single = 0.0); static;

    { Compile or fast-update a @link(TCastleSubstrateMaterial) multi-slab stack
      (Beer-Lambert clear-coat, thin-film iridescence, velvet fuzz) into GLSL. }
    class procedure CompileOrUpdateSubstrateEffect(
      const AHandle: TCompiledGlslEffectHandle;
      const ASubstrate: TCastleSubstrateMaterial;
      const AMpc: TCastleMaterialParameterCollection = nil); static;

    { Compile a @link(TCastleMaterialGraph) DAG + @link(TCastleMaterialParameterCollection)
      into a live @link(TEffectNode). }
    class procedure CompileMaterialGraphWithMpcEffect(
      const AHandle: TCompiledGlslEffectHandle;
      const AGraph: TCastleMaterialGraph;
      const AMpc: TCastleMaterialParameterCollection;
      const ATimeSec: Single = 0.0); static;

    { Attach @code(AHandle.EffectNode) onto every @link(TAppearanceNode) (and
      root @code(SetEffects)) of @code(AScene), returning summary diagnostics. }
    class function AttachHandleToScene(
      const AHandle: TCompiledGlslEffectHandle;
      const AScene: TCastleScene): TGlslCodegenReport; static;

    { One-click showcase: spawn `MPC_GlobalWeather`, `MI_ParentStone` ->
      `MI_ChildMossGold`, `Substrate_ScarabClearCoat`, and `SM_GlslEffectShaderBall`
      bound with live compiled GLSL `TEffectNode` shaders in @code(ADesignRoot). }
    class function SpawnGlslShaderShowcaseInDesign(
      const ADesignRoot, ADesignOwner: TComponent;
      const AHandle: TCompiledGlslEffectHandle;
      const ASourceKind: TGlslCodegenSourceKind;
      out OutReport: TGlslCodegenReport): TCastleScene; static;

    class function BuildMarkdownReport(const AReport: TGlslCodegenReport;
      const AHandle: TCompiledGlslEffectHandle): String; static;
    class function ExportCodegenJson(const AReport: TGlslCodegenReport): String; static;
  end;

implementation

function CountLinesInText(const S: String): Integer;
var
  I: Integer;
begin
  if S = '' then
    Exit(0);
  Result := 1;
  for I := 1 to Length(S) do
    if S[I] = #10 then
      Inc(Result);
end;

{ TCompiledGlslEffectHandle -------------------------------------------------- }

constructor TCompiledGlslEffectHandle.Create;
begin
  inherited Create;
  FSourceKind := gcskMaterialInstanceAndMpc;
  FPermutationMaskHex := '';
  FPermutationCompileCount := 0;
  FUniformFastUpdateCount := 0;
  FEffectNode := nil;
end;

destructor TCompiledGlslEffectHandle.Destroy;
begin
  ReleaseEffectNode;
  inherited Destroy;
end;

procedure TCompiledGlslEffectHandle.ReleaseEffectNode;
begin
  FFdBaseColor := nil;
  FFdMetallic := nil;
  FFdRoughness := nil;
  FFdClearCoat := nil;
  FFdUvTiling := nil;
  FFdEmissive := nil;
  FFdMpcWetness := nil;
  FFdMpcSnow := nil;
  FFdMpcWind := nil;
  FFdMpcPulsePhase := nil;
  FFdTime := nil;
  FFdSubBaseAlbedo := nil;
  FFdSubTopCoatIor := nil;
  FFdSubThicknessUm := nil;
  FFdSubCoatTint := nil;
  FFdSubThinFilmNm := nil;
  FFdSubFuzzCov := nil;
  FFdSubFuzzCol := nil;
  if FEffectNode <> nil then
    NodeRelease(FEffectNode);
end;

{ TGlslEffectCodegenCompiler ------------------------------------------------- }

class function TGlslEffectCodegenCompiler.SourceKindTitle(
  const AKind: TGlslCodegenSourceKind): String;
begin
  case AKind of
    gcskMaterialInstanceAndMpc: Result := 'UMaterialInstance + MPC Permutations';
    gcskSubstrateMultiSlab:     Result := 'USubstrateMaterial Beer-Lambert & Thin-Film';
    gcskMaterialGraphAndMpc:    Result := 'UMaterialGraph DAG + MPC Uniforms';
  end;
end;

class function TGlslEffectCodegenCompiler.BuildProceduralGlslShaderBallScene(
  const AOwner: TComponent; const ASceneName: String): TCastleScene;
const
  Slices = 28;
  Stacks = 16;
  Radius = 0.85;
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  NormNode: TNormalNode;
  Pts, Norms: array of TVector3;
  IdxArr: array of Int32;
  St, Sl, VIdx, IOfs, RowA, RowB: Integer;
  Phi, Theta, SinP, CosP, SinT, CosT: Single;
  N: TVector3;
begin
  Result := TCastleScene.Create(AOwner);
  if ASceneName <> '' then
    Result.Name := ASceneName;

  SetLength(Pts, (Stacks + 1) * (Slices + 1));
  SetLength(Norms, (Stacks + 1) * (Slices + 1));
  SetLength(IdxArr, Stacks * Slices * 6);

  VIdx := 0;
  for St := 0 to Stacks do
  begin
    Phi := Pi * (St / Stacks);
    SinP := Sin(Phi);
    CosP := Cos(Phi);
    for Sl := 0 to Slices do
    begin
      Theta := 2.0 * Pi * (Sl / Slices);
      SinT := Sin(Theta);
      CosT := Cos(Theta);
      N := Vector3(SinP * CosT, CosP, SinP * SinT);
      Norms[VIdx] := N;
      Pts[VIdx] := Vector3(N.X * Radius, 0.95 + N.Y * Radius, N.Z * Radius);
      Inc(VIdx);
    end;
  end;

  IOfs := 0;
  for St := 0 to Stacks - 1 do
  begin
    RowA := St * (Slices + 1);
    RowB := (St + 1) * (Slices + 1);
    for Sl := 0 to Slices - 1 do
    begin
      IdxArr[IOfs + 0] := RowA + Sl;
      IdxArr[IOfs + 1] := RowB + Sl;
      IdxArr[IOfs + 2] := RowB + Sl + 1;
      IdxArr[IOfs + 3] := RowA + Sl;
      IdxArr[IOfs + 4] := RowB + Sl + 1;
      IdxArr[IOfs + 5] := RowA + Sl + 1;
      Inc(IOfs, 6);
    end;
  end;

  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create('Shape_GlslLookDevSphere');
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(0.80, 0.80, 0.82);
  Mat.Metallic := 0.25;
  Mat.Roughness := 0.32;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  Coord.SetPoint(Pts);
  NormNode := TNormalNode.Create;
  NormNode.SetVector(Norms);
  Its.Coord := Coord;
  Its.Normal := NormNode;
  Its.SetIndex(IdxArr);
  Shape.Geometry := Its;
  Root.AddChildren(Shape);

  Result.Load(Root, True);
end;

class procedure TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
  const AHandle: TCompiledGlslEffectHandle;
  const AInstance: TCastleMaterialInstance;
  const AMpc: TCastleMaterialParameterCollection;
  const ATimeSec: Single);
var
  Surf: TResolvedPbrSurface;
  WetVal, SnowVal, WindVal, PulseVal: Single;
  VB, FB: TStringBuilder;
  VertPart, FragPart: TEffectPartNode;
  NeedRecompile: Boolean;
begin
  if (AHandle = nil) or (AInstance = nil) then
    Exit;

  Surf := AInstance.EvaluateEffectiveSurface(AMpc);
  if AMpc <> nil then
  begin
    WetVal := AMpc.GlobalWetness;
    SnowVal := AMpc.SnowCoverage;
    WindVal := AMpc.WindStrength;
    PulseVal := AMpc.EmissivePulsePhase;
  end else
  begin
    WetVal := 0.0;
    SnowVal := 0.0;
    WindVal := 0.0;
    PulseVal := 0.0;
  end;

  NeedRecompile :=
    (AHandle.FEffectNode = nil) or
    (AHandle.FSourceKind <> gcskMaterialInstanceAndMpc) or
    (AHandle.FPermutationMaskHex <> Surf.StaticSwitchMaskHex);

  if not NeedRecompile then
  begin
    { Zero-recompile fast uniform path (UMaterialInstanceDynamic parity!) }
    AHandle.FFdBaseColor.Send(Surf.FinalBaseColor);
    AHandle.FFdMetallic.Send(Surf.FinalMetallic);
    AHandle.FFdRoughness.Send(Surf.FinalRoughness);
    AHandle.FFdClearCoat.Send(Surf.FinalClearCoat);
    AHandle.FFdUvTiling.Send(Surf.FinalUVTiling);
    AHandle.FFdEmissive.Send(Surf.FinalEmissiveRGB);
    AHandle.FFdMpcWetness.Send(WetVal);
    AHandle.FFdMpcSnow.Send(SnowVal);
    AHandle.FFdMpcWind.Send(WindVal);
    AHandle.FFdMpcPulsePhase.Send(PulseVal);
    AHandle.FFdTime.Send(ATimeSec);
    Inc(AHandle.FUniformFastUpdateCount);
    Exit;
  end;

  { Static Switch permutation changed -> compile fresh GLSL TEffectNode }
  AHandle.ReleaseEffectNode;
  AHandle.FSourceKind := gcskMaterialInstanceAndMpc;
  AHandle.FPermutationMaskHex := Surf.StaticSwitchMaskHex;
  Inc(AHandle.FPermutationCompileCount);

  VB := TStringBuilder.Create;
  FB := TStringBuilder.Create;
  try
    VB.AppendLine('/* UE5 FMaterialShaderMap -> CGE TEffectNode Vertex Permutation ' + Surf.StaticSwitchMaskHex + ' */');
    VB.AppendLine('uniform float u_mpc_wind;');
    VB.AppendLine('uniform float u_cge_time;');
    VB.AppendLine('varying vec3 v_mi_obj_pos;');
    VB.AppendLine('varying vec3 v_mi_obj_normal;');
    if Surf.TwoSidedFoliage then
    begin
      VB.AppendLine('void PLUG_vertex_object_space_change(inout vec4 vertex_object, inout vec3 normal_object)');
      VB.AppendLine('{');
      VB.AppendLine('  float sway = sin(u_cge_time * 3.2 + vertex_object.y * 2.5) * u_mpc_wind * 0.06 * max(vertex_object.y, 0.0);');
      VB.AppendLine('  vertex_object.x += sway;');
      VB.AppendLine('  v_mi_obj_pos = vertex_object.xyz;');
      VB.AppendLine('  v_mi_obj_normal = normalize(normal_object);');
      VB.AppendLine('}');
    end else
    begin
      VB.AppendLine('void PLUG_vertex_object_space(const in vec4 vertex_object, const in vec3 normal_object)');
      VB.AppendLine('{');
      VB.AppendLine('  v_mi_obj_pos = vertex_object.xyz;');
      VB.AppendLine('  v_mi_obj_normal = normalize(normal_object);');
      VB.AppendLine('}');
    end;

    FB.AppendLine('/* UE5 FHLSLMaterialTranslator -> CGE TEffectNode Fragment Permutation ' + Surf.StaticSwitchMaskHex + ' */');
    FB.AppendLine('uniform vec4 u_mi_base_color;');
    FB.AppendLine('uniform float u_mi_metallic;');
    FB.AppendLine('uniform float u_mi_roughness;');
    FB.AppendLine('uniform float u_mi_clear_coat;');
    FB.AppendLine('uniform float u_mi_uv_tiling;');
    FB.AppendLine('uniform vec3 u_mi_emissive;');
    FB.AppendLine('uniform float u_mpc_wetness;');
    FB.AppendLine('uniform float u_mpc_snow;');
    FB.AppendLine('uniform float u_mpc_pulse_phase;');
    FB.AppendLine('uniform float u_cge_time;');
    FB.AppendLine('varying vec3 v_mi_obj_pos;');
    FB.AppendLine('varying vec3 v_mi_obj_normal;');
    FB.AppendLine;
    FB.AppendLine('void PLUG_main_texture_apply(inout vec4 fragment_color, const in vec3 normal)');
    FB.AppendLine('{');
    FB.AppendLine('  vec3 col = u_mi_base_color.rgb;');
    if Surf.UseTriplanar then
    begin
      FB.AppendLine('  vec3 p = v_mi_obj_pos * max(0.25, u_mi_uv_tiling) * 3.0;');
      FB.AppendLine('  float tri = 0.88 + 0.12 * sin(p.x * 3.14159) * cos(p.y * 3.14159) * cos(p.z * 3.14159);');
      FB.AppendLine('  col *= tri;');
    end;
    if Surf.UseWeatheringMpc then
    begin
      FB.AppendLine('  float upMask = clamp(v_mi_obj_normal.y * 0.65 + 0.35, 0.0, 1.0);');
      FB.AppendLine('  col *= mix(1.0, 0.64, clamp(u_mpc_wetness, 0.0, 1.0));');
      FB.AppendLine('  col = mix(col, vec3(0.93, 0.96, 1.0), clamp(u_mpc_snow * upMask, 0.0, 1.0));');
    end;
    FB.AppendLine('  fragment_color.rgb = clamp(col, vec3(0.0), vec3(1.0));');
    FB.AppendLine('}');
    FB.AppendLine;
    FB.AppendLine('void PLUG_material_metallic_roughness(inout float metallic_final, inout float roughness_final)');
    FB.AppendLine('{');
    FB.AppendLine('  metallic_final = clamp(u_mi_metallic, 0.0, 1.0);');
    FB.AppendLine('  float r = clamp(u_mi_roughness, 0.04, 1.0);');
    if Surf.UseWeatheringMpc then
      FB.AppendLine('  r = mix(r, 0.07, clamp(u_mpc_wetness * 0.80, 0.0, 1.0));');
    FB.AppendLine('  r = mix(r, 0.05, clamp(u_mi_clear_coat * 0.50, 0.0, 1.0));');
    FB.AppendLine('  roughness_final = clamp(r, 0.04, 1.0);');
    FB.AppendLine('}');
    FB.AppendLine;
    FB.AppendLine('void PLUG_lighting_apply(inout vec4 fragment_color, const in vec4 vertex_eye, const in vec3 normal_eye_fragment)');
    FB.AppendLine('{');
    FB.AppendLine('  vec3 V = normalize(-vertex_eye.xyz);');
    FB.AppendLine('  vec3 N = normalize(normal_eye_fragment);');
    FB.AppendLine('  float ndotv = clamp(abs(dot(N, V)), 0.0, 1.0);');
    FB.AppendLine('  float coatFresnel = 0.04 + 0.96 * pow(1.0 - ndotv, 5.0);');
    FB.AppendLine('  fragment_color.rgb += vec3(coatFresnel * clamp(u_mi_clear_coat, 0.0, 1.0) * 0.32);');
    if Surf.UseEmissivePulse then
    begin
      FB.AppendLine('  float pulse = 0.55 + 0.45 * sin(u_cge_time * 4.0 + u_mpc_pulse_phase * 6.28318);');
      FB.AppendLine('  fragment_color.rgb += max(u_mi_emissive, vec3(0.0)) * pulse;');
    end else
      FB.AppendLine('  fragment_color.rgb += max(u_mi_emissive, vec3(0.0));');
    FB.AppendLine('}');

    AHandle.FVertexShaderGlsl := VB.ToString;
    AHandle.FFragmentShaderGlsl := FB.ToString;
  finally
    FreeAndNil(VB);
    FreeAndNil(FB);
  end;

  AHandle.FEffectNode := TEffectNode.Create('Effect_MI_ShaderMap_' + Surf.StaticSwitchMaskHex);
  AHandle.FEffectNode.WaitForRelease;
  AHandle.FEffectNode.Language := slGLSL;
  AHandle.FEffectNode.Enabled := True;
  AHandle.FEffectNode.UniformMissing := umIgnore;

  AHandle.FFdBaseColor := TSFVec4f.Create(AHandle.FEffectNode, True, 'u_mi_base_color', Surf.FinalBaseColor);
  AHandle.FFdMetallic := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_metallic', Surf.FinalMetallic);
  AHandle.FFdRoughness := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_roughness', Surf.FinalRoughness);
  AHandle.FFdClearCoat := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_clear_coat', Surf.FinalClearCoat);
  AHandle.FFdUvTiling := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_uv_tiling', Surf.FinalUVTiling);
  AHandle.FFdEmissive := TSFVec3f.Create(AHandle.FEffectNode, True, 'u_mi_emissive', Surf.FinalEmissiveRGB);
  AHandle.FFdMpcWetness := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_wetness', WetVal);
  AHandle.FFdMpcSnow := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_snow', SnowVal);
  AHandle.FFdMpcWind := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_wind', WindVal);
  AHandle.FFdMpcPulsePhase := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_pulse_phase', PulseVal);
  AHandle.FFdTime := TSFFloat.Create(AHandle.FEffectNode, True, 'u_cge_time', ATimeSec);

  AHandle.FEffectNode.AddCustomField(AHandle.FFdBaseColor);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMetallic);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdRoughness);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdClearCoat);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdUvTiling);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdEmissive);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcWetness);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcSnow);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcWind);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcPulsePhase);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdTime);

  VertPart := TEffectPartNode.Create;
  VertPart.ShaderType := stVertex;
  VertPart.Contents := AHandle.FVertexShaderGlsl;

  FragPart := TEffectPartNode.Create;
  FragPart.ShaderType := stFragment;
  FragPart.Contents := AHandle.FFragmentShaderGlsl;

  AHandle.FEffectNode.SetParts([VertPart, FragPart]);
end;

class procedure TGlslEffectCodegenCompiler.CompileOrUpdateSubstrateEffect(
  const AHandle: TCompiledGlslEffectHandle;
  const ASubstrate: TCastleSubstrateMaterial;
  const AMpc: TCastleMaterialParameterCollection);
var
  WetVal: Single;
  VB, FB: TStringBuilder;
  VertPart, FragPart: TEffectPartNode;
begin
  if (AHandle = nil) or (ASubstrate = nil) then
    Exit;

  if AMpc <> nil then
    WetVal := AMpc.GlobalWetness
  else
    WetVal := 0.0;

  if (AHandle.FEffectNode <> nil) and
     (AHandle.FSourceKind = gcskSubstrateMultiSlab) and
     (AHandle.FPermutationMaskHex = 'SUBSTRATE_SLAB_V1') then
  begin
    AHandle.FFdSubBaseAlbedo.Send(ASubstrate.BaseAlbedoRgb);
    AHandle.FFdMetallic.Send(ASubstrate.BaseMetallic);
    AHandle.FFdRoughness.Send(ASubstrate.BaseRoughness);
    AHandle.FFdSubTopCoatIor.Send(ASubstrate.TopCoatIor);
    AHandle.FFdSubThicknessUm.Send(ASubstrate.TopCoatThicknessMicrons);
    AHandle.FFdSubCoatTint.Send(ASubstrate.TopCoatTintRgb);
    AHandle.FFdSubThinFilmNm.Send(ASubstrate.ThinFilmNanometers);
    AHandle.FFdSubFuzzCov.Send(ASubstrate.FuzzCoverage);
    AHandle.FFdSubFuzzCol.Send(ASubstrate.FuzzColorRgb);
    AHandle.FFdMpcWetness.Send(WetVal);
    Inc(AHandle.FUniformFastUpdateCount);
    Exit;
  end;

  AHandle.ReleaseEffectNode;
  AHandle.FSourceKind := gcskSubstrateMultiSlab;
  AHandle.FPermutationMaskHex := 'SUBSTRATE_SLAB_V1';
  Inc(AHandle.FPermutationCompileCount);

  VB := TStringBuilder.Create;
  FB := TStringBuilder.Create;
  try
    VB.AppendLine('/* UE5 USubstrateMaterial Multi-Slab Vertex Stage */');
    VB.AppendLine('void PLUG_vertex_object_space(const in vec4 vertex_object, const in vec3 normal_object)');
    VB.AppendLine('{');
    VB.AppendLine('}');

    FB.AppendLine('/* UE5 USubstrateMaterial Multi-Slab Beer-Lambert, Thin-Film & Fuzz GLSL */');
    FB.AppendLine('uniform vec3 u_sub_base_albedo;');
    FB.AppendLine('uniform float u_mi_metallic;');
    FB.AppendLine('uniform float u_mi_roughness;');
    FB.AppendLine('uniform float u_sub_coat_ior;');
    FB.AppendLine('uniform float u_sub_thickness_um;');
    FB.AppendLine('uniform vec3 u_sub_coat_tint;');
    FB.AppendLine('uniform float u_sub_thin_film_nm;');
    FB.AppendLine('uniform float u_sub_fuzz_cov;');
    FB.AppendLine('uniform vec3 u_sub_fuzz_col;');
    FB.AppendLine('uniform float u_mpc_wetness;');
    FB.AppendLine;
    FB.AppendLine('void PLUG_main_texture_apply(inout vec4 fragment_color, const in vec3 normal)');
    FB.AppendLine('{');
    FB.AppendLine('  vec3 optDepth = max(vec3(1.0) - clamp(u_sub_coat_tint, vec3(0.02), vec3(1.0)), vec3(0.0));');
    FB.AppendLine('  vec3 beerLambert = exp(-optDepth * (u_sub_thickness_um * 0.035));');
    FB.AppendLine('  fragment_color.rgb = clamp(u_sub_base_albedo * beerLambert, vec3(0.0), vec3(1.0));');
    FB.AppendLine('}');
    FB.AppendLine;
    FB.AppendLine('void PLUG_material_metallic_roughness(inout float metallic_final, inout float roughness_final)');
    FB.AppendLine('{');
    FB.AppendLine('  metallic_final = clamp(u_mi_metallic, 0.0, 1.0);');
    FB.AppendLine('  roughness_final = clamp(mix(u_mi_roughness, 0.06, clamp(u_mpc_wetness, 0.0, 1.0)), 0.04, 1.0);');
    FB.AppendLine('}');
    FB.AppendLine;
    FB.AppendLine('void PLUG_lighting_apply(inout vec4 fragment_color, const in vec4 vertex_eye, const in vec3 normal_eye_fragment)');
    FB.AppendLine('{');
    FB.AppendLine('  vec3 V = normalize(-vertex_eye.xyz);');
    FB.AppendLine('  vec3 N = normalize(normal_eye_fragment);');
    FB.AppendLine('  float ndotv = clamp(abs(dot(N, V)), 0.05, 1.0);');
    FB.AppendLine('  float f0 = pow((u_sub_coat_ior - 1.0) / max(u_sub_coat_ior + 1.0, 1.01), 2.0);');
    FB.AppendLine('  float coatF = f0 + (1.0 - f0) * pow(1.0 - ndotv, 5.0);');
    FB.AppendLine('  vec3 irid = vec3(0.0);');
    FB.AppendLine('  if (u_sub_thin_film_nm > 10.0) {');
    FB.AppendLine('    float phase = u_sub_thin_film_nm * ndotv * 0.024;');
    FB.AppendLine('    irid = (0.5 + 0.5 * cos(vec3(phase, phase + 2.094, phase + 4.188))) * coatF * 0.55;');
    FB.AppendLine('  }');
    FB.AppendLine('  vec3 fuzz = u_sub_fuzz_col * u_sub_fuzz_cov * pow(1.0 - ndotv, 2.2) * 0.45;');
    FB.AppendLine('  fragment_color.rgb = min(vec3(1.0), fragment_color.rgb * (1.0 - coatF * 0.35) + vec3(coatF * 0.28) + irid + fuzz);');
    FB.AppendLine('}');

    AHandle.FVertexShaderGlsl := VB.ToString;
    AHandle.FFragmentShaderGlsl := FB.ToString;
  finally
    FreeAndNil(VB);
    FreeAndNil(FB);
  end;

  AHandle.FEffectNode := TEffectNode.Create('Effect_Substrate_MultiSlab');
  AHandle.FEffectNode.WaitForRelease;
  AHandle.FEffectNode.Language := slGLSL;
  AHandle.FEffectNode.Enabled := True;
  AHandle.FEffectNode.UniformMissing := umIgnore;

  AHandle.FFdSubBaseAlbedo := TSFVec3f.Create(AHandle.FEffectNode, True, 'u_sub_base_albedo', ASubstrate.BaseAlbedoRgb);
  AHandle.FFdMetallic := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_metallic', ASubstrate.BaseMetallic);
  AHandle.FFdRoughness := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mi_roughness', ASubstrate.BaseRoughness);
  AHandle.FFdSubTopCoatIor := TSFFloat.Create(AHandle.FEffectNode, True, 'u_sub_coat_ior', ASubstrate.TopCoatIor);
  AHandle.FFdSubThicknessUm := TSFFloat.Create(AHandle.FEffectNode, True, 'u_sub_thickness_um', ASubstrate.TopCoatThicknessMicrons);
  AHandle.FFdSubCoatTint := TSFVec3f.Create(AHandle.FEffectNode, True, 'u_sub_coat_tint', ASubstrate.TopCoatTintRgb);
  AHandle.FFdSubThinFilmNm := TSFFloat.Create(AHandle.FEffectNode, True, 'u_sub_thin_film_nm', ASubstrate.ThinFilmNanometers);
  AHandle.FFdSubFuzzCov := TSFFloat.Create(AHandle.FEffectNode, True, 'u_sub_fuzz_cov', ASubstrate.FuzzCoverage);
  AHandle.FFdSubFuzzCol := TSFVec3f.Create(AHandle.FEffectNode, True, 'u_sub_fuzz_col', ASubstrate.FuzzColorRgb);
  AHandle.FFdMpcWetness := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_wetness', WetVal);

  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubBaseAlbedo);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMetallic);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdRoughness);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubTopCoatIor);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubThicknessUm);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubCoatTint);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubThinFilmNm);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubFuzzCov);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdSubFuzzCol);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcWetness);

  VertPart := TEffectPartNode.Create;
  VertPart.ShaderType := stVertex;
  VertPart.Contents := AHandle.FVertexShaderGlsl;

  FragPart := TEffectPartNode.Create;
  FragPart.ShaderType := stFragment;
  FragPart.Contents := AHandle.FFragmentShaderGlsl;

  AHandle.FEffectNode.SetParts([VertPart, FragPart]);
end;

class procedure TGlslEffectCodegenCompiler.CompileMaterialGraphWithMpcEffect(
  const AHandle: TCompiledGlslEffectHandle;
  const AGraph: TCastleMaterialGraph;
  const AMpc: TCastleMaterialParameterCollection;
  const ATimeSec: Single);
var
  VertPart, FragPart: TEffectPartNode;
  WetVal: Single;
begin
  if (AHandle = nil) or (AGraph = nil) then
    Exit;

  if AMpc <> nil then
    WetVal := AMpc.GlobalWetness
  else
    WetVal := 0.0;

  AHandle.ReleaseEffectNode;
  AHandle.FSourceKind := gcskMaterialGraphAndMpc;
  AHandle.FPermutationMaskHex := 'MATGRAPH_DAG_' + IntToStr(AGraph.NodeCount);
  Inc(AHandle.FPermutationCompileCount);

  AHandle.FVertexShaderGlsl := AGraph.BuildVertexShaderSource;
  AHandle.FFragmentShaderGlsl := AGraph.BuildFragmentShaderSource;

  AHandle.FEffectNode := TEffectNode.Create('Effect_MaterialGraph_DAG');
  AHandle.FEffectNode.WaitForRelease;
  AHandle.FEffectNode.Language := slGLSL;
  AHandle.FEffectNode.Enabled := True;
  AHandle.FEffectNode.UniformMissing := umIgnore;

  AHandle.FFdTime := TSFFloat.Create(AHandle.FEffectNode, True, 'cge_mat_time', ATimeSec);
  AHandle.FFdMpcWetness := TSFFloat.Create(AHandle.FEffectNode, True, 'u_mpc_wetness', WetVal);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdTime);
  AHandle.FEffectNode.AddCustomField(AHandle.FFdMpcWetness);

  VertPart := TEffectPartNode.Create;
  VertPart.ShaderType := stVertex;
  VertPart.Contents := AHandle.FVertexShaderGlsl;

  FragPart := TEffectPartNode.Create;
  FragPart.ShaderType := stFragment;
  FragPart.Contents := AHandle.FFragmentShaderGlsl;

  AHandle.FEffectNode.SetParts([VertPart, FragPart]);
end;

procedure CollectShapesInX3D(const ANode: TX3DNode; const AList: TList);
var
  I: Integer;
  Grp: TAbstractGroupingNode;
begin
  if ANode = nil then
    Exit;
  if ANode is TShapeNode then
    AList.Add(ANode)
  else if ANode is TAbstractGroupingNode then
  begin
    Grp := TAbstractGroupingNode(ANode);
    for I := 0 to Grp.FdChildren.Count - 1 do
      CollectShapesInX3D(Grp.FdChildren[I], AList);
  end;
end;

class function TGlslEffectCodegenCompiler.AttachHandleToScene(
  const AHandle: TCompiledGlslEffectHandle;
  const AScene: TCastleScene): TGlslCodegenReport;
var
  Shapes: TList;
  I: Integer;
  Sh: TShapeNode;
begin
  Result := Default(TGlslCodegenReport);
  if AScene <> nil then
    Result.TargetSceneName := AScene.Name;
  if AHandle = nil then
    Exit;

  Result.SourceKind := AHandle.SourceKind;
  Result.PermutationMaskHex := AHandle.PermutationMaskHex;
  Result.PermutationCompileCount := AHandle.PermutationCompileCount;
  Result.UniformFastUpdateCount := AHandle.UniformFastUpdateCount;
  Result.VertexGlslLineCount := CountLinesInText(AHandle.VertexShaderGlsl);
  Result.FragmentGlslLineCount := CountLinesInText(AHandle.FragmentShaderGlsl);
  Result.HasMainTexturePlug := Pos('PLUG_main_texture_apply', AHandle.FragmentShaderGlsl) > 0;
  Result.HasMetallicRoughnessPlug := Pos('PLUG_material_metallic_roughness', AHandle.FragmentShaderGlsl) > 0;
  Result.HasLightingApplyPlug := Pos('PLUG_lighting_apply', AHandle.FragmentShaderGlsl) > 0;
  Result.HasVertexObjectPlug := Pos('PLUG_vertex_object_space', AHandle.VertexShaderGlsl) > 0;

  if AHandle.EffectNode <> nil then
    Result.CustomUniformCount := AHandle.EffectNode.FieldsCount - 4; { Exclude built-in language/enabled/parts/uniformMissing }
  if Result.CustomUniformCount < 0 then
    Result.CustomUniformCount := 0;

  if (AScene = nil) or (AScene.RootNode = nil) or (AHandle.EffectNode = nil) then
    Exit;

  Shapes := TList.Create;
  try
    CollectShapesInX3D(AScene.RootNode, Shapes);
    for I := 0 to Shapes.Count - 1 do
    begin
      Sh := TShapeNode(Shapes[I]);
      if Sh.Appearance = nil then
        Sh.Appearance := TAppearanceNode.Create;
      if Sh.Appearance.Material = nil then
        Sh.Appearance.Material := TPhysicalMaterialNode.Create;
      Sh.Appearance.SetEffects([AHandle.EffectNode]);
      Inc(Result.AttachedAppearanceCount);
    end;
  finally
    FreeAndNil(Shapes);
  end;
end;

class function TGlslEffectCodegenCompiler.SpawnGlslShaderShowcaseInDesign(
  const ADesignRoot, ADesignOwner: TComponent;
  const AHandle: TCompiledGlslEffectHandle;
  const ASourceKind: TGlslCodegenSourceKind;
  out OutReport: TGlslCodegenReport): TCastleScene;
var
  I: Integer;
  Mpc: TCastleMaterialParameterCollection;
  ParentMi, ChildMi: TCastleMaterialInstance;
  SubMat: TCastleSubstrateMaterial;
  MatGraph: TCastleMaterialGraph;
begin
  Result := nil;
  Mpc := nil;
  ChildMi := nil;
  SubMat := nil;
  MatGraph := nil;

  if ADesignOwner <> nil then
    for I := 0 to ADesignOwner.ComponentCount - 1 do
    begin
      if (ADesignOwner.Components[I] is TCastleScene) and
         (ADesignOwner.Components[I].Name = 'SM_GlslEffectShaderBall') then
        Result := TCastleScene(ADesignOwner.Components[I]);
      if ADesignOwner.Components[I] is TCastleMaterialParameterCollection then
        Mpc := TCastleMaterialParameterCollection(ADesignOwner.Components[I]);
      if ADesignOwner.Components[I] is TCastleSubstrateMaterial then
        SubMat := TCastleSubstrateMaterial(ADesignOwner.Components[I]);
      if ADesignOwner.Components[I] is TCastleMaterialGraph then
        MatGraph := TCastleMaterialGraph(ADesignOwner.Components[I]);
    end;

  if Result = nil then
  begin
    Result := BuildProceduralGlslShaderBallScene(ADesignOwner, 'SM_GlslEffectShaderBall');
    if (ADesignRoot is TCastleViewport) and (TCastleViewport(ADesignRoot).Items <> nil) then
      TCastleViewport(ADesignRoot).Items.Add(Result)
    else if ADesignRoot is TCastleTransform then
      TCastleTransform(ADesignRoot).Add(Result);
  end;

  if Mpc = nil then
  begin
    Mpc := TCastleMaterialParameterCollection.Create(ADesignOwner);
    Mpc.Name := 'MPC_GlslLiveWeather';
    Mpc.ApplyPreset(mpcpCyberpunkNeonNight);
  end;

  ChildMi := Result.FindBehavior(TCastleMaterialInstance) as TCastleMaterialInstance;
  if ChildMi = nil then
  begin
    ParentMi := TCastleMaterialInstance.Create(ADesignOwner);
    ParentMi.Name := 'MI_GlslParentMaster';
    ParentMi.ApplyPreset(mipSciFiTitaniumTrim);

    ChildMi := TCastleMaterialInstance.Create(ADesignOwner);
    ChildMi.Name := 'MI_GlslChildLookDev';
    ChildMi.ApplyPreset(mipMossyDungeonChild);
    ChildMi.ParentInstance := ParentMi;
    ChildMi.ParameterCollection := Mpc;
    ChildMi.SetScalarParameterValue('ClearCoat', 0.85);
    ChildMi.SetVectorParameterValue('EmissiveColor', Vector4(0.10, 0.55, 0.95, 1.0));
    ChildMi.SetStaticSwitchParameterValue('bUseEmissivePulse', True);
    Result.AddBehavior(ChildMi);
  end;

  case ASourceKind of
    gcskMaterialInstanceAndMpc:
      CompileOrUpdateMaterialInstanceEffect(AHandle, ChildMi, Mpc, 0.35);

    gcskSubstrateMultiSlab:
      begin
        if SubMat = nil then
        begin
          SubMat := TCastleSubstrateMaterial.Create(ADesignOwner);
          SubMat.Name := 'Substrate_GlslIridescentScarab';
          SubMat.ShowPreviewSphere := False;
          SubMat.Preset := subpIridescentScarabCarapace;
        end;
        CompileOrUpdateSubstrateEffect(AHandle, SubMat, Mpc);
      end;

    gcskMaterialGraphAndMpc:
      begin
        if MatGraph = nil then
        begin
          MatGraph := TCastleMaterialGraph.Create(ADesignOwner);
          MatGraph.Name := 'MatGraph_GlslMoltenLava';
          MatGraph.LoadPreset(mgpMoltenLavaCracks);
        end;
        CompileMaterialGraphWithMpcEffect(AHandle, MatGraph, Mpc, 0.65);
      end;
  end;

  OutReport := AttachHandleToScene(AHandle, Result);
end;

class function TGlslEffectCodegenCompiler.BuildMarkdownReport(
  const AReport: TGlslCodegenReport;
  const AHandle: TCompiledGlslEffectHandle): String;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# Live GLSL `TEffectNode` Shader Codegen Report (`FHLSLMaterialTranslator` Parity)');
    SB.AppendLine;
    SB.AppendLine(Format('- **Target Scene**: `%s` (`%d` `TAppearanceNode`s Bound)',
      [AReport.TargetSceneName, AReport.AttachedAppearanceCount]));
    SB.AppendLine(Format('- **Translator Source**: `%s`', [SourceKindTitle(AReport.SourceKind)]));
    SB.AppendLine(Format('- **Shader-Map Key (`FStaticParameterSet`)**: `%s`', [AReport.PermutationMaskHex]));
    SB.AppendLine(Format('- **Permutation Compiles vs. Zero-Recompile Uniform Updates**: `%d` compiles / `%d` fast uniform updates',
      [AReport.PermutationCompileCount, AReport.UniformFastUpdateCount]));
    SB.AppendLine(Format('- **Generated GLSL Size**: `%d` Vertex lines + `%d` Fragment lines',
      [AReport.VertexGlslLineCount, AReport.FragmentGlslLineCount]));
    SB.AppendLine(Format('- **Active CGE `PLUG_*` Stages**: `VertexObj=%s`, `MainTex=%s`, `MetRough=%s`, `LightApply=%s`',
      [BoolToStr(AReport.HasVertexObjectPlug, True),
       BoolToStr(AReport.HasMainTexturePlug, True),
       BoolToStr(AReport.HasMetallicRoughnessPlug, True),
       BoolToStr(AReport.HasLightingApplyPlug, True)]));
    if AHandle <> nil then
    begin
      SB.AppendLine;
      SB.AppendLine('## Generated Fragment Shader (`TEffectPartNode` `stFragment`)');
      SB.AppendLine('```glsl');
      SB.Append(AHandle.FragmentShaderGlsl);
      SB.AppendLine('```');
    end;
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

class function TGlslEffectCodegenCompiler.ExportCodegenJson(
  const AReport: TGlslCodegenReport): String;
var
  RootObj: TJSONObject;
begin
  RootObj := TJSONObject.Create;
  try
    RootObj.Add('targetSceneName', AReport.TargetSceneName);
    RootObj.Add('sourceKind', SourceKindTitle(AReport.SourceKind));
    RootObj.Add('permutationMaskHex', AReport.PermutationMaskHex);
    RootObj.Add('permutationCompileCount', AReport.PermutationCompileCount);
    RootObj.Add('uniformFastUpdateCount', AReport.UniformFastUpdateCount);
    RootObj.Add('vertexGlslLineCount', AReport.VertexGlslLineCount);
    RootObj.Add('fragmentGlslLineCount', AReport.FragmentGlslLineCount);
    RootObj.Add('hasMainTexturePlug', AReport.HasMainTexturePlug);
    RootObj.Add('hasMetallicRoughnessPlug', AReport.HasMetallicRoughnessPlug);
    RootObj.Add('hasLightingApplyPlug', AReport.HasLightingApplyPlug);
    RootObj.Add('hasVertexObjectPlug', AReport.HasVertexObjectPlug);
    RootObj.Add('attachedAppearanceCount', AReport.AttachedAppearanceCount);
    Result := RootObj.FormatJSON;
  finally
    FreeAndNil(RootObj);
  end;
end;

end.

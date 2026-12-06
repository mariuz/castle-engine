{
  Copyright 2024-2024 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Test for CastleRendererInternalShader unit. }
unit TestCastleRendererInternalShader;

interface

uses
  Classes, SysUtils,
  CastleTester, CastleWindow, CastleViewport, CastleColors, X3DNodes,
  CastleScene;

type
  TTestCastleRendererInternalShader = class(TCastleTestCase)
  strict private
    { Open the window, with a viewport that looks from the top
      at 2 floor patches (to be added by the caller) around
      (-PatchX, 0, 0) and (PatchX, 0, 0). }
    function OpenWindowWithViewport(const Window: TCastleWindow): TCastleViewport;
    { Rendered color at the middle of floor patch at (X, 0, 0). }
    function RenderedPatchColor(const Window: TCastleWindow;
      const Viewport: TCastleViewport; const X: Single): TCastleColor;
    { Effect on a light source, multiplying the light by LightFactor
      (passed as a uniform, so the GLSL code is the same for all LightFactor
      values). Optionally uses a function from the EyeWorldSpace shader library. }
    function CreateLightFactorEffect(const LightFactor: Single;
      const UseShaderLibrary: Boolean): TEffectNode;
    { Effect on a light source, multiplying the light by the light's own
      custom field test_light_factor (a per-light uniform),
      so it can be shared by many lights. }
    function CreateSharedLightFactorEffect: TEffectNode;
    { Point light above (X, 0, 0) with the custom field test_light_factor. }
    function CreateFactorLight(const X, LightFactor: Single;
      const Color: TCastleColorRGB; const Effect: TEffectNode): TPointLightNode;
    { Floor patch shape at (X, 0, 0). }
    function CreatePatchShape(const X: Single): TTransformNode;
    { A scene with a floor patch at (X, 0, 0) lit by its own point light
      (not global: it lights only this scene) with LightEffect. }
    function CreateLitPatch(const Owner: TComponent; const X: Single;
      const LightEffect: TEffectNode): TCastleScene;
  published
    procedure TestFindPlugName;
    { Shapes lit by different lights, whose Effect nodes have the same code
      but different uniform values, must not share a shader program. }
    procedure TestLightEffectsNotShared;
    { TCastleAbstractLight.SetEffects, with effects using a shader library. }
    procedure TestLightComponentEffects;
    { Shapes for which the same light (with Effect) has a different
      light number must not share a shader program. }
    procedure TestLightEffectsDifferentLightNumber;
    { Lights sharing one Effect node, each with its own value
      of a custom field (a per-light uniform). }
    procedure TestLightEffectsPerLightUniforms;
    { One shape lit by 2 lights sharing an Effect node:
      the <Light> placeholder makes each light read its own uniform. }
    procedure TestLightEffectsPerLightUniformsSameShape;
    { A light effect using the EyeWorldSpace shader library on a shape whose
      texture coordinate generation also needs castle_CameraInverseMatrix
      (on OpenGLES both were declared in one vertex shader). }
    procedure TestLightEffectLibraryWithWorldSpaceTexGen;
    { Effect nodes without uniforms of their own are hashed by their code:
      equal effects (in different scenes, or created again later) share
      a shader program. Effects with uniforms are hashed by the node. }
    procedure TestEffectCodeHash;
    { With InternalParallelShaderCompile, programs finished later
      (TRendererCache.Program_Ready) get their uniforms like the others,
      and a shader that doesn't compile falls back without an exception. }
    procedure TestParallelShaderCompile;
    { Effect nodes with TEffectNode.SharedUniforms share a shader program
      when their code and uniforms (names, types) are equal; each shape
      still gets its own uniform values and textures. }
    procedure TestEffectSharedUniforms;
    { PLUG_light_specular_scale on a light scales only its specular term,
      with Phong and physical materials. }
    procedure TestLightSpecularScale;
    { PLUG_bump_mapping_normal in an appearance's Effect decodes
      the normal map's texel (here: X in the alpha channel). }
    procedure TestBumpMappingNormalPlug;
  end;

implementation

uses CastleUtils, CastleRendererInternalShader,
  CastleVectors, CastleImages,
  CastleRenderOptions, CastleTransform, X3DFields, CastleInternalRenderer;

const
  { Floor patches are at (-PatchX, 0, 0) and (PatchX, 0, 0). }
  PatchX = 3;
  PatchSize: TVector3 = (X: 4; Y: 0.2; Z: 4);

function TTestCastleRendererInternalShader.OpenWindowWithViewport(
  const Window: TCastleWindow): TCastleViewport;
begin
  Window.Width := 400;
  Window.Height := 400;
  Window.Open;

  Result := TCastleViewport.Create(Window);
  Result.FullSize := true;
  Result.BackgroundColor := Black;
  Result.Camera.SetView(
    Vector3(0, 12, 0),
    Vector3(0, -1, 0),
    Vector3(0, 0, -1));
  Window.Controls.InsertFront(Result);
end;

function TTestCastleRendererInternalShader.RenderedPatchColor(
  const Window: TCastleWindow; const Viewport: TCastleViewport;
  const X: Single): TCastleColor;
var
  Image: TCastleImage;
  P: TVector2;
begin
  Image := Window.SaveScreen;
  try
    P := Viewport.PositionFromWorld(Vector3(X, 0, 0));
    Result := Image.Colors[Round(P.X), Round(P.Y), 0];
  finally FreeAndNil(Image) end;
end;

function TTestCastleRendererInternalShader.CreateLightFactorEffect(
  const LightFactor: Single; const UseShaderLibrary: Boolean): TEffectNode;
const
  EffectCode =
    'uniform float test_light_factor;' + LineEnding +
    'void PLUG_light_scale(inout float scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
    '{' + LineEnding +
    '  scale *= test_light_factor;' + LineEnding +
    '}';
  { Note: direction_eye_to_world_space relies on EyeWorldSpace shader library. }
  EffectCodeWithLibrary =
    'uniform float test_light_factor;' + LineEnding +
    'vec3 direction_eye_to_world_space(vec3 direction_eye);' + LineEnding +
    'void PLUG_light_scale(inout float scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
    '{' + LineEnding +
    '  scale *= test_light_factor * length(direction_eye_to_world_space(light_dir));' + LineEnding +
    '}';
var
  Part: TEffectPartNode;
begin
  Result := TEffectNode.Create;
  Result.Language := slGLSL;
  Result.AddCustomField(TSFFloat.Create(Result, true, 'test_light_factor', LightFactor));
  Part := TEffectPartNode.Create;
  Part.ShaderType := stFragment;
  if UseShaderLibrary then
  begin
    Result.SetShaderLibraries(['castle-shader:/EyeWorldSpace.glsl']);
    Part.Contents := EffectCodeWithLibrary;
  end else
    Part.Contents := EffectCode;
  Result.SetParts([Part]);
end;

function TTestCastleRendererInternalShader.CreateSharedLightFactorEffect: TEffectNode;
const
  EffectCode =
    'uniform float test_light_factor<Light>;' + LineEnding +
    'void PLUG_light_scale(inout float scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
    '{' + LineEnding +
    '  scale *= test_light_factor<Light>;' + LineEnding +
    '}';
var
  Part: TEffectPartNode;
begin
  Result := TEffectNode.Create;
  Result.Language := slGLSL;
  Part := TEffectPartNode.Create;
  Part.ShaderType := stFragment;
  Part.Contents := EffectCode;
  Result.SetParts([Part]);
end;

function TTestCastleRendererInternalShader.CreateFactorLight(const X, LightFactor: Single;
  const Color: TCastleColorRGB; const Effect: TEffectNode): TPointLightNode;
begin
  Result := TPointLightNode.Create;
  Result.Global := false;
  Result.Location := Vector3(X, 3, 0);
  Result.Attenuation := Vector3(1, 0, 0);
  Result.Color := Color;
  Result.AddCustomField(TSFFloat.Create(Result, true, 'test_light_factor', LightFactor));
  Result.SetEffects([Effect]);
end;

function TTestCastleRendererInternalShader.CreatePatchShape(const X: Single): TTransformNode;
var
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Material: TMaterialNode;
  Box: TBoxNode;
begin
  Material := TMaterialNode.Create;
  Material.DiffuseColor := WhiteRGB;
  Appearance := TAppearanceNode.Create;
  Appearance.Material := Material;
  Box := TBoxNode.CreateWithShape(Shape);
  Box.Size := PatchSize;
  Shape.Appearance := Appearance;
  Result := TTransformNode.Create;
  Result.Translation := Vector3(X, -0.1, 0);
  Result.AddChildren(Shape);
end;

function TTestCastleRendererInternalShader.CreateLitPatch(
  const Owner: TComponent; const X: Single;
  const LightEffect: TEffectNode): TCastleScene;
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Material: TMaterialNode;
  Box: TBoxNode;
  Transform: TTransformNode;
  Light: TPointLightNode;
begin
  Root := TX3DRootNode.Create;

  Material := TMaterialNode.Create;
  Material.DiffuseColor := WhiteRGB;
  Appearance := TAppearanceNode.Create;
  Appearance.Material := Material;
  Box := TBoxNode.CreateWithShape(Shape);
  Box.Size := PatchSize;
  Shape.Appearance := Appearance;
  Transform := TTransformNode.Create;
  Transform.Translation := Vector3(X, -0.1, 0);
  Transform.AddChildren(Shape);
  Root.AddChildren(Transform);

  Light := TPointLightNode.Create;
  Light.Global := false;
  Light.Location := Vector3(X, 3, 0);
  Light.Attenuation := Vector3(1, 0, 0);
  Light.SetEffects([LightEffect]);
  Root.AddChildren(Light);

  Result := TCastleScene.Create(Owner);
  Result.Load(Root, true);
  Result.RenderOptions.PhongShading := true;
end;

procedure TTestCastleRendererInternalShader.TestFindPlugName;
var
  PlugName, DeclaredParameters: String;
begin
  PlugName := FindPlugName(NL +
    'void PLUG_main_texture_apply ( inout vec4 fcol, const in vec3 unused )' + NL +
    '{' + NL +
    '}', DeclaredParameters);
  AssertEquals('main_texture_apply', PlugName);
  AssertEquals('( inout vec4 fcol, const in vec3 unused )', DeclaredParameters);

  PlugName := FindPlugName(NL +
    'void PLUG_main_texture_apply( inout vec4 fcol, const in vec3 unused )' + NL +
    '{' + NL +
    '}', DeclaredParameters);
  AssertEquals('main_texture_apply', PlugName);
  AssertEquals('( inout vec4 fcol, const in vec3 unused )', DeclaredParameters);

  // Make sure PLUG_xxx not followed by ( is not recognized
  PlugName := FindPlugName(NL +
    '/* void PLUG_main_texture_apply bla blah */', DeclaredParameters);
  AssertEquals('', PlugName);
end;

procedure TTestCastleRendererInternalShader.TestLightEffectsNotShared;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    { Same shape, same material, same light type: before including light
      effects in the shader code hash, both patches shared one shader program,
      with the uniform value of the first one rendered. }
    Viewport.Items.Add(CreateLitPatch(Window, -PatchX, CreateLightFactorEffect(0, false)));
    Viewport.Items.Add(CreateLitPatch(Window, PatchX, CreateLightFactorEffect(1, false)));

    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.3);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightComponentEffects;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;

  { A floor patch at (X, 0, 0) lit by a TCastlePointLight above it
    (its radius doesn't reach the other patch),
    whose effect multiplies the light by LightFactor. }
  procedure AddLitPatch(const X, LightFactor: Single);
  var
    Box: TCastleBox;
    Light: TCastlePointLight;
  begin
    Box := TCastleBox.Create(Window);
    Box.Size := PatchSize;
    Box.Translation := Vector3(X, -0.1, 0);
    Viewport.Items.Add(Box);

    Light := TCastlePointLight.Create(Window);
    Light.Translation := Vector3(X, 1, 0);
    Light.Attenuation := Vector3(1, 0, 0);
    Light.Radius := 3.5;
    Light.SetEffects([CreateLightFactorEffect(LightFactor, true)]);
    Viewport.Items.Add(Light);
  end;

begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    AddLitPatch(-PatchX, 0);
    AddLitPatch(PatchX, 1);

    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.3);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightEffectsDifferentLightNumber;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;

  procedure AddPatch(const X: Single);
  var
    Box: TCastleBox;
  begin
    Box := TCastleBox.Create(Window);
    Box.Size := PatchSize;
    Box.Translation := Vector3(X, -0.1, 0);
    Viewport.Items.Add(Box);
  end;

  function AddLight(const X, Radius: Single; const Color: TCastleColorRGB): TCastlePointLight;
  begin
    Result := TCastlePointLight.Create(Window);
    Result.Translation := Vector3(X, 2, 0);
    Result.Attenuation := Vector3(1, 0, 0);
    Result.Radius := Radius;
    Result.Color := Color;
    Viewport.Items.Add(Result);
  end;

var
  MiddleLight: TCastlePointLight;
  PatchColor: TCastleColor;
  I: Integer;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    AddPatch(-PatchX);
    AddPatch(PatchX);

    { Each patch is lit by 2 lights of the same type:
      - red light, at the side, that reaches only this patch,
      - green light in the middle, reaches both patches,
        but has an Effect that multiplies it by zero.

      The order of lights makes the green light to be
      the 2nd light of the left patch, and the 1st light of the right patch.
      So the patches cannot share a shader program, as the effect is plugged
      to a different light number.
      If they would share it, the effect would be applied to the red light
      on one of the patches, leaving the patch green. }
    AddLight(-PatchX - 1.5, 3.5, RedRGB);
    MiddleLight := AddLight(0, 6, GreenRGB);
    MiddleLight.SetEffects([CreateLightFactorEffect(0, false)]);
    AddLight(PatchX + 1.5, 3.5, RedRGB);

    for I := 0 to 1 do
    begin
      PatchColor := RenderedPatchColor(Window, Viewport, Iff(I = 0, -PatchX, PatchX));
      AssertTrue(PatchColor.X > 0.2);
      AssertTrue(PatchColor.Y < 0.05);
    end;

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightEffectsPerLightUniforms;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;
  Root: TX3DRootNode;
  SharedEffect: TEffectNode;
  LeftLight, RightLight: TPointLightNode;
  Scene: TCastleScene;

  { A group with a floor patch at (X, 0, 0) and its point light
    (not global: it lights only this group), sharing SharedEffect. }
  function CreateSharedLitPatch(const X, LightFactor: Single; out Light: TPointLightNode): TGroupNode;
  begin
    Result := TGroupNode.Create;
    Result.AddChildren(CreatePatchShape(X));
    Light := CreateFactorLight(X, LightFactor, WhiteRGB, SharedEffect);
    Result.AddChildren(Light);
  end;

begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    { One Effect node used by both lights, the values differ:
      the patches can share a shader program, the uniform is set per shape. }
    SharedEffect := CreateSharedLightFactorEffect;
    Root := TX3DRootNode.Create;
    Root.AddChildren(CreateSharedLitPatch(-PatchX, 0, LeftLight));
    Root.AddChildren(CreateSharedLitPatch(PatchX, 1, RightLight));
    Scene := TCastleScene.Create(Window);
    Scene.Load(Root, true);
    Scene.RenderOptions.PhongShading := true;
    Viewport.Items.Add(Scene);

    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.3);

    { Changing a light's custom field changes the rendering. }
    (LeftLight.Field('test_light_factor') as TSFFloat).Send(1);
    (RightLight.Field('test_light_factor') as TSFFloat).Send(0);
    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X > 0.3);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X < 0.05);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightEffectsPerLightUniformsSameShape;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;
  Root: TX3DRootNode;
  SharedEffect: TEffectNode;
  Scene: TCastleScene;
  PatchColor: TCastleColor;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    { A patch lit by a red light (factor 1) and a green light (factor 0),
      both with the same Effect node: the effect is plugged once per light,
      <Light> making each copy read the uniform of its light.
      Without it both copies would read one uniform: the patch would be
      black or yellow. }
    SharedEffect := CreateSharedLightFactorEffect;
    Root := TX3DRootNode.Create;
    Root.AddChildren(CreatePatchShape(PatchX));
    Root.AddChildren(CreateFactorLight(PatchX - 0.5, 1, RedRGB, SharedEffect));
    Root.AddChildren(CreateFactorLight(PatchX + 0.5, 0, GreenRGB, SharedEffect));
    Scene := TCastleScene.Create(Window);
    Scene.Load(Root, true);
    Scene.RenderOptions.PhongShading := true;
    Viewport.Items.Add(Scene);

    PatchColor := RenderedPatchColor(Window, Viewport, PatchX);
    AssertTrue(PatchColor.X > 0.2);
    AssertTrue(PatchColor.Y < 0.05);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightEffectLibraryWithWorldSpaceTexGen;
var
  Window: TCastleWindow;
  Viewport: TCastleViewport;

  { A scene with a white textured floor patch at (X, 0, 0), its texture
    coordinates generated in world space, lit by its own point light
    whose Effect (using the EyeWorldSpace library) multiplies
    the light by LightFactor. }
  function CreateTexGenLitPatch(const X, LightFactor: Single): TCastleScene;
  var
    Root: TX3DRootNode;
    Shape: TShapeNode;
    Appearance: TAppearanceNode;
    Material: TMaterialNode;
    Texture: TPixelTextureNode;
    Image: TRGBImage;
    TexGen: TTextureCoordinateGeneratorNode;
    Box: TBoxNode;
    Transform: TTransformNode;
    Light: TPointLightNode;
  begin
    Root := TX3DRootNode.Create;

    Image := TRGBImage.Create(1, 1);
    Image.Colors[0, 0, 0] := White;
    Texture := TPixelTextureNode.Create;
    Texture.FdImage.Value := Image;
    TexGen := TTextureCoordinateGeneratorNode.Create;
    TexGen.Mode := 'WORLDSPACEREFLECTIONVECTOR';

    Material := TMaterialNode.Create;
    Material.DiffuseColor := WhiteRGB;
    Appearance := TAppearanceNode.Create;
    Appearance.Material := Material;
    Appearance.Texture := Texture;
    Box := TBoxNode.CreateWithShape(Shape);
    Box.Size := PatchSize;
    Box.TexCoord := TexGen;
    Shape.Appearance := Appearance;
    Transform := TTransformNode.Create;
    Transform.Translation := Vector3(X, -0.1, 0);
    Transform.AddChildren(Shape);
    Root.AddChildren(Transform);

    Light := TPointLightNode.Create;
    Light.Global := false;
    Light.Location := Vector3(X, 3, 0);
    Light.Attenuation := Vector3(1, 0, 0);
    Light.SetEffects([CreateLightFactorEffect(LightFactor, true)]);
    Root.AddChildren(Light);

    Result := TCastleScene.Create(Window);
    Result.Load(Root, true);
    Result.RenderOptions.PhongShading := true;
  end;

begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    Viewport.Items.Add(CreateTexGenLitPatch(-PatchX, 0));
    Viewport.Items.Add(CreateTexGenLitPatch(PatchX, 1));

    { Without the effect (when the shader doesn't compile) both are lit. }
    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.3);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestEffectCodeHash;

  { Shader code without uniforms: an effect with it is fully described by it. }
  function LightScaleCode(const Scale: String): String;
  begin
    Result :=
      'void PLUG_light_scale(inout float scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
      '{' + LineEnding +
      '  scale *= ' + Scale + ';' + LineEnding +
      '}';
  end;

  function CreateEffectWithoutUniforms: TEffectNode;
  var
    Part: TEffectPartNode;
  begin
    Result := TEffectNode.Create;
    Result.Language := slGLSL;
    Part := TEffectPartNode.Create;
    Part.ShaderType := stFragment;
    Part.Contents := LightScaleCode('0.5');
    Result.SetParts([Part]);
  end;

  function FirstPart(const Effect: TEffectNode): TEffectPartNode;
  begin
    Result := Effect.FdParts[0] as TEffectPartNode;
  end;

  function HashOf(const Effect: TEffectNode; const Multiplier: UInt32 = 1): TShaderCodeHash;
  begin
    Result.Clear;
    Result.AddEffect(Effect, Multiplier);
  end;

var
  A, B, C, WithUniformA, WithUniformB: TEffectNode;
  CodeHash: UInt32;
begin
  A := CreateEffectWithoutUniforms;
  B := CreateEffectWithoutUniforms;
  C := CreateEffectWithoutUniforms;
  WithUniformA := CreateLightFactorEffect(0.5, false);
  WithUniformB := CreateLightFactorEffect(0.5, false);
  try
    { equal code, no uniforms: one hash, although the nodes differ }
    AssertTrue(A.InternalCodeHash(CodeHash));
    AssertTrue(HashOf(A) = HashOf(B));
    { the slot (light number, texture unit) still matters }
    AssertFalse(HashOf(A, 1) = HashOf(B, 2));

    { other code, other hash; the same code again, the same hash }
    FirstPart(C).Contents := LightScaleCode('0.25');
    AssertFalse(HashOf(A) = HashOf(C));
    FirstPart(C).Contents := LightScaleCode('0.5');
    AssertTrue(HashOf(A) = HashOf(C));
    { other part type, other hash }
    FirstPart(C).ShaderType := stVertex;
    AssertFalse(HashOf(A) = HashOf(C));
    { other shader libraries, other hash }
    B.SetShaderLibraries(['castle-shader:/EyeWorldSpace.glsl']);
    AssertFalse(HashOf(A) = HashOf(B));

    { effects with their own uniform values: by the node, as the values
      may differ (see TestLightEffectsNotShared) }
    AssertFalse(WithUniformA.InternalCodeHash(CodeHash));
    AssertFalse(HashOf(WithUniformA) = HashOf(WithUniformB));
    AssertTrue(HashOf(WithUniformA) = HashOf(WithUniformA));
  finally
    FreeAndNil(A);
    FreeAndNil(B);
    FreeAndNil(C);
    FreeAndNil(WithUniformA);
    FreeAndNil(WithUniformB);
  end;
end;

procedure TTestCastleRendererInternalShader.TestParallelShaderCompile;

  { Light effect that doesn't compile. }
  function CreateBrokenEffect: TEffectNode;
  var
    Part: TEffectPartNode;
  begin
    Result := TEffectNode.Create;
    Result.Language := slGLSL;
    Part := TEffectPartNode.Create;
    Part.ShaderType := stFragment;
    Part.Contents :=
      'void PLUG_light_scale(inout float scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
      '{' + LineEnding +
      '  scale *= this_is_not_declared;' + LineEnding +
      '}';
    Result.SetParts([Part]);
  end;

var
  Window: TCastleWindow;
  Viewport: TCastleViewport;
  I: Integer;
  SavedParallel: Boolean;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  SavedParallel := InternalParallelShaderCompile;
  InternalParallelShaderCompile := true;
  try
    Window := CreateWindowForTest;
    try
      Viewport := OpenWindowWithViewport(Window);
      Viewport.Items.Add(CreateLitPatch(Window, -PatchX, CreateLightFactorEffect(0.25, false)));
      Viewport.Items.Add(CreateLitPatch(Window, PatchX, CreateLightFactorEffect(1, false)));
      Viewport.Items.Add(CreateLitPatch(Window, 0, CreateBrokenEffect));

      { Render until the driver has compiled everything and the renderer
        finished the programs (without GL_ARB_parallel_shader_compile,
        the first render does it all).
        RenderedPatchColor is used only to render here. }
      for I := 1 to 1000 do
      begin
        RenderedPatchColor(Window, Viewport, 0);
        if InternalShaderProgramsCompiling = 0 then
          Break;
        Sleep(5);
      end;
      AssertEquals(0, InternalShaderProgramsCompiling);

      AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X > 0.02);
      AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X >
        RenderedPatchColor(Window, Viewport, -PatchX).X + 0.1);

      Window.Close;
    finally DestroyWindowForTest(Window) end;
  finally
    InternalParallelShaderCompile := SavedParallel;
  end;
end;

procedure TTestCastleRendererInternalShader.TestEffectSharedUniforms;
const
  EffectCode =
    'uniform vec3 test_color;' + LineEnding +
    'uniform sampler2D test_texture;' + LineEnding +
    'void PLUG_fragment_modify(inout vec4 fragment_color)' + LineEnding +
    '{' + LineEnding +
    '  fragment_color = vec4(test_color * texture2D(test_texture, vec2(0.5)).rgb, 1.0);' + LineEnding +
    '}';
var
  Window: TCastleWindow;

  { Effect with uniforms: a color and a 1x1 texture of TextureColor. }
  function CreateColorEffect(const Color, TextureColor: TVector3;
    const ColorName: String = 'test_color'): TEffectNode;
  var
    Part: TEffectPartNode;
    Tex: TPixelTextureNode;
    Image: TRGBImage;
  begin
    Result := TEffectNode.Create;
    Result.Language := slGLSL;
    Result.SharedUniforms := true;
    Result.AddCustomField(TSFVec3f.Create(Result, true, ColorName, Color));
    Image := TRGBImage.Create(1, 1);
    Image.Clear(Vector4Byte(
      Round(TextureColor.X * 255), Round(TextureColor.Y * 255), Round(TextureColor.Z * 255), 255));
    Tex := TPixelTextureNode.Create;
    Tex.FdImage.Value := Image;
    Result.AddCustomField(TSFNode.Create(Result, true, 'test_texture',
      [TAbstractTextureNode], Tex));
    Part := TEffectPartNode.Create;
    Part.ShaderType := stFragment;
    Part.Contents := EffectCode;
    Result.SetParts([Part]);
  end;

  { A scene with an unlit floor patch at (X, 0, 0) with its own effect. }
  function CreatePatch(const X: Single; const Effect: TEffectNode): TCastleScene;
  var
    Root: TX3DRootNode;
    Shape: TShapeNode;
    Appearance: TAppearanceNode;
    Box: TBoxNode;
    Transform: TTransformNode;
  begin
    Root := TX3DRootNode.Create;
    Appearance := TAppearanceNode.Create;
    Appearance.Material := TUnlitMaterialNode.Create;
    Appearance.SetEffects([Effect]);
    Box := TBoxNode.CreateWithShape(Shape);
    Box.Size := PatchSize;
    Shape.Appearance := Appearance;
    Transform := TTransformNode.Create;
    Transform.Translation := Vector3(X, -0.1, 0);
    Transform.AddChildren(Shape);
    Root.AddChildren(Transform);
    Result := TCastleScene.Create(Window);
    Result.Load(Root, true);
  end;

  function HashOf(const Effect: TEffectNode): TShaderCodeHash;
  begin
    Result.Clear;
    Result.AddEffect(Effect);
  end;

var
  Viewport: TCastleViewport;
  A, B, OtherName: TEffectNode;
  Code: UInt32;
  Left, Right: TCastleColor;
begin
  { hashes: by the code and the uniforms' names and types, not values }
  A := CreateColorEffect(Vector3(1, 0, 0), Vector3(1, 1, 1));
  B := CreateColorEffect(Vector3(0, 1, 0), Vector3(0, 0, 1));
  OtherName := CreateColorEffect(Vector3(1, 0, 0), Vector3(1, 1, 1), 'test_other_color');
  try
    AssertTrue(A.InternalCodeHash(Code));
    AssertTrue(HashOf(A) = HashOf(B));
    AssertFalse(HashOf(A) = HashOf(OtherName));
    { without SharedUniforms: by the node }
    B.SharedUniforms := false;
    AssertFalse(B.InternalCodeHash(Code));
    AssertFalse(HashOf(A) = HashOf(B));
  finally
    FreeAndNil(A);
    FreeAndNil(B);
    FreeAndNil(OtherName);
  end;

  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);
    { one program, each patch with its own color and texture: red times
      white on the left, white times green on the right }
    Viewport.Items.Add(CreatePatch(-PatchX, CreateColorEffect(Vector3(1, 0, 0), Vector3(1, 1, 1))));
    Viewport.Items.Add(CreatePatch(PatchX, CreateColorEffect(Vector3(1, 1, 1), Vector3(0, 1, 0))));

    Left := RenderedPatchColor(Window, Viewport, -PatchX);
    Right := RenderedPatchColor(Window, Viewport, PatchX);
    AssertTrue(Left.X > 0.9);
    AssertTrue(Left.Y < 0.1);
    AssertTrue(Right.X < 0.1);
    AssertTrue(Right.Y > 0.9);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestLightSpecularScale;
var
  Window: TCastleWindow;

  { Effect on a light source, multiplying its specular term by SpecularFactor
    (passed as a uniform, so the GLSL code is the same for all values). }
  function CreateSpecularFactorEffect(const SpecularFactor: Single): TEffectNode;
  const
    EffectCode =
      'uniform float test_specular_factor;' + LineEnding +
      'void PLUG_light_specular_scale(inout float specular_scale, const in vec3 normal_eye, const in vec3 light_dir)' + LineEnding +
      '{' + LineEnding +
      '  specular_scale *= test_specular_factor;' + LineEnding +
      '}';
  var
    Part: TEffectPartNode;
  begin
    Result := TEffectNode.Create;
    Result.Language := slGLSL;
    Result.AddCustomField(TSFFloat.Create(Result, true, 'test_specular_factor', SpecularFactor));
    Part := TEffectPartNode.Create;
    Part.ShaderType := stFragment;
    Part.Contents := EffectCode;
    Result.SetParts([Part]);
  end;

  { A scene with a floor patch at (X, 0, 0) that shows only highlights
    (no diffuse color), lit by its own point light above it,
    whose Effect multiplies the light's specular term by SpecularFactor. }
  function CreateShinyPatch(const X, SpecularFactor: Single;
    const Physical: Boolean): TCastleScene;
  var
    Root: TX3DRootNode;
    Shape: TShapeNode;
    Appearance: TAppearanceNode;
    Material: TMaterialNode;
    PhysicalMaterial: TPhysicalMaterialNode;
    Box: TBoxNode;
    Transform: TTransformNode;
    Light: TPointLightNode;
  begin
    Root := TX3DRootNode.Create;

    Appearance := TAppearanceNode.Create;
    if Physical then
    begin
      { metallic: no diffuse term, the specular color is the base color }
      PhysicalMaterial := TPhysicalMaterialNode.Create;
      PhysicalMaterial.BaseColor := WhiteRGB;
      PhysicalMaterial.Metallic := 1;
      PhysicalMaterial.Roughness := 0.5;
      Appearance.Material := PhysicalMaterial;
    end else
    begin
      Material := TMaterialNode.Create;
      Material.DiffuseColor := BlackRGB;
      Material.SpecularColor := WhiteRGB;
      Material.Shininess := 0.05;
      Appearance.Material := Material;
    end;
    Box := TBoxNode.CreateWithShape(Shape);
    Box.Size := PatchSize;
    Shape.Appearance := Appearance;
    Transform := TTransformNode.Create;
    Transform.Translation := Vector3(X, -0.1, 0);
    Transform.AddChildren(Shape);
    Root.AddChildren(Transform);

    Light := TPointLightNode.Create;
    Light.Global := false;
    Light.Location := Vector3(X, 3, 0);
    Light.Attenuation := Vector3(1, 0, 0);
    Light.SetEffects([CreateSpecularFactorEffect(SpecularFactor)]);
    Root.AddChildren(Light);

    Result := TCastleScene.Create(Window);
    Result.Load(Root, true);
    Result.RenderOptions.PhongShading := true;
  end;

var
  Viewport: TCastleViewport;
  Physical: Boolean;
  Left, Right: TCastleScene;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    for Physical := False to True do
    begin
      Left := CreateShinyPatch(-PatchX, 0, Physical);
      Right := CreateShinyPatch(PatchX, 1, Physical);
      Viewport.Items.Add(Left);
      Viewport.Items.Add(Right);

      { without highlights, the patch shows nothing (no diffuse color) }
      AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
      AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.1);

      FreeAndNil(Left);
      FreeAndNil(Right);
    end;

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

procedure TTestCastleRendererInternalShader.TestBumpMappingNormalPlug;
var
  Window: TCastleWindow;

  { Effect of an appearance reading the normal's X from the alpha channel
    and calculating Z, like for DXT5 compressed normal maps ("DXT5nm"). }
  function CreateNormalFromAlphaEffect: TEffectNode;
  const
    EffectCode =
      'void PLUG_bump_mapping_normal(inout vec3 normal_tangent, const in vec4 normal_texel)' + LineEnding +
      '{' + LineEnding +
      '  normal_tangent.xy = vec2(normal_texel.a, normal_texel.g) * 2.0 - vec2(1.0);' + LineEnding +
      '  normal_tangent.z = sqrt(max(0.0, 1.0 - dot(normal_tangent.xy, normal_tangent.xy)));' + LineEnding +
      '}';
  var
    Part: TEffectPartNode;
  begin
    Result := TEffectNode.Create;
    Result.Language := slGLSL;
    Part := TEffectPartNode.Create;
    Part.ShaderType := stFragment;
    Part.Contents := EffectCode;
    Result.SetParts([Part]);
  end;

  { A scene with a floor patch at (X, 0, 0) lit by its own point light
    right above it. Its normal map is flat as RGB (0.5, 0.5, 1), but has 0
    in the alpha channel: read with the effect above (WithPlug),
    the normal points sideways, so the light from above doesn't light it. }
  function CreateBumpyPatch(const X: Single; const WithPlug: Boolean): TCastleScene;
  var
    Root: TX3DRootNode;
    Shape: TShapeNode;
    Appearance: TAppearanceNode;
    Material: TMaterialNode;
    NormalMap: TPixelTextureNode;
    Image: TRGBAlphaImage;
    Box: TBoxNode;
    Transform: TTransformNode;
    Light: TPointLightNode;
  begin
    Root := TX3DRootNode.Create;

    Image := TRGBAlphaImage.Create(4, 4);
    Image.Clear(Vector4Byte(128, 128, 255, 0));
    NormalMap := TPixelTextureNode.Create;
    NormalMap.FdImage.Value := Image;

    Material := TMaterialNode.Create;
    Material.DiffuseColor := WhiteRGB;
    Material.NormalTexture := NormalMap;
    Appearance := TAppearanceNode.Create;
    Appearance.Material := Material;
    if WithPlug then
      Appearance.SetEffects([CreateNormalFromAlphaEffect]);
    Box := TBoxNode.CreateWithShape(Shape);
    Box.Size := PatchSize;
    Shape.Appearance := Appearance;
    Transform := TTransformNode.Create;
    Transform.Translation := Vector3(X, -0.1, 0);
    Transform.AddChildren(Shape);
    Root.AddChildren(Transform);

    Light := TPointLightNode.Create;
    Light.Global := false;
    Light.Location := Vector3(X, 3, 0);
    Light.Attenuation := Vector3(1, 0, 0);
    Root.AddChildren(Light);

    Result := TCastleScene.Create(Window);
    Result.Load(Root, true);
    Result.RenderOptions.PhongShading := true;
    Result.RenderOptions.BumpMapping := bmBasic;
  end;

var
  Viewport: TCastleViewport;
begin
  if not CanCreateWindowForTest then
  begin
    AbortTest;
    Exit;
  end;

  Window := CreateWindowForTest;
  try
    Viewport := OpenWindowWithViewport(Window);

    Viewport.Items.Add(CreateBumpyPatch(-PatchX, true));
    Viewport.Items.Add(CreateBumpyPatch(PatchX, false));

    AssertTrue(RenderedPatchColor(Window, Viewport, -PatchX).X < 0.05);
    AssertTrue(RenderedPatchColor(Window, Viewport, PatchX).X > 0.3);

    Window.Close;
  finally DestroyWindowForTest(Window) end;
end;

initialization
  RegisterTest(TTestCastleRendererInternalShader);
end.

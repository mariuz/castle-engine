{%MainUnit castlerendererinternalshader.pas}
{
  Copyright 2010-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Generating shader code for lights. }

{$ifdef read_interface}

//type
  TLightingModel = (lmPhong, lmPhysical, lmUnlit);

  { A light node's custom field passed as a per-light uniform: the value
    last passed (an owned copy, to compare with new values) and its uniform,
    found once. }
  TLightCustomField = class
    Value: TX3DField;
    FieldName: String;
    UniformName: String;
    Uniform: TGLSLUniform;
    destructor Destroy; override;
  end;

  TLightUniforms = class
    Number: Cardinal;
    ShaderProgram: TGLSLProgram;

    { Current values provided to OpenGL(ES) for these uniforms.

      Note that they are initially filled with zero.

      This is correct, as OpenGL and OpenGLES docs say:
      """
      All active uniform variables defined in a program object
      are initialized to 0 when the program object is linked successfully.
      """

      https://www.khronos.org/registry/OpenGL-Refpages/gl4/html/glUniform.xhtml
      https://www.khronos.org/registry/OpenGL-Refpages/es3.0/html/glUniform.xhtml
    }
    Position: TVector3;
    Radius: Single;
    SpotCosCutoff: Single;
    SpotBeamWidth: Single;
    SpotDirection: TVector3;
    SpotExponent: Single;
    SpotCutoff: Single;
    Attenuation: TVector3;
    AmbientColor, Color: TVector3;
    { Environment light: eye space to the light's local space,
      the influence box (light's local space). }
    EyeToLight: TMatrix4;
    InfluenceMin, InfluenceSize: TVector3;

    { Current values provided for the light node's custom fields
      (per-light uniforms of light effects), by field name.
      Owned copies of the fields, to compare with new values. }
    CustomFields: {$ifdef FPC}specialize{$endif} TObjectDictionary<String, TLightCustomField>;

    { The custom fields (not owned) in the order they were passed the last
      time: lights sharing a program usually have the same fields in the
      same order, so they are found without hashing their names. }
    CustomFieldsOrder: array of TLightCustomField;

    { Initialized by @link(FindUniforms). }
    UniformCastle_LightSourcePosition,
    UniformCastle_LightSourceRadius,
    UniformCastle_LightSourceSpotCosCutoff,
    UniformCastle_LightSourceSpotDirection,
    UniformCastle_LightSourceSpotExponent,
    UniformCastle_LightSourceBeamWidth,
    UniformCastle_LightSourceSpotCutoff,
    UniformCastle_LightSourceAttenuation,
    UniformCastle_LightSourceAmbientColor,
    UniformCastle_LightSourceColor,
    UniformCastle_LightSourceEyeToLight,
    UniformCastle_LightSourceInfluenceMin,
    UniformCastle_LightSourceInfluenceSize: TGLSLUniform;

    constructor Create;
    destructor Destroy; override;

    { Set uniform Field.X3DName + Number from the Field value,
      unless it already has this value.
      Order is the number of the field among the light's fields. }
    procedure SetCustomFieldUniform(const AProgram: TX3DShaderProgram;
      const Field: TX3DField; const Order: Integer);

    { Initialize all UniformCastle_Xxx.
      Call this exactly once after creating the TLightUniforms instance
      and setting ShaderProgram, Number. }
    procedure FindUniforms;

    procedure SetUniform(const Uniform: TGLSLUniform;
      var CurrentValue: Single; const NewValue: Single); overload;
    procedure SetUniform(const Uniform: TGLSLUniform;
      var CurrentValue: TVector3; const NewValue: TVector3); overload;
    procedure SetUniform(const Uniform: TGLSLUniform;
      var CurrentValue: TVector4; const NewValue: TVector4); overload;
    procedure SetUniform(const Uniform: TGLSLUniform;
      var CurrentValue: TMatrix4; const NewValue: TMatrix4); overload;
  end;

  TLightUniformsList = {$ifdef FPC}specialize{$endif} TObjectList<TLightUniforms>;

  { Manage GLSL defines for TLightShader. }
  TLightDefine = (
    ldTypePositional,
    ldTypeSpot,
    ldTypeEnvironment,
    ldTypePunctual,
    ldHasAttenuation,
    ldHasRadius,
    ldHasRadiusFalloff,
    ldHasAmbient,
    ldHasSpecular,
    ldHasBeamWidth,
    ldHasSpotExponent,
    ldHasDiffuseTexture,
    ldHasSpecularTexture,
    ldHasIrradianceVolume);

  { Generating shader code to handle a single light.
    Follows castlerendererinternalshader_feature_api.md API conventions. }
  TLightShader = class
  private
    Number: Cardinal;
    { The light's color uniforms are zero (the code is unchanged,
      so it doesn't change the shader code hash). }
    ZeroContribution: Boolean;
    Node: TAbstractLightNode;
    Light: PLightInstance;
    Shader: TShader;
    { Code calculated (on demand, when method called) using above vars. }
    FCode: TShaderSource;
    { Calculated by Prepare. Stored as TLightDefine array,
      since TLightShader.Prepare is executed very often and must be fast.
      Only TLightShader.Code actually changes it to a string. }
    Defines: array [0..12] of TLightDefine;
    DefinesCount: Cardinal;
  public
    RenderingCamera: TRenderingCamera; //< Set this after construction.
    LightingModel: TLightingModel;
    destructor Destroy; override;
    { Prepare some stuff for Code generation, update Hash for this light shader. }
    procedure Prepare(var Hash: TShaderCodeHash; const LightNumber: Cardinal);
    function Code: TShaderSource;
    procedure SetUniformsOnce(AProgram: TX3DShaderProgram);
    procedure SetDynamicUniforms(AProgram: TX3DShaderProgram);
  end;

  TLightShaders = class({$ifdef FPC}specialize{$endif} TObjectList<TLightShader>)
  private
    function Find(const Node: TAbstractLightNode; out Shader: TLightShader): boolean;
  end;

{$endif read_interface}

{$ifdef read_implementation}

{ TLightCustomField ------------------------------------------------------ }

destructor TLightCustomField.Destroy;
begin
  FreeAndNil(Value);
  inherited;
end;

{ TLightUniforms ------------------------------------------------------- }

constructor TLightUniforms.Create;
begin
  inherited;
  CustomFields := {$ifdef FPC}specialize{$endif} TObjectDictionary<String, TLightCustomField>.Create([doOwnsValues]);
end;

destructor TLightUniforms.Destroy;
begin
  FreeAndNil(CustomFields);
  inherited;
end;

procedure TLightUniforms.SetCustomFieldUniform(const AProgram: TX3DShaderProgram;
  const Field: TX3DField; const Order: Integer);
var
  Current: TLightCustomField;
begin
  Current := nil;
  if Order < Length(CustomFieldsOrder) then
  begin
    Current := CustomFieldsOrder[Order];
    if (Current <> nil) and (Current.FieldName <> Field.X3DName) then
      Current := nil;
  end;
  if Current = nil then
  begin
    { Node (texture) fields are not supported as per-light uniforms
      (a texture unit would have to be reserved in every shader program
      using the effect). }
    if (Field is TSFNode) or (Field is TMFNode) then
      Exit;
    if not CustomFields.TryGetValue(Field.X3DName, Current) then
    begin
      { The uniform is missing when the light's effects don't use it,
        or the shader doesn't use the light's effects (like unlit shapes). }
      Current := TLightCustomField.Create;
      Current.FieldName := Field.X3DName;
      Current.UniformName := Field.X3DName + IntToStr(Number);
      Current.Uniform := AProgram.Uniform(Current.UniformName, umIgnore);
      CustomFields.Add(Field.X3DName, Current);
    end;
    if Order >= Length(CustomFieldsOrder) then
      SetLength(CustomFieldsOrder, Order + 1);
    CustomFieldsOrder[Order] := Current;
  end;

  { not in this program: nothing to set }
  if Current.Uniform.Location = GLUniformLocationNone then
    Exit;

  if (Current.Value <> nil) and
     (Current.Value.ClassType = Field.ClassType) and
     Current.Value.FastEqualsValue(Field) then
    Exit;

  { the usual types through the uniform found once, others by name }
  if Field is TSFFloat then
    Current.Uniform.SetValue(TSFFloat(Field).Value)
  else
  if Field is TSFLong then
    Current.Uniform.SetValue(TSFLong(Field).Value)
  else
  if Field is TSFBool then
    Current.Uniform.SetValue(TSFBool(Field).Value)
  else
  if Field is TSFVec2f then
    Current.Uniform.SetValue(TSFVec2f(Field).Value)
  else
  if Field is TSFVec3f then
    Current.Uniform.SetValue(TSFVec3f(Field).Value)
  else
  if Field is TSFVec4f then
    Current.Uniform.SetValue(TSFVec4f(Field).Value)
  else
  if Field is TSFMatrix3f then
    Current.Uniform.SetValue(TSFMatrix3f(Field).Value)
  else
  if Field is TSFMatrix4f then
    Current.Uniform.SetValue(TSFMatrix4f(Field).Value)
  else
    AProgram.SetUniformFromField(Current.UniformName, Field, umIgnore, false);

  if (Current.Value = nil) or (Current.Value.ClassType <> Field.ClassType) then
  begin
    FreeAndNil(Current.Value);
    Current.Value := TX3DFieldClass(Field.ClassType).CreateUndefined(nil, false, Field.X3DName);
  end;
  Current.Value.AssignValue(Field);
end;

procedure TLightUniforms.FindUniforms;
begin
  UniformCastle_LightSourcePosition      := ShaderProgram.Uniform(Format('castle_LightSource%dPosition'     , [Number]), umIgnore);
  UniformCastle_LightSourceRadius        := ShaderProgram.Uniform(Format('castle_LightSource%dRadius'       , [Number]), umIgnore);
  UniformCastle_LightSourceSpotCosCutoff := ShaderProgram.Uniform(Format('castle_LightSource%dSpotCosCutoff', [Number]), umIgnore);
  UniformCastle_LightSourceSpotDirection := ShaderProgram.Uniform(Format('castle_LightSource%dSpotDirection', [Number]), umIgnore);
  UniformCastle_LightSourceSpotExponent  := ShaderProgram.Uniform(Format('castle_LightSource%dSpotExponent' , [Number]), umIgnore);
  UniformCastle_LightSourceBeamWidth     := ShaderProgram.Uniform(Format('castle_LightSource%dBeamWidth'    , [Number]), umIgnore);
  UniformCastle_LightSourceSpotCutoff    := ShaderProgram.Uniform(Format('castle_LightSource%dSpotCutoff'   , [Number]), umIgnore);
  UniformCastle_LightSourceAttenuation   := ShaderProgram.Uniform(Format('castle_LightSource%dAttenuation'  , [Number]), umIgnore);
  UniformCastle_LightSourceAmbientColor  := ShaderProgram.Uniform(Format('castle_LightSource%dAmbientColor' , [Number]), umIgnore);
  UniformCastle_LightSourceColor         := ShaderProgram.Uniform(Format('castle_LightSource%dColor'        , [Number]), umIgnore);
  UniformCastle_LightSourceEyeToLight    := ShaderProgram.Uniform(Format('castle_LightSource%dEyeToLight'   , [Number]), umIgnore);
  UniformCastle_LightSourceInfluenceMin  := ShaderProgram.Uniform(Format('castle_LightSource%dInfluenceMin' , [Number]), umIgnore);
  UniformCastle_LightSourceInfluenceSize := ShaderProgram.Uniform(Format('castle_LightSource%dInfluenceSize', [Number]), umIgnore);
end;

procedure TLightUniforms.SetUniform(const Uniform: TGLSLUniform;
  var CurrentValue: Single; const NewValue: Single);
begin
  if CurrentValue <> NewValue then
  begin
    Uniform.SetValue(NewValue);
    CurrentValue := NewValue;
  end;
end;

procedure TLightUniforms.SetUniform(const Uniform: TGLSLUniform;
  var CurrentValue: TVector3; const NewValue: TVector3);
begin
  if not TVector3.PerfectlyEquals(CurrentValue, NewValue) then
  begin
    Uniform.SetValue(NewValue);
    CurrentValue := NewValue;
  end;
end;

procedure TLightUniforms.SetUniform(const Uniform: TGLSLUniform;
  var CurrentValue: TVector4; const NewValue: TVector4);
begin
  if not TVector4.PerfectlyEquals(CurrentValue, NewValue) then
  begin
    Uniform.SetValue(NewValue);
    CurrentValue := NewValue;
  end;
end;

procedure TLightUniforms.SetUniform(const Uniform: TGLSLUniform;
  var CurrentValue: TMatrix4; const NewValue: TMatrix4);
begin
  if not TMatrix4.PerfectlyEquals(CurrentValue, NewValue) then
  begin
    Uniform.SetValue(NewValue);
    CurrentValue := NewValue;
  end;
end;

{ TLightShader --------------------------------------------------------------- }

destructor TLightShader.Destroy;
begin
  FreeAndNil(FCode);
  inherited;
end;

const
  LightDefines: array [TLightDefine] of record
    Name: String;
    Hash: UInt32;
  end =
  ( (Name: 'LIGHT%d_TYPE_POSITIONAL'  ; Hash: 107; ),
    (Name: 'LIGHT%d_TYPE_SPOT'        ; Hash: 109; ),
    (Name: 'LIGHT%d_TYPE_ENVIRONMENT' ; Hash: 421; ),
    (Name: 'LIGHT%d_TYPE_PUNCTUAL'    ; Hash: 443; ),
    (Name: 'LIGHT%d_HAS_ATTENUATION'  ; Hash: 113; ),
    (Name: 'LIGHT%d_HAS_RADIUS'       ; Hash: 127; ),
    (Name: 'LIGHT%d_HAS_RADIUS_FALLOFF'; Hash: 151; ),
    (Name: 'LIGHT%d_HAS_AMBIENT'      ; Hash: 131; ),
    (Name: 'LIGHT%d_HAS_SPECULAR'     ; Hash: 137; ),
    (Name: 'LIGHT%d_HAS_BEAM_WIDTH'   ; Hash: 139; ),
    (Name: 'LIGHT%d_HAS_SPOT_EXPONENT'; Hash: 149; ),
    (Name: 'LIGHT%d_HAS_DIFFUSE_TEXTURE'; Hash: 157; ),
    (Name: 'LIGHT%d_HAS_SPECULAR_TEXTURE'; Hash: 163; ),
    (Name: 'LIGHT%d_HAS_IRRADIANCE_VOLUME'; Hash: 167; )
  );

{ Does the environment light use its irradiance volume
  (it needs a valid influence box). }
function EnvironmentLightHasIrradianceVolume(const EnvLight: TEnvironmentLightNode): Boolean;
var
  S: TVector3;
begin
  S := EnvLight.FdInfluenceSize.Value;
  Result := (EnvLight.FdIrradianceVolume.Value <> nil) and
    (S.X > 0) and (S.Y > 0) and (S.Z > 0);
end;

procedure TLightShader.Prepare(var Hash: TShaderCodeHash; const LightNumber: Cardinal);

  procedure Define(const D: TLightDefine);
  begin
    Assert(DefinesCount <= High(Defines), 'Too many light #defines, increase High(TLightShader.Defines)');
    Defines[DefinesCount] := D;
    Inc(DefinesCount);
    Hash.AddInteger(LightDefines[D].Hash * (LightNumber + 1));
  end;

begin
  DefinesCount := 0;
  Hash.AddInteger(101);

  if Node is TAbstractPositionalLightNode then
  begin
    Define(ldTypePositional);
    if Node is TSpotLightNode_1 then
    begin
      Define(ldTypeSpot);
      Define(ldHasSpotExponent);
    end else
    if Node is TSpotLightNode then
    begin
      Define(ldTypeSpot);
      Define(ldHasBeamWidth);
    end;

    if TAbstractPositionalLightNode(Node).HasAttenuation then
      Define(ldHasAttenuation);

    if TAbstractPositionalLightNode(Node).HasRadius then
    begin
      Define(ldHasRadius);
      if TAbstractPositionalLightNode(Node).HasRadiusFalloff then
        Define(ldHasRadiusFalloff);
    end;
  end;
  if Node.FdAmbientIntensity.Value <> 0 then
    Define(ldHasAmbient);
  if (Shader.Material is TPhongMaterialInfo) and
     (not TPhongMaterialInfo(Shader.Material).SpecularColor.IsPerfectlyZero) then
    Define(ldHasSpecular);
  if Node is TAbstractPunctualLightNode then
    Define(ldTypePunctual);
  if Node is TEnvironmentLightNode then
  begin
    Define(ldTypeEnvironment);
    if EnvironmentLightHasIrradianceVolume(TEnvironmentLightNode(Node)) then
      Define(ldHasIrradianceVolume)
    else
    if TEnvironmentLightNode(Node).FdDiffuseTexture.Value <> nil then
      Define(ldHasDiffuseTexture);
    if TEnvironmentLightNode(Node).FdSpecularTexture.Value <> nil then
      Define(ldHasSpecularTexture);
    { The light's textures are bound to the shader program when it is created
      (SetUniformsOnce), so shapes lit by different environment lights
      cannot share a shader program. }
    Hash.AddPointer(Node, LightNumber + 1);
  end;

  { The light's effects are part of the shader program.
    Their uniform values are set when the program is linked
    and when the Effect fields change, not before rendering each shape.
    So shapes lit by lights with different Effect nodes cannot share
    a shader program, even if the effects have the same code
    (but different uniform values). Hash.AddEffects accounts for this,
    by adding the Effect node references to the hash.

    We also pass the light number, because the effect code is plugged
    into the code of this specific light. Lights are numbered for each shape
    (after filtering e.g. by radius), so the same light (with the same Effect)
    may be 1st light for one shape, and 2nd light for another shape.
    These shapes cannot share a shader program. }
  Hash.AddEffects(Node.FdEffects, LightNumber + 1);
end;

function TLightShader.Code: TShaderSource;

  { Convert Defines list into a string of GLSL code. }
  function DefinesStr: String;
  var
    I: Integer;
  begin
    Result := '';
    for I := 0 to DefinesCount - 1 do
      Result := Result + '#define ' + Format(LightDefines[Defines[I]].Name, [Number]) + NL;
  end;

const
  TemplateLight: array [TLightingModel] of String = (
    {$I lighting_model_phong_add_light.glsl.inc},
    {$I lighting_model_physical_add_light.glsl.inc},
    {$I lighting_model_unlit_add_light.glsl.inc}
  );
var
  LightShader: String;
  LightingStage: TShaderType;
begin
  if FCode = nil then
  begin
    FCode := TShaderSource.Create;

    LightShader := TemplateLight[LightingModel];
    LightShader := StringReplace(LightShader,
      '<Light>', IntToStr(Number), [rfReplaceAll]);

    if Shader.PhongShading then
      LightingStage := stFragment
    else
      LightingStage := stVertex;
    FCode[LightingStage].Add(DefinesStr + LightShader);

    if Node <> nil then
      Shader.EffectsGenerateCode(Node.FdEffects, FCode, false, Number);
  end;

  Result := FCode;
end;

procedure TLightShader.SetUniformsOnce(AProgram: TX3DShaderProgram);

  procedure SetEnvironmentLightUniforms(const EnvLight: TEnvironmentLightNode);
  begin
    { Same conditions as the defines in Prepare. }
    if EnvironmentLightHasIrradianceVolume(EnvLight) then
      AProgram.AddUniformTexture(EnvLight.FdIrradianceVolume,
        Format('castle_LightSource%dIrradianceVolume', [Number]))
    else
    if EnvLight.FdDiffuseTexture.Value <> nil then
      AProgram.AddUniformTexture(EnvLight.FdDiffuseTexture,
        Format('castle_LightSource%dDiffuseTexture', [Number]));
    if EnvLight.FdSpecularTexture.Value <> nil then
      AProgram.AddUniformTexture(EnvLight.FdSpecularTexture,
        Format('castle_LightSource%dSpecularTexture', [Number]));
  end;

begin
  if Node is TEnvironmentLightNode then
    SetEnvironmentLightUniforms(TEnvironmentLightNode(Node));
end;

{ The uniforms of a light's effects with TEffectNode.SharedUniforms: the
  program is shared by effects with equal code (and equal uniform names and
  types), the values are this light's effect's, set every time a shape is
  rendered. Their uniform names are not per light: when several lights
  have effects with a uniform of the same name, its value is the one of the
  first light (so lights with equal effect code should give it equal
  values, e.g. the same texture). }
procedure SetLightSharedEffectUniforms(const Node: TAbstractLightNode;
  const AProgram: TX3DShaderProgram);

  function HasShapeTexture(const Name: String): Boolean;
  var
    I: Integer;
  begin
    for I := 0 to AProgram.ShapeTextures.Count - 1 do
      if AProgram.ShapeTextures[I].X3DName = Name then
        Exit(true);
    Result := false;
  end;

var
  I, J: Integer;
  Effect: TEffectNode;
  Field: TX3DField;
begin
  for I := 0 to Node.FdEffects.Count - 1 do
    if (Node.FdEffects[I] is TEffectNode) and
       TEffectNode(Node.FdEffects[I]).SharedUniforms and
       TEffectNode(Node.FdEffects[I]).FdEnabled.Value and
       (Node.FdEffects[I].InterfaceDeclarations <> nil) then
    begin
      Effect := TEffectNode(Node.FdEffects[I]);
      for J := 0 to Effect.InterfaceDeclarations.Count - 1 do
      begin
        Field := Effect.InterfaceDeclarations[J].Field;
        if Field = nil then
          Continue;
        if (Field is TSFNode) or (Field is TMFNode) then
        begin
          { bound by TX3DGLSLProgram.SetupUniforms, after this }
          if not HasShapeTexture(Field.X3DName) then
            AProgram.ShapeTextures.Add(Field);
        end else
          AProgram.SetUniformFromField(Field.X3DName, Field,
            UniformMissingFromNode(Effect), false);
      end;
    end;
end;

procedure TLightShader.SetDynamicUniforms(AProgram: TX3DShaderProgram);

  { Pass the light node's custom fields as uniforms with the light number.
    They are per-light values of the light's effects, which may be shared
    by many lights (then one shader program serves them all). }
  procedure SetCustomFieldUniforms(const Uniforms: TLightUniforms);
  var
    I: Integer;
    Field: TX3DField;
  begin
    for I := 0 to Node.InterfaceDeclarations.Count - 1 do
    begin
      Field := Node.InterfaceDeclarations[I].Field;
      { Events have no value. }
      if Field <> nil then
        Uniforms.SetCustomFieldUniform(AProgram, Field, I);
    end;
  end;

  { Environment light: the transformation from eye space to the light's
    local space (where its cube maps and influence box are),
    and the influence box for the irradiance volume. }
  procedure SetEnvironmentLightDynamicUniforms(const EnvLight: TEnvironmentLightNode;
    const Uniforms: TLightUniforms);
  var
    LightToEye, EyeToLight: TMatrix4;
  begin
    if Light^.WorldCoordinates then
      LightToEye := RenderingCamera.Matrix * Light^.Transform
    else
      LightToEye := Shader.SceneModelView * Light^.Transform;
    if not LightToEye.TryInverse(EyeToLight) then
      EyeToLight := TMatrix4.Identity;
    Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceEyeToLight, Uniforms.EyeToLight, EyeToLight);
    if EnvironmentLightHasIrradianceVolume(EnvLight) then
    begin
      Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceInfluenceMin, Uniforms.InfluenceMin,
        EnvLight.FdInfluenceCenter.Value - EnvLight.FdInfluenceSize.Value / 2);
      Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceInfluenceSize, Uniforms.InfluenceSize,
        EnvLight.FdInfluenceSize.Value);
    end;
  end;

var
  Uniforms: TLightUniforms;
  Color3, AmbientColor3: TVector3;
  Position: TVector4;
  LiPos: TAbstractPositionalLightNode;
  LiSpot1: TSpotLightNode_1;
  LiSpot: TSpotLightNode;
  LightToEyeSpace: PMatrix4;
begin
  while Number >= AProgram.FLightUniformsList.Count do
  begin
    Uniforms := TLightUniforms.Create;
    Uniforms.Number := AProgram.FLightUniformsList.Count;
    Uniforms.ShaderProgram := AProgram;
    Uniforms.FindUniforms;
    AProgram.FLightUniformsList.Add(Uniforms);
  end;
  Uniforms := AProgram.FLightUniformsList[Number];

  { calculate Color3 = light color * light intensity }
  Color3 := Node.FdColor.Value * Node.FdIntensity.Value;

  { calculate AmbientColor3 = light color * light ambient intensity }
  AmbientColor3 := Node.FdColor.Value * Node.FdAmbientIntensity.Value;

  if ZeroContribution then
  begin
    Color3 := TVector3.Zero;
    AmbientColor3 := TVector3.Zero;
  end;

  if Node is TAbstractPunctualLightNode then
  begin
    if Light^.WorldCoordinates then
      LightToEyeSpace := @RenderingCamera.Matrix
    else
      LightToEyeSpace := @Shader.SceneModelView;

    { This is incorrect, at least on Linux x86_64 and Darwin x86_64
      (works OK on Darwin i386), with FPC 3.0.2.
      Possibly TGenericMatrix4.Multiply has then equal addresses
      for Result and argument, although I didn't manage to "catch it red-handed"
      (it seems that merely adding a check to TGenericMatrix4.Multiply
      about it, disables this optimization, so everything is OK then). }
    // Position := Light^.Position;
    // Position := LightToEyeSpace^ * Position;
    Position := LightToEyeSpace^ * Light^.Position;

    { Note that we cut off last component of Node.Position,
      we don't need it. #defines tell the shader whether we deal with directional
      or positional light. }
    Uniforms.SetUniform(Uniforms.UniformCastle_LightSourcePosition,
      Uniforms.Position, Position.XYZ);

    if Node is TAbstractPositionalLightNode then
    begin
      LiPos := TAbstractPositionalLightNode(Node);

      if LiPos.HasRadius then
      begin
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceRadius, Uniforms.Radius,
          Approximate3DScale(LightToEyeSpace^) * Light^.Radius);
      end;

      if LiPos is TSpotLightNode_1 then
      begin
        LiSpot1 := TSpotLightNode_1(Node);
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotCosCutoff, Uniforms.SpotCosCutoff,
          LiSpot1.SpotCosCutoff);
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotDirection, Uniforms.SpotDirection,
          LightToEyeSpace^.MultDirection(Light^.Direction));
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotExponent, Uniforms.SpotExponent,
          LiSpot1.SpotExponent);
      end else
      if LiPos is TSpotLightNode then
      begin
        LiSpot := TSpotLightNode(Node);
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotCosCutoff, Uniforms.SpotCosCutoff,
          LiSpot.SpotCosCutoff);
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotDirection, Uniforms.SpotDirection,
          LightToEyeSpace^.MultDirection(Light^.Direction));
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceBeamWidth, Uniforms.SpotBeamWidth,
          LiSpot.FdBeamWidth.Value);
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceSpotCutoff, Uniforms.SpotCutoff,
          LiSpot.FdCutOffAngle.Value);
      end;

      if LiPos.HasAttenuation then
        Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceAttenuation, Uniforms.Attenuation,
          LiPos.FdAttenuation.Value);
    end;
  end;

  if Node is TEnvironmentLightNode then
    SetEnvironmentLightDynamicUniforms(TEnvironmentLightNode(Node), Uniforms);

  if Node.FdAmbientIntensity.Value <> 0 then
    Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceAmbientColor, Uniforms.AmbientColor, AmbientColor3);

  Uniforms.SetUniform(Uniforms.UniformCastle_LightSourceColor, Uniforms.Color, Color3);

  if (Node.InterfaceDeclarations <> nil) and
     (Node.InterfaceDeclarations.Count <> 0) then
    SetCustomFieldUniforms(Uniforms);

  SetLightSharedEffectUniforms(Node, AProgram);
end;

{ TLightShaders -------------------------------------------------------------- }

function TLightShaders.Find(const Node: TAbstractLightNode; out Shader: TLightShader): boolean;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Node = Node then
    begin
      Shader := Items[I];
      Exit(true);
    end;
  Shader := nil;
  Result := false;
end;

{$endif read_implementation}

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

{ Batched GPU Billboard, Velocity-Aligned Spark & Trail-Ribbon Vertex Streamer
  for Niagara Modular Emitter Stacks (Unreal Engine 5.5
  @code(UNiagaraSpriteRendererProperties) & @code(UNiagaraRibbonRendererProperties)
  parity, Phase 408).

  Upgrades @link(TCastleNiagaraSystem) from individual transient preview boxes
  into a single-draw-call hardware-accelerated X3D @link(TCastleScene)
  (@code(TShapeNode) + @code(TIndexedTriangleSetNode)) streaming dynamic VBOs:
  @unorderedList(
    @item(@bold(Camera-Facing Billboards): Orthonormal camera Right/Up sprite
      quads with SubUV flipbook frame slicing and soft radial glow shader.)
    @item(@bold(Velocity-Aligned Ballistic Sparks): Anisotropic motion-stretched
      quads oriented along @code(Particle.Velocity) cross view vector.)
    @item(@bold(Continuous Multi-Particle Trail Ribbons): Per-particle ring-buffer
      position history triangulated into camera-facing mitered triangle strips
      with smooth tail opacity & width taper in 1 draw call.)
  ) }
unit ToolGpuNiagaraRenderer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math,
  CastleVectors, CastleBoxes, CastleColors, CastleTransform, CastleUIControls,
  CastleViewport, CastleScene, CastleRenderOptions, CastleUtils,
  X3DNodes, X3DFields,
  CastleNiagaraStack, ToolNiagaraStack;

type
  { UE 5.5 Niagara Renderer module binding mode. }
  TGpuNiagaraRenderMode = (
    gnrmCameraFacingSprites,
    gnrmVelocityAlignedSparks,
    gnrmContinuousTrailRibbons
  );

  { Telemetry snapshot emitted after streaming a Niagara frame to GPU VBOs. }
  TNiagaraGpuStreamReport = record
    TargetSceneName: String;
    SystemName: String;
    Preset: TNiagaraSystemPreset;
    RenderMode: TGpuNiagaraRenderMode;
    ActiveParticles: Integer;
    SubSparkParticles: Integer;
    RibbonSegmentsEmitted: Integer;
    VerticesStreamed: Integer;
    TrianglesStreamed: Integer;
    NaiveBoxDrawCalls: Integer;
    GpuBatchedDrawCalls: Integer;
    DrawCallReductionPercent: Single;
    DynamicVboBytes: Int64;
    SubUvGridDim: Integer;
    VelocityStretchFactor: Single;
    EmissiveGain: Single;
    FrameStreamCount: Integer;
    ShaderCompileCount: Integer;
  end;

  { Per-particle circular trail history slot for UNiagaraRibbonRendererProperties. }
  TNiagaraRibbonTrailSlot = record
    LastParticleAge: Single;
    PointCount: Integer;
    Points: array[0..9] of TVector3;
    Colors: array[0..9] of TVector4;
    Widths: array[0..9] of Single;
  end;
  TNiagaraRibbonTrailSlotArray = array of TNiagaraRibbonTrailSlot;

  { Live GPU VBO & GLSL Effect handle bound to a TCastleNiagaraSystem + TCastleScene. }
  TGpuNiagaraRendererHandle = class
  private
    FSystem: TCastleNiagaraSystem;
    FTargetScene: TCastleScene;
    FShapeNode: TShapeNode;
    FItsNode: TIndexedTriangleSetNode;
    FCoordNode: TCoordinateNode;
    FColorNode: TColorRGBANode;
    FTexCoordNode: TTextureCoordinateNode;
    FAttrParams: TFloatVertexAttributeNode;
    FEffectNode: TEffectNode;
    FFieldTimeSec: TSFFloat;
    FFieldEmissiveGain: TSFFloat;
    FFieldIsRibbon: TSFFloat;

    FRenderMode: TGpuNiagaraRenderMode;
    FSubUvGridDim: Integer;
    FVelocityStretchFactor: Single;
    FEmissiveGain: Single;
    FFrameStreamCount: Integer;
    FShaderCompileCount: Integer;
    FTrailSlots: TNiagaraRibbonTrailSlotArray;
  public
    constructor Create;
    procedure ResetRibbonHistory;

    property System: TCastleNiagaraSystem read FSystem;
    property TargetScene: TCastleScene read FTargetScene;
    property RenderMode: TGpuNiagaraRenderMode read FRenderMode write FRenderMode;
    property SubUvGridDim: Integer read FSubUvGridDim write FSubUvGridDim;
    property VelocityStretchFactor: Single read FVelocityStretchFactor write FVelocityStretchFactor;
    property EmissiveGain: Single read FEmissiveGain write FEmissiveGain;
    property FrameStreamCount: Integer read FFrameStreamCount;
    property ShaderCompileCount: Integer read FShaderCompileCount;
    property TrailSlots: TNiagaraRibbonTrailSlotArray read FTrailSlots;
  end;

  { Stateless builder & per-frame dynamic VBO streamer for Niagara VFX. }
  TGpuNiagaraBatchStreamer = class
  public
    const
      BytesPerNiagaraVertex = 48; // vec3 Pos (12) + vec4 RGBA (16) + vec2 UV (8) + vec3 Params (12)
      MaxRibbonTrailPoints = 10;

    class function RenderModeTitle(const AMode: TGpuNiagaraRenderMode): String; static;
    class function PresetTitle(const APreset: TNiagaraSystemPreset): String; static;

    { Compute SubUV flipbook tile UV bounds [U0, V0, U1, V1] for NormalizedAge in [0..1]. }
    class procedure ComputeSubUvRect(const ANormAge: Single; const AGridDim: Integer;
      out OutU0, OutV0, OutU1, OutV1: Single; out OutFrameIndex: Integer); static;

    { Attach the single-draw GPU Niagara X3D TShapeNode + TEffectNode to AScene. }
    class procedure BindNiagaraSystemToGpuScene(
      const ASystem: TCastleNiagaraSystem;
      const AScene: TCastleScene;
      const AHandle: TGpuNiagaraRendererHandle;
      const AMode: TGpuNiagaraRenderMode); static;

    { Stream the current live particle pool of AHandle.System into GPU VBOs
      without recompiling shaders. }
    class function StreamNiagaraFrameToGpu(
      const AHandle: TGpuNiagaraRendererHandle;
      const ACameraPos, ACameraUp: TVector3;
      out OutReport: TNiagaraGpuStreamReport): Boolean; static;

    { Spawn or update a live Niagara emitter + GPU batch scene inside ADesignRoot,
      pre-warm simulation steps so active particles/ribbons are immediately visible,
      and stream the resulting VBO. }
    class function SpawnGpuNiagaraShowcaseInDesign(
      const ADesignRoot, AOwner: TComponent;
      const APreset: TNiagaraSystemPreset;
      const AMode: TGpuNiagaraRenderMode;
      const ASubUvGridDim: Integer;
      const AWarmupSteps: Integer;
      const AHandle: TGpuNiagaraRendererHandle;
      out OutReport: TNiagaraGpuStreamReport): TCastleScene; static;

    class function BuildMarkdownReport(const AReport: TNiagaraGpuStreamReport;
      const AHandle: TGpuNiagaraRendererHandle): String; static;
  end;

implementation

function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
var
  I: Integer;
  UI: TCastleUserInterface;
begin
  Result := nil;
  if ADesignRoot = nil then Exit;
  if ADesignRoot is TCastleTransform then
    Exit(TCastleTransform(ADesignRoot));
  if ADesignRoot is TCastleViewport then
    Exit(TCastleViewport(ADesignRoot).Items);
  if ADesignRoot is TCastleUserInterface then
  begin
    UI := TCastleUserInterface(ADesignRoot);
    for I := 0 to UI.ControlsCount - 1 do
    begin
      Result := ResolveWorldRoot(UI.Controls[I]);
      if Result <> nil then Exit;
    end;
  end;
end;

{ TGpuNiagaraRendererHandle -------------------------------------------------- }

constructor TGpuNiagaraRendererHandle.Create;
begin
  inherited Create;
  FRenderMode := gnrmCameraFacingSprites;
  FSubUvGridDim := 2;
  FVelocityStretchFactor := 0.22;
  FEmissiveGain := 1.65;
end;

procedure TGpuNiagaraRendererHandle.ResetRibbonHistory;
var
  I: Integer;
begin
  for I := 0 to High(FTrailSlots) do
  begin
    FTrailSlots[I].LastParticleAge := -1.0;
    FTrailSlots[I].PointCount := 0;
  end;
end;

{ TGpuNiagaraBatchStreamer --------------------------------------------------- }

class function TGpuNiagaraBatchStreamer.RenderModeTitle(
  const AMode: TGpuNiagaraRenderMode): String;
begin
  case AMode of
    gnrmCameraFacingSprites:   Result := 'UNiagaraSpriteRenderer (Camera-Facing Billboards)';
    gnrmVelocityAlignedSparks: Result := 'UNiagaraSpriteRenderer (Velocity-Aligned Sparks)';
    gnrmContinuousTrailRibbons:Result := 'UNiagaraRibbonRenderer (Mitered Multi-Trail Strip)';
  end;
end;

class function TGpuNiagaraBatchStreamer.PresetTitle(
  const APreset: TNiagaraSystemPreset): String;
begin
  case APreset of
    nspCustom:                    Result := 'Custom Modular Stack';
    nspArcaneVortexPortal:        Result := 'Arcane Vortex Portal';
    nspAnvilSparksCollisionBurst: Result := 'Anvil Sparks + Floor Bounce Burst';
    nspCampfireEmberColumn:       Result := 'Campfire Rising Ember Column';
  end;
end;

class procedure TGpuNiagaraBatchStreamer.ComputeSubUvRect(
  const ANormAge: Single; const AGridDim: Integer;
  out OutU0, OutV0, OutU1, OutV1: Single; out OutFrameIndex: Integer);
var
  Dim, TotalFrames, Col, Row: Integer;
  StepUV: Single;
begin
  Dim := Max(1, AGridDim);
  TotalFrames := Dim * Dim;
  OutFrameIndex := EnsureRange(Trunc(EnsureRange(ANormAge, 0.0, 0.9999) * TotalFrames),
    0, TotalFrames - 1);
  Col := OutFrameIndex mod Dim;
  Row := OutFrameIndex div Dim;
  StepUV := 1.0 / Dim;
  OutU0 := Col * StepUV;
  OutU1 := (Col + 1) * StepUV;
  { Top-to-bottom row addressing }
  OutV1 := 1.0 - Row * StepUV;
  OutV0 := 1.0 - (Row + 1) * StepUV;
end;

class procedure TGpuNiagaraBatchStreamer.BindNiagaraSystemToGpuScene(
  const ASystem: TCastleNiagaraSystem;
  const AScene: TCastleScene;
  const AHandle: TGpuNiagaraRendererHandle;
  const AMode: TGpuNiagaraRenderMode);
var
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  Its: TIndexedTriangleSetNode;
  Eff: TEffectNode;
  VertPart, FragPart: TEffectPartNode;
begin
  if (ASystem = nil) or (AScene = nil) or (AHandle = nil) then Exit;

  { Suppress naive CPU per-particle TCastleBox transforms }
  ASystem.ShowPreviewSprites := False;

  AHandle.FSystem := ASystem;
  AHandle.FTargetScene := AScene;
  AHandle.FRenderMode := AMode;
  SetLength(AHandle.FTrailSlots, Max(32, ASystem.MaxParticles));
  AHandle.ResetRibbonHistory;

  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Shape.BBox := Box3D(Vector3(-8, -2, -8), Vector3(8, 10, 8));
  AHandle.FShapeNode := Shape;

  App := TAppearanceNode.Create;
  App.AlphaMode := amBlend;
  Mat := TUnlitMaterialNode.Create;
  Mat.EmissiveColor := Vector3(1.0, 1.0, 1.0);
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  AHandle.FItsNode := Its;

  AHandle.FCoordNode := TCoordinateNode.Create;
  AHandle.FColorNode := TColorRGBANode.Create;
  AHandle.FTexCoordNode := TTextureCoordinateNode.Create;
  AHandle.FAttrParams := TFloatVertexAttributeNode.Create;
  AHandle.FAttrParams.NameField := 'a_niagara_params';
  AHandle.FAttrParams.NumComponents := 4;

  Its.Coord := AHandle.FCoordNode;
  Its.Color := AHandle.FColorNode;
  Its.TexCoord := AHandle.FTexCoordNode;
  Its.SetAttrib([AHandle.FAttrParams]);
  Shape.Geometry := Its;

  { Soft-Particle Radial Glow & Flipbook / Ribbon Plasma GLSL Shader }
  Eff := TEffectNode.Create;
  Eff.Language := slGLSL;
  Eff.Enabled := True;
  Eff.UniformMissing := umIgnore;

  AHandle.FFieldTimeSec := TSFFloat.Create(Eff, True, 'u_niagara_time', 0.0);
  Eff.AddCustomField(AHandle.FFieldTimeSec);
  AHandle.FFieldEmissiveGain := TSFFloat.Create(Eff, True, 'u_emissive_gain', AHandle.FEmissiveGain);
  Eff.AddCustomField(AHandle.FFieldEmissiveGain);
  AHandle.FFieldIsRibbon := TSFFloat.Create(Eff, True, 'u_is_ribbon',
    IfThen(AMode = gnrmContinuousTrailRibbons, 1.0, 0.0));
  Eff.AddCustomField(AHandle.FFieldIsRibbon);

  VertPart := TEffectPartNode.Create;
  VertPart.ShaderType := stVertex;
  VertPart.Contents :=
    '/* UE5 Niagara GPU Sprite & Ribbon Dynamic VBO Vertex Stage */' + LineEnding +
    'attribute vec4 a_niagara_params;' + LineEnding +
    'varying vec4 v_niagara_params;' + LineEnding +
    'void PLUG_vertex_object_space(const in vec4 vertex_object, const in vec3 normal_object)' + LineEnding +
    '{' + LineEnding +
    '  v_niagara_params = a_niagara_params;' + LineEnding +
    '}';

  FragPart := TEffectPartNode.Create;
  FragPart.ShaderType := stFragment;
  FragPart.Contents :=
    '/* UE5 Niagara Soft-Particle Radial Core & Ribbon Edge Falloff Shader */' + LineEnding +
    'uniform float u_niagara_time;' + LineEnding +
    'uniform float u_emissive_gain;' + LineEnding +
    'uniform float u_is_ribbon;' + LineEnding +
    'varying vec4 v_niagara_params;' + LineEnding +
    'void PLUG_main_texture_apply(inout vec4 fragment_color, const in vec3 normal)' + LineEnding +
    '{' + LineEnding +
    '  vec2 localUv = v_niagara_params.xy;' + LineEnding +
    '  if (u_is_ribbon > 0.5) {' + LineEnding +
    '    float edge = 1.0 - abs(localUv.y * 2.0 - 1.0);' + LineEnding +
    '    float core = pow(clamp(edge, 0.0, 1.0), 1.35);' + LineEnding +
    '    float pulse = 0.88 + 0.12 * sin(u_niagara_time * 6.0 - localUv.x * 9.0);' + LineEnding +
    '    fragment_color.rgb *= (u_emissive_gain * (0.65 + 0.75 * core) * pulse);' + LineEnding +
    '    fragment_color.a *= core;' + LineEnding +
    '  } else {' + LineEnding +
    '    vec2 d = localUv * 2.0 - vec2(1.0);' + LineEnding +
    '    float r2 = dot(d, d);' + LineEnding +
    '    if (r2 > 1.0) discard;' + LineEnding +
    '    float falloff = pow(1.0 - r2, 1.65);' + LineEnding +
    '    float hotCore = exp(-r2 * 4.5) * 0.65;' + LineEnding +
    '    fragment_color.rgb = fragment_color.rgb * u_emissive_gain + vec3(hotCore);' + LineEnding +
    '    fragment_color.a *= falloff;' + LineEnding +
    '  }' + LineEnding +
    '}';

  Eff.SetParts([VertPart, FragPart]);
  AHandle.FEffectNode := Eff;
  Inc(AHandle.FShaderCompileCount);

  Root.AddChildren(Shape);
  Root.AddChildren(Eff);
  AScene.Load(Root, True);
end;

class function TGpuNiagaraBatchStreamer.StreamNiagaraFrameToGpu(
  const AHandle: TGpuNiagaraRendererHandle;
  const ACameraPos, ACameraUp: TVector3;
  out OutReport: TNiagaraGpuStreamReport): Boolean;
var
  Parts: TNiagaraParticleArray;
  PosList: TVector3List;
  ColList: TVector4List;
  UvList: TVector2List;
  ParamFloats: TSingleList;
  IdxList: TInt32List;
  TotalBox: TBox3D;
  SafeUp, ViewDir, AxisRight, AxisUp, VelDir, SegTangent, SegSide: TVector3;
  HalfW, HalfL, U0, V0, U1, V1, SegFrac, AlphaFade, WidthScale: Single;
  I, K, SubFrame, BaseV, ActiveCnt, SubSparkCnt, SegCnt, NeedSlots: Integer;
  P: TNiagaraParticle;
  Slot: ^TNiagaraRibbonTrailSlot;
  PtA, PtB: TVector3;
  ColRgba: TVector4;

  procedure PushVertex(const APos: TVector3; const ACol: TVector4;
    const ATexUV, ALocalQuadUV: TVector2; const ANormAge, ASubFrame: Single);
  var
    VI: Integer;
  begin
    VI := PosList.Count;
    PosList.Add(APos);
    ColList.Add(ACol);
    UvList.Add(ATexUV);
    ParamFloats.Add(ALocalQuadUV.X);
    ParamFloats.Add(ALocalQuadUV.Y);
    ParamFloats.Add(ANormAge);
    ParamFloats.Add(ASubFrame);
    if VI = 0 then
      TotalBox := Box3D(APos - Vector3(0.2, 0.2, 0.2), APos + Vector3(0.2, 0.2, 0.2))
    else
      TotalBox.Include(APos);
  end;

  procedure PushQuadIndices(const V0Idx: Int32);
  begin
    IdxList.Add(V0Idx + 0);
    IdxList.Add(V0Idx + 1);
    IdxList.Add(V0Idx + 2);
    IdxList.Add(V0Idx + 0);
    IdxList.Add(V0Idx + 2);
    IdxList.Add(V0Idx + 3);
  end;

begin
  Result := False;
  OutReport := Default(TNiagaraGpuStreamReport);
  if (AHandle = nil) or (AHandle.FSystem = nil) or (AHandle.FItsNode = nil) then
    Exit;

  Parts := AHandle.FSystem.Particles;
  NeedSlots := Max(Length(AHandle.FTrailSlots), Length(Parts));
  if Length(AHandle.FTrailSlots) < NeedSlots then
    SetLength(AHandle.FTrailSlots, NeedSlots);

  PosList := AHandle.FCoordNode.FdPoint.Items;
  ColList := AHandle.FColorNode.FdColor.Items;
  UvList := AHandle.FTexCoordNode.FdPoint.Items;
  ParamFloats := AHandle.FAttrParams.FdValue.Items;
  IdxList := AHandle.FItsNode.FdIndex.Items;

  PosList.Clear;
  ColList.Clear;
  UvList.Clear;
  ParamFloats.Clear;
  IdxList.Clear;
  TotalBox := Box3D(Vector3(-2, -1, -2), Vector3(2, 4, 2));

  SafeUp := ACameraUp;
  if SafeUp.LengthSqr < 1e-4 then
    SafeUp := Vector3(0, 1, 0)
  else
    SafeUp := SafeUp.Normalize;

  ActiveCnt := 0;
  SubSparkCnt := 0;
  SegCnt := 0;

  for I := 0 to High(Parts) do
  begin
    P := Parts[I];
    Slot := @AHandle.FTrailSlots[I];

    if not P.Alive then
    begin
      Slot^.PointCount := 0;
      Slot^.LastParticleAge := -1.0;
      Continue;
    end;

    Inc(ActiveCnt);
    if P.IsSubSpark then
      Inc(SubSparkCnt);

    ComputeSubUvRect(P.NormalizedAge, AHandle.FSubUvGridDim, U0, V0, U1, V1, SubFrame);
    HalfW := Max(0.035, P.CurrentSize * 0.5);

    case AHandle.FRenderMode of
      gnrmCameraFacingSprites:
        begin
          ViewDir := ACameraPos - P.Position;
          if ViewDir.LengthSqr < 1e-5 then
            ViewDir := Vector3(0, 0, 1)
          else
            ViewDir := ViewDir.Normalize;

          AxisRight := TVector3.CrossProduct(SafeUp, ViewDir);
          if AxisRight.LengthSqr < 1e-5 then
            AxisRight := Vector3(1, 0, 0)
          else
            AxisRight := AxisRight.Normalize;
          AxisUp := TVector3.CrossProduct(ViewDir, AxisRight).Normalize;

          BaseV := PosList.Count;
          PushVertex(P.Position - AxisRight * HalfW - AxisUp * HalfW, P.ColorRGBA,
            Vector2(U0, V0), Vector2(0, 0), P.NormalizedAge, SubFrame);
          PushVertex(P.Position + AxisRight * HalfW - AxisUp * HalfW, P.ColorRGBA,
            Vector2(U1, V0), Vector2(1, 0), P.NormalizedAge, SubFrame);
          PushVertex(P.Position + AxisRight * HalfW + AxisUp * HalfW, P.ColorRGBA,
            Vector2(U1, V1), Vector2(1, 1), P.NormalizedAge, SubFrame);
          PushVertex(P.Position - AxisRight * HalfW + AxisUp * HalfW, P.ColorRGBA,
            Vector2(U0, V1), Vector2(0, 1), P.NormalizedAge, SubFrame);
          PushQuadIndices(BaseV);
        end;

      gnrmVelocityAlignedSparks:
        begin
          ViewDir := ACameraPos - P.Position;
          if ViewDir.LengthSqr < 1e-5 then
            ViewDir := Vector3(0, 0, 1)
          else
            ViewDir := ViewDir.Normalize;

          if P.Velocity.LengthSqr > 1e-4 then
            VelDir := P.Velocity.Normalize
          else
            VelDir := SafeUp;

          AxisRight := TVector3.CrossProduct(VelDir, ViewDir);
          if AxisRight.LengthSqr < 1e-5 then
            AxisRight := Vector3(1, 0, 0)
          else
            AxisRight := AxisRight.Normalize;

          HalfL := HalfW * (1.25 + P.Velocity.Length * Max(0.02, AHandle.FVelocityStretchFactor));
          BaseV := PosList.Count;
          PushVertex(P.Position - AxisRight * HalfW - VelDir * HalfL, P.ColorRGBA,
            Vector2(U0, V0), Vector2(0, 0), P.NormalizedAge, SubFrame);
          PushVertex(P.Position + AxisRight * HalfW - VelDir * HalfL, P.ColorRGBA,
            Vector2(U1, V0), Vector2(1, 0), P.NormalizedAge, SubFrame);
          PushVertex(P.Position + AxisRight * HalfW + VelDir * HalfL, P.ColorRGBA,
            Vector2(U1, V1), Vector2(1, 1), P.NormalizedAge, SubFrame);
          PushVertex(P.Position - AxisRight * HalfW + VelDir * HalfL, P.ColorRGBA,
            Vector2(U0, V1), Vector2(0, 1), P.NormalizedAge, SubFrame);
          PushQuadIndices(BaseV);
        end;

      gnrmContinuousTrailRibbons:
        begin
          { Reset slot if particle respawned (AgeSec wrapped below LastParticleAge) }
          if (Slot^.LastParticleAge < 0.0) or (P.AgeSec + 1e-4 < Slot^.LastParticleAge) then
            Slot^.PointCount := 0;

          { Shift history down and push latest head sample at index 0 }
          if (Slot^.PointCount = 0) or
             (PointsDistanceSqr(Slot^.Points[0], P.Position) > Sqr(0.025)) then
          begin
            for K := Min(MaxRibbonTrailPoints - 1, Slot^.PointCount) downto 1 do
            begin
              Slot^.Points[K] := Slot^.Points[K - 1];
              Slot^.Colors[K] := Slot^.Colors[K - 1];
              Slot^.Widths[K] := Slot^.Widths[K - 1];
            end;
            Slot^.Points[0] := P.Position;
            Slot^.Colors[0] := P.ColorRGBA;
            Slot^.Widths[0] := Max(0.04, P.CurrentSize * 0.45);
            Slot^.PointCount := Min(MaxRibbonTrailPoints, Slot^.PointCount + 1);
          end else
          begin
            Slot^.Points[0] := P.Position;
            Slot^.Colors[0] := P.ColorRGBA;
          end;
          Slot^.LastParticleAge := P.AgeSec;

          if Slot^.PointCount >= 2 then
          begin
            BaseV := PosList.Count;
            for K := 0 to Slot^.PointCount - 1 do
            begin
              if K = 0 then
              begin
                PtA := Slot^.Points[0];
                PtB := Slot^.Points[1];
              end else
              begin
                PtA := Slot^.Points[K - 1];
                PtB := Slot^.Points[K];
              end;
              SegTangent := PtA - PtB;
              if SegTangent.LengthSqr < 1e-6 then
                SegTangent := SafeUp
              else
                SegTangent := SegTangent.Normalize;

              ViewDir := ACameraPos - Slot^.Points[K];
              if ViewDir.LengthSqr < 1e-5 then
                ViewDir := Vector3(0, 0, 1)
              else
                ViewDir := ViewDir.Normalize;

              SegSide := TVector3.CrossProduct(SegTangent, ViewDir);
              if SegSide.LengthSqr < 1e-5 then
                SegSide := Vector3(1, 0, 0)
              else
                SegSide := SegSide.Normalize;

              SegFrac := K / Max(1, Slot^.PointCount - 1);
              AlphaFade := 1.0 - SegFrac * 0.88;
              WidthScale := 1.0 - SegFrac * 0.72;
              ColRgba := Vector4(
                Slot^.Colors[K].X,
                Slot^.Colors[K].Y,
                Slot^.Colors[K].Z,
                Slot^.Colors[K].W * AlphaFade);

              PushVertex(Slot^.Points[K] - SegSide * (Slot^.Widths[K] * WidthScale),
                ColRgba, Vector2(SegFrac, 0.0), Vector2(SegFrac, 0.0), P.NormalizedAge, SubFrame);
              PushVertex(Slot^.Points[K] + SegSide * (Slot^.Widths[K] * WidthScale),
                ColRgba, Vector2(SegFrac, 1.0), Vector2(SegFrac, 1.0), P.NormalizedAge, SubFrame);

              if K > 0 then
              begin
                IdxList.Add(BaseV + (K - 1) * 2 + 0);
                IdxList.Add(BaseV + (K - 1) * 2 + 1);
                IdxList.Add(BaseV + K * 2 + 1);
                IdxList.Add(BaseV + (K - 1) * 2 + 0);
                IdxList.Add(BaseV + K * 2 + 1);
                IdxList.Add(BaseV + K * 2 + 0);
                Inc(SegCnt);
              end;
            end;
          end;
        end;
    end;
  end;

  AHandle.FCoordNode.FdPoint.Changed;
  AHandle.FColorNode.FdColor.Changed;
  AHandle.FTexCoordNode.FdPoint.Changed;
  AHandle.FAttrParams.FdValue.Changed;
  AHandle.FItsNode.FdIndex.Changed;
  if AHandle.FShapeNode <> nil then
    AHandle.FShapeNode.BBox := TotalBox;

  if AHandle.FFieldTimeSec <> nil then
    AHandle.FFieldTimeSec.Send(AHandle.FSystem.EmitterAgeSec);
  if AHandle.FFieldEmissiveGain <> nil then
    AHandle.FFieldEmissiveGain.Send(AHandle.FEmissiveGain);
  if AHandle.FFieldIsRibbon <> nil then
    AHandle.FFieldIsRibbon.Send(IfThen(AHandle.FRenderMode = gnrmContinuousTrailRibbons, 1.0, 0.0));

  Inc(AHandle.FFrameStreamCount);

  if AHandle.FTargetScene <> nil then
    OutReport.TargetSceneName := AHandle.FTargetScene.Name
  else
    OutReport.TargetSceneName := 'Niagara_GpuVboScene';
  OutReport.SystemName := AHandle.FSystem.Name;
  OutReport.Preset := AHandle.FSystem.Preset;
  OutReport.RenderMode := AHandle.FRenderMode;
  OutReport.ActiveParticles := ActiveCnt;
  OutReport.SubSparkParticles := SubSparkCnt;
  OutReport.RibbonSegmentsEmitted := SegCnt;
  OutReport.VerticesStreamed := PosList.Count;
  OutReport.TrianglesStreamed := IdxList.Count div 3;
  OutReport.NaiveBoxDrawCalls := Max(1, ActiveCnt);
  OutReport.GpuBatchedDrawCalls := 1;
  if OutReport.NaiveBoxDrawCalls > 1 then
    OutReport.DrawCallReductionPercent :=
      (1.0 - (1.0 / OutReport.NaiveBoxDrawCalls)) * 100.0
  else
    OutReport.DrawCallReductionPercent := 0.0;
  OutReport.DynamicVboBytes := Int64(OutReport.VerticesStreamed) * BytesPerNiagaraVertex +
    Int64(IdxList.Count) * SizeOf(Int32);
  OutReport.SubUvGridDim := Max(1, AHandle.FSubUvGridDim);
  OutReport.VelocityStretchFactor := AHandle.FVelocityStretchFactor;
  OutReport.EmissiveGain := AHandle.FEmissiveGain;
  OutReport.FrameStreamCount := AHandle.FFrameStreamCount;
  OutReport.ShaderCompileCount := AHandle.FShaderCompileCount;
  Result := True;
end;

class function TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
  const ADesignRoot, AOwner: TComponent;
  const APreset: TNiagaraSystemPreset;
  const AMode: TGpuNiagaraRenderMode;
  const ASubUvGridDim: Integer;
  const AWarmupSteps: Integer;
  const AHandle: TGpuNiagaraRendererHandle;
  out OutReport: TNiagaraGpuStreamReport): TCastleScene;
var
  WorldRoot: TCastleTransform;
  ExistingSys, ExistingScene: TComponent;
  Sys: TCastleNiagaraSystem;
  BatchScene: TCastleScene;
  Steps, I: Integer;
begin
  Result := nil;
  OutReport := Default(TNiagaraGpuStreamReport);
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) or (AHandle = nil) then Exit;

  ExistingSys := AOwner.FindComponent('NiagaraGpuEmitter');
  if ExistingSys is TCastleNiagaraSystem then
    FreeAndNil(ExistingSys);
  ExistingScene := AOwner.FindComponent('NiagaraGpuVboBatch');
  if ExistingScene is TCastleScene then
    FreeAndNil(ExistingScene);

  Sys := TCastleNiagaraSystem.Create(AOwner);
  Sys.Name := 'NiagaraGpuEmitter';
  Sys.ShowPreviewSprites := False;
  Sys.MaxParticles := 240;
  Sys.ApplyPreset(APreset);
  WorldRoot.Add(Sys);

  BatchScene := TCastleScene.Create(AOwner);
  BatchScene.Name := 'NiagaraGpuVboBatch';
  WorldRoot.Add(BatchScene);

  AHandle.SubUvGridDim := Max(1, ASubUvGridDim);
  BindNiagaraSystemToGpuScene(Sys, BatchScene, AHandle, AMode);

  Steps := Max(4, AWarmupSteps);
  for I := 1 to Steps do
  begin
    Sys.StepSystem(1.0 / 30.0);
    if (AMode = gnrmContinuousTrailRibbons) or (I = Steps) then
      StreamNiagaraFrameToGpu(AHandle, Vector3(0.0, 2.8, 6.8), Vector3(0, 1, 0), OutReport);
  end;

  Result := BatchScene;
end;

class function TGpuNiagaraBatchStreamer.BuildMarkdownReport(
  const AReport: TNiagaraGpuStreamReport;
  const AHandle: TGpuNiagaraRendererHandle): String;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 GPU Niagara Sprite & Ribbon Dynamic VBO Streamer (`UNiagaraRendererProperties`)');
    SL.Add('');
    SL.Add(Format('- **Niagara System**: `%s` (`%s`)',
      [AReport.SystemName, PresetTitle(AReport.Preset)]));
    SL.Add(Format('- **GPU Batch Scene**: `%s` (`%s`)',
      [AReport.TargetSceneName, RenderModeTitle(AReport.RenderMode)]));
    SL.Add(Format('- **Draw-Call Consolidation**: `%d` Naive `TCastleBox` Sprites -> **`%d` Dynamic GPU VBO Draw (`-%.1f%%`)**',
      [AReport.NaiveBoxDrawCalls, AReport.GpuBatchedDrawCalls, AReport.DrawCallReductionPercent]));
    SL.Add(Format('- **Active Simulated Pool**: `%d` alive particles (`%d` secondary collision sub-sparks)',
      [AReport.ActiveParticles, AReport.SubSparkParticles]));
    if AReport.RenderMode = gnrmContinuousTrailRibbons then
      SL.Add(Format('- **Ribbon Trail Topology**: `%d` mitered camera-facing strip segments (`MaxTrailHistory = %d`)',
        [AReport.RibbonSegmentsEmitted, MaxRibbonTrailPoints]));
    SL.Add(Format('- **Streamed GPU Geometry**: `%d` vertices / `%d` triangles (`%.2f KB` VBO+IBO)',
      [AReport.VerticesStreamed, AReport.TrianglesStreamed, AReport.DynamicVboBytes / 1024.0]));
    SL.Add(Format('- **SubUV Flipbook Atlas**: `%dx%d` (`%d` frames) | Velocity Stretch: `%.2fx` | Emissive Gain: `%.2fx`',
      [AReport.SubUvGridDim, AReport.SubUvGridDim,
       AReport.SubUvGridDim * AReport.SubUvGridDim,
       AReport.VelocityStretchFactor, AReport.EmissiveGain]));
    SL.Add(Format('- **Zero-Recompile Streaming**: `%d` GLSL compile(s) across `%d` streamed VBO frames',
      [AReport.ShaderCompileCount, AReport.FrameStreamCount]));
    if (AHandle <> nil) and (AHandle.System <> nil) then
    begin
      SL.Add('');
      SL.Add('## Active 4-Stage Niagara Module Stack');
      SL.Add(Format('- **Summary**: `%s`', [AHandle.System.NiagaraSummaryBadge]));
      SL.Add(Format('- **Total Spawned**: `%d` | **Floor Collisions**: `%d` | **Sub-Spark Events**: `%d`',
        [AHandle.System.TotalSpawnedCount,
         AHandle.System.CollisionEventCount,
         AHandle.System.SubSparkSpawnCount]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

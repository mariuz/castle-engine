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

{ Unreal Engine 5.5 FHLSLMaterialTranslator / FMaterialShaderMap Live GLSL
  @link(TEffectNode) Shader Codegen Studio (@link(TGlslEffectCodegenForm)),
  featuring an embedded hardware-accelerated OpenGL/Vulkan
  @link(TSubEditor3DViewportHostPanel) executing live generated @code(PLUG_*)
  shaders on @link(TPhysicalMaterialNode), a 4-stage CGE shader pipeline &
  zero-recompile uniform inspector, and 1-click translation across Material
  Instances + MPC, Substrate Multi-Slab, and Material Graph DAGs
  (Phase 405 — 125 UE Studios / 48 MCP Tools). }
unit FormGlslEffectCodegen;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene,
  CastleVectors, CastleUtils,
  CastleMaterialInstance, CastleSubstrateMaterial, CastleMaterialGraph,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGlslEffectCodegen;

type
  TGlslEffectCodegenModifiedCallback = procedure(const UndoComment: String) of object;

  TGlslEffectCodegenForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGlslEffectCodegenModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPreviewBallScene: TCastleScene;
    FPreviewHandle: TCompiledGlslEffectHandle;
    FPreviewMpc: TCastleMaterialParameterCollection;
    FPreviewMi: TCastleMaterialInstance;
    FPreviewSub: TCastleSubstrateMaterial;
    FPreviewGraph: TCastleMaterialGraph;
    FLastReport: TGlslCodegenReport;

    FLblSummary: TLabel;
    FPaintPipeline: TPaintBox;
    FMemoGlsl: TMemo;

    procedure BuildUi;
    procedure InitPreviewRigAndCompile(const AKind: TGlslCodegenSourceKind);
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintShaderPipelineAndUniforms(Sender: TObject);

    procedure BtnCompileMiMpcClick(Sender: TObject);
    procedure BtnFastMpcStormClick(Sender: TObject);
    procedure BtnToggleStaticSwitchClick(Sender: TObject);
    procedure BtnCompileSubstrateClick(Sender: TObject);
    procedure BtnCompileMatGraphClick(Sender: TObject);
    procedure BtnCopyGlslClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGlslEffectCodegenModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TGlslEffectCodegenForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGlslEffectCodegenModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPreviewHandle := TCompiledGlslEffectHandle.Create;

  Caption := 'Live GLSL TEffectNode Composable Shader Codegen Studio (FHLSLMaterialTranslator Parity — Phase 405)';
  Width := 1360;
  Height := 780;
  Position := poScreenCenter;
  Color := RGBToColor(20, 22, 28);

  FPreviewMpc := TCastleMaterialParameterCollection.Create(Self);
  FPreviewMpc.ApplyPreset(mpcpCyberpunkNeonNight);

  FPreviewMi := TCastleMaterialInstance.Create(Self);
  FPreviewMi.ApplyPreset(mipSciFiTitaniumTrim);
  FPreviewMi.ParameterCollection := FPreviewMpc;
  FPreviewMi.SetScalarParameterValue('ClearCoat', 0.90);
  FPreviewMi.SetVectorParameterValue('BaseColorTint', Vector4(0.16, 0.54, 0.95, 1.0));
  FPreviewMi.SetVectorParameterValue('EmissiveColor', Vector4(0.08, 0.42, 0.88, 1.0));
  FPreviewMi.SetScalarParameterValue('EmissiveIntensity', 0.65);
  FPreviewMi.SetStaticSwitchParameterValue('bUseTriplanarProjection', True);
  FPreviewMi.SetStaticSwitchParameterValue('bUseWeatheringMPC', True);
  FPreviewMi.SetStaticSwitchParameterValue('bUseEmissivePulse', True);

  FPreviewSub := TCastleSubstrateMaterial.Create(Self);
  FPreviewSub.ShowPreviewSphere := False;
  FPreviewSub.Preset := subpIridescentScarabCarapace;

  FPreviewGraph := TCastleMaterialGraph.Create(Self);
  FPreviewGraph.LoadPreset(mgpMoltenLavaCracks);

  BuildUi;
  InitPreviewRigAndCompile(gcskMaterialInstanceAndMpc);
  RefreshView;
end;

destructor TGlslEffectCodegenForm.Destroy;
begin
  if (FPreviewBallScene <> nil) and (FPreviewBallScene.RootNode <> nil) then
    FPreviewBallScene.SetEffects([]);
  FreeAndNil(FPreviewHandle);
  inherited Destroy;
end;

procedure TGlslEffectCodegenForm.BuildUi;
var
  PnlHeader, PnlToolbar, PnlBody, PnlCenter: TPanel;
  LblTitle: TLabel;

  procedure AddBtn(const ACaption: String; const AHandler: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := PnlToolbar;
    B.Align := alLeft;
    B.AutoSize := True;
    B.BorderSpacing.Around := 4;
    B.Caption := ACaption;
    B.OnClick := AHandler;
  end;

begin
  PnlHeader := TPanel.Create(Self);
  PnlHeader.Parent := Self;
  PnlHeader.Align := alTop;
  PnlHeader.Height := 52;
  PnlHeader.BevelOuter := bvNone;
  PnlHeader.Color := RGBToColor(26, 30, 40);

  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := PnlHeader;
  LblTitle.Align := alTop;
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(235, 240, 250);
  LblTitle.Caption :=
    'UE 5.5 FHLSLMaterialTranslator / FMaterialShaderMap -> CGE TEffectNode Live GLSL Compiler — MI + MPC, Substrate & MaterialGraph';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(125, 225, 255);
  FLblSummary.Caption := 'Ready.';

  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 36, 46);

  AddBtn('Compile MI + MPC GLSL', @BtnCompileMiMpcClick);
  AddBtn('Fast MPC Monsoon + Snow (0 Recompiles)', @BtnFastMpcStormClick);
  AddBtn('Flip StaticSwitch (New Permutation)', @BtnToggleStaticSwitchClick);
  AddBtn('Compile Substrate Scarab GLSL', @BtnCompileSubstrateClick);
  AddBtn('Compile MaterialGraph Lava GLSL', @BtnCompileMatGraphClick);
  AddBtn('Copy GLSL Report', @BtnCopyGlslClick);

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(18, 20, 26);

  { Center Inspector (added first or second with alLeft — let's put 3D Viewport on Left and Inspector in Center!) }
  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 465;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(22, 25, 34);

  FPaintPipeline := TPaintBox.Create(Self);
  FPaintPipeline.Parent := PnlCenter;
  FPaintPipeline.Align := alClient;
  FPaintPipeline.OnPaint := @PaintShaderPipelineAndUniforms;

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Align := alLeft;
  FViewportHost.Left := 0;
  FViewportHost.Width := 505;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  FViewportHost.Rig.OrbitCamera(24.0, 8.0);
  FViewportHost.Rig.DollyCamera(0.86);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  FMemoGlsl := TMemo.Create(Self);
  FMemoGlsl.Parent := PnlBody;
  FMemoGlsl.Align := alClient;
  FMemoGlsl.ReadOnly := True;
  FMemoGlsl.ScrollBars := ssAutoBoth;
  FMemoGlsl.Font.Name := 'Monospace';
  FMemoGlsl.Font.Size := 9;
  FMemoGlsl.Color := RGBToColor(16, 18, 24);
  FMemoGlsl.Font.Color := RGBToColor(218, 226, 240);
end;

procedure TGlslEffectCodegenForm.InitPreviewRigAndCompile(
  const AKind: TGlslCodegenSourceKind);
begin
  if (FViewportHost = nil) or (FViewportHost.Viewport = nil) then
    Exit;
  if FPreviewBallScene = nil then
  begin
    FPreviewBallScene := TGlslEffectCodegenCompiler.BuildProceduralGlslShaderBallScene(
      Self, 'SM_GlslLookDevSphere');
    FViewportHost.Viewport.Items.Add(FPreviewBallScene);
  end;

  case AKind of
    gcskMaterialInstanceAndMpc:
      TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
        FPreviewHandle, FPreviewMi, FPreviewMpc, 0.45);
    gcskSubstrateMultiSlab:
      TGlslEffectCodegenCompiler.CompileOrUpdateSubstrateEffect(
        FPreviewHandle, FPreviewSub, FPreviewMpc);
    gcskMaterialGraphAndMpc:
      TGlslEffectCodegenCompiler.CompileMaterialGraphWithMpcEffect(
        FPreviewHandle, FPreviewGraph, FPreviewMpc, 0.75);
  end;

  FLastReport := TGlslEffectCodegenCompiler.AttachHandleToScene(
    FPreviewHandle, FPreviewBallScene);
end;

procedure TGlslEffectCodegenForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGlslEffectCodegenForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Source: %s | Key: %s | Compiles: %d | Fast Uniform Updates: %d | Uniforms: %d | GLSL: %dv + %df lines | Bound Appearances: %d',
    [TGlslEffectCodegenCompiler.SourceKindTitle(FLastReport.SourceKind),
     FLastReport.PermutationMaskHex,
     FLastReport.PermutationCompileCount,
     FLastReport.UniformFastUpdateCount,
     FLastReport.CustomUniformCount,
     FLastReport.VertexGlslLineCount,
     FLastReport.FragmentGlslLineCount,
     FLastReport.AttachedAppearanceCount]);

  FMemoGlsl.Lines.Text := TGlslEffectCodegenCompiler.BuildMarkdownReport(
    FLastReport, FPreviewHandle);
  FPaintPipeline.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGlslEffectCodegenForm.BtnCompileMiMpcClick(Sender: TObject);
var
  DummyRep: TGlslCodegenReport;
begin
  InitPreviewRigAndCompile(gcskMaterialInstanceAndMpc);
  if FDesignRoot <> nil then
    TGlslEffectCodegenCompiler.SpawnGlslShaderShowcaseInDesign(
      FDesignRoot, FDesignOwner, FPreviewHandle, gcskMaterialInstanceAndMpc, DummyRep);
  NotifyModified('Compile MaterialInstance + MPC TEffectNode GLSL');
  RefreshView;
end;

procedure TGlslEffectCodegenForm.BtnFastMpcStormClick(Sender: TObject);
begin
  FPreviewMpc.GlobalWetness := 0.82;
  FPreviewMpc.SnowCoverage := 0.68;
  FPreviewMpc.EmissivePulsePhase := 0.25;
  TGlslEffectCodegenCompiler.CompileOrUpdateMaterialInstanceEffect(
    FPreviewHandle, FPreviewMi, FPreviewMpc, 1.15);
  FLastReport := TGlslEffectCodegenCompiler.AttachHandleToScene(
    FPreviewHandle, FPreviewBallScene);
  RefreshView;
end;

procedure TGlslEffectCodegenForm.BtnToggleStaticSwitchClick(Sender: TObject);
var
  Slot: TMaterialParameterSlot;
  SrcName: String;
begin
  if FPreviewMi.GetEffectiveSlot('bTwoSidedFoliage', Slot, SrcName) then
    FPreviewMi.SetStaticSwitchParameterValue('bTwoSidedFoliage', not Slot.SwitchValue)
  else
    FPreviewMi.SetStaticSwitchParameterValue('bTwoSidedFoliage', True);
  InitPreviewRigAndCompile(gcskMaterialInstanceAndMpc);
  RefreshView;
end;

procedure TGlslEffectCodegenForm.BtnCompileSubstrateClick(Sender: TObject);
begin
  InitPreviewRigAndCompile(gcskSubstrateMultiSlab);
  RefreshView;
end;

procedure TGlslEffectCodegenForm.BtnCompileMatGraphClick(Sender: TObject);
begin
  InitPreviewRigAndCompile(gcskMaterialGraphAndMpc);
  RefreshView;
end;

procedure TGlslEffectCodegenForm.BtnCopyGlslClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoGlsl.Lines.Text;
end;

procedure TGlslEffectCodegenForm.PaintShaderPipelineAndUniforms(Sender: TObject);
const
  StageNames: array[0..3] of String = (
    '1. PLUG_vertex_object_space  (Vertex Varyings & Wind Sway)',
    '2. PLUG_main_texture_apply   (Triplanar Albedo, Beer-Lambert & Snow)',
    '3. PLUG_material_metallic_roughness  (PBR Metallic / Wet Roughness)',
    '4. PLUG_lighting_apply       (ClearCoat Fresnel, Thin-Film & Emissive)'
  );
var
  C: TCanvas;
  W, H, CardW, I, Y: Integer;
  StageActive: array[0..3] of Boolean;
  Surf: TResolvedPbrSurface;

  procedure DrawCard(const X, TopY, CW, CH: Integer;
    const ATitle, AMetric: String; const AAccent: TColor);
  begin
    C.Brush.Color := RGBToColor(30, 35, 48);
    C.Pen.Color := AAccent;
    C.RoundRect(X, TopY, X + CW, TopY + CH, 6, 6);
    C.Font.Style := [fsBold];
    C.Font.Color := AAccent;
    C.TextOut(X + 8, TopY + 5, ATitle);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(225, 232, 245);
    C.TextOut(X + 8, TopY + 24, AMetric);
  end;

  procedure DrawUniformRow(const TopY: Integer; const AUName, AUVal, AUSrc: String;
    const ACol: TColor);
  begin
    C.Brush.Color := RGBToColor(26, 30, 42);
    C.Pen.Color := RGBToColor(48, 56, 76);
    C.Rectangle(12, TopY, W - 12, TopY + 22);
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := ACol;
    C.TextOut(18, TopY + 3, AUName);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(232, 238, 248);
    C.TextOut(190, TopY + 3, AUVal);
    C.Font.Color := RGBToColor(150, 175, 210);
    C.TextOut(W - 118, TopY + 3, AUSrc);
    C.Brush.Style := bsSolid;
  end;

begin
  C := FPaintPipeline.Canvas;
  W := FPaintPipeline.Width;
  H := FPaintPipeline.Height;

  C.Brush.Color := RGBToColor(20, 23, 32);
  C.FillRect(0, 0, W, H);

  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(245, 205, 110);
  C.TextOut(12, 8, 'FMaterialShaderMap Permutation & Zero-Recompile Telemetry');

  CardW := Max(90, (W - 32) div 2);
  DrawCard(12, 28, CardW, 46, 'Shader-Map Permutation',
    Format('Key: %s (%d Compiles)', [FLastReport.PermutationMaskHex, FLastReport.PermutationCompileCount]),
    RGBToColor(95, 205, 255));
  DrawCard(20 + CardW, 28, CardW, 46, 'Zero-Recompile Uniforms',
    Format('%d Fast Send() | %d Fields', [FLastReport.UniformFastUpdateCount, FLastReport.CustomUniformCount]),
    RGBToColor(115, 240, 165));
  DrawCard(12, 80, CardW, 46, 'GLSL Shader Footprint',
    Format('%d Vert + %d Frag Lines', [FLastReport.VertexGlslLineCount, FLastReport.FragmentGlslLineCount]),
    RGBToColor(255, 180, 95));
  DrawCard(20 + CardW, 80, CardW, 46, 'Global MPC Broadcast',
    Format('Wet=%.2f  Snow=%.2f', [FPreviewMpc.GlobalWetness, FPreviewMpc.SnowCoverage]),
    RGBToColor(215, 145, 255));

  { Section 2: 4-Stage CGE Composable PLUG_* Pipeline }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(145, 220, 255);
  C.TextOut(12, 136, 'Composable CGE TEffectNode PLUG_* Execution Stages');

  StageActive[0] := FLastReport.HasVertexObjectPlug;
  StageActive[1] := FLastReport.HasMainTexturePlug;
  StageActive[2] := FLastReport.HasMetallicRoughnessPlug;
  StageActive[3] := FLastReport.HasLightingApplyPlug;

  Y := 158;
  for I := 0 to 3 do
  begin
    if StageActive[I] then
    begin
      C.Brush.Color := RGBToColor(28, 56, 48);
      C.Pen.Color := RGBToColor(100, 235, 175);
    end else
    begin
      C.Brush.Color := RGBToColor(30, 32, 40);
      C.Pen.Color := RGBToColor(70, 75, 90);
    end;
    C.RoundRect(12, Y, W - 12, Y + 28, 5, 5);
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(235, 242, 250);
    C.TextOut(20, Y + 6, StageNames[I]);
    C.Brush.Style := bsSolid;
    Inc(Y, 33);
  end;

  { Section 3: Live AddCustomField Uniform Bindings }
  Inc(Y, 6);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 210, 120);
  C.TextOut(12, Y, 'Bound TEffectNode Dynamic Uniform Fields (AddCustomField)');
  Inc(Y, 22);

  Surf := FPreviewMi.EvaluateEffectiveSurface(FPreviewMpc);
  DrawUniformRow(Y +   0, 'u_mi_base_color', Format('(%.2f, %.2f, %.2f)', [Surf.FinalBaseColor.X, Surf.FinalBaseColor.Y, Surf.FinalBaseColor.Z]), 'MI Override', RGBToColor(115, 215, 255));
  DrawUniformRow(Y +  24, 'u_mi_metallic', Format('%.3f', [Surf.FinalMetallic]), 'MI Inherited', RGBToColor(115, 215, 255));
  DrawUniformRow(Y +  48, 'u_mi_roughness', Format('%.3f', [Surf.FinalRoughness]), 'MI + MPC', RGBToColor(115, 215, 255));
  DrawUniformRow(Y +  72, 'u_mi_clear_coat', Format('%.3f', [Surf.FinalClearCoat]), 'MI Override', RGBToColor(115, 215, 255));
  DrawUniformRow(Y +  96, 'u_mpc_wetness', Format('%.3f', [FPreviewMpc.GlobalWetness]), 'Global MPC', RGBToColor(215, 155, 255));
  DrawUniformRow(Y + 120, 'u_mpc_snow', Format('%.3f', [FPreviewMpc.SnowCoverage]), 'Global MPC', RGBToColor(215, 155, 255));
  DrawUniformRow(Y + 144, 'u_mpc_pulse_phase', Format('%.3f', [FPreviewMpc.EmissivePulsePhase]), 'Global MPC', RGBToColor(215, 155, 255));
end;

end.

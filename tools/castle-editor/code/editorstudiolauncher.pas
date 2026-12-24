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

{ Table-driven launcher for all specialized Unreal Engine 5.5 editor studios,
  decoupling 210+ studio form units from @link(TDesignFrame). }
unit EditorStudioLauncher;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils,
  FrameDesign;

function LaunchEditorStudioById(const Frame: TDesignFrame;
  const AStudioId: String): Boolean;

implementation

uses
  Math, Forms, Controls, Dialogs, StrUtils,
  CastleUtils, CastleVectors, CastleUriUtils, CastleFilesUtils, CastleTransform, CastleViewport,
  ToolDockableWorkspace,
  FormSequencer, FormStateGraph, FormParticleStudio, FormNavNetwork, FormAudioMixer,
  FormAssetGraph, FormPostProcessStudio, FormLocalization, FormVariantManager,
  FormSplineStudio, FormDecalStudio, FormTimeOfDayStudio, FormDataTableStudio,
  FormModularSnap, FormDialogueQuest, FormFoliageBiome, FormIkRig, FormDestructible,
  FormFrameProfiler, FormMaterialGraph, FormWaterStudio, FormCsgStudio,
  FormAbilityStudio, FormInputStudio, FormVirtualCamera, FormClothStudio,
  FormUtilityAi, FormSaveReplay, FormVehicleStudio, FormBlendMontage, FormEqsStudio,
  FormInventoryStudio, FormNetcodeStudio, FormMetaSoundStudio, FormTilemapStudio,
  FormVolumetricStudio, FormGeometryScript, FormPlaytestGauntlet, FormMotionMatching,
  FormMassEntity, FormVoxelStudio, FormFluidStudio, FormRagdollStudio,
  FormCommonUiStudio, FormHlodStudio, FormRibbonStudio, FormSettlementStudio,
  FormTelemetryInsights, FormStateTree, FormControlRig, FormSpringArm,
  FormErosionStudio, FormMegaLights, FormGameplayCue, FormDataLayers, FormJiggleBone,
  FormSoundscape, FormRegressionHarness, FormChooserTable, FormGroomStudio,
  FormTraversalStudio, FormRvtStudio, FormMoverStudio, FormCameraRail,
  FormMeshletStudio, FormTetSoftBody, FormMassTraffic, FormLiveCookAuditor,
  FormSurfaceGiStudio, FormContextualAnim, FormTargetingStudio, FormMutableStudio,
  FormRiverStudio, FormOccluderFader, FormGameplayDebugger, FormWindStudio,
  FormPreloadStudio, FormCollabPresence, FormSubstrateStudio, FormFireGrid2D,
  FormGameplayMessenger, FormOctahedralImpostor, FormPoseSnapshot, FormMacroRecorder,
  FormGravityField, FormCloudShadows, FormPrefabDiffMerge, FormBallisticStudio,
  FormAcousticSpace, FormBudgetTreemap, FormLodInstancing, FormShaderComplexity,
  FormBlueprintEditor, FormPcgGraph, FormAnimBlueprint, FormBehaviorTree,
  FormNiagaraStack, FormWidgetAnim, FormIkRetargeter, FormPhysicsAsset, FormUvEditor,
  FormLevelInstance, FormMaterialInstance, FormMeshEditor, FormRecastNavMesh,
  FormLandscapeLayers, FormBlueprintScs, FormVertexPaint, FormTakeRecorder,
  FormInterchange, FormLightmassBaker, FormRemoteControl, FormDockableWorkspace,
  FormSubEditorViewport, FormGltfSkinBinding, FormX3DMeshBufferBinding,
  FormGlslEffectCodegen, FormPieLiveGraphDebugger, FormGpuInstancedBatches,
  FormGpuNiagaraRenderer, FormAssetReferenceViewer, FormRhiComputeBridge,
  FormMovieRenderQueue, FormVirtualShadowMaps, FormPcgBiomeCore,
  FormChaosVisualDebugger, FormMetaHumanRigLogic, FormModularControlRig,
  FormGameplayCameraSystem, FormZenDdcIoStore, FormPixelStreaming2,
  FormFunctionalTestFrontend, FormDataflowFracture, FormChaosClothPanel,
  FormNaniteTessellation, FormHeterogeneousVolumes, FormSkeletalDeformerMl,
  FormNDisplayIcvfx, FormDmxLightingConsole, FormZoneGraphSmartObjects,
  FormWorldPartition2dGrid, FormUnrealHordeUba, FormUsdStageLayer, FormComposurePlate,
  FormMotionDesignCloner, FormChaosModularVehicle, FormWaterBuoyancyPontoons,
  FormNiagaraFluidsGrid3d, FormMassAvoidanceLod, FormMotionWarpingWindows,
  FormWidgetReflectorSlate, FormZenCookOnTheFly, FormPathTracerReference,
  FormLandscapeGrassWpo, FormRbfPoseDriver, FormAudioInsightsModulation,
  FormNavMeshInvokerPool, FormDataValidationGate, FormPcgSubdivisionGrammar,
  FormSequencerTimeWarpLayers, FormLumenCardAtlas, FormMemoryInsightsLlm,
  FormSvtVirtualTexturePool, FormChaosCachePlayer, FormNaniteSkeletalSkinning,
  FormPsoPrecacheBundling, FormInstancedStructBag, FormModelingCageBaker,
  FormAnimNextSchedule, FormColorCorrectRegions, FormElectraImgMediaExr,
  FormAssetAuditPakchunk, FormDaySequenceVault, FormMetaHumanAnimatorSolve,
  FormTextureGraphBaker, FormRewindDebuggerTrace, FormSwitchboardConcert,
  FormNetworkInsightsPushModel, FormPixelInspectorRdg, FormPcgGpuComputeHlsl,
  FormMaterialAnalyzerVgpr, FormProjectLauncherDlc, FormAnimationWarping,
  FormSkeletalMergeAnimSharing, FormSubstrateGlintLut, FormSparseVolumeTexVdb,
  FormChaosFleshMuscles, FormAudioMotorSimRpm, FormChaosNetworkedPhysics,
  FormCameraLensFileFiz, FormRigVmBytecodeOpt, FormCsvProfilerPerfReport,
  FormTemporalSuperRes, FormFastGeoStreaming, FormLumenHwrtHitLighting,
  FormGasPredictionKey, FormControlRigPhysics, FormCommonLoadingScreen,
  FormMassReplicationBubble, FormDynamicMeshBvhSculpt, FormChaosVehicleAeroTherm,
  FormAutomationDriverSlate, FormMovieRenderGraph, FormLiveLinkHubRouter,
  FormCharacterTrajectoryPred, FormMetaSoundBuilderGraph, FormLandscapePatchStack,
  FormNiagaraVectorVmSimd, FormEnhancedInputComboAudit, FormSlatePostBufferBlur,
  FormTaskGraphSchedulerProf, FormIoStoreOnDemandHttp;

procedure ShowSequencerDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TSequencerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TSequencerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowStateGraphDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TStateGraphForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TStateGraphForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowParticleStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TParticleStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TParticleStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowNavNetworkDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TNavNetworkForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TNavNetworkForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowAudioMixerDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TAudioMixerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TAudioMixerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowAssetGraphDialog(const Frame: TDesignFrame);
var
  DataDir, RelDesign: String;
  Dlg: TAssetGraphForm;
begin
  DataDir := UriToFilenameSafe(ApplicationDataOverride);
  if (DataDir = '') or (not DirectoryExists(DataDir)) then
  begin
    MessageDlg('No active project data/ directory found.', mtInformation, [mbOK], 0);
    Exit;
  end;
  RelDesign := '';
  if StartsText('castle-data:/', Frame.DesignUrl) then
    RelDesign := Copy(Frame.DesignUrl, Length('castle-data:/') + 1, MaxInt);

  Dlg := TAssetGraphForm.CreateStudio(Frame, DataDir, RelDesign);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure ShowPostProcessStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TPostProcessStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TPostProcessStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowLocalizationDialog(const Frame: TDesignFrame);
var
  Dlg: TLocalizationForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TLocalizationForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowVariantManagerDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TVariantManagerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TVariantManagerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSplineStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  SpawnPos, CamPos, CamDir, CamUp: TVector3;
  Vp: TCastleViewport;
  Dlg: TSplineStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  SpawnPos := TVector3.Zero;
  Vp := Frame.CurrentViewport;
  if (Vp <> nil) and (Vp.InternalCamera <> nil) then
  begin
    Vp.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
    SpawnPos := CamPos + CamDir * 6.0;
    SpawnPos.Y := Max(0.0, SpawnPos.Y - 1.5);
  end;

  Dlg := TSplineStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowDecalStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  CamPos, CamDir, CamUp: TVector3;
  Vp: TCastleViewport;
  WorldRef: TCastleAbstractRootTransform;
  Dlg: TDecalStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  CamPos := Vector3(0.0, 5.0, 8.0);
  CamDir := Vector3(0.0, -0.5, -0.86).Normalize;
  WorldRef := nil;
  Vp := Frame.CurrentViewport;
  if Vp <> nil then
  begin
    WorldRef := Vp.Items;
    if Vp.InternalCamera <> nil then
      Vp.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
  end;

  Dlg := TDecalStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    WorldRef, CamPos, CamDir,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTimeOfDayStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TTimeOfDayStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TTimeOfDayStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowDataTableStudioDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TDataTableStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TDataTableStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowModularSnapDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TModularSnapForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  SpawnPos := Frame.CameraAheadSpawnPos(8.0, 0.0);

  Dlg := TModularSnapForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowDialogueQuestDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  Dlg: TDialogueQuestForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  Dlg := TDialogueQuestForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowFoliageBiomeDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TFoliageBiomeForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  SpawnPos := Frame.CameraAheadSpawnPos(12.0, 4.0);

  Dlg := TFoliageBiomeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowIkRigDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TIkRigForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  SpawnPos := Frame.CameraAheadSpawnPos(4.5, 0.0);

  Dlg := TIkRigForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowDestructibleDialog(const Frame: TDesignFrame);
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TDestructibleForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  InitComp := Frame.PrimarySelectedComponent;

  SpawnPos := Frame.CameraAheadSpawnPos(5.0, 0.0);

  Dlg := TDestructibleForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, InitComp,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowFrameProfilerDialog(const Frame: TDesignFrame);
var
  Dlg: TFrameProfilerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TFrameProfilerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMaterialGraphDialog(const Frame: TDesignFrame);
var
  SelTrans: TCastleTransform;
  Dlg: TMaterialGraphForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  if Frame.PrimarySelectedComponent is TCastleTransform then
    SelTrans := TCastleTransform(Frame.PrimarySelectedComponent)
  else
    SelTrans := nil;

  Dlg := TMaterialGraphForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, SelTrans,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowWaterStudioDialog(const Frame: TDesignFrame);
var
  SelTrans: TCastleTransform;
  SpawnPos: TVector3;
  Dlg: TWaterStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  if Frame.PrimarySelectedComponent is TCastleTransform then
    SelTrans := TCastleTransform(Frame.PrimarySelectedComponent)
  else
    SelTrans := nil;

  SpawnPos := Frame.CameraAheadSpawnPos(8.0, 0.0);

  Dlg := TWaterStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, SelTrans,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowCsgStudioDialog(const Frame: TDesignFrame);
var
  SelTrans: TCastleTransform;
  SpawnPos: TVector3;
  Dlg: TCsgStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  if Frame.PrimarySelectedComponent is TCastleTransform then
    SelTrans := TCastleTransform(Frame.PrimarySelectedComponent)
  else
    SelTrans := nil;

  SpawnPos := Frame.CameraAheadSpawnPos(10.0, 0.0);

  Dlg := TCsgStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, SelTrans,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowAbilityStudioDialog(const Frame: TDesignFrame);
var
  SelTrans: TCastleTransform;
  SpawnPos: TVector3;
  Dlg: TAbilityStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  if Frame.PrimarySelectedComponent is TCastleTransform then
    SelTrans := TCastleTransform(Frame.PrimarySelectedComponent)
  else
    SelTrans := nil;

  SpawnPos := Frame.CameraAheadSpawnPos(6.0, 0.0);

  Dlg := TAbilityStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner, SelTrans,
    SpawnPos,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowInputStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TInputStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TInputStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowVirtualCameraDialog(const Frame: TDesignFrame);
var
  Dlg: TVirtualCameraForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TVirtualCameraForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowClothStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TClothStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TClothStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowUtilityAiDialog(const Frame: TDesignFrame);
var
  Dlg: TUtilityAiForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TUtilityAiForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSaveReplayDialog(const Frame: TDesignFrame);
var
  Dlg: TSaveReplayForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSaveReplayForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowVehicleStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TVehicleStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TVehicleStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowBlendMontageDialog(const Frame: TDesignFrame);
var
  Dlg: TBlendMontageForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TBlendMontageForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowEqsStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TEqsStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TEqsStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowInventoryStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TInventoryStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TInventoryStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowNetcodeStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TNetcodeStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TNetcodeStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMetaSoundStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TMetaSoundStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMetaSoundStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTilemapStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TTilemapStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TTilemapStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowVolumetricStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TVolumetricStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TVolumetricStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGeometryScriptDialog(const Frame: TDesignFrame);
var
  Dlg: TGeometryScriptForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGeometryScriptForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowPlaytestGauntletDialog(const Frame: TDesignFrame);
var
  Dlg: TPlaytestGauntletForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TPlaytestGauntletForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMotionMatchingDialog(const Frame: TDesignFrame);
var
  Dlg: TMotionMatchingForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMotionMatchingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMassEntityDialog(const Frame: TDesignFrame);
var
  Dlg: TMassEntityForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMassEntityForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowVoxelStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TVoxelStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TVoxelStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowFluidStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TFluidStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TFluidStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowRagdollStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TRagdollStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TRagdollStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowCommonUiStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TCommonUiStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TCommonUiStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowHlodStudioDialog(const Frame: TDesignFrame);
var
  Dlg: THlodStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := THlodStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowRibbonStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TRibbonStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TRibbonStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSettlementStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TSettlementStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSettlementStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTelemetryInsightsDialog(const Frame: TDesignFrame);
var
  Dlg: TTelemetryInsightsForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TTelemetryInsightsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowStateTreeDialog(const Frame: TDesignFrame);
var
  Dlg: TStateTreeForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TStateTreeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowControlRigDialog(const Frame: TDesignFrame);
var
  Dlg: TControlRigForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TControlRigForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSpringArmDialog(const Frame: TDesignFrame);
var
  Dlg: TSpringArmForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSpringArmForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowErosionStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TErosionStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TErosionStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMegaLightsDialog(const Frame: TDesignFrame);
var
  Dlg: TMegaLightsForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMegaLightsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGameplayCueDialog(const Frame: TDesignFrame);
var
  Dlg: TGameplayCueForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGameplayCueForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowDataLayersDialog(const Frame: TDesignFrame);
var
  Dlg: TDataLayersForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TDataLayersForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowJiggleBoneDialog(const Frame: TDesignFrame);
var
  Dlg: TJiggleBoneForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TJiggleBoneForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSoundscapeDialog(const Frame: TDesignFrame);
var
  Dlg: TSoundscapeForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSoundscapeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowRegressionHarnessDialog(const Frame: TDesignFrame);
var
  Dlg: TRegressionHarnessForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TRegressionHarnessForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowChooserTableDialog(const Frame: TDesignFrame);
var
  Dlg: TChooserTableForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TChooserTableForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGroomStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TGroomStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGroomStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTraversalStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TTraversalStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TTraversalStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowRvtStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TRvtStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TRvtStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMoverStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TMoverStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMoverStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowCameraRailDialog(const Frame: TDesignFrame);
var
  Dlg: TCameraRailForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TCameraRailForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMeshletStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TMeshletStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMeshletStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTetSoftBodyDialog(const Frame: TDesignFrame);
var
  Dlg: TTetSoftBodyForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TTetSoftBodyForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMassTrafficDialog(const Frame: TDesignFrame);
var
  Dlg: TMassTrafficForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMassTrafficForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowLiveCookAuditorDialog(const Frame: TDesignFrame);
var
  Dlg: TLiveCookAuditorForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TLiveCookAuditorForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSurfaceGiStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TSurfaceGiStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSurfaceGiStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowContextualAnimDialog(const Frame: TDesignFrame);
var
  Dlg: TContextualAnimForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TContextualAnimForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowTargetingStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TTargetingStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TTargetingStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMutableStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TMutableStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMutableStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowRiverStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TRiverStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TRiverStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowOccluderFaderDialog(const Frame: TDesignFrame);
var
  Dlg: TOccluderFaderForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TOccluderFaderForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGameplayDebuggerDialog(const Frame: TDesignFrame);
var
  Dlg: TGameplayDebuggerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGameplayDebuggerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowWindStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TWindStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TWindStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowPreloadStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TPreloadStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TPreloadStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowCollabPresenceDialog(const Frame: TDesignFrame);
var
  Dlg: TCollabPresenceForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TCollabPresenceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowSubstrateStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TSubstrateStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TSubstrateStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowFireGrid2DDialog(const Frame: TDesignFrame);
var
  Dlg: TFireGrid2DForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TFireGrid2DForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGameplayMessengerDialog(const Frame: TDesignFrame);
var
  Dlg: TGameplayMessengerForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGameplayMessengerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowOctahedralImpostorDialog(const Frame: TDesignFrame);
var
  Dlg: TOctahedralImpostorForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TOctahedralImpostorForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowPoseSnapshotDialog(const Frame: TDesignFrame);
var
  Dlg: TPoseSnapshotForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TPoseSnapshotForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowMacroRecorderDialog(const Frame: TDesignFrame);
var
  Dlg: TMacroRecorderForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TMacroRecorderForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowGravityFieldDialog(const Frame: TDesignFrame);
var
  Dlg: TGravityFieldForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TGravityFieldForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowCloudShadowsDialog(const Frame: TDesignFrame);
var
  Dlg: TCloudShadowsForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TCloudShadowsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowPrefabDiffMergeDialog(const Frame: TDesignFrame);
var
  Dlg: TPrefabDiffMergeForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TPrefabDiffMergeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowBallisticStudioDialog(const Frame: TDesignFrame);
var
  Dlg: TBallisticStudioForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TBallisticStudioForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowAcousticSpaceDialog(const Frame: TDesignFrame);
var
  Dlg: TAcousticSpaceForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TAcousticSpaceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowBudgetTreemapDialog(const Frame: TDesignFrame);
var
  Dlg: TBudgetTreemapForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TBudgetTreemapForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowLodInstancingDialog(const Frame: TDesignFrame);
var
  Dlg: TLodInstancingForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TLodInstancingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowShaderComplexityDialog(const Frame: TDesignFrame);
var
  Dlg: TShaderComplexityForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  Dlg := TShaderComplexityForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.RunModalStudioForm(Dlg);
end;

procedure ShowBlueprintEditorDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('blueprint_editor') then
    Exit;
  Dlg := TBlueprintEditorForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('blueprint_editor', Dlg);
end;

procedure ShowPcgGraphDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pcg_graph') then
    Exit;
  Dlg := TPcgGraphForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('pcg_graph', Dlg);
end;

procedure ShowAnimBlueprintDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('anim_blueprint') then
    Exit;
  Dlg := TAnimBlueprintForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('anim_blueprint', Dlg);
end;

procedure ShowBehaviorTreeDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('behavior_tree') then
    Exit;
  Dlg := TBehaviorTreeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('behavior_tree', Dlg);
end;

procedure ShowNiagaraStackDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('niagara_stack') then
    Exit;
  Dlg := TNiagaraStackForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('niagara_stack', Dlg);
end;

procedure ShowWidgetAnimDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('umg_widget_anim') then
    Exit;
  Dlg := TWidgetAnimForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('umg_widget_anim', Dlg);
end;

procedure ShowIkRetargeterDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('ik_retargeter') then
    Exit;
  Dlg := TIkRetargeterForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('ik_retargeter', Dlg);
end;

procedure ShowPhysicsAssetDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('physics_asset_phat') then
    Exit;
  Dlg := TPhysicsAssetForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('physics_asset_phat', Dlg);
end;

procedure ShowUvEditorDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('uv_editor') then
    Exit;
  Dlg := TUvEditorForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('uv_editor', Dlg);
end;

procedure ShowLevelInstanceDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('level_instance_ofpa') then
    Exit;
  Dlg := TLevelInstanceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('level_instance_ofpa', Dlg);
end;

procedure ShowMaterialInstanceDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('material_instance') then
    Exit;
  Dlg := TMaterialInstanceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('material_instance', Dlg);
end;

procedure ShowMeshEditorDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('static_skeletal_mesh_editor') then
    Exit;
  Dlg := TMeshEditorForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('static_skeletal_mesh_editor', Dlg);
end;

procedure ShowRecastNavMeshDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('recast_navmesh') then
    Exit;
  Dlg := TRecastNavMeshForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('recast_navmesh', Dlg);
end;

procedure ShowLandscapeLayersDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('landscape_layers_splines') then
    Exit;
  Dlg := TLandscapeLayersForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('landscape_layers_splines', Dlg);
end;

procedure ShowBlueprintScsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('blueprint_scs_viewport') then
    Exit;
  Dlg := TBlueprintScsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('blueprint_scs_viewport', Dlg);
end;

procedure ShowVertexPaintDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('mesh_vertex_paint') then
    Exit;
  Dlg := TVertexPaintForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('mesh_vertex_paint', Dlg);
end;

procedure ShowTakeRecorderDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('take_recorder_livelink') then
    Exit;
  Dlg := TTakeRecorderForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('take_recorder_livelink', Dlg);
end;

procedure ShowInterchangeDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('interchange_pipeline') then
    Exit;
  Dlg := TInterchangeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('interchange_pipeline', Dlg);
end;

procedure ShowLightmassBakerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('lightmass_baker') then
    Exit;
  Dlg := TLightmassBakerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('lightmass_baker', Dlg);
end;

procedure ShowRemoteControlDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('remote_control_preset') then
    Exit;
  Dlg := TRemoteControlForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback,
    @Frame.SequencerRefreshViewportCallback);
  Frame.PresentStudioForm('remote_control_preset', Dlg);
end;

procedure ShowDockableWorkspaceDialog(const Frame: TDesignFrame);
var
  ExistingFrm, Dlg: TForm;
begin
  if Frame.DesignRoot = nil then
    Exit;
  ExistingFrm := Frame.FindOpenNonModalStudio('dockable_workspace');
  if ExistingFrm <> nil then
  begin
    ExistingFrm.Show;
    ExistingFrm.BringToFront;
    Exit;
  end;
  Dlg := TDockableWorkspaceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.LaunchStudioById);
  Frame.PresentStudioForm('dockable_workspace', Dlg);
end;

procedure ShowSubEditorViewportDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('subeditor_3d_viewports') then
    Exit;
  Dlg := TSubEditorViewportForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner);
  Frame.PresentStudioForm('subeditor_3d_viewports', Dlg);
end;

procedure ShowGltfSkinBindingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('gltf_skin_binding') then
    Exit;
  Dlg := TGltfSkinBindingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('gltf_skin_binding', Dlg);
end;

procedure ShowX3DMeshBufferBindingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('x3d_mesh_buffer_binding') then
    Exit;
  Dlg := TX3DMeshBufferBindingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('x3d_mesh_buffer_binding', Dlg);
end;

procedure ShowGlslEffectCodegenDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('glsl_effect_codegen') then
    Exit;
  Dlg := TGlslEffectCodegenForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('glsl_effect_codegen', Dlg);
end;

procedure ShowPieLiveGraphDebuggerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pie_live_graph_debugger') then
    Exit;
  Dlg := TPieLiveGraphDebuggerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pie_live_graph_debugger', Dlg);
end;

procedure ShowGpuInstancedBatchesDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('gpu_instanced_batches') then
    Exit;
  Dlg := TGpuInstancedBatchesForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('gpu_instanced_batches', Dlg);
end;

procedure ShowGpuNiagaraRendererDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('gpu_niagara_renderer') then
    Exit;
  Dlg := TGpuNiagaraRendererForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('gpu_niagara_renderer', Dlg);
end;

procedure ShowAssetReferenceViewerDialog(const Frame: TDesignFrame);
var
  ExistingFrm, Dlg: TForm;
  DataPath: String;
begin
  if Frame.DesignRoot = nil then
    Exit;
  ExistingFrm := Frame.FindOpenNonModalStudio('asset_reference_viewer');
  if ExistingFrm <> nil then
  begin
    TDockableWorkspaceManager.SharedWorkspace.OpenOrFocusTab('asset_reference_viewer');
    ExistingFrm.Show;
    ExistingFrm.BringToFront;
    Exit;
  end;
  DataPath := UriToFilenameSafe('castle-data:/');
  Dlg := TAssetReferenceViewerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    DataPath, @Frame.LaunchStudioById);
  Frame.PresentStudioForm('asset_reference_viewer', Dlg);
end;

procedure ShowRhiComputeBridgeDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('rhi_compute_bridge') then
    Exit;
  Dlg := TRhiComputeBridgeForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('rhi_compute_bridge', Dlg);
end;

procedure ShowMovieRenderQueueDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('movie_render_queue') then
    Exit;
  Dlg := TMovieRenderQueueForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('movie_render_queue', Dlg);
end;

procedure ShowVirtualShadowMapsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('virtual_shadow_maps') then
    Exit;
  Dlg := TVirtualShadowMapsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('virtual_shadow_maps', Dlg);
end;

procedure ShowPcgBiomeCoreDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pcg_biome_core') then
    Exit;
  Dlg := TPcgBiomeCoreForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pcg_biome_core', Dlg);
end;

procedure ShowChaosVisualDebuggerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_visual_debugger') then
    Exit;
  Dlg := TChaosVisualDebuggerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_visual_debugger', Dlg);
end;

procedure ShowMetaHumanRigLogicDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('metahuman_riglogic') then
    Exit;
  Dlg := TMetaHumanRigLogicForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('metahuman_riglogic', Dlg);
end;

procedure ShowModularControlRigDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('modular_control_rig') then
    Exit;
  Dlg := TModularControlRigForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('modular_control_rig', Dlg);
end;

procedure ShowGameplayCameraSystemDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('gameplay_camera_system') then
    Exit;
  Dlg := TGameplayCameraSystemForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('gameplay_camera_system', Dlg);
end;

procedure ShowZenDdcIoStoreDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('zen_ddc_iostore') then
    Exit;
  Dlg := TZenDdcIoStoreForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('zen_ddc_iostore', Dlg);
end;

procedure ShowPixelStreaming2Dialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pixel_streaming_2') then
    Exit;
  Dlg := TPixelStreaming2Form.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pixel_streaming_2', Dlg);
end;

procedure ShowFunctionalTestFrontendDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('functional_test_frontend') then
    Exit;
  Dlg := TFunctionalTestFrontendForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('functional_test_frontend', Dlg);
end;

procedure ShowDataflowFractureDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('dataflow_fracture_graph') then
    Exit;
  Dlg := TDataflowFractureForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('dataflow_fracture_graph', Dlg);
end;

procedure ShowChaosClothPanelDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_cloth_panel_dataflow') then
    Exit;
  Dlg := TChaosClothPanelForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_cloth_panel_dataflow', Dlg);
end;

procedure ShowNaniteTessellationDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('nanite_tessellation_displacement') then
    Exit;
  Dlg := TNaniteTessellationForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('nanite_tessellation_displacement', Dlg);
end;

procedure ShowHeterogeneousVolumesDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('local_fog_heterogeneous_volumes') then
    Exit;
  Dlg := THeterogeneousVolumesForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('local_fog_heterogeneous_volumes', Dlg);
end;

procedure ShowSkeletalDeformerMlDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('skeletal_deformer_ml_nni') then
    Exit;
  Dlg := TSkeletalDeformerMlForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('skeletal_deformer_ml_nni', Dlg);
end;

procedure ShowNDisplayIcvfxDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('ndisplay_icvfx_stage') then
    Exit;
  Dlg := TNDisplayIcvfxForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('ndisplay_icvfx_stage', Dlg);
end;

procedure ShowDmxLightingConsoleDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('dmx_lighting_console') then
    Exit;
  Dlg := TDmxLightingConsoleForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('dmx_lighting_console', Dlg);
end;

procedure ShowZoneGraphSmartObjectsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('mass_smartobject_zonegraph') then
    Exit;
  Dlg := TZoneGraphSmartObjectsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('mass_smartobject_zonegraph', Dlg);
end;

procedure ShowWorldPartition2dGridDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('world_partition_2d_grid') then
    Exit;
  Dlg := TWorldPartition2dGridForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('world_partition_2d_grid', Dlg);
end;

procedure ShowUnrealHordeUbaDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('unreal_horde_uba_ci') then
    Exit;
  Dlg := TUnrealHordeUbaForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('unreal_horde_uba_ci', Dlg);
end;

procedure ShowUsdStageLayerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('usd_stage_layer_composer') then
    Exit;
  Dlg := TUsdStageLayerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('usd_stage_layer_composer', Dlg);
end;

procedure ShowComposurePlateDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('composure_cg_plate_compositor') then
    Exit;
  Dlg := TComposurePlateForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('composure_cg_plate_compositor', Dlg);
end;

procedure ShowMotionDesignClonerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('motion_design_cloner_effectors') then
    Exit;
  Dlg := TMotionDesignClonerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('motion_design_cloner_effectors', Dlg);
end;

procedure ShowChaosModularVehicleDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_modular_vehicle_sim') then
    Exit;
  Dlg := TChaosModularVehicleForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_modular_vehicle_sim', Dlg);
end;

procedure ShowWaterBuoyancyPontoonsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('water_zone_jonswap_swell') then
    Exit;
  Dlg := TWaterBuoyancyPontoonsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('water_zone_jonswap_swell', Dlg);
end;

procedure ShowNiagaraFluidsGrid3dDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('niagara_fluids_flip_grid3d') then
    Exit;
  Dlg := TNiagaraFluidsGrid3dForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('niagara_fluids_flip_grid3d', Dlg);
end;

procedure ShowMassAvoidanceLodDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('mass_avoidance_navmesh_lanes') then
    Exit;
  Dlg := TMassAvoidanceLodForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('mass_avoidance_navmesh_lanes', Dlg);
end;

procedure ShowMotionWarpingWindowsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('retargeted_root_motion_warping') then
    Exit;
  Dlg := TMotionWarpingWindowsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('retargeted_root_motion_warping', Dlg);
end;

procedure ShowWidgetReflectorSlateDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('widget_reflector_slate_insights') then
    Exit;
  Dlg := TWidgetReflectorSlateForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('widget_reflector_slate_insights', Dlg);
end;

procedure ShowZenCookOnTheFlyDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('zen_cook_on_the_fly_streaming') then
    Exit;
  Dlg := TZenCookOnTheFlyForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('zen_cook_on_the_fly_streaming', Dlg);
end;

procedure ShowPathTracerReferenceDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('path_tracer_reference_aov') then
    Exit;
  Dlg := TPathTracerReferenceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('path_tracer_reference_aov', Dlg);
end;

procedure ShowLandscapeGrassWpoDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('landscape_grass_nanite_wpo') then
    Exit;
  Dlg := TLandscapeGrassWpoForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('landscape_grass_nanite_wpo', Dlg);
end;

procedure ShowRbfPoseDriverDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('skeleton_curve_morph_pose_driver') then
    Exit;
  Dlg := TRbfPoseDriverForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('skeleton_curve_morph_pose_driver', Dlg);
end;

procedure ShowAudioInsightsModulationDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('audio_insights_modulation_matrix') then
    Exit;
  Dlg := TAudioInsightsModulationForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('audio_insights_modulation_matrix', Dlg);
end;

procedure ShowNavMeshInvokerPoolDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('smart_navmesh_invoker_octree') then
    Exit;
  Dlg := TNavMeshInvokerPoolForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('smart_navmesh_invoker_octree', Dlg);
end;

procedure ShowDataValidationGateDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('data_validation_changelist_gate') then
    Exit;
  Dlg := TDataValidationGateForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('data_validation_changelist_gate', Dlg);
end;

procedure ShowPcgSubdivisionGrammarDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pcg_surface_grammar_subdivision') then
    Exit;
  Dlg := TPcgSubdivisionGrammarForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pcg_surface_grammar_subdivision', Dlg);
end;

procedure ShowSequencerTimeWarpLayersDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('sequencer_anim_layer_timewarp') then
    Exit;
  Dlg := TSequencerTimeWarpLayersForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('sequencer_anim_layer_timewarp', Dlg);
end;

procedure ShowLumenCardAtlasDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('lumen_card_capture_radiosity_inspector') then
    Exit;
  Dlg := TLumenCardAtlasForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('lumen_card_capture_radiosity_inspector', Dlg);
end;

procedure ShowMemoryInsightsLlmDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('memory_insights_llm_alloc_tracker') then
    Exit;
  Dlg := TMemoryInsightsLlmForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('memory_insights_llm_alloc_tracker', Dlg);
end;

procedure ShowSvtVirtualTexturePoolDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('virtual_texture_streaming_mip_pool') then
    Exit;
  Dlg := TSvtVirtualTexturePoolForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('virtual_texture_streaming_mip_pool', Dlg);
end;

procedure ShowChaosCachePlayerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_destruction_cache_player') then
    Exit;
  Dlg := TChaosCachePlayerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_destruction_cache_player', Dlg);
end;

procedure ShowNaniteSkeletalSkinningDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('nanite_skeletal_mesh_skinning') then
    Exit;
  Dlg := TNaniteSkeletalSkinningForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('nanite_skeletal_mesh_skinning', Dlg);
end;

procedure ShowPsoPrecacheBundlingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pso_precache_shader_bundling') then
    Exit;
  Dlg := TPsoPrecacheBundlingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pso_precache_shader_bundling', Dlg);
end;

procedure ShowInstancedStructBagDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('instanced_struct_property_bag') then
    Exit;
  Dlg := TInstancedStructBagForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('instanced_struct_property_bag', Dlg);
end;

procedure ShowModelingCageBakerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('modeling_cage_attribute_baker') then
    Exit;
  Dlg := TModelingCageBakerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('modeling_cage_attribute_baker', Dlg);
end;

procedure ShowAnimNextScheduleDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('animnext_parallel_pose_schedule') then
    Exit;
  Dlg := TAnimNextScheduleForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('animnext_parallel_pose_schedule', Dlg);
end;

procedure ShowColorCorrectRegionsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('color_correct_regions_cdl') then
    Exit;
  Dlg := TColorCorrectRegionsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('color_correct_regions_cdl', Dlg);
end;

procedure ShowElectraImgMediaExrDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('electra_imgmedia_exr_streamer') then
    Exit;
  Dlg := TElectraImgMediaExrForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('electra_imgmedia_exr_streamer', Dlg);
end;

procedure ShowAssetAuditPakchunkDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('asset_audit_pakchunk_partitioner') then
    Exit;
  Dlg := TAssetAuditPakchunkForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('asset_audit_pakchunk_partitioner', Dlg);
end;

procedure ShowDaySequenceVaultDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('day_sequence_celestial_vault') then
    Exit;
  Dlg := TDaySequenceVaultForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('day_sequence_celestial_vault', Dlg);
end;

procedure ShowMetaHumanAnimatorSolveDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('metahuman_animator_depth_solve') then
    Exit;
  Dlg := TMetaHumanAnimatorSolveForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('metahuman_animator_depth_solve', Dlg);
end;

procedure ShowTextureGraphBakerDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('texture_graph_procedural_baker') then
    Exit;
  Dlg := TTextureGraphBakerForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('texture_graph_procedural_baker', Dlg);
end;

procedure ShowRewindDebuggerTraceDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('rewind_debugger_anim_trace') then
    Exit;
  Dlg := TRewindDebuggerTraceForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('rewind_debugger_anim_trace', Dlg);
end;

procedure ShowSwitchboardConcertDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('switchboard_multiuser_concert') then
    Exit;
  Dlg := TSwitchboardConcertForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('switchboard_multiuser_concert', Dlg);
end;

procedure ShowNetworkInsightsPushModelDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('network_insights_pushmodel_trace') then
    Exit;
  Dlg := TNetworkInsightsPushModelForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('network_insights_pushmodel_trace', Dlg);
end;

procedure ShowPixelInspectorRdgDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pixel_inspector_gbuffer_rdg') then
    Exit;
  Dlg := TPixelInspectorRdgForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pixel_inspector_gbuffer_rdg', Dlg);
end;

procedure ShowPcgGpuComputeHlslDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('pcg_gpu_compute_hlsl_spawner') then
    Exit;
  Dlg := TPcgGpuComputeHlslForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('pcg_gpu_compute_hlsl_spawner', Dlg);
end;

procedure ShowMaterialAnalyzerVgprDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('material_analyzer_vgpr_occupancy') then
    Exit;
  Dlg := TMaterialAnalyzerVgprForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('material_analyzer_vgpr_occupancy', Dlg);
end;

procedure ShowProjectLauncherDlcDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('project_launcher_dlc_cook_matrix') then
    Exit;
  Dlg := TProjectLauncherDlcForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('project_launcher_dlc_cook_matrix', Dlg);
end;

procedure ShowAnimationWarpingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('animation_warping_stride_slope') then
    Exit;
  Dlg := TAnimationWarpingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('animation_warping_stride_slope', Dlg);
end;

procedure ShowSkeletalMergeAnimSharingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('skeletal_mesh_merge_anim_sharing') then
    Exit;
  Dlg := TSkeletalMergeAnimSharingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('skeletal_mesh_merge_anim_sharing', Dlg);
end;

procedure ShowSubstrateGlintLutDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('substrate_glint_specular_lut') then
    Exit;
  Dlg := TSubstrateGlintLutForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('substrate_glint_specular_lut', Dlg);
end;

procedure ShowSparseVolumeTexVdbDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('sparse_volume_texture_vdb_streamer') then
    Exit;
  Dlg := TSparseVolumeTexVdbForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('sparse_volume_texture_vdb_streamer', Dlg);
end;

procedure ShowChaosFleshMusclesDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_flesh_muscle_fiber_dmm') then
    Exit;
  Dlg := TChaosFleshMusclesForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_flesh_muscle_fiber_dmm', Dlg);
end;

procedure ShowAudioMotorSimRpmDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('audio_motor_sim_granular_rpm') then
    Exit;
  Dlg := TAudioMotorSimRpmForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('audio_motor_sim_granular_rpm', Dlg);
end;

procedure ShowChaosNetworkedPhysicsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_async_networked_physics') then
    Exit;
  Dlg := TChaosNetworkedPhysicsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_async_networked_physics', Dlg);
end;

procedure ShowCameraLensFileFizDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('camera_calibration_ulensfile_fiz') then
    Exit;
  Dlg := TCameraLensFileFizForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('camera_calibration_ulensfile_fiz', Dlg);
end;

procedure ShowRigVmBytecodeOptDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('rigvm_bytecode_ast_optimizer') then
    Exit;
  Dlg := TRigVmBytecodeOptForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('rigvm_bytecode_ast_optimizer', Dlg);
end;

procedure ShowCsvProfilerPerfReportDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('csv_profiler_perfreport_gate') then
    Exit;
  Dlg := TCsvProfilerPerfReportForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('csv_profiler_perfreport_gate', Dlg);
end;

procedure ShowTemporalSuperResDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('temporal_super_resolution_tsr') then
    Exit;
  Dlg := TTemporalSuperResForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('temporal_super_resolution_tsr', Dlg);
end;

procedure ShowFastGeoStreamingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('fastgeo_streaming_world_partition') then
    Exit;
  Dlg := TFastGeoStreamingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('fastgeo_streaming_world_partition', Dlg);
end;

procedure ShowLumenHwrtHitLightingDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('lumen_hardware_rt_hit_lighting') then
    Exit;
  Dlg := TLumenHwrtHitLightingForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('lumen_hardware_rt_hit_lighting', Dlg);
end;

procedure ShowGasPredictionKeyDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('gameplay_ability_prediction_key') then
    Exit;
  Dlg := TGasPredictionKeyForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('gameplay_ability_prediction_key', Dlg);
end;

procedure ShowControlRigPhysicsDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('control_rig_physics_rigidbody_anim') then
    Exit;
  Dlg := TControlRigPhysicsForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('control_rig_physics_rigidbody_anim', Dlg);
end;

procedure ShowCommonLoadingScreenDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('common_loading_screen_shader_pipelining') then
    Exit;
  Dlg := TCommonLoadingScreenForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('common_loading_screen_shader_pipelining', Dlg);
end;

procedure ShowMassReplicationBubbleDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('mass_replication_iris_bubble') then
    Exit;
  Dlg := TMassReplicationBubbleForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('mass_replication_iris_bubble', Dlg);
end;

procedure ShowDynamicMeshBvhSculptDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('dynamic_mesh_bvh_boolean_sculpt') then
    Exit;
  Dlg := TDynamicMeshBvhSculptForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('dynamic_mesh_bvh_boolean_sculpt', Dlg);
end;

procedure ShowChaosVehicleAeroThermDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('chaos_vehicles_aerodynamics_downforce') then
    Exit;
  Dlg := TChaosVehicleAeroThermForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('chaos_vehicles_aerodynamics_downforce', Dlg);
end;

procedure ShowAutomationDriverSlateDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('unreal_automation_driver_slate_uitest') then
    Exit;
  Dlg := TAutomationDriverSlateForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('unreal_automation_driver_slate_uitest', Dlg);
end;

procedure ShowMovieRenderGraphDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('movie_render_graph_layers_cryptomatte') then
    Exit;
  Dlg := TMovieRenderGraphForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('movie_render_graph_layers_cryptomatte', Dlg);
end;

procedure ShowLiveLinkHubRouterDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('live_link_hub_timecode_router') then
    Exit;
  Dlg := TLiveLinkHubRouterForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('live_link_hub_timecode_router', Dlg);
end;

procedure ShowCharacterTrajectoryPredDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('motion_trajectory_character_predictor') then
    Exit;
  Dlg := TCharacterTrajectoryPredForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('motion_trajectory_character_predictor', Dlg);
end;

procedure ShowMetaSoundBuilderGraphDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('metasound_builder_dynamic_patch') then
    Exit;
  Dlg := TMetaSoundBuilderGraphForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('metasound_builder_dynamic_patch', Dlg);
end;

procedure ShowLandscapePatchStackDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('landscape_patch_nondestructive_stack') then
    Exit;
  Dlg := TLandscapePatchStackForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('landscape_patch_nondestructive_stack', Dlg);
end;

procedure ShowNiagaraVectorVmSimdDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('niagara_vectorvm_simd_optimizer') then
    Exit;
  Dlg := TNiagaraVectorVmSimdForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('niagara_vectorvm_simd_optimizer', Dlg);
end;

procedure ShowEnhancedInputComboAuditDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('enhanced_input_combo_keybind_auditor') then
    Exit;
  Dlg := TEnhancedInputComboAuditForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('enhanced_input_combo_keybind_auditor', Dlg);
end;

procedure ShowSlatePostBufferBlurDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('slate_postbuffer_ui_blur_mask') then
    Exit;
  Dlg := TSlatePostBufferBlurForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('slate_postbuffer_ui_blur_mask', Dlg);
end;

procedure ShowTaskGraphSchedulerProfDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('taskgraph_lowlevel_scheduler_insights') then
    Exit;
  Dlg := TTaskGraphSchedulerProfForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('taskgraph_lowlevel_scheduler_insights', Dlg);
end;

procedure ShowIoStoreOnDemandHttpDialog(const Frame: TDesignFrame);
var
  Dlg: TForm;
begin
  if not Frame.CanCreateNonModalStudio('iostore_ondemand_http_chunk_streamer') then
    Exit;
  Dlg := TIoStoreOnDemandHttpForm.CreateStudio(Frame, Frame.DesignRoot, Frame.CurrentDesignOwner,
    @Frame.NprStudioModifiedCallback);
  Frame.PresentStudioForm('iostore_ondemand_http_chunk_streamer', Dlg);
end;

function LaunchEditorStudioById(const Frame: TDesignFrame; const AStudioId: String): Boolean;
type
  TFrameStudioProc = procedure(const Frame: TDesignFrame);
  TStudioEntry = record
    Id: String;
    Proc: TFrameStudioProc;
  end;
const
  Entries: array [0..211] of TStudioEntry = (
    (Id: 'time_of_day'; Proc: @ShowTimeOfDayStudioDialog),
    (Id: 'foliage_biome'; Proc: @ShowFoliageBiomeDialog),
    (Id: 'water_studio'; Proc: @ShowWaterStudioDialog),
    (Id: 'material_graph'; Proc: @ShowMaterialGraphDialog),
    (Id: 'particle_studio'; Proc: @ShowParticleStudioDialog),
    (Id: 'post_process'; Proc: @ShowPostProcessStudioDialog),
    (Id: 'decal_studio'; Proc: @ShowDecalStudioDialog),
    (Id: 'variant_manager'; Proc: @ShowVariantManagerDialog),
    (Id: 'csg_studio'; Proc: @ShowCsgStudioDialog),
    (Id: 'modular_snap'; Proc: @ShowModularSnapDialog),
    (Id: 'spline_studio'; Proc: @ShowSplineStudioDialog),
    (Id: 'destructible'; Proc: @ShowDestructibleDialog),
    (Id: 'cloth_studio'; Proc: @ShowClothStudioDialog),
    (Id: 'ability_studio'; Proc: @ShowAbilityStudioDialog),
    (Id: 'utility_ai'; Proc: @ShowUtilityAiDialog),
    (Id: 'nav_network'; Proc: @ShowNavNetworkDialog),
    (Id: 'state_graph'; Proc: @ShowStateGraphDialog),
    (Id: 'ik_rig'; Proc: @ShowIkRigDialog),
    (Id: 'dialogue_quest'; Proc: @ShowDialogueQuestDialog),
    (Id: 'data_table'; Proc: @ShowDataTableStudioDialog),
    (Id: 'sequencer'; Proc: @ShowSequencerDialog),
    (Id: 'virtual_camera'; Proc: @ShowVirtualCameraDialog),
    (Id: 'audio_mixer'; Proc: @ShowAudioMixerDialog),
    (Id: 'input_studio'; Proc: @ShowInputStudioDialog),
    (Id: 'frame_profiler'; Proc: @ShowFrameProfilerDialog),
    (Id: 'save_replay'; Proc: @ShowSaveReplayDialog),
    (Id: 'asset_graph'; Proc: @ShowAssetGraphDialog),
    (Id: 'localization'; Proc: @ShowLocalizationDialog),
    (Id: 'vehicle_studio'; Proc: @ShowVehicleStudioDialog),
    (Id: 'blend_montage'; Proc: @ShowBlendMontageDialog),
    (Id: 'eqs_studio'; Proc: @ShowEqsStudioDialog),
    (Id: 'inventory_studio'; Proc: @ShowInventoryStudioDialog),
    (Id: 'netcode_studio'; Proc: @ShowNetcodeStudioDialog),
    (Id: 'metasound_studio'; Proc: @ShowMetaSoundStudioDialog),
    (Id: 'tilemap_studio'; Proc: @ShowTilemapStudioDialog),
    (Id: 'volumetric_studio'; Proc: @ShowVolumetricStudioDialog),
    (Id: 'geometry_script'; Proc: @ShowGeometryScriptDialog),
    (Id: 'playtest_gauntlet'; Proc: @ShowPlaytestGauntletDialog),
    (Id: 'motion_matching'; Proc: @ShowMotionMatchingDialog),
    (Id: 'mass_entity'; Proc: @ShowMassEntityDialog),
    (Id: 'voxel_studio'; Proc: @ShowVoxelStudioDialog),
    (Id: 'fluid_studio'; Proc: @ShowFluidStudioDialog),
    (Id: 'ragdoll_studio'; Proc: @ShowRagdollStudioDialog),
    (Id: 'commonui_mvvm'; Proc: @ShowCommonUiStudioDialog),
    (Id: 'hlod_studio'; Proc: @ShowHlodStudioDialog),
    (Id: 'ribbon_studio'; Proc: @ShowRibbonStudioDialog),
    (Id: 'settlement_studio'; Proc: @ShowSettlementStudioDialog),
    (Id: 'telemetry_insights'; Proc: @ShowTelemetryInsightsDialog),
    (Id: 'state_tree'; Proc: @ShowStateTreeDialog),
    (Id: 'control_rig'; Proc: @ShowControlRigDialog),
    (Id: 'spring_arm'; Proc: @ShowSpringArmDialog),
    (Id: 'erosion_studio'; Proc: @ShowErosionStudioDialog),
    (Id: 'mega_lights'; Proc: @ShowMegaLightsDialog),
    (Id: 'gameplay_cue'; Proc: @ShowGameplayCueDialog),
    (Id: 'data_layers'; Proc: @ShowDataLayersDialog),
    (Id: 'jiggle_bone'; Proc: @ShowJiggleBoneDialog),
    (Id: 'soundscape_studio'; Proc: @ShowSoundscapeDialog),
    (Id: 'regression_harness'; Proc: @ShowRegressionHarnessDialog),
    (Id: 'chooser_table'; Proc: @ShowChooserTableDialog),
    (Id: 'groom_studio'; Proc: @ShowGroomStudioDialog),
    (Id: 'traversal_studio'; Proc: @ShowTraversalStudioDialog),
    (Id: 'rvt_studio'; Proc: @ShowRvtStudioDialog),
    (Id: 'mover_studio'; Proc: @ShowMoverStudioDialog),
    (Id: 'camera_rail'; Proc: @ShowCameraRailDialog),
    (Id: 'meshlet_studio'; Proc: @ShowMeshletStudioDialog),
    (Id: 'tet_softbody'; Proc: @ShowTetSoftBodyDialog),
    (Id: 'mass_traffic'; Proc: @ShowMassTrafficDialog),
    (Id: 'live_cook_auditor'; Proc: @ShowLiveCookAuditorDialog),
    (Id: 'surface_gi'; Proc: @ShowSurfaceGiStudioDialog),
    (Id: 'contextual_anim'; Proc: @ShowContextualAnimDialog),
    (Id: 'targeting_studio'; Proc: @ShowTargetingStudioDialog),
    (Id: 'mutable_studio'; Proc: @ShowMutableStudioDialog),
    (Id: 'river_studio'; Proc: @ShowRiverStudioDialog),
    (Id: 'occluder_fader'; Proc: @ShowOccluderFaderDialog),
    (Id: 'gameplay_debugger'; Proc: @ShowGameplayDebuggerDialog),
    (Id: 'wind_studio'; Proc: @ShowWindStudioDialog),
    (Id: 'preload_studio'; Proc: @ShowPreloadStudioDialog),
    (Id: 'collab_presence'; Proc: @ShowCollabPresenceDialog),
    (Id: 'substrate_studio'; Proc: @ShowSubstrateStudioDialog),
    (Id: 'fire_grid_2d'; Proc: @ShowFireGrid2DDialog),
    (Id: 'gameplay_messenger'; Proc: @ShowGameplayMessengerDialog),
    (Id: 'octahedral_impostor'; Proc: @ShowOctahedralImpostorDialog),
    (Id: 'pose_snapshot'; Proc: @ShowPoseSnapshotDialog),
    (Id: 'macro_recorder'; Proc: @ShowMacroRecorderDialog),
    (Id: 'gravity_field'; Proc: @ShowGravityFieldDialog),
    (Id: 'cloud_shadows'; Proc: @ShowCloudShadowsDialog),
    (Id: 'prefab_diff_merge'; Proc: @ShowPrefabDiffMergeDialog),
    (Id: 'ballistic_studio'; Proc: @ShowBallisticStudioDialog),
    (Id: 'acoustic_space'; Proc: @ShowAcousticSpaceDialog),
    (Id: 'budget_treemap'; Proc: @ShowBudgetTreemapDialog),
    (Id: 'lod_instancing'; Proc: @ShowLodInstancingDialog),
    (Id: 'shader_complexity'; Proc: @ShowShaderComplexityDialog),
    (Id: 'blueprint_editor'; Proc: @ShowBlueprintEditorDialog),
    (Id: 'pcg_graph'; Proc: @ShowPcgGraphDialog),
    (Id: 'anim_blueprint'; Proc: @ShowAnimBlueprintDialog),
    (Id: 'behavior_tree'; Proc: @ShowBehaviorTreeDialog),
    (Id: 'niagara_stack'; Proc: @ShowNiagaraStackDialog),
    (Id: 'umg_widget_anim'; Proc: @ShowWidgetAnimDialog),
    (Id: 'ik_retargeter'; Proc: @ShowIkRetargeterDialog),
    (Id: 'physics_asset_phat'; Proc: @ShowPhysicsAssetDialog),
    (Id: 'uv_editor'; Proc: @ShowUvEditorDialog),
    (Id: 'level_instance_ofpa'; Proc: @ShowLevelInstanceDialog),
    (Id: 'material_instance'; Proc: @ShowMaterialInstanceDialog),
    (Id: 'static_skeletal_mesh_editor'; Proc: @ShowMeshEditorDialog),
    (Id: 'recast_navmesh'; Proc: @ShowRecastNavMeshDialog),
    (Id: 'landscape_layers_splines'; Proc: @ShowLandscapeLayersDialog),
    (Id: 'blueprint_scs_viewport'; Proc: @ShowBlueprintScsDialog),
    (Id: 'mesh_vertex_paint'; Proc: @ShowVertexPaintDialog),
    (Id: 'take_recorder_livelink'; Proc: @ShowTakeRecorderDialog),
    (Id: 'interchange_pipeline'; Proc: @ShowInterchangeDialog),
    (Id: 'lightmass_baker'; Proc: @ShowLightmassBakerDialog),
    (Id: 'remote_control_preset'; Proc: @ShowRemoteControlDialog),
    (Id: 'dockable_workspace'; Proc: @ShowDockableWorkspaceDialog),
    (Id: 'subeditor_3d_viewports'; Proc: @ShowSubEditorViewportDialog),
    (Id: 'gltf_skin_binding'; Proc: @ShowGltfSkinBindingDialog),
    (Id: 'x3d_mesh_buffer_binding'; Proc: @ShowX3DMeshBufferBindingDialog),
    (Id: 'glsl_effect_codegen'; Proc: @ShowGlslEffectCodegenDialog),
    (Id: 'pie_live_graph_debugger'; Proc: @ShowPieLiveGraphDebuggerDialog),
    (Id: 'gpu_instanced_batches'; Proc: @ShowGpuInstancedBatchesDialog),
    (Id: 'gpu_niagara_renderer'; Proc: @ShowGpuNiagaraRendererDialog),
    (Id: 'asset_reference_viewer'; Proc: @ShowAssetReferenceViewerDialog),
    (Id: 'rhi_compute_bridge'; Proc: @ShowRhiComputeBridgeDialog),
    (Id: 'movie_render_queue'; Proc: @ShowMovieRenderQueueDialog),
    (Id: 'virtual_shadow_maps'; Proc: @ShowVirtualShadowMapsDialog),
    (Id: 'pcg_biome_core'; Proc: @ShowPcgBiomeCoreDialog),
    (Id: 'chaos_visual_debugger'; Proc: @ShowChaosVisualDebuggerDialog),
    (Id: 'metahuman_riglogic'; Proc: @ShowMetaHumanRigLogicDialog),
    (Id: 'modular_control_rig'; Proc: @ShowModularControlRigDialog),
    (Id: 'gameplay_camera_system'; Proc: @ShowGameplayCameraSystemDialog),
    (Id: 'zen_ddc_iostore'; Proc: @ShowZenDdcIoStoreDialog),
    (Id: 'pixel_streaming_2'; Proc: @ShowPixelStreaming2Dialog),
    (Id: 'functional_test_frontend'; Proc: @ShowFunctionalTestFrontendDialog),
    (Id: 'dataflow_fracture_graph'; Proc: @ShowDataflowFractureDialog),
    (Id: 'chaos_cloth_panel_dataflow'; Proc: @ShowChaosClothPanelDialog),
    (Id: 'nanite_tessellation_displacement'; Proc: @ShowNaniteTessellationDialog),
    (Id: 'local_fog_heterogeneous_volumes'; Proc: @ShowHeterogeneousVolumesDialog),
    (Id: 'skeletal_deformer_ml_nni'; Proc: @ShowSkeletalDeformerMlDialog),
    (Id: 'ndisplay_icvfx_stage'; Proc: @ShowNDisplayIcvfxDialog),
    (Id: 'dmx_lighting_console'; Proc: @ShowDmxLightingConsoleDialog),
    (Id: 'mass_smartobject_zonegraph'; Proc: @ShowZoneGraphSmartObjectsDialog),
    (Id: 'world_partition_2d_grid'; Proc: @ShowWorldPartition2dGridDialog),
    (Id: 'unreal_horde_uba_ci'; Proc: @ShowUnrealHordeUbaDialog),
    (Id: 'usd_stage_layer_composer'; Proc: @ShowUsdStageLayerDialog),
    (Id: 'composure_cg_plate_compositor'; Proc: @ShowComposurePlateDialog),
    (Id: 'motion_design_cloner_effectors'; Proc: @ShowMotionDesignClonerDialog),
    (Id: 'chaos_modular_vehicle_sim'; Proc: @ShowChaosModularVehicleDialog),
    (Id: 'water_zone_jonswap_swell'; Proc: @ShowWaterBuoyancyPontoonsDialog),
    (Id: 'niagara_fluids_flip_grid3d'; Proc: @ShowNiagaraFluidsGrid3dDialog),
    (Id: 'mass_avoidance_navmesh_lanes'; Proc: @ShowMassAvoidanceLodDialog),
    (Id: 'retargeted_root_motion_warping'; Proc: @ShowMotionWarpingWindowsDialog),
    (Id: 'widget_reflector_slate_insights'; Proc: @ShowWidgetReflectorSlateDialog),
    (Id: 'zen_cook_on_the_fly_streaming'; Proc: @ShowZenCookOnTheFlyDialog),
    (Id: 'path_tracer_reference_aov'; Proc: @ShowPathTracerReferenceDialog),
    (Id: 'landscape_grass_nanite_wpo'; Proc: @ShowLandscapeGrassWpoDialog),
    (Id: 'skeleton_curve_morph_pose_driver'; Proc: @ShowRbfPoseDriverDialog),
    (Id: 'audio_insights_modulation_matrix'; Proc: @ShowAudioInsightsModulationDialog),
    (Id: 'smart_navmesh_invoker_octree'; Proc: @ShowNavMeshInvokerPoolDialog),
    (Id: 'data_validation_changelist_gate'; Proc: @ShowDataValidationGateDialog),
    (Id: 'pcg_surface_grammar_subdivision'; Proc: @ShowPcgSubdivisionGrammarDialog),
    (Id: 'sequencer_anim_layer_timewarp'; Proc: @ShowSequencerTimeWarpLayersDialog),
    (Id: 'lumen_card_capture_radiosity_inspector'; Proc: @ShowLumenCardAtlasDialog),
    (Id: 'memory_insights_llm_alloc_tracker'; Proc: @ShowMemoryInsightsLlmDialog),
    (Id: 'virtual_texture_streaming_mip_pool'; Proc: @ShowSvtVirtualTexturePoolDialog),
    (Id: 'chaos_destruction_cache_player'; Proc: @ShowChaosCachePlayerDialog),
    (Id: 'nanite_skeletal_mesh_skinning'; Proc: @ShowNaniteSkeletalSkinningDialog),
    (Id: 'pso_precache_shader_bundling'; Proc: @ShowPsoPrecacheBundlingDialog),
    (Id: 'instanced_struct_property_bag'; Proc: @ShowInstancedStructBagDialog),
    (Id: 'modeling_cage_attribute_baker'; Proc: @ShowModelingCageBakerDialog),
    (Id: 'animnext_parallel_pose_schedule'; Proc: @ShowAnimNextScheduleDialog),
    (Id: 'color_correct_regions_cdl'; Proc: @ShowColorCorrectRegionsDialog),
    (Id: 'electra_imgmedia_exr_streamer'; Proc: @ShowElectraImgMediaExrDialog),
    (Id: 'asset_audit_pakchunk_partitioner'; Proc: @ShowAssetAuditPakchunkDialog),
    (Id: 'day_sequence_celestial_vault'; Proc: @ShowDaySequenceVaultDialog),
    (Id: 'metahuman_animator_depth_solve'; Proc: @ShowMetaHumanAnimatorSolveDialog),
    (Id: 'texture_graph_procedural_baker'; Proc: @ShowTextureGraphBakerDialog),
    (Id: 'rewind_debugger_anim_trace'; Proc: @ShowRewindDebuggerTraceDialog),
    (Id: 'switchboard_multiuser_concert'; Proc: @ShowSwitchboardConcertDialog),
    (Id: 'network_insights_pushmodel_trace'; Proc: @ShowNetworkInsightsPushModelDialog),
    (Id: 'pixel_inspector_gbuffer_rdg'; Proc: @ShowPixelInspectorRdgDialog),
    (Id: 'pcg_gpu_compute_hlsl_spawner'; Proc: @ShowPcgGpuComputeHlslDialog),
    (Id: 'material_analyzer_vgpr_occupancy'; Proc: @ShowMaterialAnalyzerVgprDialog),
    (Id: 'project_launcher_dlc_cook_matrix'; Proc: @ShowProjectLauncherDlcDialog),
    (Id: 'animation_warping_stride_slope'; Proc: @ShowAnimationWarpingDialog),
    (Id: 'skeletal_mesh_merge_anim_sharing'; Proc: @ShowSkeletalMergeAnimSharingDialog),
    (Id: 'substrate_glint_specular_lut'; Proc: @ShowSubstrateGlintLutDialog),
    (Id: 'sparse_volume_texture_vdb_streamer'; Proc: @ShowSparseVolumeTexVdbDialog),
    (Id: 'chaos_flesh_muscle_fiber_dmm'; Proc: @ShowChaosFleshMusclesDialog),
    (Id: 'audio_motor_sim_granular_rpm'; Proc: @ShowAudioMotorSimRpmDialog),
    (Id: 'chaos_async_networked_physics'; Proc: @ShowChaosNetworkedPhysicsDialog),
    (Id: 'camera_calibration_ulensfile_fiz'; Proc: @ShowCameraLensFileFizDialog),
    (Id: 'rigvm_bytecode_ast_optimizer'; Proc: @ShowRigVmBytecodeOptDialog),
    (Id: 'csv_profiler_perfreport_gate'; Proc: @ShowCsvProfilerPerfReportDialog),
    (Id: 'temporal_super_resolution_tsr'; Proc: @ShowTemporalSuperResDialog),
    (Id: 'fastgeo_streaming_world_partition'; Proc: @ShowFastGeoStreamingDialog),
    (Id: 'lumen_hardware_rt_hit_lighting'; Proc: @ShowLumenHwrtHitLightingDialog),
    (Id: 'gameplay_ability_prediction_key'; Proc: @ShowGasPredictionKeyDialog),
    (Id: 'control_rig_physics_rigidbody_anim'; Proc: @ShowControlRigPhysicsDialog),
    (Id: 'common_loading_screen_shader_pipelining'; Proc: @ShowCommonLoadingScreenDialog),
    (Id: 'mass_replication_iris_bubble'; Proc: @ShowMassReplicationBubbleDialog),
    (Id: 'dynamic_mesh_bvh_boolean_sculpt'; Proc: @ShowDynamicMeshBvhSculptDialog),
    (Id: 'chaos_vehicles_aerodynamics_downforce'; Proc: @ShowChaosVehicleAeroThermDialog),
    (Id: 'unreal_automation_driver_slate_uitest'; Proc: @ShowAutomationDriverSlateDialog),
    (Id: 'movie_render_graph_layers_cryptomatte'; Proc: @ShowMovieRenderGraphDialog),
    (Id: 'live_link_hub_timecode_router'; Proc: @ShowLiveLinkHubRouterDialog),
    (Id: 'motion_trajectory_character_predictor'; Proc: @ShowCharacterTrajectoryPredDialog),
    (Id: 'metasound_builder_dynamic_patch'; Proc: @ShowMetaSoundBuilderGraphDialog),
    (Id: 'landscape_patch_nondestructive_stack'; Proc: @ShowLandscapePatchStackDialog),
    (Id: 'niagara_vectorvm_simd_optimizer'; Proc: @ShowNiagaraVectorVmSimdDialog),
    (Id: 'enhanced_input_combo_keybind_auditor'; Proc: @ShowEnhancedInputComboAuditDialog),
    (Id: 'slate_postbuffer_ui_blur_mask'; Proc: @ShowSlatePostBufferBlurDialog),
    (Id: 'taskgraph_lowlevel_scheduler_insights'; Proc: @ShowTaskGraphSchedulerProfDialog),
    (Id: 'iostore_ondemand_http_chunk_streamer'; Proc: @ShowIoStoreOnDemandHttpDialog)
  );
var
  I: Integer;
begin
  if Frame = nil then
    Exit(False);
  if SameText(AStudioId, 'terrain_brush') then begin Frame.ToggleTerrainBrushMode; Exit(True); end;
  if SameText(AStudioId, 'scatter_brush') then begin Frame.ToggleScatterBrushMode; Exit(True); end;
  if SameText(AStudioId, 'world_minimap') then begin Frame.ShowWorldMinimapDialog; Exit(True); end;
  if SameText(AStudioId, 'npr_shader') then begin Frame.OpenNprShaderStudio; Exit(True); end;
  if SameText(AStudioId, 'prefab_overrides') then begin Frame.ShowPrefabOverridesDialog; Exit(True); end;
  if SameText(AStudioId, 'review_pins') then begin Frame.ShowDesignAnnotationsDialog; Exit(True); end;
  if SameText(AStudioId, 'sandboxes_diff') then begin Frame.ShowDesignSandboxesAndDiffDialog; Exit(True); end;
  if SameText(AStudioId, 'responsive_sim') then begin Frame.ShowResponsiveSimDialog; Exit(True); end;
  for I := 0 to High(Entries) do
    if SameText(AStudioId, Entries[I].Id) then
    begin
      Entries[I].Proc(Frame);
      Exit(True);
    end;
  Result := False;
end;

end.

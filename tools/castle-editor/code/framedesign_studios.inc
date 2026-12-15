{%MainUnit framedesign.pas}
{
  Copyright 2018-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Unified 220-Studio Launcher Registry, Modal/Non-Modal Window Routing & Studio Dialogs. }
{ Non-Linear Cinematic Sequencer & Multi-Track Timeline (Phase 287) ---------- }

procedure TDesignFrame.SequencerRefreshViewportCallback;
var
  InspectorType: TInspectorType;
begin
  if CastleControl <> nil then
    CastleControl.Invalidate;
  for InspectorType in TInspectorType do
    if Inspector[InspectorType] <> nil then
      Inspector[InspectorType].RefreshPropertyValues;
end;

procedure TDesignFrame.ShowSequencerDialog;
var
  InitComp: TComponent;
  Dlg: TSequencerForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TSequencerForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

{ Visual State Machine & Behavior Tree Graph Studio (Phase 288) -------------- }

procedure TDesignFrame.ShowStateGraphDialog;
var
  InitComp: TComponent;
  Dlg: TStateGraphForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TStateGraphForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

{ Real-Time 3D VFX Particle Emitter & Preset Studio (Phase 289) -------------- }

procedure TDesignFrame.ShowParticleStudioDialog;
var
  InitComp: TComponent;
  Dlg: TParticleStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TParticleStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

{ AI Waypoint Patrol Networks, A* NavGrid & Perception Studio (Phase 290) ---- }

procedure TDesignFrame.ShowNavNetworkDialog;
var
  InitComp: TComponent;
  Dlg: TNavNetworkForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TNavNetworkForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowAudioMixerDialog;
var
  InitComp: TComponent;
  Dlg: TAudioMixerForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TAudioMixerForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowAssetGraphDialog;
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
  if StartsText('castle-data:/', DesignUrl) then
    RelDesign := Copy(DesignUrl, Length('castle-data:/') + 1, MaxInt);

  Dlg := TAssetGraphForm.CreateStudio(Self, DataDir, RelDesign);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.ShowPostProcessStudioDialog;
var
  InitComp: TComponent;
  Dlg: TPostProcessStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TPostProcessStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowLocalizationDialog;
var
  Dlg: TLocalizationForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TLocalizationForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ResponsiveToggleGuidesCallback(const AEnabled: Boolean;
  const AProfile: TResponsiveDeviceProfileKind);
begin
  FShowResponsiveSafeAreaGuides := AEnabled;
  FActiveResponsiveProfile := AProfile;
  CastleControl.Invalidate;
end;

procedure TDesignFrame.ShowResponsiveSimDialog;
var
  Dlg: TResponsiveSimForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TResponsiveSimForm.CreateStudio(Self, FDesignRoot,
    FShowResponsiveSafeAreaGuides, FActiveResponsiveProfile,
    @ResponsiveToggleGuidesCallback);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.ShowVariantManagerDialog;
var
  InitComp: TComponent;
  Dlg: TVariantManagerForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TVariantManagerForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSplineStudioDialog;
var
  InitComp: TComponent;
  SpawnPos, CamPos, CamDir, CamUp: TVector3;
  Vp: TCastleViewport;
  Dlg: TSplineStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  SpawnPos := TVector3.Zero;
  Vp := CurrentViewport;
  if (Vp <> nil) and (Vp.InternalCamera <> nil) then
  begin
    Vp.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
    SpawnPos := CamPos + CamDir * 6.0;
    SpawnPos.Y := Max(0.0, SpawnPos.Y - 1.5);
  end;

  Dlg := TSplineStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowDecalStudioDialog;
var
  InitComp: TComponent;
  CamPos, CamDir, CamUp: TVector3;
  Vp: TCastleViewport;
  WorldRef: TCastleAbstractRootTransform;
  Dlg: TDecalStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  CamPos := Vector3(0.0, 5.0, 8.0);
  CamDir := Vector3(0.0, -0.5, -0.86).Normalize;
  WorldRef := nil;
  Vp := CurrentViewport;
  if Vp <> nil then
  begin
    WorldRef := Vp.Items;
    if Vp.InternalCamera <> nil then
      Vp.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
  end;

  Dlg := TDecalStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    WorldRef, CamPos, CamDir,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTimeOfDayStudioDialog;
var
  InitComp: TComponent;
  Dlg: TTimeOfDayStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TTimeOfDayStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowDataTableStudioDialog;
var
  InitComp: TComponent;
  Dlg: TDataTableStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TDataTableStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowModularSnapDialog;
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TModularSnapForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  SpawnPos := CameraAheadSpawnPos(8.0, 0.0);

  Dlg := TModularSnapForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowDialogueQuestDialog;
var
  InitComp: TComponent;
  Dlg: TDialogueQuestForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  Dlg := TDialogueQuestForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowFoliageBiomeDialog;
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TFoliageBiomeForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  SpawnPos := CameraAheadSpawnPos(12.0, 4.0);

  Dlg := TFoliageBiomeForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowIkRigDialog;
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TIkRigForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  SpawnPos := CameraAheadSpawnPos(4.5, 0.0);

  Dlg := TIkRigForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowDestructibleDialog;
var
  InitComp: TComponent;
  SpawnPos: TVector3;
  Dlg: TDestructibleForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := PrimarySelectedComponent;

  SpawnPos := CameraAheadSpawnPos(5.0, 0.0);

  Dlg := TDestructibleForm.CreateStudio(Self, FDesignRoot, DesignOwner, InitComp,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowFrameProfilerDialog;
var
  Dlg: TFrameProfilerForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TFrameProfilerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMaterialGraphDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  SelTrans: TCastleTransform;
  Dlg: TMaterialGraphForm;
begin
  if FDesignRoot = nil then
    Exit;
  SelTrans := nil;
  GetSelected(Selected, SelectedCount);
  try
    if (SelectedCount > 0) and (Selected[0] is TCastleTransform) then
      SelTrans := TCastleTransform(Selected[0]);
  finally
    FreeAndNil(Selected);
  end;

  Dlg := TMaterialGraphForm.CreateStudio(Self, FDesignRoot, DesignOwner, SelTrans,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowWaterStudioDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  SelTrans: TCastleTransform;
  CamP, CamD, CamU, SpawnPos: TVector3;
  Dlg: TWaterStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  SelTrans := nil;
  GetSelected(Selected, SelectedCount);
  try
    if (SelectedCount > 0) and (Selected[0] is TCastleTransform) then
      SelTrans := TCastleTransform(Selected[0]);
  finally
    FreeAndNil(Selected);
  end;

  SpawnPos := CameraAheadSpawnPos(8.0, 0.0);

  Dlg := TWaterStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, SelTrans,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowCsgStudioDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  SelTrans: TCastleTransform;
  CamP, CamD, CamU, SpawnPos: TVector3;
  Dlg: TCsgStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  SelTrans := nil;
  GetSelected(Selected, SelectedCount);
  try
    if (SelectedCount > 0) and (Selected[0] is TCastleTransform) then
      SelTrans := TCastleTransform(Selected[0]);
  finally
    FreeAndNil(Selected);
  end;

  SpawnPos := CameraAheadSpawnPos(10.0, 0.0);

  Dlg := TCsgStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, SelTrans,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowAbilityStudioDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  SelTrans: TCastleTransform;
  CamP, CamD, CamU, SpawnPos: TVector3;
  Dlg: TAbilityStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  SelTrans := nil;
  GetSelected(Selected, SelectedCount);
  try
    if (SelectedCount > 0) and (Selected[0] is TCastleTransform) then
      SelTrans := TCastleTransform(Selected[0]);
  finally
    FreeAndNil(Selected);
  end;

  SpawnPos := CameraAheadSpawnPos(6.0, 0.0);

  Dlg := TAbilityStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner, SelTrans,
    SpawnPos,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowInputStudioDialog;
var
  Dlg: TInputStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TInputStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowVirtualCameraDialog;
var
  Dlg: TVirtualCameraForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TVirtualCameraForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowClothStudioDialog;
var
  Dlg: TClothStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TClothStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowUtilityAiDialog;
var
  Dlg: TUtilityAiForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TUtilityAiForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSaveReplayDialog;
var
  Dlg: TSaveReplayForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSaveReplayForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

function TDesignFrame.LaunchStudioById(const AStudioId: String): Boolean;
type
  TStudioActionProc = procedure of object;
  TStudioDispatchEntry = record
    Id: String;
    Proc: TStudioActionProc;
  end;
var
  Entries: array [0..219] of TStudioDispatchEntry;
  I: Integer;
begin
  Entries[0].Id := 'terrain_brush'; Entries[0].Proc := @ToggleTerrainBrushMode;
  Entries[1].Id := 'scatter_brush'; Entries[1].Proc := @ToggleScatterBrushMode;
  Entries[2].Id := 'world_minimap'; Entries[2].Proc := @ShowWorldMinimapDialog;
  Entries[3].Id := 'time_of_day'; Entries[3].Proc := @ShowTimeOfDayStudioDialog;
  Entries[4].Id := 'foliage_biome'; Entries[4].Proc := @ShowFoliageBiomeDialog;
  Entries[5].Id := 'water_studio'; Entries[5].Proc := @ShowWaterStudioDialog;
  Entries[6].Id := 'material_graph'; Entries[6].Proc := @ShowMaterialGraphDialog;
  Entries[7].Id := 'npr_shader'; Entries[7].Proc := @OpenNprShaderStudio;
  Entries[8].Id := 'particle_studio'; Entries[8].Proc := @ShowParticleStudioDialog;
  Entries[9].Id := 'post_process'; Entries[9].Proc := @ShowPostProcessStudioDialog;
  Entries[10].Id := 'decal_studio'; Entries[10].Proc := @ShowDecalStudioDialog;
  Entries[11].Id := 'variant_manager'; Entries[11].Proc := @ShowVariantManagerDialog;
  Entries[12].Id := 'csg_studio'; Entries[12].Proc := @ShowCsgStudioDialog;
  Entries[13].Id := 'modular_snap'; Entries[13].Proc := @ShowModularSnapDialog;
  Entries[14].Id := 'spline_studio'; Entries[14].Proc := @ShowSplineStudioDialog;
  Entries[15].Id := 'prefab_overrides'; Entries[15].Proc := @ShowPrefabOverridesDialog;
  Entries[16].Id := 'destructible'; Entries[16].Proc := @ShowDestructibleDialog;
  Entries[17].Id := 'cloth_studio'; Entries[17].Proc := @ShowClothStudioDialog;
  Entries[18].Id := 'ability_studio'; Entries[18].Proc := @ShowAbilityStudioDialog;
  Entries[19].Id := 'utility_ai'; Entries[19].Proc := @ShowUtilityAiDialog;
  Entries[20].Id := 'nav_network'; Entries[20].Proc := @ShowNavNetworkDialog;
  Entries[21].Id := 'state_graph'; Entries[21].Proc := @ShowStateGraphDialog;
  Entries[22].Id := 'ik_rig'; Entries[22].Proc := @ShowIkRigDialog;
  Entries[23].Id := 'dialogue_quest'; Entries[23].Proc := @ShowDialogueQuestDialog;
  Entries[24].Id := 'data_table'; Entries[24].Proc := @ShowDataTableStudioDialog;
  Entries[25].Id := 'sequencer'; Entries[25].Proc := @ShowSequencerDialog;
  Entries[26].Id := 'virtual_camera'; Entries[26].Proc := @ShowVirtualCameraDialog;
  Entries[27].Id := 'audio_mixer'; Entries[27].Proc := @ShowAudioMixerDialog;
  Entries[28].Id := 'input_studio'; Entries[28].Proc := @ShowInputStudioDialog;
  Entries[29].Id := 'frame_profiler'; Entries[29].Proc := @ShowFrameProfilerDialog;
  Entries[30].Id := 'save_replay'; Entries[30].Proc := @ShowSaveReplayDialog;
  Entries[31].Id := 'review_pins'; Entries[31].Proc := @ShowDesignAnnotationsDialog;
  Entries[32].Id := 'sandboxes_diff'; Entries[32].Proc := @ShowDesignSandboxesAndDiffDialog;
  Entries[33].Id := 'asset_graph'; Entries[33].Proc := @ShowAssetGraphDialog;
  Entries[34].Id := 'localization'; Entries[34].Proc := @ShowLocalizationDialog;
  Entries[35].Id := 'responsive_sim'; Entries[35].Proc := @ShowResponsiveSimDialog;
  Entries[36].Id := 'vehicle_studio'; Entries[36].Proc := @ShowVehicleStudioDialog;
  Entries[37].Id := 'blend_montage'; Entries[37].Proc := @ShowBlendMontageDialog;
  Entries[38].Id := 'eqs_studio'; Entries[38].Proc := @ShowEqsStudioDialog;
  Entries[39].Id := 'inventory_studio'; Entries[39].Proc := @ShowInventoryStudioDialog;
  Entries[40].Id := 'netcode_studio'; Entries[40].Proc := @ShowNetcodeStudioDialog;
  Entries[41].Id := 'metasound_studio'; Entries[41].Proc := @ShowMetaSoundStudioDialog;
  Entries[42].Id := 'tilemap_studio'; Entries[42].Proc := @ShowTilemapStudioDialog;
  Entries[43].Id := 'volumetric_studio'; Entries[43].Proc := @ShowVolumetricStudioDialog;
  Entries[44].Id := 'geometry_script'; Entries[44].Proc := @ShowGeometryScriptDialog;
  Entries[45].Id := 'playtest_gauntlet'; Entries[45].Proc := @ShowPlaytestGauntletDialog;
  Entries[46].Id := 'motion_matching'; Entries[46].Proc := @ShowMotionMatchingDialog;
  Entries[47].Id := 'mass_entity'; Entries[47].Proc := @ShowMassEntityDialog;
  Entries[48].Id := 'voxel_studio'; Entries[48].Proc := @ShowVoxelStudioDialog;
  Entries[49].Id := 'fluid_studio'; Entries[49].Proc := @ShowFluidStudioDialog;
  Entries[50].Id := 'ragdoll_studio'; Entries[50].Proc := @ShowRagdollStudioDialog;
  Entries[51].Id := 'commonui_mvvm'; Entries[51].Proc := @ShowCommonUiStudioDialog;
  Entries[52].Id := 'hlod_studio'; Entries[52].Proc := @ShowHlodStudioDialog;
  Entries[53].Id := 'ribbon_studio'; Entries[53].Proc := @ShowRibbonStudioDialog;
  Entries[54].Id := 'settlement_studio'; Entries[54].Proc := @ShowSettlementStudioDialog;
  Entries[55].Id := 'telemetry_insights'; Entries[55].Proc := @ShowTelemetryInsightsDialog;
  Entries[56].Id := 'state_tree'; Entries[56].Proc := @ShowStateTreeDialog;
  Entries[57].Id := 'control_rig'; Entries[57].Proc := @ShowControlRigDialog;
  Entries[58].Id := 'spring_arm'; Entries[58].Proc := @ShowSpringArmDialog;
  Entries[59].Id := 'erosion_studio'; Entries[59].Proc := @ShowErosionStudioDialog;
  Entries[60].Id := 'mega_lights'; Entries[60].Proc := @ShowMegaLightsDialog;
  Entries[61].Id := 'gameplay_cue'; Entries[61].Proc := @ShowGameplayCueDialog;
  Entries[62].Id := 'data_layers'; Entries[62].Proc := @ShowDataLayersDialog;
  Entries[63].Id := 'jiggle_bone'; Entries[63].Proc := @ShowJiggleBoneDialog;
  Entries[64].Id := 'soundscape_studio'; Entries[64].Proc := @ShowSoundscapeDialog;
  Entries[65].Id := 'regression_harness'; Entries[65].Proc := @ShowRegressionHarnessDialog;
  Entries[66].Id := 'chooser_table'; Entries[66].Proc := @ShowChooserTableDialog;
  Entries[67].Id := 'groom_studio'; Entries[67].Proc := @ShowGroomStudioDialog;
  Entries[68].Id := 'traversal_studio'; Entries[68].Proc := @ShowTraversalStudioDialog;
  Entries[69].Id := 'rvt_studio'; Entries[69].Proc := @ShowRvtStudioDialog;
  Entries[70].Id := 'mover_studio'; Entries[70].Proc := @ShowMoverStudioDialog;
  Entries[71].Id := 'camera_rail'; Entries[71].Proc := @ShowCameraRailDialog;
  Entries[72].Id := 'meshlet_studio'; Entries[72].Proc := @ShowMeshletStudioDialog;
  Entries[73].Id := 'tet_softbody'; Entries[73].Proc := @ShowTetSoftBodyDialog;
  Entries[74].Id := 'mass_traffic'; Entries[74].Proc := @ShowMassTrafficDialog;
  Entries[75].Id := 'live_cook_auditor'; Entries[75].Proc := @ShowLiveCookAuditorDialog;
  Entries[76].Id := 'surface_gi'; Entries[76].Proc := @ShowSurfaceGiStudioDialog;
  Entries[77].Id := 'contextual_anim'; Entries[77].Proc := @ShowContextualAnimDialog;
  Entries[78].Id := 'targeting_studio'; Entries[78].Proc := @ShowTargetingStudioDialog;
  Entries[79].Id := 'mutable_studio'; Entries[79].Proc := @ShowMutableStudioDialog;
  Entries[80].Id := 'river_studio'; Entries[80].Proc := @ShowRiverStudioDialog;
  Entries[81].Id := 'occluder_fader'; Entries[81].Proc := @ShowOccluderFaderDialog;
  Entries[82].Id := 'gameplay_debugger'; Entries[82].Proc := @ShowGameplayDebuggerDialog;
  Entries[83].Id := 'wind_studio'; Entries[83].Proc := @ShowWindStudioDialog;
  Entries[84].Id := 'preload_studio'; Entries[84].Proc := @ShowPreloadStudioDialog;
  Entries[85].Id := 'collab_presence'; Entries[85].Proc := @ShowCollabPresenceDialog;
  Entries[86].Id := 'substrate_studio'; Entries[86].Proc := @ShowSubstrateStudioDialog;
  Entries[87].Id := 'fire_grid_2d'; Entries[87].Proc := @ShowFireGrid2DDialog;
  Entries[88].Id := 'gameplay_messenger'; Entries[88].Proc := @ShowGameplayMessengerDialog;
  Entries[89].Id := 'octahedral_impostor'; Entries[89].Proc := @ShowOctahedralImpostorDialog;
  Entries[90].Id := 'pose_snapshot'; Entries[90].Proc := @ShowPoseSnapshotDialog;
  Entries[91].Id := 'macro_recorder'; Entries[91].Proc := @ShowMacroRecorderDialog;
  Entries[92].Id := 'gravity_field'; Entries[92].Proc := @ShowGravityFieldDialog;
  Entries[93].Id := 'cloud_shadows'; Entries[93].Proc := @ShowCloudShadowsDialog;
  Entries[94].Id := 'prefab_diff_merge'; Entries[94].Proc := @ShowPrefabDiffMergeDialog;
  Entries[95].Id := 'ballistic_studio'; Entries[95].Proc := @ShowBallisticStudioDialog;
  Entries[96].Id := 'acoustic_space'; Entries[96].Proc := @ShowAcousticSpaceDialog;
  Entries[97].Id := 'budget_treemap'; Entries[97].Proc := @ShowBudgetTreemapDialog;
  Entries[98].Id := 'lod_instancing'; Entries[98].Proc := @ShowLodInstancingDialog;
  Entries[99].Id := 'shader_complexity'; Entries[99].Proc := @ShowShaderComplexityDialog;
  Entries[100].Id := 'blueprint_editor'; Entries[100].Proc := @ShowBlueprintEditorDialog;
  Entries[101].Id := 'pcg_graph'; Entries[101].Proc := @ShowPcgGraphDialog;
  Entries[102].Id := 'anim_blueprint'; Entries[102].Proc := @ShowAnimBlueprintDialog;
  Entries[103].Id := 'behavior_tree'; Entries[103].Proc := @ShowBehaviorTreeDialog;
  Entries[104].Id := 'niagara_stack'; Entries[104].Proc := @ShowNiagaraStackDialog;
  Entries[105].Id := 'umg_widget_anim'; Entries[105].Proc := @ShowWidgetAnimDialog;
  Entries[106].Id := 'ik_retargeter'; Entries[106].Proc := @ShowIkRetargeterDialog;
  Entries[107].Id := 'physics_asset_phat'; Entries[107].Proc := @ShowPhysicsAssetDialog;
  Entries[108].Id := 'uv_editor'; Entries[108].Proc := @ShowUvEditorDialog;
  Entries[109].Id := 'level_instance_ofpa'; Entries[109].Proc := @ShowLevelInstanceDialog;
  Entries[110].Id := 'material_instance'; Entries[110].Proc := @ShowMaterialInstanceDialog;
  Entries[111].Id := 'static_skeletal_mesh_editor'; Entries[111].Proc := @ShowMeshEditorDialog;
  Entries[112].Id := 'recast_navmesh'; Entries[112].Proc := @ShowRecastNavMeshDialog;
  Entries[113].Id := 'landscape_layers_splines'; Entries[113].Proc := @ShowLandscapeLayersDialog;
  Entries[114].Id := 'blueprint_scs_viewport'; Entries[114].Proc := @ShowBlueprintScsDialog;
  Entries[115].Id := 'mesh_vertex_paint'; Entries[115].Proc := @ShowVertexPaintDialog;
  Entries[116].Id := 'take_recorder_livelink'; Entries[116].Proc := @ShowTakeRecorderDialog;
  Entries[117].Id := 'interchange_pipeline'; Entries[117].Proc := @ShowInterchangeDialog;
  Entries[118].Id := 'lightmass_baker'; Entries[118].Proc := @ShowLightmassBakerDialog;
  Entries[119].Id := 'remote_control_preset'; Entries[119].Proc := @ShowRemoteControlDialog;
  Entries[120].Id := 'dockable_workspace'; Entries[120].Proc := @ShowDockableWorkspaceDialog;
  Entries[121].Id := 'subeditor_3d_viewports'; Entries[121].Proc := @ShowSubEditorViewportDialog;
  Entries[122].Id := 'gltf_skin_binding'; Entries[122].Proc := @ShowGltfSkinBindingDialog;
  Entries[123].Id := 'x3d_mesh_buffer_binding'; Entries[123].Proc := @ShowX3DMeshBufferBindingDialog;
  Entries[124].Id := 'glsl_effect_codegen'; Entries[124].Proc := @ShowGlslEffectCodegenDialog;
  Entries[125].Id := 'pie_live_graph_debugger'; Entries[125].Proc := @ShowPieLiveGraphDebuggerDialog;
  Entries[126].Id := 'gpu_instanced_batches'; Entries[126].Proc := @ShowGpuInstancedBatchesDialog;
  Entries[127].Id := 'gpu_niagara_renderer'; Entries[127].Proc := @ShowGpuNiagaraRendererDialog;
  Entries[128].Id := 'asset_reference_viewer'; Entries[128].Proc := @ShowAssetReferenceViewerDialog;
  Entries[129].Id := 'rhi_compute_bridge'; Entries[129].Proc := @ShowRhiComputeBridgeDialog;
  Entries[130].Id := 'movie_render_queue'; Entries[130].Proc := @ShowMovieRenderQueueDialog;
  Entries[131].Id := 'virtual_shadow_maps'; Entries[131].Proc := @ShowVirtualShadowMapsDialog;
  Entries[132].Id := 'pcg_biome_core'; Entries[132].Proc := @ShowPcgBiomeCoreDialog;
  Entries[133].Id := 'chaos_visual_debugger'; Entries[133].Proc := @ShowChaosVisualDebuggerDialog;
  Entries[134].Id := 'metahuman_riglogic'; Entries[134].Proc := @ShowMetaHumanRigLogicDialog;
  Entries[135].Id := 'modular_control_rig'; Entries[135].Proc := @ShowModularControlRigDialog;
  Entries[136].Id := 'gameplay_camera_system'; Entries[136].Proc := @ShowGameplayCameraSystemDialog;
  Entries[137].Id := 'zen_ddc_iostore'; Entries[137].Proc := @ShowZenDdcIoStoreDialog;
  Entries[138].Id := 'pixel_streaming_2'; Entries[138].Proc := @ShowPixelStreaming2Dialog;
  Entries[139].Id := 'functional_test_frontend'; Entries[139].Proc := @ShowFunctionalTestFrontendDialog;
  Entries[140].Id := 'dataflow_fracture_graph'; Entries[140].Proc := @ShowDataflowFractureDialog;
  Entries[141].Id := 'chaos_cloth_panel_dataflow'; Entries[141].Proc := @ShowChaosClothPanelDialog;
  Entries[142].Id := 'nanite_tessellation_displacement'; Entries[142].Proc := @ShowNaniteTessellationDialog;
  Entries[143].Id := 'local_fog_heterogeneous_volumes'; Entries[143].Proc := @ShowHeterogeneousVolumesDialog;
  Entries[144].Id := 'skeletal_deformer_ml_nni'; Entries[144].Proc := @ShowSkeletalDeformerMlDialog;
  Entries[145].Id := 'ndisplay_icvfx_stage'; Entries[145].Proc := @ShowNDisplayIcvfxDialog;
  Entries[146].Id := 'dmx_lighting_console'; Entries[146].Proc := @ShowDmxLightingConsoleDialog;
  Entries[147].Id := 'mass_smartobject_zonegraph'; Entries[147].Proc := @ShowZoneGraphSmartObjectsDialog;
  Entries[148].Id := 'world_partition_2d_grid'; Entries[148].Proc := @ShowWorldPartition2dGridDialog;
  Entries[149].Id := 'unreal_horde_uba_ci'; Entries[149].Proc := @ShowUnrealHordeUbaDialog;
  Entries[150].Id := 'usd_stage_layer_composer'; Entries[150].Proc := @ShowUsdStageLayerDialog;
  Entries[151].Id := 'composure_cg_plate_compositor'; Entries[151].Proc := @ShowComposurePlateDialog;
  Entries[152].Id := 'motion_design_cloner_effectors'; Entries[152].Proc := @ShowMotionDesignClonerDialog;
  Entries[153].Id := 'chaos_modular_vehicle_sim'; Entries[153].Proc := @ShowChaosModularVehicleDialog;
  Entries[154].Id := 'water_zone_jonswap_swell'; Entries[154].Proc := @ShowWaterBuoyancyPontoonsDialog;
  Entries[155].Id := 'niagara_fluids_flip_grid3d'; Entries[155].Proc := @ShowNiagaraFluidsGrid3dDialog;
  Entries[156].Id := 'mass_avoidance_navmesh_lanes'; Entries[156].Proc := @ShowMassAvoidanceLodDialog;
  Entries[157].Id := 'retargeted_root_motion_warping'; Entries[157].Proc := @ShowMotionWarpingWindowsDialog;
  Entries[158].Id := 'widget_reflector_slate_insights'; Entries[158].Proc := @ShowWidgetReflectorSlateDialog;
  Entries[159].Id := 'zen_cook_on_the_fly_streaming'; Entries[159].Proc := @ShowZenCookOnTheFlyDialog;
  Entries[160].Id := 'path_tracer_reference_aov'; Entries[160].Proc := @ShowPathTracerReferenceDialog;
  Entries[161].Id := 'landscape_grass_nanite_wpo'; Entries[161].Proc := @ShowLandscapeGrassWpoDialog;
  Entries[162].Id := 'skeleton_curve_morph_pose_driver'; Entries[162].Proc := @ShowRbfPoseDriverDialog;
  Entries[163].Id := 'audio_insights_modulation_matrix'; Entries[163].Proc := @ShowAudioInsightsModulationDialog;
  Entries[164].Id := 'smart_navmesh_invoker_octree'; Entries[164].Proc := @ShowNavMeshInvokerPoolDialog;
  Entries[165].Id := 'data_validation_changelist_gate'; Entries[165].Proc := @ShowDataValidationGateDialog;
  Entries[166].Id := 'pcg_surface_grammar_subdivision'; Entries[166].Proc := @ShowPcgSubdivisionGrammarDialog;
  Entries[167].Id := 'sequencer_anim_layer_timewarp'; Entries[167].Proc := @ShowSequencerTimeWarpLayersDialog;
  Entries[168].Id := 'lumen_card_capture_radiosity_inspector'; Entries[168].Proc := @ShowLumenCardAtlasDialog;
  Entries[169].Id := 'memory_insights_llm_alloc_tracker'; Entries[169].Proc := @ShowMemoryInsightsLlmDialog;
  Entries[170].Id := 'virtual_texture_streaming_mip_pool'; Entries[170].Proc := @ShowSvtVirtualTexturePoolDialog;
  Entries[171].Id := 'chaos_destruction_cache_player'; Entries[171].Proc := @ShowChaosCachePlayerDialog;
  Entries[172].Id := 'nanite_skeletal_mesh_skinning'; Entries[172].Proc := @ShowNaniteSkeletalSkinningDialog;
  Entries[173].Id := 'pso_precache_shader_bundling'; Entries[173].Proc := @ShowPsoPrecacheBundlingDialog;
  Entries[174].Id := 'instanced_struct_property_bag'; Entries[174].Proc := @ShowInstancedStructBagDialog;
  Entries[175].Id := 'modeling_cage_attribute_baker'; Entries[175].Proc := @ShowModelingCageBakerDialog;
  Entries[176].Id := 'animnext_parallel_pose_schedule'; Entries[176].Proc := @ShowAnimNextScheduleDialog;
  Entries[177].Id := 'color_correct_regions_cdl'; Entries[177].Proc := @ShowColorCorrectRegionsDialog;
  Entries[178].Id := 'electra_imgmedia_exr_streamer'; Entries[178].Proc := @ShowElectraImgMediaExrDialog;
  Entries[179].Id := 'asset_audit_pakchunk_partitioner'; Entries[179].Proc := @ShowAssetAuditPakchunkDialog;
  Entries[180].Id := 'day_sequence_celestial_vault'; Entries[180].Proc := @ShowDaySequenceVaultDialog;
  Entries[181].Id := 'metahuman_animator_depth_solve'; Entries[181].Proc := @ShowMetaHumanAnimatorSolveDialog;
  Entries[182].Id := 'texture_graph_procedural_baker'; Entries[182].Proc := @ShowTextureGraphBakerDialog;
  Entries[183].Id := 'rewind_debugger_anim_trace'; Entries[183].Proc := @ShowRewindDebuggerTraceDialog;
  Entries[184].Id := 'switchboard_multiuser_concert'; Entries[184].Proc := @ShowSwitchboardConcertDialog;
  Entries[185].Id := 'network_insights_pushmodel_trace'; Entries[185].Proc := @ShowNetworkInsightsPushModelDialog;
  Entries[186].Id := 'pixel_inspector_gbuffer_rdg'; Entries[186].Proc := @ShowPixelInspectorRdgDialog;
  Entries[187].Id := 'pcg_gpu_compute_hlsl_spawner'; Entries[187].Proc := @ShowPcgGpuComputeHlslDialog;
  Entries[188].Id := 'material_analyzer_vgpr_occupancy'; Entries[188].Proc := @ShowMaterialAnalyzerVgprDialog;
  Entries[189].Id := 'project_launcher_dlc_cook_matrix'; Entries[189].Proc := @ShowProjectLauncherDlcDialog;
  Entries[190].Id := 'animation_warping_stride_slope'; Entries[190].Proc := @ShowAnimationWarpingDialog;
  Entries[191].Id := 'skeletal_mesh_merge_anim_sharing'; Entries[191].Proc := @ShowSkeletalMergeAnimSharingDialog;
  Entries[192].Id := 'substrate_glint_specular_lut'; Entries[192].Proc := @ShowSubstrateGlintLutDialog;
  Entries[193].Id := 'sparse_volume_texture_vdb_streamer'; Entries[193].Proc := @ShowSparseVolumeTexVdbDialog;
  Entries[194].Id := 'chaos_flesh_muscle_fiber_dmm'; Entries[194].Proc := @ShowChaosFleshMusclesDialog;
  Entries[195].Id := 'audio_motor_sim_granular_rpm'; Entries[195].Proc := @ShowAudioMotorSimRpmDialog;
  Entries[196].Id := 'chaos_async_networked_physics'; Entries[196].Proc := @ShowChaosNetworkedPhysicsDialog;
  Entries[197].Id := 'camera_calibration_ulensfile_fiz'; Entries[197].Proc := @ShowCameraLensFileFizDialog;
  Entries[198].Id := 'rigvm_bytecode_ast_optimizer'; Entries[198].Proc := @ShowRigVmBytecodeOptDialog;
  Entries[199].Id := 'csv_profiler_perfreport_gate'; Entries[199].Proc := @ShowCsvProfilerPerfReportDialog;
  Entries[200].Id := 'temporal_super_resolution_tsr'; Entries[200].Proc := @ShowTemporalSuperResDialog;
  Entries[201].Id := 'fastgeo_streaming_world_partition'; Entries[201].Proc := @ShowFastGeoStreamingDialog;
  Entries[202].Id := 'lumen_hardware_rt_hit_lighting'; Entries[202].Proc := @ShowLumenHwrtHitLightingDialog;
  Entries[203].Id := 'gameplay_ability_prediction_key'; Entries[203].Proc := @ShowGasPredictionKeyDialog;
  Entries[204].Id := 'control_rig_physics_rigidbody_anim'; Entries[204].Proc := @ShowControlRigPhysicsDialog;
  Entries[205].Id := 'common_loading_screen_shader_pipelining'; Entries[205].Proc := @ShowCommonLoadingScreenDialog;
  Entries[206].Id := 'mass_replication_iris_bubble'; Entries[206].Proc := @ShowMassReplicationBubbleDialog;
  Entries[207].Id := 'dynamic_mesh_bvh_boolean_sculpt'; Entries[207].Proc := @ShowDynamicMeshBvhSculptDialog;
  Entries[208].Id := 'chaos_vehicles_aerodynamics_downforce'; Entries[208].Proc := @ShowChaosVehicleAeroThermDialog;
  Entries[209].Id := 'unreal_automation_driver_slate_uitest'; Entries[209].Proc := @ShowAutomationDriverSlateDialog;
  Entries[210].Id := 'movie_render_graph_layers_cryptomatte'; Entries[210].Proc := @ShowMovieRenderGraphDialog;
  Entries[211].Id := 'live_link_hub_timecode_router'; Entries[211].Proc := @ShowLiveLinkHubRouterDialog;
  Entries[212].Id := 'motion_trajectory_character_predictor'; Entries[212].Proc := @ShowCharacterTrajectoryPredDialog;
  Entries[213].Id := 'metasound_builder_dynamic_patch'; Entries[213].Proc := @ShowMetaSoundBuilderGraphDialog;
  Entries[214].Id := 'landscape_patch_nondestructive_stack'; Entries[214].Proc := @ShowLandscapePatchStackDialog;
  Entries[215].Id := 'niagara_vectorvm_simd_optimizer'; Entries[215].Proc := @ShowNiagaraVectorVmSimdDialog;
  Entries[216].Id := 'enhanced_input_combo_keybind_auditor'; Entries[216].Proc := @ShowEnhancedInputComboAuditDialog;
  Entries[217].Id := 'slate_postbuffer_ui_blur_mask'; Entries[217].Proc := @ShowSlatePostBufferBlurDialog;
  Entries[218].Id := 'taskgraph_lowlevel_scheduler_insights'; Entries[218].Proc := @ShowTaskGraphSchedulerProfDialog;
  Entries[219].Id := 'iostore_ondemand_http_chunk_streamer'; Entries[219].Proc := @ShowIoStoreOnDemandHttpDialog;
  for I := 0 to High(Entries) do
    if SameText(AStudioId, Entries[I].Id) then
    begin
      Entries[I].Proc();
      Exit(True);
    end;
  Result := False;
end;

procedure TDesignFrame.ShowStudioHubDialog;
var
  Dlg: TStudioHubForm;
  TargetId: String;
begin
  if FDesignRoot = nil then
    Exit;
  TargetId := '';
  Dlg := TStudioHubForm.CreateStudio(Self, FDesignRoot, DesignOwner, nil);
  try
    if Dlg.ShowModal = mrOk then
      TargetId := Dlg.PendingLaunchStudioId;
  finally
    FreeAndNil(Dlg);
  end;
  if TargetId <> '' then
    LaunchStudioById(TargetId);
end;

procedure TDesignFrame.ButtonStudioHubClick(Sender: TObject);
begin
  ShowStudioHubDialog;
end;

procedure TDesignFrame.ShowVehicleStudioDialog;
var
  Dlg: TVehicleStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TVehicleStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowBlendMontageDialog;
var
  Dlg: TBlendMontageForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TBlendMontageForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowEqsStudioDialog;
var
  Dlg: TEqsStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TEqsStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowInventoryStudioDialog;
var
  Dlg: TInventoryStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TInventoryStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowNetcodeStudioDialog;
var
  Dlg: TNetcodeStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TNetcodeStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMetaSoundStudioDialog;
var
  Dlg: TMetaSoundStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMetaSoundStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTilemapStudioDialog;
var
  Dlg: TTilemapStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TTilemapStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowVolumetricStudioDialog;
var
  Dlg: TVolumetricStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TVolumetricStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGeometryScriptDialog;
var
  Dlg: TGeometryScriptForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGeometryScriptForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowPlaytestGauntletDialog;
var
  Dlg: TPlaytestGauntletForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TPlaytestGauntletForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMotionMatchingDialog;
var
  Dlg: TMotionMatchingForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMotionMatchingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMassEntityDialog;
var
  Dlg: TMassEntityForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMassEntityForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowVoxelStudioDialog;
var
  Dlg: TVoxelStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TVoxelStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowFluidStudioDialog;
var
  Dlg: TFluidStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TFluidStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowRagdollStudioDialog;
var
  Dlg: TRagdollStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TRagdollStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowCommonUiStudioDialog;
var
  Dlg: TCommonUiStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TCommonUiStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowHlodStudioDialog;
var
  Dlg: THlodStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := THlodStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowRibbonStudioDialog;
var
  Dlg: TRibbonStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TRibbonStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSettlementStudioDialog;
var
  Dlg: TSettlementStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSettlementStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTelemetryInsightsDialog;
var
  Dlg: TTelemetryInsightsForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TTelemetryInsightsForm.CreateStudio(Self, FDesignRoot, DesignOwner);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowStateTreeDialog;
var
  Dlg: TStateTreeForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TStateTreeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowControlRigDialog;
var
  Dlg: TControlRigForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TControlRigForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSpringArmDialog;
var
  Dlg: TSpringArmForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSpringArmForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowErosionStudioDialog;
var
  Dlg: TErosionStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TErosionStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMegaLightsDialog;
var
  Dlg: TMegaLightsForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMegaLightsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGameplayCueDialog;
var
  Dlg: TGameplayCueForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGameplayCueForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowDataLayersDialog;
var
  Dlg: TDataLayersForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TDataLayersForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowJiggleBoneDialog;
var
  Dlg: TJiggleBoneForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TJiggleBoneForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSoundscapeDialog;
var
  Dlg: TSoundscapeForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSoundscapeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowRegressionHarnessDialog;
var
  Dlg: TRegressionHarnessForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TRegressionHarnessForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowChooserTableDialog;
var
  Dlg: TChooserTableForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TChooserTableForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGroomStudioDialog;
var
  Dlg: TGroomStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGroomStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTraversalStudioDialog;
var
  Dlg: TTraversalStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TTraversalStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowRvtStudioDialog;
var
  Dlg: TRvtStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TRvtStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMoverStudioDialog;
var
  Dlg: TMoverStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMoverStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowCameraRailDialog;
var
  Dlg: TCameraRailForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TCameraRailForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMeshletStudioDialog;
var
  Dlg: TMeshletStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMeshletStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTetSoftBodyDialog;
var
  Dlg: TTetSoftBodyForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TTetSoftBodyForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMassTrafficDialog;
var
  Dlg: TMassTrafficForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMassTrafficForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowLiveCookAuditorDialog;
var
  Dlg: TLiveCookAuditorForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TLiveCookAuditorForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSurfaceGiStudioDialog;
var
  Dlg: TSurfaceGiStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSurfaceGiStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowContextualAnimDialog;
var
  Dlg: TContextualAnimForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TContextualAnimForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowTargetingStudioDialog;
var
  Dlg: TTargetingStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TTargetingStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMutableStudioDialog;
var
  Dlg: TMutableStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMutableStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowRiverStudioDialog;
var
  Dlg: TRiverStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TRiverStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowOccluderFaderDialog;
var
  Dlg: TOccluderFaderForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TOccluderFaderForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGameplayDebuggerDialog;
var
  Dlg: TGameplayDebuggerForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGameplayDebuggerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowWindStudioDialog;
var
  Dlg: TWindStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TWindStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowPreloadStudioDialog;
var
  Dlg: TPreloadStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TPreloadStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowCollabPresenceDialog;
var
  Dlg: TCollabPresenceForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TCollabPresenceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowSubstrateStudioDialog;
var
  Dlg: TSubstrateStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TSubstrateStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowFireGrid2DDialog;
var
  Dlg: TFireGrid2DForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TFireGrid2DForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGameplayMessengerDialog;
var
  Dlg: TGameplayMessengerForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGameplayMessengerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowOctahedralImpostorDialog;
var
  Dlg: TOctahedralImpostorForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TOctahedralImpostorForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowPoseSnapshotDialog;
var
  Dlg: TPoseSnapshotForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TPoseSnapshotForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowMacroRecorderDialog;
var
  Dlg: TMacroRecorderForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TMacroRecorderForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowGravityFieldDialog;
var
  Dlg: TGravityFieldForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TGravityFieldForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowCloudShadowsDialog;
var
  Dlg: TCloudShadowsForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TCloudShadowsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowPrefabDiffMergeDialog;
var
  Dlg: TPrefabDiffMergeForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TPrefabDiffMergeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowBallisticStudioDialog;
var
  Dlg: TBallisticStudioForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TBallisticStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowAcousticSpaceDialog;
var
  Dlg: TAcousticSpaceForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TAcousticSpaceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowBudgetTreemapDialog;
var
  Dlg: TBudgetTreemapForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TBudgetTreemapForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowLodInstancingDialog;
var
  Dlg: TLodInstancingForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TLodInstancingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

procedure TDesignFrame.ShowShaderComplexityDialog;
var
  Dlg: TShaderComplexityForm;
begin
  if FDesignRoot = nil then
    Exit;
  Dlg := TShaderComplexityForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  RunModalStudioForm(Dlg);
end;

function TDesignFrame.FindOpenNonModalStudio(const AStudioId: String): TForm;
var
  I: Integer;
begin
  Result := nil;
  if FOpenNonModalStudios = nil then
    Exit;
  for I := 0 to FOpenNonModalStudios.Count - 1 do
    if (FOpenNonModalStudios[I] is TForm) and
       SameText(TForm(FOpenNonModalStudios[I]).HelpKeyword, AStudioId) then
      Exit(TForm(FOpenNonModalStudios[I]));
end;

procedure TDesignFrame.BindNonModalCloseButtons(const ARoot: TWinControl);
var
  I: Integer;
  Child: TControl;
begin
  if ARoot = nil then
    Exit;
  for I := 0 to ARoot.ControlCount - 1 do
  begin
    Child := ARoot.Controls[I];
    if (Child is TButton) and
       (TButton(Child).ModalResult <> mrNone) and
       (not Assigned(TButton(Child).OnClick)) then
      TButton(Child).OnClick := @NonModalStudioCloseBtnClick;
    if Child is TWinControl then
      BindNonModalCloseButtons(TWinControl(Child));
  end;
end;

procedure TDesignFrame.NonModalStudioCloseBtnClick(Sender: TObject);
var
  ParentFrm: TCustomForm;
begin
  if Sender is TControl then
  begin
    ParentFrm := GetParentForm(TControl(Sender));
    if ParentFrm <> nil then
      ParentFrm.Close;
  end;
end;

procedure TDesignFrame.NonModalStudioFormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  if Sender is TForm then
    TDockableWorkspaceManager.SharedWorkspace.CloseTab(TForm(Sender).HelpKeyword, True);
  if FDesignRoot <> nil then
    UpdateDesign;
end;

function TDesignFrame.PrimarySelectedComponent: TComponent;
var
  Selected: TComponentList;
  SelectedCount: Integer;
begin
  Result := nil;
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount > 0 then
      Result := Selected[0];
  finally
    FreeAndNil(Selected);
  end;
end;

function TDesignFrame.CameraAheadSpawnPos(const ForwardDist, FixedY: Single): TVector3;
var
  CamP, CamD, CamU: TVector3;
  Vp: TCastleViewport;
begin
  Result := TVector3.Zero;
  Vp := CurrentViewport;
  if (Vp <> nil) and (Vp.InternalCamera <> nil) then
  begin
    Vp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    Result := Vector3(CamP.X + CamD.X * ForwardDist, FixedY, CamP.Z + CamD.Z * ForwardDist);
  end;
end;

procedure TDesignFrame.RunModalStudioForm(const Dlg: TForm);
begin
  try
    if UnrealStarshipThemeEnabled then
      ApplyUnrealThemeToControlTree(Dlg, True);
    Dlg.ShowModal;
    UpdateDesign;
  finally
    Dlg.Free;
  end;
end;

procedure TDesignFrame.OpenNprShaderStudio;
begin
  ShowNprShaderStudioDialog(False);
end;

function TDesignFrame.CanCreateNonModalStudio(const AStudioId: String): Boolean;
var
  ExistingFrm: TForm;
begin
  if FDesignRoot = nil then
    Exit(False);
  ExistingFrm := FindOpenNonModalStudio(AStudioId);
  if ExistingFrm <> nil then
  begin
    TDockableWorkspaceManager.SharedWorkspace.OpenOrFocusTab(AStudioId);
    ExistingFrm.Show;
    ExistingFrm.BringToFront;
    Exit(False);
  end;
  Result := True;
end;

procedure TDesignFrame.PresentStudioForm(const AStudioId: String; var Dlg: TForm);
var
  WS: TDockableWorkspaceManager;
  TabIdx: Integer;
begin
  if UnrealStarshipThemeEnabled then
    ApplyUnrealThemeToControlTree(Dlg, True);

  WS := TDockableWorkspaceManager.SharedWorkspace;
  if not WS.NonModalStudiosEnabled then
  begin
    try
      Dlg.ShowModal;
      UpdateDesign;
    finally
      FreeAndNil(Dlg);
    end;
    Exit;
  end;

  if FOpenNonModalStudios = nil then
    FOpenNonModalStudios := TComponentList.Create(false);
  Dlg.HelpKeyword := AStudioId;
  Dlg.OnClose := @NonModalStudioFormClose;
  BindNonModalCloseButtons(Dlg);
  FOpenNonModalStudios.Add(Dlg);
  TabIdx := WS.OpenOrFocusTab(AStudioId);
  if (TabIdx >= 0) and WS.OpenTabs[TabIdx].IsFloatingWindow then
  begin
    Dlg.Position := poDesigned;
    Dlg.SetBounds(
      WS.OpenTabs[TabIdx].FloatLeft,
      WS.OpenTabs[TabIdx].FloatTop,
      WS.OpenTabs[TabIdx].FloatWidth,
      WS.OpenTabs[TabIdx].FloatHeight);
  end;
  Dlg.Show;
  Dlg.BringToFront;
end;

procedure TDesignFrame.CloseAllOpenNonModalStudios;
var
  Frm: TForm;
begin
  if FOpenNonModalStudios = nil then
    Exit;
  while FOpenNonModalStudios.Count > 0 do
  begin
    Frm := TForm(FOpenNonModalStudios[0]);
    FOpenNonModalStudios.Delete(0);
    Frm.OnClose := nil;
    Frm.Free;
  end;
end;

procedure TDesignFrame.ShowBlueprintEditorDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('blueprint_editor') then
    Exit;
  Dlg := TBlueprintEditorForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('blueprint_editor', Dlg);
end;

procedure TDesignFrame.ShowPcgGraphDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pcg_graph') then
    Exit;
  Dlg := TPcgGraphForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('pcg_graph', Dlg);
end;

procedure TDesignFrame.ShowAnimBlueprintDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('anim_blueprint') then
    Exit;
  Dlg := TAnimBlueprintForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('anim_blueprint', Dlg);
end;

procedure TDesignFrame.ShowBehaviorTreeDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('behavior_tree') then
    Exit;
  Dlg := TBehaviorTreeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('behavior_tree', Dlg);
end;

procedure TDesignFrame.ShowNiagaraStackDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('niagara_stack') then
    Exit;
  Dlg := TNiagaraStackForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('niagara_stack', Dlg);
end;

procedure TDesignFrame.ShowWidgetAnimDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('umg_widget_anim') then
    Exit;
  Dlg := TWidgetAnimForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('umg_widget_anim', Dlg);
end;

procedure TDesignFrame.ShowIkRetargeterDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('ik_retargeter') then
    Exit;
  Dlg := TIkRetargeterForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('ik_retargeter', Dlg);
end;

procedure TDesignFrame.ShowPhysicsAssetDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('physics_asset_phat') then
    Exit;
  Dlg := TPhysicsAssetForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('physics_asset_phat', Dlg);
end;

procedure TDesignFrame.ShowUvEditorDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('uv_editor') then
    Exit;
  Dlg := TUvEditorForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('uv_editor', Dlg);
end;

procedure TDesignFrame.ShowLevelInstanceDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('level_instance_ofpa') then
    Exit;
  Dlg := TLevelInstanceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('level_instance_ofpa', Dlg);
end;

procedure TDesignFrame.ShowMaterialInstanceDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('material_instance') then
    Exit;
  Dlg := TMaterialInstanceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('material_instance', Dlg);
end;

procedure TDesignFrame.ShowMeshEditorDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('static_skeletal_mesh_editor') then
    Exit;
  Dlg := TMeshEditorForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('static_skeletal_mesh_editor', Dlg);
end;

procedure TDesignFrame.ShowRecastNavMeshDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('recast_navmesh') then
    Exit;
  Dlg := TRecastNavMeshForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('recast_navmesh', Dlg);
end;

procedure TDesignFrame.ShowLandscapeLayersDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('landscape_layers_splines') then
    Exit;
  Dlg := TLandscapeLayersForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('landscape_layers_splines', Dlg);
end;

procedure TDesignFrame.ShowBlueprintScsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('blueprint_scs_viewport') then
    Exit;
  Dlg := TBlueprintScsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('blueprint_scs_viewport', Dlg);
end;

procedure TDesignFrame.ShowVertexPaintDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('mesh_vertex_paint') then
    Exit;
  Dlg := TVertexPaintForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('mesh_vertex_paint', Dlg);
end;

procedure TDesignFrame.ShowTakeRecorderDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('take_recorder_livelink') then
    Exit;
  Dlg := TTakeRecorderForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('take_recorder_livelink', Dlg);
end;

procedure TDesignFrame.ShowInterchangeDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('interchange_pipeline') then
    Exit;
  Dlg := TInterchangeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('interchange_pipeline', Dlg);
end;

procedure TDesignFrame.ShowLightmassBakerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('lightmass_baker') then
    Exit;
  Dlg := TLightmassBakerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('lightmass_baker', Dlg);
end;

procedure TDesignFrame.ShowRemoteControlDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('remote_control_preset') then
    Exit;
  Dlg := TRemoteControlForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback,
    @SequencerRefreshViewportCallback);
  PresentStudioForm('remote_control_preset', Dlg);
end;

procedure TDesignFrame.ShowDockableWorkspaceDialog;
var
  ExistingFrm, Dlg: TForm;
begin
  if FDesignRoot = nil then
    Exit;
  ExistingFrm := FindOpenNonModalStudio('dockable_workspace');
  if ExistingFrm <> nil then
  begin
    ExistingFrm.Show;
    ExistingFrm.BringToFront;
    Exit;
  end;
  Dlg := TDockableWorkspaceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @LaunchStudioById);
  PresentStudioForm('dockable_workspace', Dlg);
end;

procedure TDesignFrame.ShowSubEditorViewportDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('subeditor_3d_viewports') then
    Exit;
  Dlg := TSubEditorViewportForm.CreateStudio(Self, FDesignRoot, DesignOwner);
  PresentStudioForm('subeditor_3d_viewports', Dlg);
end;

procedure TDesignFrame.ShowGltfSkinBindingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('gltf_skin_binding') then
    Exit;
  Dlg := TGltfSkinBindingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('gltf_skin_binding', Dlg);
end;

procedure TDesignFrame.ShowX3DMeshBufferBindingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('x3d_mesh_buffer_binding') then
    Exit;
  Dlg := TX3DMeshBufferBindingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('x3d_mesh_buffer_binding', Dlg);
end;

procedure TDesignFrame.ShowGlslEffectCodegenDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('glsl_effect_codegen') then
    Exit;
  Dlg := TGlslEffectCodegenForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('glsl_effect_codegen', Dlg);
end;

procedure TDesignFrame.ShowPieLiveGraphDebuggerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pie_live_graph_debugger') then
    Exit;
  Dlg := TPieLiveGraphDebuggerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pie_live_graph_debugger', Dlg);
end;

procedure TDesignFrame.ButtonPieLiveGraphDebuggerClick(Sender: TObject);
begin
  ShowPieLiveGraphDebuggerDialog;
end;

procedure TDesignFrame.ShowGpuInstancedBatchesDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('gpu_instanced_batches') then
    Exit;
  Dlg := TGpuInstancedBatchesForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('gpu_instanced_batches', Dlg);
end;

procedure TDesignFrame.ShowGpuNiagaraRendererDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('gpu_niagara_renderer') then
    Exit;
  Dlg := TGpuNiagaraRendererForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('gpu_niagara_renderer', Dlg);
end;

procedure TDesignFrame.ShowAssetReferenceViewerDialog;
var
  ExistingFrm, Dlg: TForm;
  DataPath: String;
begin
  if FDesignRoot = nil then
    Exit;
  ExistingFrm := FindOpenNonModalStudio('asset_reference_viewer');
  if ExistingFrm <> nil then
  begin
    TDockableWorkspaceManager.SharedWorkspace.OpenOrFocusTab('asset_reference_viewer');
    ExistingFrm.Show;
    ExistingFrm.BringToFront;
    Exit;
  end;
  DataPath := UriToFilenameSafe('castle-data:/');
  Dlg := TAssetReferenceViewerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    DataPath, @LaunchStudioById);
  PresentStudioForm('asset_reference_viewer', Dlg);
end;

procedure TDesignFrame.ShowRhiComputeBridgeDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('rhi_compute_bridge') then
    Exit;
  Dlg := TRhiComputeBridgeForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('rhi_compute_bridge', Dlg);
end;

procedure TDesignFrame.ShowMovieRenderQueueDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('movie_render_queue') then
    Exit;
  Dlg := TMovieRenderQueueForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('movie_render_queue', Dlg);
end;

procedure TDesignFrame.ShowVirtualShadowMapsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('virtual_shadow_maps') then
    Exit;
  Dlg := TVirtualShadowMapsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('virtual_shadow_maps', Dlg);
end;

procedure TDesignFrame.ShowPcgBiomeCoreDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pcg_biome_core') then
    Exit;
  Dlg := TPcgBiomeCoreForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pcg_biome_core', Dlg);
end;

procedure TDesignFrame.ShowChaosVisualDebuggerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_visual_debugger') then
    Exit;
  Dlg := TChaosVisualDebuggerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_visual_debugger', Dlg);
end;

procedure TDesignFrame.ShowMetaHumanRigLogicDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('metahuman_riglogic') then
    Exit;
  Dlg := TMetaHumanRigLogicForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('metahuman_riglogic', Dlg);
end;

procedure TDesignFrame.ShowModularControlRigDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('modular_control_rig') then
    Exit;
  Dlg := TModularControlRigForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('modular_control_rig', Dlg);
end;

procedure TDesignFrame.ShowGameplayCameraSystemDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('gameplay_camera_system') then
    Exit;
  Dlg := TGameplayCameraSystemForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('gameplay_camera_system', Dlg);
end;

procedure TDesignFrame.ShowZenDdcIoStoreDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('zen_ddc_iostore') then
    Exit;
  Dlg := TZenDdcIoStoreForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('zen_ddc_iostore', Dlg);
end;

procedure TDesignFrame.ShowPixelStreaming2Dialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pixel_streaming_2') then
    Exit;
  Dlg := TPixelStreaming2Form.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pixel_streaming_2', Dlg);
end;

procedure TDesignFrame.ShowFunctionalTestFrontendDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('functional_test_frontend') then
    Exit;
  Dlg := TFunctionalTestFrontendForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('functional_test_frontend', Dlg);
end;

procedure TDesignFrame.ShowDataflowFractureDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('dataflow_fracture_graph') then
    Exit;
  Dlg := TDataflowFractureForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('dataflow_fracture_graph', Dlg);
end;

procedure TDesignFrame.ShowChaosClothPanelDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_cloth_panel_dataflow') then
    Exit;
  Dlg := TChaosClothPanelForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_cloth_panel_dataflow', Dlg);
end;

procedure TDesignFrame.ShowNaniteTessellationDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('nanite_tessellation_displacement') then
    Exit;
  Dlg := TNaniteTessellationForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('nanite_tessellation_displacement', Dlg);
end;

procedure TDesignFrame.ShowHeterogeneousVolumesDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('local_fog_heterogeneous_volumes') then
    Exit;
  Dlg := THeterogeneousVolumesForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('local_fog_heterogeneous_volumes', Dlg);
end;

procedure TDesignFrame.ShowSkeletalDeformerMlDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('skeletal_deformer_ml_nni') then
    Exit;
  Dlg := TSkeletalDeformerMlForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('skeletal_deformer_ml_nni', Dlg);
end;

procedure TDesignFrame.ShowNDisplayIcvfxDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('ndisplay_icvfx_stage') then
    Exit;
  Dlg := TNDisplayIcvfxForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('ndisplay_icvfx_stage', Dlg);
end;

procedure TDesignFrame.ShowDmxLightingConsoleDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('dmx_lighting_console') then
    Exit;
  Dlg := TDmxLightingConsoleForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('dmx_lighting_console', Dlg);
end;

procedure TDesignFrame.ShowZoneGraphSmartObjectsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('mass_smartobject_zonegraph') then
    Exit;
  Dlg := TZoneGraphSmartObjectsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('mass_smartobject_zonegraph', Dlg);
end;

procedure TDesignFrame.ShowWorldPartition2dGridDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('world_partition_2d_grid') then
    Exit;
  Dlg := TWorldPartition2dGridForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('world_partition_2d_grid', Dlg);
end;

procedure TDesignFrame.ShowUnrealHordeUbaDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('unreal_horde_uba_ci') then
    Exit;
  Dlg := TUnrealHordeUbaForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('unreal_horde_uba_ci', Dlg);
end;

procedure TDesignFrame.ShowUsdStageLayerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('usd_stage_layer_composer') then
    Exit;
  Dlg := TUsdStageLayerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('usd_stage_layer_composer', Dlg);
end;

procedure TDesignFrame.ShowComposurePlateDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('composure_cg_plate_compositor') then
    Exit;
  Dlg := TComposurePlateForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('composure_cg_plate_compositor', Dlg);
end;

procedure TDesignFrame.ShowMotionDesignClonerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('motion_design_cloner_effectors') then
    Exit;
  Dlg := TMotionDesignClonerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('motion_design_cloner_effectors', Dlg);
end;

procedure TDesignFrame.ShowChaosModularVehicleDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_modular_vehicle_sim') then
    Exit;
  Dlg := TChaosModularVehicleForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_modular_vehicle_sim', Dlg);
end;

procedure TDesignFrame.ShowWaterBuoyancyPontoonsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('water_zone_jonswap_swell') then
    Exit;
  Dlg := TWaterBuoyancyPontoonsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('water_zone_jonswap_swell', Dlg);
end;

procedure TDesignFrame.ShowNiagaraFluidsGrid3dDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('niagara_fluids_flip_grid3d') then
    Exit;
  Dlg := TNiagaraFluidsGrid3dForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('niagara_fluids_flip_grid3d', Dlg);
end;

procedure TDesignFrame.ShowMassAvoidanceLodDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('mass_avoidance_navmesh_lanes') then
    Exit;
  Dlg := TMassAvoidanceLodForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('mass_avoidance_navmesh_lanes', Dlg);
end;

procedure TDesignFrame.ShowMotionWarpingWindowsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('retargeted_root_motion_warping') then
    Exit;
  Dlg := TMotionWarpingWindowsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('retargeted_root_motion_warping', Dlg);
end;

procedure TDesignFrame.ShowWidgetReflectorSlateDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('widget_reflector_slate_insights') then
    Exit;
  Dlg := TWidgetReflectorSlateForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('widget_reflector_slate_insights', Dlg);
end;

procedure TDesignFrame.ShowZenCookOnTheFlyDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('zen_cook_on_the_fly_streaming') then
    Exit;
  Dlg := TZenCookOnTheFlyForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('zen_cook_on_the_fly_streaming', Dlg);
end;

procedure TDesignFrame.ShowPathTracerReferenceDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('path_tracer_reference_aov') then
    Exit;
  Dlg := TPathTracerReferenceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('path_tracer_reference_aov', Dlg);
end;

procedure TDesignFrame.ShowLandscapeGrassWpoDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('landscape_grass_nanite_wpo') then
    Exit;
  Dlg := TLandscapeGrassWpoForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('landscape_grass_nanite_wpo', Dlg);
end;

procedure TDesignFrame.ShowRbfPoseDriverDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('skeleton_curve_morph_pose_driver') then
    Exit;
  Dlg := TRbfPoseDriverForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('skeleton_curve_morph_pose_driver', Dlg);
end;

procedure TDesignFrame.ShowAudioInsightsModulationDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('audio_insights_modulation_matrix') then
    Exit;
  Dlg := TAudioInsightsModulationForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('audio_insights_modulation_matrix', Dlg);
end;

procedure TDesignFrame.ShowNavMeshInvokerPoolDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('smart_navmesh_invoker_octree') then
    Exit;
  Dlg := TNavMeshInvokerPoolForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('smart_navmesh_invoker_octree', Dlg);
end;

procedure TDesignFrame.ShowDataValidationGateDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('data_validation_changelist_gate') then
    Exit;
  Dlg := TDataValidationGateForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('data_validation_changelist_gate', Dlg);
end;

procedure TDesignFrame.ShowPcgSubdivisionGrammarDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pcg_surface_grammar_subdivision') then
    Exit;
  Dlg := TPcgSubdivisionGrammarForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pcg_surface_grammar_subdivision', Dlg);
end;

procedure TDesignFrame.ShowSequencerTimeWarpLayersDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('sequencer_anim_layer_timewarp') then
    Exit;
  Dlg := TSequencerTimeWarpLayersForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('sequencer_anim_layer_timewarp', Dlg);
end;

procedure TDesignFrame.ShowLumenCardAtlasDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('lumen_card_capture_radiosity_inspector') then
    Exit;
  Dlg := TLumenCardAtlasForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('lumen_card_capture_radiosity_inspector', Dlg);
end;

procedure TDesignFrame.ShowMemoryInsightsLlmDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('memory_insights_llm_alloc_tracker') then
    Exit;
  Dlg := TMemoryInsightsLlmForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('memory_insights_llm_alloc_tracker', Dlg);
end;

procedure TDesignFrame.ShowSvtVirtualTexturePoolDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('virtual_texture_streaming_mip_pool') then
    Exit;
  Dlg := TSvtVirtualTexturePoolForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('virtual_texture_streaming_mip_pool', Dlg);
end;

procedure TDesignFrame.ShowChaosCachePlayerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_destruction_cache_player') then
    Exit;
  Dlg := TChaosCachePlayerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_destruction_cache_player', Dlg);
end;

procedure TDesignFrame.ShowNaniteSkeletalSkinningDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('nanite_skeletal_mesh_skinning') then
    Exit;
  Dlg := TNaniteSkeletalSkinningForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('nanite_skeletal_mesh_skinning', Dlg);
end;

procedure TDesignFrame.ShowPsoPrecacheBundlingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pso_precache_shader_bundling') then
    Exit;
  Dlg := TPsoPrecacheBundlingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pso_precache_shader_bundling', Dlg);
end;

procedure TDesignFrame.ShowInstancedStructBagDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('instanced_struct_property_bag') then
    Exit;
  Dlg := TInstancedStructBagForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('instanced_struct_property_bag', Dlg);
end;

procedure TDesignFrame.ShowModelingCageBakerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('modeling_cage_attribute_baker') then
    Exit;
  Dlg := TModelingCageBakerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('modeling_cage_attribute_baker', Dlg);
end;

procedure TDesignFrame.ShowAnimNextScheduleDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('animnext_parallel_pose_schedule') then
    Exit;
  Dlg := TAnimNextScheduleForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('animnext_parallel_pose_schedule', Dlg);
end;

procedure TDesignFrame.ShowColorCorrectRegionsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('color_correct_regions_cdl') then
    Exit;
  Dlg := TColorCorrectRegionsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('color_correct_regions_cdl', Dlg);
end;

procedure TDesignFrame.ShowElectraImgMediaExrDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('electra_imgmedia_exr_streamer') then
    Exit;
  Dlg := TElectraImgMediaExrForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('electra_imgmedia_exr_streamer', Dlg);
end;

procedure TDesignFrame.ShowAssetAuditPakchunkDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('asset_audit_pakchunk_partitioner') then
    Exit;
  Dlg := TAssetAuditPakchunkForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('asset_audit_pakchunk_partitioner', Dlg);
end;

procedure TDesignFrame.ShowDaySequenceVaultDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('day_sequence_celestial_vault') then
    Exit;
  Dlg := TDaySequenceVaultForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('day_sequence_celestial_vault', Dlg);
end;

procedure TDesignFrame.ShowMetaHumanAnimatorSolveDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('metahuman_animator_depth_solve') then
    Exit;
  Dlg := TMetaHumanAnimatorSolveForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('metahuman_animator_depth_solve', Dlg);
end;

procedure TDesignFrame.ShowTextureGraphBakerDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('texture_graph_procedural_baker') then
    Exit;
  Dlg := TTextureGraphBakerForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('texture_graph_procedural_baker', Dlg);
end;

procedure TDesignFrame.ShowRewindDebuggerTraceDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('rewind_debugger_anim_trace') then
    Exit;
  Dlg := TRewindDebuggerTraceForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('rewind_debugger_anim_trace', Dlg);
end;

procedure TDesignFrame.ShowSwitchboardConcertDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('switchboard_multiuser_concert') then
    Exit;
  Dlg := TSwitchboardConcertForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('switchboard_multiuser_concert', Dlg);
end;

procedure TDesignFrame.ShowNetworkInsightsPushModelDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('network_insights_pushmodel_trace') then
    Exit;
  Dlg := TNetworkInsightsPushModelForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('network_insights_pushmodel_trace', Dlg);
end;

procedure TDesignFrame.ShowPixelInspectorRdgDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pixel_inspector_gbuffer_rdg') then
    Exit;
  Dlg := TPixelInspectorRdgForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pixel_inspector_gbuffer_rdg', Dlg);
end;

procedure TDesignFrame.ShowPcgGpuComputeHlslDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('pcg_gpu_compute_hlsl_spawner') then
    Exit;
  Dlg := TPcgGpuComputeHlslForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('pcg_gpu_compute_hlsl_spawner', Dlg);
end;

procedure TDesignFrame.ShowMaterialAnalyzerVgprDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('material_analyzer_vgpr_occupancy') then
    Exit;
  Dlg := TMaterialAnalyzerVgprForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('material_analyzer_vgpr_occupancy', Dlg);
end;

procedure TDesignFrame.ShowProjectLauncherDlcDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('project_launcher_dlc_cook_matrix') then
    Exit;
  Dlg := TProjectLauncherDlcForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('project_launcher_dlc_cook_matrix', Dlg);
end;

procedure TDesignFrame.ShowAnimationWarpingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('animation_warping_stride_slope') then
    Exit;
  Dlg := TAnimationWarpingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('animation_warping_stride_slope', Dlg);
end;

procedure TDesignFrame.ShowSkeletalMergeAnimSharingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('skeletal_mesh_merge_anim_sharing') then
    Exit;
  Dlg := TSkeletalMergeAnimSharingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('skeletal_mesh_merge_anim_sharing', Dlg);
end;

procedure TDesignFrame.ShowSubstrateGlintLutDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('substrate_glint_specular_lut') then
    Exit;
  Dlg := TSubstrateGlintLutForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('substrate_glint_specular_lut', Dlg);
end;

procedure TDesignFrame.ShowSparseVolumeTexVdbDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('sparse_volume_texture_vdb_streamer') then
    Exit;
  Dlg := TSparseVolumeTexVdbForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('sparse_volume_texture_vdb_streamer', Dlg);
end;

procedure TDesignFrame.ShowChaosFleshMusclesDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_flesh_muscle_fiber_dmm') then
    Exit;
  Dlg := TChaosFleshMusclesForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_flesh_muscle_fiber_dmm', Dlg);
end;

procedure TDesignFrame.ShowAudioMotorSimRpmDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('audio_motor_sim_granular_rpm') then
    Exit;
  Dlg := TAudioMotorSimRpmForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('audio_motor_sim_granular_rpm', Dlg);
end;

procedure TDesignFrame.ShowChaosNetworkedPhysicsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_async_networked_physics') then
    Exit;
  Dlg := TChaosNetworkedPhysicsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_async_networked_physics', Dlg);
end;

procedure TDesignFrame.ShowCameraLensFileFizDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('camera_calibration_ulensfile_fiz') then
    Exit;
  Dlg := TCameraLensFileFizForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('camera_calibration_ulensfile_fiz', Dlg);
end;

procedure TDesignFrame.ShowRigVmBytecodeOptDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('rigvm_bytecode_ast_optimizer') then
    Exit;
  Dlg := TRigVmBytecodeOptForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('rigvm_bytecode_ast_optimizer', Dlg);
end;

procedure TDesignFrame.ShowCsvProfilerPerfReportDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('csv_profiler_perfreport_gate') then
    Exit;
  Dlg := TCsvProfilerPerfReportForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('csv_profiler_perfreport_gate', Dlg);
end;

procedure TDesignFrame.ShowTemporalSuperResDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('temporal_super_resolution_tsr') then
    Exit;
  Dlg := TTemporalSuperResForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('temporal_super_resolution_tsr', Dlg);
end;

procedure TDesignFrame.ShowFastGeoStreamingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('fastgeo_streaming_world_partition') then
    Exit;
  Dlg := TFastGeoStreamingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('fastgeo_streaming_world_partition', Dlg);
end;

procedure TDesignFrame.ShowLumenHwrtHitLightingDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('lumen_hardware_rt_hit_lighting') then
    Exit;
  Dlg := TLumenHwrtHitLightingForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('lumen_hardware_rt_hit_lighting', Dlg);
end;

procedure TDesignFrame.ShowGasPredictionKeyDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('gameplay_ability_prediction_key') then
    Exit;
  Dlg := TGasPredictionKeyForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('gameplay_ability_prediction_key', Dlg);
end;

procedure TDesignFrame.ShowControlRigPhysicsDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('control_rig_physics_rigidbody_anim') then
    Exit;
  Dlg := TControlRigPhysicsForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('control_rig_physics_rigidbody_anim', Dlg);
end;

procedure TDesignFrame.ShowCommonLoadingScreenDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('common_loading_screen_shader_pipelining') then
    Exit;
  Dlg := TCommonLoadingScreenForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('common_loading_screen_shader_pipelining', Dlg);
end;

procedure TDesignFrame.ShowMassReplicationBubbleDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('mass_replication_iris_bubble') then
    Exit;
  Dlg := TMassReplicationBubbleForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('mass_replication_iris_bubble', Dlg);
end;

procedure TDesignFrame.ShowDynamicMeshBvhSculptDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('dynamic_mesh_bvh_boolean_sculpt') then
    Exit;
  Dlg := TDynamicMeshBvhSculptForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('dynamic_mesh_bvh_boolean_sculpt', Dlg);
end;

procedure TDesignFrame.ShowChaosVehicleAeroThermDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('chaos_vehicles_aerodynamics_downforce') then
    Exit;
  Dlg := TChaosVehicleAeroThermForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('chaos_vehicles_aerodynamics_downforce', Dlg);
end;

procedure TDesignFrame.ShowAutomationDriverSlateDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('unreal_automation_driver_slate_uitest') then
    Exit;
  Dlg := TAutomationDriverSlateForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('unreal_automation_driver_slate_uitest', Dlg);
end;

procedure TDesignFrame.ShowMovieRenderGraphDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('movie_render_graph_layers_cryptomatte') then
    Exit;
  Dlg := TMovieRenderGraphForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('movie_render_graph_layers_cryptomatte', Dlg);
end;

procedure TDesignFrame.ShowLiveLinkHubRouterDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('live_link_hub_timecode_router') then
    Exit;
  Dlg := TLiveLinkHubRouterForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('live_link_hub_timecode_router', Dlg);
end;

procedure TDesignFrame.ShowCharacterTrajectoryPredDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('motion_trajectory_character_predictor') then
    Exit;
  Dlg := TCharacterTrajectoryPredForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('motion_trajectory_character_predictor', Dlg);
end;

procedure TDesignFrame.ShowMetaSoundBuilderGraphDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('metasound_builder_dynamic_patch') then
    Exit;
  Dlg := TMetaSoundBuilderGraphForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('metasound_builder_dynamic_patch', Dlg);
end;

procedure TDesignFrame.ShowLandscapePatchStackDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('landscape_patch_nondestructive_stack') then
    Exit;
  Dlg := TLandscapePatchStackForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('landscape_patch_nondestructive_stack', Dlg);
end;

procedure TDesignFrame.ShowNiagaraVectorVmSimdDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('niagara_vectorvm_simd_optimizer') then
    Exit;
  Dlg := TNiagaraVectorVmSimdForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('niagara_vectorvm_simd_optimizer', Dlg);
end;

procedure TDesignFrame.ShowEnhancedInputComboAuditDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('enhanced_input_combo_keybind_auditor') then
    Exit;
  Dlg := TEnhancedInputComboAuditForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('enhanced_input_combo_keybind_auditor', Dlg);
end;

procedure TDesignFrame.ShowSlatePostBufferBlurDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('slate_postbuffer_ui_blur_mask') then
    Exit;
  Dlg := TSlatePostBufferBlurForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('slate_postbuffer_ui_blur_mask', Dlg);
end;

procedure TDesignFrame.ShowTaskGraphSchedulerProfDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('taskgraph_lowlevel_scheduler_insights') then
    Exit;
  Dlg := TTaskGraphSchedulerProfForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('taskgraph_lowlevel_scheduler_insights', Dlg);
end;

procedure TDesignFrame.ShowIoStoreOnDemandHttpDialog;
var
  Dlg: TForm;
begin
  if not CanCreateNonModalStudio('iostore_ondemand_http_chunk_streamer') then
    Exit;
  Dlg := TIoStoreOnDemandHttpForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    @NprStudioModifiedCallback);
  PresentStudioForm('iostore_ondemand_http_chunk_streamer', Dlg);
end;


{
  Copyright 2018-2024 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Frame where you can design
  a xxx.castle-user-interface, xxx.castle-transform, xxx.castle-component file. }
unit FrameDesign;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, ExtCtrls, StdCtrls, ComCtrls,
  Spin, Buttons, ButtonPanel, Menus, ActnList, Contnrs, Generics.Collections,
  // for icons
  DataModuleIcons, ImgList,
  // for TOIPropertyGrid usage
  ObjectInspector, PropEdits, PropEditUtils, GraphPropEdits,
  CollectionPropEditForm, ComponentEditors,
  // CGE units
  CastleControl, CastleUIControls, CastlePropEdits, CastleDialogs,
  CastleSceneCore, CastleKeysMouse, CastleVectors, CastleRectangles,
  CastleViewport, CastleClassUtils, CastleControls, CastleTiledMap,
  CastleCameras, CastleBoxes, CastleTransform, CastleDebugTransform,
  CastleColors, CastleScene, CastleRenderOptions, CastleEditorPropEdits,
  CastleImages, CastleUtils, CastleTerrain, CastleNprShader, CastleDesignAnnotations,
  CastlePrefabOverrides, CastleStreamingZone, CastleSequencer, CastleStateGraph, CastleParticles,
  CastleNavNetwork, CastleAudioMixer, CastlePostProcessVolume, CastleLocalizationTable, CastleVariantSet, CastleSplinePath, CastleDecalProjector, CastleTimeOfDayWeather, CastleDataTable, CastleModularSnap, CastleDialogueQuest, CastleFoliageBiome, CastleIkRig, CastleDestructible, CastleScalability, CastleMaterialGraph, CastleWaterSystem, CastleCsgModeler, CastleGameplayAbility, CastleEnhancedInput, CastleVirtualCamera, CastleClothRope, CastleUtilityAi, CastleSaveReplay, CastleVehicleSystem, CastleBlendMontage, CastleEqsTactical, CastleInventoryCraft, CastleNetcodeIris, CastleMetaSound, CastleTilemap2DPlus, CastleVolumetrics, CastleGeometryScript, CastleMotionMatching, CastleMassEntity, CastleVoxelTerrain, CastleShallowFluid, CastleRagdollHit, CastleCommonUiMvvm, CastleHlodBaker, CastleRibbonTrail, CastlePcgSettlement, CastleStateTree, CastleControlRig, CastleSpringArm, CastleErosionBaker, CastleMegaLights, CastleGameplayCue, CastleDataLayers, CastleJiggleBone, CastleSoundscape, CastleChooserTable, CastleGroomHair, CastleTraversalParkour, CastleRuntimeVt, CastleMover2, CastleCameraRigRail, CastleMeshletCluster, CastleTetSoftBody, CastleMassTraffic, CastleSurfaceGi, CastleContextualAnim, CastleTargetingSystem, CastleMutableCharacter, CastleRiverSpline, CastleOccluderFader, CastleGameplayDebugger, CastleWindField, CastleAssetPreloader, CastleSubstrateMaterial, CastleFireGrid2D, CastleGameplayMessenger, CastleOctahedralImpostor, CastlePoseSnapshot, CastleGravityField, CastleCloudShadows, CastleBallisticSolver, CastleAcousticSpace, CastleBlueprint, CastlePcgGraph, CastleAnimBlueprint, CastleBehaviorTree, CastleNiagaraStack, CastleWidgetAnim, CastleIkRetargeter, CastlePhysicsAsset, CastleUvEditor, CastleLevelInstance, CastleMaterialInstance, CastleMeshEditor, CastleRecastNavMesh, CastleLandscapeLayers, CastleBlueprintScs, CastleVertexPaint, CastleTakeRecorder, CastleInterchange, CastleLightmassBaker, CastleRemoteControl,
  // editor units
  FrameAnchors, CastleShellCtrls, EditorUtils, EditorUeTheme,
  CastleTransformManipulate, DesignUndoSystem, DesignCameraPreview,
  DesignObjectInspector, ToolDesignSandboxDiff, ToolNprShaderStudio, ToolDesignAnnotations,
  ToolPrefabOverrides, ToolWorldStreaming, ToolSequencer, ToolStateGraph, ToolParticleStudio,
  ToolNavNetwork, ToolAudioMixer, ToolAssetGraph, ToolPostProcessStudio, ToolLocalization, ToolResponsiveSim, ToolVariantManager, ToolSplineStudio, ToolDecalStudio, ToolTimeOfDayStudio, ToolDataTableStudio, ToolModularSnap, ToolDialogueQuest, ToolFoliageBiome, ToolIkRig, ToolDestructible, ToolFrameProfiler, ToolMaterialGraph, ToolWaterStudio, ToolCsgStudio, ToolAbilityStudio, ToolInputStudio, ToolVirtualCamera, ToolClothStudio, ToolUtilityAi, ToolSaveReplay, ToolStudioHub, ToolVehicleStudio, ToolBlendMontage, ToolEqsStudio, ToolInventoryStudio, ToolNetcodeStudio, ToolMetaSoundStudio, ToolTilemapStudio, ToolVolumetricStudio, ToolGeometryScript, ToolPlaytestGauntlet, ToolMotionMatching, ToolMassEntity, ToolVoxelStudio, ToolFluidStudio, ToolRagdollStudio, ToolCommonUiStudio, ToolHlodStudio, ToolRibbonStudio, ToolSettlementStudio, ToolTelemetryInsights, ToolStateTree, ToolControlRig, ToolSpringArm, ToolErosionStudio, ToolMegaLights, ToolGameplayCue, ToolDataLayers, ToolJiggleBone, ToolSoundscape, ToolRegressionHarness, ToolChooserTable, ToolGroomStudio, ToolTraversalStudio, ToolRvtStudio, ToolMoverStudio, ToolCameraRail, ToolMeshletStudio, ToolTetSoftBody, ToolMassTraffic, ToolLiveCookAuditor, ToolSurfaceGi, ToolContextualAnim, ToolTargetingStudio, ToolMutableStudio, ToolRiverStudio, ToolOccluderFader, ToolGameplayDebugger, ToolWindStudio, ToolPreloadStudio, ToolCollabPresence, ToolSubstrateStudio, ToolFireGrid2D, ToolGameplayMessenger, ToolOctahedralImpostor, ToolPoseSnapshot, ToolMacroRecorder, ToolGravityField, ToolCloudShadows, ToolPrefabDiffMerge, ToolBallisticStudio, ToolAcousticSpace, ToolBudgetTreemap, ToolLodInstancing, ToolShaderComplexity, ToolBlueprintEditor, ToolPcgGraph, ToolAnimBlueprint, ToolBehaviorTree, ToolNiagaraStack, ToolWidgetAnim, ToolIkRetargeter, ToolPhysicsAsset, ToolUvEditor, ToolLevelInstance, ToolMaterialInstance, ToolMeshEditor, ToolRecastNavMesh, ToolLandscapeLayers, ToolBlueprintScs, ToolVertexPaint, ToolTakeRecorder, ToolInterchange, ToolLightmassBaker, ToolRemoteControl, ToolDockableWorkspace, ToolSubEditorViewport, ToolGltfSkinBinding, ToolX3DMeshBufferBinding, ToolGlslEffectCodegen, ToolPieLiveGraphDebugger, ToolGpuInstancedBatches, ToolGpuNiagaraRenderer, ToolAssetReferenceViewer, ToolRhiComputeBridge, ToolMovieRenderQueue, ToolVirtualShadowMaps, ToolPcgBiomeCore, ToolChaosVisualDebugger, ToolMetaHumanRigLogic, ToolModularControlRig, ToolGameplayCameraSystem, ToolZenDdcIoStore, ToolPixelStreaming2, ToolFunctionalTestFrontend, ToolDataflowFracture, ToolChaosClothPanel, ToolNaniteTessellation, ToolHeterogeneousVolumes, ToolSkeletalDeformerMl, ToolNDisplayIcvfx, ToolDmxLightingConsole, ToolZoneGraphSmartObjects, ToolWorldPartition2dGrid, ToolUnrealHordeUba, ToolUsdStageLayer, ToolComposurePlate, ToolMotionDesignCloner, ToolChaosModularVehicle, ToolWaterBuoyancyPontoons, ToolNiagaraFluidsGrid3d, ToolMassAvoidanceLod, ToolMotionWarpingWindows, ToolWidgetReflectorSlate, ToolZenCookOnTheFly, ToolPathTracerReference, ToolLandscapeGrassWpo, ToolRbfPoseDriver, ToolAudioInsightsModulation, ToolNavMeshInvokerPool, ToolDataValidationGate, ToolPcgSubdivisionGrammar, ToolSequencerTimeWarpLayers, ToolLumenCardAtlas, ToolMemoryInsightsLlm, ToolSvtVirtualTexturePool, ToolChaosCachePlayer, ToolNaniteSkeletalSkinning, ToolPsoPrecacheBundling, ToolInstancedStructBag, ToolModelingCageBaker, ToolAnimNextSchedule, ToolColorCorrectRegions, ToolElectraImgMediaExr, ToolAssetAuditPakchunk,
  ToolDaySequenceVault, ToolMetaHumanAnimatorSolve, ToolTextureGraphBaker, ToolRewindDebuggerTrace, ToolSwitchboardConcert,
  ToolNetworkInsightsPushModel, ToolPixelInspectorRdg, ToolPcgGpuComputeHlsl, ToolMaterialAnalyzerVgpr, ToolProjectLauncherDlc,
  ToolAnimationWarping, ToolSkeletalMergeAnimSharing, ToolSubstrateGlintLut,
  ToolSparseVolumeTexVdb, ToolChaosFleshMuscles, ToolAudioMotorSimRpm,
  ToolChaosNetworkedPhysics, ToolCameraLensFileFiz, ToolRigVmBytecodeOpt,
  ToolCsvProfilerPerfReport, ToolTemporalSuperRes, ToolFastGeoStreaming,
  ToolLumenHwrtHitLighting, ToolGasPredictionKey, ToolControlRigPhysics,
  ToolCommonLoadingScreen, ToolMassReplicationBubble, ToolDynamicMeshBvhSculpt,
  ToolChaosVehicleAeroTherm, ToolAutomationDriverSlate, ToolMovieRenderGraph,
  ToolLiveLinkHubRouter, ToolCharacterTrajectoryPred, ToolMetaSoundBuilderGraph,
  ToolLandscapePatchStack, ToolNiagaraVectorVmSimd, ToolEnhancedInputComboAudit,
  ToolSlatePostBufferBlur, ToolTaskGraphSchedulerProf, ToolIoStoreOnDemandHttp;

type
  TProposeOpenDesignEvent = procedure (const DesignUrl: String) of object;

  TBooleanEvent = function: Boolean of object;

  TMode = (
    moInteract,
    moSelect,
    moTranslate,
    moRotate,
    moScale,
    moUniversal
  );

  TTerrainEditorBrushTool = (
    tebtRaise,
    tebtLower,
    tebtSmooth,
    tebtFlatten,
    tebtSplat1,
    tebtSplat2,
    tebtSplat3,
    tebtSplat4
  );

  TPCGScatterEditorBrushTool = (
    sebtPaint,
    sebtErase
  );

  { Frame to visually design component hierarchy. }
  TDesignFrame = class(TFrame)
    ActionApiReferenceOfCurrent: TAction;
    ActionPlayStop: TAction;
    ActionSimulationPauseUnpause: TAction;
    ActionSimulationPlayStop: TAction;
    ActionListDesign: TActionList;
    ButtonResetTransformation: TButton;
    ButtonClearTranslation: TButton;
    ButtonPlayStop: TSpeedButton;
    ButtonApiReferenceForCurrent: TSpeedButton;
    EditFindInHierarchy: TEdit;
    LabelPhysics: TLabel;
    LabelPlayStop: TLabel;
    LabelViewport: TLabel;
    LabelHeaderUi: TLabel;
    LabelEventsInfo: TLabel;
    LabelSimulation: TLabel;
    LabelSizeInfo: TLabel;
    MemoInfo: TMemo;
    MenuTreeViewItemDuplicateLinked: TMenuItem;
    PanelSpinEditAllowVerticalCentering: TPanel;
    ExportToModelDialog: TCastleSaveDialog;
    SeparatorBeforeChangeClass: TMenuItem;
    MenuItemChangeClassUserInterface: TMenuItem;
    MenuItemChangeClassNonVisual: TMenuItem;
    MenuItemChangeClassTransform: TMenuItem;
    MenuItemChangeClassBehavior: TMenuItem;
    MenuTreeViewItemSaveSelected: TMenuItem;
    MenuSeparator1: TMenuItem;
    MenuTreeViewItemCut: TMenuItem;
    MenuItemSeparator898989: TMenuItem;
    MenuTreeViewItemSeparator127u30130120983: TMenuItem;
    MenuTreeViewItemAddNonVisual: TMenuItem;
    MenuTreeViewItemAddBehavior: TMenuItem;
    MenuTreeViewItemRename: TMenuItem;
    MenuTreeViewItemAddTransform: TMenuItem;
    MenuTreeViewItemAddUserInterface: TMenuItem;
    MenuTreeViewItemDelete: TMenuItem;
    MenuTreeViewItemPaste: TMenuItem;
    MenuTreeViewItemCopy: TMenuItem;
    MenuTreeViewItemDuplicate: TMenuItem;
    MenuItemSeparator1: TMenuItem;
    PanelLayoutTop: TPanel;
    PanelLayoutTransform: TPanel;
    PanelEventsInfo: TPanel;
    PanelAnchors: TPanel;
    MenuTreeView: TPopupMenu;
    SaveDesignDialog: TCastleSaveDialog;
    SelfAnchorsFrame: TAnchorsFrame;
    ParentAnchorsFrame: TAnchorsFrame;
    CheckParentSelfAnchorsEqual: TCheckBox;
    ControlProperties: TPageControl;
    ControlsTree: TTreeView;
    LabelControlSelected: TLabel;
    LabelHierarchy: TLabel;
    PanelMiddleTop: TPanel;
    PanelMiddle: TPanel;
    PanelLeft: TPanel;
    PanelRight: TPanel;
    ButtonInteractMode: TSpeedButton;
    ButtonSimulationPlayStop: TSpeedButton;
    ButtonSimulationPause: TSpeedButton;
    ButtonSelectMode: TSpeedButton;
    ButtonTranslateMode: TSpeedButton;
    ButtonRotateMode: TSpeedButton;
    ButtonScaleMode: TSpeedButton;
    SpinEditSnap: TSpinEdit;
    Splitter1: TSplitter;
    TabLayoutScrollBox: TScrollBox;
    SplitterLeft: TSplitter;
    SplitterRight: TSplitter;
    TabAll: TTabSheet;
    TabEvents: TTabSheet;
    TabLayout: TTabSheet;
    TabBasic: TTabSheet;
    TabInfo: TTabSheet;
    UpdateObjectInspector: TTimer;
    procedure ActionApiReferenceOfCurrentExecute(Sender: TObject);
    procedure ActionPlayStopExecute(Sender: TObject);
    procedure ActionPlayStopUpdate(Sender: TObject);
    procedure ActionSimulationPauseUnpauseExecute(Sender: TObject);
    procedure ActionSimulationPauseUnpauseUpdate(Sender: TObject);
    procedure ActionSimulationPlayStopExecute(Sender: TObject);
    procedure ActionSimulationPlayStopUpdate(Sender: TObject);
    procedure ButtonClearTranslationClick(Sender: TObject);
    procedure ButtonResetTransformationClick(Sender: TObject);
    procedure ButtonRotateModeClick(Sender: TObject);
    procedure ButtonScaleModeClick(Sender: TObject);
    procedure ButtonSelectModeClick(Sender: TObject);
    procedure ButtonTranslateModeClick(Sender: TObject);
    procedure CheckParentSelfAnchorsEqualChange(Sender: TObject);
    procedure ControlsTreeAdvancedCustomDrawItem(Sender: TCustomTreeView;
      Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
      var PaintImages, DefaultDraw: Boolean);
    procedure ControlsTreeDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure ControlsTreeDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure ControlsTreeEditing(Sender: TObject; Node: TTreeNode;
      var AllowEdit: Boolean);
    procedure ControlsTreeEditingEnd(Sender: TObject; Node: TTreeNode;
      Cancel: Boolean);
    procedure ControlsTreeEndDrag(Sender, Target: TObject; X, Y: Integer);
    procedure ControlsTreeSelectionChanged(Sender: TObject);
    procedure ButtonInteractModeClick(Sender: TObject);
    procedure EditFindInHierarchyChange(Sender: TObject);
    procedure FrameResize(Sender: TObject);
    procedure MenuItemAddComponentClick(Sender: TObject);
    procedure MenuTreeViewItemCutClick(Sender: TObject);
    procedure MenuTreeViewItemDuplicateLinkedClick(Sender: TObject);
    procedure MenuTreeViewItemRenameClick(Sender: TObject);
    procedure MenuTreeViewItemDeleteClick(Sender: TObject);
    procedure MenuTreeViewItemCopyClick(Sender: TObject);
    procedure MenuTreeViewItemDuplicateClick(Sender: TObject);
    procedure MenuTreeViewItemPasteClick(Sender: TObject);
    procedure MenuTreeViewItemSaveSelectedClick(Sender: TObject);
    procedure MenuTreeViewPopup(Sender: TObject);
    procedure ClearDesign;
    procedure RenameSelectedItem;
    procedure PerformUndoRedo(const UHE: TUndoHistoryElement);
    procedure PerformRedo;
    procedure PerformUndo;
    procedure UpdateObjectInspectorTimer(Sender: TObject);
  protected
    procedure SetParent(AParent: TWinControl); override;
  private
    type
      { UI layer that can intercept mouse clicks and drags. }
      TDesignerLayer = class(TCastleUserInterface)
      strict private
        type
          TUiDraggingMode = (dmNone, dmTranslate, dmResize, dmMarquee);
        var
          UiPendingMove: TVector2;
          UiDraggingMode: TUiDraggingMode;
          ResizingHorizontal: THorizontalPosition; //< Defined only when UiDraggingMode=dmResize
          ResizingVertical: TVerticalPosition; //< Defined only when UiDraggingMode=dmResize
          MarqueeStartPos, MarqueeCurrentPos: TVector2;
          MarqueeActive: Boolean;
          LabelHover, LabelSelected, LabelStatistics, LabelDragPreview, LabelGizmoDragHud: TCastleLabel;
          RectHover, RectSelected, RectStatistics, RectDragPreview, RectGizmoDragHud: TCastleRectangleControl;
        { Should clicking inside UI rectangle start resizing (not only moving?). }
        function IsResizing(const UI: TCastleUserInterface; const Position: TVector2;
          out Horizontal: THorizontalPosition;
          out Vertical: TVerticalPosition; out Hint: String): Boolean;
        function IsResizing(const UI: TCastleUserInterface; const Position: TVector2;
          out Horizontal: THorizontalPosition;
          out Vertical: TVerticalPosition): Boolean;
        procedure SelectComponentsInMarquee(const MarqueeRect: TFloatRectangle;
          const Additive: Boolean);
      public
        Frame: TDesignFrame;
        LayerPhysicsSimulation: TCastleUserInterface;
        LabelPhysicsSimulationRunning: TCastleLabel;
        LabelPhysicsSimulationPaused: TCastleLabel;
        OnGLContextOpen: TNotifyEvent;
        constructor Create(AOwner: TComponent); override;
        procedure GLContextOpen; override;
        function Press(const Event: TInputPressRelease): Boolean; override;
        function Release(const Event: TInputPressRelease): Boolean; override;
        function Motion(const Event: TInputMotion): Boolean; override;
        procedure Render; override;

        { UI under given mouse position.
          AMousePosition is in coordinates local to TCastleControl and follows
          CGE conventions that Y goes from bottom to top.

          Note: In most cases, prefer to call HoverComponent.
          HoverUserInterface *does not* consider transforms within TCastleViewport,
          it will just return TCastleViewport if mouse is over it.

          @param(EnterNestedDesigns If @true, we enter children loaded by TCastleDesign,
            in TCastleDesign.Design. This should almost never be used: such children
            are not selectable, their names may collide with names in main design etc.) }
        function HoverUserInterface(const AMousePosition: TVector2;
          const EnterNestedDesigns: Boolean = false): TCastleUserInterface;

        { UI or transform under given mouse position.
          AMousePosition is like for HoverUserInterface. }
        function HoverComponent(const AMousePosition: TVector2): TCastleComponent;
      end;

      TTreeNodeMap = class(specialize TDictionary<TComponent, TTreeNode>)
      end;

      TTreeNodeSide = (tnsInside, tnsBottom, tnsTop);

      TInspectorType = (itBasic, itLayout, itEvents, itAll);

    var
      Inspector: array [TInspectorType] of TCastleObjectInspector;
      FUndoSystem: TUndoSystem;
      PropertyEditorHook: TCastlePropertyEditorHook;
      FDesignUrl: String;
      FDesignRoot: TComponent;
      { Viewport created for editing design with FDesignRoot being TCastleTransform. }
      FDesignViewportForTransforms: TCastleViewport;
      { Owner of all components saved/loaded to the design file.
        Also owner of a temporary viewport for .castle-transform,
        in general this owns everything specific to display currrent design. }
      DesignOwner: TComponent;
      { If design is visual (DesignRoot is TCastleUserInterface or
        TCastleTransform) then this is non-nil and allows to visualize
        alternative selected camera view. }
      CameraPreview: TCameraPreview;
      FDesignerLayer: TDesignerLayer;
      FDesignModified: Boolean;
      CastleControl: TCastleControl;
      TreeNodeMap: TTreeNodeMap;
      Mode: TMode;
      InsideToggleModeClick: Boolean;
      ControlsTreeNodeUnderMouse: TTreeNode;
      ControlsTreeNodeUnderMouseSide: TTreeNodeSide;
      PendingErrorBox: String;
      TransformHover: TCastleTransformHover;
      TransformManipulate: TCastleTransformManipulate;
      CollectionPropertyEditorForm: TCollectionPropertyEditorForm;
      DesignStateBeforePhysicsRun: String;
      DesignModifiedBeforePhysicsRun: Boolean;
      FCurrentViewport: TCastleViewport;
      FCurrentViewportObserver: TFreeNotificationObserver;
      FComponentEditorDesigner: TComponentEditorDesigner;
      (*
      // The TransformDesigning mechanism works, but it unused for now.
      FTransformDesigning: TCastleTransform;
      FTransformDesigningObserver: TFreeNotificationObserver;
      *)

      // Last selected components (with AutoSelectParents=true)
      LastSelected: TComponentList;
      FShowColliders: Boolean;
      FShowNonVisualComponents: Boolean;
      FindActive: Boolean;
      FMaximizePreview: Boolean;
      FDragOverActive: Boolean;
      FDragOverPosition: TVector2;
      FDragOverCaption: String;
      FDragOverTargetUI: TCastleUserInterface;
      ButtonCoordSpace: TSpeedButton;
      ButtonPivotMode: TSpeedButton;
      LabelHeader3DSnap: TLabel;
      PanelSpinEditSnap3D: TPanel;
      SpinEditSnap3D: TFloatSpinEdit;
      ButtonSnapToFloor: TButton;
      ButtonSnapToFloorNormal: TButton;
      ButtonSnapToGrid: TButton;
      ButtonMoveTransformToView: TButton;
      ButtonCopyTransform: TButton;
      ButtonPasteTransform: TButton;
      ButtonAlignX: TButton;
      ButtonAlignY: TButton;
      ButtonAlignZ: TButton;
      ButtonDistributeX: TButton;
      ButtonDistributeY: TButton;
      ButtonDistributeZ: TButton;
      ButtonStackX: TButton;
      ButtonStackY: TButton;
      ButtonStackZ: TButton;
      ButtonMirrorX: TButton;
      ButtonMirrorY: TButton;
      ButtonMirrorZ: TButton;
      ButtonRotate90Y: TButton;
      ButtonRandomizeTransform: TButton;
      ButtonArrayDuplicate: TButton;
      ButtonRadialDuplicate: TButton;
      ButtonGridDuplicate: TButton;
      ButtonScatterDuplicate: TButton;
      ButtonProjectAlongView: TButton;
      ButtonSwapPositions: TButton;
      ButtonMatchSize: TButton;
      ButtonMatchRotation: TButton;
      ButtonArrangeCircle: TButton;
      ButtonArrangeGrid: TButton;
      ButtonExpandPositions: TButton;
      ButtonContractPositions: TButton;
      ButtonResetTransform: TButton;
      ButtonArrangeLine: TButton;
      ButtonSeparateOverlaps: TButton;
      ButtonProgressiveXform: TButton;
      ButtonArrangePath: TButton;
      ButtonArrangeHelix: TButton;
      ButtonCenterPivotOnChildren: TButton;
      ButtonArrangeArch: TButton;
      ButtonArrangeSphere: TButton;
      ButtonScaleGroupUp: TButton;
      ButtonScaleGroupDown: TButton;
      ButtonArrangeWave: TButton;
      ButtonArrangeEllipse: TButton;
      ButtonReversePositions: TButton;
      ButtonArrangeDisk: TButton;
      ButtonArrangeStairs: TButton;
      ButtonRadialExpand: TButton;
      ButtonRadialContract: TButton;
      ButtonArrangeTorus: TButton;
      ButtonArrangeZigzag: TButton;
      ButtonNormalizeSize: TButton;
      ButtonArrangeLissajous: TButton;
      ButtonArrangeCatenary: TButton;
      ButtonProjectOntoLine: TButton;
      ButtonArrangePolygon: TButton;
      ButtonArrangeSpiralVortex: TButton;
      ButtonProjectOntoPlane: TButton;
      ButtonArrangeTorusKnot: TButton;
      ButtonArrangeConcentricRings: TButton;
      ButtonProjectOntoSphere: TButton;
      ButtonArrangeCylinder: TButton;
      ButtonArrangePyramid: TButton;
      ButtonClampToPrimaryBounds: TButton;
      ButtonArrangeCone: TButton;
      ButtonArrangeHexGrid: TButton;
      ButtonPushOutsidePrimaryBounds: TButton;
      ButtonArrangeCubeFrame: TButton;
      ButtonArrangeBowl: TButton;
      ButtonSnapToPrimarySurface: TButton;
      ButtonShearSelection: TButton;
      ButtonTwistTaper: TButton;
      ButtonBendSelection: TButton;
      ButtonSpherifySelection: TButton;
      ButtonRippleSelection: TButton;
      ButtonSquashStretch: TButton;
      ButtonSwirlSelection: TButton;
      ButtonRadialFalloff: TButton;
      ButtonCylindrifySelection: TButton;
      ButtonBarrelPincushion: TButton;
      ButtonWaveDeform: TButton;
      ButtonSaddleDomeDeform: TButton;
      ButtonOctahedralDeform: TButton;
      ButtonParametricPreset: TButton;
      ButtonAimAtTarget: TButton;
      ButtonPilotTransform: TButton;
      ButtonViewTop: TButton;
      ButtonViewFront: TButton;
      ButtonViewRight: TButton;
      PanelLayoutUI: TPanel;
      ButtonUIAlignLeft: TButton;
      ButtonUIAlignCenterH: TButton;
      ButtonUIAlignRight: TButton;
      ButtonUIAlignBottom: TButton;
      ButtonUIAlignMiddleV: TButton;
      ButtonUIAlignTop: TButton;
      ButtonUIDistributeH: TButton;
      ButtonUIDistributeV: TButton;
      ButtonUIMatchSize: TButton;
      ButtonUISwapPos: TButton;
      ButtonUIGridArrange: TButton;
      ButtonUIStackH: TButton;
      ButtonUIStackV: TButton;
      ButtonUICenterInParent: TButton;
      ButtonUIFitParent: TButton;
      ButtonUIStretchRow: TButton;
      ButtonUIStretchCol: TButton;
      ButtonUIInsetParent: TButton;
      ButtonUISquareSize: TButton;
      ButtonUIGoldenRatio: TButton;
      ButtonUIAspect16x9: TButton;
      ButtonUIReverseOrder: TButton;
      ButtonUICircleArrange: TButton;
      ButtonUIFitAspect: TButton;
      ButtonUISnapParentEdge: TButton;
      ButtonUICascade: TButton;
      ButtonUITileMosaic: TButton;
      ButtonUIBorderRing: TButton;
      ButtonUIPyramid: TButton;
      ButtonUIDiamond: TButton;
      ButtonUICross: TButton;
      ButtonUIZigzag: TButton;
      ButtonUISpiral: TButton;
      ButtonUIHexGrid: TButton;
      ButtonUIWaveArch: TButton;
      ButtonUIArcFan: TButton;
      ButtonUIConcentricRings: TButton;
      ButtonUIDiagonalRamp: TButton;
      ButtonUICornerBrackets: TButton;
      ButtonUIFibonacciSplit: TButton;
      ButtonUIHudBars: TButton;
      ButtonUISplitScreen: TButton;
      ButtonUISidebars: TButton;
      ButtonUIPipOverlay: TButton;
      ButtonUIBentoGrid: TButton;
      ButtonUIImageNativeSize: TButton;
      ButtonUIScaling: TSpeedButton;
      PanelPropertyFilter: TPanel;
      EditPropertyFilter: TEdit;
      ButtonResetProperty: TSpeedButton;
      ButtonPropertyMatrix: TSpeedButton;
      MenuTreeViewItemToggleVisibility: TMenuItem;
      MenuTreeViewItemIsolateSelected: TMenuItem;
      MenuTreeViewItemShowAllHidden: TMenuItem;
      MenuTreeViewItemToggleLock: TMenuItem;
      MenuTreeViewItemUnlockAll: TMenuItem;
      MenuTreeViewItemToggleFavorite: TMenuItem;
      MenuTreeViewItemSelectFavorites: TMenuItem;
      MenuTreeViewItemPropertyMatrix: TMenuItem;
      MenuTreeViewItemSceneStats: TMenuItem;
      MenuTreeViewItemGroupSelected: TMenuItem;
      MenuTreeViewItemUngroupSelected: TMenuItem;
      MenuTreeViewItemArrayDuplicate: TMenuItem;
      MenuTreeViewItemRadialDuplicate: TMenuItem;
      MenuTreeViewItemGridDuplicate: TMenuItem;
      MenuTreeViewItemScatterDuplicate: TMenuItem;
      MenuTreeViewItemReplaceSelected: TMenuItem;
      MenuTreeViewItemInvertSelection: TMenuItem;
      MenuTreeViewItemSelectChildren: TMenuItem;
      MenuTreeViewItemSelectDescendants: TMenuItem;
      MenuTreeViewItemSelectSameClass: TMenuItem;
      MenuTreeViewItemSelectSameUrl: TMenuItem;
      MenuTreeViewItemSelectWithinRadius: TMenuItem;
      MenuTreeViewItemSelectByPattern: TMenuItem;
      MenuTreeViewItemSelectOverlapping: TMenuItem;
      MenuTreeViewItemSelectBySize: TMenuItem;
      MenuTreeViewItemSelectSameElevation: TMenuItem;
      MenuTreeViewItemSelectInCameraFrustum: TMenuItem;
      MenuTreeViewItemSelectByAxisRange: TMenuItem;
      MenuTreeViewItemSelectEmptyTransforms: TMenuItem;
      MenuTreeViewItemSelectNonUniformScale: TMenuItem;
      MenuTreeViewItemSelectRotatedTransforms: TMenuItem;
      MenuTreeViewItemSelectWithBehaviors: TMenuItem;
      MenuTreeViewItemSelectLightsAndCameras: TMenuItem;
      MenuTreeViewItemSelectSoundSources: TMenuItem;
      MenuTreeViewItemSelectHidden: TMenuItem;
      MenuTreeViewItemSelectOutliers: TMenuItem;
      MenuTreeViewItemSelectMissingUrl: TMenuItem;
      MenuTreeViewItemSelectDuplicatePos: TMenuItem;
      MenuTreeViewItemSelectLeaves: TMenuItem;
      MenuTreeViewItemSelectGroups: TMenuItem;
      MenuTreeViewItemSelectDesignInstances: TMenuItem;
      MenuTreeViewItemSelectPrimitives: TMenuItem;
      MenuTreeViewItemSelectSceneMeshes: TMenuItem;
      MenuTreeViewItemSelectUIControls: TMenuItem;
      MenuTreeViewItemSelectUIContainers: TMenuItem;
      MenuTreeViewItemSelectUIImagesAndLabels: TMenuItem;
      MenuTreeViewItemSelectUISizingMode: TMenuItem;
      MenuTreeViewItemSelectUICustomStyle: TMenuItem;
      MenuTreeViewItemSelectUIOutsideParent: TMenuItem;
      MenuTreeViewItemSelectUIOverlapping: TMenuItem;
      MenuTreeViewItemSelectUIDegenerate: TMenuItem;
      MenuTreeViewItemSelectDefaultNamed: TMenuItem;
      MenuTreeViewItemSelectShadowAudit: TMenuItem;
      MenuTreeViewItemSelectPhysicsAudit: TMenuItem;
      MenuTreeViewItemSelectNegativeScale: TMenuItem;
      MenuTreeViewItemSelectUIFractional: TMenuItem;
      MenuTreeViewItemSelectMultiViewports: TMenuItem;
      MenuTreeViewItemSelectUIClipped: TMenuItem;
      MenuTreeViewItemCopyTransform: TMenuItem;
      MenuTreeViewItemPasteTransform: TMenuItem;
      MenuTreeViewItemExpandAll: TMenuItem;
      MenuTreeViewItemCollapseAll: TMenuItem;
      FLockedComponents: TComponentList;
      FFavoriteComponents: TComponentList;
      FComponentColorTags: array [1..5] of TComponentList;
      FSelectionSets: array [0..9] of TStringList;
      FSelectionHistory: array [0..31] of TStringList;
      FSelectionHistoryCount: Integer;
      FSelectionHistoryIndex: Integer;
      FNavigatingSelectionHistory: Boolean;
      MenuTreeViewItemBatchRename: TMenuItem;
      MenuTreeViewItemPasteHere: TMenuItem;
      MenuTreeViewItemColorTag: TMenuItem;
      MenuTreeViewItemSelectColorTag: TMenuItem;
      MenuTreeViewItemExtractSubDesign: TMenuItem;
      MenuTreeViewItemUnpackDesign: TMenuItem;
      MenuTreeViewItemSortChildrenAZ: TMenuItem;
      MenuTreeViewItemSortChildrenSpatial: TMenuItem;
      MenuTreeViewItemBatchReplaceUrls: TMenuItem;
      MenuTreeViewItemAlignTransformToCamera: TMenuItem;
      ButtonAlignTransformToCam: TButton;
      MenuTreeViewItemQuickCollider: TMenuItem;
      ButtonQuickCollider: TButton;
      MenuTreeViewItemCopyProps: TMenuItem;
      MenuTreeViewItemPasteProps: TMenuItem;
      MenuTreeViewItemMoveUp: TMenuItem;
      MenuTreeViewItemMoveDown: TMenuItem;
      MenuTreeViewItemSelectReferences: TMenuItem;
      ButtonCaptureScreenshot: TSpeedButton;
      MenuTreeViewItemFlattenSelected: TMenuItem;
      MenuTreeViewItemFreezeScale: TMenuItem;
      ButtonFreezeScale: TButton;
      MenuTreeViewItemLightingRig: TMenuItem;
      MenuTreeViewItemCompareComponents: TMenuItem;
      MenuTreeViewItemEditNote: TMenuItem;
      MenuTreeViewItemQuickUiLayout: TMenuItem;
      MenuTreeViewItemEnvironmentPreset: TMenuItem;
      MenuTreeViewItemComplexityProfiler: TMenuItem;
      MenuTreeViewItemSyncNameWithUrl: TMenuItem;
      MenuTreeViewItemCameraNavSetup: TMenuItem;
      MenuTreeViewItemUiThemePalette: TMenuItem;
      MenuTreeViewItemMaterialPreset: TMenuItem;
      MenuTreeViewItemGeneratePascalCode: TMenuItem;
      MenuTreeViewItemAnimationController: TMenuItem;
      MenuTreeViewItemReplaceWithDesignFile: TMenuItem;
      MenuTreeViewItemBlockoutKit: TMenuItem;
      MenuTreeViewItemQuickSoundSetup: TMenuItem;
      MenuTreeViewItemQuickPhysicsJoint: TMenuItem;
      MenuTreeViewItemRenderingOptimizer: TMenuItem;
      MenuTreeViewItemBookmarksManager: TMenuItem;
      MenuTreeViewItemGameplayMarkers: TMenuItem;
      MenuTreeViewItemBillboardStickSetup: TMenuItem;
      MenuTreeViewItemSceneInstancing: TMenuItem;
      MenuTreeViewItemPhysicsConfigurator: TMenuItem;
      MenuTreeViewItemUiResolutionTester: TMenuItem;
      MenuTreeViewItemWorldTextCallout: TMenuItem;
      MenuTreeViewItemQuickImageTransform: TMenuItem;
      MenuTreeViewItemHierarchySanitizer: TMenuItem;
      MenuTreeViewItemExportHierarchyReport: TMenuItem;
      MenuTreeViewItemQuickHudElements: TMenuItem;
      MenuTreeViewItemQuickTerrainGenerator: TMenuItem;
      MenuTreeViewItemLivingAiSetup: TMenuItem;
      MenuTreeViewItemGameScreenTemplate: TMenuItem;
      MenuTreeViewItemMultiViewportSetup: TMenuItem;
      MenuTreeViewItemComponentPresets: TMenuItem;
      MenuTreeViewItemQuickTiledMap: TMenuItem;
      MenuTreeViewItemQuickFlashEffect: TMenuItem;
      MenuTreeViewItemQuickNotifications: TMenuItem;
      MenuTreeViewItemClipPlaneSlicer: TMenuItem;
      MenuTreeViewItemLevelBoundaryWalls: TMenuItem;
      MenuTreeViewItemQuickMaskSetup: TMenuItem;
      MenuTreeViewItemQuickTypography: TMenuItem;
      MenuTreeViewItemQuickComponentFactory: TMenuItem;
      MenuTreeViewItemQuickShapeGenerator: TMenuItem;
      MenuTreeViewItemQuickInteractiveForm: TMenuItem;
      MenuTreeViewItemQuickTouchNav: TMenuItem;
      MenuTreeViewItemQuickToggleGroup: TMenuItem;
      MenuTreeViewItemNineSliceSetup: TMenuItem;
      MenuTreeViewItemMultiLightTweaker: TMenuItem;
      MenuTreeViewItemQuickFontFamily: TMenuItem;
      MenuTreeViewItemQuickBitmapFont: TMenuItem;
      MenuTreeViewItemQuickScrollView: TMenuItem;
      MenuTreeViewItemQuickCrosshair: TMenuItem;
      MenuTreeViewItemQuickTerrainCombine: TMenuItem;
      MenuTreeViewItemQuickThirdPersonRig: TMenuItem;
      MenuTreeViewItemQuickVirtualKeyboard: TMenuItem;
      MenuTreeViewItemQuickColorCustomizer: TMenuItem;
      MenuTreeViewItemDesignReadinessAudit: TMenuItem;
      MenuTreeViewItemExportModelWizard: TMenuItem;
      MenuTreeViewSubmenu3DTools: TMenuItem;
      MenuTreeViewSubmenu2DTools: TMenuItem;
      MenuTreeViewSubmenuBatchTools: TMenuItem;
      MenuTreeViewSubmenuDuplicate: TMenuItem;
      MenuTreeViewSubmenuSelect: TMenuItem;
      PanelEventsButtons: TPanel;
      ButtonCopyEventStub: TSpeedButton;
      ButtonOpenPascalCodeGen: TSpeedButton;
      FComponentPresets: TStringList;
      FComponentNotes: TStringList;
      FSandboxManager: TDesignSandboxManager;
      FSandboxesLoadedFile: String;
      MenuTreeViewItemSandboxesDiff: TMenuItem;
      MenuTreeViewItemTerrainBrushMode: TMenuItem;
      ButtonTerrainBrushMode: TSpeedButton;
      PanelTerrainBrush: TPanel;
      ButtonTerrainTools: array [TTerrainEditorBrushTool] of TSpeedButton;
      SpinTerrainRadius: TFloatSpinEdit;
      SpinTerrainStrength: TFloatSpinEdit;
      ButtonTerrainAutoSplat: TSpeedButton;
      ButtonTerrainSaveMaps: TSpeedButton;
      LabelTerrainBrushStatus: TLabel;
      FTerrainBrushActive: Boolean;
      FTerrainBrushTool: TTerrainEditorBrushTool;
      FTerrainBrushRadius: Single;
      FTerrainBrushStrength: Single;
      FTerrainBrushHasHover: Boolean;
      FTerrainBrushHoverWorld: TVector3;
      FTerrainBrushMouseDown: Boolean;
      FTerrainBrushLastStampWorld: TVector3;
      FTerrainFlattenTargetY: Single;
      MenuTreeViewItemScatterBrushMode: TMenuItem;
      MenuTreeViewItemPinScatterInstance: TMenuItem;
      ButtonScatterBrushMode: TSpeedButton;
      PanelScatterBrush: TPanel;
      ButtonScatterUseSelected: TSpeedButton;
      ButtonScatterPaint: TSpeedButton;
      ButtonScatterErase: TSpeedButton;
      SpinScatterRadius: TFloatSpinEdit;
      SpinScatterMinSpacing: TFloatSpinEdit;
      SpinScatterCount: TSpinEdit;
      SpinScatterMaxSlope: TFloatSpinEdit;
      CheckScatterAlignNormal: TCheckBox;
      ButtonScatterPinSelected: TSpeedButton;
      ButtonScatterRescatter: TSpeedButton;
      LabelScatterBrushStatus: TLabel;
      FScatterBrushActive: Boolean;
      FScatterBrushTool: TPCGScatterEditorBrushTool;
      FScatterSettings: TPCGScatterBrushSettings;
      FScatterPrototype: TCastleTransform;
      FScatterTargetGroup: TCastleTransform;
      FScatterBrushHasHover: Boolean;
      FScatterBrushHoverWorld: TVector3;
      FScatterBrushHoverNormal: TVector3;
      FScatterBrushMouseDown: Boolean;
      FScatterBrushLastStampWorld: TVector3;
      FScatterStrokeMutated: Boolean;
      MenuTreeViewItemNprShaderStudio: TMenuItem;
      MenuTreeViewItemLightBudgetOverlay: TMenuItem;
      ButtonNprShaderStudio: TSpeedButton;
      FShowLightBudgetOverlay: Boolean;
      MenuTreeViewItemReviewPins: TMenuItem;
      MenuTreeViewItemDrop3DReviewPin: TMenuItem;
      ButtonReviewPins: TSpeedButton;
      FShowAnnotationPinsOverlay: Boolean;
      { Phase 286: Inline TCastleBehavior Inspector Cards & World Partition Minimap }
      PanelAttachedBehaviors: TPanel;
      PanelAttachedBehaviorsHeader: TPanel;
      PanelAttachedBehaviorCards: TPanel;
      ButtonToggleBehaviorCards: TSpeedButton;
      ButtonBackToParentTransform: TSpeedButton;
      ButtonQuickAddBehavior: TSpeedButton;
      PopupQuickAddBehavior: TPopupMenu;
      FAttachedBehaviorCardsExpanded: Boolean;
      FAttachedBehaviorTargetTransform: TCastleTransform;
      FQuickBehaviorClasses: TRegisteredBehaviorEntryArray;
      FAttachedBehaviorCardObjects: array of TCastleBehavior;
      ButtonWorldMinimap: TSpeedButton;
      FShowStreamingZonesOverlay: Boolean;
      ButtonStudioHub: TSpeedButton;
      ButtonPieLiveGraphDebugger: TSpeedButton;
      ButtonToggleStudioShelf: TSpeedButton;
      FStudioShelfExpanded: Boolean;
      PanelUeLevelToolbar: TPanel;
      PanelUeStatusBar: TPanel;
      EditUeCmdConsole: TEdit;
      PopupUeModes: TPopupMenu;
      PopupUeQuickAdd: TPopupMenu;
      PopupUeBlueprints: TPopupMenu;
      PopupUeCinematics: TPopupMenu;
      PopupUeMaterialsFx: TPopupMenu;
      BtnUeModeSelect: TUeSlateButton;
      BtnUePlayPie: TUeSlateButton;
      FOnSaveDesignRequest: TNotifyEvent;
      FOnFocusContentDrawerRequest: TNotifyEvent;
      FOnFocusOutputLogRequest: TNotifyEvent;
      FOpenNonModalStudios: TComponentList;
      FShowResponsiveSafeAreaGuides: Boolean;
      FActiveResponsiveProfile: TResponsiveDeviceProfileKind;
      FCopiedComponentPropsJson: String;
      FCopiedComponentPropsSourceName: String;
      FCopiedComponentPropsClassName: String;
      ButtonSelBack: TSpeedButton;
      ButtonSelForward: TSpeedButton;
      ButtonCameraSettings: TSpeedButton;
      FPilotTransform: TCastleTransform;
      FPilotModified: Boolean;
      FAltDragDuplicated: Boolean;
      FMeasureActive: Boolean;
      FMeasureStartWorld: TVector3;
      FMeasureEndWorld: TVector3;
      FMeasureDistance: Single;
      FMeasureDelta: TVector3;
      FQuickAddReplaceMode: Boolean;
      FCameraBookmarks: array [0..9] of record
        Valid: Boolean;
        Pos, Dir, Up: TVector3;
      end;
      FCopiedTransformValid: Boolean;
      FCopiedTranslation: TVector3;
      FCopiedRotation: TVector4;
      FCopiedScale: TVector3;
      FCopiedHasWorld: Boolean;
      FCopiedWorldPos: TVector3;
      FCopiedWorldDir: TVector3;
      FCopiedWorldUp: TVector3;
      FCopiedUIValid: Boolean;
      FCopiedUITranslation: TVector2;
      FCopiedUIWidth: Single;
      FCopiedUIHeight: Single;
      FCopiedUIFullSize: Boolean;
      FCopiedUIHorzAnchorSelf: THorizontalPosition;
      FCopiedUIHorzAnchorParent: THorizontalPosition;
      FCopiedUIVertAnchorSelf: TVerticalPosition;
      FCopiedUIVertAnchorParent: TVerticalPosition;
      FCopiedUIBorderAllSides: Single;
      FShowStatisticsToolbar: Boolean;
      ButtonSnapPreset: TSpeedButton;
      ButtonViewMode: TSpeedButton;
      ButtonShowStats: TSpeedButton;
      ButtonSceneStats: TSpeedButton;
      ButtonShowColliders: TSpeedButton;
      ButtonQuickAdd: TSpeedButton;
      ButtonSimulationStep: TSpeedButton;
      ButtonKeepSimulation: TSpeedButton;
      ButtonUniversalMode: TSpeedButton;
      ButtonGizmoSize: TSpeedButton;
      FQuickAddEdit: TEdit;
      FQuickAddList: TListBox;

    procedure ButtonUniversalModeClick(Sender: TObject);
    procedure ButtonGizmoSizeClick(Sender: TObject);
    procedure UpdateGizmoSizeButtonCaption;
    procedure AdjustGizmoSizeScale(const Factor: Single);
    procedure CycleGizmoMode;
    procedure ButtonCoordSpaceClick(Sender: TObject);
    procedure ButtonPivotModeClick(Sender: TObject);
    procedure SpinEditSnap3DChange(Sender: TObject);
    procedure ButtonSnapToFloorClick(Sender: TObject);
    procedure ButtonSnapToFloorNormalClick(Sender: TObject);
    procedure ButtonSnapToGridClick(Sender: TObject);
    procedure ButtonMoveTransformToViewClick(Sender: TObject);
    procedure ButtonCopyTransformClick(Sender: TObject);
    procedure ButtonPasteTransformClick(Sender: TObject);
    procedure ButtonAlignAxisClick(Sender: TObject);
    procedure ButtonDistributeAxisClick(Sender: TObject);
    procedure ButtonStackAxisClick(Sender: TObject);
    procedure ButtonMirrorAxisClick(Sender: TObject);
    procedure ButtonRotate90YClick(Sender: TObject);
    procedure ButtonRandomizeTransformClick(Sender: TObject);
    procedure ButtonSwapPositionsClick(Sender: TObject);
    procedure ButtonMatchSizeClick(Sender: TObject);
    procedure ButtonMatchRotationClick(Sender: TObject);
    procedure ButtonArrangeCircleClick(Sender: TObject);
    procedure ButtonArrangeGridClick(Sender: TObject);
    procedure ButtonExpandPositionsClick(Sender: TObject);
    procedure ButtonContractPositionsClick(Sender: TObject);
    procedure ButtonResetTransformClick(Sender: TObject);
    procedure ButtonArrangeLineClick(Sender: TObject);
    procedure ButtonSeparateOverlapsClick(Sender: TObject);
    procedure ButtonProgressiveXformClick(Sender: TObject);
    procedure ButtonArrangePathClick(Sender: TObject);
    procedure ButtonArrangeHelixClick(Sender: TObject);
    procedure ButtonCenterPivotOnChildrenClick(Sender: TObject);
    procedure ButtonArrangeArchClick(Sender: TObject);
    procedure ButtonArrangeSphereClick(Sender: TObject);
    procedure ButtonScaleGroupUpClick(Sender: TObject);
    procedure ButtonScaleGroupDownClick(Sender: TObject);
    procedure ButtonArrangeWaveClick(Sender: TObject);
    procedure ButtonArrangeEllipseClick(Sender: TObject);
    procedure ButtonReversePositionsClick(Sender: TObject);
    procedure ButtonArrangeDiskClick(Sender: TObject);
    procedure ButtonArrangeStairsClick(Sender: TObject);
    procedure ButtonRadialExpandClick(Sender: TObject);
    procedure ButtonRadialContractClick(Sender: TObject);
    procedure ButtonArrangeTorusClick(Sender: TObject);
    procedure ButtonArrangeZigzagClick(Sender: TObject);
    procedure ButtonNormalizeSizeClick(Sender: TObject);
    procedure ButtonArrangeLissajousClick(Sender: TObject);
    procedure ButtonArrangeCatenaryClick(Sender: TObject);
    procedure ButtonProjectOntoLineClick(Sender: TObject);
    procedure ButtonArrangePolygonClick(Sender: TObject);
    procedure ButtonArrangeSpiralVortexClick(Sender: TObject);
    procedure ButtonProjectOntoPlaneClick(Sender: TObject);
    procedure ButtonArrangeTorusKnotClick(Sender: TObject);
    procedure ButtonArrangeConcentricRingsClick(Sender: TObject);
    procedure ButtonProjectOntoSphereClick(Sender: TObject);
    procedure ButtonArrangeCylinderClick(Sender: TObject);
    procedure ButtonArrangePyramidClick(Sender: TObject);
    procedure ButtonClampToPrimaryBoundsClick(Sender: TObject);
    procedure ButtonArrangeConeClick(Sender: TObject);
    procedure ButtonArrangeHexGridClick(Sender: TObject);
    procedure ButtonPushOutsidePrimaryBoundsClick(Sender: TObject);
    procedure ButtonArrangeCubeFrameClick(Sender: TObject);
    procedure ButtonArrangeBowlClick(Sender: TObject);
    procedure ButtonSnapToPrimarySurfaceClick(Sender: TObject);
    procedure ButtonShearSelectionClick(Sender: TObject);
    procedure ButtonTwistTaperClick(Sender: TObject);
    procedure ButtonBendSelectionClick(Sender: TObject);
    procedure ButtonSpherifySelectionClick(Sender: TObject);
    procedure ButtonRippleSelectionClick(Sender: TObject);
    procedure ButtonSquashStretchClick(Sender: TObject);
    procedure ButtonSwirlSelectionClick(Sender: TObject);
    procedure ButtonRadialFalloffClick(Sender: TObject);
    procedure ButtonCylindrifySelectionClick(Sender: TObject);
    procedure ButtonBarrelPincushionClick(Sender: TObject);
    procedure ButtonWaveDeformClick(Sender: TObject);
    procedure ButtonSaddleDomeDeformClick(Sender: TObject);
    procedure ButtonOctahedralDeformClick(Sender: TObject);
    procedure ButtonParametricPresetClick(Sender: TObject);
    procedure ButtonAimAtTargetClick(Sender: TObject);
    procedure ButtonPilotTransformClick(Sender: TObject);
    procedure ButtonUIAlignClick(Sender: TObject);
    procedure ButtonUIDistributeClick(Sender: TObject);
    procedure ButtonUIMatchSizeClick(Sender: TObject);
    procedure ButtonUISwapPosClick(Sender: TObject);
    procedure ButtonUIGridArrangeClick(Sender: TObject);
    procedure ButtonUIStackClick(Sender: TObject);
    procedure ButtonUICenterInParentClick(Sender: TObject);
    procedure ButtonUIFitParentClick(Sender: TObject);
    procedure ButtonUIStretchRowClick(Sender: TObject);
    procedure ButtonUIStretchColClick(Sender: TObject);
    procedure ButtonUIInsetParentClick(Sender: TObject);
    procedure ButtonUISquareSizeClick(Sender: TObject);
    procedure ButtonUIGoldenRatioClick(Sender: TObject);
    procedure ButtonUIAspect16x9Click(Sender: TObject);
    procedure ButtonUIReverseOrderClick(Sender: TObject);
    procedure ButtonUICircleArrangeClick(Sender: TObject);
    procedure ButtonUIFitAspectClick(Sender: TObject);
    procedure ButtonUISnapParentEdgeClick(Sender: TObject);
    procedure ButtonUICascadeClick(Sender: TObject);
    procedure ButtonUITileMosaicClick(Sender: TObject);
    procedure ButtonUIBorderRingClick(Sender: TObject);
    procedure ButtonUIPyramidClick(Sender: TObject);
    procedure ButtonUIDiamondClick(Sender: TObject);
    procedure ButtonUICrossClick(Sender: TObject);
    procedure ButtonUIZigzagClick(Sender: TObject);
    procedure ButtonUISpiralClick(Sender: TObject);
    procedure ButtonUIHexGridClick(Sender: TObject);
    procedure ButtonUIWaveArchClick(Sender: TObject);
    procedure ButtonUIArcFanClick(Sender: TObject);
    procedure ButtonUIConcentricRingsClick(Sender: TObject);
    procedure ButtonUIDiagonalRampClick(Sender: TObject);
    procedure ButtonUICornerBracketsClick(Sender: TObject);
    procedure ButtonUIFibonacciSplitClick(Sender: TObject);
    procedure ButtonUIHudBarsClick(Sender: TObject);
    procedure ButtonUISplitScreenClick(Sender: TObject);
    procedure ButtonUISidebarsClick(Sender: TObject);
    procedure ButtonUIPipOverlayClick(Sender: TObject);
    procedure ButtonUIBentoGridClick(Sender: TObject);
    procedure ButtonArrayDuplicateClick(Sender: TObject);
    procedure ButtonRadialDuplicateClick(Sender: TObject);
    procedure ButtonGridDuplicateClick(Sender: TObject);
    procedure ButtonScatterDuplicateClick(Sender: TObject);
    procedure ButtonProjectAlongViewClick(Sender: TObject);
    procedure ButtonAxisViewClick(Sender: TObject);
    procedure EditPropertyFilterChange(Sender: TObject);
    procedure ButtonResetPropertyClick(Sender: TObject);
    procedure ButtonPropertyMatrixClick(Sender: TObject);
    procedure ButtonSnapPresetClick(Sender: TObject);
    procedure ButtonSceneStatsClick(Sender: TObject);
    procedure ButtonSelBackClick(Sender: TObject);
    procedure ButtonSelForwardClick(Sender: TObject);
    procedure ButtonCameraSettingsClick(Sender: TObject);
    procedure ControlsTreeDblClick(Sender: TObject);
    procedure ControlsTreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure MenuTreeViewItemToggleVisibilityClick(Sender: TObject);
    procedure MenuTreeViewItemIsolateSelectedClick(Sender: TObject);
    procedure MenuTreeViewItemShowAllHiddenClick(Sender: TObject);
    procedure MenuTreeViewItemToggleLockClick(Sender: TObject);
    procedure MenuTreeViewItemUnlockAllClick(Sender: TObject);
    procedure MenuTreeViewItemToggleFavoriteClick(Sender: TObject);
    procedure MenuTreeViewItemSelectFavoritesClick(Sender: TObject);
    procedure MenuTreeViewItemPropertyMatrixClick(Sender: TObject);
    procedure MenuTreeViewItemSceneStatsClick(Sender: TObject);
    procedure MenuTreeViewItemBatchRenameClick(Sender: TObject);
    procedure MenuTreeViewItemPasteHereClick(Sender: TObject);
    procedure MenuTreeViewItemColorTagClick(Sender: TObject);
    procedure MenuTreeViewItemSelectColorTagClick(Sender: TObject);
    procedure MenuTreeViewItemExtractSubDesignClick(Sender: TObject);
    procedure MenuTreeViewItemUnpackDesignClick(Sender: TObject);
    procedure MenuTreeViewItemSortChildrenAZClick(Sender: TObject);
    procedure MenuTreeViewItemSortChildrenSpatialClick(Sender: TObject);
    procedure MenuTreeViewItemBatchReplaceUrlsClick(Sender: TObject);
    procedure MenuTreeViewItemAlignTransformToCameraClick(Sender: TObject);
    procedure ButtonAlignTransformToCamClick(Sender: TObject);
    procedure MenuTreeViewItemQuickColliderClick(Sender: TObject);
    procedure ButtonQuickColliderClick(Sender: TObject);
    procedure MenuTreeViewItemCopyPropsClick(Sender: TObject);
    procedure MenuTreeViewItemPastePropsClick(Sender: TObject);
    procedure MenuTreeViewItemMoveUpClick(Sender: TObject);
    procedure MenuTreeViewItemMoveDownClick(Sender: TObject);
    procedure MenuTreeViewItemSelectReferencesClick(Sender: TObject);
    procedure ButtonCaptureScreenshotClick(Sender: TObject);
    procedure MenuTreeViewItemFlattenSelectedClick(Sender: TObject);
    procedure MenuTreeViewItemFreezeScaleClick(Sender: TObject);
    procedure ButtonFreezeScaleClick(Sender: TObject);
    procedure MenuTreeViewItemLightingRigClick(Sender: TObject);
    procedure MenuTreeViewItemCompareComponentsClick(Sender: TObject);
    procedure MenuTreeViewItemEditNoteClick(Sender: TObject);
    procedure MenuTreeViewItemQuickUiLayoutClick(Sender: TObject);
    procedure MenuTreeViewItemEnvironmentPresetClick(Sender: TObject);
    procedure MenuTreeViewItemComplexityProfilerClick(Sender: TObject);
    procedure MenuTreeViewItemSyncNameWithUrlClick(Sender: TObject);
    procedure MenuTreeViewItemCameraNavSetupClick(Sender: TObject);
    procedure MenuTreeViewItemUiThemePaletteClick(Sender: TObject);
    procedure MenuTreeViewItemMaterialPresetClick(Sender: TObject);
    procedure MenuTreeViewItemGeneratePascalCodeClick(Sender: TObject);
    procedure MenuTreeViewItemAnimationControllerClick(Sender: TObject);
    procedure MenuTreeViewItemReplaceWithDesignFileClick(Sender: TObject);
    procedure MenuTreeViewItemBlockoutKitClick(Sender: TObject);
    procedure MenuTreeViewItemQuickSoundSetupClick(Sender: TObject);
    procedure MenuTreeViewItemQuickPhysicsJointClick(Sender: TObject);
    procedure MenuTreeViewItemRenderingOptimizerClick(Sender: TObject);
    procedure MenuTreeViewItemBookmarksManagerClick(Sender: TObject);
    procedure MenuTreeViewItemGameplayMarkersClick(Sender: TObject);
    procedure MenuTreeViewItemBillboardStickSetupClick(Sender: TObject);
    procedure MenuTreeViewItemSceneInstancingClick(Sender: TObject);
    procedure MenuTreeViewItemPhysicsConfiguratorClick(Sender: TObject);
    procedure MenuTreeViewItemUiResolutionTesterClick(Sender: TObject);
    procedure MenuTreeViewItemWorldTextCalloutClick(Sender: TObject);
    procedure MenuTreeViewItemQuickImageTransformClick(Sender: TObject);
    procedure MenuTreeViewItemHierarchySanitizerClick(Sender: TObject);
    procedure MenuTreeViewItemExportHierarchyReportClick(Sender: TObject);
    procedure MenuTreeViewItemQuickHudElementsClick(Sender: TObject);
    procedure MenuTreeViewItemQuickTerrainGeneratorClick(Sender: TObject);
    procedure MenuTreeViewItemLivingAiSetupClick(Sender: TObject);
    procedure MenuTreeViewItemGameScreenTemplateClick(Sender: TObject);
    procedure MenuTreeViewItemMultiViewportSetupClick(Sender: TObject);
    procedure MenuTreeViewItemComponentPresetsClick(Sender: TObject);
    procedure MenuTreeViewItemQuickTiledMapClick(Sender: TObject);
    procedure MenuTreeViewItemQuickFlashEffectClick(Sender: TObject);
    procedure MenuTreeViewItemQuickNotificationsClick(Sender: TObject);
    procedure MenuTreeViewItemClipPlaneSlicerClick(Sender: TObject);
    procedure MenuTreeViewItemLevelBoundaryWallsClick(Sender: TObject);
    procedure MenuTreeViewItemQuickMaskSetupClick(Sender: TObject);
    procedure MenuTreeViewItemQuickTypographyClick(Sender: TObject);
    procedure MenuTreeViewItemQuickComponentFactoryClick(Sender: TObject);
    procedure MenuTreeViewItemQuickShapeGeneratorClick(Sender: TObject);
    procedure MenuTreeViewItemQuickInteractiveFormClick(Sender: TObject);
    procedure MenuTreeViewItemQuickTouchNavClick(Sender: TObject);
    procedure MenuTreeViewItemQuickToggleGroupClick(Sender: TObject);
    procedure MenuTreeViewItemNineSliceSetupClick(Sender: TObject);
    procedure MenuTreeViewItemMultiLightTweakerClick(Sender: TObject);
    procedure MenuTreeViewItemQuickFontFamilyClick(Sender: TObject);
    procedure MenuTreeViewItemQuickBitmapFontClick(Sender: TObject);
    procedure MenuTreeViewItemQuickScrollViewClick(Sender: TObject);
    procedure MenuTreeViewItemQuickCrosshairClick(Sender: TObject);
    procedure MenuTreeViewItemQuickTerrainCombineClick(Sender: TObject);
    procedure MenuTreeViewItemQuickThirdPersonRigClick(Sender: TObject);
    procedure MenuTreeViewItemQuickVirtualKeyboardClick(Sender: TObject);
    procedure MenuTreeViewItemQuickColorCustomizerClick(Sender: TObject);
    procedure MenuTreeViewItemDesignReadinessAuditClick(Sender: TObject);
    procedure MenuTreeViewItemExportModelWizardClick(Sender: TObject);
    procedure ButtonCopyEventStubClick(Sender: TObject);
    procedure ButtonOpenPascalCodeGenClick(Sender: TObject);
    procedure MenuTreeViewItemGroupSelectedClick(Sender: TObject);
    procedure MenuTreeViewItemUngroupSelectedClick(Sender: TObject);
    procedure MenuTreeViewItemArrayDuplicateClick(Sender: TObject);
    procedure MenuTreeViewItemRadialDuplicateClick(Sender: TObject);
    procedure MenuTreeViewItemGridDuplicateClick(Sender: TObject);
    procedure MenuTreeViewItemScatterDuplicateClick(Sender: TObject);
    procedure MenuTreeViewItemReplaceSelectedClick(Sender: TObject);
    procedure MenuTreeViewItemInvertSelectionClick(Sender: TObject);
    procedure MenuTreeViewItemSelectChildrenClick(Sender: TObject);
    procedure MenuTreeViewItemSelectDescendantsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectSameClassClick(Sender: TObject);
    procedure MenuTreeViewItemSelectSameUrlClick(Sender: TObject);
    procedure MenuTreeViewItemSelectWithinRadiusClick(Sender: TObject);
    procedure MenuTreeViewItemSelectByPatternClick(Sender: TObject);
    procedure MenuTreeViewItemSelectOverlappingClick(Sender: TObject);
    procedure MenuTreeViewItemSelectBySizeClick(Sender: TObject);
    procedure MenuTreeViewItemSelectSameElevationClick(Sender: TObject);
    procedure MenuTreeViewItemSelectInCameraFrustumClick(Sender: TObject);
    procedure MenuTreeViewItemSelectByAxisRangeClick(Sender: TObject);
    procedure MenuTreeViewItemSelectEmptyTransformsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectNonUniformScaleClick(Sender: TObject);
    procedure MenuTreeViewItemSelectRotatedTransformsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectWithBehaviorsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectLightsAndCamerasClick(Sender: TObject);
    procedure MenuTreeViewItemSelectSoundSourcesClick(Sender: TObject);
    procedure MenuTreeViewItemSelectHiddenClick(Sender: TObject);
    procedure MenuTreeViewItemSelectOutliersClick(Sender: TObject);
    procedure MenuTreeViewItemSelectMissingUrlClick(Sender: TObject);
    procedure MenuTreeViewItemSelectDuplicatePosClick(Sender: TObject);
    procedure MenuTreeViewItemSelectLeavesClick(Sender: TObject);
    procedure MenuTreeViewItemSelectGroupsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectDesignInstancesClick(Sender: TObject);
    procedure MenuTreeViewItemSelectPrimitivesClick(Sender: TObject);
    procedure MenuTreeViewItemSelectSceneMeshesClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIControlsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIContainersClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIImagesAndLabelsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUISizingModeClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUICustomStyleClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIOutsideParentClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIOverlappingClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIDegenerateClick(Sender: TObject);
    procedure MenuTreeViewItemSelectDefaultNamedClick(Sender: TObject);
    procedure MenuTreeViewItemSelectShadowAuditClick(Sender: TObject);
    procedure MenuTreeViewItemSelectPhysicsAuditClick(Sender: TObject);
    procedure MenuTreeViewItemSelectNegativeScaleClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIFractionalClick(Sender: TObject);
    procedure MenuTreeViewItemSelectMultiViewportsClick(Sender: TObject);
    procedure MenuTreeViewItemSelectUIClippedClick(Sender: TObject);
    procedure MenuTreeViewItemCopyTransformClick(Sender: TObject);
    procedure MenuTreeViewItemPasteTransformClick(Sender: TObject);
    procedure MenuTreeViewItemExpandAllClick(Sender: TObject);
    procedure MenuTreeViewItemCollapseAllClick(Sender: TObject);
    procedure MenuTreeViewItemSandboxesDiffClick(Sender: TObject);
    procedure MenuTreeViewItemTerrainBrushModeClick(Sender: TObject);
    procedure ButtonTerrainBrushModeClick(Sender: TObject);
    procedure ButtonTerrainToolClick(Sender: TObject);
    procedure SpinTerrainRadiusChange(Sender: TObject);
    procedure SpinTerrainStrengthChange(Sender: TObject);
    procedure ButtonTerrainAutoSplatClick(Sender: TObject);
    procedure ButtonTerrainSaveMapsClick(Sender: TObject);
    procedure CreateTerrainBrushToolbar;
    procedure UpdateTerrainBrushToolbarUI;
    function ActiveBrushTerrain: TCastleTerrain;
    procedure ApplyTerrainBrushAtWorldPoint(const HitWorldPt: TVector3;
      const Modifiers: TModifierKeys);
    procedure FlushTerrainBrushStrokePersistence(const Terrain: TCastleTerrain);
    procedure MenuTreeViewItemScatterBrushModeClick(Sender: TObject);
    procedure MenuTreeViewItemPinScatterInstanceClick(Sender: TObject);
    procedure ButtonScatterBrushModeClick(Sender: TObject);
    procedure ButtonScatterUseSelectedClick(Sender: TObject);
    procedure ButtonScatterToolClick(Sender: TObject);
    procedure SpinScatterRadiusChange(Sender: TObject);
    procedure SpinScatterMinSpacingChange(Sender: TObject);
    procedure SpinScatterCountChange(Sender: TObject);
    procedure SpinScatterMaxSlopeChange(Sender: TObject);
    procedure CheckScatterAlignNormalChange(Sender: TObject);
    procedure ButtonScatterPinSelectedClick(Sender: TObject);
    procedure ButtonScatterRescatterClick(Sender: TObject);
    procedure CreateScatterBrushToolbar;
    procedure UpdateScatterBrushToolbarUI;
    function EnsureScatterTargetGroup: TCastleTransform;
    function RayCastScatterBrushSurface(const RayOrigin, RayDirection: TVector3;
      out HitWorldPt, HitWorldNormal: TVector3): Boolean;
    function ApplyScatterBrushAtWorldPoint(const HitWorldPt: TVector3;
      const Modifiers: TModifierKeys): Boolean;
    procedure MenuTreeViewItemNprShaderStudioClick(Sender: TObject);
    procedure MenuTreeViewItemLightBudgetOverlayClick(Sender: TObject);
    procedure ButtonNprShaderStudioClick(Sender: TObject);
    procedure NprStudioModifiedCallback(const UndoComment: String);
    procedure NprStudioSelectComponentCallback(const C: TComponent);
    procedure NprStudioToggleOverlayCallback(const AEnabled: Boolean);
    procedure MenuTreeViewItemReviewPinsClick(Sender: TObject);
    procedure MenuTreeViewItemDrop3DReviewPinClick(Sender: TObject);
    procedure ButtonReviewPinsClick(Sender: TObject);
    procedure ReviewPinsToggleOverlayCallback(const AVisible: Boolean);
    procedure RefreshAttachedBehaviorCards(const Selected: TComponentList; const SelectedCount: Integer);
    procedure RebuildQuickAddBehaviorPopup;
    procedure ButtonToggleBehaviorCardsClick(Sender: TObject);
    procedure ButtonBackToParentTransformClick(Sender: TObject);
    procedure ButtonQuickAddBehaviorClick(Sender: TObject);
    procedure MenuQuickAddBehaviorItemClick(Sender: TObject);
    procedure ButtonInspectBehaviorCardClick(Sender: TObject);
    procedure ButtonRemoveBehaviorCardClick(Sender: TObject);
    procedure ButtonWorldMinimapClick(Sender: TObject);
    procedure SequencerRefreshViewportCallback;
    procedure ButtonStudioHubClick(Sender: TObject);
    procedure ButtonPieLiveGraphDebuggerClick(Sender: TObject);
    procedure ButtonToggleStudioShelfClick(Sender: TObject);
    procedure BuildUnrealEditorBars;
    procedure SyncStudioShelfVisibility;
    procedure HandleUeSaveClick(Sender: TObject);
    procedure HandleUeStudioMenuItemClick(Sender: TObject);
    procedure HandleUeModeMenuItemClick(Sender: TObject);
    procedure HandleUePlayPieClick(Sender: TObject);
    procedure HandleUeContentDrawerClick(Sender: TObject);
    procedure HandleUeOutputLogClick(Sender: TObject);
    procedure HandleUeCmdKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function FindOpenNonModalStudio(const AStudioId: String): TForm;
    procedure BindNonModalCloseButtons(const ARoot: TWinControl);
    procedure NonModalStudioCloseBtnClick(Sender: TObject);
    procedure NonModalStudioFormClose(Sender: TObject; var CloseAction: TCloseAction);
    function PrimarySelectedComponent: TComponent;
    function CameraAheadSpawnPos(const ForwardDist, FixedY: Single): TVector3;
    procedure RunModalStudioForm(const Dlg: TForm);
    procedure OpenNprShaderStudio;
    function CanCreateNonModalStudio(const AStudioId: String): Boolean;
    procedure PresentStudioForm(const AStudioId: String; var Dlg: TForm);
    procedure CloseAllOpenNonModalStudios;
    procedure ResponsiveToggleGuidesCallback(const AEnabled: Boolean; const AProfile: TResponsiveDeviceProfileKind);
    function LiveDesignSerializedJson: String;
    procedure SaveSandboxesCallback(Sender: TObject);
    function NodeMatchesHierarchyFilter(const C: TComponent): Boolean;
    function IsComponentDescendantOfSelection(const C: TComponent; const List: TComponentList): Boolean;
    procedure ButtonViewModeClick(Sender: TObject);
    procedure ButtonShowStatsClick(Sender: TObject);
    procedure ButtonShowCollidersClick(Sender: TObject);
    procedure ButtonQuickAddClick(Sender: TObject);
    procedure ButtonSimulationStepClick(Sender: TObject);
    procedure ButtonKeepSimulationClick(Sender: TObject);
    procedure QuickAddEditChange(Sender: TObject);
    procedure QuickAddEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure QuickAddListDblClick(Sender: TObject);
    procedure PopulateQuickAddList(const FilterText: String);

    { Create and add to the designed parent a new component,
      whose type best matches currently selected file in SourceShellList.
      May return @nil (and do nothing) if the SourceShellList does not
      have a suitable file selected for the given parent. }
    function ShellListAddComponent(
      const SourceShellList: TCastleShellListView;
      const ParentComponent: TComponent): TComponent;
    { Returns exactly the class that will be returned by
      ShellListAddComponent for the same arguments.
      May return @nil exactly if ShellListAddComponent also returns @nil. }
    function ShellListComponentClass(
      const SourceShellList: TCastleShellListView;
      const ParentComponent: TComponent): TComponentClass;

    (*
    // The TransformDesigning mechanism works, but it unused for now.

    procedure SetTransformDesigning(const Value: TCastleTransform);
    procedure TransformDesigningFreeNotification(const Value: TFreeNotificationObserver);
    { For this transform we display design-time helpers (e.g. to edit joints' anchors),
      using TCastleBehavior.DesigningBegin and TCastleBehavior.DesigningEnd. }
    property TransformDesigning: TCastleTransform
      read FTransformDesigning write SetTransformDesigning;
    *)

    function CameraToSynchronize(const V: TCastleViewport): TCastleCamera;
    procedure CameraSynchronize(const Source, Target: TCastleCamera; const MakeUndo: Boolean);
    procedure CastleControlGLContextOpen(Sender: TObject);
    //procedure CastleControlResize(Sender: TObject);
    procedure CastleControlUpdate(const Sender: TCastleUserInterface;
      const SecondsPassed: Single; var HandleInput: Boolean);
    procedure CastleControlDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure CastleControlDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure CollectionPropertyEditorFormUnassign;
    function ComponentCaption(const C: TComponent): String;
    function TreeNodeCaption(const C: TComponent): String;

    { Is is allowed to drag-and-drop from ControlsTree to ControlsTree.
      Src, Dst, SrcComponent can be @nil.
      (But SrcComponents cannot!) }
    function ControlsTreeAllowDrag(const Src, Dst: TTreeNode): Boolean;
    function ControlsTreeAllowDrag(const SrcComponent: TComponent; const Dst: TTreeNode): Boolean;
    function ControlsTreeAllowDrag(const SrcComponents: TComponentList; const Dst: TTreeNode): Boolean;

    procedure FrameAnchorsChange(Sender: TObject);
    procedure AdjustUserInterfaceAnchorsToKeepRect(const UI: TCastleUserInterface;
      const RenderRectBeforeChange: TFloatRectangle);
    // Save and restore selection.
    // Careful: you can use it only if the operation between will *never* free any of them.
    //procedure SelectionRestoreAndFree(var Selection: Classes.TList);
    //function SelectionSave: Classes.TList;

    { Get selected component from tree node.
      Should be used directly only by GetSelected and GetSelectedComponent,
      and everything else should look at GetSelected and GetSelectedComponent
      to know selection.

      @param(AutoSelectParents See GetSelected docs for explanation.) }
    function SelectedFromNode(Node: TTreeNode;
      const AutoSelectParents: Boolean = true): TComponent;

    { Calculate all selected components as a list, non-nil <=> non-empty.

      @param(AutoSelectParents If @true (default) then selecting a special
        grouping tree nodes like "Behaviors" and "Non-Visual Components"
        also implicitly selects their parent.

        This is generally useful for reading operations, but undesired for
        writing operations, see
        https://github.com/castle-engine/castle-engine/issues/522
        https://github.com/castle-engine/castle-engine/issues/521
        https://github.com/castle-engine/castle-engine/issues/520
      ).
    }
    procedure GetSelected(out Selected: TComponentList;
      out SelectedCount: Integer; const AutoSelectParents: Boolean = true);

    { Select given components in the hierarchy.
      Consistently with GetSelected, that may return @nil,
      this accepts @nil as input. }
    procedure SetSelected(const Selected: TComponentList);

    function GetSelectedUserInterface: TCastleUserInterface;
    procedure SetSelectedUserInterface(const Value: TCastleUserInterface);
    { If there is exactly one item selected, and it is TCastleUserInterface,
      return it. Otherwise return nil. }
    property SelectedUserInterface: TCastleUserInterface
      read GetSelectedUserInterface write SetSelectedUserInterface;

    function GetSelectedComponent(
      const AutoSelectParents: Boolean = true): TComponent;
    function GetSelectedComponentAutoSelectParents: TComponent;
    procedure SetSelectedComponent(const Value: TComponent);
    { If there is exactly one item selected, return it. Otherwise return nil. }
    property SelectedComponent: TComponent
      read GetSelectedComponentAutoSelectParents write SetSelectedComponent;

    { If the selected items all have the same TCastleViewport parent,
      return it. Otherwise return nil. }
    function SelectedViewport: TCastleViewport;
    function ShellListTargetParent(const SourceShellList: TCastleShellListView;
      const HoveredNode: TTreeNode): TComponent;

    { Look at current selection and hover and possibly change CurrentViewport,
      calling also OnCurrentViewportChanged. }
    procedure UpdateCurrentViewport;
    procedure SetCurrentViewport(const Value: TCastleViewport);

    { If there is exactly one item selected, and it is TCastleTransform,
      return it. Otherwise return nil. }
    function GetSelectedTransform: TCastleTransform;
    procedure SetSelectedTransform(const Value: TCastleTransform);
    property SelectedTransform: TCastleTransform
      read GetSelectedTransform write SetSelectedTransform;

    procedure InspectorBasicFilter(Sender: TObject; AEditor: TPropertyEditor;
      var aShow: Boolean);
    procedure InspectorLayoutFilter(Sender: TObject; AEditor: TPropertyEditor;
      var aShow: Boolean);
    procedure InspectorAllFilter(Sender: TObject; AEditor: TPropertyEditor;
      var aShow: Boolean);
    procedure MarkModified;
    function UndoMessageModified(const Sel: TPersistent;
      const ModifiedProperty, ModifiedValue: String; const SelectedCount: Integer): String;
    { PropertyGridModified and PropertyEditorModified are called when
      something changes in the design.
      PropertyGridModified and PropertyEditorModified are both called when
      something changes within Object Inspector basic features
      (such as editing string, boolean, enum or numeric values)
      In this case PropertyEditorModified usually comes first.
      In case something changed outside of Object inspector (e.g. drag-and-drops,
      rename components in treeview, add components, etc.)
      only PropertyGridModified is called
      In case a custom dialog is used to change a value
      (e.g. a Color picker, TStrings editor, Open File dialogue, etc.)
      then only PropertyEditorModified is called. }
    procedure PropertyGridModified(Sender: TObject);
    procedure UpdateSelectedControlModified;
    procedure PropertyEditorModified(Sender: TObject);
    procedure PropertyGridCollectionItemClick(Sender: TObject);
    procedure PropertyGridCollectionItemClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure PropertyGridCollectionItemAdd(Sender: TObject);
    procedure PropertyGridCollectionItemDelete(Sender: TObject);
    procedure PropertyGridCollectionItemMoveUp(Sender: TObject);
    procedure PropertyGridCollectionItemMoveDown(Sender: TObject);

    { Is Child selectable and visible in hierarchy. }
    class function Selectable(const Child: TComponent): Boolean; static;
    { Is Child deletable by user (this implies it is also selectable). }
    function Deletable(const Child: TComponent): Boolean;

    { Internal helper for UpdateDesign or ValidateHierarchy,
      should only be used by these 2 methods. }
    procedure ValidateOrUpdateHierarchy(const Validate: Boolean);

    { Make sure the hierarchy tree (ControlsTree) reflects current DesignRoot state.
      Add/remove tree nodes from ControlsTree as necessary.

      Also set TreeNodeMap (unconditionally, i.e. it is always cleared and filled
      from scratch by this method).

      This guarantees that editor UI shows the correct state of everything. }
    procedure UpdateDesign;

    { Returns a warning and false value when hierarchy tree (ControlsTree) differs from
      castle design hierarchy (DesignRoot). }
    function ValidateHierarchy: Boolean;

    procedure UpdateSelectedControl;
    { Update whether TabInfo is visible and if yes -- what it contains. }
    procedure UpdateSelectedInfo;
    { Update anchors shown, based on UI state.
      Updates which buttons are pressed inside 2 TAnchorFrame instances.
      If AllowToHideParentAnchorsFrame, updates also checkbox
      "parent and self equal" and may hide the parent anchor frame if yes. }
    procedure UpdateAnchors(const UI: TCastleUserInterface;
      const AllowToHideParentAnchorsFrame: Boolean);
    { Filter property in object inspector.
      When FilterBySection = true, then Section matters and only properties in this section
      are displayed. }
    procedure InspectorFilter(const Sender: TObject; const AEditor: TPropertyEditor;
      var AShow: Boolean;
      const FilterBySection: Boolean; const Section: TPropertySection);
    procedure GizmoTransformModifyBegin(Sender: TObject);
    procedure GizmoTransformModified(Sender: TObject);
    procedure GizmoTransformModifyEnd(Sender: TObject);
    { Fix camera position, to look at Pos.XY in case of 2D games.
      Use this before doing V.InternalCamera.AnimateTo/SetWorldView with given Pos,Dir,Up.

      In case of 2D this means we should:

      - Fix Pos.Z, to keep camera Z matching current run-time camera.
        (this seems most natural and simplest camera behavior at design-time,
        so that design-time camera uses the same Z).

      - Fix Pos.XY, to account that Camera.Orthographic.Origin may <> (0.5,0.5).

      Done when operating in 2D (*not* detected by navigation type, but by projection type and axis,
        to keep this also working in Fly mode for 2D games).
    }
    procedure FixCamera2D(const V: TCastleViewport; var Pos: TVector3; const Dir, Up: TVector3);
    procedure ViewportViewBox(const V: TCastleViewport; Box: TBox3D);
    procedure CurrentViewportFreeNotification(const Sender: TFreeNotificationObserver);

    { Single selected item.
      Only non-nil when we have selected exactly one component.
      IOW, this is always @nil if we selected zero or more than one component.

      Use this when you need to know only the single selected item,
      because the given operation cannot handle multiple selected items.
      E.g. for rename operation.

      Note:
      Never use built-in LCL ControlsTree.Selected, which is not reliable to use
      on a TTreeView with multi-selection possible.
      The LCL ControlsTree.Selected problems details:

      - it is not synchronized with ControlsTree.SelectionCount,
        ControlsTree.Selections after doing "ControlsTree.Selected := nil".
        The ControlsTree.SelectionCount may be left > 0.

      - it is not synchronized with ControlsTree.SelectionCount,
        ControlsTree.Selections after selecting multiple components with Shift and Ctrl.
        E.g.
        - select one tree node.
          click on it again with Ctrl.
          Effect: ControlsTree.Selected <> nil,
          but ControlsTree.SelectionCount = 0.
        - select one tree node.
          select 3 more with Shift.
          unselect 3 more with Ctrl.
          Effect: ControlsTree.Selected = nil,
          but ControlsTree.SelectionCount > 0.

      - adding / removing nodes also don't seem to always synchronize them...

      Note: Also never set ControlsTree.Selected.
      Do ControlsTree.ClearSelection that makes multi-selection properly cleared.
    }
    function ControlsTreeOneSelected: TTreeNode;
    function GetInspectorForActiveTab: TOIPropertyGrid;
    function GetSavedSelection: TSavedSelection;
    procedure RestoreSavedSelection(const S: TSavedSelection);
    procedure MenuItemChangeClassClick(Sender: TObject);
    procedure SetShowColliders(const AValue: Boolean);
    { Show / hide colliders following FShowColliders setting.
      If T = nil, updates across all TCastleViewport.Items and transform roots in FDesignRoot.
      Otherwise updates only in T. }
    procedure UpdateColliders(T: TCastleTransform = nil);
    function UIScalingStatusToString(const Detailed: Boolean = false): String;
    procedure UpdateUIScalingButton;
    procedure ButtonUIScalingClick(Sender: TObject);
    procedure ShowConfigureUIScalingDialog;
    procedure ButtonUIImageNativeSizeClick(Sender: TObject);
    procedure SetSelectedUIImageNativeSize(const ScaleMultiplier: Single);

    { Get parent of non-visual component.

      Can be used on any TComponent. Parent can be TCastleComponent,
      but it can contain any TComponent, this is important ability to store
      in TCastleComponent.NonVisualComponents also non-CGE components.

      Since there's no TCastleComponent.NonVisualParent or such, so we find parent using
      ControlsTree knowledge.
      Returns nil if no parent. }
    function NonVisualComponentParent(const C: TComponent): TCastleComponent;

    { Currently selected transformation, chosen more aggressively than just
      SelectedTransform. Even selecting a behavior makes the parent current.
      This way e.g. TransformManipulate also shows
      the transformation of selected behavior. }
    function CurrentTransform: TCastleTransform;

    procedure SetMaximizePreview(const AValue: Boolean);
    procedure SetShowNonVisualComponents(const AValue: Boolean);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    OnUpdateFormCaption: TNotifyEvent;
    OnSelectionChanged: TNotifyEvent;
    { Called always when CurrentViewport value changed. }
    OnCurrentViewportChanged: TNotifyEvent;
    OnProposeOpenDesign: TProposeOpenDesignEvent;
    OnRunningToggle, OnApiReferenceOfCurrent: TNotifyEvent;
    OnIsRunning: TBooleanEvent;
    OnShowStatistics: TBooleanEvent;

    function RenameSelectedPossible: Boolean;
    function RenamePossible(const C: TComponent): Boolean;

    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;

    procedure SaveDesign(const Url: String);
    { Changes DesignRoot, DesignUrl and all the associated user-interface. }
    procedure OpenDesign(const NewDesignRoot, NewDesignOwner: TComponent;
      NewDesignUrl: String);
    procedure OpenDesign(const NewDesignUrl: String);
    procedure NewDesign(const ComponentClass: TComponentClass;
      const ComponentOnCreate: TNotifyEvent);

    function FormCaption: String;
    procedure BeforeProposeSaveDesign;
    procedure AddComponent(const ComponentClass: TComponentClass;
      const ComponentOnCreate: TNotifyEvent);
    { Create and add a new component to the design.

      @param(BaseNewComponentName Base of new name (without numeric suffix to
        make it unique. you can use StripNumericSuffix to calculate it),
        passed to @link(ProposeComponentName).

        Leave it empty to derive name from ComponentClass.ClassName.)

      @param(IndexInParent Index at which the new component should be inserted
        into parent. Leave -1 (default) to insert at the end ("front-most" for UI).)
    }
    function AddComponent(const ParentComponent: TComponent; const ComponentClass: TComponentClass;
      const ComponentOnCreate: TNotifyEvent;
      const BaseNewComponentName: String = '';
      const InsertIndex: Integer = -1): TComponent;
    procedure DeleteComponent(const AutoSelectParents: Boolean = false);
    function DeleteSelectedPossible: Boolean;
    { Free component C (which should be part of this designed, owned by DesignOwner)
      and all children.

      We have to delete things recursively, otherwise they would keep existing,
      taking resources and reserving names in DesignOwner,
      even though they would not be visible when disconnected from parent
      hierarchy.

      This does nothing if you try to free some internal component
      (like csTransient) or the design root (which can never be freed). }
    procedure FreeComponentRecursively(const C: TComponent);
    procedure CopyComponent;
    procedure PasteComponent;
    procedure CutComponent;
    procedure DuplicateComponent;
    procedure DuplicateLinkedComponent;

    function AddComponentFromUrl(const AddUrl: String;
      const ParentComponent: TComponent): TComponent;
    function ImportedTargetParent(const AddUrl: String): TComponent;
    function CanAddImported(const AddUrl: String): Boolean;
    function AddImported(const AddUrl: String): TComponent;

    { Set UIScaling values. }
    procedure UIScaling(const UIScaling: TUIScaling;
      const UIReferenceWidth, UIReferenceHeight: Single);

    property UndoSystem: TUndoSystem read FUndoSystem;
    property DesignUrl: String read FDesignUrl;
    { Root saved/loaded to component file }
    property DesignRoot: TComponent read FDesignRoot;
    property DesignModified: Boolean read FDesignModified;
    procedure RecordUndo(const UndoComment: String;
      const UndoCommentPriority: TUndoCommentPriority);

    { Call after any change to the design (that changes what will be saved
      to JSON) happened, except when this was done by user changing value
      through Object Inspector.

      This:
      - Refreshes Object Inspector display,
      - marks design as "modified",
      - records undo.

      @param(UndoComment Describes the change. You can pass empty String
        to let auto-generating a sensible comment.)

      @param(UndoCommentPriority How much are you sure that UndoComment
        is the best message to describe last change.
        This is used only when UndoComment <> '' and only when an "undo record"
        was already stored for the current state. The given UndoComment
        overrides the last if it has higher UndoCommentPriority.

        Usually you want to pass here ucHigh, since usually you have
        a really good knowledge about the change when calling this method.)

      @param(UndoOnRelease If @true, then do not store "undo record" now,
        instead schedule storing undo record when user releases the mouse.

        This should be @true only for actions that do something on each mouse
        move (like dragging transform or UI position/size).
        In that case, storing "undo record" at each tiny mouse move would be
        bad -- performance would drop during mouse move, and generating too many
        "undo records" means that undoing them is not really comfortable.

        For most operations, this is @false.)
    }
    procedure ModifiedOutsideObjectInspector(const UndoComment: String;
      const UndoCommentPriority: TUndoCommentPriority; const UndoOnRelease: Boolean = false);

    procedure SaveSelected;

    procedure CurrentComponentApiUrl(var Url: String);

    { Viewport to act on using various commands.

      Chosen "aggressively" by looking at selected viewport
      (based on selected ui or transform within viewport)
      or viewport over which mouse hovers. We want to enable user to set current viewport
      as easily as possible, to avoid the "selection of viewport" being an extra step
      user needs to remember to do.

      Note that this viewport may not be Selectable.
      It may be an internal viewport (in case of .castle-transform files)
      or a viewport inside TCastleDesign.Design (testcase when it's needed:
      examples/physics/physics_joints_3d/ ).

      @nil if none. }
    property CurrentViewport: TCastleViewport read FCurrentViewport;

    procedure ViewportViewAxis(const Dir, Up: TVector3);
    procedure ViewportViewAll;
    procedure ViewportViewSelected;
    procedure ViewportSetup2D;
    procedure ViewportToggleProjection;
    procedure ViewportAlignViewToCamera;
    procedure ViewportAlignCameraToView;
    procedure ViewportAlignTransformToView;
    procedure ViewportSnapToFloor(const AlignToNormal: Boolean = false);
    procedure ViewportProjectAlongView(const AlignToNormal: Boolean = false);
    procedure ViewportSnapToGrid;
    procedure ViewportSnapToCursor(const SnapToVertex: Boolean = false;
      const AlignToNormal: Boolean = false);
    procedure ToggleCoordSpace;
    procedure TogglePivotMode;
    procedure AlignSelectionToAxis(const Axis: T3DAxis);
    procedure DistributeSelectionAlongAxis(const Axis: T3DAxis);
    procedure DistributeSelectionGapsAlongAxis(const Axis: T3DAxis);
    procedure StackSelectionAlongAxis(const Axis: T3DAxis);
    procedure MirrorSelectionAlongAxis(const Axis: T3DAxis);
    procedure RotateSelection90Y;
    procedure RandomizeSelectionTransform;
    procedure SwapSelectedTransforms;
    procedure MatchSelectedTransformSize(const Axis: Integer = -1);
    procedure MatchSelectedTransformRotation(const IncludePosition: Boolean = false;
      const IncludeScale: Boolean = false);
    procedure ArrangeSelectionInCircle(const Radius: Single;
      const TotalAngleDeg: Single = 360.0; const OrientToCenter: Boolean = true);
    procedure ShowArrangeInCircleDialog;
    procedure ArrangeSelectionInGrid(const ColumnsX, RowsZ: Integer;
      const Spacing: TVector3; const CenterGrid: Boolean = true);
    procedure ShowArrangeInGridDialog;
    procedure ScaleSelectionPositionsFromPivot(const Factor: TVector3);
    procedure ResetSelectionTransformAttributes(
      const ResetTrans, ResetRot, ResetScale: Boolean);
    procedure ArrangeSelectionBetweenEndpoints(const OrientAlongLine: Boolean = false);
    procedure ShowArrangeAlongLineDialog;
    procedure SeparateOverlappingSelection(const MinPadding: Single = 0.0;
      const HorizontalOnly: Boolean = true);
    procedure ShowSeparateOverlappingDialog;
    procedure ApplyProgressiveTransformToSelection(
      const StartScale, EndScale: TVector3; const ApplyScaleGradient: Boolean;
      const Axis: T3DAxis = 1; const StepAngleDeg: Single = 0);
    procedure ShowProgressiveTransformDialog;
    procedure ArrangeSelectionAlongThreePointPath(const OrientAlongPath: Boolean = false);
    procedure ShowArrangeAlongPathDialog;
    procedure ArrangeSelectionInHelix(const StartRadius, EndRadius, HeightSpan: Single;
      const Turns: Single = 1.0; const OrientToCenter: Boolean = true);
    procedure ShowArrangeInHelixDialog;
    procedure CenterSelectionOriginOnChildren(const UseBottomCenter: Boolean = false);
    procedure ArrangeSelectionInArch(const ApexHeightOffset: Single = 5.0;
      const OrientAlongCurve: Boolean = false);
    procedure ShowArrangeInArchDialog;
    procedure ArrangeSelectionOnSphere(const Radius: Single;
      const MinElevationDeg: Single = 0.0; const MaxElevationDeg: Single = 90.0;
      const OrientOutward: Boolean = true);
    procedure ShowArrangeOnSphereDialog;
    procedure ScaleSelectionGroupAroundPivot(const Factor: TVector3);
    procedure ArrangeSelectionInWave(const Amplitude: Single = 2.0;
      const Cycles: Single = 1.0; const WaveAxis: T3DAxis = 1;
      const OrientAlongWave: Boolean = false);
    procedure ShowArrangeInWaveDialog;
    procedure ArrangeSelectionInEllipse(const RadiusX, RadiusZ: Single;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInEllipseDialog;
    procedure ReverseSelectionOrder(const ReverseRotations: Boolean = false;
      const ReverseScales: Boolean = false);
    procedure ArrangeSelectionInDisk(const OuterRadius: Single;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInDiskDialog;
    procedure ArrangeSelectionInStairs(const CurveExponent: Single = 1.0;
      const OrientHorizontallyAlongRun: Boolean = false);
    procedure ShowArrangeInStairsDialog;
    procedure ScaleSelectionRadialDistanceXZ(const RadialFactor: Single);
    procedure ArrangeSelectionOnTorus(const MajorRadius, MinorRadius: Single;
      const MinorTurns: Single = 1.0; const OrientMode: Integer = 1);
    procedure ShowArrangeOnTorusDialog;
    procedure ArrangeSelectionInZigzag(const LateralOffset: Single = 0.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInZigzagDialog;
    procedure NormalizeSelectionSizes(const PreserveAspectRatio: Boolean = true);
    procedure ArrangeSelectionInLissajous(const RadiusX, RadiusZ: Single;
      const FreqX: Single = 1.0; const FreqZ: Single = 2.0;
      const VerticalAmplitude: Single = 0.0; const OrientMode: Integer = 0);
    procedure ShowArrangeInLissajousDialog;
    procedure ArrangeSelectionInCatenary(const SagDepth: Single = 0.0;
      const OrientAlongCurve: Boolean = false);
    procedure ShowArrangeInCatenaryDialog;
    procedure ProjectSelectionOntoLine(const ClampToSegment: Boolean = false;
      const OrientAlongLine: Boolean = false);
    procedure ArrangeSelectionInPolygon(const Sides: Integer;
      const OuterRadius: Single = 0.0; const InnerRadius: Single = 0.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInPolygonDialog;
    procedure ArrangeSelectionInSpiralVortex(const StartRadius, EndRadius: Single;
      const Turns: Single = 2.0; const HeightSpan: Single = 0.0;
      const Logarithmic: Boolean = true; const OrientMode: Integer = 0);
    procedure ShowArrangeInSpiralVortexDialog;
    procedure ProjectSelectionOntoPlane(const UseThreePointsPlane: Boolean = false;
      const AlignUpToNormal: Boolean = false);
    procedure ArrangeSelectionInTorusKnot(const MajorRadius, TubeRadius: Single;
      const KnotP: Integer = 2; const KnotQ: Integer = 3;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInTorusKnotDialog;
    procedure ArrangeSelectionInConcentricRings(
      const FirstRingRadius, RingSpacing, RingRiseY: Single;
      const BaseRingCount: Integer = 6;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInConcentricRingsDialog;
    procedure ProjectSelectionOntoSphereOrCylinder(
      const CylinderMode: Boolean = false;
      const OrientOutward: Boolean = false);
    procedure ArrangeSelectionOnCylinder(
      const Radius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeOnCylinderDialog;
    procedure ArrangeSelectionInPyramid(
      const BaseSpacingXZ: Single = 0.0;
      const LayerRiseY: Single = 0.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInPyramidDialog;
    procedure ClampSelectionToPrimaryBounds(
      const UseObjectBounds: Boolean = true);
    procedure ArrangeSelectionOnCone(
      const BaseRadius: Single = 0.0;
      const TopRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeOnConeDialog;
    procedure ArrangeSelectionInHexGrid(
      const Columns: Integer = 0;
      const CellRadius: Single = 0.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInHexGridDialog;
    procedure PushSelectionOutsidePrimaryBounds(
      const UseObjectBounds: Boolean = true);
    procedure ArrangeSelectionOnCubeFrame(
      const HalfExtents: TVector3;
      const ShellMode: Boolean = false;
      const OrientMode: Integer = 0);
    procedure ShowArrangeOnCubeFrameDialog;
    procedure ArrangeSelectionInParaboloidBowl(
      const RimRadius: Single = 0.0;
      const DepthY: Single = 5.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInParaboloidBowlDialog;
    procedure SnapSelectionToPrimaryBoundsSurface(
      const FlushOutside: Boolean = true;
      const OrientOutward: Boolean = false);
    procedure ArrangeSelectionInRoseCurve(
      const OuterRadius: Single = 0.0;
      const PetalsK: Single = 2.0;
      const VerticalWaveY: Single = 0.0;
      const OrientMode: Integer = 0);
    procedure ShowArrangeInRoseCurveDialog;
    procedure ArrangeSelectionOnEllipsoid(
      const Radii: TVector3;
      const UpperHemisphereOnly: Boolean = false;
      const OrientMode: Integer = 0);
    procedure ShowArrangeOnEllipsoidDialog;
    procedure ShearSelection(
      const ShearAxis, ReferenceAxis: T3DAxis;
      const ShearFactor: Single;
      const TiltOrientation: Boolean = false);
    procedure ShowShearSelectionDialog;
    procedure TwistOrTaperSelection(
      const Axis: T3DAxis;
      const TotalTwistDeg: Single;
      const TopTaperFactor: Single = 1.0;
      const AffectObjects: Boolean = true);
    procedure ShowTwistTaperSelectionDialog;
    procedure ArrangeSelectionInSphericalSpiral(
      const Radius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInSphericalSpiralDialog;
    procedure ArrangeSelectionInSuperellipse(
      const RadiusX: Single = 0.0;
      const RadiusZ: Single = 0.0;
      const ExponentN: Single = 4.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInSuperellipseDialog;
    procedure BendSelection(
      const SpineAxis, BendDirAxis: T3DAxis;
      const TotalAngleDeg: Single;
      const RotateOrientations: Boolean = true);
    procedure ShowBendSelectionDialog;
    procedure ArrangeSelectionInVivianiCurve(
      const Radius: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInVivianiCurveDialog;
    procedure ArrangeSelectionInSpirograph(
      const FixedRadiusR: Single = 0.0;
      const RollingRadiusSmallR: Single = 0.0;
      const PenOffsetD: Single = 0.0;
      const Epitrochoid: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInSpirographDialog;
    procedure SpherifySelection(
      const TargetRadius: Single = 0.0;
      const StrengthFactor: Single = 0.5;
      const OrientRadially: Boolean = false);
    procedure ShowSpherifySelectionDialog;
    procedure ArrangeSelectionInMobiusStrip(
      const MajorRadius: Single = 0.0;
      const StripHalfWidth: Single = 0.0;
      const HalfTwists: Integer = 1;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInMobiusStripDialog;
    procedure ArrangeSelectionInCardioidOrHeart(
      const SizeScale: Single = 0.0;
      const HeartShape: Boolean = true;
      const VerticalWave: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCardioidOrHeartDialog;
    procedure RippleSelection(
      const Amplitude: Single = 2.0;
      const Wavelength: Single = 8.0;
      const PhaseDeg: Single = 0.0;
      const DecayRate: Single = 0.0;
      const TiltNormals: Boolean = false);
    procedure ShowRippleSelectionDialog;
    procedure ArrangeSelectionInLemniscate(
      const HalfWidthA: Single = 0.0;
      const VerticalBridgeLift: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInLemniscateDialog;
    procedure ArrangeSelectionInTorusHelix(
      const MajorRadius: Single = 0.0;
      const MinorRadius: Single = 0.0;
      const CoilWindings: Single = 6.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInTorusHelixDialog;
    procedure VolumeSquashStretchSelection(
      const Axis: T3DAxis = 1;
      const StretchFactor: Single = 0.65;
      const AnchorAtBase: Boolean = true;
      const ScaleObjects: Boolean = true);
    procedure ShowSquashStretchSelectionDialog;
    procedure ArrangeSelectionInButterflyCurve(
      const SizeScale: Single = 0.0;
      const WingFlapHeight: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInButterflyCurveDialog;
    procedure ArrangeSelectionInClelieCurve(
      const Radius: Single = 0.0;
      const PetalRatioM: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInClelieCurveDialog;
    procedure SwirlSelection(
      const Axis: T3DAxis = 1;
      const MaxCenterAngleDeg: Single = 180.0;
      const FalloffRadius: Single = 0.0;
      const RotateOrientations: Boolean = true);
    procedure ShowSwirlSelectionDialog;
    procedure ArrangeSelectionInKnotCurve(
      const Radius: Single = 0.0;
      const FigureEightKnot: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInKnotCurveDialog;
    procedure ArrangeSelectionInGeodesicDome(
      const Radius: Single = 0.0;
      const RingsCount: Integer = 0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInGeodesicDomeDialog;
    procedure RadialFalloffSelection(
      const Strength: Single = 3.0;
      const FalloffRadius: Single = 0.0;
      const ScaleWithDisplacement: Boolean = false);
    procedure ShowRadialFalloffSelectionDialog;
    procedure ArrangeSelectionInCycloid(
      const Radius: Single = 0.0;
      const Cusps: Integer = 4;
      const Epicycloid: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCycloidDialog;
    procedure ArrangeSelectionOnHyperboloid(
      const WaistRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const FlareFactor: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnHyperboloidDialog;
    procedure CylindrifySelection(
      const TargetRadius: Single = 0.0;
      const StrengthFactor: Single = 1.0;
      const CapsuleHemispheres: Boolean = false;
      const OrientRadially: Boolean = false);
    procedure ShowCylindrifySelectionDialog;
    procedure ArrangeSelectionInCassiniOval(
      const FocusHalfDistA: Single = 0.0;
      const ShapeRatioBOverA: Single = 1.11803399;
      const VerticalRimWave: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCassiniOvalDialog;
    procedure ArrangeSelectionOnCatenoid(
      const WaistRadius: Single = 0.0;
      const HeightSpan: Single = 8.0;
      const NeckCurvature: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnCatenoidDialog;
    procedure BarrelPincushionSelection(
      const Axis: Integer = 1;
      const BulgeFactor: Single = 0.5;
      const ScaleObjects: Boolean = false);
    procedure ShowBarrelPincushionSelectionDialog;
    procedure ArrangeSelectionInHippopede(
      const Radius: Single = 0.0;
      const PinchLambda: Single = 0.64;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInHippopedeDialog;
    procedure ArrangeSelectionOnHelicoid(
      const OuterRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnHelicoidDialog;
    procedure WaveDeformSelection(
      const WaveAxis: Integer = 0;
      const DisplaceAxis: Integer = 1;
      const Amplitude: Single = 2.0;
      const Wavelength: Single = 10.0;
      const PhaseRad: Single = 0.0;
      const OrientNormals: Boolean = true);
    procedure ShowWaveDeformSelectionDialog;
    procedure ArrangeSelectionOnEnneperSurface(
      const ScaleRadius: Single = 0.0;
      const MaxR: Single = 1.15;
      const OrderK: Integer = 1;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnEnneperSurfaceDialog;
    procedure ArrangeSelectionInGearWheel(
      const PitchRadius: Single = 0.0;
      const ToothDepth: Single = 2.0;
      const TeethCount: Integer = 6;
      const SharpSawtooth: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInGearWheelDialog;
    procedure SaddleDomeDeformSelection(
      const DisplaceAxis: Integer = 1;
      const CurvatureU: Single = 3.0;
      const CurvatureV: Single = -3.0;
      const OrientNormals: Boolean = true);
    procedure ShowSaddleDomeDeformSelectionDialog;
    procedure ArrangeSelectionOnKleinBottle(
      const MajorRadius: Single = 0.0;
      const LobeRadius: Single = 2.5;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnKleinBottleDialog;
    procedure ArrangeSelectionInFermatSpiral(
      const OuterRadius: Single = 0.0;
      const Turns: Single = 2.0;
      const VerticalRise: Single = 0.0;
      const DualArmPinwheel: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInFermatSpiralDialog;
    procedure OctahedralDeformSelection(
      const Radius: Single = 0.0;
      const ExponentP: Single = 1.0;
      const Strength: Single = 1.0;
      const OrientNormals: Boolean = true);
    procedure ShowOctahedralDeformSelectionDialog;
    procedure ArrangeSelectionOnDiniSurface(
      const RadiusA: Single = 0.0;
      const PitchB: Single = 1.2;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnDiniSurfaceDialog;
    procedure ArrangeSelectionInCornuSpiral(
      const ScaleLength: Single = 0.0;
      const MaxParamT: Single = 1.6;
      const HeightSpan: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCornuSpiralDialog;
    procedure GyroidDeformSelection(
      const Wavelength: Single = 0.0;
      const Amplitude: Single = 1.0;
      const SchwarzPMode: Boolean = false;
      const OrientNormals: Boolean = true);
    procedure ShowGyroidDeformSelectionDialog;
    procedure ArrangeSelectionOnRomanSurface(
      const Radius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnRomanSurfaceDialog;
    procedure ArrangeSelectionInCochleoid(
      const ScaleRadius: Single = 0.0;
      const MaxAngleTurns: Single = 2.0;
      const HeightSpan: Single = 0.0;
      const SymmetricDualLobe: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCochleoidDialog;
    procedure ScherkDeformSelection(
      const Wavelength: Single = 0.0;
      const Amplitude: Single = 2.0;
      const SaddleTowerMode: Boolean = false;
      const OrientNormals: Boolean = true);
    procedure ShowScherkDeformSelectionDialog;
    procedure ArrangeSelectionOnBoysSurface(
      const Radius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnBoysSurfaceDialog;
    procedure ArrangeSelectionInBicornCurve(
      const ScaleRadius: Single = 0.0;
      const CrestHeight: Single = 0.0;
      const PiriformTeardrop: Boolean = false;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInBicornCurveDialog;
    procedure StereographicDeformSelection(
      const Radius: Single = 0.0;
      const Strength: Single = 1.0;
      const NorthPoleProjection: Boolean = false;
      const OrientNormals: Boolean = true);
    procedure ShowStereographicDeformSelectionDialog;
    procedure ArrangeSelectionOnCatalanSurface(
      const ScaleRadius: Single = 0.0;
      const TurnsU: Single = 1.0;
      const WidthV: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnCatalanSurfaceDialog;
    procedure ArrangeSelectionInCylindricalHarmonic(
      const BaseRadius: Single = 0.0;
      const RadialAmp: Single = 0.0;
      const VerticalAmp: Single = 2.0;
      const RadialFreqM: Integer = 3;
      const VerticalFreqN: Integer = 3;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInCylindricalHarmonicDialog;
    procedure ArrangeSelectionOnDupinCyclide(
      const MajorRadiusA: Single = 0.0;
      const MinorRadiusB: Single = 0.0;
      const TubeRadiusD: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnDupinCyclideDialog;
    procedure ArrangeSelectionOnBourSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnBourSurfaceDialog;
    procedure ArrangeSelectionInLimaconCurve(
      const LoopRadiusA: Single = 0.0;
      const OffsetB: Single = 0.0;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInLimaconCurveDialog;
    procedure ArrangeSelectionOnHennebergSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnHennebergSurfaceDialog;
    procedure ArrangeSelectionOnSphericalEpicycloid(
      const Radius: Single = 0.0;
      const CuspsK: Integer = 2;
      const ConeAngleDeg: Single = 45.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnSphericalEpicycloidDialog;
    procedure ArrangeSelectionInTalbotCurve(
      const MajorRadiusA: Single = 0.0;
      const EccentricityF: Single = 0.5;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInTalbotCurveDialog;
    procedure ArrangeSelectionOnKuenSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnKuenSurfaceDialog;
    procedure ArrangeSelectionOnRichmondSurface(
      const ScaleRadius: Single = 0.0;
      const OrderM: Integer = 2;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnRichmondSurfaceDialog;
    procedure ArrangeSelectionInDevilsCurve(
      const ScaleRadius: Single = 0.0;
      const LobeRatioK: Single = 0.8;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInDevilsCurveDialog;
    procedure ArrangeSelectionOnPluckerConoid(
      const ScaleRadius: Single = 0.0;
      const FoldsN: Integer = 2;
      const FoldHeight: Single = 3.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnPluckerConoidDialog;
    procedure ArrangeSelectionOnSuperellipsoid(
      const Radii: TVector3;
      const EastWestExp: Single = 0.5;
      const NorthSouthExp: Single = 0.5;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeOnSuperellipsoidDialog;
    procedure ArrangeSelectionInGeronoLemniscate(
      const LobeRadiusA: Single = 0.0;
      const LobeWidthB: Single = 0.0;
      const SaddleHeight: Single = 0.0;
      const OrientMode: Integer = 1);
    procedure ShowArrangeInGeronoLemniscateDialog;
    procedure AimSelectionAtPrimaryOrCursor;
    procedure TogglePilotTransform;
    procedure StopPilotTransform;
    procedure AlignSelectedUserInterfaces(const AlignMode: Integer);
    procedure DistributeSelectedUserInterfaces(const Vertical: Boolean);
    procedure MatchSelectedUserInterfaceSize(const MatchWidth, MatchHeight: Boolean);
    procedure SwapSelectedUserInterfacePositions;
    procedure ArrangeSelectedUserInterfacesInGrid(const GapPx: Single = 16.0);
    procedure StackSelectedUserInterfaces(const Vertical: Boolean; const GapPx: Single = 0.0);
    procedure CenterSelectedUserInterfacesInParent(const Horizontally, Vertically: Boolean);
    procedure FitSelectedUserInterfacesToParent(const FitWidth, FitHeight: Boolean);
    procedure StretchSelectedUserInterfacesAcrossParent(const Vertical: Boolean;
      const GapPx: Single = 8.0);
    procedure InsetSelectedUserInterfacesInParent(const MarginPx: Single = 16.0);
    procedure MakeSelectedUserInterfacesSquare(const SizeMode: Integer = 0);
    procedure ApplyGoldenRatioToSelectedUserInterfaces(
      const Landscape: Boolean = true; const KeepWidth: Boolean = false);
    procedure ApplyStandardAspectToSelectedUserInterfaces(
      const AspectMode: Integer = 0);
    procedure ReverseSelectedUserInterfacePositions(const SwapSizes: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInCircle(
      const RadiusScale: Single = 1.0;
      const HalfArc: Boolean = false);
    procedure FitSelectedUserInterfacesMaintainAspect(
      const CoverParent: Boolean = false);
    procedure SnapSelectedUserInterfacesToParentEdge(
      const SnapCorner: Boolean = false;
      const MarginPx: Single = 0.0);
    procedure ArrangeSelectedUserInterfacesInCascade(
      const StepX: Single = 24.0;
      const StepY: Single = -24.0);
    procedure TileSelectedUserInterfacesInParent(
      const GapPx: Single = 8.0);
    procedure ArrangeSelectedUserInterfacesOnParentBorder(
      const MarginPx: Single = 16.0);
    procedure ArrangeSelectedUserInterfacesInPyramid(
      const GapPx: Single = 8.0;
      const Inverted: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInDiamond(
      const RadiusScale: Single = 1.0;
      const EqualAspect: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInCross(
      const GapPx: Single = 8.0;
      const DiagonalX: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInZigzag(
      const AmplitudePx: Single = 32.0;
      const VerticalRibbon: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInSpiral(
      const Turns: Single = 1.5;
      const GoldenPhyllotaxis: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInHexGrid(
      const GapPx: Single = 8.0;
      const PointyTop: Boolean = true);
    procedure ArrangeSelectedUserInterfacesInWaveArch(
      const Amplitude: Single = 48.0;
      const ParabolicArchMode: Boolean = true);
    procedure ArrangeSelectedUserInterfacesInArcFan(
      const ArcAngleDeg: Single = 120.0);
    procedure ArrangeSelectedUserInterfacesInConcentricRings(
      const RingSpacingScale: Single = 1.0;
      const KeepCenterHub: Boolean = true);
    procedure ArrangeSelectedUserInterfacesInDiagonalRamp(
      const MarginPx: Single = 16.0;
      const RampMode: Integer = 0);
    procedure ArrangeSelectedUserInterfacesInCornerBrackets(
      const MarginPx: Single = 16.0;
      const StepGapPx: Single = 8.0);
    procedure ArrangeSelectedUserInterfacesInFibonacciSplit(
      const MarginPx: Single = 8.0;
      const GapPx: Single = 6.0;
      const ReverseSpiral: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInHudBars(
      const BarHeightPx: Single = 48.0;
      const MarginPx: Single = 12.0;
      const GapPx: Single = 8.0);
    procedure ArrangeSelectedUserInterfacesInSplitScreen(
      const MarginPx: Single = 8.0;
      const GapPx: Single = 8.0;
      const VerticalTwoPlayer: Boolean = false);
    procedure ArrangeSelectedUserInterfacesInSidebars(
      const SidebarWidthFraction: Single = 0.22;
      const MarginPx: Single = 8.0;
      const GapPx: Single = 8.0;
      const BothSidebars: Boolean = true);
    procedure ArrangeSelectedUserInterfacesInPipOverlay(
      const PipScaleFraction: Single = 0.26;
      const MarginPx: Single = 16.0;
      const GapPx: Single = 10.0);
    procedure ArrangeSelectedUserInterfacesInBentoGrid(
      const HeroFraction: Single = 0.55;
      const MarginPx: Single = 10.0;
      const GapPx: Single = 8.0;
      const HeroOnTop: Boolean = false);
    procedure ArrayDuplicateSelected(const Count: Integer;
      const StepOffset: TVector3; const StepYawDeg: Single);
    procedure ShowArrayDuplicateDialog;
    procedure RadialDuplicateSelected(const Count: Integer;
      const Radius, TotalAngleDeg: Single; const OrientToCenter: Boolean);
    procedure ShowRadialDuplicateDialog;
    procedure GridDuplicateSelected(const CountX, CountY, CountZ: Integer;
      const Spacing: TVector3);
    procedure ShowGridDuplicateDialog;
    procedure ScatterDuplicateSelected(const Count: Integer;
      const Radius, MaxYawDeg, ScaleMin, ScaleMax: Single;
      const SnapToGround, AlignToNormal: Boolean);
    procedure ShowScatterDuplicateDialog;
    procedure ReplaceSelectedComponents(const NewClass: TComponentClass;
      const ComponentOnCreate: TNotifyEvent = nil);
    procedure ShowReplaceComponentPalette;
    procedure InvertSelection;
    procedure SelectChildren(const Recursive: Boolean = false);
    function GetComponentAssetUrl(const C: TComponent): String;
    procedure SelectAllWithSameUrl;
    procedure SelectWithinRadius(const Radius: Single);
    procedure ShowSelectWithinRadiusDialog;
    procedure SaveSelectionSet(const Slot: Integer);
    procedure RecallSelectionSet(const Slot: Integer; const Additive: Boolean = false);
    procedure SelectByNamePattern(const Pattern: String);
    procedure ShowSelectByNamePatternDialog;
    procedure SelectOverlappingTransforms;
    procedure SelectBySizeRange(const MinDiagonal, MaxDiagonal: Single);
    procedure ShowSelectBySizeRangeDialog;
    procedure SelectAtSameElevation(const Tolerance: Single = 0.25);
    procedure ShowSelectAtSameElevationDialog;
    procedure SelectTransformsInCameraFrustum;
    procedure SelectByAxisRange(const Axis: T3DAxis; const MinCoord, MaxCoord: Single);
    procedure ShowSelectByAxisRangeDialog;
    procedure SelectEmptyTransforms;
    procedure SelectNonUniformlyScaledTransforms;
    procedure SelectRotatedTransforms(const OffVerticalOnly: Boolean = false);
    procedure SelectTransformsWithBehaviors(const PhysicsOnly: Boolean = false);
    procedure SelectLightsAndCameras(const FilterMode: Integer = 0);
    procedure SelectSoundAndTriggerTransforms(const TriggersOnly: Boolean = false);
    procedure SelectHiddenComponents(const TransformsOnly: Boolean = false);
    procedure SelectOutlierTransforms(const MinDistance: Single = 100.0);
    procedure SelectTransformsWithMissingUrl(const BrokenOnly: Boolean = false);
    procedure SelectDuplicatePositionTransforms(
      const SameClassOnly: Boolean = false;
      const Tolerance: Single = 0.01);
    procedure SelectLeafTransforms(const OnlySceneMeshes: Boolean = false);
    procedure SelectGroupTransforms(const OnlyPureGroups: Boolean = false);
    procedure SelectDesignInstances(const TransformsOnly: Boolean = false);
    procedure SelectPrimitiveShapes(const OnlyBoxesAndSpheres: Boolean = false);
    procedure SelectSceneMeshes(const OnlyWithAnimations: Boolean = false);
    procedure SelectUserInterfaceControls(const OnlyInteractiveControls: Boolean = false);
    procedure SelectUserInterfaceContainers(const WithinSelection: Boolean = false);
    procedure SelectUserInterfaceImagesAndLabels(const OnlyLabels: Boolean = false);
    procedure SelectUserInterfacesBySizingMode(const OnlyAutoOrFullSize: Boolean = false);
    procedure SelectUserInterfacesWithCustomStyle(const OnlyCustomFont: Boolean = false);
    procedure SelectUserInterfacesOutsideParent(const OnlyCompletelyOutside: Boolean = false);
    procedure SelectOverlappingUserInterfaces(const OnlyIdenticalRects: Boolean = false);
    procedure SelectDegenerateUserInterfaces(const IncludeHiddenControls: Boolean = false);
    procedure SelectDefaultNamedOrDeepComponents(const DeepNestingOnly: Boolean = false);
    procedure SelectShadowCastersAndReceivers(const ShadowLightsOnly: Boolean = false);
    procedure SelectPhysicsMisconfigurations(const MissingColliderOnly: Boolean = false);
    procedure SelectNegativeScaleTransforms(const OddMirroredOnly: Boolean = false);
    procedure SelectFractionalUserInterfaces(const SnapToWholePixels: Boolean = false);
    procedure SelectMultiViewportCameras(const SecondaryOnly: Boolean = false);
    procedure SelectClippedAndMaskedUserInterfaces(const ClipChildrenOnly: Boolean = false);
    procedure ViewportMeasureToCursor;
    procedure ClearViewportMeasurement;
    function IsComponentLocked(const C: TComponent): Boolean;
    procedure ToggleSelectedLock;
    procedure UnlockAll;
    function IsComponentFavorite(const C: TComponent): Boolean;
    procedure ToggleSelectedFavorite;
    procedure SelectFavoriteComponents;
    procedure ShowParametricArrangePresetDialog;
    procedure CycleSnapPreset(const SnapKind: Integer = 0);
    procedure UpdateSnapPresetButtonCaption;
    procedure ShowSceneAssetStatisticsDialog;
    procedure ShowBulkPropertyMatrixDialog;
    procedure ShowBatchRenameDialog;
    procedure RecordSelectionHistory(const Selected: TComponentList);
    procedure NavigateSelectionHistoryBack;
    procedure NavigateSelectionHistoryForward;
    procedure UpdateSelectionHistoryButtons;
    procedure ShowCameraSettingsDialog;
    procedure PasteComponentHere;
    function GetComponentColorTag(const C: TComponent): Integer;
    procedure SetComponentColorTag(const C: TComponent; const TagIndex: Integer);
    procedure CycleSelectedColorTag(const ClearTags: Boolean = false);
    procedure SelectSameColorTagComponents;
    procedure ExtractSelectedToSubDesign;
    procedure UnpackSelectedDesignInstance;
    procedure SortSelectedChildren(const SortMode: Integer = 0);
    procedure ShowBatchReplaceAssetUrlsDialog;
    procedure AlignSelectedTransformWithCameraView(const OrientationOnly: Boolean = false);
    procedure ApplyQuickPhysicsCollider(const ColliderShapeMode, RigidBodyMode: Integer;
      const ReplaceExisting: Boolean = true; const EnableShowColliders: Boolean = true);
    procedure ShowQuickAddColliderDialog;
    procedure CopyAllComponentProperties;
    procedure PasteAllComponentProperties;
    procedure MoveSelectedInParentOrder(const MoveUp: Boolean; const MoveToExtreme: Boolean = false);
    procedure SelectComponentReferences(const SelectReferencedTargets: Boolean = false);
    procedure CaptureViewportScreenshot(const HideEditorOverlays: Boolean = true);
    procedure FlattenSelectedHierarchy(const PreserveWorldTransform: Boolean = true);
    procedure FreezeSelectedPrimitiveScale(const BakeIntoChildrenScale: Boolean = false);
    procedure ApplyQuickLightingRig(const RigPreset, ColorPreset: Integer;
      const BaseIntensity, RigRadius: Single; const EnableShadows: Boolean);
    procedure ShowQuickLightingRigDialog;
    procedure ShowCompareComponentsDialog;
    function GetComponentNote(const C: TComponent): String;
    procedure SetComponentNote(const C: TComponent; const NoteText: String);
    procedure EditSelectedComponentNote;
    procedure ApplyQuickUiLayoutPreset(const LayoutPreset: Integer;
      const SpacingPx, PaddingPx: Single; const AutoSizeGroup: Boolean);
    procedure ShowQuickUiLayoutDialog;
    procedure ApplyEnvironmentPreset(const EnvPreset: Integer;
      const EnableFog, LinearFog: Boolean; const FogVisibilityRange: Single);
    procedure ShowEnvironmentPresetDialog;
    procedure ShowComponentComplexityDialog;
    procedure SyncSelectedNamesWithAssetUrl(const EntireDesign: Boolean = false);
    procedure ApplyQuickCameraNavigation(const RigPreset: Integer;
      const MoveSpeed, FovOrOrthoHeight: Single; const EnableMouseLook: Boolean);
    procedure ShowQuickCameraNavigationDialog;
    procedure ApplyUiThemePalette(const ThemePreset: Integer;
      const FontScale, BorderWidthPx: Single; const ApplyRecursive: Boolean);
    procedure ShowUiThemePaletteDialog;
    procedure ApplyMaterialColorPreset(const ColorPreset, MaterialTypeIndex: Integer;
      const AlphaValue: Single; const ApplyRecursive: Boolean);
    procedure ShowMaterialColorPresetDialog;
    procedure ShowPascalCodeGeneratorDialog;
    procedure ApplySceneAnimationSettings(const AnimName: String;
      const LoopAnim, TimePlayingEnabled: Boolean; const PlaySpeed: Single;
      const ActionMode: Integer);
    procedure ShowAnimationControllerDialog;
    procedure ReplaceSelectedWithDesignFile;
    procedure ApplyQuickBlockoutKit(const KitPreset, ItemCount: Integer;
      const SpanWidth, SpanHeight, SpanDepth: Single;
      const AddStaticColliders: Boolean);
    procedure ShowQuickBlockoutKitDialog;
    procedure ApplyQuickSoundSetup(const SoundUrl: String;
      const StreamAudio, SpatialAudio, AutoPlayLoop: Boolean;
      const VolumeVal, PitchVal, RefDist, MaxDist: Single);
    procedure ShowQuickSoundSetupDialog;
    procedure ApplyQuickPhysicsJoint(const JointKind: Integer;
      const PinFirstStatic, ConnectedCollideFlag, BreakableFlag: Boolean;
      const ParamA, ParamB: Single);
    procedure ShowQuickPhysicsJointDialog;
    procedure ApplyRenderingOptimization(const CastShadowsFlag, ReceiveShadowsFlag,
      ShapeCullingFlag, SceneCullingFlag, ManifoldFlag: Boolean;
      const TransformOptIndex: Integer; const DistCulling: Single;
      const EntireDesign: Boolean);
    procedure ShowRenderingOptimizerDialog;
    procedure ShowBookmarksAndSelectionSetsDialog;
    procedure ApplyGameplayMarkersRig(const MarkerPreset, WaypointCount: Integer;
      const VolumeWidth, VolumeHeight, VolumeDepth: Single;
      const VisibleAtRuntime: Boolean);
    procedure ShowGameplayMarkersRigDialog;
    procedure ApplyBillboardAndSurfaceBehavior(const ModeIndex: Integer;
      const MatchCameraDir, OnlyDesignTime, ConfigureViewportSort: Boolean);
    procedure ShowBillboardAndSurfaceBehaviorDialog;
    procedure ApplySceneInstancing(const UnlinkReferences: Boolean;
      const RefTransformMode: Integer; const EntireDesign: Boolean);
    procedure ShowSceneInstancingDialog;
    procedure ApplyPhysicsWorldConfiguration(const GravityVal, FreqVal: Single;
      const MaxTicks: Integer; const EnableCcd, EnableRk4: Boolean;
      const ApplyToSelectedBodies: Boolean; const LayerIdx: Integer;
      const FrictionVal, RestitutionVal, DensityVal: Single);
    procedure ShowPhysicsWorldConfiguratorDialog;
    procedure ApplyUiResolutionPreset(const ResolutionPreset: Integer;
      const CustomWidth, CustomHeight: Single);
    procedure ShowUiResolutionTesterDialog;
    procedure ApplyWorldTextCallout(const CustomCaption: String;
      const UseObjectName: Boolean; const FontSize, VerticalOffset: Single;
      const ColorPreset: Integer; const AttachBillboard: Boolean);
    procedure ShowWorldTextCalloutDialog;
    procedure ApplyQuickImageTransform(const ImagePreset: Integer;
      const ImageUrl: String; const WidthVal, HeightVal, RepeatX, RepeatY: Single;
      const AttachBillboard: Boolean);
    procedure ShowQuickImageTransformDialog;
    procedure ApplyHierarchySanitizer(const RoundEpsilon, FixZeroScale,
      NormalizeRot, SnapUiPixels, PruneEmptyLeaves, EntireDesign: Boolean);
    procedure ShowHierarchySanitizerDialog;
    procedure ShowExportHierarchyReportDialog;
    procedure ApplyQuickHudElements(const HudPreset, ColorPreset: Integer;
      const BarWidth, BarHeight: Single);
    procedure ShowQuickHudElementsDialog;
    procedure ApplyQuickTerrainGenerator(const TerrainPreset: Integer;
      const TerrainSize, AmplitudeVal, FrequencyVal: Single;
      const SubdivCount, SeedVal: Integer; const HeightmapUrl: String;
      const AddStaticCollider: Boolean);
    procedure ShowQuickTerrainGeneratorDialog;
    procedure ApplyLivingAiBehavior(const RolePreset: Integer;
      const MaxLifeVal, MoveSpeedVal, AttackDistVal, SmellDistVal: Single;
      const AnimIdle, AnimMove, AnimAttack, AnimDie: String;
      const LinkPrimaryAsEnemy: Boolean);
    procedure ShowLivingAiBehaviorDialog;
    procedure ApplyQuickGameScreenTemplate(const ScreenPreset, ThemePreset: Integer;
      const ScreenTitle: String);
    procedure ShowQuickGameScreenTemplateDialog;
    procedure ApplyMultiViewportSetup(const LayoutPreset: Integer;
      const OverlayWidth, OverlayHeight, CamHeight: Single);
    procedure ShowMultiViewportSetupDialog;
    procedure ShowComponentPresetDialog;
    procedure ApplyQuickTiledMap(const MapPreset: Integer; const TmxUrl: String;
      const UniformScale, LayersZDist: Single; const SetupOrtho2DCam: Boolean);
    procedure ShowQuickTiledMapDialog;
    procedure ApplyQuickFlashEffect(const FlashPreset: Integer;
      const DurationSec: Single; const MaskImageUrl: String;
      const PreviewImmediately: Boolean);
    procedure ShowQuickFlashEffectDialog;
    procedure ApplyQuickNotifications(const NotifPreset, MaxMsgs: Integer;
      const TimeoutSec, FadeSec: Single; const FontSizeVal: Single;
      const CollectHist, PreviewMessages: Boolean);
    procedure ShowQuickNotificationsDialog;
    procedure ApplyClipPlaneSlicer(const SliceMode: Integer;
      const PlaneOffset: Single; const EntireDesign: Boolean);
    procedure ShowClipPlaneSlicerDialog;
    procedure ApplyLevelBoundaryWalls(const WallHeight, WallThickness,
      MarginPad, KillZDepth: Single; const AddCeiling, AddKillZTrigger,
      InvisibleAtRuntime: Boolean);
    procedure ShowLevelBoundaryWallDialog;
    procedure ApplyQuickMaskSetup(const MaskPreset: Integer;
      const MaskWidth, MaskHeight: Single; const InvertMask, AddBorderRing: Boolean;
      const MaskImageUrl: String);
    procedure ShowQuickMaskSetupDialog;
    procedure ApplyQuickTypography(const FontUrl: String;
      const OptimalSize: Integer; const AntiAliased, DistanceField: Boolean;
      const FontSizeVal, OutlineThick: Integer; const StylePreset: Integer;
      const EntireDesign: Boolean);
    procedure ShowQuickTypographyDialog;
    procedure ApplyQuickComponentFactory(const TemplateUrl: String;
      const ExportCurrentSelection: Boolean; const SpawnCount: Integer;
      const SpawnSpacing: Single);
    procedure ShowQuickComponentFactoryDialog;
    procedure ApplyQuickShapeGenerator(const ShapePreset: Integer;
      const WidgetSize, OutlineWidthVal: Single; const ColorPreset: Integer);
    procedure ShowQuickShapeGeneratorDialog;
    procedure ApplyQuickInteractiveForm(const FormPreset: Integer;
      const AddPeriodicTimer: Boolean; const TimerIntervalSec: Single);
    procedure ShowQuickInteractiveFormDialog;
    procedure ApplyQuickTouchNavigation(const TouchPreset: Integer;
      const ControlScale: Single; const AutoTouchDevice: Boolean);
    procedure ShowQuickTouchNavigationDialog;
    procedure ApplyQuickToggleGroup(const TogglePreset: Integer;
      const UsePillToggleButtons: Boolean; const FontSizeVal: Single);
    procedure ShowQuickToggleGroupDialog;
    procedure ApplyNineSliceSetup(const MarginLeft, MarginRight, MarginTop,
      MarginBottom: Single; const TargetW, TargetH: Single;
      const ImageUrl: String; const SmoothScale: Boolean;
      const SkinPreset: Integer = 0);
    procedure ShowNineSliceSetupDialog;
    procedure ApplyMultiLightTweaker(const TempPreset: Integer;
      const IntensityMult: Single; const ShadowPolicy: Integer;
      const EntireDesign: Boolean);
    procedure ShowMultiLightTweakerDialog;
    procedure ApplyQuickFontFamily(const RegularUrl, BoldUrl, ItalicUrl,
      BoldItalicUrl: String; const OptimalSize, FontSizeVal: Integer;
      const EnableHtml, ApplySampleHtml, EntireDesign: Boolean);
    procedure ShowQuickFontFamilyDialog;
    procedure ApplyQuickBitmapFont(const ImageUrl: String;
      const Cols, Rows, ImgMargin: Cardinal; const DispMargin, FontSizeVal: Single;
      const EntireDesign: Boolean);
    procedure ShowQuickBitmapFontDialog;
    procedure ApplyQuickScrollView(const ScrollPreset, RowCount: Integer;
      const ViewWidth, ViewHeight: Single; const EnableTouchDrag: Boolean);
    procedure ShowQuickScrollViewDialog;
    procedure ApplyQuickCrosshair(const ShapeIndex, ColorPreset: Integer;
      const ReticleSize: Single);
    procedure ShowQuickCrosshairDialog;
    procedure ApplyQuickTerrainCombine(const CombineOp: Integer;
      const TerrainSize, MacroAmp, MacroFreq, DetailAmp, DetailFreq: Single;
      const SubdivCount: Integer; const HeightmapUrl: String;
      const AddStaticCollider: Boolean);
    procedure ShowQuickTerrainCombineDialog;
    procedure ApplyQuickThirdPersonRig(const AimMode: Integer;
      const CamDist, CamHeight, MoveSpd, RunSpd, JumpSpd: Single;
      const FixBlockedCam, AddPhysicsCapsule: Boolean);
    procedure ShowQuickThirdPersonRigDialog;
    procedure ApplyQuickVirtualKeyboard(const KeyboardPreset: Integer;
      const KeyFontSize: Single);
    procedure ShowQuickVirtualKeyboardDialog;
    procedure ApplyQuickColorCustomizer(const SwatchPreset: Integer;
      const DefaultTitle: String);
    procedure ShowQuickColorCustomizerDialog;
    procedure ShowDesignReadinessAuditDialog;
    procedure ShowExportModelDialog;
    procedure ExportToModelWithOptions(const UrlModeIndex: Integer;
      const ExportSelectedSubtreeOnly, ZeroRootOrigin: Boolean);
    procedure CopySelectedEventStubToClipboard;
    procedure OrganizeHierarchyContextMenuSubmenus;
    procedure BuildHierarchyStudioCatalogSubmenu;
    procedure SaveCameraBookmark(const Slot: Integer);
    procedure RecallCameraBookmark(const Slot: Integer);
    procedure AdjustCameraSpeed(const Factor: Single);
    procedure ToggleSelectedVisibility;
    procedure IsolateSelected;
    procedure ShowAllHidden;
    procedure GroupSelectedTransforms;
    procedure UngroupSelectedTransforms;
    procedure SelectAllOfSameClass;
    procedure ExpandSelectedSubtree;
    procedure CollapseSelectedSubtree;
    procedure ResetSelectedPropertyToDefault;
    procedure CopyTransform;
    procedure PasteTransform(const RotationAndScaleOnly: Boolean = false);
    procedure CycleViewportRenderMode;
    procedure UpdateViewModeButtonCaption;
    function EffectiveShowStatistics: Boolean;
    procedure ShowQuickAddPalette;

    { Physics stuff. } { }
    procedure SimulationPlayStop;
    procedure SimulationPauseUnpause;
    procedure SimulationSingleStep;
    procedure KeepSimulationChanges;
    procedure UpdateSimulationActions;
    procedure UpdateButtonForDarkTheme(const Button: TSpeedButton);
    property ShowColliders: Boolean read FShowColliders write SetShowColliders;

    procedure ReleaseAllKeysAndMouse;

    procedure FocusDesign;
    procedure ChangeMode(const NewMode: TMode);
    procedure ShowAllJointsTools;
    procedure HideAllJointsTools;

    { Saves some editor data in subcomponent of Application for property
      editors }
    procedure UpdateEditorDataForPropertyEditors;

    { Toggle whether the edit box to find component by name exists. }
    procedure FindToggle;
    { Find next, if find is active. }
    procedure FindNext;
    property IsFindActive: Boolean read FindActive;

    procedure ExportToModel;
    function DesignerCanCopy: Boolean;
    procedure DesignerSelectOnlyComponent(const AComponent: TComponent);
    function DesignerUniqueName(const BaseName: String): String;

    property MaximizePreview: Boolean
      read FMaximizePreview write SetMaximizePreview default false;
    property ShowNonVisualComponents: Boolean
      read FShowNonVisualComponents write SetShowNonVisualComponents default true;

    { MCP host integration helpers used by TEditorMcpBridge. }
    function CurrentDesignOwner: TComponent;
    procedure RefreshAfterMcpModify(const UndoComment: String);
    function McpDeleteComponent(const TargetComp: TComponent;
      out ErrorReason: String): Boolean;
    function McpUndoRedo(const IsRedo: Boolean;
      out ExecutedComment: String): Boolean;
    function McpCaptureViewportImage: TRGBImage;

    { Design Sandboxes & Visual Diff / Selective Merge (Phase 279). }
    function SandboxesStorageFileName: String;
    procedure ApplySerializedDesignJson(const NewSerializedJson, UndoComment: String);
    procedure ShowDesignSandboxesAndDiffDialog;

    { Interactive 3D Viewport Terrain Sculpting & Splatmap Brush Mode (Phase 280). }
    procedure ToggleTerrainBrushMode;
    procedure SetTerrainBrushActive(const AActive: Boolean);
    procedure SelectTerrainBrushTool(const ATool: TTerrainEditorBrushTool);
    procedure AdjustTerrainBrushRadius(const Factor: Single);
    procedure SaveActiveTerrainMapsToProjectData;

    { Interactive PCG / Foliage Scatter Brush Mode with Manual Artist Overrides (Phase 281). }
    procedure ToggleScatterBrushMode;
    procedure SetScatterBrushActive(const AActive: Boolean);
    procedure SelectScatterBrushTool(const ATool: TPCGScatterEditorBrushTool);
    procedure SetScatterPrototype(const AProto: TCastleTransform);
    procedure AdjustScatterBrushRadius(const Factor: Single);
    procedure TogglePinSelectedScatterInstances;
    procedure RegenerateUnpinnedScatterAction;

    { Stylized / NPR Shader Effect Studio & Light/Shadow Budget Visualizer (Phase 282). }
    procedure ShowNprShaderStudioDialog(const OpenLightAuditTab: Boolean = false);
    procedure SetLightBudgetOverlayActive(const AEnabled: Boolean);
    procedure ToggleLightBudgetOverlay;

    { Spatial Viewport Annotations ("Canvas Pins") & Review Bookmarks (Phase 283). }
    procedure ShowDesignAnnotationsDialog;
    procedure Drop3DAnnotationPinAtCamera(const ACategory: TDesignAnnotationCategory = dacTodo);
    procedure ToggleAnnotationPinsOverlay;

    { Scene-Graph Non-Destructive Prefab Property Overrides (Phase 285). }
    procedure ShowPrefabOverridesDialog;

    { Inline TCastleBehavior Inspector Cards & World Partition Minimap (Phase 286). }
    procedure ShowWorldMinimapDialog;
    procedure SimulateStreamingAtCurrentCamera;

    { Non-Linear Cinematic Sequencer & Multi-Track Timeline (Phase 287). }
    procedure ShowSequencerDialog;

    { Visual State Machine & Behavior Tree Graph Studio (Phase 288). }
    procedure ShowStateGraphDialog;

    { Real-Time 3D VFX Particle Emitter & Preset Studio (Phase 289). }
    procedure ShowParticleStudioDialog;

    { AI Waypoint Patrol Networks, A* NavGrid & Perception Studio (Phase 290). }
    procedure ShowNavNetworkDialog;

    { Spatial Audio Soundscape Mixer, Buses & Reverb Zones Studio (Phase 291). }
    procedure ShowAudioMixerDialog;

    { Bidirectional Asset Reference Graph, Orphan Sweeper & Broken-URL Auto-Repair (Phase 292). }
    procedure ShowAssetGraphDialog;

    { Priority-Blended Post-Processing Volumes & Cinematic Look-Dev Studio (Phase 293). }
    procedure ShowPostProcessStudioDialog;

    { Localization (i18n) String Extractor, Live Locale Switcher & Pseudo-L10n Auditor (Phase 294). }
    procedure ShowLocalizationDialog;

    { Multi-Resolution Responsive UI Safe-Area, Notch & Touch-Target Simulator (Phase 295). }
    procedure ShowResponsiveSimDialog;

    { Variant Manager / Scene Configuration Sets & Live Preset Switcher (Phase 296). }
    procedure ShowVariantManagerDialog;

    { 3D Catmull-Rom Spline Paths, Ribbon Road/River Extruder & Scatter Studio (Phase 297). }
    procedure ShowSplineStudioDialog;
    procedure ShowDecalStudioDialog;
    procedure ShowTimeOfDayStudioDialog;
    procedure ShowDataTableStudioDialog;
    procedure ShowModularSnapDialog;
    procedure ShowDialogueQuestDialog;
    procedure ShowFoliageBiomeDialog;
    procedure ShowIkRigDialog;
    procedure ShowDestructibleDialog;
    procedure ShowFrameProfilerDialog;
    procedure ShowMaterialGraphDialog;
    procedure ShowWaterStudioDialog;
    procedure ShowCsgStudioDialog;
    procedure ShowAbilityStudioDialog;
    procedure ShowInputStudioDialog;
    procedure ShowVirtualCameraDialog;
    procedure ShowClothStudioDialog;
    procedure ShowUtilityAiDialog;
    procedure ShowSaveReplayDialog;
    procedure ShowStudioHubDialog;
    procedure ShowVehicleStudioDialog;
    procedure ShowBlendMontageDialog;
    procedure ShowEqsStudioDialog;
    procedure ShowInventoryStudioDialog;
    procedure ShowNetcodeStudioDialog;
    procedure ShowMetaSoundStudioDialog;
    procedure ShowTilemapStudioDialog;
    procedure ShowVolumetricStudioDialog;
    procedure ShowGeometryScriptDialog;
    procedure ShowPlaytestGauntletDialog;
    procedure ShowMotionMatchingDialog;
    procedure ShowMassEntityDialog;
    procedure ShowVoxelStudioDialog;
    procedure ShowFluidStudioDialog;
    procedure ShowRagdollStudioDialog;
    procedure ShowCommonUiStudioDialog;
    procedure ShowHlodStudioDialog;
    procedure ShowRibbonStudioDialog;
    procedure ShowSettlementStudioDialog;
    procedure ShowTelemetryInsightsDialog;
    procedure ShowStateTreeDialog;
    procedure ShowControlRigDialog;
    procedure ShowSpringArmDialog;
    procedure ShowErosionStudioDialog;
    procedure ShowMegaLightsDialog;
    procedure ShowGameplayCueDialog;
    procedure ShowDataLayersDialog;
    procedure ShowJiggleBoneDialog;
    procedure ShowSoundscapeDialog;
    procedure ShowRegressionHarnessDialog;
    procedure ShowChooserTableDialog;
    procedure ShowGroomStudioDialog;
    procedure ShowTraversalStudioDialog;
    procedure ShowRvtStudioDialog;
    procedure ShowMoverStudioDialog;
    procedure ShowCameraRailDialog;
    procedure ShowMeshletStudioDialog;
    procedure ShowTetSoftBodyDialog;
    procedure ShowMassTrafficDialog;
    procedure ShowLiveCookAuditorDialog;
    procedure ShowSurfaceGiStudioDialog;
    procedure ShowContextualAnimDialog;
    procedure ShowTargetingStudioDialog;
    procedure ShowMutableStudioDialog;
    procedure ShowRiverStudioDialog;
    procedure ShowOccluderFaderDialog;
    procedure ShowGameplayDebuggerDialog;
    procedure ShowWindStudioDialog;
    procedure ShowPreloadStudioDialog;
    procedure ShowCollabPresenceDialog;
    procedure ShowSubstrateStudioDialog;
    procedure ShowFireGrid2DDialog;
    procedure ShowGameplayMessengerDialog;
    procedure ShowOctahedralImpostorDialog;
    procedure ShowPoseSnapshotDialog;
    procedure ShowMacroRecorderDialog;
    procedure ShowGravityFieldDialog;
    procedure ShowCloudShadowsDialog;
    procedure ShowPrefabDiffMergeDialog;
    procedure ShowBallisticStudioDialog;
    procedure ShowAcousticSpaceDialog;
    procedure ShowBudgetTreemapDialog;
    procedure ShowLodInstancingDialog;
    procedure ShowShaderComplexityDialog;
    procedure ShowBlueprintEditorDialog;
    procedure ShowPcgGraphDialog;
    procedure ShowAnimBlueprintDialog;
    procedure ShowBehaviorTreeDialog;
    procedure ShowNiagaraStackDialog;
    procedure ShowWidgetAnimDialog;
    procedure ShowIkRetargeterDialog;
    procedure ShowPhysicsAssetDialog;
    procedure ShowUvEditorDialog;
    procedure ShowLevelInstanceDialog;
    procedure ShowMaterialInstanceDialog;
    procedure ShowMeshEditorDialog;
    procedure ShowRecastNavMeshDialog;
    procedure ShowLandscapeLayersDialog;
    procedure ShowBlueprintScsDialog;
    procedure ShowVertexPaintDialog;
    procedure ShowTakeRecorderDialog;
    procedure ShowInterchangeDialog;
    procedure ShowLightmassBakerDialog;
    procedure ShowRemoteControlDialog;
    procedure ShowDockableWorkspaceDialog;
    procedure ShowSubEditorViewportDialog;
    procedure ShowGltfSkinBindingDialog;
    procedure ShowX3DMeshBufferBindingDialog;
    procedure ShowGlslEffectCodegenDialog;
    procedure ShowPieLiveGraphDebuggerDialog;
    procedure ShowGpuInstancedBatchesDialog;
    procedure ShowGpuNiagaraRendererDialog;
    procedure ShowAssetReferenceViewerDialog;
    procedure ShowRhiComputeBridgeDialog;
    procedure ShowMovieRenderQueueDialog;
    procedure ShowVirtualShadowMapsDialog;
    procedure ShowPcgBiomeCoreDialog;
    procedure ShowChaosVisualDebuggerDialog;
    procedure ShowMetaHumanRigLogicDialog;
    procedure ShowModularControlRigDialog;
    procedure ShowGameplayCameraSystemDialog;
    procedure ShowZenDdcIoStoreDialog;
    procedure ShowPixelStreaming2Dialog;
    procedure ShowFunctionalTestFrontendDialog;
    procedure ShowDataflowFractureDialog;
    procedure ShowChaosClothPanelDialog;
    procedure ShowNaniteTessellationDialog;
    procedure ShowHeterogeneousVolumesDialog;
    procedure ShowSkeletalDeformerMlDialog;
    procedure ShowNDisplayIcvfxDialog;
    procedure ShowDmxLightingConsoleDialog;
    procedure ShowZoneGraphSmartObjectsDialog;
    procedure ShowWorldPartition2dGridDialog;
    procedure ShowUnrealHordeUbaDialog;
    procedure ShowUsdStageLayerDialog;
    procedure ShowComposurePlateDialog;
    procedure ShowMotionDesignClonerDialog;
    procedure ShowChaosModularVehicleDialog;
    procedure ShowWaterBuoyancyPontoonsDialog;
    procedure ShowNiagaraFluidsGrid3dDialog;
    procedure ShowMassAvoidanceLodDialog;
    procedure ShowMotionWarpingWindowsDialog;
    procedure ShowWidgetReflectorSlateDialog;
    procedure ShowZenCookOnTheFlyDialog;
    procedure ShowPathTracerReferenceDialog;
    procedure ShowLandscapeGrassWpoDialog;
    procedure ShowRbfPoseDriverDialog;
    procedure ShowAudioInsightsModulationDialog;
    procedure ShowNavMeshInvokerPoolDialog;
    procedure ShowDataValidationGateDialog;
    procedure ShowPcgSubdivisionGrammarDialog;
    procedure ShowSequencerTimeWarpLayersDialog;
    procedure ShowLumenCardAtlasDialog;
    procedure ShowMemoryInsightsLlmDialog;
    procedure ShowSvtVirtualTexturePoolDialog;
    procedure ShowChaosCachePlayerDialog;
    procedure ShowNaniteSkeletalSkinningDialog;
    procedure ShowPsoPrecacheBundlingDialog;
    procedure ShowInstancedStructBagDialog;
    procedure ShowModelingCageBakerDialog;
    procedure ShowAnimNextScheduleDialog;
    procedure ShowColorCorrectRegionsDialog;
    procedure ShowElectraImgMediaExrDialog;
    procedure ShowAssetAuditPakchunkDialog;
    procedure ShowDaySequenceVaultDialog;
    procedure ShowMetaHumanAnimatorSolveDialog;
    procedure ShowTextureGraphBakerDialog;
    procedure ShowRewindDebuggerTraceDialog;
    procedure ShowSwitchboardConcertDialog;
    procedure ShowNetworkInsightsPushModelDialog;
    procedure ShowPixelInspectorRdgDialog;
    procedure ShowPcgGpuComputeHlslDialog;
    procedure ShowMaterialAnalyzerVgprDialog;
    procedure ShowProjectLauncherDlcDialog;
    procedure ShowAnimationWarpingDialog;
    procedure ShowSkeletalMergeAnimSharingDialog;
    procedure ShowSubstrateGlintLutDialog;
    procedure ShowSparseVolumeTexVdbDialog;
    procedure ShowChaosFleshMusclesDialog;
    procedure ShowAudioMotorSimRpmDialog;
    procedure ShowChaosNetworkedPhysicsDialog;
    procedure ShowCameraLensFileFizDialog;
    procedure ShowRigVmBytecodeOptDialog;
    procedure ShowCsvProfilerPerfReportDialog;
    procedure ShowTemporalSuperResDialog;
    procedure ShowFastGeoStreamingDialog;
    procedure ShowLumenHwrtHitLightingDialog;
    procedure ShowGasPredictionKeyDialog;
    procedure ShowControlRigPhysicsDialog;
    procedure ShowCommonLoadingScreenDialog;
    procedure ShowMassReplicationBubbleDialog;
    procedure ShowDynamicMeshBvhSculptDialog;
    procedure ShowChaosVehicleAeroThermDialog;
    procedure ShowAutomationDriverSlateDialog;
    procedure ShowMovieRenderGraphDialog;
    procedure ShowLiveLinkHubRouterDialog;
    procedure ShowCharacterTrajectoryPredDialog;
    procedure ShowMetaSoundBuilderGraphDialog;
    procedure ShowLandscapePatchStackDialog;
    procedure ShowNiagaraVectorVmSimdDialog;
    procedure ShowEnhancedInputComboAuditDialog;
    procedure ShowSlatePostBufferBlurDialog;
    procedure ShowTaskGraphSchedulerProfDialog;
    procedure ShowIoStoreOnDemandHttpDialog;
    function LaunchStudioById(const AStudioId: String): Boolean;
    property OnSaveDesignRequest: TNotifyEvent read FOnSaveDesignRequest write FOnSaveDesignRequest;
    property OnFocusContentDrawerRequest: TNotifyEvent read FOnFocusContentDrawerRequest write FOnFocusContentDrawerRequest;
    property OnFocusOutputLogRequest: TNotifyEvent read FOnFocusOutputLogRequest write FOnFocusOutputLogRequest;
  end;

implementation

uses
  { Standard FPC/Lazarus units }
  // use Windows unit with FPC 3.0.x, to get TSplitRectType enums
  {$ifdef VER3_0} {$ifdef MSWINDOWS} Windows, {$endif} {$endif}
  TypInfo, StrUtils, Math, Graphics, Types, Dialogs, LCLType, ObjInspStrConsts, Base64,
  { CGE units }
  CastleComponentSerialize, CastleFileFilters, CastleFrustum, CastleGLUtils,
  CastleLog, CastleProjection, CastleQuaternions, CastleStringUtils, CastleTimeUtils,
  CastleUriUtils, X3DLoad, CastleFilesUtils, CastleInternalPhysicsVisualization,
  CastleInternalUrlUtils, CastleInternalFileMonitor, X3DNodes, CastleSoundEngine,
  CastleBehaviors, CastleThirdPersonNavigation, CastleLivingBehaviors,
  CastleFlashEffect, CastleNotifications, CastleFonts,
  { Editor units }
  EditorRegisterAllComponents,
  FormProject, FormDesignSandboxDiff, FormNprShaderStudio, FormDesignAnnotations,
  FormPrefabOverrides, FormWorldMinimap, FormSequencer, FormStateGraph, FormParticleStudio,
  FormNavNetwork, FormAudioMixer, FormAssetGraph, FormPostProcessStudio, FormLocalization, FormResponsiveSim, FormVariantManager, FormSplineStudio, FormDecalStudio, FormTimeOfDayStudio, FormDataTableStudio, FormModularSnap, FormDialogueQuest, FormFoliageBiome, FormIkRig, FormDestructible, FormFrameProfiler, FormMaterialGraph, FormWaterStudio, FormCsgStudio, FormAbilityStudio, FormInputStudio, FormVirtualCamera, FormClothStudio, FormUtilityAi, FormSaveReplay, FormStudioHub, FormVehicleStudio, FormBlendMontage, FormEqsStudio, FormInventoryStudio, FormNetcodeStudio, FormMetaSoundStudio, FormTilemapStudio, FormVolumetricStudio, FormGeometryScript, FormPlaytestGauntlet, FormMotionMatching, FormMassEntity, FormVoxelStudio, FormFluidStudio, FormRagdollStudio, FormCommonUiStudio, FormHlodStudio, FormRibbonStudio, FormSettlementStudio, FormTelemetryInsights, FormStateTree, FormControlRig, FormSpringArm, FormErosionStudio, FormMegaLights, FormGameplayCue, FormDataLayers, FormJiggleBone, FormSoundscape, FormRegressionHarness, FormChooserTable, FormGroomStudio, FormTraversalStudio, FormRvtStudio, FormMoverStudio, FormCameraRail, FormMeshletStudio, FormTetSoftBody, FormMassTraffic, FormLiveCookAuditor, FormSurfaceGiStudio, FormContextualAnim, FormTargetingStudio, FormMutableStudio, FormRiverStudio, FormOccluderFader, FormGameplayDebugger, FormWindStudio, FormPreloadStudio, FormCollabPresence, FormSubstrateStudio, FormFireGrid2D, FormGameplayMessenger, FormOctahedralImpostor, FormPoseSnapshot, FormMacroRecorder, FormGravityField, FormCloudShadows, FormPrefabDiffMerge, FormBallisticStudio, FormAcousticSpace, FormBudgetTreemap, FormLodInstancing, FormShaderComplexity, FormBlueprintEditor, FormPcgGraph, FormAnimBlueprint, FormBehaviorTree, FormNiagaraStack, FormWidgetAnim, FormIkRetargeter, FormPhysicsAsset, FormUvEditor, FormLevelInstance, FormMaterialInstance, FormMeshEditor, FormRecastNavMesh, FormLandscapeLayers, FormBlueprintScs, FormVertexPaint, FormTakeRecorder, FormInterchange, FormLightmassBaker, FormRemoteControl, FormDockableWorkspace, FormSubEditorViewport, FormGltfSkinBinding, FormX3DMeshBufferBinding, FormGlslEffectCodegen, FormPieLiveGraphDebugger, FormGpuInstancedBatches, FormGpuNiagaraRenderer, FormAssetReferenceViewer, FormRhiComputeBridge, FormMovieRenderQueue, FormVirtualShadowMaps, FormPcgBiomeCore, FormChaosVisualDebugger, FormMetaHumanRigLogic, FormModularControlRig, FormGameplayCameraSystem, FormZenDdcIoStore, FormPixelStreaming2, FormFunctionalTestFrontend, FormDataflowFracture, FormChaosClothPanel, FormNaniteTessellation, FormHeterogeneousVolumes, FormSkeletalDeformerMl, FormNDisplayIcvfx, FormDmxLightingConsole, FormZoneGraphSmartObjects, FormWorldPartition2dGrid, FormUnrealHordeUba, FormUsdStageLayer, FormComposurePlate, FormMotionDesignCloner, FormChaosModularVehicle, FormWaterBuoyancyPontoons, FormNiagaraFluidsGrid3d, FormMassAvoidanceLod, FormMotionWarpingWindows, FormWidgetReflectorSlate, FormZenCookOnTheFly, FormPathTracerReference, FormLandscapeGrassWpo, FormRbfPoseDriver, FormAudioInsightsModulation, FormNavMeshInvokerPool, FormDataValidationGate, FormPcgSubdivisionGrammar, FormSequencerTimeWarpLayers, FormLumenCardAtlas, FormMemoryInsightsLlm, FormSvtVirtualTexturePool, FormChaosCachePlayer, FormNaniteSkeletalSkinning, FormPsoPrecacheBundling, FormInstancedStructBag, FormModelingCageBaker, FormAnimNextSchedule, FormColorCorrectRegions, FormElectraImgMediaExr, FormAssetAuditPakchunk,
  FormDaySequenceVault, FormMetaHumanAnimatorSolve, FormTextureGraphBaker, FormRewindDebuggerTrace, FormSwitchboardConcert,
  FormNetworkInsightsPushModel, FormPixelInspectorRdg, FormPcgGpuComputeHlsl, FormMaterialAnalyzerVgpr, FormProjectLauncherDlc,
  FormAnimationWarping, FormSkeletalMergeAnimSharing, FormSubstrateGlintLut,
  FormSparseVolumeTexVdb, FormChaosFleshMuscles, FormAudioMotorSimRpm,
  FormChaosNetworkedPhysics, FormCameraLensFileFiz, FormRigVmBytecodeOpt,
  FormCsvProfilerPerfReport, FormTemporalSuperRes, FormFastGeoStreaming,
  FormLumenHwrtHitLighting, FormGasPredictionKey, FormControlRigPhysics,
  FormCommonLoadingScreen, FormMassReplicationBubble, FormDynamicMeshBvhSculpt,
  FormChaosVehicleAeroTherm, FormAutomationDriverSlate, FormMovieRenderGraph,
  FormLiveLinkHubRouter, FormCharacterTrajectoryPred, FormMetaSoundBuilderGraph,
  FormLandscapePatchStack, FormNiagaraVectorVmSimd, FormEnhancedInputComboAudit,
  FormSlatePostBufferBlur, FormTaskGraphSchedulerProf, FormIoStoreOnDemandHttp,
  CastleComponentEditorDesigner;

{$R *.lfm}

{$ifdef VER3_0}
{$ifdef MSWINDOWS}
type
  TSplitRectType = Windows.TSplitRectType;
const
  srLeft = TSplitRectType.srLeft;
  srRight = TSplitRectType.srRight;
  srTop = TSplitRectType.srTop;
  srBottom = TSplitRectType.srBottom;
{$endif}
{$endif}

function ParentRenderRect(const UI: TCastleUserInterface): TFloatRectangle;
begin
  if UI.Parent = nil then
    Result := FloatRectangle(UI.Container.PixelsRect)
  else
    Result := UI.Parent.RenderRect;
end;

var
  { Used to display UI that is both selected and hovered over. }
  ColorHoverAndSelected: TCastleColor;

{ TDesignFrame.TDesignerLayer ------------------------------------------------ }

constructor TDesignFrame.TDesignerLayer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FullSize := true;

  LayerPhysicsSimulation := UserInterfaceLoad(InternalCastleDesignData + 'layer_physics_simulation.castle-user-interface', Self);
  LayerPhysicsSimulation.Exists := false;
  LabelPhysicsSimulationRunning := FindRequiredComponent('LabelRunning') as TCastleLabel;
  LabelPhysicsSimulationPaused := FindRequiredComponent('LabelPaused') as TCastleLabel;
  InsertFront(LayerPhysicsSimulation);

  RectHover := TCastleRectangleControl.Create(Self);
  RectHover.Color := Vector4(0.06, 0.28, 0.56, 0.22);
  RectHover.Border.AllSides := 1;
  RectHover.BorderColor := Vector4(0.20, 0.62, 1.0, 0.85);
  RectHover.Exists := false;
  { LabelHover with scaling sometimes looks too tiny.
    Also, positioning RectHover is easier without UI scaling. }
  RectHover.EnableUIScaling := false;
  InsertFront(RectHover);

  LabelHover := TCastleLabel.Create(Self);
  LabelHover.Anchor(hpMiddle);
  LabelHover.Anchor(vpMiddle);
  LabelHover.FontSize := 14;
  LabelHover.Color := Vector4(0.75, 0.90, 1.0, 1.0);
  LabelHover.EnableUIScaling := false;
  RectHover.InsertFront(LabelHover);

  RectSelected := TCastleRectangleControl.Create(Self);
  RectSelected.Color := Vector4(1.0, 0.55, 0.10, 0.14);
  RectSelected.Border.AllSides := 2;
  RectSelected.BorderColor := Vector4(1.0, 0.55, 0.10, 0.95);
  RectSelected.Exists := false;
  RectSelected.EnableUIScaling := false;
  InsertFront(RectSelected);

  LabelSelected := TCastleLabel.Create(Self);
  LabelSelected.Anchor(hpMiddle);
  LabelSelected.Anchor(vpMiddle);
  LabelSelected.FontSize := 14;
  LabelSelected.Color := Vector4(1.0, 0.82, 0.45, 1.0);
  LabelSelected.EnableUIScaling := false;
  RectSelected.InsertFront(LabelSelected);

  RectStatistics := TCastleRectangleControl.Create(Self);
  RectStatistics.Color := Vector4(0.07, 0.08, 0.10, 0.84);
  RectStatistics.Border.AllSides := 1;
  RectStatistics.BorderColor := Vector4(0.24, 0.27, 0.32, 0.90);
  RectStatistics.Exists := false;
  RectStatistics.EnableUIScaling := false;
  RectStatistics.Anchor(hpRight, -8);
  RectStatistics.Anchor(vpTop, -8);
  RectStatistics.AutoSizeToChildren := true;
  InsertFront(RectStatistics);

  LabelStatistics := TCastleLabel.Create(Self);
  LabelStatistics.Border.AllSides := 7;
  LabelStatistics.Anchor(hpMiddle);
  LabelStatistics.Anchor(vpMiddle);
  LabelStatistics.FontSize := 14;
  LabelStatistics.EnableUIScaling := false;
  LabelStatistics.Color := Vector4(0.38, 0.94, 0.58, 1.0);
  LabelStatistics.Alignment := hpRight;
  RectStatistics.InsertFront(LabelStatistics);

  RectDragPreview := TCastleRectangleControl.Create(Self);
  RectDragPreview.Color := Vector4(0.05, 0.25, 0.15, 0.85);
  RectDragPreview.Exists := false;
  RectDragPreview.EnableUIScaling := false;
  InsertFront(RectDragPreview);

  LabelDragPreview := TCastleLabel.Create(Self);
  LabelDragPreview.Anchor(hpMiddle);
  LabelDragPreview.Anchor(vpMiddle);
  LabelDragPreview.FontSize := 15;
  LabelDragPreview.Color := Vector4(0.4, 1.0, 0.7, 1.0);
  LabelDragPreview.EnableUIScaling := false;
  RectDragPreview.InsertFront(LabelDragPreview);

  RectGizmoDragHud := TCastleRectangleControl.Create(Self);
  RectGizmoDragHud.Color := Vector4(0.08, 0.12, 0.22, 0.90);
  RectGizmoDragHud.Exists := false;
  RectGizmoDragHud.EnableUIScaling := false;
  InsertFront(RectGizmoDragHud);

  LabelGizmoDragHud := TCastleLabel.Create(Self);
  LabelGizmoDragHud.Anchor(hpMiddle);
  LabelGizmoDragHud.Anchor(vpMiddle);
  LabelGizmoDragHud.FontSize := 15;
  LabelGizmoDragHud.Color := Vector4(1.0, 0.92, 0.45, 1.0);
  LabelGizmoDragHud.EnableUIScaling := false;
  RectGizmoDragHud.InsertFront(LabelGizmoDragHud);

  ForceFallbackLook(RectStatistics);
  ForceFallbackLook(RectDragPreview);
  ForceFallbackLook(RectGizmoDragHud);
end;

procedure TDesignFrame.TDesignerLayer.GLContextOpen;
begin
  inherited;
  if Assigned(OnGLContextOpen) then
    OnGLContextOpen(Self);
end;

function TDesignFrame.TDesignerLayer.HoverUserInterface(
  const AMousePosition: TVector2;
  const EnterNestedDesigns: Boolean): TCastleUserInterface;

  { Like TCastleUserInterface.CapturesEventsAtPosition, but
    - ignores CapturesEvents
    - uses RenderRectWithBorder (to be able to drag complete control)
    - doesn't need "if the control covers the whole Container" hack. }
  function SimpleCapturesEventsAtPosition(const UI: TCastleUserInterface;
    const Position: TVector2; const TestWithBorder: Boolean): Boolean;
  begin
    if TestWithBorder then
      Result := UI.RenderRectWithBorder.Contains(Position)
    else
      Result := UI.RenderRect.Contains(Position);
  end;

  { Is C selectable, or we should enter it anyway because of EnterNestedDesigns. }
  function Enter(const Parent, C: TCastleUserInterface): Boolean;
  begin
    Result := TDesignFrame.Selectable(C) or
      ( EnterNestedDesigns and
        (Parent is TCastleDesign) and
        (TCastleDesign(Parent).InternalDesign = C) );
  end;

  function ControlUnder(const C: TCastleUserInterface;
    const MousePos: TVector2; const TestWithBorder: Boolean): TCastleUserInterface;
  var
    I: Integer;
  begin
    Result := nil;

    { To allow selecting even controls that have bad rectangle (outside
      of parent, which can happen, e.g. if you enlarge caption of label
      with AutoSize), do not check C.CapturesEventsAtPosition(MousePos)
      too early here. So the condition

        and C.CapturesEventsAtPosition(MousePos)

      is not present in "if" below. }

    if C.Exists then
    begin
      { First try to find children, with TestWithBorder=false (so it doesn't detect
        control if we merely point at its border). This allows to find controls
        places on another control's border. }
      for I := C.ControlsCount - 1 downto 0 do
        if Enter(C, C.Controls[I]) then
        begin
          Result := ControlUnder(C.Controls[I], MousePos, false);
          if Result <> nil then Exit;
        end;

      { Next try to find children, with TestWithBorder=true, so it tries harder
        to find something. }
      for I := C.ControlsCount - 1 downto 0 do
        if Enter(C, C.Controls[I]) then
        begin
          Result := ControlUnder(C.Controls[I], MousePos, true);
          if Result <> nil then Exit;
        end;

      { Eventually return yourself, C. }
      //if C.CapturesEventsAtPosition(MousePos) then
      if SimpleCapturesEventsAtPosition(C, MousePos, TestWithBorder) and
         C.EditorSelectOnHover and
         ((C is TCastleViewport) or (not Frame.IsComponentLocked(C))) then
        Result := C;
    end;
  end;

  function MouseOverControl(const Control: TCastleControl): Boolean;
  var
    PosInClient: TPoint;
  begin
    PosInClient := Control.ScreenToClient(Mouse.CursorPos);
    Result := Control.ClientRect.Contains(PosInClient);
  end;

begin
  Result := nil;
  if MouseOverControl(Frame.CastleControl) then
  begin
    if Frame.DesignRoot is TCastleUserInterface then
      Result := ControlUnder(Frame.DesignRoot as TCastleUserInterface, AMousePosition, true)
    else
    if Frame.DesignRoot is TCastleTransform then
      Result := Frame.FDesignViewportForTransforms;
  end;
end;

function TDesignFrame.TDesignerLayer.HoverComponent(const AMousePosition: TVector2): TCastleComponent;

  function SelectionFromRayHit(const RayHit: TRayCollision): TCastleTransform;
  var
    I: Integer;
  begin
    // set outer-most TCastleTransformReference, if any, to show selection at TCastleTransformReference
    for I := RayHit.Count - 1 downto 0 do
      if (RayHit[I].Item is TCastleTransformReference) and Selectable(RayHit[I].Item) then
        Exit(RayHit[I].Item);

    { We want the inner-most TCastleTransform hit, but not anything non-selectable
      (which means csTransient) (to avoid hitting gizmo).
      Moreover, things that are children of csTransient should always be treated like csTransient
      too, e.g. GizmoSelect in TInternalCastleEditorGizmo should never be returned by this.

      So if there's anything non-selectable (which just means csTransient),
      searching from outer (world),
      then pick the selected transform right above it. }

    for I := RayHit.Count - 1 downto 0 do
      if not Selectable(RayHit[I].Item) then
      begin
        if I + 1 < RayHit.Count then
          Exit(RayHit[I + 1].Item)
        else
          Exit(nil);
      end;

    { Nothing non-selectable (csTransient) on the list, pick the inner-most transform }
    if RayHit.Count <> 0 then
      Result := RayHit[0].Item
    else
      Result := nil;
  end;

var
  Viewport: TCastleViewport;
  RayOrigin, RayDirection: TVector3;
  RayHit: TRayCollision;
begin
  { Note: We don't call here CurrentViewport.

    Unlike with CurrentViewport, here we don't try to forcefully select viewport
    (from hover or selection). If the mouse is over non-viewport, then this
    should return non-viewport.

    Also, unlike CurrentViewport,
    we don't want to remember last hovered/selected viewport here,
    it would be weird for user here.

    Also, unlike CurrentViewport, we don't pass EnterNestedDesigns as
    UpdateCurrentViewport does. We don't need to look for viewport that aggressive. }

  Result := HoverUserInterface(AMousePosition);
  if Result is TCastleViewport then // also checks Result <> nil
  begin
    Viewport := TCastleViewport(Result);
    Viewport.PositionToRay(AMousePosition, true, RayOrigin, RayDirection);
    RayHit := Viewport.Items.WorldRay(RayOrigin, RayDirection);
    try
      if RayHit <> nil then
        Result := SelectionFromRayHit(RayHit);
    finally FreeAndNil(RayHit) end;
  end;
  if (Result <> nil) and Frame.IsComponentLocked(Result) then
    Result := nil;
end;

procedure TDesignFrame.TDesignerLayer.SelectComponentsInMarquee(
  const MarqueeRect: TFloatRectangle; const Additive: Boolean);
var
  SelectedNodes: TList;
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  UI: TCastleUserInterface;
  V: TCastleViewport;
  CamPos, CamDir, CamUp, WorldPos: TVector3;
  ScreenPos: TVector2;
  BBox: TBox3D;
  I: Integer;
  InViewportMarquee: Boolean;
begin
  SelectedNodes := TList.Create;
  try
    if Additive then
      for I := 0 to Frame.ControlsTree.SelectionCount - 1 do
        SelectedNodes.Add(Frame.ControlsTree.Selections[I]);

    V := Frame.CurrentViewport;
    InViewportMarquee := (V <> nil) and (V.InternalCamera <> nil) and
      MarqueeRect.Collides(V.RenderRectWithBorder);

    if InViewportMarquee then
      V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);

    TreeNode := Frame.ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := Frame.SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> Frame.DesignRoot) and
         Selectable(C) and (not Frame.IsComponentLocked(C)) then
      begin
        if InViewportMarquee and (C is TCastleTransform) and
           (not (C is TCastleAbstractRootTransform)) then
        begin
          T := TCastleTransform(C);
          if T.Exists and (T.World = V.Items) and T.HasWorldTransform then
          begin
            BBox := T.WorldBoundingBox;
            if not BBox.IsEmpty then
              WorldPos := BBox.Center
            else
              WorldPos := T.LocalToWorld(TVector3.Zero);

            if (V.InternalCamera.ProjectionType = ptOrthographic) or
               (TVector3.DotProduct(WorldPos - CamPos, CamDir) > 0) then
            begin
              ScreenPos := V.LocalToContainerPosition(V.PositionFromWorld(WorldPos));
              if MarqueeRect.Contains(ScreenPos) and (SelectedNodes.IndexOf(TreeNode) = -1) then
                SelectedNodes.Add(TreeNode);
            end;
          end;
        end else
        if (not InViewportMarquee) and (C is TCastleUserInterface) then
        begin
          UI := TCastleUserInterface(C);
          if UI.Exists and MarqueeRect.Contains(UI.RenderRectWithBorder.Center) and
             (SelectedNodes.IndexOf(TreeNode) = -1) then
            SelectedNodes.Add(TreeNode);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    Frame.ControlsTree.Select(SelectedNodes);
  finally
    FreeAndNil(SelectedNodes);
  end;
end;

function TDesignFrame.TDesignerLayer.IsResizing(const UI: TCastleUserInterface;
  const Position: TVector2; out Horizontal: THorizontalPosition;
  out Vertical: TVerticalPosition; out Hint: String): Boolean;
const
  BorderDragMargin = 10;
var
  R: TFloatRectangle;
  ResizeWidth, ResizeHeight, IsTop, IsBottom, IsRight, IsLeft: Boolean;
  ResizeDisabledReason: String;
begin
  R := UI.RenderRectWithBorder;

  UI.EditorAllowResize(ResizeWidth, ResizeHeight, ResizeDisabledReason);

  Hint := '';

  IsTop := R.TopPart(BorderDragMargin).Contains(Position);
  IsBottom := R.BottomPart(BorderDragMargin).Contains(Position);
  IsRight := R.RightPart(BorderDragMargin).Contains(Position);
  IsLeft := R.LeftPart(BorderDragMargin).Contains(Position);

  { the order of checking (top or bottom) matters in case of very
    small heights. }
  if ResizeHeight and IsTop then
    Vertical := vpTop
  else
  if ResizeHeight and IsBottom then
    Vertical := vpBottom
  else
  begin
    Vertical := vpMiddle;
    if IsTop or IsBottom then
      Hint := ResizeDisabledReason;
  end;

  if ResizeWidth and IsRight then
    Horizontal := hpRight
  else
  if ResizeWidth and IsLeft then
    Horizontal := hpLeft
  else
  begin
    Horizontal := hpMiddle;
    if IsLeft or IsRight then
      Hint := ResizeDisabledReason;
  end;

  if Hint <> '' then
    Hint := UI.Name + ':' + NL + Hint;

  Result := (Vertical <> vpMiddle) or (Horizontal <> hpMiddle);
end;

function TDesignFrame.TDesignerLayer.IsResizing(const UI: TCastleUserInterface;
  const Position: TVector2; out Horizontal: THorizontalPosition;
  out Vertical: TVerticalPosition): Boolean;
var
  Hint: String;
begin
  Result := IsResizing(UI, Position, Horizontal, Vertical, Hint);
end;

function TDesignFrame.TDesignerLayer.Press(
  const Event: TInputPressRelease): Boolean;

  procedure SetSelection(const NewComponent: TComponent; const ToggleSelection: Boolean);
  var
    NewComponentNode: TTreeNode;
    NewSelection: TList;
    I: Integer;
  begin
    if ToggleSelection then
    begin
      if Frame.TreeNodeMap.TryGetValue(NewComponent, NewComponentNode) then
      begin
        if NewComponentNode.Selected then
        begin
          { Unfortunately, unselecting by setting
              NewComponentNode.Selected := false
            doesn't work. }
          NewSelection := TList.Create;
          try
            for I := 0 to Frame.ControlsTree.SelectionCount - 1 do
              if NewComponentNode <> Frame.ControlsTree.Selections[I] then
                NewSelection.Add(Frame.ControlsTree.Selections[I]);
            Frame.ControlsTree.Select(NewSelection);
          finally FreeAndNil(NewSelection) end;
        end else
          NewComponentNode.Selected := not NewComponentNode.Selected;
      end else
        WritelnWarning('Cannot toggle selection of "%s" because it is not found in TreeNodeMap', [
          NewComponent.Name
        ]);
    end
    else
    begin
      { If NewComponent is already part of an active multi-selection (for example
        when clicking on the 3D gizmo attached to the primary selected transform),
        keep the multi-selection intact so the gizmo drags all selected objects. }
      if (NewComponent <> nil) and
         (Frame.ControlsTree.SelectionCount > 1) and
         Frame.TreeNodeMap.TryGetValue(NewComponent, NewComponentNode) and
         NewComponentNode.Selected then
        Exit;
      Frame.SelectedComponent := NewComponent;
    end;
  end;

var
  UI: TCastleUserInterface;
  BookmarkSlot: Integer;
  RayOrigin, RayDirection: TVector3;
begin
  Result := inherited Press(Event);
  if Result then Exit;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyF2) and
     (Event.ModifiersDown = [mkCtrl]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.ShowBatchRenameDialog;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyArrowLeft) and
     (Event.ModifiersDown = [mkAlt]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.NavigateSelectionHistoryBack;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyArrowRight) and
     (Event.ModifiersDown = [mkAlt]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.NavigateSelectionHistoryForward;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyPageUp) and
     (mkCtrl in Event.ModifiersDown) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.MoveSelectedInParentOrder(true, mkShift in Event.ModifiersDown);
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyPageDown) and
     (mkCtrl in Event.ModifiersDown) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.MoveSelectedInParentOrder(false, mkShift in Event.ModifiersDown);
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyEnd) then
  begin
    if (mkCtrl in Event.ModifiersDown) and (mkShift in Event.ModifiersDown) then
      Frame.ViewportProjectAlongView(mkAlt in Event.ModifiersDown)
    else
    if mkCtrl in Event.ModifiersDown then
      Frame.ViewportSnapToGrid
    else
    if (mkAlt in Event.ModifiersDown) or (mkShift in Event.ModifiersDown) then
      Frame.ViewportSnapToFloor(true)
    else
      Frame.ViewportSnapToFloor(false);
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyV) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [] then
    begin
      Frame.ViewportSnapToCursor(false, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkShift] then
    begin
      Frame.ViewportSnapToCursor(true, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ViewportSnapToCursor(false, true);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkShift, mkAlt] then
    begin
      Frame.ViewportSnapToCursor(true, true);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyL) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [] then
    begin
      Frame.ToggleSelectedLock;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.UnlockAll;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.AimSelectionAtPrimaryOrCursor;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeAlongLineDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.SelectLeafTransforms(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInCornuSpiralDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyX) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.SeparateOverlappingSelection(0.0, true);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowSpherifySelectionDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnBoysSurfaceDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyT) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ToggleTerrainBrushMode;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowProgressiveTransformDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectRotatedTransforms(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowTwistTaperSelectionDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnDiniSurfaceDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyY) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInStairsDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectOutlierTransforms(100.0);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInMobiusStripDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInBicornCurveDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyF) and
     (Event.ModifiersDown = [mkCtrl, mkShift]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    Frame.SelectTransformsInCameraFrustum;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyD) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.ShowArrayDuplicateDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowRadialDuplicateDialog;
      Exit(true);
    end else
    if (Event.ModifiersDown = [mkCtrl, mkAlt, mkShift]) and
       (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
    begin
      Frame.ShowSaddleDomeDeformSelectionDialog;
      Exit(true);
    end else
    if (Event.ModifiersDown = [mkAlt, mkShift]) and
       (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
    begin
      Frame.ShowArrangeInDiskDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyG) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowGridDuplicateDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInGearWheelDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInGridDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ResetSelectionTransformAttributes(true, false, false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyI) and
     (Event.ModifiersDown = [mkCtrl]) then
  begin
    Frame.InvertSelection;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyR) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.ShowReplaceComponentPalette;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ReverseSelectionOrder(false, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInSpirographDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnRomanSurfaceDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ResetSelectionTransformAttributes(false, true, false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyW) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInWaveDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectSoundAndTriggerTransforms(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInSphericalSpiralDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowWaveDeformSelectionDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyN) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.EditSelectedComponentNote;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectNonUniformlyScaledTransforms;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.NormalizeSelectionSizes(true);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.SelectGroupTransforms(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectDefaultNamedOrDeepComponents(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyZ) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInZigzagDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInCardioidOrHeartDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectDegenerateUserInterfaces(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyK) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectTransformsWithBehaviors(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInPolygonDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowShearSelectionDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnKleinBottleDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyF) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ToggleSelectedFavorite;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInLissajousDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeOnCubeFrameDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInFermatSpiralDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyB) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ShowBulkPropertyMatrixDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInCatenaryDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyI) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ProjectSelectionOntoLine(false, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectDuplicatePositionTransforms(false, 0.01);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.SelectDesignInstances(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectOverlappingUserInterfaces(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyJ) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectLightsAndCameras(0);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInSpiralVortexDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.SelectPrimitiveShapes(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowScherkDeformSelectionDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyS) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SwapSelectedTransforms;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowScatterDuplicateDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectUserInterfacesBySizingMode(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnSphereDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ResetSelectionTransformAttributes(false, false, true);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyA) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ShowSceneAssetStatisticsDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInArchDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowBendSelectionDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInCochleoidDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyU) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectEmptyTransforms;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnTorusDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeOnEllipsoidDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectUserInterfacesWithCustomStyle(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyP) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ToggleScatterBrushMode;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.TogglePilotTransform;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeAlongPathDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInParaboloidBowlDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInHippopedeDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyM) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [] then
    begin
      Frame.ViewportMeasureToCursor;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ClearViewportMeasurement;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.MatchSelectedTransformRotation(false, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ProjectSelectionOntoPlane(false, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.SnapSelectionToPrimaryBoundsSurface(true, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowGyroidDeformSelectionDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyC) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.CycleSelectedColorTag(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInCircleDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.CopyTransform;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnCatenoidDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyV) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.PasteComponentHere;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.PasteTransform(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.PasteTransform(true);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInConcentricRingsDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyQ) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInTorusKnotDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectTransformsWithMissingUrl(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInVivianiCurveDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowOctahedralDeformSelectionDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyO) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectOverlappingTransforms;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.CenterSelectionOriginOnChildren(false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInRoseCurveDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.SelectUserInterfacesOutsideParent(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyB) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.ShowSelectByAxisRangeDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.PushSelectionOutsidePrimaryBounds(true);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowBarrelPincushionSelectionDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyE) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectAtSameElevation(0.25);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInEllipseDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInSuperellipseDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnEnneperSurfaceDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and
     (Event.ModifiersDown = [mkAlt, mkShift]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.IsKey(keyEqual) or Event.IsKey(keyPlus) or Event.IsKey(keyNumpadPlus) then
    begin
      Frame.ScaleSelectionPositionsFromPivot(Vector3(1.25, 1.25, 1.25));
      Exit(true);
    end else
    if Event.IsKey(keyMinus) or Event.IsKey(keyNumpadMinus) then
    begin
      Frame.ScaleSelectionPositionsFromPivot(Vector3(0.8, 0.8, 0.8));
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.ScaleSelectionGroupAroundPivot(Vector3(1.25, 1.25, 1.25));
      Exit(true);
    end else
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.ScaleSelectionGroupAroundPivot(Vector3(0.8, 0.8, 0.8));
      Exit(true);
    end else
    if Event.IsKey(keyPeriod) then
    begin
      Frame.ScaleSelectionRadialDistanceXZ(1.25);
      Exit(true);
    end else
    if Event.IsKey(keyComma) then
    begin
      Frame.ScaleSelectionRadialDistanceXZ(0.8);
      Exit(true);
    end else
    if Event.IsKey(keySlash) then
    begin
      Frame.ProjectSelectionOntoSphereOrCylinder(false, false);
      Exit(true);
    end else
    if Event.IsKey(keyBackSlash) then
    begin
      Frame.ShowArrangeOnCylinderDialog;
      Exit(true);
    end else
    if Event.IsKey(keySemicolon) then
    begin
      Frame.ShowArrangeInPyramidDialog;
      Exit(true);
    end else
    if Event.IsKey(keyApostrophe) then
    begin
      Frame.ClampSelectionToPrimaryBounds(true);
      Exit(true);
    end else
    if Event.IsKey(keyBackQuote) then
    begin
      Frame.ShowArrangeOnConeDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and
     (Event.ModifiersDown = [mkCtrl, mkAlt]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.IsKey(keySemicolon) then
    begin
      Frame.ShowRippleSelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(keyApostrophe) then
    begin
      Frame.ShowArrangeInLemniscateDialog;
      Exit(true);
    end else
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.ShowArrangeInTorusHelixDialog;
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.SelectSceneMeshes(false);
      Exit(true);
    end else
    if Event.IsKey(keyComma) then
    begin
      Frame.ShowSquashStretchSelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(keyPeriod) then
    begin
      Frame.ShowArrangeInButterflyCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(keySlash) then
    begin
      Frame.ShowArrangeInClelieCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(keyBackSlash) then
    begin
      Frame.SelectUserInterfaceControls(false);
      Exit(true);
    end else
    if Event.IsKey(keyBackQuote) then
    begin
      Frame.ShowSwirlSelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(keyMinus) or Event.IsKey(keyNumpadMinus) then
    begin
      Frame.ShowArrangeInKnotCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(keyEqual) or Event.IsKey(keyPlus) or Event.IsKey(keyNumpadPlus) then
    begin
      Frame.ShowArrangeInGeodesicDomeDialog;
      Exit(true);
    end else
    if Event.IsKey(key0) then
    begin
      Frame.SelectUserInterfaceContainers(false);
      Exit(true);
    end else
    if Event.IsKey(key2) then
    begin
      Frame.ShowRadialFalloffSelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(key4) then
    begin
      Frame.ShowArrangeInCycloidDialog;
      Exit(true);
    end else
    if Event.IsKey(key6) then
    begin
      Frame.ShowArrangeOnHyperboloidDialog;
      Exit(true);
    end else
    if Event.IsKey(key8) then
    begin
      Frame.SelectUserInterfaceImagesAndLabels(false);
      Exit(true);
    end else
    if Event.IsKey(key5) then
    begin
      Frame.ShowCylindrifySelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(key9) then
    begin
      Frame.ShowArrangeInCassiniOvalDialog;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and
     (Event.ModifiersDown = [mkCtrl, mkAlt, mkShift]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.IsKey(keySemicolon) then
    begin
      Frame.SelectShadowCastersAndReceivers(false);
      Exit(true);
    end else
    if Event.IsKey(keyApostrophe) then
    begin
      Frame.ShowStereographicDeformSelectionDialog;
      Exit(true);
    end else
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.ShowArrangeOnCatalanSurfaceDialog;
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.ShowArrangeInCylindricalHarmonicDialog;
      Exit(true);
    end else
    if Event.IsKey(keyBackSlash) then
    begin
      Frame.SelectPhysicsMisconfigurations(false);
      Exit(true);
    end else
    if Event.IsKey(keyComma) then
    begin
      Frame.ShowArrangeOnDupinCyclideDialog;
      Exit(true);
    end else
    if Event.IsKey(keyPeriod) then
    begin
      Frame.ShowArrangeOnBourSurfaceDialog;
      Exit(true);
    end else
    if Event.IsKey(keySlash) then
    begin
      Frame.ShowArrangeInLimaconCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(keyMinus) or Event.IsKey(keyNumpadMinus) then
    begin
      Frame.SelectNegativeScaleTransforms(false);
      Exit(true);
    end else
    if Event.IsKey(keyEqual) or Event.IsKey(keyPlus) or Event.IsKey(keyNumpadPlus) then
    begin
      Frame.ShowArrangeOnHennebergSurfaceDialog;
      Exit(true);
    end else
    if Event.IsKey(keyBackQuote) then
    begin
      Frame.ShowArrangeOnSphericalEpicycloidDialog;
      Exit(true);
    end else
    if Event.IsKey(key1) then
    begin
      Frame.ShowArrangeInTalbotCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(key0) then
    begin
      Frame.SelectFractionalUserInterfaces(false);
      Exit(true);
    end else
    if Event.IsKey(key2) then
    begin
      Frame.ShowArrangeOnKuenSurfaceDialog;
      Exit(true);
    end else
    if Event.IsKey(key3) then
    begin
      Frame.ShowArrangeOnRichmondSurfaceDialog;
      Exit(true);
    end else
    if Event.IsKey(key4) then
    begin
      Frame.ShowArrangeInDevilsCurveDialog;
      Exit(true);
    end else
    if Event.IsKey(key5) then
    begin
      Frame.SelectMultiViewportCameras(false);
      Exit(true);
    end else
    if Event.IsKey(key6) then
    begin
      Frame.ShowArrangeOnPluckerConoidDialog;
      Exit(true);
    end else
    if Event.IsKey(key7) then
    begin
      Frame.ShowArrangeOnSuperellipsoidDialog;
      Exit(true);
    end else
    if Event.IsKey(key8) then
    begin
      Frame.ShowArrangeInGeronoLemniscateDialog;
      Exit(true);
    end else
    if Event.IsKey(key9) then
    begin
      Frame.SelectClippedAndMaskedUserInterfaces(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and (Event.EventType = itKey) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if (Event.Key = keyNumpad7) or ((Event.Key = key7) and (mkAlt in Event.ModifiersDown)) then
    begin
      if mkCtrl in Event.ModifiersDown then
        Frame.ViewportViewAxis(Vector3(0, 1, 0), Vector3(0, 0, 1))
      else
        Frame.ViewportViewAxis(Vector3(0, -1, 0), Vector3(0, 0, -1));
      Exit(true);
    end else
    if (Event.Key = keyNumpad1) or ((Event.Key = key1) and (mkAlt in Event.ModifiersDown)) then
    begin
      if mkCtrl in Event.ModifiersDown then
        Frame.ViewportViewAxis(Vector3(0, 0, 1), Vector3(0, 1, 0))
      else
        Frame.ViewportViewAxis(Vector3(0, 0, -1), Vector3(0, 1, 0));
      Exit(true);
    end else
    if (Event.Key = keyNumpad3) or ((Event.Key = key3) and (mkAlt in Event.ModifiersDown)) then
    begin
      if mkCtrl in Event.ModifiersDown then
        Frame.ViewportViewAxis(Vector3(1, 0, 0), Vector3(0, 1, 0))
      else
        Frame.ViewportViewAxis(Vector3(-1, 0, 0), Vector3(0, 1, 0));
      Exit(true);
    end else
    if (Event.Key = keyNumpad5) or ((Event.Key = key5) and (Event.ModifiersDown = [mkAlt])) then
    begin
      Frame.ViewportToggleProjection;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and (Event.EventType = itKey) and
     (Event.Key in [key0..key9]) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    BookmarkSlot := Ord(Event.Key) - Ord(key0);
    if Event.ModifiersDown = [mkCtrl] then
    begin
      Frame.SaveCameraBookmark(BookmarkSlot);
      Exit(true);
    end else
    if (Event.ModifiersDown = []) and Frame.FCameraBookmarks[BookmarkSlot].Valid then
    begin
      Frame.RecallCameraBookmark(BookmarkSlot);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SaveSelectionSet(BookmarkSlot);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkShift] then
    begin
      Frame.RecallSelectionSet(BookmarkSlot, false);
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.RecallSelectionSet(BookmarkSlot, true);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyH) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.ModifiersDown = [] then
    begin
      Frame.ToggleSelectedVisibility;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkShift] then
    begin
      Frame.IsolateSelected;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt] then
    begin
      Frame.ShowAllHidden;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkAlt, mkShift] then
    begin
      Frame.ShowArrangeInHelixDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt] then
    begin
      Frame.ShowArrangeInHexGridDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkAlt, mkShift] then
    begin
      Frame.ShowArrangeOnHelicoidDialog;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.SelectHiddenComponents(false);
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyG) then
  begin
    if Event.ModifiersDown = [mkCtrl] then
    begin
      Frame.GroupSelectedTransforms;
      Exit(true);
    end else
    if Event.ModifiersDown = [mkCtrl, mkShift] then
    begin
      Frame.UngroupSelectedTransforms;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and Event.IsKey(keyBackQuote) and
     (Event.ModifiersDown = [mkCtrl]) then
  begin
    Frame.ToggleCoordSpace;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and (Event.ModifiersDown = []) then
  begin
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.AdjustCameraSpeed(1.0 / 1.5);
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.AdjustCameraSpeed(1.5);
      Exit(true);
    end else
    if Event.IsKey(keySpace) and
       (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
    begin
      Frame.CycleGizmoMode;
      Exit(true);
    end;
  end;

  if (Frame.Mode <> moInteract) and (Event.ModifiersDown = [mkAlt]) then
  begin
    if Event.IsKey(keyMinus) or Event.IsKey(keyNumpadMinus) then
    begin
      Frame.AdjustGizmoSizeScale(0.8);
      Exit(true);
    end else
    if Event.IsKey(keyEqual) or Event.IsKey(keyPlus) or Event.IsKey(keyNumpadPlus) then
    begin
      Frame.AdjustGizmoSizeScale(1.25);
      Exit(true);
    end;
  end;

  if Event.IsKey(keyP) and (Event.ModifiersDown = [mkCtrl]) then
  begin
    Frame.ShowQuickAddPalette;
    Exit(true);
  end;

  if Frame.FTerrainBrushActive and (Frame.Mode <> moInteract) and
     (Event.EventType = itKey) and (Event.ModifiersDown = []) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.AdjustTerrainBrushRadius(0.8);
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.AdjustTerrainBrushRadius(1.25);
      Exit(true);
    end else
    if Event.Key in [key1..key8] then
    begin
      Frame.SelectTerrainBrushTool(TTerrainEditorBrushTool(Ord(Event.Key) - Ord(key1)));
      Exit(true);
    end;
  end;

  if Frame.FScatterBrushActive and (Frame.Mode <> moInteract) and
     (Event.EventType = itKey) and (Event.ModifiersDown = []) and
     (not (buttonRight in Frame.CastleControl.Container.MousePressed)) then
  begin
    if Event.IsKey(keyLeftBracket) then
    begin
      Frame.AdjustScatterBrushRadius(0.8);
      Exit(true);
    end else
    if Event.IsKey(keyRightBracket) then
    begin
      Frame.AdjustScatterBrushRadius(1.25);
      Exit(true);
    end else
    if Event.IsKey(key1) then
    begin
      Frame.SelectScatterBrushTool(sebtPaint);
      Exit(true);
    end else
    if Event.IsKey(key2) then
    begin
      Frame.SelectScatterBrushTool(sebtErase);
      Exit(true);
    end;
  end;

  { Avoid handling mouse events over CameraPreview, to avoid messing with clicking
    on CameraPreview buttons, and using gizmos in CameraPreview viewport. }
  if Frame.CameraPreview.UiRoot.Exists and
     Frame.CameraPreview.UiRoot.RenderRectWithBorder.Contains(Event.Position) then
    Exit;

  if Frame.FTerrainBrushActive and (Frame.Mode <> moInteract) and
     Event.IsMouseButton(buttonLeft) then
  begin
    if (Frame.CurrentViewport <> nil) and (Frame.ActiveBrushTerrain <> nil) then
    begin
      Frame.CurrentViewport.PositionToRay(Event.Position, true, RayOrigin, RayDirection);
      if Frame.ActiveBrushTerrain.RayCastWorld(RayOrigin, RayDirection, Frame.FTerrainBrushHoverWorld) then
      begin
        Frame.FTerrainBrushHasHover := true;
        Frame.FTerrainFlattenTargetY := Frame.FTerrainBrushHoverWorld.Y;
        Frame.FTerrainBrushMouseDown := true;
        Frame.FTerrainBrushLastStampWorld := Frame.FTerrainBrushHoverWorld;
        Frame.ApplyTerrainBrushAtWorldPoint(Frame.FTerrainBrushHoverWorld, Event.ModifiersDown);
        Frame.ModifiedOutsideObjectInspector('Terrain Brush Stroke', ucHigh, true);
        Exit(true);
      end;
    end;
  end;

  if Frame.FScatterBrushActive and (Frame.Mode <> moInteract) and
     Event.IsMouseButton(buttonLeft) then
  begin
    if Frame.CurrentViewport <> nil then
    begin
      Frame.CurrentViewport.PositionToRay(Event.Position, true, RayOrigin, RayDirection);
      if Frame.RayCastScatterBrushSurface(RayOrigin, RayDirection,
           Frame.FScatterBrushHoverWorld, Frame.FScatterBrushHoverNormal) then
      begin
        Frame.FScatterBrushHasHover := true;
        Frame.FScatterBrushMouseDown := true;
        Frame.FScatterStrokeMutated := false;
        Frame.FScatterBrushLastStampWorld := Frame.FScatterBrushHoverWorld;
        if Frame.ApplyScatterBrushAtWorldPoint(Frame.FScatterBrushHoverWorld, Event.ModifiersDown) then
        begin
          Frame.FScatterStrokeMutated := true;
          Frame.ModifiedOutsideObjectInspector('PCG Scatter Brush Stroke', ucHigh, true);
        end;
        Exit(true);
      end;
    end;
  end;

  if Event.IsMouseButton(buttonLeft) then
  begin
    { Below we will always calculate correct UiDraggingMode }
    UiDraggingMode := dmNone;
    MarqueeActive := false;

    if Frame.Mode <> moInteract then
    begin
      if [mkCtrl, mkAlt] <= Event.ModifiersDown then
      begin
        UiDraggingMode := dmMarquee;
        MarqueeStartPos := Event.Position;
        MarqueeCurrentPos := Event.Position;
        Exit(true);
      end;

      { Calculate Frame.SelectedComponent.
        Without shift pressed, we select before moving/resizing.
        With shift pressed we don't change selection.
        This allows to change the component without changing the selected component. }
      if (not (mkShift in Event.ModifiersDown)) then
      begin
        SetSelection(HoverComponent(Event.Position), mkCtrl in Event.ModifiersDown);
      end;

      if Frame.Mode = moSelect then
      begin
        UiDraggingMode := dmMarquee;
        MarqueeStartPos := Event.Position;
        MarqueeCurrentPos := Event.Position;
        Exit(true);
      end else
      begin
        UI := Frame.SelectedUserInterface;
        if (UI <> nil) and (not Frame.IsComponentLocked(UI)) then
        begin
          if IsResizing(UI, Event.Position, ResizingHorizontal, ResizingVertical) then
            UiDraggingMode := dmResize
          else
            UiDraggingMode := dmTranslate;

          { Note: No need for this Exit(true) when UI = nil.
            In particular if we selected TCastleTransform, we should not do Exit(true),
            to allow gizmos to start dragging. }
          Exit(true);
        end;
      end;

      UiPendingMove := TVector2.Zero;
    end;
  end;
end;

function TDesignFrame.TDesignerLayer.Release(const Event: TInputPressRelease): Boolean;
var
  Sel: TComponent;
  MarqueeRect: TFloatRectangle;
begin
  Result := inherited Press(Event);
  if Result then Exit;

  { Avoid handling mouse events over CameraPreview, to avoid messing with clicking
    on CameraPreview buttons, and using gizmos in CameraPreview viewport. }
  if Frame.CameraPreview.UiRoot.Exists and
     Frame.CameraPreview.UiRoot.RenderRectWithBorder.Contains(Event.Position) then
    Exit;

  if Event.IsMouseButton(buttonLeft) then
  begin
    if Frame.FTerrainBrushMouseDown then
    begin
      Frame.FTerrainBrushMouseDown := false;
      if Frame.ActiveBrushTerrain <> nil then
        Frame.FlushTerrainBrushStrokePersistence(Frame.ActiveBrushTerrain);
      if Frame.UndoSystem.ScheduleRecordUndoOnRelease then
      begin
        if Frame.ActiveBrushTerrain <> nil then
          Frame.RecordUndo('Terrain Brush Stroke on ' + Frame.ActiveBrushTerrain.Name, ucHigh)
        else
          Frame.RecordUndo('Terrain Brush Stroke', ucHigh);
      end;
      Frame.UpdateSelectedControl;
      Exit(true);
    end;

    if Frame.FScatterBrushMouseDown then
    begin
      Frame.FScatterBrushMouseDown := false;
      if Frame.FScatterStrokeMutated then
      begin
        Frame.UpdateDesign;
        Frame.UpdateScatterBrushToolbarUI;
      end;
      if Frame.UndoSystem.ScheduleRecordUndoOnRelease then
        Frame.RecordUndo('PCG Scatter Brush Stroke', ucHigh);
      Frame.FScatterStrokeMutated := false;
      Exit(true);
    end;

    if (UiDraggingMode = dmMarquee) and MarqueeActive then
    begin
      MarqueeRect := FloatRectangle(
        Min(MarqueeStartPos.X, MarqueeCurrentPos.X),
        Min(MarqueeStartPos.Y, MarqueeCurrentPos.Y),
        Abs(MarqueeCurrentPos.X - MarqueeStartPos.X),
        Abs(MarqueeCurrentPos.Y - MarqueeStartPos.Y));
      SelectComponentsInMarquee(MarqueeRect, mkShift in Event.ModifiersDown);
      UiDraggingMode := dmNone;
      MarqueeActive := false;
      Exit(true);
    end;

    UiDraggingMode := dmNone;
    MarqueeActive := false;

    { Note, that we may want to have better comment message here }
    if Frame.UndoSystem.ScheduleRecordUndoOnRelease then
    begin
      Sel := Frame.GetSelectedComponent;
      if Sel <> nil then
        Frame.RecordUndo('Drag''n''drop ' + Sel.Name, ucHigh)
      else
        Frame.RecordUndo('Drag''n''drop', ucHigh);
    end;
  end;
end;

function TDesignFrame.TDesignerLayer.Motion(const Event: TInputMotion): Boolean;

  { Grow the rectangle from the appropriate sides, following
    ResizingHorizontal/Vertical field values. }
  function ResizeRect(const R: TFloatRectangle; const Move: TVector2): TFloatRectangle;
  begin
    Result := R;
    case ResizingHorizontal of
      hpLeft : Result := Result.GrowLeft(-Move.X);
      hpRight: Result := Result.GrowRight(Move.X);
      else ;
    end;
    case ResizingVertical of
      vpBottom: Result := Result.GrowBottom(-Move.Y);
      vpTop   : Result := Result.GrowTop(Move.Y);
      else ;
    end;
  end;

  function DragAllowed(const UI: TCastleUserInterface; const Move: TVector2): Boolean;
  var
    CurrentRect, ResultingRect, ParentR: TFloatRectangle;
    ScaledMove: TVector2;
  begin
    CurrentRect := UI.RenderRectWithBorder;
    ScaledMove := Move * UI.UIScale;
    case UiDraggingMode of
      dmTranslate: ResultingRect := CurrentRect.Translate(ScaledMove);
      dmResize   : ResultingRect := ResizeRect(CurrentRect, ScaledMove);
    end;
    { Expand ParentR by 0.5 px to avoid IEEE-754 ULP rounding rejections when a
      control is anchored flush to the top-right/bottom-right border of its parent
      and resized by dragging the opposite (left/bottom) border. }
    ParentR := ParentRenderRect(UI).Grow(0.5);
    if not ParentR.Contains(CurrentRect) then
      Exit(true);
    if UiDraggingMode = dmResize then
    begin
      Result := true;
      if (ResizingHorizontal = hpLeft) and (ResultingRect.Left < ParentR.Left) then
        Result := false;
      if (ResizingHorizontal = hpRight) and (ResultingRect.Right > ParentR.Right) then
        Result := false;
      if (ResizingVertical = vpBottom) and (ResultingRect.Bottom < ParentR.Bottom) then
        Result := false;
      if (ResizingVertical = vpTop) and (ResultingRect.Top > ParentR.Top) then
        Result := false;
    end else
      Result := ParentR.Contains(ResultingRect);
  end;

  procedure ApplyDrag(const UI: TCastleUserInterface; X, Y: Single);
  const
    MinWidth  = 10;
    MinHeight = 10;
  begin
    if not DragAllowed(UI, Vector2(X, Y)) then Exit;
    case UiDraggingMode of
      dmTranslate:
        begin
          UI.Translation := UI.Translation + Vector2(X, Y);
        end;
      dmResize:
        begin
          case ResizingHorizontal of
            hpLeft:
              begin
                // do not allow to set UI.Width < MinWidth, by limiting X
                if UI.Width - X < MinWidth then
                  X := UI.Width - MinWidth;
                UI.Width := UI.Width - X;

                case UI.HorizontalAnchorSelf of
                  hpLeft  : UI.Translation := UI.Translation + Vector2(X, 0);
                  hpMiddle: UI.Translation := UI.Translation + Vector2(X / 2, 0);
                  //hpRight : UI.Translation := no need to change
                  else ;
                end;
              end;
            hpRight:
              begin
                // do not allow to set UI.Width < MinWidth, by limiting X
                if UI.Width + X < MinWidth then
                  X := MinWidth - UI.Width;
                UI.Width := UI.Width + X;

                case UI.HorizontalAnchorSelf of
                  // hpLeft  : UI.Translation := no need to change
                  hpMiddle: UI.Translation := UI.Translation + Vector2(X / 2, 0);
                  hpRight : UI.Translation := UI.Translation + Vector2(X, 0);
                  else ;
                end;
              end;
          end;
          case ResizingVertical of
            vpBottom:
              begin
                // do not allow to set UI.Height < MinHeight, by limiting Y
                if UI.Height - Y < MinHeight then
                  Y := UI.Height - MinHeight;
                UI.Height := UI.Height - Y;

                case UI.VerticalAnchorSelf of
                  vpBottom: UI.Translation := UI.Translation + Vector2(0, Y);
                  vpMiddle: UI.Translation := UI.Translation + Vector2(0, Y / 2);
                  //vpTop : UI.Translation := no need to change
                end;
              end;
            vpTop:
              begin
                // do not allow to set UI.Height < MinHeight, by limiting Y
                if UI.Height + Y < MinHeight then
                  Y := MinHeight - UI.Height;
                UI.Height := UI.Height + Y;

                case UI.VerticalAnchorSelf of
                  //vpBottom: UI.Translation := no need to change
                  vpMiddle: UI.Translation := UI.Translation + Vector2(0, Y / 2);
                  vpTop   : UI.Translation := UI.Translation + Vector2(0, Y);
                end;
              end;
          end;
        end;
      else ;
    end;

    { We pass UndoOnRelease = true to defer recording Undo until Release is called
      to avoid recording Undo on every user Motion event.
      In this case UndoComment and UndoPriority do not matter,
      they will be replaced by appropriate values on Release. }
    Frame.ModifiedOutsideObjectInspector('', ucLow, true); // UndoComment doesn't matter here
  end;

  function ResizingCursor(const H: THorizontalPosition;
    const V: TVerticalPosition): TMouseCursor;
  begin
    case H of
      hpLeft:
        case V of
          vpBottom: Result := mcResizeBottomLeft;
          vpMiddle: Result := mcResizeLeft;
          vpTop   : Result := mcResizeTopLeft;
        end;
      hpMiddle:
        case V of
          vpBottom: Result := mcResizeBottom;
          vpMiddle: raise EInternalError.Create('No resizing, cannot determine cursor');
          vpTop   : Result := mcResizeTop;
        end;
      hpRight:
        case V of
          vpBottom: Result := mcResizeBottomRight;
          vpMiddle: Result := mcResizeRight;
          vpTop   : Result := mcResizeTopRight;
        end;
    end;
  end;

  procedure UpdateCursor;
  var
    WouldResizeHorizontal: THorizontalPosition;
    WouldResizeVertical: TVerticalPosition;
    NewCursor: TMouseCursor;
    Hint: String;
    HoverC: TCastleComponent;
  begin
    Hint := '';
    if Frame.Mode = moInteract then
      NewCursor := mcDefault
    else
    case UiDraggingMode of
      dmNone:
        begin
          // calculate cursor based on what would happen if you Press
          HoverC := HoverComponent(Event.Position);
          if HoverC is TCastleUserInterface then
          begin
            if IsResizing(HoverC as TCastleUserInterface, Event.Position,
              WouldResizeHorizontal, WouldResizeVertical, Hint) then
            begin
              NewCursor := ResizingCursor(
                WouldResizeHorizontal, WouldResizeVertical);
            end else
              NewCursor := mcHand;
          end else
            NewCursor := mcDefault;
        end;
      dmTranslate:
        NewCursor := mcHand;
      dmResize:
        NewCursor := ResizingCursor(ResizingHorizontal, ResizingVertical);
      dmMarquee:
        NewCursor := mcDefault;
    end;
    Frame.CastleControl.Container.OverrideCursor := NewCursor;
    Frame.CastleControl.Hint := Hint;
    Frame.CastleControl.ShowHint := Hint <> '';
  end;

  procedure UpdateHoverComponent;
  var
    HoverC: TCastleComponent;
  begin
    if Frame.Mode <> moInteract then
    begin
      HoverC := HoverComponent(Event.Position); // may also return nil
      if HoverC is TCastleTransform then
        Frame.TransformHover.Current := TCastleTransform(HoverC)
      else
        Frame.TransformHover.Current := nil;
    end else
      Frame.TransformHover.Current := nil;
  end;

  { Determine whether dragging (translating/resizing) UI in the viewport should
    instead manipulate UI.Parent (recursively). This happens when:
    - UI has EffectiveFullSize (its bounds are locked to its parent),
    - UI.Parent uses AutoSizeToChildren on this single child at (0, 0),
    - UI is being translated inside a TCastlePackedGroup (TCastleHorizontalGroup /
      TCastleVerticalGroup) which auto-arranges children positions, or
    - UI is an internal transient ScrollArea inside TCastleScrollViewCustom. }
  function ShouldDelegateUiDragToParent(const AUI: TCastleUserInterface;
    const ADragMode: TUiDraggingMode): Boolean;
  begin
    Result := false;
    if (AUI = nil) or (AUI.Parent = nil) then
      Exit;

    if (ADragMode in [dmResize, dmTranslate]) and AUI.EffectiveFullSize then
      Exit(true);

    if (ADragMode in [dmResize, dmTranslate]) and
       AUI.Parent.AutoSizeToChildren and
       (AUI.Parent.ControlsCount = 1) and
       {$warnings off} // looking at deprecated Left, Bottom to keep them working
       (AUI.Left = 0) and
       (AUI.Bottom = 0) and
       {$warnings on}
       TVector2.PerfectlyEquals(AUI.Translation, TVector2.Zero) then
      Exit(true);

    if (ADragMode = dmTranslate) and
       ( (AUI.Parent is TCastlePackedGroup) or
         ((csTransient in AUI.ComponentStyle) and (AUI.Parent is TCastleScrollViewCustom)) ) then
      Exit(true);
  end;

  procedure ChangeDraggedUI(var UI: TCastleUserInterface);
  begin
    while ShouldDelegateUiDragToParent(UI, UiDraggingMode) do
      UI := UI.Parent;
  end;

var
  UI: TCastleUserInterface;
  Move: TVector2;
  Snap, StepX, StepY, TargetVal, SnapDeltaX, SnapDeltaY: Single;
  BrushTerrain: TCastleTerrain;
  RayOrigin, RayDirection, HitWorld, HitNorm: TVector3;
begin
  Result := inherited Motion(Event);
  if Result then Exit;

  { Avoid handling mouse events over CameraPreview, to avoid messing with clicking
    on CameraPreview buttons, and using gizmos in CameraPreview viewport. }
  if Frame.CameraPreview.UiRoot.Exists and
     Frame.CameraPreview.UiRoot.RenderRectWithBorder.Contains(Event.Position) then
    Exit;

  { in case user released mouse button, but the event didn't reach us for some reason
    (maybe can happen e.g. if you Alt+Tab during dragging?),
    reset UiDraggingMode. }
  if Frame.FTerrainBrushActive and (Frame.Mode <> moInteract) then
  begin
    if Frame.FTerrainBrushMouseDown and (not (buttonLeft in Event.Pressed)) then
    begin
      Frame.FTerrainBrushMouseDown := false;
      BrushTerrain := Frame.ActiveBrushTerrain;
      if BrushTerrain <> nil then
        Frame.FlushTerrainBrushStrokePersistence(BrushTerrain);
      if Frame.UndoSystem.ScheduleRecordUndoOnRelease then
        Frame.RecordUndo('Terrain Brush Stroke', ucHigh);
    end;

    BrushTerrain := Frame.ActiveBrushTerrain;
    if (Frame.CurrentViewport <> nil) and (BrushTerrain <> nil) then
    begin
      Frame.CurrentViewport.PositionToRay(Event.Position, true, RayOrigin, RayDirection);
      Frame.FTerrainBrushHasHover := BrushTerrain.RayCastWorld(RayOrigin, RayDirection, HitWorld);
      if Frame.FTerrainBrushHasHover then
      begin
        Frame.FTerrainBrushHoverWorld := HitWorld;
        if Frame.FTerrainBrushMouseDown and (buttonLeft in Event.Pressed) then
        begin
          if PointsDistance(HitWorld, Frame.FTerrainBrushLastStampWorld) >=
             Max(0.15, Frame.FTerrainBrushRadius * 0.12) then
          begin
            Frame.FTerrainBrushLastStampWorld := HitWorld;
            Frame.ApplyTerrainBrushAtWorldPoint(HitWorld, ModifiersDown(Container.Pressed));
            Frame.ModifiedOutsideObjectInspector('Terrain Brush Stroke', ucHigh, true);
          end;
          Exit(true);
        end;
      end;
    end else
      Frame.FTerrainBrushHasHover := false;
  end else
    Frame.FTerrainBrushHasHover := false;

  if Frame.FScatterBrushActive and (Frame.Mode <> moInteract) then
  begin
    if Frame.FScatterBrushMouseDown and (not (buttonLeft in Event.Pressed)) then
    begin
      Frame.FScatterBrushMouseDown := false;
      if Frame.FScatterStrokeMutated then
      begin
        Frame.UpdateDesign;
        Frame.UpdateScatterBrushToolbarUI;
      end;
      if Frame.UndoSystem.ScheduleRecordUndoOnRelease then
        Frame.RecordUndo('PCG Scatter Brush Stroke', ucHigh);
      Frame.FScatterStrokeMutated := false;
    end;

    if Frame.CurrentViewport <> nil then
    begin
      Frame.CurrentViewport.PositionToRay(Event.Position, true, RayOrigin, RayDirection);
      Frame.FScatterBrushHasHover := Frame.RayCastScatterBrushSurface(
        RayOrigin, RayDirection, HitWorld, HitNorm);
      if Frame.FScatterBrushHasHover then
      begin
        Frame.FScatterBrushHoverWorld := HitWorld;
        Frame.FScatterBrushHoverNormal := HitNorm;
        if Frame.FScatterBrushMouseDown and (buttonLeft in Event.Pressed) then
        begin
          if PointsDistance(HitWorld, Frame.FScatterBrushLastStampWorld) >=
             Max(0.5, Frame.FScatterSettings.Radius * 0.30) then
          begin
            Frame.FScatterBrushLastStampWorld := HitWorld;
            if Frame.ApplyScatterBrushAtWorldPoint(HitWorld, ModifiersDown(Container.Pressed)) then
            begin
              Frame.FScatterStrokeMutated := true;
              Frame.ModifiedOutsideObjectInspector('PCG Scatter Brush Stroke', ucHigh, true);
            end;
          end;
          Exit(true);
        end;
      end;
    end else
      Frame.FScatterBrushHasHover := false;
  end else
    Frame.FScatterBrushHasHover := false;

  if (UiDraggingMode <> dmNone) and
     (not (buttonLeft in Event.Pressed)) then
  begin
    UiDraggingMode := dmNone;
    MarqueeActive := false;
  end;

  if (Frame.Mode <> moInteract) and
     (UiDraggingMode = dmMarquee) then
  begin
    MarqueeCurrentPos := Event.Position;
    if PointsDistance(MarqueeStartPos, MarqueeCurrentPos) >= 4 then
      MarqueeActive := true;
    Exit(true);
  end;

  if (Frame.Mode <> moInteract) and
     (UiDraggingMode <> dmNone) then
  begin
    UI := Frame.SelectedUserInterface;
    if (UI <> nil) and (not Frame.IsComponentLocked(UI)) then
    begin
      ChangeDraggedUI(UI);
      if Frame.IsComponentLocked(UI) then
        Exit(true);

      Move := (Event.Position - Event.OldPosition) / UI.UIScale;

      Snap := Frame.SpinEditSnap.Value;
      if Snap <> 0 then
      begin
        UiPendingMove += Move;
        while Abs(UiPendingMove.X) >= Snap do
        begin
          StepX := Sign(UiPendingMove.X) * Snap;
          SnapDeltaX := StepX;
          { By default, snap resulting Translation.X / Width to exact multiples of Snap
            (invisible grid); hold Shift for relative step increments. }
          if not Frame.CastleControl.Container.Pressed[keyShift] then
          begin
            if UiDraggingMode = dmTranslate then
            begin
              TargetVal := Round((UI.Translation.X + StepX) / Snap) * Snap;
              SnapDeltaX := TargetVal - UI.Translation.X;
            end else
            if UiDraggingMode = dmResize then
            begin
              case ResizingHorizontal of
                hpRight:
                  begin
                    TargetVal := Round((UI.Width + StepX) / Snap) * Snap;
                    SnapDeltaX := TargetVal - UI.Width;
                  end;
                hpLeft:
                  begin
                    TargetVal := Round((UI.Width - StepX) / Snap) * Snap;
                    SnapDeltaX := UI.Width - TargetVal;
                  end;
                else ;
              end;
            end;
          end;
          ApplyDrag(UI, SnapDeltaX, 0);
          UiPendingMove.X := UiPendingMove.X - StepX;
        end;
        while Abs(UiPendingMove.Y) >= Snap do
        begin
          StepY := Sign(UiPendingMove.Y) * Snap;
          SnapDeltaY := StepY;
          if not Frame.CastleControl.Container.Pressed[keyShift] then
          begin
            if UiDraggingMode = dmTranslate then
            begin
              TargetVal := Round((UI.Translation.Y + StepY) / Snap) * Snap;
              SnapDeltaY := TargetVal - UI.Translation.Y;
            end else
            if UiDraggingMode = dmResize then
            begin
              case ResizingVertical of
                vpTop:
                  begin
                    TargetVal := Round((UI.Height + StepY) / Snap) * Snap;
                    SnapDeltaY := TargetVal - UI.Height;
                  end;
                vpBottom:
                  begin
                    TargetVal := Round((UI.Height - StepY) / Snap) * Snap;
                    SnapDeltaY := UI.Height - TargetVal;
                  end;
                else ;
              end;
            end;
          end;
          ApplyDrag(UI, 0, SnapDeltaY);
          UiPendingMove.Y := UiPendingMove.Y - StepY;
        end;
      end else
      begin
        ApplyDrag(UI, Move.X, Move.Y);
      end;

      Exit(true);
    end;
  end;

  { Note: We do this regardless if some TCastleWalkNavigationDesign
    now uses mouse look (so user right-clicked on some viewport).
    When mouse look is used, it overrides cursor by Container.FInternalOverrideCursor,
    which takes precedence over Container.OverrideCursor so we don't need
    to worry about it. }
  UpdateCursor;

  UpdateHoverComponent;
end;

procedure TDesignFrame.TDesignerLayer.Render;

  procedure RenderTerrainBrushOverlay(const AVp: TCastleViewport;
    const ATerrain: TCastleTerrain);
  const
    RingSegments = 32;
  var
    RingOuter, RingInner: array [0..RingSegments] of TVector2;
    OuterCount, InnerCount, Seg: Integer;
    Angle, S, C, Rad: Single;
    CamP, CamD, CamU, LocalCenter, LocalPt, WorldPt: TVector3;
    RingColor, InnerColor: TCastleColor;
    CenterScreen: TVector2;
  begin
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    case Frame.FTerrainBrushTool of
      tebtRaise:   RingColor := Vector4(0.20, 1.00, 0.55, 0.95);
      tebtLower:   RingColor := Vector4(1.00, 0.45, 0.25, 0.95);
      tebtSmooth:  RingColor := Vector4(0.35, 0.80, 1.00, 0.95);
      tebtFlatten: RingColor := Vector4(1.00, 0.85, 0.20, 0.95);
      tebtSplat1:  RingColor := Vector4(1.00, 0.25, 0.25, 0.95);
      tebtSplat2:  RingColor := Vector4(0.25, 1.00, 0.35, 0.95);
      tebtSplat3:  RingColor := Vector4(0.30, 0.55, 1.00, 0.95);
      tebtSplat4:  RingColor := Vector4(0.95, 0.35, 1.00, 0.95);
    end;
    InnerColor := Vector4(RingColor.X, RingColor.Y, RingColor.Z, 0.45);

    if ATerrain.HasWorldTransform then
      LocalCenter := ATerrain.WorldToLocal(Frame.FTerrainBrushHoverWorld)
    else
      LocalCenter := Frame.FTerrainBrushHoverWorld - ATerrain.Translation;
    Rad := Max(0.1, Frame.FTerrainBrushRadius);

    OuterCount := 0;
    InnerCount := 0;
    for Seg := 0 to RingSegments do
    begin
      Angle := (Seg / RingSegments) * 2.0 * Pi;
      SinCos(Angle, S, C);

      LocalPt := Vector3(LocalCenter.X + C * Rad, 0, LocalCenter.Z + S * Rad);
      LocalPt.Y := ATerrain.SampleHeightAtLocalXZ(LocalPt.X, LocalPt.Z) + 0.08;
      if ATerrain.HasWorldTransform then
        WorldPt := ATerrain.LocalToWorld(LocalPt)
      else
        WorldPt := LocalPt + ATerrain.Translation;
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         (TVector3.DotProduct(WorldPt - CamP, CamD) > 0.05) then
      begin
        RingOuter[OuterCount] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(WorldPt));
        Inc(OuterCount);
      end;

      LocalPt := Vector3(LocalCenter.X + C * Rad * 0.5, 0, LocalCenter.Z + S * Rad * 0.5);
      LocalPt.Y := ATerrain.SampleHeightAtLocalXZ(LocalPt.X, LocalPt.Z) + 0.08;
      if ATerrain.HasWorldTransform then
        WorldPt := ATerrain.LocalToWorld(LocalPt)
      else
        WorldPt := LocalPt + ATerrain.Translation;
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         (TVector3.DotProduct(WorldPt - CamP, CamD) > 0.05) then
      begin
        RingInner[InnerCount] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(WorldPt));
        Inc(InnerCount);
      end;
    end;

    if OuterCount >= 2 then
      DrawPrimitive2D(pmLineStrip, Slice(RingOuter, OuterCount), RingColor,
        bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
    if InnerCount >= 2 then
      DrawPrimitive2D(pmLineStrip, Slice(RingInner, InnerCount), InnerColor,
        bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.0);

    if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
       (TVector3.DotProduct(Frame.FTerrainBrushHoverWorld - CamP, CamD) > 0.05) then
    begin
      CenterScreen := AVp.LocalToContainerPosition(
        AVp.PositionFromWorld(Frame.FTerrainBrushHoverWorld));
      DrawRectangle(FloatRectangle(CenterScreen.X - 3, CenterScreen.Y - 3, 6, 6), RingColor);
    end;
  end;

  procedure RenderScatterBrushOverlay(const AVp: TCastleViewport);
  const
    RingSegments = 32;
  var
    RingOuter, RingInner: array [0..RingSegments] of TVector2;
    NormalTick: array [0..1] of TVector2;
    OuterCount, InnerCount, Seg: Integer;
    Angle, S, C, Rad, InnerRad: Single;
    CamP, CamD, CamU, Nrm, TanA, TanB, WorldPt, TipWorld: TVector3;
    RingColor, InnerColor: TCastleColor;
    IsErase: Boolean;
  begin
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    IsErase := (Frame.FScatterBrushTool = sebtErase) xor (mkCtrl in ModifiersDown(Container.Pressed));
    if IsErase then
      RingColor := Vector4(1.00, 0.35, 0.30, 0.95)
    else
      RingColor := Vector4(0.25, 0.95, 0.45, 0.95);
    InnerColor := Vector4(0.35, 0.85, 1.00, 0.65);

    Nrm := Frame.FScatterBrushHoverNormal;
    if Nrm.IsZero then
      Nrm := Vector3(0, 1, 0)
    else
      Nrm := Nrm.Normalize;
    TanA := AnyOrthogonalVector(Nrm).Normalize;
    TanB := TVector3.CrossProduct(Nrm, TanA).Normalize;

    Rad := Max(0.1, Frame.FScatterSettings.Radius);
    InnerRad := Clamped(Frame.FScatterSettings.MinSpacing, 0.05, Rad);
    OuterCount := 0;
    InnerCount := 0;
    for Seg := 0 to RingSegments do
    begin
      Angle := (Seg / RingSegments) * 2.0 * Pi;
      SinCos(Angle, S, C);

      WorldPt := Frame.FScatterBrushHoverWorld + Nrm * 0.06 +
        TanA * (C * Rad) + TanB * (S * Rad);
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         (TVector3.DotProduct(WorldPt - CamP, CamD) > 0.05) then
      begin
        RingOuter[OuterCount] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(WorldPt));
        Inc(OuterCount);
      end;

      WorldPt := Frame.FScatterBrushHoverWorld + Nrm * 0.06 +
        TanA * (C * InnerRad) + TanB * (S * InnerRad);
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         (TVector3.DotProduct(WorldPt - CamP, CamD) > 0.05) then
      begin
        RingInner[InnerCount] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(WorldPt));
        Inc(InnerCount);
      end;
    end;

    if OuterCount >= 2 then
      DrawPrimitive2D(pmLineStrip, Slice(RingOuter, OuterCount), RingColor,
        bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
    if (not IsErase) and (InnerCount >= 2) then
      DrawPrimitive2D(pmLineStrip, Slice(RingInner, InnerCount), InnerColor,
        bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.2);

    TipWorld := Frame.FScatterBrushHoverWorld + Nrm * Max(0.6, Rad * 0.22);
    if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
       ((TVector3.DotProduct(Frame.FScatterBrushHoverWorld - CamP, CamD) > 0.05) and
        (TVector3.DotProduct(TipWorld - CamP, CamD) > 0.05)) then
    begin
      NormalTick[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(Frame.FScatterBrushHoverWorld));
      NormalTick[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(TipWorld));
      DrawPrimitive2D(pmLines, NormalTick, RingColor,
        bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
    end;
  end;

  procedure RenderLightBudgetOverlay(const AVp: TCastleViewport);
  const
    RingSegments = 28;
  var
    Audit: TLightShadowBudgetReport;
    RingXZ, RingXY: array [0..RingSegments] of TVector2;
    CountXZ, CountXY, I, Seg: Integer;
    Angle, S, C, Rad: Single;
    CamP, CamD, CamU, CenterW, PtW: TVector3;
    LightCol, PillCol: TCastleColor;
    ScreenPt: TVector2;
    BadgeStr: String;
  begin
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    Audit := TLightShadowBudgetAuditor.AnalyzeRoot(AVp);
    try
      { 1. Draw 3D wireframe attenuation spheres around bounded Point/Spot lights }
      for I := 0 to High(Audit.Lights) do
      begin
        CenterW := Audit.Lights[I].WorldPos;
        if Audit.Lights[I].CastsShadows then
          LightCol := Vector4(1.00, 0.82, 0.20, 0.90)
        else if Audit.Lights[I].IsInfiniteReach then
          LightCol := Vector4(1.00, 0.30, 0.85, 0.90)
        else
          LightCol := Vector4(0.35, 0.85, 1.00, 0.78);

        if (not Audit.Lights[I].IsInfiniteReach) and (Audit.Lights[I].EffectiveRadius > 0.05) then
        begin
          Rad := Audit.Lights[I].EffectiveRadius;
          CountXZ := 0;
          CountXY := 0;
          for Seg := 0 to RingSegments do
          begin
            Angle := (Seg / RingSegments) * 2.0 * Pi;
            SinCos(Angle, S, C);

            PtW := Vector3(CenterW.X + C * Rad, CenterW.Y, CenterW.Z + S * Rad);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               (TVector3.DotProduct(PtW - CamP, CamD) > 0.05) then
            begin
              RingXZ[CountXZ] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW));
              Inc(CountXZ);
            end;

            PtW := Vector3(CenterW.X + C * Rad, CenterW.Y + S * Rad, CenterW.Z);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               (TVector3.DotProduct(PtW - CamP, CamD) > 0.05) then
            begin
              RingXY[CountXY] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW));
              Inc(CountXY);
            end;
          end;
          if CountXZ >= 2 then
            DrawPrimitive2D(pmLineStrip, Slice(RingXZ, CountXZ), LightCol,
              bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.5);
          if CountXY >= 2 then
            DrawPrimitive2D(pmLineStrip, Slice(RingXY, CountXY), LightCol,
              bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.0);
        end;
      end;

      { 2. Draw receiver multi-light overlap heat pills }
      for I := 0 to High(Audit.Hotspots) do
      begin
        CenterW := Audit.Hotspots[I].WorldCenter;
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           (TVector3.DotProduct(CenterW - CamP, CamD) > 0.05) then
        begin
          ScreenPt := AVp.LocalToContainerPosition(AVp.PositionFromWorld(CenterW));
          PillCol := TLightShadowBudgetAuditor.HeatTierColor(Audit.Hotspots[I].HeatTier);
          DrawRectangle(FloatRectangle(ScreenPt.X - 24, ScreenPt.Y - 9, 48, 18),
            Vector4(0.06, 0.08, 0.12, 0.82));
          DrawRectangleOutline(FloatRectangle(ScreenPt.X - 24, ScreenPt.Y - 9, 48, 18), PillCol);
          if LabelGizmoDragHud.Font <> nil then
          begin
            BadgeStr := Format('%dL', [Audit.Hotspots[I].OverlappingLightCount]);
            if Audit.Hotspots[I].ShadowLightCount > 0 then
              BadgeStr := BadgeStr + Format(' %dS', [Audit.Hotspots[I].ShadowLightCount]);
            LabelGizmoDragHud.Font.Print(ScreenPt.X - 18, ScreenPt.Y - 5, PillCol, BadgeStr);
          end;
        end;
      end;

      { 3. Top-left viewport complexity banner }
      if LabelGizmoDragHud.Font <> nil then
      begin
        BadgeStr := Format(
          'LIGHT BUDGET OVERLAY | Lights: %d (Shadow: %d, Unbounded: %d) | Peak Overlap: %dL | Score: %.1f',
          [Audit.TotalLights, Audit.ShadowCastingLights, Audit.UnboundedPunctualLights,
           Audit.MaxLightsOnSingleReceiver, Audit.OverallComplexityScore]);
        DrawRectangle(FloatRectangle(12, Container.PixelsHeight - 34,
          Max(420, Length(BadgeStr) * 7.2), 24), Vector4(0.05, 0.07, 0.11, 0.85));
        if Audit.HasMultipleShadowVolumeConflict then
          PillCol := Vector4(1.00, 0.30, 0.30, 1.0)
        else
          PillCol := Vector4(0.45, 0.95, 0.65, 1.0);
        LabelGizmoDragHud.Font.Print(18, Container.PixelsHeight - 28, PillCol, BadgeStr);
      end;
    finally
      FreeAndNil(Audit);
    end;
  end;

  procedure RenderStreamingZonesOverlay(const AVp: TCastleViewport);
  const
    RingSegs = 32;
  var
    StreamReport: TWorldStreamingReport;
    CamP, CamD, CamU, CenterW, PtW1, PtW2: TVector3;
    SegPts: array [0..1] of TVector2;
    AnchorScreen, BoxBL: TVector2;
    RingCol, UnloadCol: TCastleColor;
    BadgeStr: String;
    BoxW, A1, A2, RLoad, RUnload: Single;
    I, S: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    StreamReport := TWorldStreamingInspector.ScanWorld(Frame.FDesignRoot, CamP, true);
    try
      for I := 0 to High(StreamReport.Zones) do
      begin
        if (StreamReport.Zones[I].Zone = nil) or
           (not StreamReport.Zones[I].Zone.Exists) or
           (not StreamReport.Zones[I].Zone.ShowBoundsInViewport) then
          Continue;

        CenterW := StreamReport.Zones[I].WorldPos;
        RLoad := StreamReport.Zones[I].LoadRadius;
        RUnload := StreamReport.Zones[I].UnloadRadius;
        if StreamReport.Zones[I].IsLoaded then
          RingCol := Vector4(0.18, 0.92, 0.62, 0.88)
        else
          RingCol := Vector4(0.95, 0.68, 0.22, 0.86);
        UnloadCol := Vector4(0.45, 0.62, 0.85, 0.55);

        for S := 0 to RingSegs - 1 do
        begin
          A1 := (2 * Pi * S) / RingSegs;
          A2 := (2 * Pi * (S + 1)) / RingSegs;

          { Inner LoadRadius ring }
          PtW1 := Vector3(CenterW.X + Cos(A1) * RLoad, CenterW.Y, CenterW.Z + Sin(A1) * RLoad);
          PtW2 := Vector3(CenterW.X + Cos(A2) * RLoad, CenterW.Y, CenterW.Z + Sin(A2) * RLoad);
          if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
             ((TVector3.DotProduct(PtW1 - CamP, CamD) > 0.1) and
              (TVector3.DotProduct(PtW2 - CamP, CamD) > 0.1)) then
          begin
            SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW1));
            SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW2));
            DrawPrimitive2D(pmLines, SegPts, RingCol, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          end;

          { Outer UnloadRadius hysteresis dashed ring (every even segment) }
          if ((S and 1) = 0) and (RUnload > RLoad + 0.05) then
          begin
            PtW1 := Vector3(CenterW.X + Cos(A1) * RUnload, CenterW.Y, CenterW.Z + Sin(A1) * RUnload);
            PtW2 := Vector3(CenterW.X + Cos(A2) * RUnload, CenterW.Y, CenterW.Z + Sin(A2) * RUnload);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               ((TVector3.DotProduct(PtW1 - CamP, CamD) > 0.1) and
                (TVector3.DotProduct(PtW2 - CamP, CamD) > 0.1)) then
            begin
              SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW1));
              SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(PtW2));
              DrawPrimitive2D(pmLines, SegPts, UnloadCol, bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.5);
            end;
          end;
        end;

        { Center zone pill }
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           (TVector3.DotProduct(CenterW - CamP, CamD) > 0.1) then
        begin
          AnchorScreen := AVp.LocalToContainerPosition(AVp.PositionFromWorld(CenterW));
          BadgeStr := StreamReport.Zones[I].Zone.ZoneSummaryBadge;
          BoxW := Max(92.0, Length(BadgeStr) * 7.0 + 14.0);
          BoxBL := Vector2(AnchorScreen.X - BoxW * 0.5, AnchorScreen.Y + 10.0);
          DrawRectangle(FloatRectangle(BoxBL.X, BoxBL.Y, BoxW, 20), Vector4(0.05, 0.08, 0.13, 0.86));
          DrawRectangleOutline(FloatRectangle(BoxBL.X, BoxBL.Y, BoxW, 20), RingCol);
          if LabelGizmoDragHud.Font <> nil then
            LabelGizmoDragHud.Font.Print(BoxBL.X + 7, BoxBL.Y + 4, RingCol, BadgeStr);
        end;
      end;
    finally
      FreeAndNil(StreamReport);
    end;
  end;

  procedure RenderNavNetworkOverlay(const AVp: TCastleViewport);
  const
    ConeSegs = 12;
    RingSegs = 24;
  var
    NavSum: TNavNetworkSummary;
    CamP, CamD, CamU, P1, P2, AgentP, AgentD, AgentU, FwdXZ, RightXZ, RayL, RayR: TVector3;
    SegPts: array [0..1] of TVector2;
    NextWP: TCastleWaypointNode;
    Ag: TCastlePatrolAgentBehavior;
    HalfRad, Ang1, Ang2, RSight, RHear: Single;
    I, S: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    NavSum := TNavNetworkHelper.ScanNavNetwork(Frame.FDesignRoot);

    { 1. Linked waypoint arrows in gold }
    for I := 0 to High(NavSum.Waypoints) do
    begin
      if (NavSum.Waypoints[I] = nil) or (not NavSum.Waypoints[I].Exists) or
         (not NavSum.Waypoints[I].ShowLinkInViewport) then
        Continue;
      NextWP := NavSum.Waypoints[I].ResolveNextWaypoint(Frame.FDesignRoot);
      if (NextWP = nil) or (not NextWP.Exists) then
        Continue;
      P1 := NavSum.Waypoints[I].WorldTranslation + Vector3(0, 0.2, 0);
      P2 := NextWP.WorldTranslation + Vector3(0, 0.2, 0);
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
          (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
        DrawPrimitive2D(pmLines, SegPts, Vector4(0.95, 0.80, 0.22, 0.90),
          bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.5);
      end;
    end;

    { 2. AI FOV sight cones (emerald) + 360-degree hearing rings (amber) }
    for I := 0 to High(NavSum.Agents) do
    begin
      Ag := NavSum.Agents[I];
      if (Ag = nil) or (Ag.Parent = nil) or (not Ag.Parent.Exists) or
         (not Ag.ShowPerceptionInViewport) then
        Continue;
      Ag.Parent.GetWorldView(AgentP, AgentD, AgentU);
      FwdXZ := Vector3(AgentD.X, 0.0, AgentD.Z);
      if FwdXZ.IsZero then
        FwdXZ := Vector3(0, 0, -1)
      else
        FwdXZ := FwdXZ.Normalize;
      RightXZ := Vector3(-FwdXZ.Z, 0.0, FwdXZ.X);

      RSight := Ag.SightRadius;
      HalfRad := DegToRad(Ag.SightHalfAngleDeg);
      if RSight > 0.05 then
      begin
        RayL := AgentP + (FwdXZ * Cos(-HalfRad) + RightXZ * Sin(-HalfRad)) * RSight;
        RayR := AgentP + (FwdXZ * Cos(HalfRad) + RightXZ * Sin(HalfRad)) * RSight;
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           ((TVector3.DotProduct(AgentP - CamP, CamD) > 0.1) and
            (TVector3.DotProduct(RayL - CamP, CamD) > 0.1)) then
        begin
          SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(AgentP));
          SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(RayL));
          DrawPrimitive2D(pmLines, SegPts, Vector4(0.25, 0.95, 0.48, 0.85),
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
        end;
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           ((TVector3.DotProduct(AgentP - CamP, CamD) > 0.1) and
            (TVector3.DotProduct(RayR - CamP, CamD) > 0.1)) then
        begin
          SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(AgentP));
          SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(RayR));
          DrawPrimitive2D(pmLines, SegPts, Vector4(0.25, 0.95, 0.48, 0.85),
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
        end;
        for S := 0 to ConeSegs - 1 do
        begin
          Ang1 := -HalfRad + (2.0 * HalfRad * S) / ConeSegs;
          Ang2 := -HalfRad + (2.0 * HalfRad * (S + 1)) / ConeSegs;
          P1 := AgentP + (FwdXZ * Cos(Ang1) + RightXZ * Sin(Ang1)) * RSight;
          P2 := AgentP + (FwdXZ * Cos(Ang2) + RightXZ * Sin(Ang2)) * RSight;
          if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
             ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
              (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
          begin
            SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
            SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
            DrawPrimitive2D(pmLines, SegPts, Vector4(0.25, 0.95, 0.48, 0.85),
              bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          end;
        end;
      end;

      RHear := Ag.HearingRadius;
      if RHear > 0.05 then
        for S := 0 to RingSegs - 1 do
          if (S and 1) = 0 then
          begin
            Ang1 := (2.0 * Pi * S) / RingSegs;
            Ang2 := (2.0 * Pi * (S + 1)) / RingSegs;
            P1 := Vector3(AgentP.X + Cos(Ang1) * RHear, AgentP.Y, AgentP.Z + Sin(Ang1) * RHear);
            P2 := Vector3(AgentP.X + Cos(Ang2) * RHear, AgentP.Y, AgentP.Z + Sin(Ang2) * RHear);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
                (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
            begin
              SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
              SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
              DrawPrimitive2D(pmLines, SegPts, Vector4(0.95, 0.62, 0.20, 0.65),
                bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.5);
            end;
          end;
    end;
  end;

  procedure RenderAudioZonesOverlay(const AVp: TCastleViewport);
  const
    RingSegs = 28;
  var
    AudSum: TAudioMixerSummary;
    CamP, CamD, CamU, ZCenter, P1, P2: TVector3;
    SegPts: array [0..1] of TVector2;
    Z: TCastleAudioZone;
    Ang1, Ang2, RIn, ROut: Single;
    I, S: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    AudSum := TAudioMixerHelper.ScanAudioSoundscape(Frame.FDesignRoot, CamP);
    for I := 0 to High(AudSum.Zones) do
    begin
      Z := AudSum.Zones[I];
      if (Z = nil) or (not Z.Exists) or (not Z.ZoneEnabled) or
         (not Z.ShowZoneInViewport) then
        Continue;
      ZCenter := Z.WorldTranslation;
      RIn := Z.InnerRadius;
      ROut := Z.OuterRadius;
      if RIn > 0.05 then
        for S := 0 to RingSegs - 1 do
        begin
          Ang1 := (2.0 * Pi * S) / RingSegs;
          Ang2 := (2.0 * Pi * (S + 1)) / RingSegs;
          P1 := Vector3(ZCenter.X + Cos(Ang1) * RIn, ZCenter.Y, ZCenter.Z + Sin(Ang1) * RIn);
          P2 := Vector3(ZCenter.X + Cos(Ang2) * RIn, ZCenter.Y, ZCenter.Z + Sin(Ang2) * RIn);
          if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
             ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
              (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
          begin
            SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
            SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
            DrawPrimitive2D(pmLines, SegPts, Vector4(0.22, 0.86, 0.96, 0.88),
              bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          end;
        end;
      if ROut > RIn + 0.05 then
        for S := 0 to RingSegs - 1 do
          if (S and 1) = 0 then
          begin
            Ang1 := (2.0 * Pi * S) / RingSegs;
            Ang2 := (2.0 * Pi * (S + 1)) / RingSegs;
            P1 := Vector3(ZCenter.X + Cos(Ang1) * ROut, ZCenter.Y, ZCenter.Z + Sin(Ang1) * ROut);
            P2 := Vector3(ZCenter.X + Cos(Ang2) * ROut, ZCenter.Y, ZCenter.Z + Sin(Ang2) * ROut);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
                (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
            begin
              SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
              SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
              DrawPrimitive2D(pmLines, SegPts, Vector4(0.68, 0.44, 0.98, 0.72),
                bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.6);
            end;
          end;
    end;
  end;

  procedure RenderPostProcessVolumesOverlay(const AVp: TCastleViewport);
  const
    RingSegs = 28;
  var
    PpSum: TPostProcessStudioSummary;
    CamP, CamD, CamU, VCenter, P1, P2: TVector3;
    SegPts: array [0..1] of TVector2;
    V: TCastlePostProcessVolume;
    Ang1, Ang2, RCore, ROuter: Single;
    I, S: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    PpSum := TPostProcessStudioHelper.ScanVolumesAndBlend(Frame.FDesignRoot, CamP);
    for I := 0 to High(PpSum.Volumes) do
    begin
      V := PpSum.Volumes[I];
      if (V = nil) or V.IsUnbound or (not V.Exists) or (not V.VolumeEnabled) or
         (not V.ShowVolumeInViewport) then
        Continue;
      VCenter := V.WorldTranslation;
      RCore := V.CoreRadius;
      ROuter := V.CoreRadius + V.BlendRadius;
      if RCore > 0.05 then
        for S := 0 to RingSegs - 1 do
        begin
          Ang1 := (2.0 * Pi * S) / RingSegs;
          Ang2 := (2.0 * Pi * (S + 1)) / RingSegs;
          P1 := Vector3(VCenter.X + Cos(Ang1) * RCore, VCenter.Y, VCenter.Z + Sin(Ang1) * RCore);
          P2 := Vector3(VCenter.X + Cos(Ang2) * RCore, VCenter.Y, VCenter.Z + Sin(Ang2) * RCore);
          if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
             ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
              (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
          begin
            SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
            SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
            DrawPrimitive2D(pmLines, SegPts, Vector4(0.98, 0.78, 0.24, 0.90),
              bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          end;
        end;
      if ROuter > RCore + 0.05 then
        for S := 0 to RingSegs - 1 do
          if (S and 1) = 0 then
          begin
            Ang1 := (2.0 * Pi * S) / RingSegs;
            Ang2 := (2.0 * Pi * (S + 1)) / RingSegs;
            P1 := Vector3(VCenter.X + Cos(Ang1) * ROuter, VCenter.Y, VCenter.Z + Sin(Ang1) * ROuter);
            P2 := Vector3(VCenter.X + Cos(Ang2) * ROuter, VCenter.Y, VCenter.Z + Sin(Ang2) * ROuter);
            if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
               ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
                (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
            begin
              SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
              SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
              DrawPrimitive2D(pmLines, SegPts, Vector4(0.96, 0.36, 0.78, 0.74),
                bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.6);
            end;
          end;
    end;
  end;

  procedure RenderSplinePathsOverlay(const AVp: TCastleViewport);
  const
    CurveSegs = 48;
  var
    SpSum: TSplineStudioSummary;
    CamP, CamD, CamU, P1, P2, KnotW: TVector3;
    SegPts: array [0..1] of TVector2;
    CrossPts: array [0..1] of TVector2;
    ScreenPt: TVector2;
    Sp: TCastleSplinePath;
    S0, S1: TSplineSample;
    I, S, K: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    SpSum := TSplineStudioHelper.ScanSplines(Frame.FDesignRoot);
    for I := 0 to High(SpSum.Splines) do
    begin
      Sp := SpSum.Splines[I];
      if (Sp = nil) or (not Sp.Exists) or (not Sp.ShowSplineInViewport) or
         (Sp.ControlPointCount < 2) then
        Continue;
      for S := 0 to CurveSegs - 1 do
      begin
        S0 := Sp.EvaluateLocalAtNormalizedT(S / CurveSegs);
        S1 := Sp.EvaluateLocalAtNormalizedT((S + 1) / CurveSegs);
        if Sp.HasWorldTransform then
        begin
          P1 := Sp.LocalToWorld(S0.Position + S0.Up * 0.06);
          P2 := Sp.LocalToWorld(S1.Position + S1.Up * 0.06);
        end else
        begin
          P1 := S0.Position + S0.Up * 0.06;
          P2 := S1.Position + S1.Up * 0.06;
        end;
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           ((TVector3.DotProduct(P1 - CamP, CamD) > 0.1) and
            (TVector3.DotProduct(P2 - CamP, CamD) > 0.1)) then
        begin
          SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P1));
          SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(P2));
          DrawPrimitive2D(pmLines, SegPts, Vector4(0.28, 0.86, 1.0, 0.92),
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.2);
        end;
      end;
      for K := 0 to Sp.ControlPointCount - 1 do
      begin
        KnotW := Sp.GetControlPoint(K).Position + Vector3(0.0, 0.08, 0.0);
        if Sp.HasWorldTransform then
          KnotW := Sp.LocalToWorld(KnotW);
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           (TVector3.DotProduct(KnotW - CamP, CamD) > 0.1) then
        begin
          ScreenPt := AVp.LocalToContainerPosition(AVp.PositionFromWorld(KnotW));
          CrossPts[0] := ScreenPt - Vector2(5.0, 0.0);
          CrossPts[1] := ScreenPt + Vector2(5.0, 0.0);
          DrawPrimitive2D(pmLines, CrossPts, Vector4(1.0, 0.88, 0.30, 0.95),
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          CrossPts[0] := ScreenPt - Vector2(0.0, 5.0);
          CrossPts[1] := ScreenPt + Vector2(0.0, 5.0);
          DrawPrimitive2D(pmLines, CrossPts, Vector4(1.0, 0.88, 0.30, 0.95),
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
        end;
      end;
    end;
  end;

  procedure RenderDecalProjectorsOverlay(const AVp: TCastleViewport);
  const
    BoxEdges: array [0..11, 0..1] of Integer = (
      (0, 1), (1, 2), (2, 3), (3, 0),
      (4, 5), (5, 6), (6, 7), (7, 4),
      (0, 4), (1, 5), (2, 6), (3, 7)
    );
  var
    DecSum: TDecalStudioSummary;
    CamP, CamD, CamU, HalfE, ArrowTop, ArrowBot: TVector3;
    CornersW: array [0..7] of TVector3;
    SegPts: array [0..1] of TVector2;
    D: TCastleDecalProjector;
    I, E: Integer;

    procedure DrawLine3D(const A, B: TVector3; const Col: TCastleColor; const W: Single);
    begin
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(A - CamP, CamD) > 0.1) and
          (TVector3.DotProduct(B - CamP, CamD) > 0.1)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, Col,
          bsSrcAlpha, bdOneMinusSrcAlpha, false, W);
      end;
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    DecSum := TDecalStudioHelper.ScanDecals(Frame.FDesignRoot);
    for I := 0 to High(DecSum.Decals) do
    begin
      D := DecSum.Decals[I];
      if (D = nil) or (not D.Exists) or (not D.ShowProjectorBoxInViewport) then
        Continue;
      HalfE := D.BoxExtents * 0.5;
      CornersW[0] := Vector3(-HalfE.X, -HalfE.Y, -HalfE.Z);
      CornersW[1] := Vector3( HalfE.X, -HalfE.Y, -HalfE.Z);
      CornersW[2] := Vector3( HalfE.X, -HalfE.Y,  HalfE.Z);
      CornersW[3] := Vector3(-HalfE.X, -HalfE.Y,  HalfE.Z);
      CornersW[4] := Vector3(-HalfE.X,  HalfE.Y, -HalfE.Z);
      CornersW[5] := Vector3( HalfE.X,  HalfE.Y, -HalfE.Z);
      CornersW[6] := Vector3( HalfE.X,  HalfE.Y,  HalfE.Z);
      CornersW[7] := Vector3(-HalfE.X,  HalfE.Y,  HalfE.Z);
      if D.HasWorldTransform then
        for E := 0 to 7 do
          CornersW[E] := D.LocalToWorld(CornersW[E]);
      for E := 0 to 11 do
        DrawLine3D(CornersW[BoxEdges[E, 0]], CornersW[BoxEdges[E, 1]],
          Vector4(0.32, 0.94, 0.72, 0.80), 1.6);

      ArrowTop := Vector3(0.0, HalfE.Y * 0.85, 0.0);
      ArrowBot := Vector3(0.0, -HalfE.Y * 0.85, 0.0);
      if D.HasWorldTransform then
      begin
        ArrowTop := D.LocalToWorld(ArrowTop);
        ArrowBot := D.LocalToWorld(ArrowBot);
      end;
      DrawLine3D(ArrowTop, ArrowBot, Vector4(1.0, 0.76, 0.22, 0.95), 2.4);
    end;
  end;

  procedure RenderTimeOfDayCompassOverlay(const AVp: TCastleViewport);
  var
    TodSum: TTimeOfDayStudioSummary;
    CamP, CamD, CamU, CenterW, PtA, PtB, SunTip, WindTip: TVector3;
    SegPts: array [0..1] of TVector2;
    C: TCastleTimeOfDayWeather;
    S: TTimeOfDayAtmosphereState;
    I, Seg: Integer;
    Ang0, Ang1: Single;

    procedure DrawSeg3D(const A, B: TVector3; const Col: TCastleColor; const W: Single);
    begin
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(A - CamP, CamD) > 0.1) and
          (TVector3.DotProduct(B - CamP, CamD) > 0.1)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, Col,
          bsSrcAlpha, bdOneMinusSrcAlpha, false, W);
      end;
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    TodSum := TTimeOfDayStudioHelper.ScanTimeOfDayControllers(Frame.FDesignRoot);
    for I := 0 to High(TodSum.Controllers) do
    begin
      C := TodSum.Controllers[I];
      if (C = nil) or (not C.Exists) or (not C.ShowSolarCompassInViewport) then
        Continue;
      if C.HasWorldTransform then
        CenterW := C.LocalToWorld(TVector3.Zero)
      else
        CenterW := C.Translation;
      for Seg := 0 to 23 do
      begin
        Ang0 := (Seg / 24.0) * 2.0 * Pi;
        Ang1 := ((Seg + 1) / 24.0) * 2.0 * Pi;
        PtA := CenterW + Vector3(Cos(Ang0) * 2.5, 0.0, Sin(Ang0) * 2.5);
        PtB := CenterW + Vector3(Cos(Ang1) * 2.5, 0.0, Sin(Ang1) * 2.5);
        DrawSeg3D(PtA, PtB, Vector4(0.96, 0.78, 0.24, 0.75), 1.6);
      end;
      S := C.CurrentAtmosphere;
      SunTip := CenterW - S.ActiveLightDirection * 3.2;
      DrawSeg3D(CenterW, SunTip, Vector4(1.0, 0.88, 0.30, 0.95), 2.5);
      if S.WindSpeed > 0.05 then
      begin
        WindTip := CenterW + S.WindVelocityWorld.Normalize * 2.2;
        DrawSeg3D(CenterW, WindTip, Vector4(0.35, 0.82, 1.0, 0.88), 2.0);
      end;
    end;
  end;

  procedure RenderSnapSocketsOverlay(const AVp: TCastleViewport);
  var
    ModSum: TModularSnapSummary;
    CamP, CamD, CamU, SPos, SDir, SUp, TipW, BarL, BarR, RightV: TVector3;
    SegPts: array [0..1] of TVector2;
    Col: TCastleColor;
    I: Integer;
    S: TCastleSnapSocket;

    procedure DrawSeg3D(const A, B: TVector3; const CCol: TCastleColor; const W: Single);
    begin
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(A - CamP, CamD) > 0.1) and
          (TVector3.DotProduct(B - CamP, CamD) > 0.1)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, CCol,
          bsSrcAlpha, bdOneMinusSrcAlpha, false, W);
      end;
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    ModSum := TModularSnapHelper.ScanModularPiecesAndSockets(Frame.FDesignRoot);
    for I := 0 to High(ModSum.Sockets) do
    begin
      S := ModSum.Sockets[I];
      if (S = nil) or (not S.Exists) or (not S.ShowSocketInViewport) then
        Continue;
      S.GetHierarchyWorldFrame(SPos, SDir, SUp);
      if S.Occupied then
        Col := Vector4(1.0, 0.80, 0.25, 0.90)
      else
        Col := Vector4(0.25, 0.95, 0.62, 0.92);
      RightV := TVector3.CrossProduct(SDir, SUp).Normalize;
      BarL := SPos - RightV * 0.9 + SUp * 0.15;
      BarR := SPos + RightV * 0.9 + SUp * 0.15;
      TipW := SPos + SDir * 1.15 + SUp * 0.15;
      DrawSeg3D(BarL, BarR, Col, 2.0);
      DrawSeg3D(SPos + SUp * 0.15, TipW, Col, 2.4);
    end;
  end;

  procedure RenderNpcDialogueOverlay(const AVp: TCastleViewport);
  var
    DlgSum: TDialogueQuestSummary;
    CamP, CamD, CamU, PPos, TopC, L, R, T, B: TVector3;
    SegPts: array [0..1] of TVector2;
    Col: TCastleColor;
    I: Integer;
    NB: TCastleNpcDialogueBehavior;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    DlgSum := TDialogueQuestHelper.ScanDialogueAndQuests(Frame.FDesignRoot);
    Col := Vector4(0.42, 0.86, 1.0, 0.92);
    for I := 0 to High(DlgSum.NpcBehaviors) do
    begin
      NB := DlgSum.NpcBehaviors[I];
      if (NB = nil) or (NB.Parent = nil) or (not NB.Parent.Exists) or
         (not NB.ShowSpeechIndicatorInViewport) then
        Continue;
      PPos := NB.Parent.WorldTranslation;
      TopC := PPos + Vector3(0.0, 2.25, 0.0);
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         (TVector3.DotProduct(TopC - CamP, CamD) > 0.1) then
      begin
        L := TopC + Vector3(-0.24, 0.0, 0.0);
        R := TopC + Vector3(0.24, 0.0, 0.0);
        T := TopC + Vector3(0.0, 0.28, 0.0);
        B := TopC + Vector3(0.0, -0.28, 0.0);
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(L));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(T));
        DrawPrimitive2D(pmLines, SegPts, Col, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.2);
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(T));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(R));
        DrawPrimitive2D(pmLines, SegPts, Col, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.2);
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(R));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, Col, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.2);
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(L));
        DrawPrimitive2D(pmLines, SegPts, Col, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.2);
      end;
    end;
  end;

  procedure RenderFoliageBiomesOverlay(const AVp: TCastleViewport);
  var
    EcoSum: TFoliageBiomeSummary;
    CamP, CamD, CamU: TVector3;
    SegPts: array [0..1] of TVector2;
    I: Integer;

    procedure DrawWorldRectXZ(const ACenter, ASize: TVector3; const ACol: TCastleColor);
    var
      C0, C1, C2, C3: TVector3;
      procedure Seg(const A, B: TVector3);
      begin
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           ((TVector3.DotProduct(A - CamP, CamD) > 0.1) and
            (TVector3.DotProduct(B - CamP, CamD) > 0.1)) then
        begin
          SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
          SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
          DrawPrimitive2D(pmLines, SegPts, ACol, bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
        end;
      end;
    begin
      C0 := ACenter + Vector3(-ASize.X * 0.5, 0.12, -ASize.Z * 0.5);
      C1 := ACenter + Vector3( ASize.X * 0.5, 0.12, -ASize.Z * 0.5);
      C2 := ACenter + Vector3( ASize.X * 0.5, 0.12,  ASize.Z * 0.5);
      C3 := ACenter + Vector3(-ASize.X * 0.5, 0.12,  ASize.Z * 0.5);
      Seg(C0, C1); Seg(C1, C2); Seg(C2, C3); Seg(C3, C0);
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    EcoSum := TFoliageBiomeHelper.ScanFoliageEcosystem(Frame.FDesignRoot);
    for I := 0 to High(EcoSum.Biomes) do
      if EcoSum.Biomes[I].Exists and EcoSum.Biomes[I].ShowVolumeInViewport then
        DrawWorldRectXZ(EcoSum.Biomes[I].WorldTranslation,
          EcoSum.Biomes[I].VolumeSize, Vector4(0.28, 0.90, 0.45, 0.85));
    for I := 0 to High(EcoSum.Exclusions) do
      if EcoSum.Exclusions[I].Exists and EcoSum.Exclusions[I].ShowVolumeInViewport then
        DrawWorldRectXZ(EcoSum.Exclusions[I].WorldTranslation,
          EcoSum.Exclusions[I].ExclusionSize, Vector4(0.95, 0.35, 0.32, 0.88));
  end;

  procedure RenderIkRigsOverlay(const AVp: TCastleViewport);
  var
    IkSum: TIkRigSummary;
    CamP, CamD, CamU, RootW, MidW, EndW, PoleW, LookSrcW, LookTgtW: TVector3;
    SegPts: array [0..1] of TVector2;
    I: Integer;

    procedure DrawSeg3D(const A, B: TVector3; const ACol: TCastleColor; const AWidth: Single);
    begin
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(A - CamP, CamD) > 0.08) and
          (TVector3.DotProduct(B - CamP, CamD) > 0.08)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, ACol, bsSrcAlpha, bdOneMinusSrcAlpha, false, AWidth);
      end;
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    IkSum := TIkRigHelper.ScanIkRigs(Frame.FDesignRoot);
    for I := 0 to High(IkSum.TwoBoneRigs) do
    begin
      if (IkSum.TwoBoneRigs[I].Parent <> nil) and
         IkSum.TwoBoneRigs[I].Parent.Exists and
         IkSum.TwoBoneRigs[I].ShowRigInViewport and
         (IkSum.TwoBoneRigs[I].MidJointTransform <> nil) and
         (IkSum.TwoBoneRigs[I].EndJointTransform <> nil) then
      begin
        RootW := GetIkHierarchyMatrix(IkSum.TwoBoneRigs[I].Parent).MultPoint(TVector3.Zero);
        MidW := GetIkHierarchyMatrix(IkSum.TwoBoneRigs[I].MidJointTransform).MultPoint(TVector3.Zero);
        EndW := GetIkHierarchyMatrix(IkSum.TwoBoneRigs[I].EndJointTransform).MultPoint(TVector3.Zero);
        DrawSeg3D(RootW, MidW, Vector4(0.25, 0.82, 0.98, 0.92), 3.0);
        DrawSeg3D(MidW, EndW, Vector4(0.32, 0.94, 0.65, 0.92), 3.0);
        if IkSum.TwoBoneRigs[I].PoleTransform <> nil then
        begin
          PoleW := GetIkHierarchyMatrix(IkSum.TwoBoneRigs[I].PoleTransform).MultPoint(TVector3.Zero);
          DrawSeg3D(MidW, PoleW, Vector4(0.96, 0.80, 0.25, 0.78), 1.5);
        end;
      end;
    end;
    for I := 0 to High(IkSum.LookAtRigs) do
    begin
      if (IkSum.LookAtRigs[I].Parent <> nil) and
         IkSum.LookAtRigs[I].Parent.Exists and
         IkSum.LookAtRigs[I].ShowConeInViewport and
         (IkSum.LookAtRigs[I].LookTarget <> nil) then
      begin
        LookSrcW := GetIkHierarchyMatrix(IkSum.LookAtRigs[I].Parent).MultPoint(TVector3.Zero);
        LookTgtW := GetIkHierarchyMatrix(IkSum.LookAtRigs[I].LookTarget).MultPoint(TVector3.Zero);
        DrawSeg3D(LookSrcW, LookTgtW, Vector4(0.92, 0.42, 0.88, 0.85), 2.0);
      end;
    end;
  end;

  procedure RenderDestructiblesOverlay(const AVp: TCastleViewport);
  var
    DestSum: TDestructibleSummary;
    CamP, CamD, CamU, C, H: TVector3;
    SegPts: array [0..1] of TVector2;
    I: Integer;

    procedure Seg(const A, B: TVector3);
    begin
      if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
         ((TVector3.DotProduct(A - CamP, CamD) > 0.08) and
          (TVector3.DotProduct(B - CamP, CamD) > 0.08)) then
      begin
        SegPts[0] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(A));
        SegPts[1] := AVp.LocalToContainerPosition(AVp.PositionFromWorld(B));
        DrawPrimitive2D(pmLines, SegPts, Vector4(0.98, 0.62, 0.22, 0.82),
          bsSrcAlpha, bdOneMinusSrcAlpha, false, 1.8);
      end;
    end;

  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    DestSum := TDestructibleHelper.ScanDestructibles(Frame.FDesignRoot);
    for I := 0 to High(DestSum.Props) do
      if (DestSum.Props[I].Parent <> nil) and
         DestSum.Props[I].Parent.Exists and
         DestSum.Props[I].ShowVoronoiPreviewInViewport and
         (not DestSum.Props[I].IsFractured) then
      begin
        C := DestSum.Props[I].Parent.WorldTranslation;
        H := DestSum.Props[I].FractureBoxSize * 0.5;
        Seg(C + Vector3(-H.X, -H.Y, -H.Z), C + Vector3( H.X,  H.Y,  H.Z));
        Seg(C + Vector3( H.X, -H.Y, -H.Z), C + Vector3(-H.X,  H.Y,  H.Z));
        Seg(C + Vector3(-H.X, -H.Y,  H.Z), C + Vector3( H.X,  H.Y, -H.Z));
        Seg(C + Vector3( H.X, -H.Y,  H.Z), C + Vector3(-H.X,  H.Y, -H.Z));
      end;
  end;

  procedure RenderAnnotationPinsOverlay(const AVp: TCastleViewport);
  var
    PinReport: TDesignAnnotationAuditReport;
    CamP, CamD, CamU, WorldPt: TVector3;
    AnchorScreen, BoxBottomLeft: TVector2;
    StemPts: array [0..1] of TVector2;
    PinCol: TCastleColor;
    BadgeText: String;
    BoxW: Single;
    I: Integer;
  begin
    if Frame.FDesignRoot = nil then
      Exit;
    AVp.InternalCamera.GetWorldView(CamP, CamD, CamU);
    PinReport := TDesignAnnotationManager.ScanDesign(Frame.FDesignRoot);
    try
      for I := 0 to High(PinReport.Items) do
      begin
        if (not PinReport.Items[I].Is3D) or (not PinReport.Items[I].ShowPinInViewport) then
          Continue;
        if (PinReport.Items[I].Component is TCastleTransform) and
           (not TCastleTransform(PinReport.Items[I].Component).Exists) then
          Continue;

        WorldPt := PinReport.Items[I].WorldOrUiPos;
        if (AVp.InternalCamera.ProjectionType = ptOrthographic) or
           (TVector3.DotProduct(WorldPt - CamP, CamD) > 0.08) then
        begin
          AnchorScreen := AVp.LocalToContainerPosition(AVp.PositionFromWorld(WorldPt));
          PinCol := DesignAnnotationPinColor(PinReport.Items[I].Category, PinReport.Items[I].Status);
          BadgeText := PinReport.Items[I].SummaryBadge;
          BoxW := Max(86.0, Length(BadgeText) * 7.2 + 14.0);
          BoxBottomLeft := Vector2(AnchorScreen.X - BoxW * 0.5, AnchorScreen.Y + 18.0);

          { Vertical leader stem & world anchor dot }
          StemPts[0] := AnchorScreen;
          StemPts[1] := Vector2(AnchorScreen.X, BoxBottomLeft.Y);
          DrawPrimitive2D(pmLines, StemPts, PinCol,
            bsSrcAlpha, bdOneMinusSrcAlpha, false, 2.0);
          DrawRectangle(FloatRectangle(AnchorScreen.X - 3, AnchorScreen.Y - 3, 6, 6), PinCol);

          { Callout pill }
          DrawRectangle(FloatRectangle(BoxBottomLeft.X, BoxBottomLeft.Y, BoxW, 22),
            Vector4(0.05, 0.07, 0.12, 0.88));
          DrawRectangle(FloatRectangle(BoxBottomLeft.X, BoxBottomLeft.Y, 5, 22), PinCol);
          DrawRectangleOutline(FloatRectangle(BoxBottomLeft.X, BoxBottomLeft.Y, BoxW, 22), PinCol);
          if LabelGizmoDragHud.Font <> nil then
            LabelGizmoDragHud.Font.Print(BoxBottomLeft.X + 9, BoxBottomLeft.Y + 5, PinCol, BadgeText);
        end;
      end;
    finally
      FreeAndNil(PinReport);
    end;
  end;

  procedure UpdateAttachedLabel(const UI: TCastleUserInterface;
    const UIRect: TFloatRectangle;
    const Lab: TCastleLabel; const Rect: TCastleRectangleControl;
    const LabelColor: TCastleColor);
  begin
    { Show additional UI to show selected UI.
      While these labels can be helpful, they often obscure important UI
      (even the one you're trying to edit) so it is also causing trouble.

      After some experimenting, we only show them on components with zero size.
      This allows to e.g. know where is new TCastleVertical/HorizontalGroup
      (as it is selected right after addition, and has zero size since has
      no children, and AutoSize=true).
    }
    if (UI <> nil) and
       (
         (UI.EffectiveWidth = 0) or
         (UI.EffectiveHeight = 0)
       ) then
    begin
      Lab.Caption := Frame.ComponentCaption(UI);
      Lab.Color := LabelColor;

      Rect.Exists := true;
      Rect.Width := Lab.EffectiveWidth + 6;
      Rect.Height := Lab.EffectiveHeight + 6;
      { Place in left-top corner. Because:
        - We want left-xxx corner, this way if the label is cut off,
          at least the beginning looks OK.
        - We don't want left-bottom corner, as that's where child controls
          are placed by default, so the text would be over them too often. }
      Rect.Anchor(hpLeft, Max(0, UIRect.Left));
      Rect.Anchor(vpBottom, UIRect.Top);

      if Rect.RenderRect.Top > Rect.Container.PixelsHeight then
        // put Rect inside UI, otherwise it would be offscreen
        Rect.Anchor(vpTop, vpBottom, Min(Rect.Container.PixelsHeight, UIRect.Top));
    end else
      Rect.Exists := false;
  end;

  function StatisticsToString: String;
  var
    ViewModeStr, SpaceStr, SpeedStr: String;
    T: TCastleTransform;
    BBox: TBox3D;
    SelDelta: TVector3;
    SelDist: Single;
  begin
    if InternalForceWireframe = weWireframeOnly then
      ViewModeStr := 'Wireframe'
    else if InternalForceWireframe = weSolidWireframe then
      ViewModeStr := 'Solid Wireframe'
    else if InternalForceUnlit then
      ViewModeStr := 'Unlit'
    else
      ViewModeStr := 'Lit';

    if (Frame.TransformManipulate <> nil) and (Frame.TransformManipulate.CoordSpace = csWorld) then
      SpaceStr := 'World'
    else
      SpaceStr := 'Local';

    if (Frame.CurrentViewport <> nil) and
       (Frame.CurrentViewport.InternalDesignNavigation is TCastleWalkNavigation) then
      SpeedStr := Format(' | Cam Speed: %.2f', [
        TCastleWalkNavigation(Frame.CurrentViewport.InternalDesignNavigation).MoveSpeed])
    else
      SpeedStr := '';

    Result := 'FPS: ' + Container.Fps.ToString + NL +
      Format('Render: %s | Space: %s | Selected: %d%s', [
        ViewModeStr, SpaceStr, Frame.ControlsTree.SelectionCount, SpeedStr]) + NL +
      Frame.UIScalingStatusToString(false);

    if Frame.CurrentViewport <> nil then
      Result := Result + NL +
        'Viewport "' + Frame.CurrentViewport.Name + '":' + NL +
        Frame.CurrentViewport.Statistics.ToString;

    T := Frame.CurrentTransform;
    if T <> nil then
    begin
      BBox := T.WorldBoundingBox;
      Result := Result + NL +
        Format('Active Transform "%s":', [T.Name]) + NL +
        Format('  World Pos: %s', [T.WorldTranslation.ToString]);
      if not BBox.IsEmpty then
        Result := Result + NL +
          Format('  World BBox Size: %s', [BBox.Size.ToString]);
    end;

    if (Frame.TransformManipulate <> nil) and (Frame.TransformManipulate.SelectedCount >= 2) then
    begin
      SelDist := Frame.TransformManipulate.MeasureSelectedDistance(SelDelta);
      Result := Result + NL +
        Format('Ruler (Sel[0]->Sel[1]): %.3f (dX=%.2f, dY=%.2f, dZ=%.2f)', [
          SelDist, SelDelta.X, SelDelta.Y, SelDelta.Z]);
    end;

    if Frame.FMeasureActive then
      Result := Result + NL +
        Format('Measured Ray (M): %.3f (dX=%.2f, dY=%.2f, dZ=%.2f)', [
          Frame.FMeasureDistance,
          Frame.FMeasureDelta.X, Frame.FMeasureDelta.Y, Frame.FMeasureDelta.Z]);

    if Frame.FPilotTransform <> nil then
      Result := Result + NL +
        Format('[PILOT ACTIVE: "%s" - Ctrl+Shift+P to exit]', [
          Frame.FPilotTransform.Name]);
  end;

var
  SelectedUI, HoverUI: TCastleUserInterface;
  SelectedUIRect, HoverUIRect, MarqueeRect: TFloatRectangle;
  V: TCastleViewport;
  CamPos, CamDir, CamUp: TVector3;
  ScreenStart, ScreenEnd: TVector2;
begin
  inherited;

  SelectedUI := Frame.SelectedUserInterface;
  if SelectedUI <> nil then
  begin
    SelectedUIRect := SelectedUI.RenderRectWithBorder;
    DrawRectangleOutline(SelectedUIRect, White);
    DrawRectangleOutline(SelectedUIRect.Grow(-1), Black);
  end;

  HoverUI := HoverUserInterface(Container.MousePosition);
  if HoverUI <> nil then
  begin
    HoverUIRect := HoverUI.RenderRectWithBorder;
    DrawRectangleOutline(HoverUIRect, Vector4(1, 1, 0, 0.75));
  end;

  if (HoverUI <> nil) and (HoverUI = SelectedUI) then
  begin
    UpdateAttachedLabel(SelectedUI, SelectedUIRect, LabelSelected, RectSelected,
      ColorHoverAndSelected);
    // make sure to hide RectHover in this case
    UpdateAttachedLabel(nil, TFloatRectangle.Empty, LabelHover, RectHover, Black);
  end else
  begin
    UpdateAttachedLabel(SelectedUI, SelectedUIRect, LabelSelected, RectSelected,
      ColorSelected);
    UpdateAttachedLabel(HoverUI, HoverUIRect, LabelHover, RectHover,
      ColorHover);

    { Improve special case, when both RectSelected and RectHover would
      be displayed on top of each other. In this case,
      shift the RectHover (as the more often changing one). }
    if RectSelected.Exists and
       RectHover.Exists and
       (RectSelected.RenderRect.Bottom = RectHover.RenderRect.Bottom) and
       (RectSelected.RenderRect.Left   = RectHover.RenderRect.Left  ) then
    begin
      RectHover.Translation := RectHover.Translation - Vector2(0, RectSelected.EffectiveHeight);
    end;
  end;

  if (UiDraggingMode = dmMarquee) and MarqueeActive then
  begin
    MarqueeRect := FloatRectangle(
      Min(MarqueeStartPos.X, MarqueeCurrentPos.X),
      Min(MarqueeStartPos.Y, MarqueeCurrentPos.Y),
      Abs(MarqueeCurrentPos.X - MarqueeStartPos.X),
      Abs(MarqueeCurrentPos.Y - MarqueeStartPos.Y));
    DrawRectangle(MarqueeRect, Vector4(0.2, 0.6, 1.0, 0.2));
    DrawRectangleOutline(MarqueeRect, Vector4(0.4, 0.8, 1.0, 0.9));
  end;

  if Frame.FMeasureActive and (Frame.CurrentViewport <> nil) and
     (Frame.CurrentViewport.InternalCamera <> nil) then
  begin
    V := Frame.CurrentViewport;
    V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
    if (V.InternalCamera.ProjectionType = ptOrthographic) or
       (TVector3.DotProduct(Frame.FMeasureStartWorld - CamPos, CamDir) > 0) then
    begin
      ScreenStart := V.LocalToContainerPosition(V.PositionFromWorld(Frame.FMeasureStartWorld));
      DrawRectangle(FloatRectangle(ScreenStart.X - 4, ScreenStart.Y - 4, 8, 8),
        Vector4(0.1, 1.0, 0.9, 0.95));
    end;
    if (V.InternalCamera.ProjectionType = ptOrthographic) or
       (TVector3.DotProduct(Frame.FMeasureEndWorld - CamPos, CamDir) > 0) then
    begin
      ScreenEnd := V.LocalToContainerPosition(V.PositionFromWorld(Frame.FMeasureEndWorld));
      DrawRectangle(FloatRectangle(ScreenEnd.X - 4, ScreenEnd.Y - 4, 8, 8),
        Vector4(1.0, 0.85, 0.1, 0.95));
    end;
  end;

  if Frame.FDragOverActive then
  begin
    if (Frame.FDragOverTargetUI <> nil) and Frame.FDragOverTargetUI.Exists then
    begin
      DrawRectangleOutline(Frame.FDragOverTargetUI.RenderRectWithBorder,
        Vector4(0.2, 0.95, 0.5, 0.95));
      DrawRectangleOutline(Frame.FDragOverTargetUI.RenderRectWithBorder.Grow(-1),
        Vector4(0.1, 0.5, 0.25, 0.95));
    end;
    MarqueeRect := FloatRectangle(
      Frame.FDragOverPosition.X - 48,
      Frame.FDragOverPosition.Y - 24,
      96, 48);
    DrawRectangle(MarqueeRect, Vector4(0.15, 0.9, 0.5, 0.22));
    DrawRectangleOutline(MarqueeRect, Vector4(0.25, 1.0, 0.65, 0.95));
    if Frame.FDragOverCaption <> '' then
    begin
      LabelDragPreview.Caption := Frame.FDragOverCaption;
      RectDragPreview.Exists := true;
      RectDragPreview.Width := LabelDragPreview.EffectiveWidth + 10;
      RectDragPreview.Height := LabelDragPreview.EffectiveHeight + 8;
      RectDragPreview.Anchor(hpLeft,
        Clamped(Round(Frame.FDragOverPosition.X - RectDragPreview.Width / 2),
          0, Max(0, Container.PixelsWidth - Round(RectDragPreview.Width))));
      RectDragPreview.Anchor(vpBottom,
        Clamped(Round(Frame.FDragOverPosition.Y + 28),
          0, Max(0, Container.PixelsHeight - Round(RectDragPreview.Height))));
    end else
      RectDragPreview.Exists := false;
  end else
    RectDragPreview.Exists := false;

  if Frame.FTerrainBrushActive and Frame.FTerrainBrushHasHover and
     (Frame.CurrentViewport <> nil) and (Frame.CurrentViewport.InternalCamera <> nil) and
     (Frame.ActiveBrushTerrain <> nil) then
  begin
    RenderTerrainBrushOverlay(Frame.CurrentViewport, Frame.ActiveBrushTerrain);
  end;

  if Frame.FScatterBrushActive and Frame.FScatterBrushHasHover and
     (Frame.CurrentViewport <> nil) and (Frame.CurrentViewport.InternalCamera <> nil) then
  begin
    RenderScatterBrushOverlay(Frame.CurrentViewport);
  end;

  if Frame.FShowLightBudgetOverlay and
     (Frame.CurrentViewport <> nil) and (Frame.CurrentViewport.InternalCamera <> nil) then
  begin
    RenderLightBudgetOverlay(Frame.CurrentViewport);
  end;

  if Frame.FShowResponsiveSafeAreaGuides and
     (Container.PixelsWidth > 16) and (Container.PixelsHeight > 16) then
  begin
    with TResponsiveUiSimulator.GetProfileSpec(Frame.FActiveResponsiveProfile) do
    begin
      DrawRectangleOutline(FloatRectangle(
        Container.PixelsWidth * (InsetLeftPx / Max(1, WidthPx)),
        Container.PixelsHeight * (InsetBottomPx / Max(1, HeightPx)),
        Container.PixelsWidth * (1.0 - (InsetLeftPx + InsetRightPx) / Max(1, WidthPx)),
        Container.PixelsHeight * (1.0 - (InsetTopPx + InsetBottomPx) / Max(1, HeightPx))),
        Vector4(0.22, 0.92, 0.60, 0.90));
      if InsetLeftPx > 0 then
        DrawRectangle(FloatRectangle(0, Container.PixelsHeight * 0.28,
          Container.PixelsWidth * (InsetLeftPx * 0.72 / Max(1, WidthPx)),
          Container.PixelsHeight * 0.44),
          Vector4(0.95, 0.25, 0.28, 0.30));
      if InsetBottomPx > 0 then
        DrawRectangle(FloatRectangle(Container.PixelsWidth * 0.34, 4,
          Container.PixelsWidth * 0.32,
          Max(6.0, Container.PixelsHeight * (InsetBottomPx * 0.28 / Max(1, HeightPx)))),
          Vector4(0.92, 0.95, 1.0, 0.55));
    end;
  end;

  if Frame.FShowAnnotationPinsOverlay and
     (Frame.CurrentViewport <> nil) and (Frame.CurrentViewport.InternalCamera <> nil) then
  begin
    RenderAnnotationPinsOverlay(Frame.CurrentViewport);
  end;

  if Frame.FShowStreamingZonesOverlay and
     (Frame.CurrentViewport <> nil) and (Frame.CurrentViewport.InternalCamera <> nil) then
  begin
    RenderStreamingZonesOverlay(Frame.CurrentViewport);
    RenderNavNetworkOverlay(Frame.CurrentViewport);
    RenderAudioZonesOverlay(Frame.CurrentViewport);
    RenderPostProcessVolumesOverlay(Frame.CurrentViewport);
    RenderSplinePathsOverlay(Frame.CurrentViewport);
    RenderDecalProjectorsOverlay(Frame.CurrentViewport);
    RenderTimeOfDayCompassOverlay(Frame.CurrentViewport);
    RenderSnapSocketsOverlay(Frame.CurrentViewport);
    RenderNpcDialogueOverlay(Frame.CurrentViewport);
    RenderFoliageBiomesOverlay(Frame.CurrentViewport);
    RenderIkRigsOverlay(Frame.CurrentViewport);
    RenderDestructiblesOverlay(Frame.CurrentViewport);
  end;

  if (Frame.TransformManipulate <> nil) and
     Frame.TransformManipulate.IsDraggingGizmo and
     (Frame.TransformManipulate.CurrentDragSummary <> '') then
  begin
    LabelGizmoDragHud.Caption := Frame.TransformManipulate.CurrentDragSummary;
    RectGizmoDragHud.Exists := true;
    RectGizmoDragHud.Width := LabelGizmoDragHud.EffectiveWidth + 14;
    RectGizmoDragHud.Height := LabelGizmoDragHud.EffectiveHeight + 8;
    RectGizmoDragHud.Anchor(hpLeft,
      Clamped(Round(Container.MousePosition.X - RectGizmoDragHud.Width / 2),
        4, Max(4, Container.PixelsWidth - Round(RectGizmoDragHud.Width) - 4)));
    RectGizmoDragHud.Anchor(vpBottom,
      Clamped(Round(Container.MousePosition.Y + 26),
        4, Max(4, Container.PixelsHeight - Round(RectGizmoDragHud.Height) - 4)));
  end else
    RectGizmoDragHud.Exists := false;

  RectStatistics.Exists := Frame.EffectiveShowStatistics;
  if RectStatistics.Exists then
  begin
    LabelStatistics.Caption := StatisticsToString;
  end;
end;

{ TDesignFrame --------------------------------------------------------------- }

constructor TDesignFrame.Create(TheOwner: TComponent);

  function CommonInspectorCreate: TCastleObjectInspector;
  begin
    Result := TCastleObjectInspector.Create(Self);
    Result.PropertyEditorHook := PropertyEditorHook;
    Result.Align := alClient;
    Result.OnModified := @PropertyGridModified;
    Result.CheckboxForBoolean := true;
    Result.PreferredSplitterX := 150;
    Result.ValueFont.Bold := true;
    Result.ShowGutter := false;
    Result.ReadOnlyColor := clWindowText;

    if UseIconsAndColorsForDarkTheme then
    begin
      Result.GutterColor := $9EFFFF;
      Result.ValueFont.Color := $9EFFFF;
      Result.SubPropertiesColor := clWindowText;
      Result.ReferencesColor := $9EFFFF;
    end;
  end;
var
  I: Integer;
begin
  inherited;

  LastSelected := TComponentList.Create(false);
  FShowNonVisualComponents := true;
  FLockedComponents := TComponentList.Create(false);
  FFavoriteComponents := TComponentList.Create(false);
  FComponentNotes := TStringList.Create;
  FComponentPresets := TStringList.Create;
  FSandboxManager := TDesignSandboxManager.Create;
  FSandboxesLoadedFile := '';
  FTerrainBrushActive := false;
  FTerrainBrushTool := tebtRaise;
  FTerrainBrushRadius := 12.0;
  FTerrainBrushStrength := 0.60;
  FTerrainBrushHasHover := false;
  FTerrainBrushMouseDown := false;
  FScatterBrushActive := false;
  FScatterBrushTool := sebtPaint;
  FScatterSettings := TPCGScatterBrushSettings.Default;
  FScatterPrototype := nil;
  FScatterTargetGroup := nil;
  FScatterBrushHasHover := false;
  FScatterBrushHoverNormal := Vector3(0, 1, 0);
  FScatterBrushMouseDown := false;
  FScatterStrokeMutated := false;
  FShowLightBudgetOverlay := false;
  FShowAnnotationPinsOverlay := true;
  for I := 1 to 5 do
    FComponentColorTags[I] := TComponentList.Create(false);
  for I := 0 to 9 do
    FSelectionSets[I] := TStringList.Create;
  for I := 0 to High(FSelectionHistory) do
    FSelectionHistory[I] := TStringList.Create;
  FSelectionHistoryCount := 0;
  FSelectionHistoryIndex := -1;
  FNavigatingSelectionHistory := false;

  PropertyEditorHook := TCastlePropertyEditorHook.Create(Self);

  FComponentEditorDesigner := TConcreteEditorDesigner.Create(Self, PropertyEditorHook);

  FUndoSystem := TUndoSystem.Create(Self);

  Inspector[itBasic] := CommonInspectorCreate;
  Inspector[itBasic].Parent := TabBasic;
  Inspector[itBasic].OnEditorFilter := @InspectorBasicFilter;
  Inspector[itBasic].Filter := tkProperties;

  Inspector[itLayout] := CommonInspectorCreate;
  Inspector[itLayout].Parent := TabLayout;
  Inspector[itLayout].OnEditorFilter := @InspectorLayoutFilter;
  Inspector[itLayout].Filter := tkProperties;
  Inspector[itLayout].Align := alBottom;
  Inspector[itLayout].AnchorToNeighbour(akTop, 0, PanelLayoutTop);

  Inspector[itAll] := CommonInspectorCreate;
  Inspector[itAll].OnEditorFilter := @InspectorAllFilter;
  Inspector[itAll].Parent := TabAll;
  Inspector[itAll].Filter := tkProperties;

  if LabelEventsInfo <> nil then
    LabelEventsInfo.Caption :=
      'Assign events in Pascal code (TCastleView.Start). Select an event row below and click "Copy Event Stub", or click "View & Event Code..." for full view boilerplate.';

  if PanelEventsInfo <> nil then
  begin
    PanelEventsButtons := TPanel.Create(Self);
    PanelEventsButtons.Align := alTop;
    PanelEventsButtons.AutoSize := true;
    PanelEventsButtons.BevelOuter := bvNone;
    PanelEventsButtons.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    PanelEventsButtons.ChildSizing.ControlsPerLine := 2;
    PanelEventsButtons.ChildSizing.HorizontalSpacing := 6;
    PanelEventsButtons.ChildSizing.LeftRightSpacing := 8;
    PanelEventsButtons.ChildSizing.TopBottomSpacing := 4;
    PanelEventsButtons.Parent := PanelEventsInfo;

    ButtonCopyEventStub := TSpeedButton.Create(Self);
    ButtonCopyEventStub.Caption := 'Copy Event Stub';
    ButtonCopyEventStub.Hint := 'Copy ready-to-paste Pascal method declaration, Start assignment, and handler implementation for the selected event row (or component default event)';
    ButtonCopyEventStub.ShowHint := true;
    ButtonCopyEventStub.AutoSize := true;
    ButtonCopyEventStub.OnClick := @ButtonCopyEventStubClick;
    ButtonCopyEventStub.Parent := PanelEventsButtons;

    ButtonOpenPascalCodeGen := TSpeedButton.Create(Self);
    ButtonOpenPascalCodeGen.Caption := 'View & Event Code...';
    ButtonOpenPascalCodeGen.Hint := 'Open the Pascal TCastleView & Event Handler Code Generator dialog';
    ButtonOpenPascalCodeGen.ShowHint := true;
    ButtonOpenPascalCodeGen.AutoSize := true;
    ButtonOpenPascalCodeGen.OnClick := @ButtonOpenPascalCodeGenClick;
    ButtonOpenPascalCodeGen.Parent := PanelEventsButtons;
  end;

  Inspector[itEvents] := CommonInspectorCreate;
  Inspector[itEvents].OnEditorFilter := @InspectorAllFilter;
  Inspector[itEvents].Parent := TabEvents;
  Inspector[itEvents].Filter := tkMethods;
  Inspector[itEvents].AnchorToNeighbour(akTop, 0, PanelEventsInfo);

  CastleControl := TCastleControl.Create(Self);
  CastleControl.AutoFocus := true; // needed on Windows to receive AWSD, Ctrl+Z...
  CastleControl.Align := alClient;
  CastleControl.OnDragOver := @CastleControlDragOver;
  CastleControl.OnDragDrop := @CastleControlDragDrop;
  CastleControl.Parent := PanelMiddle; // set Parent last, following https://wiki.freepascal.org/LCL_Tips#Set_the_Parent_as_last

  {$ifdef DEBUG_GIZMO_PICK}
  TCastleControl.MainControl := CastleControl;
  {$endif DEBUG_GIZMO_PICK}

  FDesignerLayer := TDesignerLayer.Create(Self);
  FDesignerLayer.Frame := Self;
  FDesignerLayer.OnUpdate := @CastleControlUpdate;
  FDesignerLayer.OnGLContextOpen := @CastleControlGLContextOpen;
  CastleControl.Controls.InsertFront(FDesignerLayer);

  // It's too easy to change it visually and forget, so we set it from code
  ControlProperties.ActivePage := TabBasic;

  TreeNodeMap := TTreeNodeMap.Create;

  SelfAnchorsFrame.OnAnchorChange := @FrameAnchorsChange;
  ParentAnchorsFrame.OnAnchorChange := @FrameAnchorsChange;

  TransformHover := TCastleTransformHover.Create(Self);
  TransformManipulate := TCastleTransformManipulate.Create(Self);
  TransformManipulate.OnTransformModifyBegin := @GizmoTransformModifyBegin;
  TransformManipulate.OnTransformModified := @GizmoTransformModified;
  TransformManipulate.OnTransformModifyEnd := @GizmoTransformModifyEnd;

  ButtonUniversalMode := TSpeedButton.Create(Self);
  ButtonUniversalMode.Caption := 'TRS';
  ButtonUniversalMode.Hint := 'Universal Combined Gizmo: Move, 2-Axis Planar Drag, Rotate & Scale in one gizmo.' + NL +
    'Hold "Shift" to transform without changing selection. Press "Space" to cycle gizmo modes.' + NL + NL +
    '(Alt+6)';
  ButtonUniversalMode.ShowHint := true;
  ButtonUniversalMode.AllowAllUp := true;
  ButtonUniversalMode.GroupIndex := 7;
  ButtonUniversalMode.AutoSize := true;
  ButtonUniversalMode.Constraints.MinHeight := 33;
  ButtonUniversalMode.Constraints.MinWidth := 40;
  ButtonUniversalMode.BorderSpacing.Left := 2;
  ButtonUniversalMode.OnClick := @ButtonUniversalModeClick;
  ButtonUniversalMode.Parent := PanelMiddleTop;
  if ButtonScaleMode.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonUniversalMode,
      PanelMiddleTop.GetControlIndex(ButtonScaleMode) + 1);

  ButtonStudioHub := TSpeedButton.Create(Self);
  ButtonStudioHub.Caption := 'Studios';
  ButtonStudioHub.Font.Style := [Graphics.fsBold];
  ButtonStudioHub.Hint := 'Open Unified Editor Studio Hub & World Readiness Dashboard.' + NL +
    Format('Search and quick-launch all %d Unreal Studios across 6 domains or audit cross-studio integration health.', [TStudioHubManager.StudioCount]);
  ButtonStudioHub.ShowHint := true;
  ButtonStudioHub.AutoSize := true;
  ButtonStudioHub.Constraints.MinHeight := 33;
  ButtonStudioHub.Constraints.MinWidth := 66;
  ButtonStudioHub.BorderSpacing.Left := 4;
  ButtonStudioHub.OnClick := @ButtonStudioHubClick;
  ButtonStudioHub.Parent := PanelMiddleTop;
  if ButtonUniversalMode.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonStudioHub,
      PanelMiddleTop.GetControlIndex(ButtonUniversalMode) + 1);

  ButtonTerrainBrushMode := TSpeedButton.Create(Self);
  ButtonTerrainBrushMode.Caption := 'Terrain';
  ButtonTerrainBrushMode.Hint := 'Toggle Interactive 3D Viewport Terrain Sculpt & Splatmap Layer Brush Mode (Alt+T).' + NL +
    'Sculpt Raise/Lower/Smooth/Flatten non-destructively or paint 4-channel RGBA Splatmap weights directly on TCastleTerrain.';
  ButtonTerrainBrushMode.ShowHint := true;
  ButtonTerrainBrushMode.AllowAllUp := true;
  ButtonTerrainBrushMode.GroupIndex := 903;
  ButtonTerrainBrushMode.AutoSize := true;
  ButtonTerrainBrushMode.Constraints.MinHeight := 33;
  ButtonTerrainBrushMode.Constraints.MinWidth := 56;
  ButtonTerrainBrushMode.BorderSpacing.Left := 4;
  ButtonTerrainBrushMode.OnClick := @ButtonTerrainBrushModeClick;
  ButtonTerrainBrushMode.Parent := PanelMiddleTop;
  if ButtonStudioHub.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonTerrainBrushMode,
      PanelMiddleTop.GetControlIndex(ButtonStudioHub) + 1);

  CreateTerrainBrushToolbar;

  ButtonScatterBrushMode := TSpeedButton.Create(Self);
  ButtonScatterBrushMode.Caption := 'Scatter';
  ButtonScatterBrushMode.Hint := 'Toggle Interactive 3D PCG / Foliage Scatter Brush Mode (Alt+P).' + NL +
    'Paint surface-aligned Poisson-spaced prop/foliage instances across terrain & meshes, pin manual hero overrides ([Pinned]), and non-destructively re-scatter unpinned instances.';
  ButtonScatterBrushMode.ShowHint := true;
  ButtonScatterBrushMode.AllowAllUp := true;
  ButtonScatterBrushMode.GroupIndex := 905;
  ButtonScatterBrushMode.AutoSize := true;
  ButtonScatterBrushMode.Constraints.MinHeight := 33;
  ButtonScatterBrushMode.Constraints.MinWidth := 56;
  ButtonScatterBrushMode.BorderSpacing.Left := 2;
  ButtonScatterBrushMode.OnClick := @ButtonScatterBrushModeClick;
  ButtonScatterBrushMode.Parent := PanelMiddleTop;
  if ButtonTerrainBrushMode.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonScatterBrushMode,
      PanelMiddleTop.GetControlIndex(ButtonTerrainBrushMode) + 1);

  CreateScatterBrushToolbar;

  ButtonNprShaderStudio := TSpeedButton.Create(Self);
  ButtonNprShaderStudio.Caption := 'NPR / Lights';
  ButtonNprShaderStudio.Hint := 'Open Stylized / NPR Shader Effect Studio & Light/Shadow Budget Complexity Visualizer.' + NL +
    'Attach non-destructive Cel/Toon, Fresnel Rim, Dissolve, Gooch, or Ink Outline shaders, and inspect 3D multi-light overlap hotspots.';
  ButtonNprShaderStudio.ShowHint := true;
  ButtonNprShaderStudio.AutoSize := true;
  ButtonNprShaderStudio.Constraints.MinHeight := 33;
  ButtonNprShaderStudio.Constraints.MinWidth := 68;
  ButtonNprShaderStudio.BorderSpacing.Left := 2;
  ButtonNprShaderStudio.OnClick := @ButtonNprShaderStudioClick;
  ButtonNprShaderStudio.Parent := PanelMiddleTop;
  if ButtonScatterBrushMode.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonNprShaderStudio,
      PanelMiddleTop.GetControlIndex(ButtonScatterBrushMode) + 1);

  ButtonReviewPins := TSpeedButton.Create(Self);
  ButtonReviewPins.Caption := 'Pins';
  ButtonReviewPins.Hint := 'Open Spatial Viewport Annotations ("Canvas Pins") & Review Bookmarks Manager.' + NL +
    'Shift+Click drops a new 3D Review Pin ahead of the current camera and saves a camera viewpoint bookmark.';
  ButtonReviewPins.ShowHint := true;
  ButtonReviewPins.AutoSize := true;
  ButtonReviewPins.Constraints.MinHeight := 33;
  ButtonReviewPins.Constraints.MinWidth := 44;
  ButtonReviewPins.BorderSpacing.Left := 2;
  ButtonReviewPins.OnClick := @ButtonReviewPinsClick;
  ButtonReviewPins.Parent := PanelMiddleTop;
  if ButtonNprShaderStudio.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonReviewPins,
      PanelMiddleTop.GetControlIndex(ButtonNprShaderStudio) + 1);

  ButtonWorldMinimap := TSpeedButton.Create(Self);
  ButtonWorldMinimap.Caption := 'Minimap';
  ButtonWorldMinimap.Hint := 'Open World Partition 2D Minimap & Streaming Zones Studio.' + NL +
    'Shift+Click: Immediately simulate TCastleStreamingZone load/unload hysteresis at current 3D camera.';
  ButtonWorldMinimap.ShowHint := true;
  ButtonWorldMinimap.AutoSize := true;
  ButtonWorldMinimap.Constraints.MinHeight := 33;
  ButtonWorldMinimap.Constraints.MinWidth := 58;
  ButtonWorldMinimap.BorderSpacing.Left := 2;
  ButtonWorldMinimap.OnClick := @ButtonWorldMinimapClick;
  ButtonWorldMinimap.Parent := PanelMiddleTop;
  if ButtonReviewPins.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonWorldMinimap,
      PanelMiddleTop.GetControlIndex(ButtonReviewPins) + 1);

  ButtonPieLiveGraphDebugger := TSpeedButton.Create(Self);
  ButtonPieLiveGraphDebugger.Caption := 'PIE Debug';
  ButtonPieLiveGraphDebugger.Hint := 'UE 5.5 Play-In-Editor Bi-Directional Multi-Graph Live Wire Debugger' + NL +
    'Inspect live Blueprint, BehaviorTree, StateTree & AnimBP glowing wires, F9/Data breakpoints, F5/F10 & VisLog scrubber';
  ButtonPieLiveGraphDebugger.ShowHint := true;
  ButtonPieLiveGraphDebugger.AutoSize := true;
  ButtonPieLiveGraphDebugger.Constraints.MinHeight := 30;
  ButtonPieLiveGraphDebugger.Constraints.MinWidth := 68;
  ButtonPieLiveGraphDebugger.BorderSpacing.Left := 2;
  ButtonPieLiveGraphDebugger.OnClick := @ButtonPieLiveGraphDebuggerClick;
  ButtonPieLiveGraphDebugger.Parent := PanelMiddleTop;
  if ButtonWorldMinimap.Parent = PanelMiddleTop then
    PanelMiddleTop.SetControlIndex(ButtonPieLiveGraphDebugger,
      PanelMiddleTop.GetControlIndex(ButtonWorldMinimap) + 1);

  ButtonCoordSpace := TSpeedButton.Create(Self);
  ButtonCoordSpace.Caption := 'Local';
  ButtonCoordSpace.Hint := 'Toggle 3D gizmo coordinate space between Local and World (Shortcut: Ctrl+~)';
  ButtonCoordSpace.ShowHint := true;
  ButtonCoordSpace.AutoSize := true;
  ButtonCoordSpace.Constraints.MinHeight := 33;
  ButtonCoordSpace.Constraints.MinWidth := 54;
  ButtonCoordSpace.BorderSpacing.Left := 8;
  ButtonCoordSpace.OnClick := @ButtonCoordSpaceClick;
  ButtonCoordSpace.Parent := PanelMiddleTop;

  ButtonPivotMode := TSpeedButton.Create(Self);
  ButtonPivotMode.Caption := 'Pivot: Primary';
  ButtonPivotMode.Hint := 'Toggle multi-selection rotation pivot between Primary Selected object and Selection Center';
  ButtonPivotMode.ShowHint := true;
  ButtonPivotMode.AutoSize := true;
  ButtonPivotMode.Constraints.MinHeight := 33;
  ButtonPivotMode.Constraints.MinWidth := 82;
  ButtonPivotMode.BorderSpacing.Left := 4;
  ButtonPivotMode.OnClick := @ButtonPivotModeClick;
  ButtonPivotMode.Parent := PanelMiddleTop;

  ButtonGizmoSize := TSpeedButton.Create(Self);
  ButtonGizmoSize.Caption := 'Gizmo: 100%';
  ButtonGizmoSize.Hint := 'Cycle 3D Gizmo Screen Size & Hit-Target Scale (Click: 75% / 100% / 125% / 150% / 200% / 50% | Shift-click: Reset 100% | Shortcuts: Alt+- / Alt+=)';
  ButtonGizmoSize.ShowHint := true;
  ButtonGizmoSize.AutoSize := true;
  ButtonGizmoSize.Constraints.MinHeight := 33;
  ButtonGizmoSize.Constraints.MinWidth := 74;
  ButtonGizmoSize.BorderSpacing.Left := 4;
  ButtonGizmoSize.OnClick := @ButtonGizmoSizeClick;
  ButtonGizmoSize.Parent := PanelMiddleTop;
  UpdateGizmoSizeButtonCaption;

  LabelHeader3DSnap := TLabel.Create(Self);
  LabelHeader3DSnap.Caption := '3D snap:';
  LabelHeader3DSnap.Layout := tlCenter;
  LabelHeader3DSnap.BorderSpacing.Left := 8;
  LabelHeader3DSnap.BorderSpacing.Right := 4;
  LabelHeader3DSnap.Parent := PanelMiddleTop;

  PanelSpinEditSnap3D := TPanel.Create(Self);
  PanelSpinEditSnap3D.AutoSize := true;
  PanelSpinEditSnap3D.BevelOuter := bvNone;
  PanelSpinEditSnap3D.BorderSpacing.CellAlignHorizontal := ccaCenter;
  PanelSpinEditSnap3D.BorderSpacing.CellAlignVertical := ccaCenter;
  PanelSpinEditSnap3D.Parent := PanelMiddleTop;

  SpinEditSnap3D := TFloatSpinEdit.Create(Self);
  SpinEditSnap3D.DecimalPlaces := 2;
  SpinEditSnap3D.Increment := 0.5;
  SpinEditSnap3D.MinValue := 0;
  SpinEditSnap3D.MaxValue := 1000;
  SpinEditSnap3D.Value := 0;
  SpinEditSnap3D.Width := 68;
  SpinEditSnap3D.Hint := '3D Gizmo Snap step (0 = disabled). Snaps 3D translation units, rotation degrees (or 15 deg when <= 1), and scale increments.';
  SpinEditSnap3D.ShowHint := true;
  SpinEditSnap3D.OnChange := @SpinEditSnap3DChange;
  SpinEditSnap3D.Parent := PanelSpinEditSnap3D;

  ButtonSnapPreset := TSpeedButton.Create(Self);
  ButtonSnapPreset.Caption := 'Snap: Off';
  ButtonSnapPreset.Hint := 'Cycle 3D Viewport Snap Presets (Click: Grid 0/0.25/0.5/1/5/10/50/100 | Shift-click: Angle 0/5/10/15/30/45/90 deg | Ctrl-click: Scale 0/0.05/0.1/0.25/0.5/1.0)';
  ButtonSnapPreset.ShowHint := true;
  ButtonSnapPreset.AutoSize := true;
  ButtonSnapPreset.Constraints.MinHeight := 33;
  ButtonSnapPreset.Constraints.MinWidth := 68;
  ButtonSnapPreset.BorderSpacing.Left := 4;
  ButtonSnapPreset.OnClick := @ButtonSnapPresetClick;
  ButtonSnapPreset.Parent := PanelMiddleTop;
  UpdateSnapPresetButtonCaption;

  ButtonViewMode := TSpeedButton.Create(Self);
  ButtonViewMode.Caption := 'View: Lit';
  ButtonViewMode.Hint := 'Cycle viewport rendering mode: Lit -> Unlit -> Wireframe -> Solid Wireframe (Ctrl+T)';
  ButtonViewMode.ShowHint := true;
  ButtonViewMode.AutoSize := true;
  ButtonViewMode.Constraints.MinHeight := 33;
  ButtonViewMode.Constraints.MinWidth := 68;
  ButtonViewMode.BorderSpacing.Left := 8;
  ButtonViewMode.OnClick := @ButtonViewModeClick;
  ButtonViewMode.Parent := PanelMiddleTop;
  UpdateViewModeButtonCaption;

  ButtonShowStats := TSpeedButton.Create(Self);
  ButtonShowStats.Caption := 'Stats';
  ButtonShowStats.Hint := 'Toggle real-time Viewport Statistics HUD overlay (FPS, Draw Calls, Shapes, Active Transform Info)';
  ButtonShowStats.ShowHint := true;
  ButtonShowStats.AllowAllUp := true;
  ButtonShowStats.GroupIndex := 901;
  ButtonShowStats.AutoSize := true;
  ButtonShowStats.Constraints.MinHeight := 33;
  ButtonShowStats.Constraints.MinWidth := 48;
  ButtonShowStats.BorderSpacing.Left := 4;
  ButtonShowStats.OnClick := @ButtonShowStatsClick;
  ButtonShowStats.Parent := PanelMiddleTop;

  ButtonSceneStats := TSpeedButton.Create(Self);
  ButtonSceneStats.Caption := 'Audit';
  ButtonSceneStats.Hint := 'Open Scene & Asset Statistics / Map-Check Reference Audit Dialog (Alt+A): view vertex/triangle counts, asset URLs, and health warnings';
  ButtonSceneStats.ShowHint := true;
  ButtonSceneStats.AutoSize := true;
  ButtonSceneStats.Constraints.MinHeight := 33;
  ButtonSceneStats.Constraints.MinWidth := 48;
  ButtonSceneStats.BorderSpacing.Left := 4;
  ButtonSceneStats.OnClick := @ButtonSceneStatsClick;
  ButtonSceneStats.Parent := PanelMiddleTop;

  ButtonCameraSettings := TSpeedButton.Create(Self);
  ButtonCameraSettings.Caption := 'Cam...';
  ButtonCameraSettings.Hint := 'Open Viewport Camera Settings Dialog: adjust Field of View (FOV), Near/Far Clipping Planes, Navigation Move Speed, and Headlight';
  ButtonCameraSettings.ShowHint := true;
  ButtonCameraSettings.AutoSize := true;
  ButtonCameraSettings.Constraints.MinHeight := 33;
  ButtonCameraSettings.Constraints.MinWidth := 48;
  ButtonCameraSettings.BorderSpacing.Left := 4;
  ButtonCameraSettings.OnClick := @ButtonCameraSettingsClick;
  ButtonCameraSettings.Parent := PanelMiddleTop;

  ButtonCaptureScreenshot := TSpeedButton.Create(Self);
  ButtonCaptureScreenshot.Caption := 'Shot';
  ButtonCaptureScreenshot.Hint := 'Capture Viewport Screenshot to PNG Image (Click: Clean render without editor overlays | Shift-click: Include editor gizmos/HUD overlays)';
  ButtonCaptureScreenshot.ShowHint := true;
  ButtonCaptureScreenshot.AutoSize := true;
  ButtonCaptureScreenshot.Constraints.MinHeight := 33;
  ButtonCaptureScreenshot.Constraints.MinWidth := 44;
  ButtonCaptureScreenshot.BorderSpacing.Left := 4;
  ButtonCaptureScreenshot.OnClick := @ButtonCaptureScreenshotClick;
  ButtonCaptureScreenshot.Parent := PanelMiddleTop;

  ButtonSelBack := TSpeedButton.Create(Self);
  ButtonSelBack.Caption := '<';
  ButtonSelBack.Hint := 'Navigate Back in Selection History (Alt+Left)';
  ButtonSelBack.ShowHint := true;
  ButtonSelBack.AutoSize := true;
  ButtonSelBack.Constraints.MinHeight := 33;
  ButtonSelBack.Constraints.MinWidth := 28;
  ButtonSelBack.BorderSpacing.Left := 6;
  ButtonSelBack.Enabled := false;
  ButtonSelBack.OnClick := @ButtonSelBackClick;
  ButtonSelBack.Parent := PanelMiddleTop;

  ButtonSelForward := TSpeedButton.Create(Self);
  ButtonSelForward.Caption := '>';
  ButtonSelForward.Hint := 'Navigate Forward in Selection History (Alt+Right)';
  ButtonSelForward.ShowHint := true;
  ButtonSelForward.AutoSize := true;
  ButtonSelForward.Constraints.MinHeight := 33;
  ButtonSelForward.Constraints.MinWidth := 28;
  ButtonSelForward.BorderSpacing.Left := 2;
  ButtonSelForward.Enabled := false;
  ButtonSelForward.OnClick := @ButtonSelForwardClick;
  ButtonSelForward.Parent := PanelMiddleTop;

  ButtonShowColliders := TSpeedButton.Create(Self);
  ButtonShowColliders.Caption := 'Colliders';
  ButtonShowColliders.Hint := 'Toggle physics collider wireframe visualization in viewport';
  ButtonShowColliders.ShowHint := true;
  ButtonShowColliders.AllowAllUp := true;
  ButtonShowColliders.GroupIndex := 902;
  ButtonShowColliders.AutoSize := true;
  ButtonShowColliders.Constraints.MinHeight := 33;
  ButtonShowColliders.Constraints.MinWidth := 62;
  ButtonShowColliders.BorderSpacing.Left := 4;
  ButtonShowColliders.OnClick := @ButtonShowCollidersClick;
  ButtonShowColliders.Parent := PanelMiddleTop;

  ButtonQuickAdd := TSpeedButton.Create(Self);
  ButtonQuickAdd.Caption := '+ Add';
  ButtonQuickAdd.Hint := 'Open Quick-Add Component Palette (Shortcut: Ctrl+P in viewport)';
  ButtonQuickAdd.ShowHint := true;
  ButtonQuickAdd.AutoSize := true;
  ButtonQuickAdd.Constraints.MinHeight := 33;
  ButtonQuickAdd.Constraints.MinWidth := 52;
  ButtonQuickAdd.BorderSpacing.Left := 8;
  ButtonQuickAdd.OnClick := @ButtonQuickAddClick;
  ButtonQuickAdd.Parent := PanelMiddleTop;

  ButtonUIScaling := TSpeedButton.Create(Self);
  ButtonUIScaling.Caption := 'UI: 100%';
  ButtonUIScaling.Hint := 'Configure User Interface Scaling (Click: Open UI Scaling dialog | Shift-click: Cycle Enclose / Fit / None)';
  ButtonUIScaling.ShowHint := true;
  ButtonUIScaling.AutoSize := true;
  ButtonUIScaling.Constraints.MinHeight := 33;
  ButtonUIScaling.Constraints.MinWidth := 62;
  ButtonUIScaling.BorderSpacing.Left := 4;
  ButtonUIScaling.OnClick := @ButtonUIScalingClick;
  ButtonUIScaling.Parent := PanelMiddleTop;
  UpdateUIScalingButton;

  ButtonSimulationStep := TSpeedButton.Create(Self);
  ButtonSimulationStep.Caption := 'Step';
  ButtonSimulationStep.Hint := 'Advance physics simulation by a single frame (1/60s)';
  ButtonSimulationStep.ShowHint := true;
  ButtonSimulationStep.AutoSize := true;
  ButtonSimulationStep.Constraints.MinHeight := 33;
  ButtonSimulationStep.Constraints.MinWidth := 46;
  ButtonSimulationStep.BorderSpacing.Left := 4;
  ButtonSimulationStep.Visible := false;
  ButtonSimulationStep.OnClick := @ButtonSimulationStepClick;
  ButtonSimulationStep.Parent := PanelMiddleTop;

  ButtonKeepSimulation := TSpeedButton.Create(Self);
  ButtonKeepSimulation.Caption := 'Keep Sim';
  ButtonKeepSimulation.Hint := 'Stop physics simulation and keep the simulated Transform positions/rotations in the design';
  ButtonKeepSimulation.ShowHint := true;
  ButtonKeepSimulation.AutoSize := true;
  ButtonKeepSimulation.Constraints.MinHeight := 33;
  ButtonKeepSimulation.Constraints.MinWidth := 68;
  ButtonKeepSimulation.BorderSpacing.Left := 4;
  ButtonKeepSimulation.Visible := false;
  ButtonKeepSimulation.OnClick := @ButtonKeepSimulationClick;
  ButtonKeepSimulation.Parent := PanelMiddleTop;

  ButtonSnapToFloor := TButton.Create(Self);
  ButtonSnapToFloor.AutoSize := true;
  ButtonSnapToFloor.Caption := 'Snap to Floor (End)';
  ButtonSnapToFloor.Hint := 'Snap selected 3D transform(s) downward onto the nearest floor surface (Shortcut: End)';
  ButtonSnapToFloor.ShowHint := true;
  ButtonSnapToFloor.OnClick := @ButtonSnapToFloorClick;
  ButtonSnapToFloor.Parent := PanelLayoutTransform;

  ButtonSnapToFloorNormal := TButton.Create(Self);
  ButtonSnapToFloorNormal.AutoSize := true;
  ButtonSnapToFloorNormal.Caption := 'Snap + Normal (Alt+End)';
  ButtonSnapToFloorNormal.Hint := 'Snap selected 3D transform(s) onto the floor surface and align local +Y Up to the surface normal (Shortcut: Alt+End)';
  ButtonSnapToFloorNormal.ShowHint := true;
  ButtonSnapToFloorNormal.OnClick := @ButtonSnapToFloorNormalClick;
  ButtonSnapToFloorNormal.Parent := PanelLayoutTransform;

  ButtonSnapToGrid := TButton.Create(Self);
  ButtonSnapToGrid.AutoSize := true;
  ButtonSnapToGrid.Caption := 'Snap to Grid (Ctrl+End)';
  ButtonSnapToGrid.Hint := 'Snap absolute Translation of selected 3D transform(s) to nearest 3D Snap grid multiple (Shortcut: Ctrl+End)';
  ButtonSnapToGrid.ShowHint := true;
  ButtonSnapToGrid.OnClick := @ButtonSnapToGridClick;
  ButtonSnapToGrid.Parent := PanelLayoutTransform;

  ButtonMoveTransformToView := TButton.Create(Self);
  ButtonMoveTransformToView.AutoSize := true;
  ButtonMoveTransformToView.Caption := 'Move to View';
  ButtonMoveTransformToView.Hint := 'Snap selected 3D transform (light, scene, camera, spawn point) to the current viewport camera position and orientation';
  ButtonMoveTransformToView.ShowHint := true;
  ButtonMoveTransformToView.OnClick := @ButtonMoveTransformToViewClick;
  ButtonMoveTransformToView.Parent := PanelLayoutTransform;

  ButtonCopyTransform := TButton.Create(Self);
  ButtonCopyTransform.AutoSize := true;
  ButtonCopyTransform.Caption := 'Copy Transform';
  ButtonCopyTransform.Hint := 'Copy Transform / UI Layout attributes from selected component (Ctrl+Alt+C)';
  ButtonCopyTransform.ShowHint := true;
  ButtonCopyTransform.OnClick := @ButtonCopyTransformClick;
  ButtonCopyTransform.Parent := PanelLayoutTransform;

  ButtonPasteTransform := TButton.Create(Self);
  ButtonPasteTransform.AutoSize := true;
  ButtonPasteTransform.Caption := 'Paste Transform';
  ButtonPasteTransform.Hint := 'Paste copied Transform (World/Local aware) or UI Layout onto selected components (Ctrl+Alt+V | Shift-click or Ctrl+Alt+Shift+V: Rot+Scale / Size only)';
  ButtonPasteTransform.ShowHint := true;
  ButtonPasteTransform.Enabled := false;
  ButtonPasteTransform.OnClick := @ButtonPasteTransformClick;
  ButtonPasteTransform.Parent := PanelLayoutTransform;

  ButtonAlignX := TButton.Create(Self);
  ButtonAlignX.AutoSize := true;
  ButtonAlignX.Caption := 'Align X';
  ButtonAlignX.Hint := 'Align selected 3D transforms along X (Click: Primary | Shift: Center | Ctrl: Min Face | Alt: Max Face)';
  ButtonAlignX.ShowHint := true;
  ButtonAlignX.Tag := 0;
  ButtonAlignX.OnClick := @ButtonAlignAxisClick;
  ButtonAlignX.Parent := PanelLayoutTransform;

  ButtonAlignY := TButton.Create(Self);
  ButtonAlignY.AutoSize := true;
  ButtonAlignY.Caption := 'Align Y';
  ButtonAlignY.Hint := 'Align selected 3D transforms along Y (Click: Primary | Shift: Center | Ctrl: Min Face | Alt: Max Face)';
  ButtonAlignY.ShowHint := true;
  ButtonAlignY.Tag := 1;
  ButtonAlignY.OnClick := @ButtonAlignAxisClick;
  ButtonAlignY.Parent := PanelLayoutTransform;

  ButtonAlignZ := TButton.Create(Self);
  ButtonAlignZ.AutoSize := true;
  ButtonAlignZ.Caption := 'Align Z';
  ButtonAlignZ.Hint := 'Align selected 3D transforms along Z (Click: Primary | Shift: Center | Ctrl: Min Face | Alt: Max Face)';
  ButtonAlignZ.ShowHint := true;
  ButtonAlignZ.Tag := 2;
  ButtonAlignZ.OnClick := @ButtonAlignAxisClick;
  ButtonAlignZ.Parent := PanelLayoutTransform;

  ButtonDistributeX := TButton.Create(Self);
  ButtonDistributeX.AutoSize := true;
  ButtonDistributeX.Caption := 'Dist X';
  ButtonDistributeX.Hint := 'Evenly distribute 3 or more selected 3D transforms along the X axis';
  ButtonDistributeX.ShowHint := true;
  ButtonDistributeX.Tag := 0;
  ButtonDistributeX.OnClick := @ButtonDistributeAxisClick;
  ButtonDistributeX.Parent := PanelLayoutTransform;

  ButtonDistributeY := TButton.Create(Self);
  ButtonDistributeY.AutoSize := true;
  ButtonDistributeY.Caption := 'Dist Y';
  ButtonDistributeY.Hint := 'Evenly distribute 3 or more selected 3D transforms along the Y axis';
  ButtonDistributeY.ShowHint := true;
  ButtonDistributeY.Tag := 1;
  ButtonDistributeY.OnClick := @ButtonDistributeAxisClick;
  ButtonDistributeY.Parent := PanelLayoutTransform;

  ButtonDistributeZ := TButton.Create(Self);
  ButtonDistributeZ.AutoSize := true;
  ButtonDistributeZ.Caption := 'Dist Z';
  ButtonDistributeZ.Hint := 'Evenly distribute 3 or more selected 3D transforms along the Z axis';
  ButtonDistributeZ.ShowHint := true;
  ButtonDistributeZ.Tag := 2;
  ButtonDistributeZ.OnClick := @ButtonDistributeAxisClick;
  ButtonDistributeZ.Parent := PanelLayoutTransform;

  ButtonStackX := TButton.Create(Self);
  ButtonStackX.AutoSize := true;
  ButtonStackX.Caption := 'Stack X';
  ButtonStackX.Hint := 'Stack 2 or more selected 3D transforms flush edge-to-edge along the X axis using their bounding boxes';
  ButtonStackX.ShowHint := true;
  ButtonStackX.Tag := 0;
  ButtonStackX.OnClick := @ButtonStackAxisClick;
  ButtonStackX.Parent := PanelLayoutTransform;

  ButtonStackY := TButton.Create(Self);
  ButtonStackY.AutoSize := true;
  ButtonStackY.Caption := 'Stack Y';
  ButtonStackY.Hint := 'Stack 2 or more selected 3D transforms flush edge-to-edge along the Y axis using their bounding boxes';
  ButtonStackY.ShowHint := true;
  ButtonStackY.Tag := 1;
  ButtonStackY.OnClick := @ButtonStackAxisClick;
  ButtonStackY.Parent := PanelLayoutTransform;

  ButtonStackZ := TButton.Create(Self);
  ButtonStackZ.AutoSize := true;
  ButtonStackZ.Caption := 'Stack Z';
  ButtonStackZ.Hint := 'Stack 2 or more selected 3D transforms flush edge-to-edge along the Z axis using their bounding boxes';
  ButtonStackZ.ShowHint := true;
  ButtonStackZ.Tag := 2;
  ButtonStackZ.OnClick := @ButtonStackAxisClick;
  ButtonStackZ.Parent := PanelLayoutTransform;

  ButtonMirrorX := TButton.Create(Self);
  ButtonMirrorX.AutoSize := true;
  ButtonMirrorX.Caption := 'Mirror X';
  ButtonMirrorX.Hint := 'Mirror selected 3D transform(s) across the X axis (physics-safe orientation reflection)';
  ButtonMirrorX.ShowHint := true;
  ButtonMirrorX.Tag := 0;
  ButtonMirrorX.OnClick := @ButtonMirrorAxisClick;
  ButtonMirrorX.Parent := PanelLayoutTransform;

  ButtonMirrorY := TButton.Create(Self);
  ButtonMirrorY.AutoSize := true;
  ButtonMirrorY.Caption := 'Mirror Y';
  ButtonMirrorY.Hint := 'Mirror selected 3D transform(s) across the Y axis (physics-safe orientation reflection)';
  ButtonMirrorY.ShowHint := true;
  ButtonMirrorY.Tag := 1;
  ButtonMirrorY.OnClick := @ButtonMirrorAxisClick;
  ButtonMirrorY.Parent := PanelLayoutTransform;

  ButtonMirrorZ := TButton.Create(Self);
  ButtonMirrorZ.AutoSize := true;
  ButtonMirrorZ.Caption := 'Mirror Z';
  ButtonMirrorZ.Hint := 'Mirror selected 3D transform(s) across the Z axis (physics-safe orientation reflection)';
  ButtonMirrorZ.ShowHint := true;
  ButtonMirrorZ.Tag := 2;
  ButtonMirrorZ.OnClick := @ButtonMirrorAxisClick;
  ButtonMirrorZ.Parent := PanelLayoutTransform;

  ButtonRotate90Y := TButton.Create(Self);
  ButtonRotate90Y.AutoSize := true;
  ButtonRotate90Y.Caption := 'Rot 90° Y';
  ButtonRotate90Y.Hint := 'Rotate selected 3D transform(s) by an exact 90-degree step around the Y (Up) axis';
  ButtonRotate90Y.ShowHint := true;
  ButtonRotate90Y.OnClick := @ButtonRotate90YClick;
  ButtonRotate90Y.Parent := PanelLayoutTransform;

  ButtonRandomizeTransform := TButton.Create(Self);
  ButtonRandomizeTransform.AutoSize := true;
  ButtonRandomizeTransform.Caption := 'Randomize';
  ButtonRandomizeTransform.Hint := 'Randomize Yaw rotation (0..360 deg) and uniform Scale (0.85..1.15) of selected 3D transform(s) for level set-dressing';
  ButtonRandomizeTransform.ShowHint := true;
  ButtonRandomizeTransform.OnClick := @ButtonRandomizeTransformClick;
  ButtonRandomizeTransform.Parent := PanelLayoutTransform;

  ButtonArrayDuplicate := TButton.Create(Self);
  ButtonArrayDuplicate.AutoSize := true;
  ButtonArrayDuplicate.Caption := 'Array Dup...';
  ButtonArrayDuplicate.Hint := 'Duplicate selected 3D transform(s) N times with cumulative X/Y/Z offset and Yaw rotation step (Shortcut: Ctrl+Shift+D)';
  ButtonArrayDuplicate.ShowHint := true;
  ButtonArrayDuplicate.OnClick := @ButtonArrayDuplicateClick;
  ButtonArrayDuplicate.Parent := PanelLayoutTransform;

  ButtonRadialDuplicate := TButton.Create(Self);
  ButtonRadialDuplicate.Align := alTop;
  ButtonRadialDuplicate.AutoSize := true;
  ButtonRadialDuplicate.Caption := 'Radial Dup...';
  ButtonRadialDuplicate.Hint := 'Radial / circular array duplicate selected TCastleTransform component(s) around a circle or arc (Ctrl+Alt+D)';
  ButtonRadialDuplicate.ShowHint := true;
  ButtonRadialDuplicate.BorderSpacing.Around := 2;
  ButtonRadialDuplicate.OnClick := @ButtonRadialDuplicateClick;
  ButtonRadialDuplicate.Parent := PanelLayoutTransform;

  ButtonGridDuplicate := TButton.Create(Self);
  ButtonGridDuplicate.Align := alTop;
  ButtonGridDuplicate.AutoSize := true;
  ButtonGridDuplicate.Caption := 'Grid Dup...';
  ButtonGridDuplicate.Hint := '2D / 3D grid array duplicate selected TCastleTransform component(s) into Nx * Ny * Nz lattice (Ctrl+Alt+G)';
  ButtonGridDuplicate.ShowHint := true;
  ButtonGridDuplicate.BorderSpacing.Around := 2;
  ButtonGridDuplicate.OnClick := @ButtonGridDuplicateClick;
  ButtonGridDuplicate.Parent := PanelLayoutTransform;

  ButtonScatterDuplicate := TButton.Create(Self);
  ButtonScatterDuplicate.Align := alTop;
  ButtonScatterDuplicate.AutoSize := true;
  ButtonScatterDuplicate.Caption := 'Scatter Dup...';
  ButtonScatterDuplicate.Hint := 'Scatter-duplicate selected TCastleTransform(s) randomly within a radius with random Yaw/Scale and automatic floor snapping (Ctrl+Alt+S)';
  ButtonScatterDuplicate.ShowHint := true;
  ButtonScatterDuplicate.BorderSpacing.Around := 2;
  ButtonScatterDuplicate.OnClick := @ButtonScatterDuplicateClick;
  ButtonScatterDuplicate.Parent := PanelLayoutTransform;

  ButtonProjectAlongView := TButton.Create(Self);
  ButtonProjectAlongView.Align := alTop;
  ButtonProjectAlongView.AutoSize := true;
  ButtonProjectAlongView.Caption := 'Project Along View';
  ButtonProjectAlongView.Hint := 'Project selected TCastleTransform(s) along the viewport camera forward direction onto hit geometry (Ctrl+Shift+End; hold Shift/Alt to align +Y to surface normal)';
  ButtonProjectAlongView.ShowHint := true;
  ButtonProjectAlongView.BorderSpacing.Around := 2;
  ButtonProjectAlongView.OnClick := @ButtonProjectAlongViewClick;
  ButtonProjectAlongView.Parent := PanelLayoutTransform;

  ButtonSwapPositions := TButton.Create(Self);
  ButtonSwapPositions.Align := alTop;
  ButtonSwapPositions.AutoSize := true;
  ButtonSwapPositions.Caption := 'Swap Pos';
  ButtonSwapPositions.Hint := 'Swap world-space positions of selected 3D transforms (2 objects swap, 3+ objects cycle) (Ctrl+Shift+S)';
  ButtonSwapPositions.ShowHint := true;
  ButtonSwapPositions.BorderSpacing.Around := 2;
  ButtonSwapPositions.OnClick := @ButtonSwapPositionsClick;
  ButtonSwapPositions.Parent := PanelLayoutTransform;

  ButtonMatchSize := TButton.Create(Self);
  ButtonMatchSize.Align := alTop;
  ButtonMatchSize.AutoSize := true;
  ButtonMatchSize.Caption := 'Match Size';
  ButtonMatchSize.Hint := 'Scale selected 3D transforms so their world bounding-box dimensions match the primary selected object (Shift-click to match Y height only)';
  ButtonMatchSize.ShowHint := true;
  ButtonMatchSize.BorderSpacing.Around := 2;
  ButtonMatchSize.OnClick := @ButtonMatchSizeClick;
  ButtonMatchSize.Parent := PanelLayoutTransform;

  ButtonMatchRotation := TButton.Create(Self);
  ButtonMatchRotation.Align := alTop;
  ButtonMatchRotation.AutoSize := true;
  ButtonMatchRotation.Caption := 'Match Rot';
  ButtonMatchRotation.Hint := 'Match world orientation of selected 3D transforms to primary object (Ctrl+Shift+M | Shift-click: Match Pos+Rot | Ctrl-click: Match Pos+Rot+Scale)';
  ButtonMatchRotation.ShowHint := true;
  ButtonMatchRotation.BorderSpacing.Around := 2;
  ButtonMatchRotation.OnClick := @ButtonMatchRotationClick;
  ButtonMatchRotation.Parent := PanelLayoutTransform;

  ButtonArrangeCircle := TButton.Create(Self);
  ButtonArrangeCircle.Align := alTop;
  ButtonArrangeCircle.AutoSize := true;
  ButtonArrangeCircle.Caption := 'Circle Arrange';
  ButtonArrangeCircle.Hint := 'Arrange 2+ selected 3D transforms around a horizontal circle or arc (Alt+Shift+C | Shift-click for Radius/Arc dialog)';
  ButtonArrangeCircle.ShowHint := true;
  ButtonArrangeCircle.BorderSpacing.Around := 2;
  ButtonArrangeCircle.OnClick := @ButtonArrangeCircleClick;
  ButtonArrangeCircle.Parent := PanelLayoutTransform;

  ButtonArrangeGrid := TButton.Create(Self);
  ButtonArrangeGrid.Align := alTop;
  ButtonArrangeGrid.AutoSize := true;
  ButtonArrangeGrid.Caption := 'Grid Arrange';
  ButtonArrangeGrid.Hint := 'Arrange 2+ selected 3D transforms into a 2D/3D grid without duplicating (Alt+Shift+G | Shift-click for Columns/Rows/Spacing dialog)';
  ButtonArrangeGrid.ShowHint := true;
  ButtonArrangeGrid.BorderSpacing.Around := 2;
  ButtonArrangeGrid.OnClick := @ButtonArrangeGridClick;
  ButtonArrangeGrid.Parent := PanelLayoutTransform;

  ButtonExpandPositions := TButton.Create(Self);
  ButtonExpandPositions.Align := alTop;
  ButtonExpandPositions.AutoSize := true;
  ButtonExpandPositions.Caption := 'Expand +25%';
  ButtonExpandPositions.Hint := 'Push selected 3D transform positions 25% outward from selection pivot without scaling objects (Alt+Shift+= | Shift-click: XZ plane only)';
  ButtonExpandPositions.ShowHint := true;
  ButtonExpandPositions.BorderSpacing.Around := 2;
  ButtonExpandPositions.OnClick := @ButtonExpandPositionsClick;
  ButtonExpandPositions.Parent := PanelLayoutTransform;

  ButtonContractPositions := TButton.Create(Self);
  ButtonContractPositions.Align := alTop;
  ButtonContractPositions.AutoSize := true;
  ButtonContractPositions.Caption := 'Contract -20%';
  ButtonContractPositions.Hint := 'Pull selected 3D transform positions 20% inward toward selection pivot without scaling objects (Alt+Shift+- | Shift-click: XZ plane only)';
  ButtonContractPositions.ShowHint := true;
  ButtonContractPositions.BorderSpacing.Around := 2;
  ButtonContractPositions.OnClick := @ButtonContractPositionsClick;
  ButtonContractPositions.Parent := PanelLayoutTransform;

  ButtonResetTransform := TButton.Create(Self);
  ButtonResetTransform.Align := alTop;
  ButtonResetTransform.AutoSize := true;
  ButtonResetTransform.Caption := 'Reset Xform';
  ButtonResetTransform.Hint := 'Reset local Transform on selected objects (Click: All | Shift: Rot+Scale only | Ctrl: Rot only | Shortcuts: Alt+G Pos, Alt+R Rot, Alt+S Scale)';
  ButtonResetTransform.ShowHint := true;
  ButtonResetTransform.BorderSpacing.Around := 2;
  ButtonResetTransform.OnClick := @ButtonResetTransformClick;
  ButtonResetTransform.Parent := PanelLayoutTransform;

  ButtonArrangeLine := TButton.Create(Self);
  ButtonArrangeLine.Align := alTop;
  ButtonArrangeLine.AutoSize := true;
  ButtonArrangeLine.Caption := 'Line Arrange';
  ButtonArrangeLine.Hint := 'Arrange 2+ selected 3D transforms evenly along a straight line between first & last (Alt+Shift+L | Ctrl-click: orient along line | Shift-click: dialog)';
  ButtonArrangeLine.ShowHint := true;
  ButtonArrangeLine.BorderSpacing.Around := 2;
  ButtonArrangeLine.OnClick := @ButtonArrangeLineClick;
  ButtonArrangeLine.Parent := PanelLayoutTransform;

  ButtonSeparateOverlaps := TButton.Create(Self);
  ButtonSeparateOverlaps.Align := alTop;
  ButtonSeparateOverlaps.AutoSize := true;
  ButtonSeparateOverlaps.Caption := 'Depenetrate';
  ButtonSeparateOverlaps.Hint := 'Push apart overlapping selected 3D transforms so their bounding boxes no longer intersect (Alt+Shift+X | Shift-click: Padding/3D dialog)';
  ButtonSeparateOverlaps.ShowHint := true;
  ButtonSeparateOverlaps.BorderSpacing.Around := 2;
  ButtonSeparateOverlaps.OnClick := @ButtonSeparateOverlapsClick;
  ButtonSeparateOverlaps.Parent := PanelLayoutTransform;

  ButtonProgressiveXform := TButton.Create(Self);
  ButtonProgressiveXform.Align := alTop;
  ButtonProgressiveXform.AutoSize := true;
  ButtonProgressiveXform.Caption := 'Taper / Spiral...';
  ButtonProgressiveXform.Hint := 'Apply progressive scale gradient (taper) and/or cumulative rotation step (spiral) across 2+ selected transforms (Alt+Shift+T)';
  ButtonProgressiveXform.ShowHint := true;
  ButtonProgressiveXform.BorderSpacing.Around := 2;
  ButtonProgressiveXform.OnClick := @ButtonProgressiveXformClick;
  ButtonProgressiveXform.Parent := PanelLayoutTransform;

  ButtonArrangePath := TButton.Create(Self);
  ButtonArrangePath.Align := alTop;
  ButtonArrangePath.AutoSize := true;
  ButtonArrangePath.Caption := 'Path Arrange';
  ButtonArrangePath.Hint := 'Arrange 2+ selected 3D transforms at equal arc-length intervals along a 3-waypoint polyline (Alt+Shift+P | Shift-click: dialog | Ctrl-click: orient along path)';
  ButtonArrangePath.ShowHint := true;
  ButtonArrangePath.BorderSpacing.Around := 2;
  ButtonArrangePath.OnClick := @ButtonArrangePathClick;
  ButtonArrangePath.Parent := PanelLayoutTransform;

  ButtonArrangeHelix := TButton.Create(Self);
  ButtonArrangeHelix.Align := alTop;
  ButtonArrangeHelix.AutoSize := true;
  ButtonArrangeHelix.Caption := 'Helix Arrange...';
  ButtonArrangeHelix.Hint := 'Arrange 2+ selected 3D transforms along a 3D cylindrical or conical spiral staircase / helix (Alt+Shift+H)';
  ButtonArrangeHelix.ShowHint := true;
  ButtonArrangeHelix.BorderSpacing.Around := 2;
  ButtonArrangeHelix.OnClick := @ButtonArrangeHelixClick;
  ButtonArrangeHelix.Parent := PanelLayoutTransform;

  ButtonCenterPivotOnChildren := TButton.Create(Self);
  ButtonCenterPivotOnChildren.Align := alTop;
  ButtonCenterPivotOnChildren.AutoSize := true;
  ButtonCenterPivotOnChildren.Caption := 'Center Parent Origin';
  ButtonCenterPivotOnChildren.Hint := 'Snap selected parent transform origin to the world bounding-box center of its direct children without moving the children (Alt+Shift+O | Shift-click: bottom-center)';
  ButtonCenterPivotOnChildren.ShowHint := true;
  ButtonCenterPivotOnChildren.BorderSpacing.Around := 2;
  ButtonCenterPivotOnChildren.OnClick := @ButtonCenterPivotOnChildrenClick;
  ButtonCenterPivotOnChildren.Parent := PanelLayoutTransform;

  ButtonArrangeArch := TButton.Create(Self);
  ButtonArrangeArch.Align := alTop;
  ButtonArrangeArch.AutoSize := true;
  ButtonArrangeArch.Caption := 'Arch Arrange';
  ButtonArrangeArch.Hint := 'Arrange 2+ selected 3D transforms along a parabolic / quadratic Bezier arch between first & last (Alt+Shift+A | Shift-click: dialog | Ctrl-click: orient along curve)';
  ButtonArrangeArch.ShowHint := true;
  ButtonArrangeArch.BorderSpacing.Around := 2;
  ButtonArrangeArch.OnClick := @ButtonArrangeArchClick;
  ButtonArrangeArch.Parent := PanelLayoutTransform;

  ButtonArrangeSphere := TButton.Create(Self);
  ButtonArrangeSphere.Align := alTop;
  ButtonArrangeSphere.AutoSize := true;
  ButtonArrangeSphere.Caption := 'Sphere / Dome...';
  ButtonArrangeSphere.Hint := 'Arrange 2+ selected 3D transforms evenly over a 3D sphere or dome using a Fibonacci golden-angle lattice (Alt+Shift+S)';
  ButtonArrangeSphere.ShowHint := true;
  ButtonArrangeSphere.BorderSpacing.Around := 2;
  ButtonArrangeSphere.OnClick := @ButtonArrangeSphereClick;
  ButtonArrangeSphere.Parent := PanelLayoutTransform;

  ButtonScaleGroupUp := TButton.Create(Self);
  ButtonScaleGroupUp.Align := alTop;
  ButtonScaleGroupUp.AutoSize := true;
  ButtonScaleGroupUp.Caption := 'Group Scale +25%';
  ButtonScaleGroupUp.Hint := 'Scale both world positions from selection pivot AND local Scale of selected 3D transforms by 1.25x as a cohesive group (Alt+Shift+] | Shift-click: XZ plane only)';
  ButtonScaleGroupUp.ShowHint := true;
  ButtonScaleGroupUp.BorderSpacing.Around := 2;
  ButtonScaleGroupUp.OnClick := @ButtonScaleGroupUpClick;
  ButtonScaleGroupUp.Parent := PanelLayoutTransform;

  ButtonScaleGroupDown := TButton.Create(Self);
  ButtonScaleGroupDown.Align := alTop;
  ButtonScaleGroupDown.AutoSize := true;
  ButtonScaleGroupDown.Caption := 'Group Scale -20%';
  ButtonScaleGroupDown.Hint := 'Scale both world positions from selection pivot AND local Scale of selected 3D transforms by 0.80x as a cohesive group (Alt+Shift+[ | Shift-click: XZ plane only)';
  ButtonScaleGroupDown.ShowHint := true;
  ButtonScaleGroupDown.BorderSpacing.Around := 2;
  ButtonScaleGroupDown.OnClick := @ButtonScaleGroupDownClick;
  ButtonScaleGroupDown.Parent := PanelLayoutTransform;

  ButtonArrangeWave := TButton.Create(Self);
  ButtonArrangeWave.Align := alTop;
  ButtonArrangeWave.AutoSize := true;
  ButtonArrangeWave.Caption := 'Wave Arrange';
  ButtonArrangeWave.Hint := 'Arrange 2+ selected 3D transforms along a sinusoidal wave between first & last (Alt+Shift+W | Shift-click: dialog | Ctrl-click: orient along wave)';
  ButtonArrangeWave.ShowHint := true;
  ButtonArrangeWave.BorderSpacing.Around := 2;
  ButtonArrangeWave.OnClick := @ButtonArrangeWaveClick;
  ButtonArrangeWave.Parent := PanelLayoutTransform;

  ButtonArrangeEllipse := TButton.Create(Self);
  ButtonArrangeEllipse.Align := alTop;
  ButtonArrangeEllipse.AutoSize := true;
  ButtonArrangeEllipse.Caption := 'Ellipse Arrange...';
  ButtonArrangeEllipse.Hint := 'Arrange 2+ selected 3D transforms around a horizontal XZ ellipse or stadium ring (Alt+Shift+E)';
  ButtonArrangeEllipse.ShowHint := true;
  ButtonArrangeEllipse.BorderSpacing.Around := 2;
  ButtonArrangeEllipse.OnClick := @ButtonArrangeEllipseClick;
  ButtonArrangeEllipse.Parent := PanelLayoutTransform;

  ButtonReversePositions := TButton.Create(Self);
  ButtonReversePositions.Align := alTop;
  ButtonReversePositions.AutoSize := true;
  ButtonReversePositions.Caption := 'Reverse Order';
  ButtonReversePositions.Hint := 'Reverse the order of world positions across 2+ selected 3D transforms (Alt+Shift+R | Shift-click: Pos+Rot | Ctrl-click: Pos+Rot+Scale)';
  ButtonReversePositions.ShowHint := true;
  ButtonReversePositions.BorderSpacing.Around := 2;
  ButtonReversePositions.OnClick := @ButtonReversePositionsClick;
  ButtonReversePositions.Parent := PanelLayoutTransform;

  ButtonArrangeDisk := TButton.Create(Self);
  ButtonArrangeDisk.Align := alTop;
  ButtonArrangeDisk.AutoSize := true;
  ButtonArrangeDisk.Caption := 'Disk Arrange...';
  ButtonArrangeDisk.Hint := 'Arrange 2+ selected 3D transforms across a horizontal XZ disk using Vogel''s golden-angle phyllotaxis spiral (Alt+Shift+D)';
  ButtonArrangeDisk.ShowHint := true;
  ButtonArrangeDisk.BorderSpacing.Around := 2;
  ButtonArrangeDisk.OnClick := @ButtonArrangeDiskClick;
  ButtonArrangeDisk.Parent := PanelLayoutTransform;

  ButtonArrangeStairs := TButton.Create(Self);
  ButtonArrangeStairs.Align := alTop;
  ButtonArrangeStairs.AutoSize := true;
  ButtonArrangeStairs.Caption := 'Stair Arrange';
  ButtonArrangeStairs.Hint := 'Arrange 2+ selected 3D transforms as a staircase / stepped ramp between first & last (Alt+Shift+Y | Shift-click: dialog | Ctrl-click: orient horizontally along run)';
  ButtonArrangeStairs.ShowHint := true;
  ButtonArrangeStairs.BorderSpacing.Around := 2;
  ButtonArrangeStairs.OnClick := @ButtonArrangeStairsClick;
  ButtonArrangeStairs.Parent := PanelLayoutTransform;

  ButtonRadialExpand := TButton.Create(Self);
  ButtonRadialExpand.Align := alTop;
  ButtonRadialExpand.AutoSize := true;
  ButtonRadialExpand.Caption := 'Radial +25%';
  ButtonRadialExpand.Hint := 'Expand horizontal XZ radial distance of 2+ selected 3D transforms from selection pivot by +25% while keeping Y elevation unchanged (Alt+Shift+.)';
  ButtonRadialExpand.ShowHint := true;
  ButtonRadialExpand.BorderSpacing.Around := 2;
  ButtonRadialExpand.OnClick := @ButtonRadialExpandClick;
  ButtonRadialExpand.Parent := PanelLayoutTransform;

  ButtonRadialContract := TButton.Create(Self);
  ButtonRadialContract.Align := alTop;
  ButtonRadialContract.AutoSize := true;
  ButtonRadialContract.Caption := 'Radial -20%';
  ButtonRadialContract.Hint := 'Contract horizontal XZ radial distance of 2+ selected 3D transforms toward selection pivot by -20% while keeping Y elevation unchanged (Alt+Shift+,)';
  ButtonRadialContract.ShowHint := true;
  ButtonRadialContract.BorderSpacing.Around := 2;
  ButtonRadialContract.OnClick := @ButtonRadialContractClick;
  ButtonRadialContract.Parent := PanelLayoutTransform;

  ButtonArrangeTorus := TButton.Create(Self);
  ButtonArrangeTorus.Align := alTop;
  ButtonArrangeTorus.AutoSize := true;
  ButtonArrangeTorus.Caption := 'Torus / Coil...';
  ButtonArrangeTorus.Hint := 'Arrange 2+ selected 3D transforms around a 3D torus ring or helical torus coil (Alt+Shift+U)';
  ButtonArrangeTorus.ShowHint := true;
  ButtonArrangeTorus.BorderSpacing.Around := 2;
  ButtonArrangeTorus.OnClick := @ButtonArrangeTorusClick;
  ButtonArrangeTorus.Parent := PanelLayoutTransform;

  ButtonArrangeZigzag := TButton.Create(Self);
  ButtonArrangeZigzag.Align := alTop;
  ButtonArrangeZigzag.AutoSize := true;
  ButtonArrangeZigzag.Caption := 'Zigzag Arrange';
  ButtonArrangeZigzag.Hint := 'Arrange 2+ selected 3D transforms in an alternating zigzag corridor pattern between first & last (Alt+Shift+Z | Shift-click: dialog | Ctrl-click: orient inward to corridor)';
  ButtonArrangeZigzag.ShowHint := true;
  ButtonArrangeZigzag.BorderSpacing.Around := 2;
  ButtonArrangeZigzag.OnClick := @ButtonArrangeZigzagClick;
  ButtonArrangeZigzag.Parent := PanelLayoutTransform;

  ButtonNormalizeSize := TButton.Create(Self);
  ButtonNormalizeSize.Align := alTop;
  ButtonNormalizeSize.AutoSize := true;
  ButtonNormalizeSize.Caption := 'Equalize Size';
  ButtonNormalizeSize.Hint := 'Equalize / normalize world bounding-box sizes of 2+ selected 3D transforms to their average diagonal (Alt+Shift+N | Shift-click: equalize X, Y, Z dimensions independently)';
  ButtonNormalizeSize.ShowHint := true;
  ButtonNormalizeSize.BorderSpacing.Around := 2;
  ButtonNormalizeSize.OnClick := @ButtonNormalizeSizeClick;
  ButtonNormalizeSize.Parent := PanelLayoutTransform;

  ButtonArrangeLissajous := TButton.Create(Self);
  ButtonArrangeLissajous.Align := alTop;
  ButtonArrangeLissajous.AutoSize := true;
  ButtonArrangeLissajous.Caption := 'Figure-8 / Lissajous';
  ButtonArrangeLissajous.Hint := 'Arrange 2+ selected 3D transforms along a figure-8 / Lissajous curve around pivot (Alt+Shift+F | Shift-click: dialog | Ctrl-click: orient along curve tangent)';
  ButtonArrangeLissajous.ShowHint := true;
  ButtonArrangeLissajous.BorderSpacing.Around := 2;
  ButtonArrangeLissajous.OnClick := @ButtonArrangeLissajousClick;
  ButtonArrangeLissajous.Parent := PanelLayoutTransform;

  ButtonArrangeCatenary := TButton.Create(Self);
  ButtonArrangeCatenary.Align := alTop;
  ButtonArrangeCatenary.AutoSize := true;
  ButtonArrangeCatenary.Caption := 'Catenary Cable';
  ButtonArrangeCatenary.Hint := 'Arrange 2+ selected 3D transforms along a hanging catenary cable / suspension chain curve between first & last (Alt+Shift+B | Shift-click: dialog | Ctrl-click: orient along cable tangent)';
  ButtonArrangeCatenary.ShowHint := true;
  ButtonArrangeCatenary.BorderSpacing.Around := 2;
  ButtonArrangeCatenary.OnClick := @ButtonArrangeCatenaryClick;
  ButtonArrangeCatenary.Parent := PanelLayoutTransform;

  ButtonProjectOntoLine := TButton.Create(Self);
  ButtonProjectOntoLine.Align := alTop;
  ButtonProjectOntoLine.AutoSize := true;
  ButtonProjectOntoLine.Caption := 'Snap to Line';
  ButtonProjectOntoLine.Hint := 'Project 3+ selected 3D transforms orthogonally onto the line connecting first & last while preserving longitudinal spacing (Alt+Shift+I | Shift-click: clamp to segment | Ctrl-click: orient along line)';
  ButtonProjectOntoLine.ShowHint := true;
  ButtonProjectOntoLine.BorderSpacing.Around := 2;
  ButtonProjectOntoLine.OnClick := @ButtonProjectOntoLineClick;
  ButtonProjectOntoLine.Parent := PanelLayoutTransform;

  ButtonArrangePolygon := TButton.Create(Self);
  ButtonArrangePolygon.Align := alTop;
  ButtonArrangePolygon.AutoSize := true;
  ButtonArrangePolygon.Caption := 'Polygon / Star';
  ButtonArrangePolygon.Hint := 'Arrange 2+ selected 3D transforms along a regular N-sided polygon or star polygon perimeter around pivot (Alt+Shift+K | Shift-click: dialog | Ctrl-click: orient along edge tangent)';
  ButtonArrangePolygon.ShowHint := true;
  ButtonArrangePolygon.BorderSpacing.Around := 2;
  ButtonArrangePolygon.OnClick := @ButtonArrangePolygonClick;
  ButtonArrangePolygon.Parent := PanelLayoutTransform;

  ButtonArrangeSpiralVortex := TButton.Create(Self);
  ButtonArrangeSpiralVortex.Align := alTop;
  ButtonArrangeSpiralVortex.AutoSize := true;
  ButtonArrangeSpiralVortex.Caption := 'Spiral Vortex';
  ButtonArrangeSpiralVortex.Hint := 'Arrange 2+ selected 3D transforms along a 3D Archimedean or Logarithmic spiral vortex around pivot (Alt+Shift+J | Shift-click: dialog | Ctrl-click: orient along spiral tangent)';
  ButtonArrangeSpiralVortex.ShowHint := true;
  ButtonArrangeSpiralVortex.BorderSpacing.Around := 2;
  ButtonArrangeSpiralVortex.OnClick := @ButtonArrangeSpiralVortexClick;
  ButtonArrangeSpiralVortex.Parent := PanelLayoutTransform;

  ButtonProjectOntoPlane := TButton.Create(Self);
  ButtonProjectOntoPlane.Align := alTop;
  ButtonProjectOntoPlane.AutoSize := true;
  ButtonProjectOntoPlane.Caption := 'Flatten to Plane';
  ButtonProjectOntoPlane.Hint := 'Project 2+ selected 3D transforms orthogonally onto a 3D plane (Alt+Shift+M | Click: horizontal plane at pivot | Shift-click: plane through first 3 selected | Ctrl-click: align +Y Up to plane normal)';
  ButtonProjectOntoPlane.ShowHint := true;
  ButtonProjectOntoPlane.BorderSpacing.Around := 2;
  ButtonProjectOntoPlane.OnClick := @ButtonProjectOntoPlaneClick;
  ButtonProjectOntoPlane.Parent := PanelLayoutTransform;

  ButtonArrangeTorusKnot := TButton.Create(Self);
  ButtonArrangeTorusKnot.Align := alTop;
  ButtonArrangeTorusKnot.AutoSize := true;
  ButtonArrangeTorusKnot.Caption := 'Torus Knot';
  ButtonArrangeTorusKnot.Hint := 'Arrange 2+ selected 3D transforms along a 3D (p, q) trefoil / torus knot around pivot (Alt+Shift+Q | Shift-click: dialog | Ctrl-click: orient along knot tangent)';
  ButtonArrangeTorusKnot.ShowHint := true;
  ButtonArrangeTorusKnot.BorderSpacing.Around := 2;
  ButtonArrangeTorusKnot.OnClick := @ButtonArrangeTorusKnotClick;
  ButtonArrangeTorusKnot.Parent := PanelLayoutTransform;

  ButtonArrangeConcentricRings := TButton.Create(Self);
  ButtonArrangeConcentricRings.Align := alTop;
  ButtonArrangeConcentricRings.AutoSize := true;
  ButtonArrangeConcentricRings.Caption := 'Amphitheater Rings';
  ButtonArrangeConcentricRings.Hint := 'Arrange 2+ selected 3D transforms into concentric amphitheater / stadium rings around pivot (Alt+Shift+V | Shift-click: dialog | Ctrl-click: orient inward toward center)';
  ButtonArrangeConcentricRings.ShowHint := true;
  ButtonArrangeConcentricRings.BorderSpacing.Around := 2;
  ButtonArrangeConcentricRings.OnClick := @ButtonArrangeConcentricRingsClick;
  ButtonArrangeConcentricRings.Parent := PanelLayoutTransform;

  ButtonProjectOntoSphere := TButton.Create(Self);
  ButtonProjectOntoSphere.Align := alTop;
  ButtonProjectOntoSphere.AutoSize := true;
  ButtonProjectOntoSphere.Caption := 'Snap to Sphere/Cyl';
  ButtonProjectOntoSphere.Hint := 'Project 2+ selected 3D transforms radially from pivot onto a Sphere or vertical Cylinder while preserving angular directions (Alt+Shift+/ | Click: Sphere | Shift-click: Cylinder | Ctrl-click: orient outward)';
  ButtonProjectOntoSphere.ShowHint := true;
  ButtonProjectOntoSphere.BorderSpacing.Around := 2;
  ButtonProjectOntoSphere.OnClick := @ButtonProjectOntoSphereClick;
  ButtonProjectOntoSphere.Parent := PanelLayoutTransform;

  ButtonArrangeCylinder := TButton.Create(Self);
  ButtonArrangeCylinder.Align := alTop;
  ButtonArrangeCylinder.AutoSize := true;
  ButtonArrangeCylinder.Caption := 'Cylinder Wall...';
  ButtonArrangeCylinder.Hint := 'Arrange 2+ selected 3D transforms across a vertical Fibonacci cylinder / pillar wall around pivot (Alt+Shift+\ | Shift-click: dialog | Ctrl-click: orient outward)';
  ButtonArrangeCylinder.ShowHint := true;
  ButtonArrangeCylinder.BorderSpacing.Around := 2;
  ButtonArrangeCylinder.OnClick := @ButtonArrangeCylinderClick;
  ButtonArrangeCylinder.Parent := PanelLayoutTransform;

  ButtonArrangePyramid := TButton.Create(Self);
  ButtonArrangePyramid.Align := alTop;
  ButtonArrangePyramid.AutoSize := true;
  ButtonArrangePyramid.Caption := 'Pyramid / Ziggurat';
  ButtonArrangePyramid.Hint := 'Arrange 2+ selected 3D transforms into a stepped 3D pyramid / ziggurat of stacked square tiers around pivot (Alt+Shift+; | Shift-click: dialog | Ctrl-click: orient outward)';
  ButtonArrangePyramid.ShowHint := true;
  ButtonArrangePyramid.BorderSpacing.Around := 2;
  ButtonArrangePyramid.OnClick := @ButtonArrangePyramidClick;
  ButtonArrangePyramid.Parent := PanelLayoutTransform;

  ButtonClampToPrimaryBounds := TButton.Create(Self);
  ButtonClampToPrimaryBounds.Align := alTop;
  ButtonClampToPrimaryBounds.AutoSize := true;
  ButtonClampToPrimaryBounds.Caption := 'Clamp Inside Primary';
  ButtonClampToPrimaryBounds.Hint := 'Clamp 2+ selected 3D transforms so their bounding boxes (or origins on Shift-click) stay inside the primary selected transform''s world bounding box (Alt+Shift+'')';
  ButtonClampToPrimaryBounds.ShowHint := true;
  ButtonClampToPrimaryBounds.BorderSpacing.Around := 2;
  ButtonClampToPrimaryBounds.OnClick := @ButtonClampToPrimaryBoundsClick;
  ButtonClampToPrimaryBounds.Parent := PanelLayoutTransform;

  ButtonArrangeCone := TButton.Create(Self);
  ButtonArrangeCone.Align := alTop;
  ButtonArrangeCone.AutoSize := true;
  ButtonArrangeCone.Caption := 'Cone / Funnel...';
  ButtonArrangeCone.Hint := 'Arrange 2+ selected 3D transforms across a 3D conical or frustum funnel shell using a Fibonacci golden-angle lattice (Alt+Shift+` | Shift-click: dialog | Ctrl-click: orient outward)';
  ButtonArrangeCone.ShowHint := true;
  ButtonArrangeCone.BorderSpacing.Around := 2;
  ButtonArrangeCone.OnClick := @ButtonArrangeConeClick;
  ButtonArrangeCone.Parent := PanelLayoutTransform;

  ButtonArrangeHexGrid := TButton.Create(Self);
  ButtonArrangeHexGrid.Align := alTop;
  ButtonArrangeHexGrid.AutoSize := true;
  ButtonArrangeHexGrid.Caption := 'Hex Grid Arrange';
  ButtonArrangeHexGrid.Hint := 'Arrange 2+ selected 3D transforms into a staggered hexagonal / honeycomb lattice grid on the XZ plane around pivot (Ctrl+Alt+H | Shift-click: dialog | Ctrl-click: orient outward)';
  ButtonArrangeHexGrid.ShowHint := true;
  ButtonArrangeHexGrid.BorderSpacing.Around := 2;
  ButtonArrangeHexGrid.OnClick := @ButtonArrangeHexGridClick;
  ButtonArrangeHexGrid.Parent := PanelLayoutTransform;

  ButtonPushOutsidePrimaryBounds := TButton.Create(Self);
  ButtonPushOutsidePrimaryBounds.Align := alTop;
  ButtonPushOutsidePrimaryBounds.AutoSize := true;
  ButtonPushOutsidePrimaryBounds.Caption := 'Push Outside Primary';
  ButtonPushOutsidePrimaryBounds.Hint := 'Push / repel 2+ selected 3D transforms out of the primary selected transform''s world bounding box along the shortest escape axis (Ctrl+Alt+B | Shift-click: origins only)';
  ButtonPushOutsidePrimaryBounds.ShowHint := true;
  ButtonPushOutsidePrimaryBounds.BorderSpacing.Around := 2;
  ButtonPushOutsidePrimaryBounds.OnClick := @ButtonPushOutsidePrimaryBoundsClick;
  ButtonPushOutsidePrimaryBounds.Parent := PanelLayoutTransform;

  ButtonArrangeCubeFrame := TButton.Create(Self);
  ButtonArrangeCubeFrame.Align := alTop;
  ButtonArrangeCubeFrame.AutoSize := true;
  ButtonArrangeCubeFrame.Caption := 'Cube Frame...';
  ButtonArrangeCubeFrame.Hint := 'Arrange 2+ selected 3D transforms along the 12 wireframe edges and 8 vertices of a 3D box (or 6 hollow outer faces on Ctrl-click) around pivot (Ctrl+Alt+F | Shift-click: dialog)';
  ButtonArrangeCubeFrame.ShowHint := true;
  ButtonArrangeCubeFrame.BorderSpacing.Around := 2;
  ButtonArrangeCubeFrame.OnClick := @ButtonArrangeCubeFrameClick;
  ButtonArrangeCubeFrame.Parent := PanelLayoutTransform;

  ButtonArrangeBowl := TButton.Create(Self);
  ButtonArrangeBowl.Align := alTop;
  ButtonArrangeBowl.AutoSize := true;
  ButtonArrangeBowl.Caption := 'Bowl / Dish...';
  ButtonArrangeBowl.Hint := 'Arrange 2+ selected 3D transforms in a 3D paraboloid dish / bowl / crater using a sunflower golden-angle Phyllotaxis spiral (Ctrl+Alt+P | Shift-click: dialog | Ctrl-click: orient along dish normal)';
  ButtonArrangeBowl.ShowHint := true;
  ButtonArrangeBowl.BorderSpacing.Around := 2;
  ButtonArrangeBowl.OnClick := @ButtonArrangeBowlClick;
  ButtonArrangeBowl.Parent := PanelLayoutTransform;

  ButtonSnapToPrimarySurface := TButton.Create(Self);
  ButtonSnapToPrimarySurface.Align := alTop;
  ButtonSnapToPrimarySurface.AutoSize := true;
  ButtonSnapToPrimarySurface.Caption := 'Snap Primary Face';
  ButtonSnapToPrimarySurface.Hint := 'Snap / project 2+ selected 3D transforms onto the nearest outer face (+X/-X/+Y/-Y/+Z/-Z) of the primary selected transform''s bounding box (Ctrl+Alt+M | Shift-click: origins on face | Ctrl-click: orient outward)';
  ButtonSnapToPrimarySurface.ShowHint := true;
  ButtonSnapToPrimarySurface.BorderSpacing.Around := 2;
  ButtonSnapToPrimarySurface.OnClick := @ButtonSnapToPrimarySurfaceClick;
  ButtonSnapToPrimarySurface.Parent := PanelLayoutTransform;

  ButtonShearSelection := TButton.Create(Self);
  ButtonShearSelection.Align := alTop;
  ButtonShearSelection.AutoSize := true;
  ButtonShearSelection.Caption := 'Shear / Skew...';
  ButtonShearSelection.Hint := 'Shear / skew 2+ selected 3D transforms linearly along an axis relative to a reference axis around the active pivot (Ctrl+Alt+K | Shift-click: dialog | Click: Shear X by Y +0.35 | Ctrl-click: also tilt orientation)';
  ButtonShearSelection.ShowHint := true;
  ButtonShearSelection.BorderSpacing.Around := 2;
  ButtonShearSelection.OnClick := @ButtonShearSelectionClick;
  ButtonShearSelection.Parent := PanelLayoutTransform;

  ButtonTwistTaper := TButton.Create(Self);
  ButtonTwistTaper.Align := alTop;
  ButtonTwistTaper.AutoSize := true;
  ButtonTwistTaper.Caption := 'Twist / Taper...';
  ButtonTwistTaper.Hint := 'Apply 3D helical twist or linear taper deformation to 2+ selected 3D transforms around the active pivot (Ctrl+Alt+T | Shift-click: dialog | Click: 90 deg Y twist | Ctrl-click: 0.5x top Y taper)';
  ButtonTwistTaper.ShowHint := true;
  ButtonTwistTaper.BorderSpacing.Around := 2;
  ButtonTwistTaper.OnClick := @ButtonTwistTaperClick;
  ButtonTwistTaper.Parent := PanelLayoutTransform;

  ButtonBendSelection := TButton.Create(Self);
  ButtonBendSelection.Align := alTop;
  ButtonBendSelection.AutoSize := true;
  ButtonBendSelection.Caption := 'Bend Arc...';
  ButtonBendSelection.Hint := 'Bend / curve 2+ selected 3D transforms into a circular arc around the active pivot (Ctrl+Alt+A | Shift-click: dialog | Click: 90 deg Y-to-X bend | Ctrl-click: 180 deg X-to-Y arch)';
  ButtonBendSelection.ShowHint := true;
  ButtonBendSelection.BorderSpacing.Around := 2;
  ButtonBendSelection.OnClick := @ButtonBendSelectionClick;
  ButtonBendSelection.Parent := PanelLayoutTransform;

  ButtonSpherifySelection := TButton.Create(Self);
  ButtonSpherifySelection.Align := alTop;
  ButtonSpherifySelection.AutoSize := true;
  ButtonSpherifySelection.Caption := 'Spherify / Bulge...';
  ButtonSpherifySelection.Hint := 'Deform 2+ selected 3D transforms by blending their positions toward a bounding sphere around their group center (Ctrl+Alt+X | Shift-click: dialog | Click: 100% spherify + radial orient | Ctrl-click: 50% spherical bulge)';
  ButtonSpherifySelection.ShowHint := true;
  ButtonSpherifySelection.BorderSpacing.Around := 2;
  ButtonSpherifySelection.OnClick := @ButtonSpherifySelectionClick;
  ButtonSpherifySelection.Parent := PanelLayoutTransform;

  ButtonRippleSelection := TButton.Create(Self);
  ButtonRippleSelection.Align := alTop;
  ButtonRippleSelection.AutoSize := true;
  ButtonRippleSelection.Caption := 'Ripple Wave...';
  ButtonRippleSelection.Hint := 'Deform 2+ selected 3D transforms with a concentric radial ripple / water-drop wave around their group center (Ctrl+Alt+; | Shift-click: dialog | Click: radial ripple + tilt normals | Ctrl-click: damped water-drop ripple)';
  ButtonRippleSelection.ShowHint := true;
  ButtonRippleSelection.BorderSpacing.Around := 2;
  ButtonRippleSelection.OnClick := @ButtonRippleSelectionClick;
  ButtonRippleSelection.Parent := PanelLayoutTransform;

  ButtonSquashStretch := TButton.Create(Self);
  ButtonSquashStretch.Align := alTop;
  ButtonSquashStretch.AutoSize := true;
  ButtonSquashStretch.Caption := 'Squash/Stretch...';
  ButtonSquashStretch.Hint := 'Apply volume-preserving 3D Squash & Stretch deformation along an axis (Ctrl+Alt+, | Shift-click: dialog | Click: 0.65x Y squash anchored at base | Ctrl-click: 1.5x Y stretch anchored at base)';
  ButtonSquashStretch.ShowHint := true;
  ButtonSquashStretch.BorderSpacing.Around := 2;
  ButtonSquashStretch.OnClick := @ButtonSquashStretchClick;
  ButtonSquashStretch.Parent := PanelLayoutTransform;

  ButtonSwirlSelection := TButton.Create(Self);
  ButtonSwirlSelection.Align := alTop;
  ButtonSwirlSelection.AutoSize := true;
  ButtonSwirlSelection.Caption := 'Swirl Vortex...';
  ButtonSwirlSelection.Hint := 'Apply a 3D radial vortex / swirl deformation with distance falloff around the active pivot (Ctrl+Alt+~ | Shift-click: dialog | Click: +180 deg Y swirl | Ctrl-click: -180 deg Y swirl)';
  ButtonSwirlSelection.ShowHint := true;
  ButtonSwirlSelection.BorderSpacing.Around := 2;
  ButtonSwirlSelection.OnClick := @ButtonSwirlSelectionClick;
  ButtonSwirlSelection.Parent := PanelLayoutTransform;

  ButtonRadialFalloff := TButton.Create(Self);
  ButtonRadialFalloff.Align := alTop;
  ButtonRadialFalloff.AutoSize := true;
  ButtonRadialFalloff.Caption := 'Radial Falloff...';
  ButtonRadialFalloff.Hint := 'Apply a 3D radial implode / explode / gravity-well displacement with Gaussian distance falloff around the active pivot (Ctrl+Alt+2 | Shift-click: dialog | Click: +3.0 explode outward | Ctrl-click: -3.0 implode inward)';
  ButtonRadialFalloff.ShowHint := true;
  ButtonRadialFalloff.BorderSpacing.Around := 2;
  ButtonRadialFalloff.OnClick := @ButtonRadialFalloffClick;
  ButtonRadialFalloff.Parent := PanelLayoutTransform;

  ButtonCylindrifySelection := TButton.Create(Self);
  ButtonCylindrifySelection.Align := alTop;
  ButtonCylindrifySelection.AutoSize := true;
  ButtonCylindrifySelection.Caption := 'Cylindrify / Capsule...';
  ButtonCylindrifySelection.Hint := 'Project / blend 2+ selected 3D transforms toward a vertical 3D Cylinder or Capsule / Pill shell with hemispherical caps around the active pivot (Ctrl+Alt+5 | Shift-click: dialog | Click: 100% Cylinder + outward normal | Ctrl-click: 100% Capsule with hemispherical end-caps)';
  ButtonCylindrifySelection.ShowHint := true;
  ButtonCylindrifySelection.BorderSpacing.Around := 2;
  ButtonCylindrifySelection.OnClick := @ButtonCylindrifySelectionClick;
  ButtonCylindrifySelection.Parent := PanelLayoutTransform;

  ButtonBarrelPincushion := TButton.Create(Self);
  ButtonBarrelPincushion.Align := alTop;
  ButtonBarrelPincushion.AutoSize := true;
  ButtonBarrelPincushion.Caption := 'Barrel / Pincushion...';
  ButtonBarrelPincushion.Hint := 'Apply 3D Barrel / Bulge or Pincushion / Hourglass Waist quadratic deformation along X, Y, or Z around the active pivot (Ctrl+Alt+Shift+B | Shift-click: dialog | Click: +0.5 Barrel Bulge + Scale | Ctrl-click: -0.45 Pincushion Hourglass + Scale)';
  ButtonBarrelPincushion.ShowHint := true;
  ButtonBarrelPincushion.BorderSpacing.Around := 2;
  ButtonBarrelPincushion.OnClick := @ButtonBarrelPincushionClick;
  ButtonBarrelPincushion.Parent := PanelLayoutTransform;

  ButtonWaveDeform := TButton.Create(Self);
  ButtonWaveDeform.Align := alTop;
  ButtonWaveDeform.AutoSize := true;
  ButtonWaveDeform.Caption := 'Wave Deform...';
  ButtonWaveDeform.Hint := 'Apply 3D directional sinusoidal wave / flag / snake deformation to 2+ selected 3D transforms around the active pivot (Ctrl+Alt+Shift+W | Shift-click: dialog | Click: X->Y wave + tilt normals | Ctrl-click: Z->Y wave + tilt normals)';
  ButtonWaveDeform.ShowHint := true;
  ButtonWaveDeform.BorderSpacing.Around := 2;
  ButtonWaveDeform.OnClick := @ButtonWaveDeformClick;
  ButtonWaveDeform.Parent := PanelLayoutTransform;

  ButtonSaddleDomeDeform := TButton.Create(Self);
  ButtonSaddleDomeDeform.Align := alTop;
  ButtonSaddleDomeDeform.AutoSize := true;
  ButtonSaddleDomeDeform.Caption := 'Saddle / Dome Deform...';
  ButtonSaddleDomeDeform.Hint := 'Deform 2+ selected 3D transforms across a Hyperbolic Paraboloid (Pringle Saddle) or Parabolic Dome / Dish around the active pivot (Ctrl+Alt+Shift+D | Shift-click: dialog | Click: Pringle Saddle Ku=+3, Kv=-3 | Ctrl-click: Parabolic Dome Ku=-3, Kv=-3)';
  ButtonSaddleDomeDeform.ShowHint := true;
  ButtonSaddleDomeDeform.BorderSpacing.Around := 2;
  ButtonSaddleDomeDeform.OnClick := @ButtonSaddleDomeDeformClick;
  ButtonSaddleDomeDeform.Parent := PanelLayoutTransform;

  ButtonOctahedralDeform := TButton.Create(Self);
  ButtonOctahedralDeform.Align := alTop;
  ButtonOctahedralDeform.AutoSize := true;
  ButtonOctahedralDeform.Caption := 'Octahedron / Superquadric...';
  ButtonOctahedralDeform.Hint := 'Project / blend 2+ selected 3D transforms onto a 3D Lp-Norm Octahedral Diamond / Superquadric Shell around the active pivot (Ctrl+Alt+Shift+Q | Shift-click: dialog | Click: p=1 Octahedral Diamond + outward normal | Ctrl-click: p=4 Rounded Cube Superquadric + outward normal)';
  ButtonOctahedralDeform.ShowHint := true;
  ButtonOctahedralDeform.BorderSpacing.Around := 2;
  ButtonOctahedralDeform.OnClick := @ButtonOctahedralDeformClick;
  ButtonOctahedralDeform.Parent := PanelLayoutTransform;

  { Group niche mathematical surface/curve buttons into a single compact
    "Parametric Surface / Curve..." launcher button so PanelLayoutTransform
    remains clean and focused on core 3D level-design tools. }

  ButtonParametricPreset := TButton.Create(Self);
  ButtonParametricPreset.Align := alTop;
  ButtonParametricPreset.AutoSize := true;
  ButtonParametricPreset.Caption := 'Parametric Surface / Curve...';
  ButtonParametricPreset.Hint := 'Open unified Parametric Surface, Curve & Deformer Preset Launcher (all 55+ mathematical surfaces, curves, knots, and spatial deformers in one compact dialog)';
  ButtonParametricPreset.ShowHint := true;
  ButtonParametricPreset.BorderSpacing.Around := 2;
  ButtonParametricPreset.OnClick := @ButtonParametricPresetClick;
  ButtonParametricPreset.Parent := PanelLayoutTransform;

  ButtonAlignTransformToCam := TButton.Create(Self);
  ButtonAlignTransformToCam.Align := alTop;
  ButtonAlignTransformToCam.AutoSize := true;
  ButtonAlignTransformToCam.Caption := 'Align to Cam View';
  ButtonAlignTransformToCam.Hint := 'Align selected 3D transform(s) to the active viewport camera''s world position and orientation (Click: Position + Rotation | Shift-click: Rotation only)';
  ButtonAlignTransformToCam.ShowHint := true;
  ButtonAlignTransformToCam.BorderSpacing.Around := 2;
  ButtonAlignTransformToCam.OnClick := @ButtonAlignTransformToCamClick;
  ButtonAlignTransformToCam.Parent := PanelLayoutTransform;

  ButtonQuickCollider := TButton.Create(Self);
  ButtonQuickCollider.Align := alTop;
  ButtonQuickCollider.AutoSize := true;
  ButtonQuickCollider.Caption := 'Quick Collider...';
  ButtonQuickCollider.Hint := 'Quick Physics Collider & RigidBody Setup for selected 3D transform(s) (Click: Dialog | Shift-click: Auto Box Collider + Static Body | Ctrl-click: Auto Box Collider + Dynamic Body)';
  ButtonQuickCollider.ShowHint := true;
  ButtonQuickCollider.BorderSpacing.Around := 2;
  ButtonQuickCollider.OnClick := @ButtonQuickColliderClick;
  ButtonQuickCollider.Parent := PanelLayoutTransform;

  ButtonFreezeScale := TButton.Create(Self);
  ButtonFreezeScale.Align := alTop;
  ButtonFreezeScale.AutoSize := true;
  ButtonFreezeScale.Caption := 'Freeze Scale';
  ButtonFreezeScale.Hint := 'Bake / Freeze local Scale into 3D primitive geometry dimensions (Box/Sphere/Cylinder/Cone/Plane) and direct child offsets, then reset Scale to (1,1,1) (Shift-click: also bake into child Scale)';
  ButtonFreezeScale.ShowHint := true;
  ButtonFreezeScale.BorderSpacing.Around := 2;
  ButtonFreezeScale.OnClick := @ButtonFreezeScaleClick;
  ButtonFreezeScale.Parent := PanelLayoutTransform;

  ButtonPilotTransform := TButton.Create(Self);
  ButtonPilotTransform.Align := alTop;
  ButtonPilotTransform.AutoSize := true;
  ButtonPilotTransform.Caption := 'Pilot Transform';
  ButtonPilotTransform.Hint := 'Toggle Camera Pilot Mode: lock selected 3D transform to the viewport camera and fly/orbit to position it interactively (Ctrl+Shift+P)';
  ButtonPilotTransform.ShowHint := true;
  ButtonPilotTransform.BorderSpacing.Around := 2;
  ButtonPilotTransform.OnClick := @ButtonPilotTransformClick;
  ButtonPilotTransform.Parent := PanelLayoutTransform;

  ButtonAimAtTarget := TButton.Create(Self);
  ButtonAimAtTarget.Align := alTop;
  ButtonAimAtTarget.AutoSize := true;
  ButtonAimAtTarget.Caption := 'Aim at Target';
  ButtonAimAtTarget.Hint := 'Rotate selected 3D transform(s) to look at the primary selected object (2+ selected) or 3D surface under cursor (1 selected) (Ctrl+Shift+L)';
  ButtonAimAtTarget.ShowHint := true;
  ButtonAimAtTarget.BorderSpacing.Around := 2;
  ButtonAimAtTarget.OnClick := @ButtonAimAtTargetClick;
  ButtonAimAtTarget.Parent := PanelLayoutTransform;

  PanelLayoutUI := TPanel.Create(Self);
  PanelLayoutUI.AutoSize := true;
  PanelLayoutUI.BevelOuter := bvNone;
  PanelLayoutUI.ChildSizing.LeftRightSpacing := 8;
  PanelLayoutUI.ChildSizing.TopBottomSpacing := 8;
  PanelLayoutUI.ChildSizing.HorizontalSpacing := 6;
  PanelLayoutUI.ChildSizing.VerticalSpacing := 6;
  PanelLayoutUI.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  PanelLayoutUI.ChildSizing.ControlsPerLine := 3;
  PanelLayoutUI.Visible := false;
  PanelLayoutUI.Parent := PanelLayoutTop;

  ButtonUIAlignLeft := TButton.Create(Self);
  ButtonUIAlignLeft.AutoSize := true;
  ButtonUIAlignLeft.Caption := 'UI Align Left';
  ButtonUIAlignLeft.Hint := 'Align left edges of selected 2D UI controls to the primary selected control';
  ButtonUIAlignLeft.ShowHint := true;
  ButtonUIAlignLeft.Tag := 0;
  ButtonUIAlignLeft.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignLeft.Parent := PanelLayoutUI;

  ButtonUIAlignCenterH := TButton.Create(Self);
  ButtonUIAlignCenterH.AutoSize := true;
  ButtonUIAlignCenterH.Caption := 'UI Center H';
  ButtonUIAlignCenterH.Hint := 'Align horizontal centers of selected 2D UI controls to the primary selected control';
  ButtonUIAlignCenterH.ShowHint := true;
  ButtonUIAlignCenterH.Tag := 1;
  ButtonUIAlignCenterH.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignCenterH.Parent := PanelLayoutUI;

  ButtonUIAlignRight := TButton.Create(Self);
  ButtonUIAlignRight.AutoSize := true;
  ButtonUIAlignRight.Caption := 'UI Align Right';
  ButtonUIAlignRight.Hint := 'Align right edges of selected 2D UI controls to the primary selected control';
  ButtonUIAlignRight.ShowHint := true;
  ButtonUIAlignRight.Tag := 2;
  ButtonUIAlignRight.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignRight.Parent := PanelLayoutUI;

  ButtonUIAlignBottom := TButton.Create(Self);
  ButtonUIAlignBottom.AutoSize := true;
  ButtonUIAlignBottom.Caption := 'UI Align Bottom';
  ButtonUIAlignBottom.Hint := 'Align bottom edges of selected 2D UI controls to the primary selected control';
  ButtonUIAlignBottom.ShowHint := true;
  ButtonUIAlignBottom.Tag := 3;
  ButtonUIAlignBottom.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignBottom.Parent := PanelLayoutUI;

  ButtonUIAlignMiddleV := TButton.Create(Self);
  ButtonUIAlignMiddleV.AutoSize := true;
  ButtonUIAlignMiddleV.Caption := 'UI Middle V';
  ButtonUIAlignMiddleV.Hint := 'Align vertical centers of selected 2D UI controls to the primary selected control';
  ButtonUIAlignMiddleV.ShowHint := true;
  ButtonUIAlignMiddleV.Tag := 4;
  ButtonUIAlignMiddleV.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignMiddleV.Parent := PanelLayoutUI;

  ButtonUIAlignTop := TButton.Create(Self);
  ButtonUIAlignTop.AutoSize := true;
  ButtonUIAlignTop.Caption := 'UI Align Top';
  ButtonUIAlignTop.Hint := 'Align top edges of selected 2D UI controls to the primary selected control';
  ButtonUIAlignTop.ShowHint := true;
  ButtonUIAlignTop.Tag := 5;
  ButtonUIAlignTop.OnClick := @ButtonUIAlignClick;
  ButtonUIAlignTop.Parent := PanelLayoutUI;

  ButtonUIDistributeH := TButton.Create(Self);
  ButtonUIDistributeH.AutoSize := true;
  ButtonUIDistributeH.Caption := 'UI Dist H';
  ButtonUIDistributeH.Hint := 'Evenly distribute horizontal gaps between 3 or more selected 2D UI controls';
  ButtonUIDistributeH.ShowHint := true;
  ButtonUIDistributeH.Tag := 0;
  ButtonUIDistributeH.OnClick := @ButtonUIDistributeClick;
  ButtonUIDistributeH.Parent := PanelLayoutUI;

  ButtonUIDistributeV := TButton.Create(Self);
  ButtonUIDistributeV.AutoSize := true;
  ButtonUIDistributeV.Caption := 'UI Dist V';
  ButtonUIDistributeV.Hint := 'Evenly distribute vertical gaps between 3 or more selected 2D UI controls';
  ButtonUIDistributeV.ShowHint := true;
  ButtonUIDistributeV.Tag := 1;
  ButtonUIDistributeV.OnClick := @ButtonUIDistributeClick;
  ButtonUIDistributeV.Parent := PanelLayoutUI;

  ButtonUIMatchSize := TButton.Create(Self);
  ButtonUIMatchSize.AutoSize := true;
  ButtonUIMatchSize.Caption := 'UI Match Size';
  ButtonUIMatchSize.Hint := 'Match Width and Height of selected 2D UI controls to the primary selected control (Shift: Width only | Ctrl: Height only)';
  ButtonUIMatchSize.ShowHint := true;
  ButtonUIMatchSize.OnClick := @ButtonUIMatchSizeClick;
  ButtonUIMatchSize.Parent := PanelLayoutUI;

  ButtonUISwapPos := TButton.Create(Self);
  ButtonUISwapPos.AutoSize := true;
  ButtonUISwapPos.Caption := 'UI Swap Pos';
  ButtonUISwapPos.Hint := 'Swap or cyclically rotate screen-space positions of 2+ selected 2D UI controls';
  ButtonUISwapPos.ShowHint := true;
  ButtonUISwapPos.OnClick := @ButtonUISwapPosClick;
  ButtonUISwapPos.Parent := PanelLayoutUI;

  ButtonUIGridArrange := TButton.Create(Self);
  ButtonUIGridArrange.AutoSize := true;
  ButtonUIGridArrange.Caption := 'UI Grid';
  ButtonUIGridArrange.Hint := 'Arrange 2+ selected 2D UI controls into an even 2D grid (Shift-click for tighter 8px gap)';
  ButtonUIGridArrange.ShowHint := true;
  ButtonUIGridArrange.OnClick := @ButtonUIGridArrangeClick;
  ButtonUIGridArrange.Parent := PanelLayoutUI;

  ButtonUIStackH := TButton.Create(Self);
  ButtonUIStackH.AutoSize := true;
  ButtonUIStackH.Caption := 'UI Stack H';
  ButtonUIStackH.Hint := 'Stack 2+ selected 2D UI controls edge-to-edge horizontally from left to right (Shift-click for 8px gap)';
  ButtonUIStackH.ShowHint := true;
  ButtonUIStackH.Tag := 0;
  ButtonUIStackH.OnClick := @ButtonUIStackClick;
  ButtonUIStackH.Parent := PanelLayoutUI;

  ButtonUIStackV := TButton.Create(Self);
  ButtonUIStackV.AutoSize := true;
  ButtonUIStackV.Caption := 'UI Stack V';
  ButtonUIStackV.Hint := 'Stack 2+ selected 2D UI controls edge-to-edge vertically from top to bottom (Shift-click for 8px gap)';
  ButtonUIStackV.ShowHint := true;
  ButtonUIStackV.Tag := 1;
  ButtonUIStackV.OnClick := @ButtonUIStackClick;
  ButtonUIStackV.Parent := PanelLayoutUI;

  ButtonUICenterInParent := TButton.Create(Self);
  ButtonUICenterInParent.AutoSize := true;
  ButtonUICenterInParent.Caption := 'UI Center Parent';
  ButtonUICenterInParent.Hint := 'Center selected 2D UI control(s) inside their parent container (Click: Both H+V | Shift-click: Horizontal only | Ctrl-click: Vertical only)';
  ButtonUICenterInParent.ShowHint := true;
  ButtonUICenterInParent.OnClick := @ButtonUICenterInParentClick;
  ButtonUICenterInParent.Parent := PanelLayoutUI;

  ButtonUIFitParent := TButton.Create(Self);
  ButtonUIFitParent.AutoSize := true;
  ButtonUIFitParent.Caption := 'UI Fit Parent';
  ButtonUIFitParent.Hint := 'Fit selected 2D UI control(s) to match their parent container dimensions and position (Click: Both W+H | Shift-click: Width only | Ctrl-click: Height only)';
  ButtonUIFitParent.ShowHint := true;
  ButtonUIFitParent.OnClick := @ButtonUIFitParentClick;
  ButtonUIFitParent.Parent := PanelLayoutUI;

  ButtonUIStretchRow := TButton.Create(Self);
  ButtonUIStretchRow.AutoSize := true;
  ButtonUIStretchRow.Caption := 'UI Split Row';
  ButtonUIStretchRow.Hint := 'Divide parent container width equally among 2+ selected 2D UI controls in a horizontal row (Click: 8px gap | Shift-click: 0px flush)';
  ButtonUIStretchRow.ShowHint := true;
  ButtonUIStretchRow.OnClick := @ButtonUIStretchRowClick;
  ButtonUIStretchRow.Parent := PanelLayoutUI;

  ButtonUIStretchCol := TButton.Create(Self);
  ButtonUIStretchCol.AutoSize := true;
  ButtonUIStretchCol.Caption := 'UI Split Col';
  ButtonUIStretchCol.Hint := 'Divide parent container height equally among 2+ selected 2D UI controls in a vertical column (Click: 8px gap | Shift-click: 0px flush)';
  ButtonUIStretchCol.ShowHint := true;
  ButtonUIStretchCol.OnClick := @ButtonUIStretchColClick;
  ButtonUIStretchCol.Parent := PanelLayoutUI;

  ButtonUIInsetParent := TButton.Create(Self);
  ButtonUIInsetParent.AutoSize := true;
  ButtonUIInsetParent.Caption := 'UI Inset Parent';
  ButtonUIInsetParent.Hint := 'Fit and center selected 2D UI control(s) inside their parent container with uniform margin padding (Click: 16px margin | Shift-click: 8px | Ctrl-click: 32px)';
  ButtonUIInsetParent.ShowHint := true;
  ButtonUIInsetParent.OnClick := @ButtonUIInsetParentClick;
  ButtonUIInsetParent.Parent := PanelLayoutUI;

  ButtonUISquareSize := TButton.Create(Self);
  ButtonUISquareSize.AutoSize := true;
  ButtonUISquareSize.Caption := 'UI Make Square';
  ButtonUISquareSize.Hint := 'Make selected 2D UI control(s) square around their current center (Click: Max(W,H) | Shift-click: Min(W,H) | Ctrl-click: Average(W,H))';
  ButtonUISquareSize.ShowHint := true;
  ButtonUISquareSize.OnClick := @ButtonUISquareSizeClick;
  ButtonUISquareSize.Parent := PanelLayoutUI;

  ButtonUIGoldenRatio := TButton.Create(Self);
  ButtonUIGoldenRatio.AutoSize := true;
  ButtonUIGoldenRatio.Caption := 'UI Golden Ratio';
  ButtonUIGoldenRatio.Hint := 'Resize selected 2D UI control(s) around their center to the Golden Ratio 1.618:1 (Click: Landscape W = H * 1.618 | Shift-click: Portrait H = W * 1.618 | Ctrl-click: Landscape H = W / 1.618)';
  ButtonUIGoldenRatio.ShowHint := true;
  ButtonUIGoldenRatio.OnClick := @ButtonUIGoldenRatioClick;
  ButtonUIGoldenRatio.Parent := PanelLayoutUI;

  ButtonUIAspect16x9 := TButton.Create(Self);
  ButtonUIAspect16x9.AutoSize := true;
  ButtonUIAspect16x9.Caption := 'UI 16:9 / 4:3';
  ButtonUIAspect16x9.Hint := 'Resize selected 2D UI control(s) around their center to standard aspect ratios (Click: 16:9 Widescreen | Shift-click: 9:16 Vertical | Ctrl-click: 4:3 Classic)';
  ButtonUIAspect16x9.ShowHint := true;
  ButtonUIAspect16x9.OnClick := @ButtonUIAspect16x9Click;
  ButtonUIAspect16x9.Parent := PanelLayoutUI;

  ButtonUIReverseOrder := TButton.Create(Self);
  ButtonUIReverseOrder.AutoSize := true;
  ButtonUIReverseOrder.Caption := 'UI Reverse Order';
  ButtonUIReverseOrder.Hint := 'Reverse the screen-space center positions across 2+ selected 2D UI controls (Shift-click: also swap Width and Height)';
  ButtonUIReverseOrder.ShowHint := true;
  ButtonUIReverseOrder.OnClick := @ButtonUIReverseOrderClick;
  ButtonUIReverseOrder.Parent := PanelLayoutUI;

  ButtonUICircleArrange := TButton.Create(Self);
  ButtonUICircleArrange.AutoSize := true;
  ButtonUICircleArrange.Caption := 'UI Circle / Dial';
  ButtonUICircleArrange.Hint := 'Arrange 2+ selected 2D UI controls evenly around a 2D circle / radial menu dial around their shared center (Shift-click: 1.5x radius | Ctrl-click: 180 deg upper semicircle arc)';
  ButtonUICircleArrange.ShowHint := true;
  ButtonUICircleArrange.OnClick := @ButtonUICircleArrangeClick;
  ButtonUICircleArrange.Parent := PanelLayoutUI;

  ButtonUIFitAspect := TButton.Create(Self);
  ButtonUIFitAspect.AutoSize := true;
  ButtonUIFitAspect.Caption := 'UI Fit Aspect';
  ButtonUIFitAspect.Hint := 'Fit and center selected 2D UI control(s) inside their parent container while preserving their current Width:Height aspect ratio (Click: Letterbox / Contain | Shift-click: Cover parent)';
  ButtonUIFitAspect.ShowHint := true;
  ButtonUIFitAspect.OnClick := @ButtonUIFitAspectClick;
  ButtonUIFitAspect.Parent := PanelLayoutUI;

  ButtonUISnapParentEdge := TButton.Create(Self);
  ButtonUISnapParentEdge.AutoSize := true;
  ButtonUISnapParentEdge.Caption := 'UI Snap Edge';
  ButtonUISnapParentEdge.Hint := 'Snap selected 2D UI control(s) flush against the nearest edge or corner of their parent container (Click: Nearest of 4 edges | Shift-click: Nearest of 4 corners | Ctrl-click: Nearest edge with 16px margin)';
  ButtonUISnapParentEdge.ShowHint := true;
  ButtonUISnapParentEdge.OnClick := @ButtonUISnapParentEdgeClick;
  ButtonUISnapParentEdge.Parent := PanelLayoutUI;

  ButtonUICascade := TButton.Create(Self);
  ButtonUICascade.AutoSize := true;
  ButtonUICascade.Caption := 'UI Cascade';
  ButtonUICascade.Hint := 'Arrange 2+ selected 2D UI controls in a diagonal cascade / stepped card deck starting from the primary selected control (Click: +24px X, -24px Y | Shift-click: tight +12px X, -12px Y | Ctrl-click: ascending +24px X, +24px Y)';
  ButtonUICascade.ShowHint := true;
  ButtonUICascade.OnClick := @ButtonUICascadeClick;
  ButtonUICascade.Parent := PanelLayoutUI;

  ButtonUITileMosaic := TButton.Create(Self);
  ButtonUITileMosaic.AutoSize := true;
  ButtonUITileMosaic.Caption := 'UI Tile Mosaic';
  ButtonUITileMosaic.Hint := 'Resize and arrange 2+ selected 2D UI controls to completely tile their parent container in an automatic Cols x Rows mosaic grid (Click: 8px gap | Shift-click: 0px flush mosaic | Ctrl-click: 16px padded cards)';
  ButtonUITileMosaic.ShowHint := true;
  ButtonUITileMosaic.OnClick := @ButtonUITileMosaicClick;
  ButtonUITileMosaic.Parent := PanelLayoutUI;

  ButtonUIBorderRing := TButton.Create(Self);
  ButtonUIBorderRing.AutoSize := true;
  ButtonUIBorderRing.Caption := 'UI Border Ring';
  ButtonUIBorderRing.Hint := 'Arrange 2+ selected 2D UI controls clockwise around the inner rectangular perimeter border of their parent container (Click: 16px margin | Shift-click: 0px flush border | Ctrl-click: 32px inset)';
  ButtonUIBorderRing.ShowHint := true;
  ButtonUIBorderRing.OnClick := @ButtonUIBorderRingClick;
  ButtonUIBorderRing.Parent := PanelLayoutUI;

  ButtonUIPyramid := TButton.Create(Self);
  ButtonUIPyramid.AutoSize := true;
  ButtonUIPyramid.Caption := 'UI Pyramid';
  ButtonUIPyramid.Hint := 'Arrange 2+ selected 2D UI controls into a centered triangular pyramid stack (1 item on row 0, 2 on row 1, 3 on row 2...) (Click: Top-Down 8px gap | Shift-click: Bottom-Up Inverted pyramid | Ctrl-click: Top-Down 0px flush)';
  ButtonUIPyramid.ShowHint := true;
  ButtonUIPyramid.OnClick := @ButtonUIPyramidClick;
  ButtonUIPyramid.Parent := PanelLayoutUI;

  ButtonUIDiamond := TButton.Create(Self);
  ButtonUIDiamond.AutoSize := true;
  ButtonUIDiamond.Caption := 'UI Diamond';
  ButtonUIDiamond.Hint := 'Arrange 2+ selected 2D UI controls clockwise along the 4 diagonal edges of a 2D diamond / rhombus around their shared center (Click: auto Rx,Ry diamond | Shift-click: equal-aspect 45 deg square diamond | Ctrl-click: 1.5x radius)';
  ButtonUIDiamond.ShowHint := true;
  ButtonUIDiamond.OnClick := @ButtonUIDiamondClick;
  ButtonUIDiamond.Parent := PanelLayoutUI;

  ButtonUICross := TButton.Create(Self);
  ButtonUICross.AutoSize := true;
  ButtonUICross.Caption := 'UI Cross / +';
  ButtonUICross.Hint := 'Arrange 2+ selected 2D UI controls into a centered 4-arm Cross / Plus (+) or Diagonal Saltire (x) D-pad layout around their shared center (Click: Plus + with 8px gap | Shift-click: Diagonal X with 8px gap | Ctrl-click: Plus + with 0px flush)';
  ButtonUICross.ShowHint := true;
  ButtonUICross.OnClick := @ButtonUICrossClick;
  ButtonUICross.Parent := PanelLayoutUI;

  ButtonUIZigzag := TButton.Create(Self);
  ButtonUIZigzag.AutoSize := true;
  ButtonUIZigzag.Caption := 'UI Zigzag';
  ButtonUIZigzag.Hint := 'Arrange 2+ selected 2D UI controls in an alternating 2D Zigzag / Wave Ribbon around their shared center (Click: Horizontal zigzag 32px | Shift-click: Vertical zigzag 32px | Ctrl-click: Horizontal wide 64px)';
  ButtonUIZigzag.ShowHint := true;
  ButtonUIZigzag.OnClick := @ButtonUIZigzagClick;
  ButtonUIZigzag.Parent := PanelLayoutUI;

  ButtonUISpiral := TButton.Create(Self);
  ButtonUISpiral.AutoSize := true;
  ButtonUISpiral.Caption := 'UI Spiral';
  ButtonUISpiral.Hint := 'Arrange 2+ selected 2D UI controls along a 2D Archimedean or Golden-Angle Sunflower Phyllotaxis Spiral around their shared center (Click: 1.5-turn Archimedean | Shift-click: Golden-Angle Phyllotaxis | Ctrl-click: 2.5-turn Archimedean)';
  ButtonUISpiral.ShowHint := true;
  ButtonUISpiral.OnClick := @ButtonUISpiralClick;
  ButtonUISpiral.Parent := PanelLayoutUI;

  ButtonUIHexGrid := TButton.Create(Self);
  ButtonUIHexGrid.AutoSize := true;
  ButtonUIHexGrid.Caption := 'UI Hex Grid';
  ButtonUIHexGrid.Hint := 'Arrange 2+ selected 2D UI controls into a 2D Staggered Honeycomb / Hexagonal Grid around their shared center (Click: Pointy-top odd-row stagger 8px gap | Shift-click: Flat-top odd-column stagger 8px gap | Ctrl-click: Pointy-top 0px flush)';
  ButtonUIHexGrid.ShowHint := true;
  ButtonUIHexGrid.OnClick := @ButtonUIHexGridClick;
  ButtonUIHexGrid.Parent := PanelLayoutUI;

  ButtonUIWaveArch := TButton.Create(Self);
  ButtonUIWaveArch.AutoSize := true;
  ButtonUIWaveArch.Caption := 'UI Wave / Arch';
  ButtonUIWaveArch.Hint := 'Arrange 2+ selected 2D UI controls along a 2D Parabolic Arch Banner or Sine Wave Ribbon around their shared center (Click: +48px Parabolic Arch | Shift-click: +-48px Sine Wave Ribbon | Ctrl-click: -48px Inverted Bowl U-Curve)';
  ButtonUIWaveArch.ShowHint := true;
  ButtonUIWaveArch.OnClick := @ButtonUIWaveArchClick;
  ButtonUIWaveArch.Parent := PanelLayoutUI;

  ButtonUIArcFan := TButton.Create(Self);
  ButtonUIArcFan.AutoSize := true;
  ButtonUIArcFan.Caption := 'UI Arc Fan';
  ButtonUIArcFan.Hint := 'Arrange 2+ selected 2D UI controls along a 2D Circular Arc / Card-Hand Fan around their shared center (Click: 120 deg top card-hand fan | Shift-click: 180 deg upper semicircle | Ctrl-click: -120 deg bottom smile arc)';
  ButtonUIArcFan.ShowHint := true;
  ButtonUIArcFan.OnClick := @ButtonUIArcFanClick;
  ButtonUIArcFan.Parent := PanelLayoutUI;

  ButtonUIConcentricRings := TButton.Create(Self);
  ButtonUIConcentricRings.AutoSize := true;
  ButtonUIConcentricRings.Caption := 'UI Orbit Rings';
  ButtonUIConcentricRings.Hint := 'Arrange 2+ selected 2D UI controls into Concentric Sunburst / Orbit Rings (1 center hub + 6 inner ring + 12 middle ring...) around their shared center (Click: Hub + Orbit Rings | Shift-click: Rings only without hub | Ctrl-click: 1.4x expanded ring spacing)';
  ButtonUIConcentricRings.ShowHint := true;
  ButtonUIConcentricRings.OnClick := @ButtonUIConcentricRingsClick;
  ButtonUIConcentricRings.Parent := PanelLayoutUI;

  ButtonUIDiagonalRamp := TButton.Create(Self);
  ButtonUIDiagonalRamp.AutoSize := true;
  ButtonUIDiagonalRamp.Caption := 'UI Diag Ramp';
  ButtonUIDiagonalRamp.Hint := 'Arrange 2+ selected 2D UI controls along a Corner-to-Corner Diagonal Ramp or V-Chevron across their parent container (Click: Top-Left to Bottom-Right ramp | Shift-click: Bottom-Left to Top-Right ramp | Ctrl-click: V-Chevron valley)';
  ButtonUIDiagonalRamp.ShowHint := true;
  ButtonUIDiagonalRamp.OnClick := @ButtonUIDiagonalRampClick;
  ButtonUIDiagonalRamp.Parent := PanelLayoutUI;

  ButtonUICornerBrackets := TButton.Create(Self);
  ButtonUICornerBrackets.AutoSize := true;
  ButtonUICornerBrackets.Caption := 'UI Corner Brackets';
  ButtonUICornerBrackets.Hint := 'Arrange 2+ selected 2D UI controls into 4-Corner HUD Brackets / L-Frame Perimeter Arms inside their parent container (Click: 16px margin, 8px step | Shift-click: 0px flush corners, 4px step | Ctrl-click: 32px inset HUD corners, 12px step)';
  ButtonUICornerBrackets.ShowHint := true;
  ButtonUICornerBrackets.OnClick := @ButtonUICornerBracketsClick;
  ButtonUICornerBrackets.Parent := PanelLayoutUI;

  ButtonUIFibonacciSplit := TButton.Create(Self);
  ButtonUIFibonacciSplit.AutoSize := true;
  ButtonUIFibonacciSplit.Caption := 'UI Golden Split';
  ButtonUIFibonacciSplit.Hint := 'Subdivide and resize 2+ selected 2D UI controls into a Recursive Golden-Rectangle / Fibonacci Spiral Split inside their parent container (Click: 8px margin, 6px gap | Shift-click: 0px flush golden chambers | Ctrl-click: Rotated top-first Fibonacci spiral)';
  ButtonUIFibonacciSplit.ShowHint := true;
  ButtonUIFibonacciSplit.OnClick := @ButtonUIFibonacciSplitClick;
  ButtonUIFibonacciSplit.Parent := PanelLayoutUI;

  ButtonUIHudBars := TButton.Create(Self);
  ButtonUIHudBars.AutoSize := true;
  ButtonUIHudBars.Caption := 'UI HUD Bars';
  ButtonUIHudBars.Hint := 'Arrange and stretch 2+ selected 2D UI controls into Top & Bottom HUD Action Bars inside their parent container (Click: 48px height, 12px margin, 8px gap | Shift-click: 36px compact flush HUD bars | Ctrl-click: 64px tall arcade HUD bars)';
  ButtonUIHudBars.ShowHint := true;
  ButtonUIHudBars.OnClick := @ButtonUIHudBarsClick;
  ButtonUIHudBars.Parent := PanelLayoutUI;

  ButtonUISplitScreen := TButton.Create(Self);
  ButtonUISplitScreen.AutoSize := true;
  ButtonUISplitScreen.Caption := 'UI Split-Screen';
  ButtonUISplitScreen.Hint := 'Subdivide 2+ selected 2D UI controls into Multiplayer 2P/3P/4P Split-Screen Viewports inside their parent container (Click: 8px margin/gap, horizontal 2P / 1-top+2-bottom 3P / 2x2 4P | Shift-click: 0px flush split-screen | Ctrl-click: Vertical Left/Right 2P / 1-left+2-right 3P)';
  ButtonUISplitScreen.ShowHint := true;
  ButtonUISplitScreen.OnClick := @ButtonUISplitScreenClick;
  ButtonUISplitScreen.Parent := PanelLayoutUI;

  ButtonUISidebars := TButton.Create(Self);
  ButtonUISidebars.AutoSize := true;
  ButtonUISidebars.Caption := 'UI Sidebars';
  ButtonUISidebars.Hint := 'Arrange and resize 2+ selected 2D UI controls into Left/Right Sidebar + Center Content Columns inside their parent container (Click: 22% Left & Right Sidebars + Center Content, 8px margin/gap | Shift-click: 0px flush Sidebars + Center | Ctrl-click: Left Sidebar only + stacked Center Content)';
  ButtonUISidebars.ShowHint := true;
  ButtonUISidebars.OnClick := @ButtonUISidebarsClick;
  ButtonUISidebars.Parent := PanelLayoutUI;

  ButtonUIPipOverlay := TButton.Create(Self);
  ButtonUIPipOverlay.AutoSize := true;
  ButtonUIPipOverlay.Caption := 'UI PiP Overlay';
  ButtonUIPipOverlay.Hint := 'Arrange and resize 2+ selected 2D UI controls into a Main Full-Container View + Corner Picture-in-Picture (PiP) Overlays inside their parent container (Click: 26% PiP thumbnails, 16px margin | Shift-click: 20% compact PiP thumbnails, 8px margin | Ctrl-click: 32% large PiP overlays, 24px margin)';
  ButtonUIPipOverlay.ShowHint := true;
  ButtonUIPipOverlay.OnClick := @ButtonUIPipOverlayClick;
  ButtonUIPipOverlay.Parent := PanelLayoutUI;

  ButtonUIBentoGrid := TButton.Create(Self);
  ButtonUIBentoGrid.AutoSize := true;
  ButtonUIBentoGrid.Caption := 'UI Bento Grid';
  ButtonUIBentoGrid.Hint := 'Arrange and resize 2+ selected 2D UI controls into an Asymmetric Bento Dashboard Grid (Featured Hero Card + Secondary Bento Tiles) inside their parent container (Click: 55% Left Hero + Right Bento cards, 10px margin, 8px gap | Shift-click: 0px flush Bento grid | Ctrl-click: Top Hero banner + Bottom Bento cards)';
  ButtonUIBentoGrid.ShowHint := true;
  ButtonUIBentoGrid.OnClick := @ButtonUIBentoGridClick;
  ButtonUIBentoGrid.Parent := PanelLayoutUI;

  ButtonUIImageNativeSize := TButton.Create(Self);
  ButtonUIImageNativeSize.AutoSize := true;
  ButtonUIImageNativeSize.Caption := 'Size From Image';
  ButtonUIImageNativeSize.Hint := 'Set explicit Width and Height of selected TCastleImageControl / TCastleButton from its currently loaded Image dimensions (Click: 1x native pixel size | Shift-click: 0.5x HiDPI @2x half-size | Ctrl-click: 2x pixel-art double-size)';
  ButtonUIImageNativeSize.ShowHint := true;
  ButtonUIImageNativeSize.OnClick := @ButtonUIImageNativeSizeClick;
  ButtonUIImageNativeSize.Parent := PanelLayoutUI;

  ButtonViewTop := TButton.Create(Self);
  ButtonViewTop.Align := alTop;
  ButtonViewTop.AutoSize := true;
  ButtonViewTop.Caption := 'View: Top (-Y)';
  ButtonViewTop.Hint := 'Align viewport camera to Top view (-Y) centered on selection or scene (Numpad 7 / Alt+7, Ctrl for Bottom +Y)';
  ButtonViewTop.ShowHint := true;
  ButtonViewTop.BorderSpacing.Around := 2;
  ButtonViewTop.Tag := 0;
  ButtonViewTop.OnClick := @ButtonAxisViewClick;
  ButtonViewTop.Parent := PanelLayoutTransform;

  ButtonViewFront := TButton.Create(Self);
  ButtonViewFront.Align := alTop;
  ButtonViewFront.AutoSize := true;
  ButtonViewFront.Caption := 'View: Front (-Z)';
  ButtonViewFront.Hint := 'Align viewport camera to Front view (-Z) centered on selection or scene (Numpad 1 / Alt+1, Ctrl for Back +Z)';
  ButtonViewFront.ShowHint := true;
  ButtonViewFront.BorderSpacing.Around := 2;
  ButtonViewFront.Tag := 1;
  ButtonViewFront.OnClick := @ButtonAxisViewClick;
  ButtonViewFront.Parent := PanelLayoutTransform;

  ButtonViewRight := TButton.Create(Self);
  ButtonViewRight.Align := alTop;
  ButtonViewRight.AutoSize := true;
  ButtonViewRight.Caption := 'View: Right (-X)';
  ButtonViewRight.Hint := 'Align viewport camera to Right view (-X) centered on selection or scene (Numpad 3 / Alt+3, Ctrl for Left +X)';
  ButtonViewRight.ShowHint := true;
  ButtonViewRight.BorderSpacing.Around := 2;
  ButtonViewRight.Tag := 2;
  ButtonViewRight.OnClick := @ButtonAxisViewClick;
  ButtonViewRight.Parent := PanelLayoutTransform;

  PopupQuickAddBehavior := TPopupMenu.Create(Self);

  PanelAttachedBehaviors := TPanel.Create(Self);
  PanelAttachedBehaviors.Align := alTop;
  PanelAttachedBehaviors.AutoSize := true;
  PanelAttachedBehaviors.BevelOuter := bvLowered;
  PanelAttachedBehaviors.BorderSpacing.Around := 3;
  PanelAttachedBehaviors.Visible := false;
  PanelAttachedBehaviors.Parent := PanelRight;
  PanelAttachedBehaviors.Top := LabelControlSelected.Top + LabelControlSelected.Height + 1;

  PanelAttachedBehaviorsHeader := TPanel.Create(Self);
  PanelAttachedBehaviorsHeader.Align := alTop;
  PanelAttachedBehaviorsHeader.AutoSize := true;
  PanelAttachedBehaviorsHeader.BevelOuter := bvNone;
  PanelAttachedBehaviorsHeader.Parent := PanelAttachedBehaviors;

  ButtonQuickAddBehavior := TSpeedButton.Create(Self);
  ButtonQuickAddBehavior.Align := alRight;
  ButtonQuickAddBehavior.AutoSize := true;
  ButtonQuickAddBehavior.Caption := '+ Add Behavior';
  ButtonQuickAddBehavior.Hint := 'Attach a composable TCastleBehavior (Billboard, SoundSource, StylizedShader, Living, etc.) to this TCastleTransform';
  ButtonQuickAddBehavior.ShowHint := true;
  ButtonQuickAddBehavior.BorderSpacing.Around := 2;
  ButtonQuickAddBehavior.OnClick := @ButtonQuickAddBehaviorClick;
  ButtonQuickAddBehavior.Parent := PanelAttachedBehaviorsHeader;

  ButtonBackToParentTransform := TSpeedButton.Create(Self);
  ButtonBackToParentTransform.Align := alRight;
  ButtonBackToParentTransform.AutoSize := true;
  ButtonBackToParentTransform.Caption := '<- Transform';
  ButtonBackToParentTransform.Hint := 'Return Object Inspector focus to the parent TCastleTransform';
  ButtonBackToParentTransform.ShowHint := true;
  ButtonBackToParentTransform.BorderSpacing.Around := 2;
  ButtonBackToParentTransform.Visible := false;
  ButtonBackToParentTransform.OnClick := @ButtonBackToParentTransformClick;
  ButtonBackToParentTransform.Parent := PanelAttachedBehaviorsHeader;

  ButtonToggleBehaviorCards := TSpeedButton.Create(Self);
  ButtonToggleBehaviorCards.Align := alClient;
  ButtonToggleBehaviorCards.AutoSize := true;
  ButtonToggleBehaviorCards.Flat := true;
  ButtonToggleBehaviorCards.Caption := 'v Behaviors (0)';
  ButtonToggleBehaviorCards.Hint := 'Expand or collapse inline TCastleBehavior Inspector cards';
  ButtonToggleBehaviorCards.ShowHint := true;
  ButtonToggleBehaviorCards.BorderSpacing.Around := 2;
  ButtonToggleBehaviorCards.OnClick := @ButtonToggleBehaviorCardsClick;
  ButtonToggleBehaviorCards.Parent := PanelAttachedBehaviorsHeader;

  PanelAttachedBehaviorCards := TPanel.Create(Self);
  PanelAttachedBehaviorCards.Align := alTop;
  PanelAttachedBehaviorCards.AutoSize := true;
  PanelAttachedBehaviorCards.BevelOuter := bvNone;
  PanelAttachedBehaviorCards.Parent := PanelAttachedBehaviors;

  PanelPropertyFilter := TPanel.Create(Self);
  PanelPropertyFilter.Align := alTop;
  PanelPropertyFilter.AutoSize := true;
  PanelPropertyFilter.BevelOuter := bvNone;
  PanelPropertyFilter.Parent := PanelRight;
  PanelPropertyFilter.Top := PanelAttachedBehaviors.Top + PanelAttachedBehaviors.Height + 2;

  ButtonResetProperty := TSpeedButton.Create(Self);
  ButtonResetProperty.Align := alRight;
  ButtonResetProperty.AutoSize := true;
  ButtonResetProperty.Caption := 'Reset Prop';
  ButtonResetProperty.Hint := 'Reset the currently selected Object Inspector property to its default value';
  ButtonResetProperty.ShowHint := true;
  ButtonResetProperty.BorderSpacing.Around := 4;
  ButtonResetProperty.OnClick := @ButtonResetPropertyClick;
  ButtonResetProperty.Parent := PanelPropertyFilter;

  ButtonPropertyMatrix := TSpeedButton.Create(Self);
  ButtonPropertyMatrix.Align := alRight;
  ButtonPropertyMatrix.AutoSize := true;
  ButtonPropertyMatrix.Caption := 'Matrix...';
  ButtonPropertyMatrix.Hint := 'Open Property Matrix / Bulk Multi-Component Edit Dialog (Alt+B): inspect & batch-edit properties across all selected components';
  ButtonPropertyMatrix.ShowHint := true;
  ButtonPropertyMatrix.BorderSpacing.Around := 4;
  ButtonPropertyMatrix.OnClick := @ButtonPropertyMatrixClick;
  ButtonPropertyMatrix.Parent := PanelPropertyFilter;

  EditPropertyFilter := TEdit.Create(Self);
  EditPropertyFilter.Align := alClient;
  EditPropertyFilter.BorderSpacing.Around := 4;
  EditPropertyFilter.TextHint := 'Search Properties...';
  EditPropertyFilter.Hint := 'Filter Object Inspector properties by name (case-insensitive substring match)';
  EditPropertyFilter.ShowHint := true;
  EditPropertyFilter.OnChange := @EditPropertyFilterChange;
  EditPropertyFilter.Parent := PanelPropertyFilter;

  MenuTreeViewItemToggleVisibility := TMenuItem.Create(Self);
  MenuTreeViewItemToggleVisibility.Caption := 'Toggle Visibility (Exists) (H)';
  MenuTreeViewItemToggleVisibility.OnClick := @MenuTreeViewItemToggleVisibilityClick;
  MenuTreeView.Items.Add(MenuTreeViewItemToggleVisibility);

  MenuTreeViewItemIsolateSelected := TMenuItem.Create(Self);
  MenuTreeViewItemIsolateSelected.Caption := 'Isolate Selected (Shift+H)';
  MenuTreeViewItemIsolateSelected.OnClick := @MenuTreeViewItemIsolateSelectedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemIsolateSelected);

  MenuTreeViewItemShowAllHidden := TMenuItem.Create(Self);
  MenuTreeViewItemShowAllHidden.Caption := 'Show All Hidden (Alt+H)';
  MenuTreeViewItemShowAllHidden.OnClick := @MenuTreeViewItemShowAllHiddenClick;
  MenuTreeView.Items.Add(MenuTreeViewItemShowAllHidden);

  MenuTreeViewItemToggleLock := TMenuItem.Create(Self);
  MenuTreeViewItemToggleLock.Caption := 'Toggle Viewport Selection Lock (L)';
  MenuTreeViewItemToggleLock.OnClick := @MenuTreeViewItemToggleLockClick;
  MenuTreeView.Items.Add(MenuTreeViewItemToggleLock);

  MenuTreeViewItemUnlockAll := TMenuItem.Create(Self);
  MenuTreeViewItemUnlockAll.Caption := 'Unlock All Components (Alt+L)';
  MenuTreeViewItemUnlockAll.OnClick := @MenuTreeViewItemUnlockAllClick;
  MenuTreeView.Items.Add(MenuTreeViewItemUnlockAll);

  MenuTreeViewItemToggleFavorite := TMenuItem.Create(Self);
  MenuTreeViewItemToggleFavorite.Caption := 'Toggle Starred Favorite / Bookmark [★] (Alt+F)';
  MenuTreeViewItemToggleFavorite.OnClick := @MenuTreeViewItemToggleFavoriteClick;
  MenuTreeView.Items.Add(MenuTreeViewItemToggleFavorite);

  MenuTreeViewItemSelectFavorites := TMenuItem.Create(Self);
  MenuTreeViewItemSelectFavorites.Caption := 'Select All Starred Favorites [★]';
  MenuTreeViewItemSelectFavorites.OnClick := @MenuTreeViewItemSelectFavoritesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectFavorites);

  MenuTreeViewItemPropertyMatrix := TMenuItem.Create(Self);
  MenuTreeViewItemPropertyMatrix.Caption := 'Bulk Edit via Property Matrix... (Alt+B)';
  MenuTreeViewItemPropertyMatrix.OnClick := @MenuTreeViewItemPropertyMatrixClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPropertyMatrix);

  MenuTreeViewItemSceneStats := TMenuItem.Create(Self);
  MenuTreeViewItemSceneStats.Caption := 'Scene & Asset Statistics / Map Check... (Alt+A)';
  MenuTreeViewItemSceneStats.OnClick := @MenuTreeViewItemSceneStatsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSceneStats);

  MenuTreeViewItemBatchRename := TMenuItem.Create(Self);
  MenuTreeViewItemBatchRename.Caption := 'Batch Rename Selected... (Ctrl+F2)';
  MenuTreeViewItemBatchRename.OnClick := @MenuTreeViewItemBatchRenameClick;
  MenuTreeView.Items.Add(MenuTreeViewItemBatchRename);

  MenuTreeViewItemPasteHere := TMenuItem.Create(Self);
  MenuTreeViewItemPasteHere.Caption := 'Paste Component Here (At 3D Cursor / UI Center) (Ctrl+Shift+V)';
  MenuTreeViewItemPasteHere.OnClick := @MenuTreeViewItemPasteHereClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPasteHere);

  MenuTreeViewItemColorTag := TMenuItem.Create(Self);
  MenuTreeViewItemColorTag.Caption := 'Cycle Color Tag [●R/G/B/Y/P] (Alt+C)';
  MenuTreeViewItemColorTag.OnClick := @MenuTreeViewItemColorTagClick;
  MenuTreeView.Items.Add(MenuTreeViewItemColorTag);

  MenuTreeViewItemSelectColorTag := TMenuItem.Create(Self);
  MenuTreeViewItemSelectColorTag.Caption := 'Select All With Same Color Tag [●]';
  MenuTreeViewItemSelectColorTag.OnClick := @MenuTreeViewItemSelectColorTagClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectColorTag);

  MenuTreeViewItemExtractSubDesign := TMenuItem.Create(Self);
  MenuTreeViewItemExtractSubDesign.Caption := 'Extract Selection to Reusable Sub-Design...';
  MenuTreeViewItemExtractSubDesign.OnClick := @MenuTreeViewItemExtractSubDesignClick;
  MenuTreeView.Items.Add(MenuTreeViewItemExtractSubDesign);

  MenuTreeViewItemUnpackDesign := TMenuItem.Create(Self);
  MenuTreeViewItemUnpackDesign.Caption := 'Unpack / Inline Sub-Design Instance';
  MenuTreeViewItemUnpackDesign.OnClick := @MenuTreeViewItemUnpackDesignClick;
  MenuTreeView.Items.Add(MenuTreeViewItemUnpackDesign);

  MenuTreeViewItemSortChildrenAZ := TMenuItem.Create(Self);
  MenuTreeViewItemSortChildrenAZ.Caption := 'Sort Direct Children Alphabetically (A-Z / Shift: Z-A)';
  MenuTreeViewItemSortChildrenAZ.OnClick := @MenuTreeViewItemSortChildrenAZClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSortChildrenAZ);

  MenuTreeViewItemSortChildrenSpatial := TMenuItem.Create(Self);
  MenuTreeViewItemSortChildrenSpatial.Caption := 'Sort Direct Children Spatially (X / Shift: Y / Ctrl: Z)';
  MenuTreeViewItemSortChildrenSpatial.OnClick := @MenuTreeViewItemSortChildrenSpatialClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSortChildrenSpatial);

  MenuTreeViewItemBatchReplaceUrls := TMenuItem.Create(Self);
  MenuTreeViewItemBatchReplaceUrls.Caption := 'Batch Remap / Replace Asset URLs...';
  MenuTreeViewItemBatchReplaceUrls.OnClick := @MenuTreeViewItemBatchReplaceUrlsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemBatchReplaceUrls);

  MenuTreeViewItemAlignTransformToCamera := TMenuItem.Create(Self);
  MenuTreeViewItemAlignTransformToCamera.Caption := 'Align Selected Transform With Camera View (Shift: Rotation Only)';
  MenuTreeViewItemAlignTransformToCamera.OnClick := @MenuTreeViewItemAlignTransformToCameraClick;
  MenuTreeView.Items.Add(MenuTreeViewItemAlignTransformToCamera);

  MenuTreeViewItemQuickCollider := TMenuItem.Create(Self);
  MenuTreeViewItemQuickCollider.Caption := 'Quick Physics Collider & RigidBody Setup...';
  MenuTreeViewItemQuickCollider.OnClick := @MenuTreeViewItemQuickColliderClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickCollider);

  MenuTreeViewItemCopyProps := TMenuItem.Create(Self);
  MenuTreeViewItemCopyProps.Caption := 'Copy All Published Component Properties';
  MenuTreeViewItemCopyProps.OnClick := @MenuTreeViewItemCopyPropsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemCopyProps);

  MenuTreeViewItemPasteProps := TMenuItem.Create(Self);
  MenuTreeViewItemPasteProps.Caption := 'Paste Published Component Properties';
  MenuTreeViewItemPasteProps.OnClick := @MenuTreeViewItemPastePropsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPasteProps);

  MenuTreeViewItemMoveUp := TMenuItem.Create(Self);
  MenuTreeViewItemMoveUp.Caption := 'Move Up in Parent Order (Ctrl+PageUp | Shift: Move to Top/Back)';
  MenuTreeViewItemMoveUp.OnClick := @MenuTreeViewItemMoveUpClick;
  MenuTreeView.Items.Add(MenuTreeViewItemMoveUp);

  MenuTreeViewItemMoveDown := TMenuItem.Create(Self);
  MenuTreeViewItemMoveDown.Caption := 'Move Down in Parent Order (Ctrl+PageDown | Shift: Move to Bottom/Front)';
  MenuTreeViewItemMoveDown.OnClick := @MenuTreeViewItemMoveDownClick;
  MenuTreeView.Items.Add(MenuTreeViewItemMoveDown);

  MenuTreeViewItemSelectReferences := TMenuItem.Create(Self);
  MenuTreeViewItemSelectReferences.Caption := 'Select Referencing / Referenced Components (Shift: Targets)';
  MenuTreeViewItemSelectReferences.OnClick := @MenuTreeViewItemSelectReferencesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectReferences);

  MenuTreeViewItemFlattenSelected := TMenuItem.Create(Self);
  MenuTreeViewItemFlattenSelected.Caption := 'Flatten / Unparent Selected to World Root (Shift: Local)';
  MenuTreeViewItemFlattenSelected.OnClick := @MenuTreeViewItemFlattenSelectedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemFlattenSelected);

  MenuTreeViewItemFreezeScale := TMenuItem.Create(Self);
  MenuTreeViewItemFreezeScale.Caption := 'Bake / Freeze Scale into Primitive Geometry & Children';
  MenuTreeViewItemFreezeScale.OnClick := @MenuTreeViewItemFreezeScaleClick;
  MenuTreeView.Items.Add(MenuTreeViewItemFreezeScale);

  MenuTreeViewItemLightingRig := TMenuItem.Create(Self);
  MenuTreeViewItemLightingRig.Caption := 'Quick 3D Lighting Rig / Preset Generator...';
  MenuTreeViewItemLightingRig.OnClick := @MenuTreeViewItemLightingRigClick;
  MenuTreeView.Items.Add(MenuTreeViewItemLightingRig);

  MenuTreeViewItemCompareComponents := TMenuItem.Create(Self);
  MenuTreeViewItemCompareComponents.Caption := 'Compare / Diff Selected Components...';
  MenuTreeViewItemCompareComponents.OnClick := @MenuTreeViewItemCompareComponentsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemCompareComponents);

  MenuTreeViewItemEditNote := TMenuItem.Create(Self);
  MenuTreeViewItemEditNote.Caption := 'Edit Component Note / Comment & Tag... (Alt+N)';
  MenuTreeViewItemEditNote.OnClick := @MenuTreeViewItemEditNoteClick;
  MenuTreeView.Items.Add(MenuTreeViewItemEditNote);

  MenuTreeViewItemQuickUiLayout := TMenuItem.Create(Self);
  MenuTreeViewItemQuickUiLayout.Caption := 'Quick 2D UI Layout & Container Generator... (Shift: V-Group | Ctrl: H-Group)';
  MenuTreeViewItemQuickUiLayout.OnClick := @MenuTreeViewItemQuickUiLayoutClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickUiLayout);

  MenuTreeViewItemEnvironmentPreset := TMenuItem.Create(Self);
  MenuTreeViewItemEnvironmentPreset.Caption := 'Quick 3D Environment / Sky & Fog Preset... (Shift: Clear Daylight)';
  MenuTreeViewItemEnvironmentPreset.OnClick := @MenuTreeViewItemEnvironmentPresetClick;
  MenuTreeView.Items.Add(MenuTreeViewItemEnvironmentPreset);

  MenuTreeViewItemComplexityProfiler := TMenuItem.Create(Self);
  MenuTreeViewItemComplexityProfiler.Caption := 'Component Complexity & Heavy Subtree Profiler...';
  MenuTreeViewItemComplexityProfiler.OnClick := @MenuTreeViewItemComplexityProfilerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemComplexityProfiler);

  MenuTreeViewItemSyncNameWithUrl := TMenuItem.Create(Self);
  MenuTreeViewItemSyncNameWithUrl.Caption := 'Sync Component Name(s) With Asset URL / Caption (Shift: Entire Design)';
  MenuTreeViewItemSyncNameWithUrl.OnClick := @MenuTreeViewItemSyncNameWithUrlClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSyncNameWithUrl);

  MenuTreeViewItemCameraNavSetup := TMenuItem.Create(Self);
  MenuTreeViewItemCameraNavSetup.Caption := 'Quick 3D Camera & Gameplay Navigation Rig...';
  MenuTreeViewItemCameraNavSetup.OnClick := @MenuTreeViewItemCameraNavSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemCameraNavSetup);

  MenuTreeViewItemUiThemePalette := TMenuItem.Create(Self);
  MenuTreeViewItemUiThemePalette.Caption := 'Quick 2D UI Theme / Color Palette Styler... (Shift: Dark Slate)';
  MenuTreeViewItemUiThemePalette.OnClick := @MenuTreeViewItemUiThemePaletteClick;
  MenuTreeView.Items.Add(MenuTreeViewItemUiThemePalette);

  MenuTreeViewItemMaterialPreset := TMenuItem.Create(Self);
  MenuTreeViewItemMaterialPreset.Caption := 'Quick 3D Primitive / Greybox Material & Color Swatch... (Shift: Distinct Colors)';
  MenuTreeViewItemMaterialPreset.OnClick := @MenuTreeViewItemMaterialPresetClick;
  MenuTreeView.Items.Add(MenuTreeViewItemMaterialPreset);

  MenuTreeViewItemGeneratePascalCode := TMenuItem.Create(Self);
  MenuTreeViewItemGeneratePascalCode.Caption := 'Generate Pascal TCastleView Code Snippet...';
  MenuTreeViewItemGeneratePascalCode.OnClick := @MenuTreeViewItemGeneratePascalCodeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemGeneratePascalCode);

  MenuTreeViewItemAnimationController := TMenuItem.Create(Self);
  MenuTreeViewItemAnimationController.Caption := 'Scene Animation & TimeScale Preview / Controller...';
  MenuTreeViewItemAnimationController.OnClick := @MenuTreeViewItemAnimationControllerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemAnimationController);

  MenuTreeViewItemReplaceWithDesignFile := TMenuItem.Create(Self);
  MenuTreeViewItemReplaceWithDesignFile.Caption := 'Replace Selected With Sub-Design / 3D Model File...';
  MenuTreeViewItemReplaceWithDesignFile.OnClick := @MenuTreeViewItemReplaceWithDesignFileClick;
  MenuTreeView.Items.Add(MenuTreeViewItemReplaceWithDesignFile);

  MenuTreeViewItemBlockoutKit := TMenuItem.Create(Self);
  MenuTreeViewItemBlockoutKit.Caption := 'Quick 3D Level Blockout / Architectural Kit... (Shift: Staircase)';
  MenuTreeViewItemBlockoutKit.OnClick := @MenuTreeViewItemBlockoutKitClick;
  MenuTreeView.Items.Add(MenuTreeViewItemBlockoutKit);

  MenuTreeViewItemQuickSoundSetup := TMenuItem.Create(Self);
  MenuTreeViewItemQuickSoundSetup.Caption := 'Quick 3D Spatial Audio & Sound Emitter Setup...';
  MenuTreeViewItemQuickSoundSetup.OnClick := @MenuTreeViewItemQuickSoundSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickSoundSetup);

  MenuTreeViewItemQuickPhysicsJoint := TMenuItem.Create(Self);
  MenuTreeViewItemQuickPhysicsJoint.Caption := 'Quick 3D Physics Joint & Chain Connector...';
  MenuTreeViewItemQuickPhysicsJoint.OnClick := @MenuTreeViewItemQuickPhysicsJointClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickPhysicsJoint);

  MenuTreeViewItemRenderingOptimizer := TMenuItem.Create(Self);
  MenuTreeViewItemRenderingOptimizer.Caption := 'Scene Shadow, Culling & Rendering Optimizer...';
  MenuTreeViewItemRenderingOptimizer.OnClick := @MenuTreeViewItemRenderingOptimizerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemRenderingOptimizer);

  MenuTreeViewItemBookmarksManager := TMenuItem.Create(Self);
  MenuTreeViewItemBookmarksManager.Caption := 'Bookmarks, Selection Sets & Tagged Groups Manager...';
  MenuTreeViewItemBookmarksManager.OnClick := @MenuTreeViewItemBookmarksManagerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemBookmarksManager);

  MenuTreeViewItemGameplayMarkers := TMenuItem.Create(Self);
  MenuTreeViewItemGameplayMarkers.Caption := 'Quick 3D Trigger Volume, Waypoint Route & Spawn Point Rig... (Shift: TriggerBox)';
  MenuTreeViewItemGameplayMarkers.OnClick := @MenuTreeViewItemGameplayMarkersClick;
  MenuTreeView.Items.Add(MenuTreeViewItemGameplayMarkers);

  MenuTreeViewItemBillboardStickSetup := TMenuItem.Create(Self);
  MenuTreeViewItemBillboardStickSetup.Caption := 'Quick 3D Billboard & Stick-To-Surface Behavior Setup... (Shift: Y-Billboard)';
  MenuTreeViewItemBillboardStickSetup.OnClick := @MenuTreeViewItemBillboardStickSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemBillboardStickSetup);

  MenuTreeViewItemSceneInstancing := TMenuItem.Create(Self);
  MenuTreeViewItemSceneInstancing.Caption := 'Scene Instancing & TransformReference Deduplicator / Unlinker...';
  MenuTreeViewItemSceneInstancing.OnClick := @MenuTreeViewItemSceneInstancingClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSceneInstancing);

  MenuTreeViewItemPhysicsConfigurator := TMenuItem.Create(Self);
  MenuTreeViewItemPhysicsConfigurator.Caption := 'Physics World Gravity, Solver & Collider Material Configurator...';
  MenuTreeViewItemPhysicsConfigurator.OnClick := @MenuTreeViewItemPhysicsConfiguratorClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPhysicsConfigurator);

  MenuTreeViewItemUiResolutionTester := TMenuItem.Create(Self);
  MenuTreeViewItemUiResolutionTester.Caption := '2D UI Responsive Screen Resolution & Aspect Ratio Tester...';
  MenuTreeViewItemUiResolutionTester.OnClick := @MenuTreeViewItemUiResolutionTesterClick;
  MenuTreeView.Items.Add(MenuTreeViewItemUiResolutionTester);

  MenuTreeViewItemWorldTextCallout := TMenuItem.Create(Self);
  MenuTreeViewItemWorldTextCallout.Caption := 'Quick 3D World-Space Text Callout & Room Sign... (Shift: Object Nameplates)';
  MenuTreeViewItemWorldTextCallout.OnClick := @MenuTreeViewItemWorldTextCalloutClick;
  MenuTreeView.Items.Add(MenuTreeViewItemWorldTextCallout);

  MenuTreeViewItemQuickImageTransform := TMenuItem.Create(Self);
  MenuTreeViewItemQuickImageTransform.Caption := 'Quick 2D/3D Sprite, Decal & Tiled ImageTransform Setup...';
  MenuTreeViewItemQuickImageTransform.OnClick := @MenuTreeViewItemQuickImageTransformClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickImageTransform);

  MenuTreeViewItemHierarchySanitizer := TMenuItem.Create(Self);
  MenuTreeViewItemHierarchySanitizer.Caption := 'Hierarchy Transform & UI Pixel Sanitizer / Cleanup...';
  MenuTreeViewItemHierarchySanitizer.OnClick := @MenuTreeViewItemHierarchySanitizerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemHierarchySanitizer);

  MenuTreeViewItemExportHierarchyReport := TMenuItem.Create(Self);
  MenuTreeViewItemExportHierarchyReport.Caption := 'Export Design Hierarchy Tree & Asset Manifest (Markdown / CSV)...';
  MenuTreeViewItemExportHierarchyReport.OnClick := @MenuTreeViewItemExportHierarchyReportClick;
  MenuTreeView.Items.Add(MenuTreeViewItemExportHierarchyReport);

  MenuTreeViewItemQuickHudElements := TMenuItem.Create(Self);
  MenuTreeViewItemQuickHudElements.Caption := 'Quick 2D HUD Bars, Crosshair & Minimap Frame Generator... (Shift: Health Bar)';
  MenuTreeViewItemQuickHudElements.OnClick := @MenuTreeViewItemQuickHudElementsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickHudElements);

  MenuTreeViewItemQuickTerrainGenerator := TMenuItem.Create(Self);
  MenuTreeViewItemQuickTerrainGenerator.Caption := 'Quick 3D Procedural & Heightmap Terrain Generator... (Shift: Rolling Hills)';
  MenuTreeViewItemQuickTerrainGenerator.OnClick := @MenuTreeViewItemQuickTerrainGeneratorClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickTerrainGenerator);

  MenuTreeViewItemLivingAiSetup := TMenuItem.Create(Self);
  MenuTreeViewItemLivingAiSetup.Caption := 'Quick 3D Living Creature & AI Combat Behavior Setup... (Shift: Melee Enemy)';
  MenuTreeViewItemLivingAiSetup.OnClick := @MenuTreeViewItemLivingAiSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemLivingAiSetup);

  MenuTreeViewItemGameScreenTemplate := TMenuItem.Create(Self);
  MenuTreeViewItemGameScreenTemplate.Caption := 'Quick 2D Full-Screen Game Menu & Dialogue Screen Generator... (Shift: Main Menu)';
  MenuTreeViewItemGameScreenTemplate.OnClick := @MenuTreeViewItemGameScreenTemplateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemGameScreenTemplate);

  MenuTreeViewItemMultiViewportSetup := TMenuItem.Create(Self);
  MenuTreeViewItemMultiViewportSetup.Caption := 'Multi-Viewport PiP, 3D Minimap & Split-Screen Camera Rig...';
  MenuTreeViewItemMultiViewportSetup.OnClick := @MenuTreeViewItemMultiViewportSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemMultiViewportSetup);

  MenuTreeViewItemComponentPresets := TMenuItem.Create(Self);
  MenuTreeViewItemComponentPresets.Caption := 'Component Property Template / Preset Manager...';
  MenuTreeViewItemComponentPresets.OnClick := @MenuTreeViewItemComponentPresetsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemComponentPresets);

  MenuTreeViewItemQuickTiledMap := TMenuItem.Create(Self);
  MenuTreeViewItemQuickTiledMap.Caption := 'Quick 2D/3D Tiled Map (TCastleTiledMap) Setup... (Shift: Pixel-Art Map)';
  MenuTreeViewItemQuickTiledMap.OnClick := @MenuTreeViewItemQuickTiledMapClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickTiledMap);

  MenuTreeViewItemQuickFlashEffect := TMenuItem.Create(Self);
  MenuTreeViewItemQuickFlashEffect.Caption := 'Quick 2D Screen Flash, Fade & Damage Vignette (TCastleFlashEffect)... (Shift: Damage Flash)';
  MenuTreeViewItemQuickFlashEffect.OnClick := @MenuTreeViewItemQuickFlashEffectClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickFlashEffect);

  MenuTreeViewItemQuickNotifications := TMenuItem.Create(Self);
  MenuTreeViewItemQuickNotifications.Caption := 'Quick 2D In-Game Notifications & Combat Log (TCastleNotifications)... (Shift: Quest Log)';
  MenuTreeViewItemQuickNotifications.OnClick := @MenuTreeViewItemQuickNotificationsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickNotifications);

  MenuTreeViewItemClipPlaneSlicer := TMenuItem.Create(Self);
  MenuTreeViewItemClipPlaneSlicer.Caption := 'Quick 3D Cross-Section Cutaway & ClipPlane Slicer... (Shift: Dollhouse Slice)';
  MenuTreeViewItemClipPlaneSlicer.OnClick := @MenuTreeViewItemClipPlaneSlicerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemClipPlaneSlicer);

  MenuTreeViewItemLevelBoundaryWalls := TMenuItem.Create(Self);
  MenuTreeViewItemLevelBoundaryWalls.Caption := 'Quick 3D Level Bounds, Kill-Z & Invisible Perimeter Walls... (Shift: 4-Wall Enclosure)';
  MenuTreeViewItemLevelBoundaryWalls.OnClick := @MenuTreeViewItemLevelBoundaryWallsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemLevelBoundaryWalls);

  MenuTreeViewItemQuickMaskSetup := TMenuItem.Create(Self);
  MenuTreeViewItemQuickMaskSetup.Caption := 'Quick 2D Stencil Mask (TCastleMask) & Circular/Shape Clipping Setup... (Shift: Circular Mask)';
  MenuTreeViewItemQuickMaskSetup.OnClick := @MenuTreeViewItemQuickMaskSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickMaskSetup);

  MenuTreeViewItemQuickTypography := TMenuItem.Create(Self);
  MenuTreeViewItemQuickTypography.Caption := 'Quick Custom Font (TCastleFont) & Typography Outline Styler... (Shift: Crisp Outlined Text)';
  MenuTreeViewItemQuickTypography.OnClick := @MenuTreeViewItemQuickTypographyClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickTypography);

  MenuTreeViewItemQuickComponentFactory := TMenuItem.Create(Self);
  MenuTreeViewItemQuickComponentFactory.Caption := 'Quick Component Factory (TCastleComponentFactory) & Spawner Template Setup...';
  MenuTreeViewItemQuickComponentFactory.OnClick := @MenuTreeViewItemQuickComponentFactoryClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickComponentFactory);

  MenuTreeViewItemQuickShapeGenerator := TMenuItem.Create(Self);
  MenuTreeViewItemQuickShapeGenerator.Caption := 'Quick 2D Vector Shape (TCastleShape) Badge, Pointer Arrow & Reticle Generator... (Shift: Objective Arrow)';
  MenuTreeViewItemQuickShapeGenerator.OnClick := @MenuTreeViewItemQuickShapeGeneratorClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickShapeGenerator);

  MenuTreeViewItemQuickInteractiveForm := TMenuItem.Create(Self);
  MenuTreeViewItemQuickInteractiveForm.Caption := 'Quick 2D Timer, Slider & Input Form Builder (TCastleFloatSlider / TCastleEdit / TCastleTimer)... (Shift: Audio/Graphics Form)';
  MenuTreeViewItemQuickInteractiveForm.OnClick := @MenuTreeViewItemQuickInteractiveFormClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickInteractiveForm);

  MenuTreeViewItemQuickTouchNav := TMenuItem.Create(Self);
  MenuTreeViewItemQuickTouchNav.Caption := 'Quick 2D Touch Navigation (TCastleTouchNavigation) & Mobile Virtual Joystick Setup... (Shift: Dual Touchsticks)';
  MenuTreeViewItemQuickTouchNav.OnClick := @MenuTreeViewItemQuickTouchNavClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickTouchNav);

  MenuTreeViewItemQuickToggleGroup := TMenuItem.Create(Self);
  MenuTreeViewItemQuickToggleGroup.Caption := 'Quick 2D Checkbox (TCastleCheckbox) & Toggle Pill Settings Card Builder... (Shift: Graphics Toggles)';
  MenuTreeViewItemQuickToggleGroup.OnClick := @MenuTreeViewItemQuickToggleGroupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickToggleGroup);

  MenuTreeViewItemNineSliceSetup := TMenuItem.Create(Self);
  MenuTreeViewItemNineSliceSetup.Caption := 'Quick 2D Nine-Slice (ProtectedSides) Scalable Frame & Button Skin Configurator... (Shift: 16px 9-Slice)';
  MenuTreeViewItemNineSliceSetup.OnClick := @MenuTreeViewItemNineSliceSetupClick;
  MenuTreeView.Items.Add(MenuTreeViewItemNineSliceSetup);

  MenuTreeViewItemMultiLightTweaker := TMenuItem.Create(Self);
  MenuTreeViewItemMultiLightTweaker.Caption := 'Quick 3D Multi-Light Kelvin Color Temperature, Intensity & Shadow Tweaker... (Shift: Golden Hour)';
  MenuTreeViewItemMultiLightTweaker.OnClick := @MenuTreeViewItemMultiLightTweakerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemMultiLightTweaker);

  MenuTreeViewItemQuickFontFamily := TMenuItem.Create(Self);
  MenuTreeViewItemQuickFontFamily.Caption := 'Quick 2D Font Family (TCastleFontFamily) & HTML Rich-Text Styler... (Shift: Enable Rich HTML)';
  MenuTreeViewItemQuickFontFamily.OnClick := @MenuTreeViewItemQuickFontFamilyClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickFontFamily);

  MenuTreeViewItemQuickBitmapFont := TMenuItem.Create(Self);
  MenuTreeViewItemQuickBitmapFont.Caption := 'Quick 2D Sprite-Sheet Bitmap Font (TCastleBitmapFont) Configurator... (Shift: 16x6 Retro Grid)';
  MenuTreeViewItemQuickBitmapFont.OnClick := @MenuTreeViewItemQuickBitmapFontClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickBitmapFont);

  MenuTreeViewItemQuickScrollView := TMenuItem.Create(Self);
  MenuTreeViewItemQuickScrollView.Caption := 'Quick 2D Scrollable List & Table View (TCastleScrollView) Builder... (Shift: Quest Log ScrollView)';
  MenuTreeViewItemQuickScrollView.OnClick := @MenuTreeViewItemQuickScrollViewClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickScrollView);

  MenuTreeViewItemQuickCrosshair := TMenuItem.Create(Self);
  MenuTreeViewItemQuickCrosshair.Caption := 'Quick 2D Built-In Crosshair (TCastleCrosshair) & Aim Reticle Configurator... (Shift: Cyan Crosshair)';
  MenuTreeViewItemQuickCrosshair.OnClick := @MenuTreeViewItemQuickCrosshairClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickCrosshair);

  MenuTreeViewItemQuickTerrainCombine := TMenuItem.Create(Self);
  MenuTreeViewItemQuickTerrainCombine.Caption := 'Quick 3D Combined Multi-Source Terrain (TCastleTerrainCombine) Rig... (Shift: Macro+Detail Terrain)';
  MenuTreeViewItemQuickTerrainCombine.OnClick := @MenuTreeViewItemQuickTerrainCombineClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickTerrainCombine);

  MenuTreeViewItemQuickThirdPersonRig := TMenuItem.Create(Self);
  MenuTreeViewItemQuickThirdPersonRig.Caption := 'Quick 3D Third-Person Character & Follow-Camera Rig (TCastleThirdPersonNavigation)... (Shift: Action RPG Rig)';
  MenuTreeViewItemQuickThirdPersonRig.OnClick := @MenuTreeViewItemQuickThirdPersonRigClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickThirdPersonRig);

  MenuTreeViewItemQuickVirtualKeyboard := TMenuItem.Create(Self);
  MenuTreeViewItemQuickVirtualKeyboard.Caption := 'Quick 2D Virtual On-Screen Keyboard & Keypad Grid Builder... (Shift: QWERTY Keyboard)';
  MenuTreeViewItemQuickVirtualKeyboard.OnClick := @MenuTreeViewItemQuickVirtualKeyboardClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickVirtualKeyboard);

  MenuTreeViewItemQuickColorCustomizer := TMenuItem.Create(Self);
  MenuTreeViewItemQuickColorCustomizer.Caption := 'Quick 2D Color Swatch & RGBA Sliders Customizer Card... (Shift: Sci-Fi Armor Tint)';
  MenuTreeViewItemQuickColorCustomizer.OnClick := @MenuTreeViewItemQuickColorCustomizerClick;
  MenuTreeView.Items.Add(MenuTreeViewItemQuickColorCustomizer);

  MenuTreeViewItemDesignReadinessAudit := TMenuItem.Create(Self);
  MenuTreeViewItemDesignReadinessAudit.Caption := 'Final Pre-Release Design Readiness & Asset Integrity Auditor...';
  MenuTreeViewItemDesignReadinessAudit.OnClick := @MenuTreeViewItemDesignReadinessAuditClick;
  MenuTreeView.Items.Add(MenuTreeViewItemDesignReadinessAudit);

  MenuTreeViewItemExportModelWizard := TMenuItem.Create(Self);
  MenuTreeViewItemExportModelWizard.Caption := 'Export 3D Viewport / Selected Subtree to glTF / X3D / STL Model... (Shift: Embedded glTF/X3D)';
  MenuTreeViewItemExportModelWizard.OnClick := @MenuTreeViewItemExportModelWizardClick;
  MenuTreeView.Items.Add(MenuTreeViewItemExportModelWizard);

  MenuTreeViewItemGroupSelected := TMenuItem.Create(Self);
  MenuTreeViewItemGroupSelected.Caption := 'Group Selected Under New Transform (Ctrl+G)';
  MenuTreeViewItemGroupSelected.OnClick := @MenuTreeViewItemGroupSelectedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemGroupSelected);

  MenuTreeViewItemUngroupSelected := TMenuItem.Create(Self);
  MenuTreeViewItemUngroupSelected.Caption := 'Ungroup Selected Transform(s) (Ctrl+Shift+G)';
  MenuTreeViewItemUngroupSelected.OnClick := @MenuTreeViewItemUngroupSelectedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemUngroupSelected);

  MenuTreeViewItemArrayDuplicate := TMenuItem.Create(Self);
  MenuTreeViewItemArrayDuplicate.Caption := 'Array Duplicate... (Ctrl+Shift+D)';
  MenuTreeViewItemArrayDuplicate.OnClick := @MenuTreeViewItemArrayDuplicateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemArrayDuplicate);

  MenuTreeViewItemRadialDuplicate := TMenuItem.Create(Self);
  MenuTreeViewItemRadialDuplicate.Caption := 'Radial / Circular Duplicate... (Ctrl+Alt+D)';
  MenuTreeViewItemRadialDuplicate.OnClick := @MenuTreeViewItemRadialDuplicateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemRadialDuplicate);

  MenuTreeViewItemGridDuplicate := TMenuItem.Create(Self);
  MenuTreeViewItemGridDuplicate.Caption := '2D / 3D Grid Duplicate... (Ctrl+Alt+G)';
  MenuTreeViewItemGridDuplicate.OnClick := @MenuTreeViewItemGridDuplicateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemGridDuplicate);

  MenuTreeViewItemScatterDuplicate := TMenuItem.Create(Self);
  MenuTreeViewItemScatterDuplicate.Caption := 'Scatter Duplicate on Ground... (Ctrl+Alt+S)';
  MenuTreeViewItemScatterDuplicate.OnClick := @MenuTreeViewItemScatterDuplicateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemScatterDuplicate);

  MenuTreeViewItemReplaceSelected := TMenuItem.Create(Self);
  MenuTreeViewItemReplaceSelected.Caption := 'Replace Selected With... (Ctrl+Shift+R)';
  MenuTreeViewItemReplaceSelected.OnClick := @MenuTreeViewItemReplaceSelectedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemReplaceSelected);

  MenuTreeViewItemSelectSameClass := TMenuItem.Create(Self);
  MenuTreeViewItemSelectSameClass.Caption := 'Select All of Same Class';
  MenuTreeViewItemSelectSameClass.OnClick := @MenuTreeViewItemSelectSameClassClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectSameClass);

  MenuTreeViewItemSelectSameUrl := TMenuItem.Create(Self);
  MenuTreeViewItemSelectSameUrl.Caption := 'Select All With Same Asset URL';
  MenuTreeViewItemSelectSameUrl.OnClick := @MenuTreeViewItemSelectSameUrlClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectSameUrl);

  MenuTreeViewItemSelectWithinRadius := TMenuItem.Create(Self);
  MenuTreeViewItemSelectWithinRadius.Caption := 'Select Within Radius...';
  MenuTreeViewItemSelectWithinRadius.OnClick := @MenuTreeViewItemSelectWithinRadiusClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectWithinRadius);

  MenuTreeViewItemSelectByPattern := TMenuItem.Create(Self);
  MenuTreeViewItemSelectByPattern.Caption := 'Select By Name Pattern...';
  MenuTreeViewItemSelectByPattern.OnClick := @MenuTreeViewItemSelectByPatternClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectByPattern);

  MenuTreeViewItemSelectOverlapping := TMenuItem.Create(Self);
  MenuTreeViewItemSelectOverlapping.Caption := 'Select Overlapping Transforms (Ctrl+Shift+O)';
  MenuTreeViewItemSelectOverlapping.OnClick := @MenuTreeViewItemSelectOverlappingClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectOverlapping);

  MenuTreeViewItemSelectBySize := TMenuItem.Create(Self);
  MenuTreeViewItemSelectBySize.Caption := 'Select By Bounding-Box Size...';
  MenuTreeViewItemSelectBySize.OnClick := @MenuTreeViewItemSelectBySizeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectBySize);

  MenuTreeViewItemSelectSameElevation := TMenuItem.Create(Self);
  MenuTreeViewItemSelectSameElevation.Caption := 'Select At Same Elevation (Y)... (Ctrl+Shift+E)';
  MenuTreeViewItemSelectSameElevation.OnClick := @MenuTreeViewItemSelectSameElevationClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectSameElevation);

  MenuTreeViewItemSelectInCameraFrustum := TMenuItem.Create(Self);
  MenuTreeViewItemSelectInCameraFrustum.Caption := 'Select Visible In Camera View (Ctrl+Shift+F)';
  MenuTreeViewItemSelectInCameraFrustum.OnClick := @MenuTreeViewItemSelectInCameraFrustumClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectInCameraFrustum);

  MenuTreeViewItemSelectByAxisRange := TMenuItem.Create(Self);
  MenuTreeViewItemSelectByAxisRange.Caption := 'Select By Axis Coordinate Slice... (Ctrl+Shift+B)';
  MenuTreeViewItemSelectByAxisRange.OnClick := @MenuTreeViewItemSelectByAxisRangeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectByAxisRange);

  MenuTreeViewItemSelectEmptyTransforms := TMenuItem.Create(Self);
  MenuTreeViewItemSelectEmptyTransforms.Caption := 'Select Empty / Unreferenced Transforms (Ctrl+Shift+U)';
  MenuTreeViewItemSelectEmptyTransforms.OnClick := @MenuTreeViewItemSelectEmptyTransformsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectEmptyTransforms);

  MenuTreeViewItemSelectNonUniformScale := TMenuItem.Create(Self);
  MenuTreeViewItemSelectNonUniformScale.Caption := 'Select Non-Uniformly Scaled Transforms (Ctrl+Shift+N)';
  MenuTreeViewItemSelectNonUniformScale.OnClick := @MenuTreeViewItemSelectNonUniformScaleClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectNonUniformScale);

  MenuTreeViewItemSelectRotatedTransforms := TMenuItem.Create(Self);
  MenuTreeViewItemSelectRotatedTransforms.Caption := 'Select Rotated / Tilted Transforms (Ctrl+Shift+T)';
  MenuTreeViewItemSelectRotatedTransforms.OnClick := @MenuTreeViewItemSelectRotatedTransformsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectRotatedTransforms);

  MenuTreeViewItemSelectWithBehaviors := TMenuItem.Create(Self);
  MenuTreeViewItemSelectWithBehaviors.Caption := 'Select Transforms With Behaviors / Physics (Ctrl+Shift+K)';
  MenuTreeViewItemSelectWithBehaviors.OnClick := @MenuTreeViewItemSelectWithBehaviorsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectWithBehaviors);

  MenuTreeViewItemSelectLightsAndCameras := TMenuItem.Create(Self);
  MenuTreeViewItemSelectLightsAndCameras.Caption := 'Select All Lights & Cameras (Ctrl+Shift+J)';
  MenuTreeViewItemSelectLightsAndCameras.OnClick := @MenuTreeViewItemSelectLightsAndCamerasClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectLightsAndCameras);

  MenuTreeViewItemSelectSoundSources := TMenuItem.Create(Self);
  MenuTreeViewItemSelectSoundSources.Caption := 'Select Transforms With Sound Sources (Ctrl+Shift+W)';
  MenuTreeViewItemSelectSoundSources.OnClick := @MenuTreeViewItemSelectSoundSourcesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectSoundSources);

  MenuTreeViewItemSelectHidden := TMenuItem.Create(Self);
  MenuTreeViewItemSelectHidden.Caption := 'Select All Hidden Components (Ctrl+Shift+H)';
  MenuTreeViewItemSelectHidden.OnClick := @MenuTreeViewItemSelectHiddenClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectHidden);

  MenuTreeViewItemSelectOutliers := TMenuItem.Create(Self);
  MenuTreeViewItemSelectOutliers.Caption := 'Select Far Outlier Transforms (Ctrl+Shift+Y)';
  MenuTreeViewItemSelectOutliers.OnClick := @MenuTreeViewItemSelectOutliersClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectOutliers);

  MenuTreeViewItemSelectMissingUrl := TMenuItem.Create(Self);
  MenuTreeViewItemSelectMissingUrl.Caption := 'Select Components With Missing / Broken Asset URL (Ctrl+Shift+Q)';
  MenuTreeViewItemSelectMissingUrl.OnClick := @MenuTreeViewItemSelectMissingUrlClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectMissingUrl);

  MenuTreeViewItemSelectDuplicatePos := TMenuItem.Create(Self);
  MenuTreeViewItemSelectDuplicatePos.Caption := 'Select Co-Located / Duplicate-Position Transforms (Ctrl+Shift+I)';
  MenuTreeViewItemSelectDuplicatePos.OnClick := @MenuTreeViewItemSelectDuplicatePosClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectDuplicatePos);

  MenuTreeViewItemSelectLeaves := TMenuItem.Create(Self);
  MenuTreeViewItemSelectLeaves.Caption := 'Select Leaf / Terminal Transforms (Ctrl+Alt+L)';
  MenuTreeViewItemSelectLeaves.OnClick := @MenuTreeViewItemSelectLeavesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectLeaves);

  MenuTreeViewItemSelectGroups := TMenuItem.Create(Self);
  MenuTreeViewItemSelectGroups.Caption := 'Select Group / Parent Transforms (Ctrl+Alt+N)';
  MenuTreeViewItemSelectGroups.OnClick := @MenuTreeViewItemSelectGroupsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectGroups);

  MenuTreeViewItemSelectDesignInstances := TMenuItem.Create(Self);
  MenuTreeViewItemSelectDesignInstances.Caption := 'Select Nested Design / Prefab Instances (Ctrl+Alt+I)';
  MenuTreeViewItemSelectDesignInstances.OnClick := @MenuTreeViewItemSelectDesignInstancesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectDesignInstances);

  MenuTreeViewItemSelectPrimitives := TMenuItem.Create(Self);
  MenuTreeViewItemSelectPrimitives.Caption := 'Select 3D Primitive / Greybox Shapes (Ctrl+Alt+J)';
  MenuTreeViewItemSelectPrimitives.OnClick := @MenuTreeViewItemSelectPrimitivesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectPrimitives);

  MenuTreeViewItemSelectSceneMeshes := TMenuItem.Create(Self);
  MenuTreeViewItemSelectSceneMeshes.Caption := 'Select 3D Scene / Mesh Instances (Ctrl+Alt+])';
  MenuTreeViewItemSelectSceneMeshes.OnClick := @MenuTreeViewItemSelectSceneMeshesClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectSceneMeshes);

  MenuTreeViewItemSelectUIControls := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIControls.Caption := 'Select 2D UI Controls / Interactive Widgets (Ctrl+Alt+\)';
  MenuTreeViewItemSelectUIControls.OnClick := @MenuTreeViewItemSelectUIControlsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIControls);

  MenuTreeViewItemSelectUIContainers := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIContainers.Caption := 'Select 2D UI Layout Containers (Panels / Groups) (Ctrl+Alt+0)';
  MenuTreeViewItemSelectUIContainers.OnClick := @MenuTreeViewItemSelectUIContainersClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIContainers);

  MenuTreeViewItemSelectUIImagesAndLabels := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIImagesAndLabels.Caption := 'Select 2D UI Images & Text Labels (Ctrl+Alt+8)';
  MenuTreeViewItemSelectUIImagesAndLabels.OnClick := @MenuTreeViewItemSelectUIImagesAndLabelsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIImagesAndLabels);

  MenuTreeViewItemSelectUISizingMode := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUISizingMode.Caption := 'Select 2D UI By Responsive Sizing / Anchor Mode (Ctrl+Alt+Shift+S)';
  MenuTreeViewItemSelectUISizingMode.OnClick := @MenuTreeViewItemSelectUISizingModeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUISizingMode);

  MenuTreeViewItemSelectUICustomStyle := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUICustomStyle.Caption := 'Select 2D UI With Custom Styling / Font / Border (Ctrl+Alt+Shift+U)';
  MenuTreeViewItemSelectUICustomStyle.OnClick := @MenuTreeViewItemSelectUICustomStyleClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUICustomStyle);

  MenuTreeViewItemSelectUIOutsideParent := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIOutsideParent.Caption := 'Select 2D UI Extending Outside Parent Bounds (Ctrl+Alt+Shift+O)';
  MenuTreeViewItemSelectUIOutsideParent.OnClick := @MenuTreeViewItemSelectUIOutsideParentClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIOutsideParent);

  MenuTreeViewItemSelectUIOverlapping := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIOverlapping.Caption := 'Select Overlapping Sibling 2D UI Controls (Ctrl+Alt+Shift+I)';
  MenuTreeViewItemSelectUIOverlapping.OnClick := @MenuTreeViewItemSelectUIOverlappingClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIOverlapping);

  MenuTreeViewItemSelectUIDegenerate := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIDegenerate.Caption := 'Select Zero-Sized / Tiny 2D UI Controls (Ctrl+Alt+Shift+Z)';
  MenuTreeViewItemSelectUIDegenerate.OnClick := @MenuTreeViewItemSelectUIDegenerateClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIDegenerate);

  MenuTreeViewItemSelectDefaultNamed := TMenuItem.Create(Self);
  MenuTreeViewItemSelectDefaultNamed.Caption := 'Select Default-Named / Deeply Nested Components (Ctrl+Alt+Shift+N)';
  MenuTreeViewItemSelectDefaultNamed.OnClick := @MenuTreeViewItemSelectDefaultNamedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectDefaultNamed);

  MenuTreeViewItemSelectShadowAudit := TMenuItem.Create(Self);
  MenuTreeViewItemSelectShadowAudit.Caption := 'Select Shadow-Casting Lights / Custom Shadow-Culling Scenes (Ctrl+Alt+Shift+;)';
  MenuTreeViewItemSelectShadowAudit.OnClick := @MenuTreeViewItemSelectShadowAuditClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectShadowAudit);

  MenuTreeViewItemSelectPhysicsAudit := TMenuItem.Create(Self);
  MenuTreeViewItemSelectPhysicsAudit.Caption := 'Select Physics Collider / RigidBody Misconfigurations (Ctrl+Alt+Shift+\)';
  MenuTreeViewItemSelectPhysicsAudit.OnClick := @MenuTreeViewItemSelectPhysicsAuditClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectPhysicsAudit);

  MenuTreeViewItemSelectNegativeScale := TMenuItem.Create(Self);
  MenuTreeViewItemSelectNegativeScale.Caption := 'Select Negative-Scale / Mirrored-Determinant Transforms (Ctrl+Alt+Shift+-)';
  MenuTreeViewItemSelectNegativeScale.OnClick := @MenuTreeViewItemSelectNegativeScaleClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectNegativeScale);

  MenuTreeViewItemSelectUIFractional := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIFractional.Caption := 'Select Fractional-Pixel / Unsnapped 2D UI Controls (Ctrl+Alt+Shift+0)';
  MenuTreeViewItemSelectUIFractional.OnClick := @MenuTreeViewItemSelectUIFractionalClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIFractional);

  MenuTreeViewItemSelectMultiViewports := TMenuItem.Create(Self);
  MenuTreeViewItemSelectMultiViewports.Caption := 'Select Viewports & Cameras / PiP Viewports (Ctrl+Alt+Shift+5)';
  MenuTreeViewItemSelectMultiViewports.OnClick := @MenuTreeViewItemSelectMultiViewportsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectMultiViewports);

  MenuTreeViewItemSelectUIClipped := TMenuItem.Create(Self);
  MenuTreeViewItemSelectUIClipped.Caption := 'Select Clipped & ScrollView 2D UI Controls (Ctrl+Alt+Shift+9)';
  MenuTreeViewItemSelectUIClipped.OnClick := @MenuTreeViewItemSelectUIClippedClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectUIClipped);

  MenuTreeViewItemCopyTransform := TMenuItem.Create(Self);
  MenuTreeViewItemCopyTransform.Caption := 'Copy Transform / UI Layout (Ctrl+Alt+C)';
  MenuTreeViewItemCopyTransform.OnClick := @MenuTreeViewItemCopyTransformClick;
  MenuTreeView.Items.Add(MenuTreeViewItemCopyTransform);

  MenuTreeViewItemPasteTransform := TMenuItem.Create(Self);
  MenuTreeViewItemPasteTransform.Caption := 'Paste Transform / UI Layout (Ctrl+Alt+V)';
  MenuTreeViewItemPasteTransform.OnClick := @MenuTreeViewItemPasteTransformClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPasteTransform);

  MenuTreeViewItemInvertSelection := TMenuItem.Create(Self);
  MenuTreeViewItemInvertSelection.Caption := 'Invert Selection (Ctrl+I)';
  MenuTreeViewItemInvertSelection.OnClick := @MenuTreeViewItemInvertSelectionClick;
  MenuTreeView.Items.Add(MenuTreeViewItemInvertSelection);

  MenuTreeViewItemSelectChildren := TMenuItem.Create(Self);
  MenuTreeViewItemSelectChildren.Caption := 'Select Direct Children (Ctrl+])';
  MenuTreeViewItemSelectChildren.OnClick := @MenuTreeViewItemSelectChildrenClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectChildren);

  MenuTreeViewItemSelectDescendants := TMenuItem.Create(Self);
  MenuTreeViewItemSelectDescendants.Caption := 'Select All Descendants (Ctrl+Shift+])';
  MenuTreeViewItemSelectDescendants.OnClick := @MenuTreeViewItemSelectDescendantsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSelectDescendants);

  MenuTreeViewItemExpandAll := TMenuItem.Create(Self);
  MenuTreeViewItemExpandAll.Caption := 'Expand Subtree';
  MenuTreeViewItemExpandAll.OnClick := @MenuTreeViewItemExpandAllClick;
  MenuTreeView.Items.Add(MenuTreeViewItemExpandAll);

  MenuTreeViewItemCollapseAll := TMenuItem.Create(Self);
  MenuTreeViewItemCollapseAll.Caption := 'Collapse Subtree';
  MenuTreeViewItemCollapseAll.OnClick := @MenuTreeViewItemCollapseAllClick;
  MenuTreeView.Items.Add(MenuTreeViewItemCollapseAll);

  MenuTreeViewItemSandboxesDiff := TMenuItem.Create(Self);
  MenuTreeViewItemSandboxesDiff.Caption := 'Design Sandboxes & Visual Diff / Merge...';
  MenuTreeViewItemSandboxesDiff.OnClick := @MenuTreeViewItemSandboxesDiffClick;
  MenuTreeView.Items.Add(MenuTreeViewItemSandboxesDiff);

  MenuTreeViewItemTerrainBrushMode := TMenuItem.Create(Self);
  MenuTreeViewItemTerrainBrushMode.Caption := 'Toggle 3D Terrain Sculpt & Splatmap Brush Mode (Alt+T)';
  MenuTreeViewItemTerrainBrushMode.OnClick := @MenuTreeViewItemTerrainBrushModeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemTerrainBrushMode);

  MenuTreeViewItemScatterBrushMode := TMenuItem.Create(Self);
  MenuTreeViewItemScatterBrushMode.Caption := 'Toggle 3D PCG / Foliage Scatter Brush Mode (Alt+P)';
  MenuTreeViewItemScatterBrushMode.OnClick := @MenuTreeViewItemScatterBrushModeClick;
  MenuTreeView.Items.Add(MenuTreeViewItemScatterBrushMode);

  MenuTreeViewItemPinScatterInstance := TMenuItem.Create(Self);
  MenuTreeViewItemPinScatterInstance.Caption := 'Pin / Unpin Selected Scatter Instance(s) ([Pinned])';
  MenuTreeViewItemPinScatterInstance.OnClick := @MenuTreeViewItemPinScatterInstanceClick;
  MenuTreeView.Items.Add(MenuTreeViewItemPinScatterInstance);

  MenuTreeViewItemNprShaderStudio := TMenuItem.Create(Self);
  MenuTreeViewItemNprShaderStudio.Caption := 'Stylized / NPR Shader Studio && Light Budget Audit...';
  MenuTreeViewItemNprShaderStudio.OnClick := @MenuTreeViewItemNprShaderStudioClick;
  MenuTreeView.Items.Add(MenuTreeViewItemNprShaderStudio);

  MenuTreeViewItemLightBudgetOverlay := TMenuItem.Create(Self);
  MenuTreeViewItemLightBudgetOverlay.Caption := 'Toggle 3D Light && Shadow Budget Complexity Overlay';
  MenuTreeViewItemLightBudgetOverlay.OnClick := @MenuTreeViewItemLightBudgetOverlayClick;
  MenuTreeView.Items.Add(MenuTreeViewItemLightBudgetOverlay);

  MenuTreeViewItemReviewPins := TMenuItem.Create(Self);
  MenuTreeViewItemReviewPins.Caption := 'Spatial Review Pins ("Canvas Pins") && Camera Bookmarks...';
  MenuTreeViewItemReviewPins.OnClick := @MenuTreeViewItemReviewPinsClick;
  MenuTreeView.Items.Add(MenuTreeViewItemReviewPins);

  MenuTreeViewItemDrop3DReviewPin := TMenuItem.Create(Self);
  MenuTreeViewItemDrop3DReviewPin.Caption := 'Drop 3D Spatial Review Pin at Current Camera';
  MenuTreeViewItemDrop3DReviewPin.OnClick := @MenuTreeViewItemDrop3DReviewPinClick;
  MenuTreeView.Items.Add(MenuTreeViewItemDrop3DReviewPin);

  OrganizeHierarchyContextMenuSubmenus;

  ControlsTree.OnDblClick := @ControlsTreeDblClick;
  ControlsTree.OnKeyDown := @ControlsTreeKeyDown;

  SaveDesignDialog.InitialDir := UriToFilenameSafe(ApplicationDataOverride);
  ExportToModelDialog.InitialDir := UriToFilenameSafe(ApplicationDataOverride);
  ExportToModelDialog.Filter := SaveNode_FileFilters;

  TabInfo.TabVisible := false;

  ChangeMode(moTranslate); // most expected default

  BuildComponentsMenu(
    MenuTreeViewItemAddUserInterface,
    MenuTreeViewItemAddTransform,
    MenuTreeViewItemAddBehavior,
    MenuTreeViewItemAddNonVisual,
    @MenuItemAddComponentClick);
  BuildComponentsMenu(
    MenuItemChangeClassUserInterface,
    MenuItemChangeClassTransform,
    MenuItemChangeClassBehavior,
    MenuItemChangeClassNonVisual,
    @MenuItemChangeClassClick);

  FCurrentViewportObserver := TFreeNotificationObserver.Create(Self);
  FCurrentViewportObserver.OnFreeNotification := {$ifdef FPC}@{$endif} CurrentViewportFreeNotification;

  // Synchronize initial simulation action and toolbar button states
  UpdateSimulationActions;

  (*
  // The TransformDesigning mechanism works, but it unused for now.
  FTransformDesigningObserver := TFreeNotificationObserver.Create(Self);
  FTransformDesigningObserver.OnFreeNotification := {$ifdef FPC}@{$endif} TransformDesigningFreeNotification;
  *)
  UpdateEditorDataForPropertyEditors;

  FindActive := true;
  if UnrealStarshipThemeEnabled then
  begin
    FindActive := true;
    LabelHierarchy.Caption := 'World Outliner';
    LabelHierarchy.Font.Style := [Graphics.fsBold];
    TabBasic.Caption := 'Details';
    ButtonStudioHub.Caption := Format('Studios (%d)', [TStudioHubManager.StudioCount]);
  end;

  EditFindInHierarchy.TextHint := 'Search Outliner (Name or +Class)...';
  EditFindInHierarchy.Hint := 'Filter World Outliner by actor/component name or class (use +ClassName to filter by class). Press F3 for next match.';
  EditFindInHierarchy.ShowHint := true;
  SetEnabledVisible(EditFindInHierarchy, FindActive);

  ButtonToggleStudioShelf := TSpeedButton.Create(Self);
  ButtonToggleStudioShelf.Caption := 'Tools +';
  ButtonToggleStudioShelf.Hint := 'Expand or collapse quick Studio shortcut pills in the Viewport header';
  ButtonToggleStudioShelf.ShowHint := true;
  ButtonToggleStudioShelf.AutoSize := true;
  ButtonToggleStudioShelf.Constraints.MinHeight := 30;
  ButtonToggleStudioShelf.Constraints.MinWidth := 56;
  ButtonToggleStudioShelf.BorderSpacing.Left := 4;
  ButtonToggleStudioShelf.OnClick := @ButtonToggleStudioShelfClick;
  ButtonToggleStudioShelf.Parent := PanelMiddleTop;

  if UnrealStarshipThemeEnabled then
  begin
    FStudioShelfExpanded := false;
    SyncStudioShelfVisibility;
    BuildUnrealEditorBars;
    ApplyUnrealThemeToControlTree(Self, True);
  end;

  { Synchronize ActionListDesign and action-backed TSpeedButtons with dark theme
    icon sets. Note that LCL TSpeedButton caches its own Images reference when
    loaded from LFM, so each action TSpeedButton is also updated via
    UpdateButtonForDarkTheme when dark theme is active. }
  if UseIconsAndColorsForDarkTheme then
  begin
    ActionListDesign.Images := Icons.ToolbarIconsDarkInactive;
    UpdateButtonForDarkTheme(ButtonPlayStop);
    UpdateButtonForDarkTheme(ButtonSimulationPlayStop);
    UpdateButtonForDarkTheme(ButtonSimulationPause);
    UpdateButtonForDarkTheme(ButtonApiReferenceForCurrent);
    UpdateButtonForDarkTheme(ButtonInteractMode);
    UpdateButtonForDarkTheme(ButtonSelectMode);
    UpdateButtonForDarkTheme(ButtonTranslateMode);
    UpdateButtonForDarkTheme(ButtonRotateMode);
    UpdateButtonForDarkTheme(ButtonScaleMode);
  end;
end;

destructor TDesignFrame.Destroy;
var
  F: TCollectionPropertyEditorForm;
  I: Integer;
begin
  for I := 0 to 9 do
    FreeAndNil(FSelectionSets[I]);
  for I := 0 to High(FSelectionHistory) do
    FreeAndNil(FSelectionHistory[I]);
  for I := 1 to 5 do
    FreeAndNil(FComponentColorTags[I]);
  FreeAndNil(TreeNodeMap);
  FreeAndNil(CameraPreview);
  FreeAndNil(FComponentEditorDesigner);
  FreeAndNil(LastSelected);
  FreeAndNil(FLockedComponents);
  FreeAndNil(FFavoriteComponents);
  FreeAndNil(FComponentNotes);
  FreeAndNil(FComponentPresets);
  FreeAndNil(FSandboxManager);
  CloseAllOpenNonModalStudios;
  FreeAndNil(FOpenNonModalStudios);

  if CollectionPropertyEditorForm <> nil then
  begin
    F := CollectionPropertyEditorForm;
    CollectionPropertyEditorFormUnassign;
    F.Close;
  end;

  inherited Destroy;
end;

procedure TDesignFrame.CollectionPropertyEditorFormUnassign;
begin
  if CollectionPropertyEditorForm <> nil then
  begin
    // unassign our callbacks from the form, as this TDesignFrame instance will no longer be valid
    CollectionPropertyEditorForm.OnClose := nil;
    CollectionPropertyEditorForm.CollectionListBox.OnClick := nil;
    CollectionPropertyEditorForm.AddButton.OnClick := nil;
    CollectionPropertyEditorForm.DeleteButton.OnClick := nil;
    CollectionPropertyEditorForm.MoveUpButton.OnClick := nil;
    CollectionPropertyEditorForm.MoveDownButton.OnClick := nil;
    CollectionPropertyEditorForm.RemoveFreeNotification(Self);
    CollectionPropertyEditorForm := nil;
  end;
end;

procedure TDesignFrame.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
  begin
    if AComponent = CollectionPropertyEditorForm then
      CollectionPropertyEditorFormUnassign;
    if AComponent = FScatterPrototype then
    begin
      FScatterPrototype := nil;
      UpdateScatterBrushToolbarUI;
    end;
    if AComponent = FScatterTargetGroup then
    begin
      FScatterTargetGroup := nil;
      UpdateScatterBrushToolbarUI;
    end;
  end;
end;

procedure TDesignFrame.SaveDesign(const Url: String);
begin
  if DesignRoot is TCastleUserInterface then
    UserInterfaceSave(TCastleUserInterface(DesignRoot), Url)
  else
  if DesignRoot is TCastleTransform then
    TransformSave(TCastleTransform(DesignRoot), Url)
  else
    ComponentSave(DesignRoot, Url);
  FDesignModified := false;
  FDesignUrl := Url; // after successfull save
  OnUpdateFormCaption(Self);
end;

procedure TDesignFrame.ClearDesign;
var
  I: Integer;
begin
  // ControlsTree.Items.Clear; // do not clear, we will always rebuild ControlsTree to just apply differences

  FPilotTransform := nil;
  FPilotModified := false;
  if ButtonPilotTransform <> nil then
    ButtonPilotTransform.Caption := 'Pilot Transform';

  if FLockedComponents <> nil then
    FLockedComponents.Clear;
  if FFavoriteComponents <> nil then
    FFavoriteComponents.Clear;
  if FComponentNotes <> nil then
    FComponentNotes.Clear;
  for I := 1 to 5 do
    if FComponentColorTags[I] <> nil then
      FComponentColorTags[I].Clear;
  for I := 0 to 9 do
    if FSelectionSets[I] <> nil then
      FSelectionSets[I].Clear;
  for I := 0 to High(FSelectionHistory) do
    if FSelectionHistory[I] <> nil then
      FSelectionHistory[I].Clear;
  FSelectionHistoryCount := 0;
  FSelectionHistoryIndex := -1;
  UpdateSelectionHistoryButtons;

  { Clear selection before freeing DesignOwner. Callers that reload or
    replace the current design in-place (PerformUndoRedo, SimulationStop,
    ChangeClass, ShowReplaceComponentPalette, or OpenDesign reloading the
    same FDesignUrl) capture GetSavedSelection prior to OpenDesign and
    restore it via RestoreSavedSelection after UpdateDesign. }
  ControlsTree.ClearSelection;
  CloseAllOpenNonModalStudios;

  UpdateSelectedControl;
  //CastleControl.Controls.Clear; // don't clear it, leave DesignerLayer
  FDesignRoot := nil;
  FreeAndNil(CameraPreview);

  // this actually frees everything inside DesignRoot
  FreeAndNil(DesignOwner);
end;

procedure TDesignFrame.PerformUndoRedo(const UHE: TUndoHistoryElement);
var
  NewDesignOwner, NewDesignRoot: TComponent;
  InspectorType: TInspectorType;
  LoadInfo: TInternalComponentLoadInfo;
begin
  for InspectorType in TInspectorType do
    Inspector[InspectorType].SaveChanges;

  LoadInfo := TInternalComponentLoadInfo.Create;
  try
    LoadInfo.PreserveDataAcrossUndo := DesignOwner;

    NewDesignOwner := TComponent.Create(Self);
    NewDesignRoot := InternalStringToComponent(UHE.Data, NewDesignOwner, LoadInfo);
    OpenDesign(NewDesignRoot, NewDesignOwner, FDesignUrl);
  finally FreeAndNil(LoadInfo) end;

  RestoreSavedSelection(UHE.Selection);
end;

function TDesignFrame.GetInspectorForActiveTab: TOIPropertyGrid;
var
  InspectorType: TInspectorType;
begin
  for InspectorType in TInspectorType do
  begin
    if Inspector[InspectorType].Parent = ControlProperties.ActivePage then
      Exit(Inspector[InspectorType]);
  end;
  Result := nil;
end;

function TDesignFrame.GetSavedSelection: TSavedSelection;
var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  SelectedC: TComponent;
  ActiveInspector: TOIPropertyGrid;
begin
  Result.SelectedComponent := '';
  GetSelected(SelectedList, SelectedCount, true);
  try
    { In case of modifying subcomponent, like TCastleViewport.Items,
      the currently selected component is not owned by whole design owner,
      so it will not be later found by name in RestoreSavedSelection.
      Save all DesignOwner-owned selected component names (separated by NL)
      so multi-selection is preserved across Undo, Redo, and Physics stop. }
    for I := 0 to SelectedCount - 1 do
    begin
      SelectedC := SelectedList[I];
      if (SelectedC <> nil) and
         (SelectedC.Owner = DesignOwner) and
         (SelectedC.Name <> '') then
        Result.SelectedComponent := SAppendPart(Result.SelectedComponent, NL, SelectedC.Name);
    end;
  finally
    FreeAndNil(SelectedList);
  end;

  if (CurrentViewport <> nil) and
     (CurrentViewport.Owner = DesignOwner) then
    Result.CurrentViewport := CurrentViewport.Name
  else
    Result.CurrentViewport := '';

  Result.TabIndex := ControlProperties.TabIndex;

  ActiveInspector := GetInspectorForActiveTab;
  if ActiveInspector <> nil then
    Result.ItemIndex := ActiveInspector.ItemIndex
  else
    Result.ItemIndex := -1;
end;

procedure TDesignFrame.RestoreSavedSelection(const S: TSavedSelection);
var
  C: TComponent;
  V: TCastleViewport;
  ActiveInspector: TOIPropertyGrid;
  NameList: TStringList;
  RestoredList: TComponentList;
  I: Integer;
  CompName: String;
begin
  if S.SelectedComponent <> '' then
  begin
    NameList := TStringList.Create;
    RestoredList := TComponentList.Create(false);
    try
      NameList.Text := S.SelectedComponent;
      for I := 0 to NameList.Count - 1 do
      begin
        CompName := Trim(NameList[I]);
        if CompName = '' then
          Continue;
        C := DesignOwner.FindComponent(CompName);
        if C = nil then
        begin
          WritelnLog('Cannot restore selection, as component "%s" no longer exists. This is normal if e.g. stopping physics removes an object added during physics simulation.', [
            CompName
          ]);
        end else
          RestoredList.Add(C);
      end;

      if RestoredList.Count > 0 then
      begin
        if RestoredList.Count = 1 then
          SetSelectedComponent(RestoredList[0])
        else
          SetSelected(RestoredList);

        { Restore object inspector state only if we could restore SelectedComponent,
          as object inspector should show the selected component. }
        if S.ItemIndex >= 0 then
        begin
          ControlProperties.TabIndex := S.TabIndex;

          ActiveInspector := GetInspectorForActiveTab;
          if ActiveInspector <> nil then
            ActiveInspector.SetItemIndexAndFocus(S.ItemIndex)
          else
            WritelnWarning('Cannot restore selection inspector ItemIndex, because inspector not found');
        end;
      end;
    finally
      FreeAndNil(RestoredList);
      FreeAndNil(NameList);
    end;
  end;

  if S.CurrentViewport <> '' then
  begin
    { We restore CurrentViewport, otherwise stopping physics would set CurrentViewport
      to nil if it was previously made non-nil because of hovering over a viewport
      (and not selecting viewport or something inside viewport). }
    C := DesignOwner.FindComponent(S.CurrentViewport);
    if (C = nil) or not (C is TCastleViewport) then
    begin
      WritelnLog('Cannot restore CurrentViewport, as viewport "%s" no longer exists or is no longer a TCastleViewport.', [
        S.CurrentViewport
      ]);
    end else
    begin
      V := C as TCastleViewport;
      SetCurrentViewport(V);
      { Note: This will also update FShowColliders on viewport,
        so e.g. Stop of physics will keep showing colliders. }
    end;
  end;

  { After restoring design, reliably focus the CastleControl,
    not the edit box of some property
    (which is optionally done by ActiveInspector.SetItemIndexAndFocus above).
    This allows using our general shortcuts, like Ctrl+Z, reliably after RestoreSavedSelection,
    in particular you can use Ctrl+Z after Ctrl+Z. }
  FocusDesign;
end;

procedure TDesignFrame.PerformRedo;
begin
  PerformUndoRedo(UndoSystem.Redo);
end;

procedure TDesignFrame.PerformUndo;
begin
  {//save current edited value and
  if not UndoSystem.IsRedoPossible then
  begin
    RecordUndo;
    UndoSystem.Undo;
  end;}
  PerformUndoRedo(UndoSystem.Undo);
end;

procedure TDesignFrame.UpdateObjectInspectorTimer(Sender: TObject);

  function IsControlInsideInspector(C: TControl): Boolean;
  var
    InspectorType: TInspectorType;
  begin
    while C <> nil do
    begin
      if C = ControlProperties then
        Exit(true);
      for InspectorType in TInspectorType do
        if C = Inspector[InspectorType] then
          Exit(true);
      C := C.Parent;
    end;
    Result := false;
  end;

var
  ParentForm: TCustomForm;
  ActiveInspector: TOIPropertyGrid;
begin
  { In many cases, properties may change outside the Object Inspector
    (e.g. TCastleTransform changes by ExposeTransforms mechanism or Physics Simulation,
    or Caption changes because you modified Name).
    Refresh only the active inspector tab and only when keyboard focus is NOT inside
    ControlProperties / Object Inspector, so we never interrupt active typing or reset the edit cursor. }
  if FDesignRoot = nil then
    Exit;
  ParentForm := GetParentForm(Self);
  if (ParentForm <> nil) and IsControlInsideInspector(ParentForm.ActiveControl) then
    Exit;

  ActiveInspector := GetInspectorForActiveTab;
  if ActiveInspector <> nil then
    ActiveInspector.RefreshPropertyValues;
end;

procedure TDesignFrame.OpenDesign(const NewDesignRoot, NewDesignOwner: TComponent;
  NewDesignUrl: String);

  { Note: NewDesignUrl parameter is *not* const.

    Because OpenDesign uses ClearDesign which destroys some components,
    and one of these components may be the owner of AnsiString with NewDesignUrl.
    So we have to keep refcount of NewDesignUrl,
    otherwise ClearDesign could free NewDesignUrl and then all its
    refences are invalid pointers, and OnUpdateFormCaption will crash.

    Testcase: Open any UI state design that uses TCastleDesign, click
    "Open Referenced Design".
    In this case, TCastleDesignComponentEditor.ExecuteVerb passes
    TCastleDesign.URL and NewDesignUrl, and ClearDesign removes this
    TCastleDesign instance.
  }

  { Initialize TCastleViewport that is internal, and used to edit
    .castle-transform. It requires some special considerations,
    as it needs a good camera/navigation, but also user cannot modify them,
    and they are not saved to .castle-transform. }
  procedure InitializeDesignViewportForTransforms(const V: TCastleViewport);
  var
    APos, ADir, AUp, AGravityUp: TVector3;
  begin
    { This Name is user-visible: if user selects anything in viewport,
      we show CurrentViewport.Name in header. }
    V.Name := 'InternalViewport';
    V.Transparent := true;
    V.FullSize := true;

    { Add headlight to design-time camera this way.
      Note that doing "V.Items.UseHeadLight := hlOn" would not have a desired
      effect, as this headlight would be done only from runtime camera,
      which we don't care about in this case. }
    V.InternalCamera.Add(TCastleDirectionalLight.Create(NewDesignOwner));

    CameraViewpointForWholeScene(V.Items.BoundingBox, 2, 1, false, true,
      APos, ADir, AUp, AGravityUp);
    V.InternalCamera.SetWorldView(APos, ADir, AUp);
    V.InternalCamera.GravityUp := AGravityUp;
  end;

var
  //LabelNonVisualHint: TCastleLabel;
  DesignRootVisual: Boolean;
begin
  ClearDesign;

  { We use CastleControl.Controls.InsertBack here, to keep DesignerLayer
    in the front. }

  DesignRootVisual :=
    (NewDesignRoot is TCastleUserInterface) or
    (NewDesignRoot is TCastleTransform);

  if DesignRootVisual then
  begin
    CameraPreview := TCameraPreview.Create(nil, NewDesignOwner);
    CastleControl.Controls.InsertBack(CameraPreview.UiRoot);
  end;

  if NewDesignRoot is TCastleUserInterface then
  begin
    CastleControl.Controls.InsertBack(NewDesignRoot as TCastleUserInterface);
    Assert(DesignRootVisual);
  end else
  if NewDesignRoot is TCastleTransform then
  begin
    FDesignViewportForTransforms := TCastleViewport.Create(NewDesignOwner);
    FDesignViewportForTransforms.Items.Add(NewDesignRoot as TCastleTransform);
    { Do this after adding NewDesignRoot, as it wants good Items.BoundingBox }
    InitializeDesignViewportForTransforms(FDesignViewportForTransforms);
    CastleControl.Controls.InsertBack(FDesignViewportForTransforms);
    Assert(DesignRootVisual);
  end else
  begin
    { This is normal situation for non-visual components. }
    (*
    LabelNonVisualHint := TCastleLabel.Create(NewDesignOwner);
    LabelNonVisualHint.Caption := 'This design does not contain any visual components.' + NL +
      'The root of this design has class:' + NL +
      NL +
      NewDesignRoot.ClassName;
    LabelNonVisualHint.Anchor(hpMiddle);
    LabelNonVisualHint.Anchor(vpMiddle);
    LabelNonVisualHint.FontSize := 40;
    CastleControl.Controls.InsertBack(LabelNonVisualHint);
    *)
    Assert(not DesignRootVisual);
  end;

  SetEnabledVisible(CastleControl, DesignRootVisual);
  SetEnabledVisible(PanelMiddleTop, DesignRootVisual);

  // set background to gray
  CastleControl.Container.BackgroundColor := Vector4(0.5, 0.5, 0.5, 1);

  // replace DesignXxx variables, once loading successfull
  FDesignRoot := NewDesignRoot;
  FDesignUrl := NewDesignUrl;
  DesignOwner := NewDesignOwner;
  FDesignModified := DesignUrl = ''; // when opening '', mark new hierarchy modified

  // Allows object inspectors to find matching components, e.g. when editing Viewport.Items.MainScene
  PropertyEditorHook.LookupRoot := DesignOwner;
  PropertyEditorHook.AddHandlerModified(@PropertyEditorModified);

  UpdateDesign;
  OnUpdateFormCaption(Self);
end;

procedure TDesignFrame.OpenDesign(const NewDesignUrl: String);
var
  NewDesignRoot, NewDesignOwner: TComponent;
  Mime: String;
  SavedSelection: TSavedSelection;
  HasSavedSelection: Boolean;
begin
  HasSavedSelection := (FDesignUrl <> '') and (FDesignUrl = NewDesignUrl);
  if HasSavedSelection then
    SavedSelection := GetSavedSelection
  else
    SavedSelection := Default(TSavedSelection);

  NewDesignOwner := TComponent.Create(Self);

  try
    Mime := UriMimeType(NewDesignUrl);
    if Mime = 'text/x-castle-user-interface' then
      NewDesignRoot := UserInterfaceLoad(NewDesignUrl, NewDesignOwner)
    else
    if Mime = 'text/x-castle-transform' then
      NewDesignRoot := TransformLoad(NewDesignUrl, NewDesignOwner)
    else
    if (Mime = 'text/x-castle-component') or
       // open CastleLocalProjectSettings.json, and future CastleProject.json
       (Mime = 'application/json') then
      NewDesignRoot := ComponentLoad(NewDesignUrl, NewDesignOwner)
    else
      raise Exception.CreateFmt('Unrecognized file extension %s (MIME type %s)',
        [ExtractUriExt(NewDesignUrl), Mime]);
  except
    { Testcase: try to load using UserInterfaceLoad a file
      that has TCastleTransform inside. UserInterfaceLoad makes EInvalidCast. }
    on E: Exception do
    begin
      E.Message := 'Error when loading ' + UriDisplay(NewDesignUrl) + ': ' + E.Message;
      raise;
    end;
  end;

  UndoSystem.ClearUndoHistory;

  OpenDesign(NewDesignRoot, NewDesignOwner, NewDesignUrl);

  if HasSavedSelection then
    RestoreSavedSelection(SavedSelection);
  if (ControlsTree.SelectionCount = 0) and (NewDesignRoot <> nil) then
    SetSelectedComponent(NewDesignRoot);

  RecordUndo('Open design', High(TUndoCommentPriority)); // Technically this is impossible to see this Undo comment
end;

function TDesignFrame.FormCaption: String;
var
  DesignName: String;
begin
  // calculate DesignName
  if DesignUrl <> '' then
    DesignName := ExtractUriName(DesignUrl)
  else
  if DesignRoot is TCastleTransform then
    DesignName := 'New Transform'
  else
  if DesignRoot is TCastleUserInterface then
    DesignName := 'New User Interface'
  else
    // generic, should not happen now
    DesignName := 'New Component';
  Result := '[' + Iff(DesignModified, '*', '') + DesignName + '] ';
end;

procedure TDesignFrame.BeforeProposeSaveDesign;
var
  InspectorType: TInspectorType;
begin
  { call SaveChanges to be sure to have good DesignModified value.
    Otherwise when editing e.g. TCastleButton.Caption,
    you can press F9 and have DesignModified = false,
    because PropertyGridModified doesn't occur because we actually
    press "tab" to focus another control. }
  for InspectorType in TInspectorType do
    Inspector[InspectorType].SaveChanges;
end;

procedure TDesignFrame.AddComponent(const ComponentClass: TComponentClass;
  const ComponentOnCreate: TNotifyEvent);
var
  ParentComponent: TComponent;
begin
  // calculate ParentComponent
  ParentComponent := GetSelectedComponent;
  { User can use "Add Behavior" when another TCastleBehavior is selected,
    it means to insert into the parent TCastleTransform.
    E.g. usecase: add collider when rigid body is selected. }
  if ComponentClass.InheritsFrom(TCastleBehavior) and
     (ParentComponent is TCastleBehavior) then
  begin
    ParentComponent := TCastleBehavior(ParentComponent).Parent;
  end;
  { If nothing was selected, add to DesignRoot }
  if ParentComponent = nil then
    ParentComponent := DesignRoot;

  AddComponent(ParentComponent, ComponentClass, ComponentOnCreate);
end;

function TDesignFrame.AddComponent(const ParentComponent: TComponent;
  const ComponentClass: TComponentClass;
  const ComponentOnCreate: TNotifyEvent;
  const BaseNewComponentName: String;
  const InsertIndex: Integer): TComponent;

  function CreateComponent: TComponent;
  begin
    Result := ComponentClass.Create(DesignOwner) as TComponent;
    if Assigned(ComponentOnCreate) then // call ComponentOnCreate ASAP after constructor
      ComponentOnCreate(Result);
    Result.Name := ProposeComponentName(ComponentClass, DesignOwner, BaseNewComponentName);
  end;

  procedure FinishAddingComponent(const NewComponent: TComponent);
  begin
    UpdateDesign;
    { Holding Shift when adding a component keeps the parent component selected,
      allowing users to rapidly add multiple sibling children under the same container
      without re-selecting the parent each time. }
    if (ssShift in GetKeyShiftState) or (mkShift in CastleControl.Container.Pressed.Modifiers) then
      SelectedComponent := ParentComponent
    else
      SelectedComponent := NewComponent; // select after adding, makes it natural to edit
    ModifiedOutsideObjectInspector('Add ' + NewComponent.Name + ' to ' + ParentComponent.Name, ucHigh);
  end;

  procedure AutoCreateRigidBody(const Collider: TCastleCollider; const ParentComponent: TCastleTransform);
  var
    RBody: TCastleRigidBody;
  begin
    RBody := AddComponent(ParentComponent, TCastleRigidBody, nil) as TCastleRigidBody;
    if Collider.Mode2D then
      RBody.Setup2D;
  end;

  function AddToTransform(const ParentComponent: TCastleTransform): TComponent;
  begin
    if ComponentClass.InheritsFrom(TCastleTransform) then
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.Insert(InsertIndex, Result as TCastleTransform)
      else
        ParentComponent.Add(Result as TCastleTransform);
      FinishAddingComponent(Result);
    end else
    if ComponentClass.InheritsFrom(TCastleUserInterface) then
    begin
      raise Exception.Create(Format('Cannot add TCastleUserInterface descendant (%s) when the parent is a TCastleTransform descendant (%s). Select a parent that descends from TCastleUserInterface.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    if ComponentClass.InheritsFrom(TCastleBehavior) then
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.InsertBehavior(InsertIndex, Result as TCastleBehavior)
      else
        ParentComponent.AddBehavior(Result as TCastleBehavior);
      try
        { Show colliders on newly added component }
        if (Result is TCastleCollider) and FShowColliders then
          UpdateColliders(ParentComponent);
        { If component is TCastleMeshCollider try to set Scene property to parent }
        if (Result is TCastleMeshCollider) and ParentComponent.HasColliderMesh then
          (Result as TCastleMeshCollider).Mesh := ParentComponent;
        (*
        // The TransformDesigning mechanism works, but it unused for now.
        { When creating new behavior under selected transform, call DesigningBegin.
          This way temporary anchors appear immediately on newly added physics joint. }
        if ParentComponent = TransformDesigning then
          (Result as TCastleBehavior).DesigningBegin;
        *)
        { auto-create TCastleRigidBody after adding collider }
        if (Result is TCastleCollider) and
           (ParentComponent.FindBehavior(TCastleRigidBody) = nil) then
          AutoCreateRigidBody(TCastleCollider(Result), ParentComponent);
      finally
        FinishAddingComponent(Result);
      end;
    end else
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.InsertNonVisualComponent(InsertIndex, Result)
      else
        ParentComponent.AddNonVisualComponent(Result);
      FinishAddingComponent(Result);
    end;
  end;

  function AddToUserInterface(const ParentComponent: TCastleUserInterface): TComponent;
  begin
    if ComponentClass.InheritsFrom(TCastleUserInterface) then
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.InsertControl(InsertIndex, Result as TCastleUserInterface)
      else
        ParentComponent.InsertFront(Result as TCastleUserInterface);
      FinishAddingComponent(Result);
    end else
    if ComponentClass.InheritsFrom(TCastleTransform) then
    begin
      raise Exception.Create(Format('Cannot add TCastleTransform descendant (%s) when the parent is a TCastleUserInterface descendant (%s). Select a parent that descends from TCastleTransform, for example select Viewport.Items.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    if ComponentClass.InheritsFrom(TCastleBehavior) then
    begin
      raise Exception.Create(Format('Cannot add TCastleBehavior descendant (%s) when the parent is a TCastleUserInterface descendant (%s). Select a parent that descends from TCastleTransform, like TCastleTransform itself or TCastleScene.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.InsertNonVisualComponent(InsertIndex, Result)
      else
        ParentComponent.AddNonVisualComponent(Result);
      FinishAddingComponent(Result);
    end;
  end;

  function AddToComponent(const ParentComponent: TCastleComponent): TComponent;
  begin
    { Note that, technically,
      we could add TCastleUserInterface/TCastleTransform/TCastleBehavior
      to non-visual components list.
      But this would be confusing, so we disallow it in editor. }
    if ComponentClass.InheritsFrom(TCastleUserInterface) then
    begin
      raise Exception.Create(Format('To add TCastleUserInterface descendant (%s), select a parent that descends from TCastleUserInterface.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    if ComponentClass.InheritsFrom(TCastleTransform) then
    begin
      raise Exception.Create(Format('To add TCastleTransform descendant (%s), select a parent that descends from TCastleTransform, for example select Viewport.Items.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    if ComponentClass.InheritsFrom(TCastleBehavior) then
    begin
      raise Exception.Create(Format('To add TCastleBehavior descendant (%s), select a parent that descends from TCastleTransform, like TCastleTransform itself or TCastleScene.',
        [ComponentClass.ClassName, ParentComponent.ClassName]))
    end else
    begin
      Result := CreateComponent;
      if InsertIndex >= 0 then
        ParentComponent.InsertNonVisualComponent(InsertIndex, Result)
      else
        ParentComponent.AddNonVisualComponent(Result);
      FinishAddingComponent(Result);
    end;
  end;

begin
  { Cancel editing the component name, when adding a component.
    See https://trello.com/c/IC6NQx0X/59-bug-adding-a-component-to-a-component-that-is-being-currently-renamed-triggers-and-exception . }
  if ControlsTreeOneSelected <> nil then
    ControlsTreeOneSelected.EndEdit(true);

  if ParentComponent is TCastleUserInterface then
  begin
    Exit(AddToUserInterface(TCastleUserInterface(ParentComponent)));
  end else
  if ParentComponent is TCastleTransform then
  begin
    Exit(AddToTransform(TCastleTransform(ParentComponent)));
  end else
  if ParentComponent is TCastleComponent then
  begin
    Exit(AddToComponent(ParentComponent as TCastleComponent));
  end else
    raise Exception.Create(Format('Cannot add to the parent of class %s, select other parent before adding.',
      [ParentComponent.ClassName]))
end;

procedure TDesignFrame.FreeComponentRecursively(const C: TComponent);

  procedure FreeNonVisualChildren(const C: TCastleComponent);
  var
    I: Integer;
  begin
    for I := C.NonVisualComponentsCount - 1 downto 0 do
      if Deletable(C.NonVisualComponents[I]) then
        FreeComponentRecursively(C.NonVisualComponents[I]);
  end;

  procedure FreeTransformChildren(const T: TCastleTransform);
  var
    I: Integer;
  begin
    for I := T.Count - 1 downto 0 do
      if Deletable(T[I]) then
        FreeComponentRecursively(T[I]);
  end;

  procedure FreeBehaviorChildren(const T: TCastleTransform);
  var
    I: Integer;
  begin
    for I := T.BehaviorsCount - 1 downto 0 do
      if Deletable(T.Behaviors[I]) then
        FreeComponentRecursively(T.Behaviors[I]);
  end;

  procedure FreeUiChildren(const C: TCastleUserInterface);
  var
    I: Integer;
  begin
    for I := C.ControlsCount - 1 downto 0 do
      if Deletable(C.Controls[I]) then
        FreeComponentRecursively(C.Controls[I]);
  end;

begin
  if not Deletable(C) then
    Exit;

  { Check this assertion after Deletable check, as it may be invalid
    e.g. for gizmos that are csTransient. }
  Assert(C.Owner = DesignOwner);

  if C is TCastleComponent then
  begin
    FreeNonVisualChildren(TCastleComponent(C));
    if C is TCastleTransform then
    begin
      FreeBehaviorChildren(TCastleTransform(C));
      FreeTransformChildren(TCastleTransform(C));
    end else
    if C is TCastleUserInterface then
    begin
      FreeUiChildren(TCastleUserInterface(C));
      if C is TCastleViewport then
      begin
        FreeBehaviorChildren(TCastleViewport(C).Items);
        FreeTransformChildren(TCastleViewport(C).Items);
      end;
    end;
  end;
  { Remove designing objects before delete behavior }
//  if C is TCastleBehavior then
//    TCastleBehavior(C).DesigningEnd;
  C.Free;

  UpdateDesign;
end;

function TDesignFrame.DeleteSelectedPossible: Boolean;
var
  Selected: TComponentList;
  SelectedCount, I: Integer;
begin
  Result := false;
  GetSelected(Selected, SelectedCount, false);
  try
    if SelectedCount <> 0 then
      for I := 0 to Selected.Count - 1 do
        if Deletable(Selected[I]) then
          Exit(true);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.DeleteComponent(const AutoSelectParents: Boolean = false);

  { Explain to user why C cannot be deleted.
    We know that Deletable(C) = false at this point. }
  function ReasonWhyNotDeletable(const C: TComponent): String;
  var
    ReasonStart: String;
  begin
    ReasonStart := 'Cannot remove "' + C.Name + '":' + NL + NL;

    // This analyzes some conditions of Deletable and Selectable
    if C is TCastleToolTransform then
      Exit(ReasonStart + 'This is a temporary (tool) component, helpful to edit something, but it is not part of the final design. Use "Hide Joint Tools" to hide it.');
    if csTransient in C.ComponentStyle then
      Exit(ReasonStart + 'This is an internal component, you should not be able to even select it.');
    if csSubComponent in C.ComponentStyle then
      Exit(ReasonStart + 'This is a subcomponent, and subcomponents cannot be removed because owner depends that they always exist.');
    if C = DesignRoot then
      Exit(ReasonStart + 'This is the root component of the design. Design must always have a root component. You can only change it to something else using "Change Class".');

    // Shorter error message, if we don't know any specific reason
    Result := 'Cannot remove "' + C.Name + '".';
  end;

  function FirstDeletableComponent(const List: TComponentList): TComponent;
  var
    I: Integer;
  begin
    for I := 0 to List.Count - 1 do
      if Deletable(List[I]) then
        Exit(List[I]);
    Result := nil;
  end;

var
  Selected: TComponentList;
  SelectedCount: Integer;
  C, CandidateComp, FallbackComponent: TComponent;
  FirstSelNode, CandidateNode: TTreeNode;
  UndoSummary, FallbackComponentName: String;
begin
  GetSelected(Selected, SelectedCount, AutoSelectParents);
  try
    if SelectedCount <> 0 then // check this, otherwise Selected may be nil
    begin
      if SelectedCount = 1 then
        UndoSummary := Selected[0].Name
      else
        UndoSummary := SelectedCount.ToString + ' components';

      if (SelectedCount = 1) and not Deletable(Selected[0]) then
      begin
        { In this case we will not remove anything.
          Be vocal to user to explain "why", e.g. why root components cannot be removed. }
        ErrorBox(ReasonWhyNotDeletable(Selected[0]));
        Exit;
      end;

      { Determine fallback selection before deleting: prefer the previous
        unselected sibling ("keep selected above"), then the next unselected
        sibling, and finally the nearest unselected ancestor/parent component. }
      FallbackComponentName := '';
      if ControlsTree.SelectionCount > 0 then
      begin
        FirstSelNode := ControlsTree.Selections[0];
        if FirstSelNode <> nil then
        begin
          CandidateNode := FirstSelNode.GetPrevSibling;
          while (CandidateNode <> nil) and (FallbackComponentName = '') do
          begin
            CandidateComp := SelectedFromNode(CandidateNode, true);
            if (CandidateComp <> nil) and (Selected.IndexOf(CandidateComp) = -1) then
              FallbackComponentName := CandidateComp.Name
            else
              CandidateNode := CandidateNode.GetPrevSibling;
          end;

          if FallbackComponentName = '' then
          begin
            CandidateNode := FirstSelNode.GetNextSibling;
            while (CandidateNode <> nil) and (FallbackComponentName = '') do
            begin
              CandidateComp := SelectedFromNode(CandidateNode, true);
              if (CandidateComp <> nil) and (Selected.IndexOf(CandidateComp) = -1) then
                FallbackComponentName := CandidateComp.Name
              else
                CandidateNode := CandidateNode.GetNextSibling;
            end;
          end;

          CandidateNode := FirstSelNode.Parent;
          while (CandidateNode <> nil) and (FallbackComponentName = '') do
          begin
            CandidateComp := SelectedFromNode(CandidateNode, true);
            if (CandidateComp <> nil) and (Selected.IndexOf(CandidateComp) = -1) then
              FallbackComponentName := CandidateComp.Name
            else
              CandidateNode := CandidateNode.Parent;
          end;
        end;
      end;

      { We depend on the fact TComponentList observes freed items,
        and removes them automatically.
        This way also freeing something that frees something else
        should work (although we don't really need it now,
        DesignOwner owns everything). }

      repeat
        C := FirstDeletableComponent(Selected);
        if C <> nil then
          FreeComponentRecursively(C)
        else
          Break;
      until false;

      if (ControlsTree.SelectionCount = 0) and (FallbackComponentName <> '') then
      begin
        if (FDesignRoot <> nil) and (FDesignRoot.Name = FallbackComponentName) then
          FallbackComponent := FDesignRoot
        else
        if DesignOwner <> nil then
          FallbackComponent := DesignOwner.FindComponent(FallbackComponentName)
        else
          FallbackComponent := nil;
        if FallbackComponent <> nil then
          SetSelectedComponent(FallbackComponent);
      end;

      { call this after UpdateDesign, otherwise tree is not ready,
        and events caused by ModifiedOutsideObjectInspector may expect it is. }
      ModifiedOutsideObjectInspector('Delete ' + UndoSummary, ucHigh);
    end;
  finally FreeAndNil(Selected) end;
end;

procedure TDesignFrame.CopyComponent;
const
  { For copying, copying auto-parent is not intuitive,
    see https://github.com/castle-engine/castle-engine/issues/522 . }
  AutoSelectParents = false;
var
  Sel: TComponent;
begin
  Sel := GetSelectedComponent(AutoSelectParents);
  if (Sel <> nil) and
     (not (csSubComponent in Sel.ComponentStyle)) then
  begin
    Clipboard.AsText := ComponentToString(Sel)
  end else
  begin
    ErrorBox('Select exactly one component, that is not a subcomponent, to copy');
  end;
end;

procedure TDesignFrame.PasteComponent;

  procedure FinishAddingComponent(const NewComponent: TComponent);
  begin
    UpdateDesign;
    SelectedComponent := NewComponent; // select after adding, makes it natural to edit
    ModifiedOutsideObjectInspector('Paste ' + NewComponent.Name, ucHigh);
  end;

var
  Selected: TComponentList;
  SelectedCount: Integer;
  ParentComponent, NewComponent: TComponent;
begin
  try
    NewComponent := StringToComponent(Clipboard.AsText, DesignOwner);
  except
    on E: Exception do
    begin
      ErrorBox('Cliboard doesn''t seem to contain a copied component.' + NL + NL +
        'Trying to deserialize it failed with the error:' + NL + NL +
        ExceptMessage(E));
      Exit;
    end;
  end;

  // calculate ParentComponent
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount = 1 then
      ParentComponent := Selected.First
    else
      ParentComponent := DesignRoot;
  finally FreeAndNil(Selected) end;

  if NewComponent is TCastleUserInterface then
  begin
    if not (ParentComponent is TCastleUserInterface) then
    begin
      ErrorBox('Clipboard contains a TCastleUserInterface instance, you need to select a TCastleUserInterface as a parent before doing "Paste Component"');
      FreeAndNil(NewComponent);
      Exit;
    end;
    (ParentComponent as TCastleUserInterface).InsertFront(NewComponent as TCastleUserInterface);
    FinishAddingComponent(NewComponent);
  end else
  if NewComponent is TCastleTransform then
  begin
    if not (ParentComponent is TCastleTransform) then
    begin
      ErrorBox('Clipboard contains a TCastleTransform instance, you need to select a TCastleTransform as a parent before doing "Paste Component"');
      FreeAndNil(NewComponent);
      Exit;
    end;
    (ParentComponent as TCastleTransform).Add(NewComponent as TCastleTransform);
    FinishAddingComponent(NewComponent);
  end else
  if NewComponent is TCastleBehavior then
  begin
    if not (ParentComponent is TCastleTransform) then
    begin
      ErrorBox('Clipboard contains a TCastleTransform instance, you need to select a TCastleTransform as a parent before doing "Paste Component"');
      FreeAndNil(NewComponent);
      Exit;
    end;
    (ParentComponent as TCastleTransform).AddBehavior(NewComponent as TCastleBehavior);
    FinishAddingComponent(NewComponent);
  end else
  begin
    ErrorBox(Format('Clipboard contains an instance of %s class, cannot insert it into the design',
      [NewComponent.ClassName]));
    FreeAndNil(NewComponent);
  end;
end;

procedure TDesignFrame.CutComponent;
const
  { For deletion, better to not select parent to avoid removing too much.
    See https://github.com/castle-engine/castle-engine/issues/521 . }
  AutoSelectParents = false;
var
  Sel: TComponent;
begin
  Sel := GetSelectedComponent(AutoSelectParents);
  if (Sel <> nil) and
     (not (csSubComponent in Sel.ComponentStyle)) then
  begin
    Clipboard.AsText := ComponentToString(Sel);
    DeleteComponent(AutoSelectParents);
  end else
  begin
    ErrorBox('Select exactly one component, that is not a subcomponent, to copy');
  end;
end;

function TDesignFrame.NonVisualComponentParent(const C: TComponent): TCastleComponent;
var
  CNode: TTreeNode;
  ParentComp: TComponent;
begin
  if not TreeNodeMap.TryGetValue(C, CNode) then
    raise EInternalError.Create('Cannot get parent of non-visual component: we cannot find the node in ControlsTree');

  // This can happen if C is root component in design
  if CNode.Parent = nil then
    Exit(nil);

  { Note: SelectedFromNode will automatically lookup higher parent,
    in case parent is special "Non-visual component" text node. }
  ParentComp := SelectedFromNode(CNode.Parent);
  if ParentComp = nil then
    raise EInternalError.Create('Cannot get parent of non-visual component: parent node not a regular component');

  if not (ParentComp is TCastleComponent) then
    raise EInternalError.Create('Cannot get parent of non-visual component: parent is TComponent but not TCastleComponent');

  Result := ParentComp as TCastleComponent;
end;

function TDesignFrame.IsComponentDescendantOfSelection(const C: TComponent;
  const List: TComponentList): Boolean;
var
  Node: TTreeNode;
begin
  Result := false;
  if (C = nil) or (List = nil) then Exit;
  if not TreeNodeMap.TryGetValue(C, Node) then Exit;

  Node := Node.Parent;
  while Node <> nil do
  begin
    if (Node.Data <> nil) and (List.IndexOf(TComponent(Node.Data)) <> -1) then
      Exit(true);
    Node := Node.Parent;
  end;
end;

procedure TDesignFrame.DuplicateComponent;

  function DuplicateSingleUserInterface(const Selected: TCastleUserInterface): TComponent;
  var
    ParentComp, NewComp: TCastleUserInterface;
    ComponentString: String;
    InsertIndex: Integer;
  begin
    Result := nil;
    ParentComp := Selected.Parent;
    if ParentComp = nil then Exit;
    ComponentString := ComponentToString(Selected);
    NewComp := StringToComponent(ComponentString, DesignOwner) as TCastleUserInterface;
    InsertIndex := ParentComp.IndexOfControl(Selected);
    ParentComp.InsertControl(InsertIndex + 1, NewComp);
    Result := NewComp;
  end;

  function DuplicateSingleTransform(const Selected: TCastleTransform): TComponent;
  var
    ParentComp, NewComp: TCastleTransform;
    ComponentString: String;
    InsertIndex: Integer;
  begin
    Result := nil;
    ParentComp := Selected.Parent;
    if ParentComp = nil then Exit;
    ComponentString := ComponentToString(Selected);
    NewComp := StringToComponent(ComponentString, DesignOwner) as TCastleTransform;
    InsertIndex := ParentComp.List.IndexOf(Selected);
    ParentComp.Insert(InsertIndex + 1, NewComp);
    Result := NewComp;
  end;

  function DuplicateSingleNonVisualComponent(const Selected: TCastleComponent): TComponent;
  var
    ParentComp, NewComp: TCastleComponent;
    ComponentString: String;
    InsertIndex: Integer;
  begin
    Result := nil;
    ParentComp := NonVisualComponentParent(Selected);
    if ParentComp = nil then Exit;
    ComponentString := ComponentToString(Selected);
    NewComp := StringToComponent(ComponentString, DesignOwner) as TCastleComponent;
    InsertIndex := ParentComp.NonVisualComponentsIndexOf(Selected);
    ParentComp.InsertNonVisualComponent(InsertIndex + 1, NewComp);
    Result := NewComp;
  end;

var
  SelectedList, NewComponents: TComponentList;
  SelectedCount, I: Integer;
  Sel, NewComp: TComponent;
  FirstOldName: String;
begin
  GetSelected(SelectedList, SelectedCount, false);
  try
    if SelectedCount = 0 then
    begin
      ErrorBox('Select at least one component (that is not the root or a subcomponent) to duplicate.');
      Exit;
    end;

    NewComponents := TComponentList.Create(false);
    try
      FirstOldName := '';
      for I := 0 to SelectedCount - 1 do
      begin
        Sel := SelectedList[I];
        if (Sel = nil) or
           (Sel = DesignRoot) or
           (csSubComponent in Sel.ComponentStyle) or
           IsComponentDescendantOfSelection(Sel, SelectedList) then
          Continue;

        NewComp := nil;
        if Sel is TCastleUserInterface then
          NewComp := DuplicateSingleUserInterface(Sel as TCastleUserInterface)
        else
        if Sel is TCastleTransform then
          NewComp := DuplicateSingleTransform(Sel as TCastleTransform)
        else
        if Sel is TCastleComponent then
          NewComp := DuplicateSingleNonVisualComponent(Sel as TCastleComponent);

        if NewComp <> nil then
        begin
          if FirstOldName = '' then
            FirstOldName := Sel.Name;
          NewComponents.Add(NewComp);
        end;
      end;

      if NewComponents.Count = 0 then
      begin
        ErrorBox('To duplicate, select one or more components with a parent (not the root or subcomponents).');
        Exit;
      end;

      UpdateDesign;
      SetSelected(NewComponents);
      if NewComponents.Count = 1 then
        ModifiedOutsideObjectInspector('Duplicate ' + FirstOldName + '->' + NewComponents[0].Name, ucHigh)
      else
        ModifiedOutsideObjectInspector(Format('Duplicate %d components', [NewComponents.Count]), ucHigh);
    finally
      FreeAndNil(NewComponents);
    end;
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.DuplicateLinkedComponent;

  procedure FinishAddingComponent(const NewComponent: TCastleTransformReference);
  begin
    // UpdateDesign; // no need to, AddComponent already does this
    // SelectedComponent := NewComponent; // no need to, AddComponent already does this
    Assert(NewComponent.Reference <> nil);
    ModifiedOutsideObjectInspector('Created reference ' + NewComponent.Name +
      ' to ' + NewComponent.Reference.Name, ucHigh);
  end;

  procedure DuplicateLinkedTransform(const Selected: TCastleTransform);
  var
    ParentComp, ReferenceTarget: TCastleTransform;
    NewReference: TCastleTransformReference;
    BaseNewComponentName: String;
    InsertIndex: Integer;
  begin
    ParentComp := Selected.Parent;
    if ParentComp = nil then
    begin
      ErrorBox('To duplicate, select component with exactly one parent');
      Exit;
    end;

    // When using "Duplicate Linked" over an existing TCastleTransformReference,
    // create another TCastleTransformReference to the same target,
    // not TCastleTransformReference to TCastleTransformReference.
    ReferenceTarget := Selected;
    if Selected is TCastleTransformReference then
    begin
      ReferenceTarget := TCastleTransformReference(Selected).Reference;
      if ReferenceTarget = nil then
      begin
        ErrorBox('To duplicate linked, select a target component (not TCastleTransformReference), or select another TCastleTransformReference with non-nil Target. Now you selected TCastleTransformReference with Target=nil.');
        Exit;
      end;
    end;
    Assert(ReferenceTarget <> nil);

    BaseNewComponentName := 'Reference' + StripNumericSuffix(ReferenceTarget.Name);

    InsertIndex := ParentComp.List.IndexOf(Selected) + 1;

    NewReference := AddComponent(ParentComp, TCastleTransformReference, nil,
      BaseNewComponentName, InsertIndex) as TCastleTransformReference;
    NewReference.Reference := ReferenceTarget;
    // copy transformation parameters Selected -> NewReference
    NewReference.Translation := Selected.Translation;
    NewReference.Rotation := Selected.Rotation;
    NewReference.Scale := Selected.Scale;
    NewReference.Center := Selected.Center;
    NewReference.ScaleOrientation := Selected.ScaleOrientation;

    FinishAddingComponent(NewReference);
  end;

var
  Sel: TComponent;
begin
  Sel := SelectedComponent;
  if (Sel <> nil) and
     (not (csSubComponent in Sel.ComponentStyle)) then
  begin
    if Sel is TCastleTransform then
      DuplicateLinkedTransform(Sel as TCastleTransform)
    else
      ErrorBox('To duplicate (linked, using TCastleTransformReference), select TCastleTransform component');
  end else
    ErrorBox('To duplicate (linked), select exactly one component that is not a subcomponent');
end;

function TDesignFrame.SelectedViewport: TCastleViewport;

  { Return viewport indicated by T, or @nil if none. }
  function ViewportOfTransform(const T: TCastleTransform): TCastleViewport;
  begin
    if T.World <> nil then
      Result := T.World.Owner as TCastleViewport
    else
      Result := nil;
  end;

  { Return viewport indicated by B, or @nil if none. }
  function ViewportOfBehavior(const B: TCastleBehavior): TCastleViewport;
  begin
    if B.Parent <> nil then
      Result := ViewportOfTransform(B.Parent)
    else
      Result := nil;
  end;

  { Return viewport indicated by C, or @nil if none. }
  function ViewportOfComponent(const C: TComponent): TCastleViewport;
  var
    ViewportChild: TCastleUserInterface;
  begin
    Result := nil;

    if C is TCastleViewport then
    begin
      Result := C as TCastleViewport;
    end else
    if C is TCastleUserInterface then
    begin
      { When hovering over TCastleNavigation, or TCastleTouchNavigation,
        or really any UI as viewport child -> select viewport. }
      ViewportChild := C as TCastleUserInterface;
      if {ViewportChild.FullSize and} (ViewportChild.Parent is TCastleViewport) then
      begin
        Result := ViewportChild.Parent as TCastleViewport;
      end;
    end else
    if C is TCastleTransform then
      Result := ViewportOfTransform(C as TCastleTransform)
    else
    if C is TCastleBehavior then
      Result := ViewportOfBehavior(C as TCastleBehavior);
  end;

var
  Selected: TComponentList;
  SelectedCount, I: Integer;
  NewResult: TCastleViewport;
begin
  Result := nil;

  GetSelected(Selected, SelectedCount);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      NewResult := ViewportOfComponent(Selected[I]);

      if NewResult <> nil then
      begin
        if (Result <> nil) and (Result <> NewResult) then
          Exit(nil); // multiple viewports selected
        Result := NewResult;
      end;
    end;
  finally FreeAndNil(Selected) end;
end;

procedure TDesignFrame.UIScaling(const UIScaling: TUIScaling;
  const UIReferenceWidth, UIReferenceHeight: Single);
begin
  CastleControl.Container.UIScaling := UIScaling;
  CastleControl.Container.UIReferenceWidth := UIReferenceWidth;
  CastleControl.Container.UIReferenceHeight := UIReferenceHeight;
end;

procedure TDesignFrame.CurrentComponentApiUrl(var Url: String);

  function InspectorTypeFromActiveControl(const C: TWinControl;
    out InspectorType: TInspectorType): Boolean;
  begin
    for InspectorType in TInspectorType do
      if Inspector[InspectorType] = C then
        Exit(true);

    if C.Parent <> nil then
      Exit(InspectorTypeFromActiveControl(C.Parent, InspectorType));

    Result := false;
  end;

  { If a property of the SelectedComponent is now focused
    in one of our object inspectors, return property name. }
  function SelectedProperty(out PropertyInstance: TObject;
    out PropertyName, PropertyNameForLink: String): Boolean;
  var
    ParentForm: TCustomForm;
    InspectorType: TInspectorType;
    ActiveRow: TOIPropertyGridRow;
  begin
    ParentForm := GetParentForm(Self);
    if (ParentForm.ActiveControl <> nil) and
       InspectorTypeFromActiveControl(ParentForm.ActiveControl, InspectorType) and
       (Inspector[InspectorType].GetActiveRow <> nil) then
    begin
      ActiveRow := Inspector[InspectorType].GetActiveRow;
      PropertyInstance := ActiveRow.Editor.GetComponent(0);

      PropertyName := ActiveRow.Editor.GetPropInfo^.Name;

      { Why do we need PropertyNameForLink, sometimes different than PropertyName?

        Our TVectorXxxPersistent, TCastleColorPersistent property editors
        modify the GetName (returned by "ActiveRow.Name" here)
        to remove "Persistent" suffix.
        And in their case, we want to link to the version without "Persistent"
        suffix.

        But we need to use the version with "Persistent" for GetPropInfo
        as only "XxxPersistent" is published and actually available using RTTI,
        so we also return real PropertyName.

        For other properties (without "persistent" suffix)
        the PropertyNameForLink is equal to PropertyName.
        This way we avoid using weird names set by property editors, like "Angle W",
        for links. }
      if IsSuffix('persistent', PropertyName, true) then
        PropertyNameForLink := ActiveRow.Name
      else
        PropertyNameForLink := PropertyName;
      Result := true;
    end else
      Result := false;
  end;

  function GetFirstSelected: TComponent;
  var
    Selected: TComponentList;
    SelectedCount: Integer;
  begin
    Result := SelectedComponent;

    { In case multiple components are selected, try to return something non-nil:
      namely return the 1st component. This makes pressing F1 when a property is selected
      with multiple components sensible. They usually have equal class. }
    if Result = nil then
    begin
      GetSelected(Selected, SelectedCount);
      try
        if SelectedCount >= 1 then
          Result := Selected[0];
      finally FreeAndNil(Selected) end;
    end;
  end;

var
  C: TComponent;
  PropertyInstance: TObject;
  PropertyName, PropertyNameForLink: String;
begin
  C := GetFirstSelected;
  if C <> nil then
  begin
    { We do not use C for PropertyInstance, because in case of property
      in SubComponent, PropertyInstance needs to be <> nil.
      For example if you click F1 when being over "Blending" inside
      TCastleScene.RenderOptions. }
    if SelectedProperty(PropertyInstance, PropertyName, PropertyNameForLink) then
      Url := ApiReference(PropertyInstance, PropertyName, PropertyNameForLink)
    else
      Url := ApiReference(C, '', '');
  end;
end;

procedure TDesignFrame.UpdateCurrentViewport;
var
  NewCurrentViewport: TCastleViewport;
  HoverUi: TCastleUserInterface;
begin
  { try SelectedViewport }
  NewCurrentViewport := SelectedViewport;

  if NewCurrentViewport = nil then
  begin
    { try HoverUserInterface as TCastleViewport }
    HoverUi := FDesignerLayer.HoverUserInterface(
      CastleControl.Container.MousePosition, true);
    if HoverUi is TCastleViewport then // also checks HoverUi <> nil
      NewCurrentViewport := TCastleViewport(HoverUi)
    else
    { try HoverUserInterface as TCastleViewport child, like TCastleNavigation, TCastleTouchNavigation }
    if (HoverUi <> nil) and (HoverUi.Parent is TCastleViewport) then // also checks HoverUi.Parent <> nil
      NewCurrentViewport := TCastleViewport(HoverUi.Parent);
  end;

  if NewCurrentViewport <> nil then
    SetCurrentViewport(NewCurrentViewport);
  { otherwise keep using FCurrentViewport we had so far }
end;

procedure TDesignFrame.SetCurrentViewport(const Value: TCastleViewport);
begin
  if FCurrentViewport <> Value then
  begin
    FCurrentViewport := Value;
    FCurrentViewportObserver.Observed := Value;
    if Value <> nil then
      UpdateColliders;
    if Assigned(OnCurrentViewportChanged) then
      OnCurrentViewportChanged(Self);
  end;
end;

procedure TDesignFrame.CurrentViewportFreeNotification(
  const Sender: TFreeNotificationObserver);
begin
  FCurrentViewport := nil;
  if Assigned(OnCurrentViewportChanged) then
    OnCurrentViewportChanged(Self);
end;

const
  CameraTransitionTime = 0.25;

procedure TDesignFrame.ViewportViewAxis(const Dir, Up: TVector3);
var
  V: TCastleViewport;
  Box: TBox3D;
  CenterPoint, NewPos: TVector3;
  Distance: Single;
begin
  V := CurrentViewport;
  if V = nil then Exit;
  if V.Items = nil then Exit;

  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
  begin
    CenterPoint := TransformManipulate.SelectionWorkingCenter;
    Distance := Max(1.0, PointsDistance(V.InternalCamera.WorldTranslation, CenterPoint));
  end else
  begin
    Box := V.Items.BoundingBox;
    if not Box.IsEmpty then
    begin
      CenterPoint := Box.Center;
      Distance := Max(1.0, PointsDistance(V.InternalCamera.WorldTranslation, CenterPoint));
    end else
    begin
      CenterPoint := TVector3.Zero;
      Distance := 10.0;
    end;
  end;

  NewPos := CenterPoint - Dir * Distance;
  FixCamera2D(V, NewPos, Dir, Up);
  V.InternalCamera.AnimateTo(NewPos, Dir, Up, CameraTransitionTime);
end;

procedure TDesignFrame.FixCamera2D(const V: TCastleViewport; var Pos: TVector3; const Dir, Up: TVector3);
begin
  if (V.InternalCamera.ProjectionType = ptOrthographic) and
     TVector3.Equals(Dir, Vector3(0, 0, -1)) and
     TVector3.Equals(Up, Vector3(0, 1, 0)) then
  begin
    if V.Camera <> nil then
      Pos.Z := V.Camera.Translation.Z
    else
      Pos.Z := Default2DCameraZ;

    Pos.X := Pos.X - (0.5 - V.InternalCamera.Orthographic.Origin.X) * V.InternalCamera.Orthographic.EffectiveRect.Width;
    Pos.Y := Pos.Y - (0.5 - V.InternalCamera.Orthographic.Origin.Y) * V.InternalCamera.Orthographic.EffectiveRect.Height;
  end;
end;

procedure TDesignFrame.ViewportViewBox(const V: TCastleViewport; Box: TBox3D);
var
  APos, ADir, AUp: TVector3;
  IntersectionDistance: Single;
begin
  // in particular, condition below means we don't do anything if no TCastleTransform selected
  if not Box.IsEmpty then
  begin
    V.InternalCamera.GetWorldView(APos, ADir, AUp);

    { Convert Box to use maximum size in all 3 dimensions.
      This results in better camera view for boxes mostly flat in 1 dimension. }
    Box := Box3DAroundPoint(Box.Center, Box.Size.Max);
    if not Box.TryRayClosestIntersection(IntersectionDistance, Box.Center, -ADir) then
    begin
      { TryRayClosestIntersection may return false for box with size zero
        (though not observed in practice),
        only then ray from Box.Center may not hit one of box walls. }
      IntersectionDistance := 1;
      WritelnWarning('Ray from box center didn''t hit any of box walls');
    end;
    APos := Box.Center - ADir * IntersectionDistance * 2;

    { Older version of this routine was doing:

    CameraViewpointForWholeScene(Box, 2, 1, false, true,
      APos, ADir, AUp, AGravityUp);

    New version only modifies the camera position, preserving existing
    dir, up. This is more flexible for movement by key shortcuts,
    and consistent with
    - Blender home
    - Unity F
    - Godot O
    }

    FixCamera2D(V, APos, ADir, AUp);
    V.InternalCamera.AnimateTo(APos, ADir, AUp, CameraTransitionTime);
  end;
end;

procedure TDesignFrame.ViewportViewAll;
var
  V: TCastleViewport;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  if V.Items <> nil then
    ViewportViewBox(V, V.Items.BoundingBox);
end;

procedure TDesignFrame.ViewportViewSelected;

  { Determine selected TCastleTransform based on selected component, or @nil.
    This routine treats selecting a behavior just like selecting a transform,
    so that pressing F on behavior works. }
  function TransformFromSelected(const C: TComponent): TCastleTransform;
  begin
    if C is TCastleTransform then
      Result := TCastleTransform(C)
    else
    if C is TCastleBehavior then
      Result := TCastleBehavior(C).Parent
    else
      Result := nil;
  end;

var
  Selected: TComponentList;
  SelectedCount, I: Integer;
  SelectedBox: TBox3D;
  V: TCastleViewport;
  T: TCastleTransform;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  SelectedBox := TBox3D.Empty;

  GetSelected(Selected, SelectedCount);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := TransformFromSelected(Selected[I]);
      if (T <> nil) and
         (T.World = V.Items) then
        SelectedBox := SelectedBox + T.WorldBoundingBox;
    end;
  finally FreeAndNil(Selected) end;

  ViewportViewBox(V, SelectedBox);
end;

function TDesignFrame.ComponentCaption(const C: TComponent): String;

  function ClassCaption(const C: TClass): String;
  begin
    Result := C.ClassName;

    // hide some internal classes by instead displaying ancestor name
    // No point in doing this now
    // if C = Txxx then
    //   Result := ClassCaption(C.ClassParent);
  end;

begin
  Result := C.Name + ' (' + ClassCaption(C.ClassType) + ')';
end;

function TDesignFrame.TreeNodeCaption(const C: TComponent): String;
begin
  Result := C.Name;
end;

function TDesignFrame.UIScalingStatusToString(const Detailed: Boolean): String;
var
  CalculatedUIScale: Single;
  ScalePctStr, ModeDesc: String;
begin
  if (CastleControl = nil) or (CastleControl.Container = nil) then
    Exit('UI Scale: 100%');

  if CastleControl.Container.UnscaledWidth > 0 then
    CalculatedUIScale := CastleControl.Container.Width / CastleControl.Container.UnscaledWidth
  else
    CalculatedUIScale := 1.0;
  ScalePctStr := IntToStr(Round(CalculatedUIScale * 100)) + '%';

  case CastleControl.Container.UIScaling of
    usNone:
      ModeDesc := 'None';
    usEncloseReferenceSize:
      ModeDesc := Format('Enclose %.0fx%.0f', [
        CastleControl.Container.UIReferenceWidth,
        CastleControl.Container.UIReferenceHeight]);
    usEncloseReferenceSizeAutoOrientation:
      ModeDesc := Format('EncloseAuto %.0fx%.0f', [
        CastleControl.Container.UIReferenceWidth,
        CastleControl.Container.UIReferenceHeight]);
    usFitReferenceSize:
      ModeDesc := Format('Fit %.0fx%.0f', [
        CastleControl.Container.UIReferenceWidth,
        CastleControl.Container.UIReferenceHeight]);
    usExplicitScale:
      ModeDesc := Format('Explicit %.2fx', [
        CastleControl.Container.UIExplicitScale]);
    usDpiScale:
      ModeDesc := Format('DPI %.0f', [
        CastleControl.Container.Dpi]);
  end;

  if Detailed then
    Result := Format(
      'Container UI Scaling: %s (%s) — Actual %dx%d px, Unscaled Surface %.0fx%.0f',
      [ScalePctStr, ModeDesc,
       CastleControl.Container.Width, CastleControl.Container.Height,
       CastleControl.Container.UnscaledWidth, CastleControl.Container.UnscaledHeight])
  else
    Result := Format(
      'UI Scale: %s (%s | %dx%d -> %.0fx%.0f)',
      [ScalePctStr, ModeDesc,
       CastleControl.Container.Width, CastleControl.Container.Height,
       CastleControl.Container.UnscaledWidth, CastleControl.Container.UnscaledHeight]);
end;

procedure TDesignFrame.CastleControlGLContextOpen(Sender: TObject);

  procedure ReadSettings;
  var
    SettingsUrl: String;
  begin
    SettingsUrl := 'castle-data:/CastleSettings.xml';
    if UriFileExists(SettingsUrl) then
    try
      CastleControl.Container.LoadSettings(SettingsUrl);
    except
      on E: Exception do
      begin
        { Showing a message box (using ErrorBox, which calls LCL MessageDlg)
          from CastleControl.OnOpen (after OpenGL context is initialized)
          is not reliable.

          - WinAPI widgetset: works OK.
          - GTK widgetset: shows an empty message box (seems like the rendered text
            is invisible), and shows GTK error in the console
            (castle-editor:6999): Gtk-CRITICAL **: 21:23:50.518: IA__gtk_widget_realize: assertion 'GTK_WIDGET_ANCHORED (widget) || GTK_IS_INVISIBLE (widget)' failed

          To workaround this, we set PendingErrorBox field here,
          instead of showing ErrorBox immediately.
        }
        PendingErrorBox := SAppendPart(PendingErrorBox, NL,
          'An error occurred when reading the CastleSettings.xml file in your project:' +
          NL + NL + ExceptMessage(E));
        { and continue, this way you can still open a project with broken
          CastleSettings.xml }
      end;
    end;
  end;

begin
  ReadSettings;
end;

procedure TDesignFrame.CastleControlUpdate(const Sender: TCastleUserInterface;
  const SecondsPassed: Single; var HandleInput: Boolean);

  function ViewportDebugInfo(const V: TCastleViewport): String;

    function CameraDirectionStr: String;
    begin
      { This detection matches TProjectForm.ActionViewport*Execute methods in CGE editor. }
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(0, -1, 0)) then
        Result := 'Top '
      else
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(0, 1, 0)) then
        Result := 'Bottom '
      else
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(0, 0, -1)) then
        Result := 'Front '
      else
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(0, 0, 1)) then
        Result := 'Back '
      else
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(1, 0, 0)) then
        Result := 'Left '
      else
      if TVector3.Equals(V.InternalCamera.Direction, Vector3(-1, 0, 0)) then
        Result := 'Right '
      else
        Result := '';
    end;

    function ProjectionStr: String;
    begin
      Result := ProjectionTypeToStr(V.InternalCamera.ProjectionType);
    end;

    function DesignNavigationStr: String;
    const
      Names: array [TInternalDesignNavigationType] of String = ('Fly', 'Examine', '2D');
    begin
      if not V.InternalDesignManipulation then
      begin
        WritelnWarning('Viewport not in design mode, but selected (submit a bug): %s', [V.Name]);
        Exit;
      end;
      Result := Names[V.InternalDesignNavigationType];
      { // speed is now shown using a label displayed by TCastleWalkNavigationDesign
      if V.InternalDesignNavigationType = dnFly then
        Result := Result + Format(' (speed %f)', [
          (V.InternalDesignNavigation as TCastleWalkNavigation).MoveSpeed
        ]);
      }
    end;

  begin
    Result := V.Name + ': ' + CameraDirectionStr + ProjectionStr + ' ' + NL +
      DesignNavigationStr;
  end;

  (*
  Unused debug routine to dump current selection of ControlsTree,
  derived from various properties.

  procedure DebugControlsTreeSelection;
  var
    S: String;
    I: Integer;
  begin
    S := '';

    if ControlsTree.Selected <> nil then
      S := S + 'Selected non-nil: ' + ControlsTree.Selected.Text + LineEnding
    else
      S := S + 'Selected nil' + LineEnding;

    if ControlsTreeOneSelected <> nil then
      S := S + 'OneSelected non-nil: ' + ControlsTreeOneSelected.Text + LineEnding
    else
      S := S + 'OneSelected nil' + LineEnding;

    S := S + 'SelectionCount: ' + IntToStr(ControlsTree.SelectionCount) + LineEnding;

    for I := 0 to ControlsTree.SelectionCount - 1 do
      S := S + IntToStr(I) + ': ' + ControlsTree.Selections[I].Text + LineEnding;

    LabelTreeDEbug.Caption := S;
  end;
  *)

var
  SavedErrorBox: String;
  CamPos, CamDir, CamUp, TPos, TDir, TUp: TVector3;
begin
  { process PendingErrorBox }
  if PendingErrorBox <> '' then
  begin
    SavedErrorBox := PendingErrorBox;
    { Clear PendingErrorBox *before* doing ErrorBox, as on WinAPI,
      the CastleControlUpdate will keep occurring underneath the box,
      and we would spawn ~infinite number of ErrorBox.
      This can happen e.g. in case of invalid CastleSettings.xml file,
      that sets PendingErrorBox. }
    PendingErrorBox := '';
    ErrorBox(SavedErrorBox);
  end;

  if InternalCastleDesignInvalidate then
  begin
    UpdateDesign;
    //WritelnWarning('CGE needed to explicitly tell editor to refresh hierarchy');
    ModifiedOutsideObjectInspector('', ucLow);
  end;

  { Hide some tabs if they don't contain anything. }
  TabLayout.TabVisible :=
    (Inspector[itLayout].RowCount <> 0) or
    PanelLayoutTransform.Visible or
    ((PanelLayoutUI <> nil) and PanelLayoutUI.Visible) or
    PanelAnchors.Visible;
  TabEvents.TabVisible :=
    (Inspector[itEvents].RowCount <> 0);

  UpdateCurrentViewport;

  if FPilotTransform <> nil then
  begin
    if (FCurrentViewport = nil) or (FCurrentViewport.InternalCamera = nil) or
       (FPilotTransform.World <> FCurrentViewport.Items) then
      StopPilotTransform
    else
    begin
      FCurrentViewport.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
      FPilotTransform.GetWorldView(TPos, TDir, TUp);
      if (not TVector3.Equals(CamPos, TPos)) or
         (not TVector3.Equals(CamDir, TDir)) or
         (not TVector3.Equals(CamUp, TUp)) then
      begin
        FPilotTransform.SetWorldView(CamPos, CamDir, CamUp);
        FPilotModified := true;
      end;
    end;
  end;

  LabelViewport.Visible := FCurrentViewport <> nil;
  if FCurrentViewport <> nil then
    LabelViewport.Caption := ViewportDebugInfo(FCurrentViewport);

  UpdateUIScalingButton;

  FDesignerLayer.LayerPhysicsSimulation.Exists := CastleApplicationMode in [appSimulation, appSimulationPaused];
  FDesignerLayer.LabelPhysicsSimulationRunning.Exists := CastleApplicationMode = appSimulation;
  FDesignerLayer.LabelPhysicsSimulationPaused.Exists := CastleApplicationMode = appSimulationPaused;
end;

procedure TDesignFrame.CastleControlDragOver(Sender, Source: TObject; X,
  Y: Integer; State: TDragState; var Accept: Boolean);
var
  SourceShellList: TCastleShellListView;
  UI: TCastleUserInterface;
  ParentComponent: TComponent;
  DragCompClass: TComponentClass;
  DragFileName: String;
begin
  Accept := false;
  if State = dsDragLeave then
  begin
    if FDragOverActive then
    begin
      FDragOverActive := false;
      FDragOverTargetUI := nil;
      FDragOverCaption := '';
      CastleControl.Invalidate;
    end;
    Exit;
  end;

  if Source is TCastleShellListView then
  begin
    SourceShellList := TCastleShellListView(Source);
    FDragOverPosition := Vector2(X, CastleControl.Height - Y);
    if DesignRoot is TCastleTransform then
    begin
      ParentComponent := DesignRoot;
      UI := FDesignViewportForTransforms;
    end else
    begin
      UI := FDesignerLayer.HoverUserInterface(FDragOverPosition);
      if (UI is TCastleViewport) and not (ssShift in GetKeyShiftState) then
        ParentComponent := TCastleViewport(UI).Items
      else
        ParentComponent := UI;
    end;
    if ParentComponent = nil then // may happen because UI was nil
    begin
      if FDragOverActive then
      begin
        FDragOverActive := false;
        FDragOverTargetUI := nil;
        FDragOverCaption := '';
        CastleControl.Invalidate;
      end;
      Exit;
    end;

    DragCompClass := ShellListComponentClass(SourceShellList, ParentComponent);
    Accept := DragCompClass <> nil;
    if Accept then
    begin
      FDragOverActive := true;
      FDragOverTargetUI := UI;
      if SourceShellList.Selected <> nil then
        DragFileName := ExtractFileName(SourceShellList.GetPathFromItem(SourceShellList.Selected))
      else
        DragFileName := '';
      FDragOverCaption := Format('+ %s ("%s") -> %s', [
        DragCompClass.ClassName, DragFileName, ParentComponent.Name]);
      CastleControl.Invalidate;
    end else
    if FDragOverActive then
    begin
      FDragOverActive := false;
      FDragOverTargetUI := nil;
      FDragOverCaption := '';
      CastleControl.Invalidate;
    end;
  end;
end;

procedure TDesignFrame.CastleControlDragDrop(Sender, Source: TObject; X, Y: Integer);

  { Calculate 3D position of a TCastleTransform created by drag-and-drop on a vieport. }
  function DropPosition(const Viewport: TCastleViewport; out DropPos: TVector3): Boolean;
  var
    RayOrigin, RayDirection: TVector3;
    RayHit: TRayCollision;
    Distance: Single;
    OldPickable: Boolean;
    PlaneZ: Single;
    Cam: TCastleCamera;
  begin
    Result := true;

    Cam := Viewport.InternalCamera;
    if Cam = nil then
    begin
      WritelnWarning('Cannot drop on the viewport %s, as it has no camera (not even a design-time camera)', [
        Viewport.Name
      ]);
      Exit(false);
    end;

    { Make gizmos not pickable when looking for new scene position,
      because ray can hit on gizmo. }
    OldPickable := TransformManipulate.Pickable;
    try
      TransformManipulate.Pickable := false;
      Viewport.PositionToRay(Vector2(X, CastleControl.Height - Y), true, RayOrigin, RayDirection);
      RayHit := Viewport.Items.WorldRay(RayOrigin, RayDirection);
    finally
      TransformManipulate.Pickable := OldPickable;
    end;

    if (RayHit = nil) and (Cam.ProjectionType = ptOrthographic) then
    begin
      { In the past, we used to calculate this as
        "(Cam.EffectiveProjectionNear + Cam.EffectiveProjectionFar) / 2".

        But now that we auto-calculate projection, the above "smart" calculation is
        - unnecessary (projection will adjust to new item)
        - often results in weird values (as projection near/far are often "around zero"
          but usually their average is not exactly zero, as users expect zero).
      }
      PlaneZ := 0;
      if not TrySimplePlaneRayIntersection(DropPos, 2, PlaneZ, RayOrigin, RayDirection) then
        Exit(false); // camera direction parallel to 3D plane with Z = constant
    end else
    begin
      if RayHit <> nil then
      begin
        Distance := RayHit.Distance;
        FreeAndNil(RayHit);
      end else
      begin
        { If we don't hit any other scene set Distance to default value. }
        Distance := 10;
      end;
      DropPos := RayOrigin + (RayDirection * Distance);

      { In case of 2D game move scene a little closser to camera }
      if Cam.ProjectionType = ptOrthographic then
        DropPos := DropPos - Cam.Direction;
    end;
  end;

var
  SourceShellList: TCastleShellListView;
  ParentComponent, NewComponent: TComponent;
  NewComponentClass: TComponentClass;
  UI: TCastleUserInterface;
  Viewport: TCastleViewport;
  DropPosition2D, LocalDropPos2D: TVector2;
  DropPos: TVector3;
  Transform: TCastleTransform;
  Snap2D: Single;
begin
  if FDragOverActive then
  begin
    FDragOverActive := false;
    FDragOverTargetUI := nil;
    FDragOverCaption := '';
    CastleControl.Invalidate;
  end;

  if Source is TCastleShellListView then
  begin
    SourceShellList := TCastleShellListView(Source);
    DropPosition2D := Vector2(X, CastleControl.Height - Y);

    { calculate ParentComponent and UI }
    if DesignRoot is TCastleTransform then
    begin
      { When we edit .castle-transform design, then the parent to drop must be DesignRoot.
        Not the Viewport, not even Viewport.Items -- only things inside DesignRoot
        are the hierarchy edited by user. }
      ParentComponent := DesignRoot;
      Assert(FDesignViewportForTransforms <> nil);
      UI := FDesignViewportForTransforms;
    end else
    begin
      UI := FDesignerLayer.HoverUserInterface(DropPosition2D);
      if (UI is TCastleViewport) and not (ssShift in GetKeyShiftState) then
        ParentComponent := TCastleViewport(UI).Items
      else
        ParentComponent := UI;
    end;

    if ParentComponent = nil then // may happen because UI was nil
      Exit;

    NewComponentClass := ShellListComponentClass(SourceShellList, ParentComponent);
    if NewComponentClass = nil then
      Exit;

    if NewComponentClass.InheritsFrom(TCastleTransform) then
    begin
      if not (UI is TCastleViewport) then
      begin
        WritelnWarning('Cannot drag-and-drop %s on UI %s', [
          NewComponentClass.ClassName,
          UI.ClassName
        ]);
        Exit;
      end;
      Viewport := TCastleViewport(UI);

      if not DropPosition(Viewport, DropPos) then
      begin
        WritelnWarning('Cannot drag-and-drop %s on viewport, cannot determine drop position', [
          NewComponentClass.ClassName
        ]);
        Exit;
      end;

      { We can assume that ShellListAddComponent creates non-nil,
        and TCastleTransform, because ShellListComponentClass
        returned non-nil TCastleTransform descendant. }
      Transform := ShellListAddComponent(SourceShellList, ParentComponent) as TCastleTransform;
      if (TransformManipulate <> nil) and (TransformManipulate.TranslateSnap > 0) then
      begin
        DropPos.X := Round(DropPos.X / TransformManipulate.TranslateSnap) * TransformManipulate.TranslateSnap;
        DropPos.Z := Round(DropPos.Z / TransformManipulate.TranslateSnap) * TransformManipulate.TranslateSnap;
      end;
      Transform.Translation := DropPos;
      WritelnLog('Dropped transform %s:%s into viewport %s at translation %s', [
        Transform.Name,
        Transform.ClassName,
        Viewport.Name,
        DropPos.ToString
      ]);
    end else
    if NewComponentClass.InheritsFrom(TCastleUserInterface) then
    begin
      NewComponent := ShellListAddComponent(SourceShellList, ParentComponent);
      if (NewComponent is TCastleUserInterface) and
         (ParentComponent is TCastleUserInterface) then
      begin
        LocalDropPos2D := TCastleUserInterface(ParentComponent).ContainerToLocalPosition(DropPosition2D, true);
        Snap2D := SpinEditSnap.Value;
        if (Snap2D <> 0) and not (ssShift in GetKeyShiftState) then
        begin
          LocalDropPos2D.X := Round(LocalDropPos2D.X / Snap2D) * Snap2D;
          LocalDropPos2D.Y := Round(LocalDropPos2D.Y / Snap2D) * Snap2D;
        end;
        TCastleUserInterface(NewComponent).Translation := LocalDropPos2D;
      end;
    end else
    begin
      WritelnWarning('Cannot drag-and-drop %s on UI %s', [
        NewComponentClass.ClassName,
        UI.ClassName
      ]);
    end;
  end;
end;

const
  LoadUiDesign_FileFilters = 'CGE User Interace Design (*.castle-user-interface)|*.castle-user-interface';
  LoadTransformDesign_FileFilters = 'CGE Transform Design (*.castle-transform)|*.castle-transform';

function TDesignFrame.ShellListComponentClass(const SourceShellList: TCastleShellListView;
  const ParentComponent: TComponent): TComponentClass;
var
  SelectedFileName: String;
  SelectedUrl: String;
  PreferTransform: Boolean;
begin
  Result := nil;
  PreferTransform := ParentComponent is TCastleTransform;

  { SourceShellList.Selected may be nil, testcase:
    - open any project (empty from template is OK)
    - create new design using menu item
      (looks like this step is necessary into tricking LCL that we're
      in the middle of drag-and-drop on GTK?)
    - double-click on some design file in data/ by double-clicking
    - mouse over the design -> without this check, would have access violation
      due to TDesignFrame.CastleControlDragOver being called with
      ShellList.Selected = nil. }

  if SourceShellList.Selected <> nil then
  begin
    SelectedFileName := SourceShellList.GetPathFromItem(SourceShellList.Selected);
    SelectedUrl := MaybeUseDataProtocol(FilenameToUriSafe(SelectedFileName));

    if LoadImage_FileFilters.Matches(SelectedUrl) then
    begin
      if PreferTransform then
        Result := TCastleImageTransform
      else
        Result := TCastleImageControl;
    end else
    // check LoadTiledMap_FileFilters before LoadScene_FileFilters, since *.tmx matches both
    if TFileFilterList.Matches(LoadTiledMap_FileFilters, SelectedUrl) then
      Result := TCastleTiledMap
    else
    if TFileFilterList.Matches(LoadScene_FileFilters, SelectedUrl) then
      Result := TCastleScene
    else
    if TFileFilterList.Matches(LoadSound_FileFilters, SelectedUrl) then
      Result := TCastleTransform // ShellListAddComponent creates TCastleTransform with TCastleSoundSource behavior
    else
    if TFileFilterList.Matches(LoadUiDesign_FileFilters, SelectedUrl) then
      Result := TCastleDesign
    else
    if TFileFilterList.Matches(LoadTransformDesign_FileFilters, SelectedUrl) then
      Result := TCastleTransformDesign;
  end;
end;

function TDesignFrame.ShellListTargetParent(const SourceShellList: TCastleShellListView;
  const HoveredNode: TTreeNode): TComponent;
begin
  Result := nil;
  if HoveredNode <> nil then
    Result := SelectedFromNode(HoveredNode, true);
  if Result = nil then
    Result := SelectedComponent;
  if Result = nil then
    Result := DesignRoot;

  { When hovering or selecting a TCastleViewport (without Shift held down),
    or when the asset can only be added as a TCastleTransform (e.g. .gltf/.x3d/.castle-transform),
    target Viewport.Items so 3D scenes/transforms can be dropped directly onto Viewport in Hierarchy. }
  if (Result is TCastleViewport) and (TCastleViewport(Result).Items <> nil) then
  begin
    if (not (ssShift in GetKeyShiftState)) or
       (ShellListComponentClass(SourceShellList, Result) = nil) then
    begin
      if ShellListComponentClass(SourceShellList, TCastleViewport(Result).Items) <> nil then
        Result := TCastleViewport(Result).Items;
    end;
  end else
  if (Result <> nil) and
     (ShellListComponentClass(SourceShellList, Result) = nil) and
     (CurrentViewport <> nil) and
     (CurrentViewport.Items <> nil) and
     (HoveredNode = nil) and
     (ShellListComponentClass(SourceShellList, CurrentViewport.Items) <> nil) then
  begin
    Result := CurrentViewport.Items;
  end;
end;

function TDesignFrame.ShellListAddComponent(const SourceShellList: TCastleShellListView;
  const ParentComponent: TComponent): TComponent;
var
  SelectedFileName, SelectedUrl: String;
begin
  Result := nil;
  if SourceShellList.Selected <> nil then
  begin
    SelectedFileName := SourceShellList.GetPathFromItem(SourceShellList.Selected);
    SelectedUrl := MaybeUseDataProtocol(FilenameToUriSafe(SelectedFileName));
    Result := AddComponentFromUrl(SelectedUrl, ParentComponent);
  end;
end;

procedure TDesignFrame.SetMaximizePreview(const AValue: Boolean);
begin
  if FMaximizePreview <> AValue then
  begin
    FMaximizePreview := AValue;
    SetEnabledVisible(PanelRight, not AValue);
    SetEnabledVisible(PanelLeft, not AValue);
  end;
end;

procedure TDesignFrame.SetShowNonVisualComponents(const AValue: Boolean);
begin
  if FShowNonVisualComponents <> AValue then
  begin
    FShowNonVisualComponents := AValue;
    if FDesignRoot <> nil then
      UpdateDesign;
  end;
end;

function TDesignFrame.AddComponentFromUrl(const AddUrl: String;
  const ParentComponent: TComponent): TComponent;
var
  BaseNameFromUrl: String;

  function AddImageTransform(const Url: String): TCastleImageTransform;
  begin
    Result := AddComponent(ParentComponent, TCastleImageTransform, nil,
      'Image' + BaseNameFromUrl) as TCastleImageTransform;
    Result.Url := Url;
  end;

  function AddImageControl(const Url: String): TCastleImageControl;
  begin
    Result := AddComponent(ParentComponent, TCastleImageControl, nil,
      'Image' + BaseNameFromUrl) as TCastleImageControl;
    Result.Url := Url;
  end;

  function AddScene(const Url: String): TCastleScene;
  begin
    Result := AddComponent(ParentComponent, TCastleScene, nil,
      'Scene' + BaseNameFromUrl) as TCastleScene;
    Result.Url := Url;
  end;

  function AddTiledMap(const Url: String): TCastleTiledMap;
  begin
    Result := AddComponent(ParentComponent, TCastleTiledMap, nil,
      'TiledMap' + BaseNameFromUrl) as TCastleTiledMap;
    Result.Url := Url;
  end;

  function AddSound(const Url: String): TCastleTransform;
  var
    SoundSource: TCastleSoundSource;
    Sound: TCastleSound;
  begin
    Result := AddComponent(ParentComponent, TCastleTransform, nil,
      'Transform' + BaseNameFromUrl) as TCastleTransform;
    SoundSource := AddComponent(Result, TCastleSoundSource, nil,
      'SoundSource' + BaseNameFromUrl) as TCastleSoundSource;
    Sound := AddComponent(SoundSource, TCastleSound, nil,
      'Sound' + BaseNameFromUrl) as TCastleSound;
    Sound.Url := Url;
    SoundSource.Sound := Sound;
  end;

  function AddUiDesign(const Url: String): TCastleDesign;
  begin
    Result := AddComponent(ParentComponent, TCastleDesign, nil,
      'Design' + BaseNameFromUrl) as TCastleDesign;
    Result.Url := Url;
  end;

  function AddTransformDesign(const Url: String): TCastleTransformDesign;
  begin
    Result := AddComponent(ParentComponent, TCastleTransformDesign, nil,
      'Design' + BaseNameFromUrl) as TCastleTransformDesign;
    Result.Url := Url;
  end;

var
  PreferTransform: Boolean;
begin
  Result := nil;
  PreferTransform := ParentComponent is TCastleTransform;
  BaseNameFromUrl := GetBaseNameFromUrl(AddUrl);
  if LoadImage_FileFilters.Matches(AddUrl) then
  begin
    if PreferTransform then
      Result := AddImageTransform(AddUrl)
    else
      Result := AddImageControl(AddUrl);
  end else
  if TFileFilterList.Matches(LoadTiledMap_FileFilters, AddUrl) then
    Result := AddTiledMap(AddUrl)
  else
  if TFileFilterList.Matches(LoadScene_FileFilters, AddUrl) then
    Result := AddScene(AddUrl)
  else
  if TFileFilterList.Matches(LoadSound_FileFilters, AddUrl) then
    Result := AddSound(AddUrl)
  else
  if TFileFilterList.Matches(LoadUiDesign_FileFilters, AddUrl) then
    Result := AddUiDesign(AddUrl)
  else
  if TFileFilterList.Matches(LoadTransformDesign_FileFilters, AddUrl) then
    Result := AddTransformDesign(AddUrl);

  { Warn if URL file, which can happen if you drag-and-drop from
    e.g. project top-level instead of "data".
    This is likely a mistake, and want to communicate to user why. }
  if (Result <> nil) and
     (UriProtocol(AddUrl) = 'file') then
    WarningBox(Format('Added component has URL pointing to a local filename: "%s".' + NL +
      NL +
      'This will likely not work when you open the project on another computer.' + NL +
      NL +
      'We advise to instead place all data files in "data" subdirectory and reference them using "castle-data:/" URLs.', [
      AddUrl
      ]
    ));
end;

function TDesignFrame.ImportedTargetParent(const AddUrl: String): TComponent;

  function FindFirstViewportInUI(const UI: TCastleUserInterface): TCastleViewport;
  var
    I: Integer;
  begin
    if UI is TCastleViewport then
      Exit(TCastleViewport(UI));
    for I := 0 to UI.ControlsCount - 1 do
    begin
      Result := FindFirstViewportInUI(UI.Controls[I]);
      if Result <> nil then
        Exit;
    end;
    Result := nil;
  end;

var
  NeedsTransformParent: Boolean;
  FoundViewport: TCastleViewport;
begin
  Result := SelectedComponent;
  NeedsTransformParent :=
    (TFileFilterList.Matches(LoadScene_FileFilters, AddUrl) and
     (not LoadImage_FileFilters.Matches(AddUrl))) or
    TFileFilterList.Matches(LoadTransformDesign_FileFilters, AddUrl);

  if (Result is TCastleViewport) and NeedsTransformParent then
    Result := TCastleViewport(Result).Items;

  { If AddUrl makes sense only with parent being TCastleTransform,
    try to use CurrentViewport.Items, FDesignRoot (if TCastleTransform),
    or the first TCastleViewport in FDesignRoot as parent. }
  if (not (Result is TCastleTransform)) and NeedsTransformParent then
  begin
    if (CurrentViewport <> nil) and (CurrentViewport.Items <> nil) then
      Result := CurrentViewport.Items
    else
    if FDesignRoot is TCastleTransform then
      Result := FDesignRoot
    else
    if FDesignRoot is TCastleUserInterface then
    begin
      FoundViewport := FindFirstViewportInUI(TCastleUserInterface(FDesignRoot));
      if (FoundViewport <> nil) and (FoundViewport.Items <> nil) then
        Result := FoundViewport.Items;
    end;
  end else
  if (Result = nil) and (not NeedsTransformParent) and (FDesignRoot <> nil) then
    Result := FDesignRoot;
end;

function TDesignFrame.CanAddImported(const AddUrl: String): Boolean;
var
  TargetParent: TComponent;
begin
  TargetParent := ImportedTargetParent(AddUrl);
  if TargetParent = nil then
    Exit(false);
  if (TFileFilterList.Matches(LoadScene_FileFilters, AddUrl) and
      (not LoadImage_FileFilters.Matches(AddUrl))) or
     TFileFilterList.Matches(LoadTransformDesign_FileFilters, AddUrl) then
    Result := TargetParent is TCastleTransform
  else
  if TFileFilterList.Matches(LoadUiDesign_FileFilters, AddUrl) then
    Result := TargetParent is TCastleUserInterface
  else
    Result := (TargetParent is TCastleTransform) or (TargetParent is TCastleUserInterface);
end;

function TDesignFrame.AddImported(const AddUrl: String): TComponent;
var
  ParentComponent: TComponent;
begin
  ParentComponent := ImportedTargetParent(AddUrl);

  if ParentComponent = nil then
    raise Exception.CreateFmt('Cannot add imported component "%s".' + NL + NL + 'First select a valid parent in the design, usually a TCastleViewport or TCastleTransform.', [
      UriDisplay(AddUrl)
    ]);

  Result := AddComponentFromUrl(AddUrl, ParentComponent);
end;

procedure TDesignFrame.SetShowColliders(const AValue: Boolean);
begin
  if FShowColliders <> AValue then
  begin
    FShowColliders := AValue;
    if ButtonShowColliders <> nil then
      ButtonShowColliders.Down := FShowColliders;
    UpdateColliders;
  end;
end;

procedure TDesignFrame.MenuItemChangeClassClick(Sender: TObject);
var
  NewDesignOwner, NewDesignRoot, Sel: TComponent;
  LoadInfo: TInternalComponentLoadInfo;
  R: TRegisteredComponent;
  SavedSelection: TSavedSelection;
begin
  Sel := SelectedComponent;
  Assert(Sel <> nil); // menu item should be disabled otherwise

  R := TRegisteredComponent(Pointer((Sender as TComponent).Tag));

  if Sel.ClassType = R.ComponentClass then
  begin
    ErrorBox(Format('Component "%s" already has class "%s", no change is necessary.', [
        Sel.Name,
        Sel.ClassName
      ]));
    Exit;
  end;

  if YesNoBox('Change Component Class',
       Format('Changing component class is a potentially dangerous operation. All the properties you set in the current class that don''t exist in new class will be simply discarded.' + NL +
         NL +
         'Are you sure you want to change class of component "%s" from "%s" to "%s"?', [
         Sel.Name,
         Sel.ClassName,
         R.ComponentClass.ClassName
       ])) then
  begin
    SavedSelection := GetSavedSelection;

    LoadInfo := TInternalComponentLoadInfo.Create;
    try
      LoadInfo.ChangeClassName := Sel.Name;
      LoadInfo.ChangeClassClass := R.ComponentClass;

      { To change class, we reload whole design, this way
        all references to Sel.Name will remain correct. }

      NewDesignOwner := TComponent.Create(Self);
      NewDesignRoot := InternalStringToComponent(ComponentToString(DesignRoot), NewDesignOwner, LoadInfo);
      OpenDesign(NewDesignRoot, NewDesignOwner, FDesignUrl);
    finally FreeAndNil(LoadInfo) end;

    RestoreSavedSelection(SavedSelection);

    { We use ucHigh, otherwise when changing light source type
      we'd have older comment "Change OlderComponentName".
      Note: We still need this ModifiedOutsideObjectInspector call,
      otherwise change "Change OlderComponentName" doesn't happen and there's
      no undo / no modified flag after this operation. }
    ModifiedOutsideObjectInspector('Change Class To ' + R.ComponentClass.ClassName, ucHigh);
  end;
end;

procedure TDesignFrame.InspectorFilter(const Sender: TObject;
  const AEditor: TPropertyEditor; var AShow: Boolean;
  const FilterBySection: Boolean; const Section: TPropertySection);
var
  PropertyName, PropQuery: String;
  Instance: TPersistent;
  HasPropFilter: Boolean;
begin
  AShow := false;

  if AEditor.GetPropInfo = nil then
    Exit;

  PropertyName := AEditor.GetPropInfo^.Name;
  if EditPropertyFilter <> nil then
    PropQuery := LowerCase(Trim(EditPropertyFilter.Text))
  else
    PropQuery := '';
  HasPropFilter := PropQuery <> '';

  if HasPropFilter and (Pos(PropQuery, LowerCase(PropertyName)) = 0) then
    Exit;

  if (AEditor.GetInstProp <> nil) and
     (AEditor.GetInstProp^.Instance <> nil) then
  begin
    Instance := AEditor.GetInstProp^.Instance;
    if Instance is TComponent then
    begin
      { Early exit: never show Name on components not owned by DesignOwner.
        Such components are subcomponents of something,
        like Camera.Perspective, and their Name is
        - shown weird (with dot, like 'Camera1.Perspective')
        - not useful to edit (we don't really want to allow editing it,
          you cannot search for such component later with DesignedComponent
          anyway, and the name must be unique within the owner -- better
          to leave it unedited) }
      if (PropertyName = 'Name') and
         (not RenamePossible(TComponent(Instance))) then
        Exit;

      { Hide editing transformation of TCastleAbstractRootTransform,
        as it makes very unintuitive behavior because desing-time camera is also
        a child of it, so e.g. moving Viewport.Items seems to do nothing
        (TODO: but it breaks how mouse look works -- it should not;
        but still we'd hide these properties anyway, even once we fix mouse look
        in this case). }
      if (Instance is TCastleAbstractRootTransform) and
         ( (PropertyName = 'CenterPersistent') or
           (PropertyName = 'ScaleOrientationPersistent') or
           (PropertyName = 'RotationPersistent') or
           (PropertyName = 'ScalePersistent') or
           (PropertyName = 'TranslationPersistent') or
           (PropertyName = 'DirectionPersistent') or
           (PropertyName = 'UpPersistent')
         ) then
        Exit;

      if FilterBySection and (not HasPropFilter) and (Instance is TCastleComponent) then
      begin
        AShow := Section in TCastleComponent(Instance).PropertySections(PropertyName);
      end else
      begin
        AShow := true;
      end;
    end else
    begin
      { Show=true when Instance is some non-TComponent class used for subcomponents,
        like TBorder, TCastleImagePersistent... }
      AShow := true;
    end;
  end;
end;

procedure TDesignFrame.EditPropertyFilterChange(Sender: TObject);
var
  InspectorType: TInspectorType;
begin
  for InspectorType in TInspectorType do
    if Inspector[InspectorType] <> nil then
      Inspector[InspectorType].BuildPropertyList;
end;

procedure TDesignFrame.GizmoTransformModifyBegin(Sender: TObject);
var
  I, InsertIdx: Integer;
  T, ParentComp, StationaryClone: TCastleTransform;
  CompStr: String;
  SelectedList: TComponentList;
  SelectedCount: Integer;
begin
  FAltDragDuplicated := false;
  if (CastleControl = nil) or (CastleControl.Container = nil) then Exit;
  if not (mkAlt in CastleControl.Container.Pressed.Modifiers) then Exit;
  if CastleApplicationMode <> appDesign then Exit;
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0) or
     (DesignOwner = nil) then Exit;

  GetSelected(SelectedList, SelectedCount, false);
  try
    for I := 0 to TransformManipulate.SelectedCount - 1 do
    begin
      T := TransformManipulate.Selected[I];
      if (T = nil) or (not Deletable(T)) or (T.Parent = nil) then
        Continue;
      if (SelectedList <> nil) and IsComponentDescendantOfSelection(T, SelectedList) then
        Continue;

      ParentComp := T.Parent;
      CompStr := ComponentToString(T);
      StationaryClone := StringToComponent(CompStr, DesignOwner) as TCastleTransform;
      InsertIdx := ParentComp.List.IndexOf(T);
      if InsertIdx >= 0 then
        ParentComp.Insert(InsertIdx, StationaryClone)
      else
        ParentComp.Add(StationaryClone);
      FAltDragDuplicated := true;
    end;
    if FAltDragDuplicated then
      UndoSystem.ScheduleRecordUndoOnRelease := true;
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.GizmoTransformModified(Sender: TObject);
begin
  { Same comment as in Apply Drag:
    UndoOnRelease = true here means that we don't record the actual undo
    but defer it to GizmoTransformModifyEnd event }
  ModifiedOutsideObjectInspector('', ucLow, true); // UndoComment doesn't matter here
end;

procedure TDesignFrame.GizmoTransformModifyEnd(Sender: TObject);

  { Short summary of current selection passed to @link(SetSelected).
    Useful to show user in UI. }
  function SelectionCaption(const M: TCastleTransformManipulate): String;
  begin
    case M.SelectedCount of
      0: Result := 'nothing';
      1: Result := M.Selected[0].Name;
      else Result := Format('%d objects', [M.SelectedCount])
    end;
  end;

begin
  if FAltDragDuplicated then
  begin
    FAltDragDuplicated := false;
    UpdateDesign;
    UndoSystem.ScheduleRecordUndoOnRelease := false;
    RecordUndo('Alt-Drag Duplicate ' +
      SelectionCaption(Sender as TCastleTransformManipulate), ucHigh);
  end else
  if UndoSystem.ScheduleRecordUndoOnRelease then
    RecordUndo('Transform ' +
      SelectionCaption(Sender as TCastleTransformManipulate) +
      ' with Gizmo', ucHigh);
end;

procedure TDesignFrame.InspectorBasicFilter(Sender: TObject;
  AEditor: TPropertyEditor; var aShow: Boolean);
begin
  InspectorFilter(Sender, AEditor, AShow, true, psBasic);
end;

procedure TDesignFrame.InspectorLayoutFilter(Sender: TObject;
  AEditor: TPropertyEditor; var aShow: Boolean);
begin
  InspectorFilter(Sender, AEditor, AShow, true, psLayout);
end;

procedure TDesignFrame.InspectorAllFilter(Sender: TObject;
  AEditor: TPropertyEditor; var aShow: Boolean);
begin
  InspectorFilter(Sender, AEditor, AShow, false, {Section doesn't matter here}psBasic);
end;

function TDesignFrame.UndoMessageModified(const Sel: TPersistent;
  const ModifiedProperty, ModifiedValue: String; const SelectedCount: Integer): String;
const
  { Unreadable chars are defined like in SReplaceChars.
    Note they include newlines, we don't want to include newlines in undo description,
    as it would make menu item look weird (actually multiline on GTK2). }
  UnreadableChars = [Low(AnsiChar) .. Pred(' '), #128 .. High(AnsiChar)];
var
  ToValue: String;
begin
  if (Length(ModifiedValue) < 24) and (CharsPos(UnreadableChars, ModifiedValue) = 0) then
    ToValue := ' to ' + ModifiedValue
  else
    ToValue := '';

  { Right now, when SelectedCount = 1 then we know that Sel <> nil
    (but it is better to not depend on it).
    But it may not be TComponent, in case when changing property like X
    of TCastleVector3Persistent. }
  if (SelectedCount = 1) and
     (Sel is TComponent) then
    Result := 'Change ' + TComponent(Sel).Name + '.' + ModifiedProperty + ToValue
  else
  if SelectedCount > 1 then
    Result := 'Change ' + ModifiedProperty + ToValue + ' in multiple components'
  else
    Result := 'Change ' + ModifiedProperty + ToValue;
end;

procedure TDesignFrame.UpdateSelectedControlModified;
var
  Sel: TComponent;
  SelUI: TCastleUserInterface;
  SelNode: TTreeNode;
  NewCaption, NewNodeText: String;
begin
  // This checks we have selected *exactly one* component.
  Sel := SelectedComponent;

  if Sel <> nil then
  begin
    { Update LabelControlSelected only when the caption actually changed,
      avoiding unnecessary LCL auto-size/layout invalidations during viewport dragging. }
    NewCaption := 'Selected:' + NL + ComponentCaption(Sel);
    if LabelControlSelected.Caption <> NewCaption then
      LabelControlSelected.Caption := NewCaption;

    if Sel is TCastleUserInterface then
    begin
      SelUI := Sel as TCastleUserInterface;
      UpdateAnchors(SelUI, true);
    end;

    { Note that we use TreeNodeMap to find SelNode,
      not just assume that SelNode := ControlsTree.Selected.
      That is because in case of special tree items "Behaviors" or "Non-Visual Components",
      the ControlsTree.Selected could be different.
      Only assign SelNode.Text when it changed (e.g. TComponent.Name changed),
      avoiding redundant TTreeView repaints on every size/transform change. }
    if TreeNodeMap.TryGetValue(Sel, SelNode) then
    begin
      NewNodeText := TreeNodeCaption(Sel);
      if SelNode.Text <> NewNodeText then
        SelNode.Text := NewNodeText;
    end;
  end;

  UpdateSelectedInfo;
end;

procedure TDesignFrame.PropertyGridModified(Sender: TObject);

  procedure DoRecordUndo;
  var
    Selected: TComponentList;
    Sel: TComponent;
    SelectedCount: Integer;
  begin
    GetSelected(Selected, SelectedCount);
    try
      if SelectedCount = 0 then
      begin
        // Something has changed, but we don't know what exactly. Let's rebuild everything to be safe.
        UpdateDesign;
        RecordUndo('', ucLow); // We're recording a generic Undo message
      end else
      begin
        if SelectedCount = 1 then
          Sel := Selected[0]
        else
          Sel := nil;

        if Sender is TOICustomPropertyGrid then
        begin
          RecordUndo(
            UndoMessageModified(Sel, TOICustomPropertyGrid(Sender).GetActiveRow.Name,
            TOICustomPropertyGrid(Sender).CurrentEditValue, SelectedCount),
            ucHigh);
        end else
        if Sel <> nil then // so SelectedCount = 1
          RecordUndo('Change ' + Sel.Name, ucLow)
        else
        begin
          // we handled SelectedCount = 0 or 1 above
          Assert(SelectedCount > 1);
          RecordUndo('Change multiple components', ucLow)
        end;
      end;
    finally FreeAndNil(Selected) end;
  end;

begin
  UpdateSelectedControlModified;

  { When UndoSystem.ScheduleRecordUndoOnRelease we ignore changes,
    otherwise we would record an undo for every OnMotion of dragging. }
  if not UndoSystem.ScheduleRecordUndoOnRelease then
    DoRecordUndo;

  MarkModified;
end;

procedure TDesignFrame.PropertyEditorModified(Sender: TObject);

  { Call Invalidate on all Object Inspectors.
    This way editing a single property (like X to 10 of TCastleTransform.Translation)
    and pressing Enter immediately updates the vector value of it too
    (so it shows e.g. "0 0 10"). }
  procedure InvalidateInspectors;
  var
    It: TInspectorType;
  begin
    for It in TInspectorType do
      Inspector[It].Invalidate;
  end;

var
  Sel: TPersistent;
begin
  InvalidateInspectors;

  if Sender is TPropertyEditor then
  begin
    if TPropertyEditor(Sender).PropCount = 1 then
      Sel := TPropertyEditor(Sender).GetComponent(0)
    else
      Sel := nil;
    RecordUndo(
      UndoMessageModified(Sel, TPropertyEditor(Sender).GetName,
        TPropertyEditor(Sender).GetValue, TPropertyEditor(Sender).PropCount),
      ucHigh);

    { Need to set modified flag.
      PropertyGridModified also does this, but not everything causes PropertyGridModified,
      e.g. setting URL property (done by TPropertyEditor.SetStrValue that calls
      TPropertyEditor.Modified) only results in PropertyEditorModified call. }
    MarkModified;
  end else
    raise EInternalError.Create('PropertyEditorModified can only be called with TPropertyEditor as a Sender.');
end;

procedure TDesignFrame.PropertyGridCollectionItemClick(Sender: TObject);
var
  SelectionForOI: TPersistentSelectionList;
  InspectorType: TInspectorType;
  Ed: TCollectionPropertyEditorForm;
  ListBox: TListBox;
begin
  SelectionForOI := TPersistentSelectionList.Create;
  try
    ListBox := Sender as TListBox;
    if ListBox.ItemIndex >= 0 then
    begin
      Ed := ListBox.Parent as TCollectionPropertyEditorForm;
      SelectionForOI.Add(Ed.Collection.Items[ListBox.ItemIndex]);
      for InspectorType in TInspectorType do
        Inspector[InspectorType].Selection := SelectionForOI;
    end;
  finally FreeAndNil(SelectionForOI) end;
end;

procedure TDesignFrame.PropertyGridCollectionItemClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  UpdateSelectedControl;
end;

procedure TDesignFrame.PropertyGridCollectionItemAdd(Sender: TObject);
begin
  ((Sender as TToolButton).Parent.Parent as TCollectionPropertyEditorForm).actAddExecute(Sender);
  RecordUndo('Add item', ucLow);
end;

procedure TDesignFrame.PropertyGridCollectionItemDelete(Sender: TObject);
begin
  ((Sender as TToolButton).Parent.Parent as TCollectionPropertyEditorForm).actDelExecute(Sender);
  RecordUndo('Delete item', ucLow);
end;

procedure TDesignFrame.PropertyGridCollectionItemMoveUp(Sender: TObject);
var
  FakeSender: TComponent;
begin
  FakeSender := TComponent.Create(nil);
  try
    { This is a weird decision. It depends on sender's name to determine if
      it should move item up or move item down }
    FakeSender.Name := 'actMoveUp';
    ((Sender as TToolButton).Parent.Parent as TCollectionPropertyEditorForm).actMoveUpDownExecute(FakeSender);
    RecordUndo('Move item up', ucLow);
  finally
    FreeAndNil(FakeSender);
  end;
end;

procedure TDesignFrame.PropertyGridCollectionItemMoveDown(Sender: TObject);
var
  FakeSender: TComponent;
begin
  FakeSender := TComponent.Create(nil);
  try
    { This is a weird decision. It depends on sender's name to determine if
      it should move item up or move item down }
    FakeSender.Name := 'actMoveDown';
    ((Sender as TToolButton).Parent.Parent as TCollectionPropertyEditorForm).actMoveUpDownExecute(FakeSender);
    RecordUndo('Move item down', ucLow);
  finally
    FreeAndNil(FakeSender);
  end;
end;

procedure TDesignFrame.UpdateEditorDataForPropertyEditors;
begin
  if PropertyEditorHook <> nil then
  begin
    PropertyEditorHook.InspectorAreaOnScreen.Left := ProjectForm.Left +
      Left + PanelRight.Left;
    PropertyEditorHook.InspectorAreaOnScreen.Top := ProjectForm.Top +
      Top + PanelRight.Top + ControlProperties.Top  + 10;
    PropertyEditorHook.InspectorAreaOnScreen.Width := ControlProperties.Width;
    PropertyEditorHook.InspectorAreaOnScreen.Height := ControlProperties.Height;
  end;
end;

procedure TDesignFrame.RecordUndo(const UndoComment: String;
  const UndoCommentPriority: TUndoCommentPriority);
var
  StartTimer: TTimerResult;
begin
  StartTimer := Timer;
  UndoSystem.RecordUndo(ComponentToString(FDesignRoot), GetSavedSelection, UndoComment, UndoCommentPriority);
  UndoSystem.DoLog('Undo "%s" recorded in %fs.', [UndoComment, StartTimer.ElapsedTime]);
end;

procedure TDesignFrame.SaveSelected;
var
  ComponentToSave: TComponent;
begin
  ComponentToSave := SelectedComponent;
  if ComponentToSave = nil then
  begin
    ErrorBox('Select exactly one component to save');
    Exit;
  end;

  PrepareSaveDesignDialog(SaveDesignDialog, ComponentToSave);
  SaveDesignDialog.Url := '';
  if SaveDesignDialog.Execute then
  begin
    if ComponentToSave is TCastleUserInterface then
      UserInterfaceSave(TCastleUserInterface(ComponentToSave), SaveDesignDialog.Url)
    else
    if ComponentToSave is TCastleTransform then
      TransformSave(TCastleTransform(ComponentToSave), SaveDesignDialog.Url)
    else
      ComponentSave(ComponentToSave, SaveDesignDialog.Url);
  end;
end;

procedure TDesignFrame.MarkModified;
begin
  // mark modified
  FDesignModified := true;
  OnUpdateFormCaption(Self);
end;

class function TDesignFrame.Selectable(const Child: TComponent): Boolean;
begin
  { Note: When changing conditions here, consider also updating ReasonWhyNotDeletable,
    that explains to user *why* something is not deletable (not being selectable
    also makes it not deletable). }

  { csTransient reason:

    Do not show in hierarchy the TCastleDesign loaded hierarchy,
    as it will not be saved.
    Same for TCastleCheckbox children.
    Consequently, do not allow to select stuff inside.

    However, show TCastleToolTransform, even though it is csTransient.
    We want to allow selecting joint tools.
  }
  // Define this to inspect all transformations, including internal (gizmos)
  {.$define EDITOR_DEBUG_TRANSFORMS}
  {$ifdef EDITOR_DEBUG_TRANSFORMS}
  Result := true;
  {$else}
  Result := (not (csTransient in Child.ComponentStyle)) or (Child is TCastleToolTransform);
  {$endif}
end;

function TDesignFrame.Deletable(const Child: TComponent): Boolean;
begin
  { Note: When changing conditions here, consider also updating ReasonWhyNotDeletable,
    that explains to user *why* something is not deletable. }

  Result := Selectable(Child) and
    (not (csSubComponent in Child.ComponentStyle)) and
    (Child <> DesignRoot) and (not (Child is TCastleToolTransform));
end;

type
  EHierarchyValidationFailed = class(Exception);
const
  ValidationError = 'Hierarchy view desynchronized with CGE internal hierarchy. 1. Please submit a bug, this should never happen. 2. To workaround it for now, save and reopen the design file.';

procedure TDesignFrame.ValidateOrUpdateHierarchy(const Validate: Boolean);
var
  NodesToExpand: TObjectList;

  { Make sure that given parent, at given index, has given child.
    Return this child (TTreeNode),
    and increase IndexInParent by 1.

    Parent may be nil, indicating the root of ControlsTree.
    (It's a bit uncomfortable, but there's no single "root" node for
    ControlsTree. At the top level there is TTreeNodes, which is already
    a list.)

    In case of Validate = false: if there is a mismatch,
    it fixes the mismatch by adding a new child.
    But it assumes that Parent has at least IndexInParent-1 children,
    i.e. all previous children (with smaller IndexInParent) are matching.

    In case of Validate = true: if there is a mismatch,
    raises EHierarchyValidationFailed. }
  function EnsureChildNodeIs(const Parent: TTreeNode; var IndexInParent: Integer;
    const ChildNodeCaption: String; const ChildNodeData: Pointer): TTreeNode;
  var
    Valid, NextIsValid: Boolean;
  begin
    if Parent = nil then
    begin
      Assert(ControlsTree.Items.TopLvlCount >= IndexInParent);
      Valid := (ControlsTree.Items.TopLvlCount > IndexInParent) and
        (ControlsTree.Items.TopLvlItems[IndexInParent].Text = ChildNodeCaption) and
        (ControlsTree.Items.TopLvlItems[IndexInParent].Data = ChildNodeData);
      NextIsValid := (ControlsTree.Items.TopLvlCount > IndexInParent + 1) and
        (ControlsTree.Items.TopLvlItems[IndexInParent + 1].Text = ChildNodeCaption) and
        (ControlsTree.Items.TopLvlItems[IndexInParent + 1].Data = ChildNodeData);
    end else
    begin
      Assert(Parent.Count >= IndexInParent);
      Valid := (Parent.Count > IndexInParent) and
        (Parent.Items[IndexInParent].Text = ChildNodeCaption) and
        (Parent.Items[IndexInParent].Data = ChildNodeData);
      NextIsValid := (Parent.Count > IndexInParent + 1) and
        (Parent.Items[IndexInParent + 1].Text = ChildNodeCaption) and
        (Parent.Items[IndexInParent + 1].Data = ChildNodeData);
    end;

    // observe this log after delete/add operation
    {
    WritelnLog('Child node %s valid? %s', [
      ChildNodeCaption,
      BoolToStr(Valid, true)
    ]);
    }

    if Valid then
    begin
      if Parent = nil then
        Result := ControlsTree.Items.TopLvlItems[IndexInParent]
      else
        Result := Parent.Items[IndexInParent];
    end else
    begin
      if Validate then
      begin
        raise EHierarchyValidationFailed.Create(ValidationError);
      end;

      // now we know Validate = false

      if NextIsValid then
      begin
        // delete the IndexInParent child of Parent and we will be OK
        if Parent = nil then
        begin
          ControlsTree.Items.Delete(ControlsTree.Items.TopLvlItems[IndexInParent]);
          Result := ControlsTree.Items.TopLvlItems[IndexInParent];
        end else
        begin
          ControlsTree.Items.Delete(Parent.Items[IndexInParent]);
          Result := Parent.Items[IndexInParent];
        end;
      end else
      begin
        { insert new child at position IndexInParent to Parent.

          Looks like TTreeNode doesn't give nice API to Insert at specified
          position into an indicated parent. But we can just remove
          all excessive nodes -- they are all likely invalid at this point. }

        if Parent = nil then
        begin
          while ControlsTree.Items.TopLvlCount > IndexInParent do
            ControlsTree.Items.Delete(ControlsTree.Items.TopLvlItems[IndexInParent]);
          Assert(IndexInParent = ControlsTree.Items.TopLvlCount); // this should be true if previous children were valid
        end else
        begin
          while Parent.Count > IndexInParent do
            ControlsTree.Items.Delete(Parent.Items[IndexInParent]);
          Assert(IndexInParent = Parent.Count); // this should be true if previous children were valid
        end;

        // this works for Parent = nil or non-nil
        Result := ControlsTree.Items.AddChildObject(Parent, ChildNodeCaption, ChildNodeData);

        { Expand newly added nodes.
          Note that we cannot call now Result.Expand(true),
          because Result has no children and calling Expand() on it does nothing. }
        if not Validate then
          NodesToExpand.Add(Result);
      end;
    end;

    Assert(Result.Text = ChildNodeCaption);
    Assert(Result.Data = ChildNodeData);
    Inc(IndexInParent);
  end;

  { Make sure given Parent node has *at most* ParentCount children.

    In case of Validate = false: if there is a mismatch,
    it removes excessive children.

    In case of Validate = true: if there is a mismatch,
    raises EHierarchyValidationFailed. }
  procedure EnsureChildrenNodesCount(const Parent: TTreeNode; const ParentCount: Integer);
  var
    Valid: Boolean;
  begin
    if Parent = nil then
    begin
      Valid := ControlsTree.Items.TopLvlCount <= ParentCount;
    end else
    begin
      Valid := Parent.Count <= ParentCount;
    end;

    if not Valid then
    begin
      if Validate then
      begin
        raise EHierarchyValidationFailed.Create(ValidationError);
      end;

      // now we know Validate = false

      if Parent = nil then
      begin
        while ControlsTree.Items.TopLvlCount > ParentCount do
          ControlsTree.Items.Delete(ControlsTree.Items.TopLvlItems[ParentCount]);
      end else
      begin
        while Parent.Count > ParentCount do
          ControlsTree.Items.Delete(Parent.Items[ParentCount]);
      end;
    end;
  end;

  { Update TreeNodeMap, mapping components -> to their corresponding tree node.
    Ignored when Validate = false. }
  procedure UpdateTreeNodeMap(const C: TComponent; const Node: TTreeNode);
  begin
    if not Validate then
      TreeNodeMap.AddOrSetValue(C, Node);
  end;

  { Add given component, and its children in C.NonVisualComponents }
  function AddNonVisualComponent(const Parent: TTreeNode; var IndexInParent: Integer; const C: TComponent): TTreeNode;
  var
    S: String;
    Child: TComponent;
    ChildrenNodesCount: Integer;
  begin
    S := TreeNodeCaption(C);
    Result := EnsureChildNodeIs(Parent, IndexInParent, S, C);
    UpdateTreeNodeMap(C, Result);

    if C is TCastleComponent then
    begin
      ChildrenNodesCount := 0;
      for Child in TCastleComponent(C).NonVisualComponentsEnumerate do
        if Selectable(Child) then
          AddNonVisualComponent(Result, ChildrenNodesCount, Child);
      EnsureChildrenNodesCount(Result, ChildrenNodesCount);
    end;
  end;

  { If C has some NonVisualComponents, then create a tree item
    'Non-Visual Components' and add them to it. }
  function AddNonVisualComponentsSection(const Parent: TTreeNode; var IndexInParent: Integer; const C: TCastleComponent): TTreeNode;
  var
    Child: TComponent;
    ChildrenNodesCount: Integer;
  begin
    if FShowNonVisualComponents and (C.NonVisualComponentsCount <> 0) then
    begin
      Result := EnsureChildNodeIs(Parent, IndexInParent, 'Non-Visual Components', nil);

      ChildrenNodesCount := 0;
      for Child in C.NonVisualComponentsEnumerate do
        if Selectable(Child) then
          AddNonVisualComponent(Result, ChildrenNodesCount, Child);
      EnsureChildrenNodesCount(Result, ChildrenNodesCount);
    end;
  end;

  { If T has some Behaviors, then create a tree item
    'Behaviors' and add them to it. }
  function AddBehaviorsSection(const Parent: TTreeNode; var IndexInParent: Integer; const T: TCastleTransform): TTreeNode;
  var
    Child: TCastleBehavior;
    ChildrenNodesCount: Integer;
  begin
    if T.BehaviorsCount <> 0 then
    begin
      Result := EnsureChildNodeIs(Parent, IndexInParent, 'Behaviors', nil);

      ChildrenNodesCount := 0;
      for Child in T.BehaviorsEnumerate do
        if Selectable(Child) then
          AddNonVisualComponent(Result, ChildrenNodesCount, Child);
      EnsureChildrenNodesCount(Result, ChildrenNodesCount);
    end;
  end;

  { Add given transform, and its children
    (transform children, T.NonVisualComponents, T.Behaviors). }
  function AddTransform(const Parent: TTreeNode; var IndexInParent: Integer; const T: TCastleTransform): TTreeNode;
  var
    S: String;
    I, ChildrenNodesCount: Integer;
  begin
    S := TreeNodeCaption(T);
    Result := EnsureChildNodeIs(Parent, IndexInParent, S, T);
    UpdateTreeNodeMap(T, Result);

    ChildrenNodesCount := 0;
    AddNonVisualComponentsSection(Result, ChildrenNodesCount, T);
    AddBehaviorsSection(Result, ChildrenNodesCount, T);

    for I := 0 to T.Count - 1 do
      if Selectable(T[I]) then
        AddTransform(Result, ChildrenNodesCount, T[I]);

    EnsureChildrenNodesCount(Result, ChildrenNodesCount);
  end;

  { Add given UI control, and its children. }
  function AddControl(const Parent: TTreeNode; var IndexInParent: Integer; const C: TCastleUserInterface): TTreeNode;
  var
    S: String;
    I, ChildrenNodesCount: Integer;
    Viewport: TCastleViewport;
  begin
    S := TreeNodeCaption(C);
    Result := EnsureChildNodeIs(Parent, IndexInParent, S, C);
    UpdateTreeNodeMap(C, Result);

    ChildrenNodesCount := 0;
    AddNonVisualComponentsSection(Result, ChildrenNodesCount, C);

    for I := 0 to C.ControlsCount - 1 do
    begin
      if Selectable(C.Controls[I]) then
        AddControl(Result, ChildrenNodesCount, C.Controls[I]);
    end;

    if C is TCastleViewport then
    begin
      Viewport := TCastleViewport(C);
      if Selectable(Viewport.Items) then
        AddTransform(Result, ChildrenNodesCount, Viewport.Items);
    end;
    EnsureChildrenNodesCount(Result, ChildrenNodesCount);
  end;

var
  ChildrenNodesCount: Integer;
  O: Pointer;
begin
  if not Validate then
    NodesToExpand := TObjectList.Create(false)
  else
    NodesToExpand := nil;
  try
    ChildrenNodesCount := 0;
    if DesignRoot is TCastleUserInterface then
      AddControl(nil, ChildrenNodesCount, DesignRoot as TCastleUserInterface)
    else
    if DesignRoot is TCastleTransform then
      AddTransform(nil, ChildrenNodesCount, DesignRoot as TCastleTransform)
    else
    if DesignRoot <> nil then
      AddNonVisualComponent(nil, ChildrenNodesCount, DesignRoot);
    EnsureChildrenNodesCount(nil, ChildrenNodesCount);

    if not Validate then
    begin
      for O in NodesToExpand do
      begin
        { Expand also parent.
          Reason: we want the parent (which is a node that existed before) to expand,
          to show newly added child.

          Testcase:
          - add TCastleTransformDesign, with no children, with URL pointing to something,
          - and then use "Edit (Copy Here) Referenced Design".
          - the TCastleTransformDesign is initially added and without any children in the hierarchy.
            It gets a call to "Expand(false)", but it doesn't actually do anything it seems.
          - later, we add some children to TCastleTransformDesign.
            The children are on NodesToExpand list, but not the TCastleTransformDesign itself.
            So calling Expand(false) on children does not make them visible,
            as TCastleTransformDesign is collapsed.
          - So we need to access parent to expand that TCastleTransformDesign.
        }
        if TTreeNode(O).Parent <> nil then
          TTreeNode(O).Parent.Expand(false);

        TTreeNode(O).Expand(false); // no need for recurse=true, because we will call this on children too
      end;
    end;
  finally
    FreeAndNil(NodesToExpand);
  end;
end;

procedure TDesignFrame.UpdateDesign;

  { Set ControlsTree selection to given components.
    Selected may be @nil indicating "select nothing". }
  procedure ControlsTreeSetSelection(const Selected: TComponentList);
  var
    SelectedNodes: TList; // TTreeNode list
    SelectedNode: TTreeNode;
    I: Integer;
  begin
    if (Selected <> nil) and
       (Selected.Count <> 0) then
    begin
      SelectedNodes := TList.Create;
      try
        for I := 0 to Selected.Count - 1 do
          if TreeNodeMap.TryGetValue(Selected[I], SelectedNode) then
            SelectedNodes.Add(SelectedNode);
        ControlsTree.Select(SelectedNodes);
      finally FreeAndNil(SelectedNodes) end;
    end else
      ControlsTree.ClearSelection;
  end;

begin
  { Note that we cannot do GetSelected now to save current selection state.
    At this point, our tree may contain invalid pointers.
    Imagine that we just deleted a (selected) hinge component,
    that also freed related anchor (TCastleTransform).
    Neither hinge component, nor anchor (TCastleTransform), exist anymore.
    So we just use LastSelected to restore. }

  // temporarily disable events, as some pointers in ControlsTree data are invalid now
  ControlsTree.OnSelectionChanged := nil;

  TreeNodeMap.Clear; // ValidateOrUpdateHierarchy(false) will fill TreeNodeMap

  { Wrap hierarchy tree update in BeginUpdate/EndUpdate and clear
    InternalCastleDesignInvalidate immediately once all Node.Data pointers are
    refreshed, preventing mid-update LCL repaints from seeing stale pointers. }
  ControlsTree.Items.BeginUpdate;
  try
    ValidateOrUpdateHierarchy(false);
    InternalCastleDesignInvalidate := false;
  finally
    ControlsTree.Items.EndUpdate;
  end;

  { Restore selection.
    Without this (if we would clear selection like ControlsTree.ClearSelection),
    selecting physics joint would not work,
    as selecting it would reset selection making it unselected again. }
  ControlsTreeSetSelection(LastSelected);

  // restore events
  ControlsTree.OnSelectionChanged := @ControlsTreeSelectionChanged;

  { Note that this sets (maybe changes to nil if unselected) TransformDesigning,
    calling some DesigningBegin / DesigningEnd.
    They in turn may create / destroy something, and set
    InternalCastleDesignInvalidate :=  true and it shoud cause UpdateDesign again.
    It actually should not happen anymore (because we save/restore selection,
    so TransformDesigning should remain the same) but better be secure from it. }
  UpdateSelectedControl;
end;

function TDesignFrame.ValidateHierarchy: Boolean;
begin
  try
    ValidateOrUpdateHierarchy(true);
    Result := true;
  except
    on E: EHierarchyValidationFailed do
    begin
      Result := false;
      WritelnWarning(E.Message);
    end;
  end;
end;

function TDesignFrame.SelectedFromNode(Node: TTreeNode;
  const AutoSelectParents: Boolean): TComponent;
begin
  // This should never be called with Node = nil
  Assert(Node <> nil);

  { In case of special tree items "Behaviors" or "Non-Visual Components",
    treat parent as selected. }
  if AutoSelectParents then
  begin
    if Node.Data = nil then
    begin
      Node := Node.Parent;
      if Node = nil then
      begin
        WritelnWarning('No parent of special node (without the associated TComponent), this should not happen');
        Exit(nil);
      end;
      if Node.Data = nil then
      begin
        WritelnWarning('Parent of special node (without the associated TComponent) also has no associated TComponent, this should not happen');
        Exit(nil);
      end;
    end;
    Assert(Node.Data <> nil);
  end;

  if Node.Data = nil then
  begin
    Assert(not AutoSelectParents);  // possible only if AutoSelectParents=false
    Exit(nil);
  end;

  Assert(TObject(Node.Data) is TComponent); // we only store nil or TComponent instance in Node.Data
  Result := TComponent(Node.Data);
end;

procedure TDesignFrame.SetSelected(const Selected: TComponentList);
var
  NewSelectedNodes: TList;
  NewNode: TTreeNode;
  C: TComponent;
begin
  NewSelectedNodes := TList.Create;
  try
    if Selected <> nil then
      for C in Selected do
        if TreeNodeMap.TryGetValue(C, NewNode) then
          NewSelectedNodes.Add(NewNode);
    ControlsTree.Select(NewSelectedNodes);
  finally FreeAndNil(NewSelectedNodes) end;
end;

procedure TDesignFrame.GetSelected(out Selected: TComponentList;
  out SelectedCount: Integer; const AutoSelectParents: Boolean);

{ This implementation is synchronized with GetSelectedComponent closely,
  as GetSelectedComponent needs to do something similar. }

var
  I: Integer;
  C: TComponent;
begin
  Selected := nil;

  for I := 0 to ControlsTree.SelectionCount - 1 do
  begin
    C := SelectedFromNode(ControlsTree.Selections[I], AutoSelectParents);
    if C <> nil then
    begin
      if Selected = nil then
        Selected := TComponentList.Create(false);
      { Avoid duplicates that could occur if you select a component
        and special tree item "Behaviors" or "Non-Visual Components" within. }
      if Selected.IndexOf(C) = -1 then
        Selected.Add(C);
    end;
  end;

  if Selected <> nil then
  begin
    SelectedCount := Selected.Count;
    // LastSelected only reflects state with AutoSelectParents=true
    if AutoSelectParents then
      LastSelected.Assign(Selected);
  end else
  begin
    SelectedCount := 0;
    // LastSelected only reflects state with AutoSelectParents=true
    if AutoSelectParents then
      LastSelected.Clear;
  end;
end;

function TDesignFrame.GetSelectedUserInterface: TCastleUserInterface;
var
  C: TComponent;
begin
  C := GetSelectedComponent;
  if C is TCastleUserInterface then
    Result := TCastleUserInterface(C)
  else
    Result := nil;
end;

procedure TDesignFrame.SetSelectedUserInterface(const Value: TCastleUserInterface);
begin
  SelectedComponent := Value;
end;

function TDesignFrame.GetSelectedTransform: TCastleTransform;
var
  C: TComponent;
begin
  C := GetSelectedComponent;
  if C is TCastleTransform then
    Result := TCastleTransform(C)
  else
    Result := nil;
end;

procedure TDesignFrame.SetSelectedTransform(const Value: TCastleTransform);
begin
  SelectedComponent := Value;
end;

function TDesignFrame.GetSelectedComponentAutoSelectParents: TComponent;
begin
  Result := GetSelectedComponent(true);
end;

function TDesignFrame.GetSelectedComponent(const AutoSelectParents: Boolean): TComponent;

{ This implementation is synchronized with GetSelected closely.

  Naive version (using GetSelected to create TComponentList,
  that also registers notifications -- so it has some cost) is defined below,
  and you can use Assert to make sure it is equal to the optimized one.
  But it is commented out now, as the editor just uses debug mode now always,
  for simplicity -- as there are no practical points when it needs optimization.
  *This* optimization is also not practical, i.e. not proven by any test. }

{
  function GetSelectedComponentNaive: TComponent;
  var
    Selected: TComponentList;
    SelectedCount: Integer;
  begin
    GetSelected(Selected, SelectedCount, AutoSelectParents);
    try
      if SelectedCount = 1 then
        Result := Selected[0]
      else
        Result := nil;
    finally FreeAndNil(Selected) end;
  end;
}

var
  I: Integer;
  C: TComponent;
begin
  Result := nil;

  for I := 0 to ControlsTree.SelectionCount - 1 do
  begin
    C := SelectedFromNode(ControlsTree.Selections[I], AutoSelectParents);
    if C <> nil then
    begin
      if Result <> nil then
      begin
        if Result <> C then
        begin
          { more than one component selected -> exit nil, do not update LastSelected }
          // Assert(nil = GetSelectedComponentNaive);
          Exit(nil);
        end;
        { else C is the same thing as already selected
          (possible when you select both the component and its special child like "Behaviors"),
          so do nothing }
      end else
        { at least one component is selected }
        Result := C;
    end;
  end;

  // LastSelected only reflects state with AutoSelectParents=true
  if AutoSelectParents then
  begin
    { Update LastSelected to 0 or 1 components }
    LastSelected.Clear;
    if Result <> nil then
      LastSelected.Add(Result);
  end;

  // Assert(Result = GetSelectedComponentNaive);
end;

function TDesignFrame.ControlsTreeOneSelected: TTreeNode;
begin
  if ControlsTree.SelectionCount = 1 then
    Result := ControlsTree.Selections[0]
  else
    Result := nil;
end;

procedure TDesignFrame.SetSelectedComponent(const Value: TComponent);
var
  Node: TTreeNode;
begin
  { Disabling OnSelectionChanged is safest because ControlsTree.Select
    first calls ClearSelection which, in turn, calls OnSelectionChanged.

    If OnSelectionChanged would cause ControlsTreeSelectionChanged then
    - UpdateSelectedControl gets called
    - in turn TransformDesigning is set
    - which may cause some DesigningEnd calls on hinges
    - which may free some TTreeNode.Data pointers invalid

    There's nothing inherently bad in above (it would be bad only if TTreeNode
    instance would become invalid in the middle of ControlsTree.Select),
    but still it seems safer to avoid such cascade in the middle of ControlsTree.Select.
  }

  ControlsTree.OnSelectionChanged := nil;

  if Value = nil then
    ControlsTree.Select([])
  else
  if TreeNodeMap.TryGetValue(Value, Node) then
    ControlsTree.Select([Node]);

  ControlsTree.OnSelectionChanged := @ControlsTreeSelectionChanged;
  ControlsTreeSelectionChanged(nil);
end;

function TDesignFrame.CurrentTransform: TCastleTransform;
begin
  if SelectedComponent is TCastleBehavior then
    Result := TCastleBehavior(SelectedComponent).Parent
  else
    Result := SelectedTransform;
end;

procedure TDesignFrame.UpdateSelectedInfo;
var
  C: TComponent;
  SListInfo, SListWarnings: TStringList;
begin
  C := SelectedComponent;
  if C is TCastleComponent then
  begin
    SListInfo := nil;
    SListWarnings := nil;
    try
      SListInfo := TStringList.Create;
      SListWarnings := TStringList.Create;

      TCastleComponent(C).DesignerInfo(SListInfo);
      TCastleComponent(C).DesignerWarnings(SListWarnings);
      if (C is TCastleUserInterface) and (CastleControl <> nil) and
         (CastleControl.Container <> nil) and
         (CastleControl.Container.UIScaling <> usNone) then
        SListInfo.Add(UIScalingStatusToString(true));

      if (SListInfo.Count <> 0) or (SListWarnings.Count <> 0) then
      begin
        TabInfo.TabVisible := true;

        MemoInfo.Lines.Clear;

        if SListWarnings.Count <> 0 then
        begin
          MemoInfo.Lines.Add('Warnings (%d):', [SListWarnings.Count]);
          MemoInfo.Lines.AddStrings(SListWarnings, false);
          TabInfo.Caption := Format('Warnings (%d)', [SListWarnings.Count]);
        end else
          TabInfo.Caption := 'Info';

        if SListInfo.Count <> 0 then
        begin
          if MemoInfo.Lines.Count <> 0 then
            MemoInfo.Lines.Add('');
          MemoInfo.Lines.Add('Information:');
          MemoInfo.Lines.AddStrings(SListInfo, false);
        end;
      end else
      begin
        TabInfo.TabVisible := false;
      end;
    finally
      FreeAndNil(SListInfo);
      FreeAndNil(SListWarnings);
    end;
  end else
  begin
    TabInfo.TabVisible := false;
  end;
end;

procedure TDesignFrame.UpdateSelectedControl;

  procedure InitializeCollectionFormEvents(InspectorType: TInspectorType);
  var
    I: Integer;
    Row: TOIPropertyGridRow;
    Ed: TCollectionPropertyEditor = nil;
  begin
    if CollectionPropertyEditorForm = nil then
    begin
      { If there is any property that can have a TCollectionPropertyEditor,
        then (once for the whole lifetime of this TDesignFrame) we need to assign
        our callbacks to the associated TCollectionPropertyEditorForm .
        *Before* the form can be actually invoked by user pressing "..." button
        near the respective field.

        The TCollectionPropertyEditorForm form instance is internal in LCL,
        it is reused by all property editors and it stays constant
        for the rest of the application's lifetime.
        The code below detects if there's *any* field with TCollectionPropertyEditor,
        and if yes -- creates (and immediately closes) the associated
        TCollectionPropertyEditorForm, just to initialize our callbacks.

        Example field: TDbf.FieldDefs, test with
        https://github.com/castle-engine/castle-db-aware-controls }

      for I := 0 to Inspector[InspectorType].RowCount - 1 do
      begin
        Row := Inspector[InspectorType].Rows[I];
        if Row.Editor is TCollectionPropertyEditor then
        begin
          Ed := TCollectionPropertyEditor(Row.Editor);
          Break;
        end;
      end;
      if Ed <> nil then
      begin
        CollectionPropertyEditorForm := Ed.ShowCollectionEditor(nil, nil, '') as TCollectionPropertyEditorForm;
        CollectionPropertyEditorForm.FreeNotification(Self);
        CollectionPropertyEditorForm.Close; // Hide the form
        CollectionPropertyEditorForm.OnClose := @PropertyGridCollectionItemClose;
        CollectionPropertyEditorForm.FormStyle := fsStayOnTop;
        CollectionPropertyEditorForm.CollectionListBox.OnClick := @PropertyGridCollectionItemClick;
        { We remove TToolButton's actions and use our own's OnClick events
          instead so that we can hook our undo/redo system in }
        CollectionPropertyEditorForm.AddButton.Action := nil;
        CollectionPropertyEditorForm.AddButton.Enabled := True;
        CollectionPropertyEditorForm.DeleteButton.Action := nil;
        CollectionPropertyEditorForm.DeleteButton.Enabled := True;
        CollectionPropertyEditorForm.MoveUpButton.Action := nil;
        CollectionPropertyEditorForm.MoveUpButton.Enabled := True;
        CollectionPropertyEditorForm.MoveDownButton.Action := nil;
        CollectionPropertyEditorForm.MoveDownButton.Enabled := True;
        CollectionPropertyEditorForm.AddButton.OnClick := @PropertyGridCollectionItemAdd;
        CollectionPropertyEditorForm.DeleteButton.OnClick := @PropertyGridCollectionItemDelete;
        CollectionPropertyEditorForm.MoveUpButton.OnClick := @PropertyGridCollectionItemMoveUp;
        CollectionPropertyEditorForm.MoveDownButton.OnClick := @PropertyGridCollectionItemMoveDown;
      end;
    end;
  end;

var
  Selected, UnlockedSelected: TComponentList;
  I, SelectedCount, SelectedUICount: Integer;
  SelectionForOI: TPersistentSelectionList;
  UI: TCastleUserInterface;
  InspectorType: TInspectorType;
  V: TCastleViewport;
  T: TCastleTransform;
begin
  OnSelectionChanged(Self); // Calling it in ControlsTreeSelectionChanged doesn't seem to be enough as RenameSelectedPossible is true there even in case SelectedCount = 0 (does it use some obsolete value?)

  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount = 1 then
      TDockableWorkspaceManager.SharedWorkspace.NotifySelectionChanged(Selected[0])
    else
      TDockableWorkspaceManager.SharedWorkspace.NotifySelectionChanged(nil);

    case SelectedCount of
      0: LabelControlSelected.Caption := 'Nothing Selected';
      1: LabelControlSelected.Caption := 'Selected:' + NL + ComponentCaption(Selected[0]);
      else LabelControlSelected.Caption := 'Selected:' + NL + IntToStr(SelectedCount) + ' components';
    end;

    SetEnabledVisible(ControlProperties, SelectedCount <> 0);
    if PanelPropertyFilter <> nil then
      SetEnabledVisible(PanelPropertyFilter, SelectedCount <> 0);
    if ButtonPropertyMatrix <> nil then
      ButtonPropertyMatrix.Enabled := SelectedCount <> 0;
    if not FNavigatingSelectionHistory then
      RecordSelectionHistory(Selected);
    UpdateSelectionHistoryButtons;
    RefreshAttachedBehaviorCards(Selected, SelectedCount);

    SelectionForOI := TPersistentSelectionList.Create;
    try
      for I := 0 to SelectedCount - 1 do
        SelectionForOI.Add(Selected[I]);
      for InspectorType in TInspectorType do
        Inspector[InspectorType].Selection := SelectionForOI;

      { Inspector itAll includes all fields from all inspectors, always.
        So there's no reason to run InitializeCollectionFormEvents on other itXxx inspectors. }
      InitializeCollectionFormEvents(itAll);
    finally FreeAndNil(SelectionForOI) end;

    UI := SelectedUserInterface;
    SetEnabledVisible(PanelAnchors, UI <> nil);
    if UI <> nil then
      UpdateAnchors(UI, true);

    V := SelectedViewport;
    T := CurrentTransform;

    if (FPilotTransform <> nil) and (T <> FPilotTransform) then
      StopPilotTransform;

    SelectedUICount := 0;
    UnlockedSelected := TComponentList.Create(false);
    try
      if Selected <> nil then
        for I := 0 to Selected.Count - 1 do
          if not IsComponentLocked(Selected[I]) then
          begin
            UnlockedSelected.Add(Selected[I]);
            if (Selected[I] is TCastleUserInterface) and
               (Selected[I] <> DesignRoot) then
              Inc(SelectedUICount);
          end;
      TransformManipulate.SetSelected(UnlockedSelected);
    finally
      FreeAndNil(UnlockedSelected);
    end;
    if PanelLayoutUI <> nil then
    begin
      SetEnabledVisible(PanelLayoutUI, SelectedUICount >= 1);
      if ButtonUIAlignLeft <> nil then
        ButtonUIAlignLeft.Enabled := SelectedUICount >= 2;
      if ButtonUIAlignCenterH <> nil then
        ButtonUIAlignCenterH.Enabled := SelectedUICount >= 2;
      if ButtonUIAlignRight <> nil then
        ButtonUIAlignRight.Enabled := SelectedUICount >= 2;
      if ButtonUIAlignBottom <> nil then
        ButtonUIAlignBottom.Enabled := SelectedUICount >= 2;
      if ButtonUIAlignMiddleV <> nil then
        ButtonUIAlignMiddleV.Enabled := SelectedUICount >= 2;
      if ButtonUIAlignTop <> nil then
        ButtonUIAlignTop.Enabled := SelectedUICount >= 2;
      if ButtonUIDistributeH <> nil then
        ButtonUIDistributeH.Enabled := SelectedUICount >= 3;
      if ButtonUIDistributeV <> nil then
        ButtonUIDistributeV.Enabled := SelectedUICount >= 3;
      if ButtonUIMatchSize <> nil then
        ButtonUIMatchSize.Enabled := SelectedUICount >= 2;
      if ButtonUISwapPos <> nil then
        ButtonUISwapPos.Enabled := SelectedUICount >= 2;
      if ButtonUIGridArrange <> nil then
        ButtonUIGridArrange.Enabled := SelectedUICount >= 2;
      if ButtonUIStackH <> nil then
        ButtonUIStackH.Enabled := SelectedUICount >= 2;
      if ButtonUIStackV <> nil then
        ButtonUIStackV.Enabled := SelectedUICount >= 2;
      if ButtonUICenterInParent <> nil then
        ButtonUICenterInParent.Enabled := SelectedUICount >= 1;
      if ButtonUIFitParent <> nil then
        ButtonUIFitParent.Enabled := SelectedUICount >= 1;
      if ButtonUIStretchRow <> nil then
        ButtonUIStretchRow.Enabled := SelectedUICount >= 2;
      if ButtonUIStretchCol <> nil then
        ButtonUIStretchCol.Enabled := SelectedUICount >= 2;
      if ButtonUIInsetParent <> nil then
        ButtonUIInsetParent.Enabled := SelectedUICount >= 1;
      if ButtonUISquareSize <> nil then
        ButtonUISquareSize.Enabled := SelectedUICount >= 1;
      if ButtonUIGoldenRatio <> nil then
        ButtonUIGoldenRatio.Enabled := SelectedUICount >= 1;
      if ButtonUIAspect16x9 <> nil then
        ButtonUIAspect16x9.Enabled := SelectedUICount >= 1;
      if ButtonUIReverseOrder <> nil then
        ButtonUIReverseOrder.Enabled := SelectedUICount >= 2;
      if ButtonUICircleArrange <> nil then
        ButtonUICircleArrange.Enabled := SelectedUICount >= 2;
      if ButtonUIFitAspect <> nil then
        ButtonUIFitAspect.Enabled := SelectedUICount >= 1;
      if ButtonUISnapParentEdge <> nil then
        ButtonUISnapParentEdge.Enabled := SelectedUICount >= 1;
      if ButtonUICascade <> nil then
        ButtonUICascade.Enabled := SelectedUICount >= 2;
      if ButtonUITileMosaic <> nil then
        ButtonUITileMosaic.Enabled := SelectedUICount >= 2;
      if ButtonUIBorderRing <> nil then
        ButtonUIBorderRing.Enabled := SelectedUICount >= 2;
      if ButtonUIPyramid <> nil then
        ButtonUIPyramid.Enabled := SelectedUICount >= 2;
      if ButtonUIDiamond <> nil then
        ButtonUIDiamond.Enabled := SelectedUICount >= 2;
      if ButtonUICross <> nil then
        ButtonUICross.Enabled := SelectedUICount >= 2;
      if ButtonUIZigzag <> nil then
        ButtonUIZigzag.Enabled := SelectedUICount >= 2;
      if ButtonUISpiral <> nil then
        ButtonUISpiral.Enabled := SelectedUICount >= 2;
      if ButtonUIHexGrid <> nil then
        ButtonUIHexGrid.Enabled := SelectedUICount >= 2;
      if ButtonUIWaveArch <> nil then
        ButtonUIWaveArch.Enabled := SelectedUICount >= 2;
      if ButtonUIArcFan <> nil then
        ButtonUIArcFan.Enabled := SelectedUICount >= 2;
      if ButtonUIConcentricRings <> nil then
        ButtonUIConcentricRings.Enabled := SelectedUICount >= 2;
      if ButtonUIDiagonalRamp <> nil then
        ButtonUIDiagonalRamp.Enabled := SelectedUICount >= 2;
      if ButtonUICornerBrackets <> nil then
        ButtonUICornerBrackets.Enabled := SelectedUICount >= 2;
      if ButtonUIFibonacciSplit <> nil then
        ButtonUIFibonacciSplit.Enabled := SelectedUICount >= 2;
      if ButtonUIHudBars <> nil then
        ButtonUIHudBars.Enabled := SelectedUICount >= 2;
      if ButtonUISplitScreen <> nil then
        ButtonUISplitScreen.Enabled := SelectedUICount >= 2;
      if ButtonUISidebars <> nil then
        ButtonUISidebars.Enabled := SelectedUICount >= 2;
      if ButtonUIPipOverlay <> nil then
        ButtonUIPipOverlay.Enabled := SelectedUICount >= 2;
      if ButtonUIBentoGrid <> nil then
        ButtonUIBentoGrid.Enabled := SelectedUICount >= 2;
      if ButtonUIImageNativeSize <> nil then
        ButtonUIImageNativeSize.Enabled := SelectedUICount >= 1;
    end;
    SetEnabledVisible(PanelLayoutTransform, (T <> nil) or (TransformManipulate.SelectedCount > 0));
    if ButtonAlignX <> nil then
      ButtonAlignX.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonAlignY <> nil then
      ButtonAlignY.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonAlignZ <> nil then
      ButtonAlignZ.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonDistributeX <> nil then
      ButtonDistributeX.Enabled := TransformManipulate.SelectedCount >= 3;
    if ButtonDistributeY <> nil then
      ButtonDistributeY.Enabled := TransformManipulate.SelectedCount >= 3;
    if ButtonDistributeZ <> nil then
      ButtonDistributeZ.Enabled := TransformManipulate.SelectedCount >= 3;
    if ButtonStackX <> nil then
      ButtonStackX.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonStackY <> nil then
      ButtonStackY.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonStackZ <> nil then
      ButtonStackZ.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSwapPositions <> nil then
      ButtonSwapPositions.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonMatchSize <> nil then
      ButtonMatchSize.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonMatchRotation <> nil then
      ButtonMatchRotation.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeCircle <> nil then
      ButtonArrangeCircle.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeGrid <> nil then
      ButtonArrangeGrid.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonExpandPositions <> nil then
      ButtonExpandPositions.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonContractPositions <> nil then
      ButtonContractPositions.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonResetTransform <> nil then
      ButtonResetTransform.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonArrangeLine <> nil then
      ButtonArrangeLine.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSeparateOverlaps <> nil then
      ButtonSeparateOverlaps.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonProgressiveXform <> nil then
      ButtonProgressiveXform.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangePath <> nil then
      ButtonArrangePath.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeHelix <> nil then
      ButtonArrangeHelix.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonCenterPivotOnChildren <> nil then
      ButtonCenterPivotOnChildren.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonArrangeArch <> nil then
      ButtonArrangeArch.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeSphere <> nil then
      ButtonArrangeSphere.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonScaleGroupUp <> nil then
      ButtonScaleGroupUp.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonScaleGroupDown <> nil then
      ButtonScaleGroupDown.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonPilotTransform <> nil then
      ButtonPilotTransform.Enabled := T <> nil;
    if ButtonAimAtTarget <> nil then
      ButtonAimAtTarget.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonArrangeWave <> nil then
      ButtonArrangeWave.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeEllipse <> nil then
      ButtonArrangeEllipse.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonReversePositions <> nil then
      ButtonReversePositions.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeDisk <> nil then
      ButtonArrangeDisk.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeStairs <> nil then
      ButtonArrangeStairs.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonRadialExpand <> nil then
      ButtonRadialExpand.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonRadialContract <> nil then
      ButtonRadialContract.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeTorus <> nil then
      ButtonArrangeTorus.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeZigzag <> nil then
      ButtonArrangeZigzag.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonNormalizeSize <> nil then
      ButtonNormalizeSize.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeLissajous <> nil then
      ButtonArrangeLissajous.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeCatenary <> nil then
      ButtonArrangeCatenary.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonProjectOntoLine <> nil then
      ButtonProjectOntoLine.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangePolygon <> nil then
      ButtonArrangePolygon.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeSpiralVortex <> nil then
      ButtonArrangeSpiralVortex.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonProjectOntoPlane <> nil then
      ButtonProjectOntoPlane.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeTorusKnot <> nil then
      ButtonArrangeTorusKnot.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeConcentricRings <> nil then
      ButtonArrangeConcentricRings.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonProjectOntoSphere <> nil then
      ButtonProjectOntoSphere.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeCylinder <> nil then
      ButtonArrangeCylinder.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangePyramid <> nil then
      ButtonArrangePyramid.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonClampToPrimaryBounds <> nil then
      ButtonClampToPrimaryBounds.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeCone <> nil then
      ButtonArrangeCone.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeHexGrid <> nil then
      ButtonArrangeHexGrid.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonPushOutsidePrimaryBounds <> nil then
      ButtonPushOutsidePrimaryBounds.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeCubeFrame <> nil then
      ButtonArrangeCubeFrame.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonArrangeBowl <> nil then
      ButtonArrangeBowl.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSnapToPrimarySurface <> nil then
      ButtonSnapToPrimarySurface.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonShearSelection <> nil then
      ButtonShearSelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonTwistTaper <> nil then
      ButtonTwistTaper.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonBendSelection <> nil then
      ButtonBendSelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSpherifySelection <> nil then
      ButtonSpherifySelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonRippleSelection <> nil then
      ButtonRippleSelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSquashStretch <> nil then
      ButtonSquashStretch.Enabled := (T <> nil) or (TransformManipulate.SelectedCount >= 1);
    if ButtonSwirlSelection <> nil then
      ButtonSwirlSelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonRadialFalloff <> nil then
      ButtonRadialFalloff.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonCylindrifySelection <> nil then
      ButtonCylindrifySelection.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonBarrelPincushion <> nil then
      ButtonBarrelPincushion.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonWaveDeform <> nil then
      ButtonWaveDeform.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonSaddleDomeDeform <> nil then
      ButtonSaddleDomeDeform.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonOctahedralDeform <> nil then
      ButtonOctahedralDeform.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonParametricPreset <> nil then
      ButtonParametricPreset.Enabled := TransformManipulate.SelectedCount >= 2;
    if ButtonAlignTransformToCam <> nil then
      ButtonAlignTransformToCam.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonQuickCollider <> nil then
      ButtonQuickCollider.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
    if ButtonFreezeScale <> nil then
      ButtonFreezeScale.Enabled := (T <> nil) or (TransformManipulate.SelectedCount > 0);
  finally FreeAndNil(Selected) end;

  if CameraPreview <> nil then
    CameraPreview.SelectedChanged(T, V);

  { if selection determines CurrentViewport, update CurrentViewport immediately
    (without waiting for OnUpdate) -- maybe this will be relevant at some point }
  UpdateCurrentViewport;

  UpdateSelectedInfo;
end;

(*
// The TransformDesigning mechanism works, but it unused for now.
procedure TDesignFrame.TransformDesigningFreeNotification(const Value: TFreeNotificationObserver);
begin
  TransformDesigning := nil;
end;

procedure TDesignFrame.SetTransformDesigning(const Value: TCastleTransform);
var
  B: TCastleBehavior;
begin
  if FTransformDesigning <> Value then
  begin
    if FTransformDesigning <> nil then
    begin
      for B in FTransformDesigning.BehaviorsEnumerate do
        B.DesigningEnd;
    end;

    FTransformDesigning := Value;
    FTransformDesigningObserver.Observed := Value;

    if FTransformDesigning <> nil then
    begin
      for B in FTransformDesigning.BehaviorsEnumerate do
        B.DesigningBegin;
    end;
  end;
end;
*)

procedure TDesignFrame.ControlsTreeSelectionChanged(Sender: TObject);
begin
  UpdateSelectedControl;
end;

procedure TDesignFrame.ControlsTreeDragOver(Sender, Source: TObject; X,
  Y: Integer; State: TDragState; var Accept: Boolean);

{ Drag and drop handling when destination is ControlsTree.
  Useful info about TTreeView drag and drop handling:
  on https://stackoverflow.com/questions/18856374/delphi-treeview-drag-and-drop-between-nodes
}

  function NodeSide(const Node: TTreeNode; const X, Y: Integer): TTreeNodeSide;
  var
    R: TRect;
  begin
    R := Node.DisplayRect(false);
    if Y < Lerp(0.75, R.Bottom, R.Top) then
      Result := tnsTop
    else
    if Y > Lerp(0.25, R.Bottom, R.Top) then
      Result := tnsBottom
    else
      Result := tnsInside;
  end;

var
  SrcComponents: TComponentList;
  IgnoredSrcComponentsCount: Integer;
  Dst: TTreeNode;
  TargetParent: TComponent;
begin
  Accept := false;
  if Source = ControlsTree then
  begin
    // get destination of drag-and-drop
    Dst := ControlsTree.GetNodeAt(X, Y);
    ControlsTreeNodeUnderMouse := Dst;

    // get and check source of drag-and-drop
    GetSelected(SrcComponents, IgnoredSrcComponentsCount, false);
    if SrcComponents <> nil then
    try
      Accept := ControlsTreeAllowDrag(SrcComponents, Dst);
    finally FreeAndNil(SrcComponents) end;

    if not Accept then
      ControlsTreeNodeUnderMouse := nil;

    { We don't use TCustomTreeView.GetHitTestInfoAt,
      it never contains flags htAbove, htBelow, htOnRight that interest us.
      (Simply not implemented, marked by TODO in Lazarus sources.) }
    //ControlsTreeNodeUnderMouseHit := ControlsTree.GetHitTestInfoAt(X, Y);
    if ControlsTreeNodeUnderMouse <> nil then
      ControlsTreeNodeUnderMouseSide := NodeSide(ControlsTreeNodeUnderMouse, X, Y);
    ControlsTree.Invalidate; // force custom-drawn look redraw
  end else
  if Source is TCastleShellListView then
  begin
    Dst := ControlsTree.GetNodeAt(X, Y);
    TargetParent := ShellListTargetParent(TCastleShellListView(Source), Dst);
    Accept := (TargetParent <> nil) and
      (ShellListComponentClass(TCastleShellListView(Source), TargetParent) <> nil);
    if Accept and TreeNodeMap.TryGetValue(TargetParent, Dst) then
    begin
      ControlsTreeNodeUnderMouse := Dst;
      ControlsTreeNodeUnderMouseSide := tnsInside;
    end else
      ControlsTreeNodeUnderMouse := nil;
    ControlsTree.Invalidate;
  end;
end;

procedure TDesignFrame.ControlsTreeEditing(Sender: TObject; Node: TTreeNode;
  var AllowEdit: Boolean);
var
  C: TComponent;
begin
  { This event is fired when calling TCustomListView.CanEdit
    which itself is called in TCustomListView.ShowEditor
    therefore this event preceeds initializing and showing of the editor. }
  C := TComponent(Node.Data);
  AllowEdit := C <> nil; // may be nil on special tree items "Behaviors" or "Non-Visual Components"

  { Old: when Note.Text was different from C.Name, we set it here.
    This is pointless now, but also harmless, since TreeNodeCaption
    now just returns C.Name. }
  if AllowEdit then
    Node.Text := C.Name;
end;

procedure TDesignFrame.ControlsTreeEditingEnd(Sender: TObject; Node: TTreeNode;
  Cancel: Boolean);
var
  UndoComment: String;
  Sel: TComponent;
begin
  try
    Sel := TComponent(Node.Data);
    if Sel = nil then
    begin
      // may be nil on special tree items "Behaviors" or "Non-Visual Components"
      WritelnWarning('Node data is nil at ControlsTreeEditingEnd, this should not happen');
      Exit;
    end;

    { Check whether the edit actually changed anything.
      Otherwise the code below would execute too often (and make e.g. warnings
      about name uneditable for subcomponents) even when clicking around on "Items"
      without changing anything. }
    if Sel.Name <> Node.Text then
    begin
      if not RenamePossible(Sel) then
      begin
        if Sel.Owner <> nil then
        begin
          WritelnWarning('Renaming subcomponent (%s.%s) is not allowed. Subcomponents cannot be accessed by their names using TCastleView.DesignedComponent.', [
            Sel.Owner.ClassName,
            Sel.Name
          ]);
        end else
        begin
          { This never happens now, as RenamePossible for now only blocks editing
            name of subcomponents. }
          WritelnWarning('Renaming %s is not allowed.', [
            Sel.Name
          ]);
        end;
        Exit;
      end;

      { Without this check, one could change Sel.Name to empty ('').
        Although TComponent.SetName checks that it's a valid Pascal identifier already,
        but it also explicitly allows to set Name = ''.
        Object inspector has special code to secure from empty Name
        (in TComponentNamePropertyEditor.SetValue), so we need a similar check here. }
      if not IsValidIdent(Node.Text) then
      begin
        ErrorBox(Format(oisComponentNameIsNotAValidIdentifier, [Node.Text]));
        Exit;
      end;

      UndoComment := 'Rename ' + Sel.Name + ' into ' + Node.Text;

      try
        Sel.Name := Node.Text;
      except
        { We capture exception and change into ErrorBox,
          otherwise tree view in LCL GTK2 may end up showing a weird content
          after doing "Node.Text := TreeNodeCaption(Sel)" below
          (blank, with size of component name) and sometimes hang.
          Explicitly catching and showing the error by ErrorBox workarounds it. }
        on E: EComponentError do
        begin
          ErrorBox(E.Message);
          Exit;
        end;
      end;

      ModifiedOutsideObjectInspector(UndoComment, ucHigh); // It'd be good if we set "ItemIndex" to index of "name" field, but there doesn't seem to be an easy way to
    end;
  finally
    { This method must set Node.Text, to cleanup after ControlsTreeEditing + user editing.
      - If the name was correct, then "Sel.Name := " goes without exception,
        and we want to show new name + class name.
      - If the name was not correct, then "Sel.Name := " raises exception,
        and we want to show old name + class name. }
    Node.Text := TreeNodeCaption(Sel);
  end;
end;

function TDesignFrame.ControlsTreeAllowDrag(const SrcComponent: TComponent; const Dst: TTreeNode): Boolean;
begin
  Result := not (
    { Do not allow to drag-and-drop from ControlsTree to ControlsTree when:

      - special tree items "Behaviors" or "Non-Visual Components"
        ( https://github.com/castle-engine/castle-engine/issues/520 )
      - root component
      - subcomponents (like TCastleScrollView.ScrollArea),
      - temporary transforms
    }
    (SrcComponent = nil) or
    (SrcComponent = DesignRoot) or
    (csSubComponent in SrcComponent.ComponentStyle) or
    (SrcComponent is TCastleToolTransform)
  );
end;

function TDesignFrame.ControlsTreeAllowDrag(const Src, Dst: TTreeNode): Boolean;
var
  SrcComponent: TComponent;
begin
  Result := (Src <> nil) and (Dst <> nil) and (Src <> Dst);
  if Result then
  begin
    SrcComponent := TObject(Src.Data) as TComponent;
    Result := ControlsTreeAllowDrag(SrcComponent, Dst);
  end;
end;

function TDesignFrame.ControlsTreeAllowDrag(const SrcComponents: TComponentList; const Dst: TTreeNode): Boolean;
var
  C: TComponent;
begin
  for C in SrcComponents do
    if not ControlsTreeAllowDrag(C, Dst) then
      Exit(false);
  Result := true;
end;

procedure TDesignFrame.FrameAnchorsChange(Sender: TObject);
var
  UI: TCastleUserInterface;
  OldRect: TFloatRectangle;
begin
  UI := SelectedUserInterface;
  if UI <> nil then
  begin
    OldRect := UI.RenderRectWithBorder;

    UI.HorizontalAnchorSelf := SelfAnchorsFrame.HorizontalAnchor;
    UI.VerticalAnchorSelf := SelfAnchorsFrame.VerticalAnchor;
    if CheckParentSelfAnchorsEqual.Checked then
    begin
      UI.HorizontalAnchorParent := UI.HorizontalAnchorSelf;
      UI.VerticalAnchorParent := UI.VerticalAnchorSelf;
      // keep invisible ParentAnchorsFrame synchronized
      ParentAnchorsFrame.HorizontalAnchor := UI.HorizontalAnchorParent;
      ParentAnchorsFrame.VerticalAnchor := UI.VerticalAnchorParent;
    end else
    begin
      UI.HorizontalAnchorParent := ParentAnchorsFrame.HorizontalAnchor;
      UI.VerticalAnchorParent := ParentAnchorsFrame.VerticalAnchor;
    end;

    AdjustUserInterfaceAnchorsToKeepRect(UI, OldRect);
  end;
end;

procedure TDesignFrame.AdjustUserInterfaceAnchorsToKeepRect(
  const UI: TCastleUserInterface; const RenderRectBeforeChange: TFloatRectangle);
var
  NewRect: TFloatRectangle;
begin
  // adjust anchors, to preserve previous position
  NewRect := UI.RenderRectWithBorder;
  if NewRect.IsEmpty or RenderRectBeforeChange.IsEmpty then
  begin
    { Empty rectangle(s) may happen e.g. if control is empty,
      e.g. TCastleLabel.Caption = ''.
      To implement AdjustUserInterfaceAnchorsToKeepRect perfectly for this case,
      we'd need TCastleUserInterface method like GlobalTranslationEvenIfEmpty,
      but it would be a burden to implement it just for this special case.

      It seems that not doing anythign is just valid in this case.
      At least, user can choose various anchors, and clicking back on original
      anchor will (intuitively) restore the control back to where it was.

      Note: Resetting "UI.Translation := TVector2.Zero"
      wasn't intuitive, see https://github.com/castle-engine/castle-engine/issues/422 .
      It would reset the control position when it's not expected.
    }
  end else
  begin
    UI.Translation := UI.Translation + Vector2(
      (RenderRectBeforeChange.Left   - NewRect.Left) / UI.UIScale,
      (RenderRectBeforeChange.Bottom - NewRect.Bottom) / UI.UIScale);
  end;

  ModifiedOutsideObjectInspector('', ucLow);
end;

procedure TDesignFrame.ControlsTreeEndDrag(Sender, Target: TObject; X,
  Y: Integer);
begin
  ControlsTreeNodeUnderMouse := nil;
  ControlsTree.Invalidate; // force custom-drawn look redraw
end;

function TDesignFrame.RenamePossible(const C: TComponent): Boolean;
begin
  { Do not allow renaming subcomponents.
    It is confusing, since their names live in different namespace
    (e.g. Items owned by TCastleViewport), and should not really be used
    to access them. }
  Result := C.Owner = DesignOwner;
end;

function TDesignFrame.RenameSelectedPossible: Boolean;
begin
  { Notes:

    - We do not check "GetSelectedComponent <> nil",
      as a component may also be selected indirectly by selecting
      special tree items "Behaviors" or "Non-Visual Components" underneath.
      For rename, it has to be selected directly.

    - We do not check "ControlsTree.SelectionCount > 0" or "ControlsTree.Selected <> nil".

    We rely on ControlsTreeOneSelected which is also used by rename operation.
    Currently it underneath checks "ControlsTree.SelectionCount = 1".
  }
  Result :=
    (ControlsTreeOneSelected <> nil) and
    (ControlsTreeOneSelected.Data <> nil) and
    RenamePossible(TComponent(ControlsTreeOneSelected.Data));
end;

procedure TDesignFrame.RenameSelectedItem;
begin
  if MaximizePreview then // cannot focus edit control when PanelLeft invisible
    Exit;

  if RenameSelectedPossible then
    ControlsTreeOneSelected.EditText;
end;

procedure TDesignFrame.ControlsTreeDragDrop(Sender, Source: TObject; X,
  Y: Integer);

  { Preserve UI or TCastleTransform transformation when changing parent. }
  function PreserveTransformation: Boolean;
  begin
    Result := not (ssCtrl in GetKeyShiftState);
  end;

  procedure MoveOnlyTreeNodes(
    const SrcComponent, DstComponent: TComponent); forward;

  { Does Parent contains PotentialChild, searching recursively.
    It checks is Parent equal PotentialChild,
    and searches Parent's children,
    and Parent's children's children etc.

    Uses ControlsTree hierarchy knowledge, so it accounts
    for all visible in the hierarchy relationships,
    e.g. non-visual components may be parents and children of each other,
    TCastleUserInterface may be parent of TCastleTransform through
    TCastleViewport.Items etc. }
  function ContainsRecursive(const Parent, PotentialChild: TComponent): Boolean;
  var
    ParentNode, PotentialChildNode: TTreeNode;
  begin
    ParentNode := TreeNodeMap[Parent];
    PotentialChildNode := TreeNodeMap[PotentialChild];

    while PotentialChildNode <> nil do
    begin
      if PotentialChildNode = ParentNode then
        Exit(true);
      PotentialChildNode := PotentialChildNode.Parent;
    end;

    Result := false;
  end;

  { Move Src (TCastleUserInterface)
    before/after/into Dst (another TCastleUserInterface). }
  procedure MoveUserInterface(const Src, Dst: TCastleUserInterface);
  var
    Index: Integer;
    OldRect: TFloatRectangle;
  begin
    OldRect := Src.RenderRectWithBorder;

    case ControlsTreeNodeUnderMouseSide of
      tnsInside:
        begin
          if not ContainsRecursive(Src, Dst) then
          begin
            if Src.Parent <> nil then
              Src.Parent.RemoveControl(Src);
            Dst.InsertFront(Src);
            if PreserveTransformation then
              AdjustUserInterfaceAnchorsToKeepRect(Src, OldRect);
            MoveOnlyTreeNodes(Src, Dst);
          end;
        end;
      tnsBottom, tnsTop:
        begin
          if (Dst.Parent <> nil) and
             not ContainsRecursive(Src, Dst.Parent) then
          begin
            if Src.Parent <> nil then
              Src.Parent.RemoveControl(Src);
            Index := Dst.Parent.IndexOfControl(Dst);
            Assert(Index <> -1);
            if ControlsTreeNodeUnderMouseSide = tnsBottom then
              Inc(Index);
            Dst.Parent.InsertControl(Index, Src);
            if PreserveTransformation then
              AdjustUserInterfaceAnchorsToKeepRect(Src, OldRect);
            MoveOnlyTreeNodes(Src, Dst);
          end;
        end;
      {$ifndef COMPILER_CASE_ANALYSIS}
      else raise EInternalError.Create('ControlsTreeDragDrop:ControlsTreeNodeUnderMouseSide?');
      {$endif}
    end;
    ValidateHierarchy;
  end;

  { Move Src (TCastleTransform)
    before/after/into Dst (another TCastleTransform). }
  procedure MoveTransform(const Src, Dst: TCastleTransform);
  var
    Index: Integer;
    FinalPreserveTransformation: Boolean;
    WorldPos, WorldDir, WorldUp: TVector3;
  begin
    FinalPreserveTransformation := PreserveTransformation and
      Src.HasWorldTransform and
      { Do it only when scale is identity, otherwise GetWorldView/SetWorldView would
        not preserve scale. }
      TVector3.Equals(ScaleFromMatrix(Src.WorldTransform), NoScale) and
      Dst.HasWorldTransform and
      TVector3.Equals(ScaleFromMatrix(Dst.WorldTransform), NoScale);
    if FinalPreserveTransformation then
      Src.GetWorldView(WorldPos, WorldDir, WorldUp);

    case ControlsTreeNodeUnderMouseSide of
      tnsInside:
        begin
          if not ContainsRecursive(Src, Dst) then
          begin
            if Src.Parent <> nil then
              Src.Parent.Remove(Src);
            Dst.Add(Src);
            if FinalPreserveTransformation then
              Src.SetWorldView(WorldPos, WorldDir, WorldUp);
            MoveOnlyTreeNodes(Src, Dst);
          end;
        end;
      tnsBottom, tnsTop:
        begin
          if (Dst.Parent <> nil) and
             not ContainsRecursive(Src, Dst.Parent) then
          begin
            if Src.Parent <> nil then
              Src.Parent.Remove(Src);
            Index := Dst.Parent.List.IndexOf(Dst);
            Assert(Index <> -1);
            if ControlsTreeNodeUnderMouseSide = tnsBottom then
              Inc(Index);
            Dst.Parent.Insert(Index, Src);
            if FinalPreserveTransformation then
              Src.SetWorldView(WorldPos, WorldDir, WorldUp);
            MoveOnlyTreeNodes(Src, Dst);
          end;
        end;
      {$ifndef COMPILER_CASE_ANALYSIS}
      else raise EInternalError.Create('ControlsTreeDragDrop:ControlsTreeNodeUnderMouseSide?');
      {$endif}
    end;
    ValidateHierarchy;
  end;

  { Move Src (TCastleBehavior) into a Dst (TCastleTransform). }
  procedure MoveBehaviorToTransform(const Src: TCastleBehavior; const Dst: TCastleTransform);
  begin
    case ControlsTreeNodeUnderMouseSide of
      tnsInside:
        begin
          Src.Parent.RemoveBehavior(Src);
          Dst.AddBehavior(Src);
          if (Src is TCastleCollider) and FShowColliders then
            UpdateColliders;
          UpdateDesign;
        end;
    end;
  end;

  { Move Src (TCastleBehavior)
    before/after Dst (another TCastleBehavior). }
  procedure MoveBehavior(const Src: TCastleBehavior; const Dst: TCastleBehavior);
  var
    Index: Integer;
    OldParent, DstParent: TCastleTransform;
  begin
    case ControlsTreeNodeUnderMouseSide of
      tnsBottom, tnsTop:
        begin
          OldParent := Src.Parent;
          DstParent := Dst.Parent;
          if (DstParent <> nil) and (Src <> Dst) then
          begin
            if OldParent <> nil then
              OldParent.RemoveBehavior(Src);
            // Access the index of dst
            Index := DstParent.BehaviorIndex(Dst);
            Assert(Index <> -1);
            if ControlsTreeNodeUnderMouseSide = tnsBottom then
              Inc(Index);
            DstParent.InsertBehavior(Index, Src);
            if (OldParent <> DstParent) and (Src is TCastleCollider) and FShowColliders then
              UpdateColliders;
            if (OldParent <> nil) and (OldParent.BehaviorsCount > 0) then
            begin
              MoveOnlyTreeNodes(Src, Dst);
              ValidateHierarchy;
            end else
              UpdateDesign;
          end;
        end;
    end;
  end;

  procedure MoveNonVisual(
    const Src: TComponent;
    const Dst: TCastleComponent);
  var
    SrcParentComponent: TCastleComponent;
    SrcNode, DstNode, DstNonVisualNode: TTreeNode;
  begin
    SrcParentComponent := NonVisualComponentParent(Src);
    case ControlsTreeNodeUnderMouseSide of
      tnsInside:
        if (SrcParentComponent <> nil) and (SrcParentComponent <> Dst) then
        begin
          SrcParentComponent.RemoveNonVisualComponent(Src);
          Dst.AddNonVisualComponent(Src);
          DstNonVisualNode := nil;
          if FShowNonVisualComponents and TreeNodeMap.TryGetValue(Dst, DstNode) and
             (DstNode.Count > 0) and (DstNode[0].Data = nil) and
             (DstNode[0].Text = 'Non-Visual Components') then
            DstNonVisualNode := DstNode[0];
          if (DstNonVisualNode <> nil) and
             (SrcParentComponent.NonVisualComponentsCount > 0) and
             TreeNodeMap.TryGetValue(Src, SrcNode) then
          begin
            SrcNode.MoveTo(DstNonVisualNode, naAddChild);
            ValidateHierarchy;
          end else
            UpdateDesign;
        end;
      else ;
    end;
  end;

  function ViewportItemsNode(const Viewport: TCastleViewport;
    const ViewportTreeNode: TTreeNode): TTreeNode;
  var
    I: Integer;
  begin
    Assert(TObject(ViewportTreeNode.Data) = Viewport);
    Assert(ViewportTreeNode.Data <> nil);
    Assert(TObject(ViewportTreeNode.Data) is TCastleViewport);

    for I := 0 to ViewportTreeNode.Count - 1 do
      if TObject(ViewportTreeNode[I].Data) = Viewport.Items then
        Exit(ViewportTreeNode[I]);
    raise EInternalError.CreateFmt('No tree node for viewport Items (TCastleTransform) found: %s %s', [
      Viewport.Name,
      Viewport.ClassName
    ]);
  end;

  { Move only the nodes in TTreeView, and update their captions.
    Assumes the move is possible. }
  procedure MoveOnlyTreeNodes(
    const SrcComponent, DstComponent: TComponent);
  var
    Src, Dst: TTreeNode;
  begin
    Src := TreeNodeMap[SrcComponent];
    Dst := TreeNodeMap[DstComponent];
    case ControlsTreeNodeUnderMouseSide of
      tnsInside:
        begin
          { Special treatment when inserting UI into TCastleViewport,
            testcase: try to drag some UI into TCastleViewport (with tnsInside),
            it should be added right before "Items" node. }
          if (DstComponent is TCastleViewport) and
             (SrcComponent is TCastleUserInterface) then
            Src.MoveTo(ViewportItemsNode(TCastleViewport(DstComponent), Dst), naInsert)
          else
            Src.MoveTo(Dst, naAddChild);
        end;
      tnsBottom:
        begin
          Src.MoveTo(Dst, naInsertBehind);
        end;
      tnsTop:
        begin
          Src.MoveTo(Dst, naInsert);
        end;
    end;
  end;

  { Returns @true if List contains some parent of C (but not exactly C). }
  function ListIncludesParent(const C: TComponent; const List: TComponentList): Boolean;
  var
    ListItem: TComponent;
  begin
    for ListItem in List do
      if C <> ListItem then
        if ContainsRecursive(ListItem, C) then
          Exit(true);
    Result := false;
  end;

  { Handle drag-and-drop from and to ControlsTree, i.e. dragging within
    the hierarchy tree. }
  procedure DragAndDropFromControlsTree;
  var
    Dst: TTreeNode;
    SrcComponent, DstComponent: TComponent;
    SrcComponents: TComponentList;
    IgnoredSrcComponentsCount: Integer;
  begin
    // get destination of drag-and-drop
    Dst := ControlsTreeNodeUnderMouse;
    DstComponent := TComponent(Dst.Data);

    // get and check source of drag-and-drop
    GetSelected(SrcComponents, IgnoredSrcComponentsCount, false);
    if SrcComponents <> nil then
    try
      for SrcComponent in SrcComponents do
      begin
        { Do not process components when their parent is also already on the list. }
        if not ListIncludesParent(SrcComponent, SrcComponents) then
          { Checking again ControlsTreeAllowDrag is somewhat paranoid:
            ControlsTreeDragOver should have checked it already. }
          if ControlsTreeAllowDrag(SrcComponent, Dst) then
          begin
            if (SrcComponent is TCastleUserInterface) and
               (DstComponent is TCastleUserInterface) then
            begin
              MoveUserInterface(
                TCastleUserInterface(SrcComponent),
                TCastleUserInterface(DstComponent));
            end else
            if (SrcComponent is TCastleTransform) and
               (DstComponent is TCastleTransform) then
            begin
              MoveTransform(
                TCastleTransform(SrcComponent),
                TCastleTransform(DstComponent));
            end else
            if (SrcComponent is TCastleBehavior) and
               (DstComponent is TCastleTransform) then
            begin
              MoveBehaviorToTransform(
                TCastleBehavior(SrcComponent),
                TCastleTransform(DstComponent));
            end else
            if (SrcComponent is TCastleBehavior) and
               (DstComponent is TCastleBehavior) then
            begin
              MoveBehavior(
                TCastleBehavior(SrcComponent),
                TCastleBehavior(DstComponent));
            end else
            if (not ( (SrcComponent is TCastleBehavior) or
                      (SrcComponent is TCastleTransform) or
                      (SrcComponent is TCastleUserInterface) ) ) and
               (DstComponent is TCastleComponent) then
            begin
              MoveNonVisual(
                SrcComponent,
                TCastleComponent(DstComponent));
            end;
          end;
      end;

      { Select the SrcComponents.

        This is necessary:

        - If our movement used TTreeNode.MoveTo and not UpdateDesign.
          I.e. it updated ControlsTree smartly, no need to build.

          In that case TTreeView.Selected property value
          is changed to nil but in TTreeNode.Selected stays true.
          This results in inconsistent state.

          Possibly this reason is outdated:
          our code doesn't use use TTreeView.Selected ever now.
          See ControlsTreeOneSelected.

        - If our movement used UpdateDesign.

          Then selection was lost, we recover it.
      }
      SetSelected(SrcComponents);

      ModifiedOutsideObjectInspector(Format('Drag and drop %d components', [
        SrcComponents.Count
      ]), ucHigh);
    finally FreeAndNil(SrcComponents) end;
  end;

  procedure DragAndDropFromShellListView(const Source: TCastleShellListView);
  var
    TargetParent: TComponent;
  begin
    ControlsTreeNodeUnderMouse := nil;
    ControlsTree.Invalidate;
    TargetParent := ShellListTargetParent(Source, ControlsTree.GetNodeAt(X, Y));
    if (TargetParent <> nil) and (ShellListComponentClass(Source, TargetParent) <> nil) then
      ShellListAddComponent(Source, TargetParent)
    else
      WarningBox('Select or hover over a compatible parent component in the Hierarchy (such as TCastleViewport.Items or a TCastleTransform for 3D assets, or a TCastleUserInterface for 2D assets) to drop this file.');
  end;

begin
  if Source = ControlsTree then
    DragAndDropFromControlsTree
  else
  if Source is TCastleShellListView then
    DragAndDropFromShellListView(TCastleShellListView(Source));
end;

{$ifdef LCLCocoa}
type
  { Expose protected property of TCustomTreeView. }
  TTreeViewExposed = class(TCustomTreeView)
  public
    { Tree node that is being edited now, or @nil if none.
      This makes public a property protected in TCustomTreeView. }
    property EditingItem;
  end;
{$endif LCLCocoa}

procedure TDesignFrame.ControlsTreeAdvancedCustomDrawItem(
  Sender: TCustomTreeView; Node: TTreeNode; State: TCustomDrawState;
  Stage: TCustomDrawStage; var PaintImages, DefaultDraw: Boolean);
var
  C: TCanvas;

  procedure DrawTreeNodeUnderMouse;
  const
    ColorOutline = clBlack;
    ColorDecoration = clGray;
  var
    NodeRect, R: TRect;
  begin
    NodeRect := Node.DisplayRect(false);

    { We can't draw it in cdPrePaint, as after csPrePaint
      the node rectangle is cleared anyway.
      And we can't draw it in any cdXxxErase, which are not implemented
      in LCL (2.1.0). }
    C.Pen.Color := ColorOutline;
    C.Pen.Style := psDot;
    C.Brush.Style := bsClear;
    C.Rectangle(NodeRect);

    if ControlsTreeNodeUnderMouseSide = tnsInside then
    begin
      R := NodeRect.SplitRect(srRight, NodeRect.Height);
      R.Inflate(-5, -5);
      C.Brush.Color := ColorDecoration;
      C.Brush.Style := bsSolid;
      C.Pen.Color := ColorOutline;
      C.Pen.Style := psSolid;
      //C.FillRect(R);
      C.Polygon([
        Point(R.Left , R.Top),
        Point(R.Right, R.CenterPoint.Y),
        Point(R.Left , R.Bottom)
      ]);
    end else
    begin
      if ControlsTreeNodeUnderMouseSide = tnsTop then
        R := NodeRect.SplitRect(srTop, 0.1)
      else
        R := NodeRect.SplitRect(srBottom, 0.1);
      R.Left := R.Left + ((Node.Level + 1)* ControlsTree.Indent);

      C.Brush.Color := ColorDecoration;
      C.Brush.Style := bsSolid;
      C.FillRect(R);
    end;
  end;

  procedure DrawTreeNodeClassName(const NodeObj: TObject);
  var
    TextRect: TRect;
    Suffix: String;
    IsHidden, IsLocked, IsFilterMatch: Boolean;
  begin
    {$ifdef LCLCocoa}
    { On Cocoa, this is fired even when editing given Node, but we should not
      draw the class name of the edited node (as it visually collides
      with the edit box, being underneath the typed text). }
    if Node = TTreeViewExposed(ControlsTree).EditingItem then
      Exit;
    {$endif LCLCocoa}

    IsHidden := ((NodeObj is TCastleTransform) and (not TCastleTransform(NodeObj).Exists)) or
                ((NodeObj is TCastleUserInterface) and (not TCastleUserInterface(NodeObj).Exists));
    IsLocked := (NodeObj is TComponent) and (FLockedComponents <> nil) and
                (FLockedComponents.IndexOf(TComponent(NodeObj)) <> -1);
    IsFilterMatch := FindActive and (Trim(EditFindInHierarchy.Text) <> '') and
                     (NodeObj is TComponent) and NodeMatchesHierarchyFilter(TComponent(NodeObj));

    Suffix := ' (' + NodeObj.ClassName + ')';
    if (NodeObj is TComponent) and IsComponentFavorite(TComponent(NodeObj)) then
      Suffix := Suffix + ' [★]';
    if NodeObj is TComponent then
      case GetComponentColorTag(TComponent(NodeObj)) of
        1: Suffix := Suffix + ' [●Red]';
        2: Suffix := Suffix + ' [●Green]';
        3: Suffix := Suffix + ' [●Blue]';
        4: Suffix := Suffix + ' [●Yellow]';
        5: Suffix := Suffix + ' [●Purple]';
      end;
    if IsHidden then
      Suffix := Suffix + ' [Hidden]';
    if IsLocked then
      Suffix := Suffix + ' [Locked]';
    if NodeObj is TComponent then
    begin
      if GetComponentNote(TComponent(NodeObj)) <> '' then
        Suffix := Suffix + ' [#' + GetComponentNote(TComponent(NodeObj)) + ']'
      else if (NodeObj is TCastleTransform) and
              TCastleTransformManipulate.IsScatterInstancePinned(TCastleTransform(NodeObj)) then
        Suffix := Suffix + ' [Pinned]'
      else if (NodeObj is TCastleTransform) and
              (TCastleTransform(NodeObj).FindBehavior(TCastleStylizedShaderBehavior) <> nil) then
        Suffix := Suffix + ' [NPR]'
      else if NodeObj is TCastleDesignAnnotation then
        Suffix := Suffix + ' ' + TCastleDesignAnnotation(NodeObj).PinSummaryBadge
      else if NodeObj is TCastleDesignAnnotationUi then
        Suffix := Suffix + ' ' + TCastleDesignAnnotationUi(NodeObj).PinSummaryBadge
      else if (NodeObj is TComponent) and
              (TPrefabOverrideManager.ActiveOverrideCount(TComponent(NodeObj)) > 0) then
        Suffix := Suffix + Format(' [Overrides:%d]',
          [TPrefabOverrideManager.ActiveOverrideCount(TComponent(NodeObj))])
      else if NodeObj is TCastleStreamingZone then
        Suffix := Suffix + ' ' + TCastleStreamingZone(NodeObj).ZoneSummaryBadge
      else if NodeObj is TCastleSequencePlayer then
        Suffix := Suffix + ' ' + TCastleSequencePlayer(NodeObj).SequenceSummaryBadge
      else if NodeObj is TCastleStateGraphBehavior then
        Suffix := Suffix + ' ' + TCastleStateGraphBehavior(NodeObj).GraphSummaryBadge
      else if NodeObj is TCastleParticleEmitter then
        Suffix := Suffix + ' ' + TCastleParticleEmitter(NodeObj).EmitterSummaryBadge
      else if NodeObj is TCastleWaypointNode then
        Suffix := Suffix + ' ' + TCastleWaypointNode(NodeObj).WaypointSummaryBadge
      else if NodeObj is TCastleNavGrid then
        Suffix := Suffix + ' ' + TCastleNavGrid(NodeObj).NavGridSummaryBadge
      else if NodeObj is TCastlePatrolAgentBehavior then
        Suffix := Suffix + ' ' + TCastlePatrolAgentBehavior(NodeObj).AgentSummaryBadge
      else if NodeObj is TCastleAudioBusMixer then
        Suffix := Suffix + ' ' + TCastleAudioBusMixer(NodeObj).MixerSummaryBadge
      else if NodeObj is TCastleAudioZone then
        Suffix := Suffix + ' ' + TCastleAudioZone(NodeObj).ZoneSummaryBadge
      else if NodeObj is TCastleAudioBusRouterBehavior then
        Suffix := Suffix + ' ' + TCastleAudioBusRouterBehavior(NodeObj).RouterSummaryBadge
      else if NodeObj is TCastlePostProcessVolume then
        Suffix := Suffix + ' ' + TCastlePostProcessVolume(NodeObj).VolumeSummaryBadge
      else if NodeObj is TCastlePostProcessStack then
        Suffix := Suffix + ' ' + TCastlePostProcessStack(NodeObj).StackSummaryBadge
      else if NodeObj is TCastleLocalizationManager then
        Suffix := Suffix + ' ' + TCastleLocalizationManager(NodeObj).LocalizationSummaryBadge
      else if NodeObj is TCastleLocalizedBehavior then
        Suffix := Suffix + ' ' + TCastleLocalizedBehavior(NodeObj).LocalizedSummaryBadge
      else if NodeObj is TCastleVariantSetManager then
        Suffix := Suffix + ' ' + TCastleVariantSetManager(NodeObj).VariantManagerSummaryBadge
      else if NodeObj is TCastleSplinePath then
        Suffix := Suffix + ' ' + TCastleSplinePath(NodeObj).SplineSummaryBadge
      else if NodeObj is TCastleSplineFollowerBehavior then
        Suffix := Suffix + ' ' + TCastleSplineFollowerBehavior(NodeObj).FollowerSummaryBadge
      else if NodeObj is TCastleDecalProjector then
        Suffix := Suffix + ' ' + TCastleDecalProjector(NodeObj).DecalSummaryBadge
      else if NodeObj is TCastleTimeOfDayWeather then
        Suffix := Suffix + ' ' + TCastleTimeOfDayWeather(NodeObj).TimeOfDaySummaryBadge
      else if NodeObj is TCastleDataTable then
        Suffix := Suffix + ' ' + TCastleDataTable(NodeObj).DataTableSummaryBadge
      else if NodeObj is TCastleGameplayTagBehavior then
        Suffix := Suffix + ' ' + TCastleGameplayTagBehavior(NodeObj).TagSummaryBadge
      else if NodeObj is TCastleSnapSocket then
        Suffix := Suffix + ' ' + TCastleSnapSocket(NodeObj).SocketSummaryBadge
      else if NodeObj is TCastleModularPieceBehavior then
        Suffix := Suffix + ' ' + TCastleModularPieceBehavior(NodeObj).PieceSummaryBadge
      else if NodeObj is TCastleDialogueTree then
        Suffix := Suffix + ' ' + TCastleDialogueTree(NodeObj).DialogueSummaryBadge
      else if NodeObj is TCastleQuestTracker then
        Suffix := Suffix + ' ' + TCastleQuestTracker(NodeObj).QuestSummaryBadge
      else if NodeObj is TCastleNpcDialogueBehavior then
        Suffix := Suffix + ' ' + TCastleNpcDialogueBehavior(NodeObj).NpcDialogueBadge
      else if NodeObj is TCastleFoliageBiomeVolume then
        Suffix := Suffix + ' ' + TCastleFoliageBiomeVolume(NodeObj).BiomeSummaryBadge
      else if NodeObj is TCastleFoliageExclusionVolume then
        Suffix := Suffix + ' ' + TCastleFoliageExclusionVolume(NodeObj).ExclusionSummaryBadge
      else if NodeObj is TCastleLodProxyBehavior then
        Suffix := Suffix + ' ' + TCastleLodProxyBehavior(NodeObj).LodSummaryBadge
      else if NodeObj is TCastleTwoBoneIkBehavior then
        Suffix := Suffix + ' ' + TCastleTwoBoneIkBehavior(NodeObj).IkSummaryBadge
      else if NodeObj is TCastleLookAtConstraintBehavior then
        Suffix := Suffix + ' ' + TCastleLookAtConstraintBehavior(NodeObj).LookAtSummaryBadge
      else if NodeObj is TCastleDestructibleBehavior then
        Suffix := Suffix + ' ' + TCastleDestructibleBehavior(NodeObj).DestructibleSummaryBadge
      else if NodeObj is TCastleScalabilityManager then
        Suffix := Suffix + ' ' + TCastleScalabilityManager(NodeObj).ScalabilitySummaryBadge
      else if NodeObj is TCastleMaterialGraph then
        Suffix := Suffix + ' ' + TCastleMaterialGraph(NodeObj).GraphSummaryBadge
      else if NodeObj is TCastleMaterialGraphBehavior then
        Suffix := Suffix + ' ' + TCastleMaterialGraphBehavior(NodeObj).BehaviorSummaryBadge
      else if NodeObj is TCastleWaterVolume then
        Suffix := Suffix + ' ' + TCastleWaterVolume(NodeObj).WaterSummaryBadge
      else if NodeObj is TCastleBuoyancyBehavior then
        Suffix := Suffix + ' ' + TCastleBuoyancyBehavior(NodeObj).BuoyancySummaryBadge
      else if NodeObj is TCastleCsgModeler then
        Suffix := Suffix + ' ' + TCastleCsgModeler(NodeObj).CsgSummaryBadge
      else if NodeObj is TCastleAbilitySystemBehavior then
        Suffix := Suffix + ' ' + TCastleAbilitySystemBehavior(NodeObj).GasSummaryBadge
      else if NodeObj is TCastleInputMapManager then
        Suffix := Suffix + ' ' + TCastleInputMapManager(NodeObj).InputSummaryBadge
      else if NodeObj is TCastleVirtualCamera then
        Suffix := Suffix + ' ' + TCastleVirtualCamera(NodeObj).VCamSummaryBadge
      else if NodeObj is TCastleVirtualCameraBrain then
        Suffix := Suffix + ' ' + TCastleVirtualCameraBrain(NodeObj).BrainSummaryBadge
      else if NodeObj is TCastleClothSurface then
        Suffix := Suffix + ' ' + TCastleClothSurface(NodeObj).ClothSummaryBadge
      else if NodeObj is TCastleVerletRope then
        Suffix := Suffix + ' ' + TCastleVerletRope(NodeObj).RopeSummaryBadge
      else if NodeObj is TCastleSmartObject then
        Suffix := Suffix + ' ' + TCastleSmartObject(NodeObj).SmartObjectSummaryBadge
      else if NodeObj is TCastleUtilityAiBehavior then
        Suffix := Suffix + ' ' + TCastleUtilityAiBehavior(NodeObj).UtilitySummaryBadge
      else if NodeObj is TCastleSaveSlotManager then
        Suffix := Suffix + ' ' + TCastleSaveSlotManager(NodeObj).SaveSummaryBadge
      else if NodeObj is TCastleReplayRecorder then
        Suffix := Suffix + ' ' + TCastleReplayRecorder(NodeObj).ReplaySummaryBadge
      else if NodeObj is TCastleWheeledVehicle then
        Suffix := Suffix + ' ' + TCastleWheeledVehicle(NodeObj).VehicleSummaryBadge
      else if NodeObj is TCastleBlendSpace2DBehavior then
        Suffix := Suffix + ' ' + TCastleBlendSpace2DBehavior(NodeObj).BlendSummaryBadge
      else if NodeObj is TCastleAnimMontageBehavior then
        Suffix := Suffix + ' ' + TCastleAnimMontageBehavior(NodeObj).MontageSummaryBadge
      else if NodeObj is TCastleEqsQueryBehavior then
        Suffix := Suffix + ' ' + TCastleEqsQueryBehavior(NodeObj).EqsSummaryBadge
      else if NodeObj is TCastleInventoryBehavior then
        Suffix := Suffix + ' ' + TCastleInventoryBehavior(NodeObj).InventorySummaryBadge
      else if NodeObj is TCastleLootTable then
        Suffix := Suffix + ' ' + TCastleLootTable(NodeObj).LootSummaryBadge
      else if NodeObj is TCastleReplicatedBehavior then
        Suffix := Suffix + ' ' + TCastleReplicatedBehavior(NodeObj).ReplicatedSummaryBadge
      else if NodeObj is TCastleNetReplicationManager then
        Suffix := Suffix + ' ' + TCastleNetReplicationManager(NodeObj).NetManagerSummaryBadge
      else if NodeObj is TCastleMetaSoundSynth then
        Suffix := Suffix + ' ' + TCastleMetaSoundSynth(NodeObj).SynthSummaryBadge
      else if NodeObj is TCastleFootstepSurfaceBehavior then
        Suffix := Suffix + ' ' + TCastleFootstepSurfaceBehavior(NodeObj).FootstepSummaryBadge
      else if NodeObj is TCastleMusicStemDirector then
        Suffix := Suffix + ' ' + TCastleMusicStemDirector(NodeObj).MusicSummaryBadge
      else if NodeObj is TCastleAutoTilemap then
        Suffix := Suffix + ' ' + TCastleAutoTilemap(NodeObj).TilemapSummaryBadge
      else if NodeObj is TCastleFlipbook2D then
        Suffix := Suffix + ' ' + TCastleFlipbook2D(NodeObj).FlipbookSummaryBadge
      else if NodeObj is TCastleVolumetricAtmosphere then
        Suffix := Suffix + ' ' + TCastleVolumetricAtmosphere(NodeObj).VolumetricSummaryBadge
      else if NodeObj is TCastleReflectionProbe then
        Suffix := Suffix + ' ' + TCastleReflectionProbe(NodeObj).ProbeSummaryBadge
      else if NodeObj is TCastleGeometryScriptMesh then
        Suffix := Suffix + ' ' + TCastleGeometryScriptMesh(NodeObj).GeoSummaryBadge
      else if NodeObj is TCastleLSystemBotanical then
        Suffix := Suffix + ' ' + TCastleLSystemBotanical(NodeObj).BotanicalSummaryBadge
      else if NodeObj is TCastlePoseSearchDatabase then
        Suffix := Suffix + ' ' + TCastlePoseSearchDatabase(NodeObj).DatabaseSummaryBadge
      else if NodeObj is TCastleMotionMatchingBehavior then
        Suffix := Suffix + ' ' + TCastleMotionMatchingBehavior(NodeObj).MotionSummaryBadge
      else if NodeObj is TCastleMassEntityManager then
        Suffix := Suffix + ' ' + TCastleMassEntityManager(NodeObj).SwarmSummaryBadge
      else if NodeObj is TCastleVoxelVolume then
        Suffix := Suffix + ' ' + TCastleVoxelVolume(NodeObj).VoxelSummaryBadge
      else if NodeObj is TCastleShallowFluidSurface then
        Suffix := Suffix + ' ' + TCastleShallowFluidSurface(NodeObj).FluidSummaryBadge
      else if NodeObj is TCastlePhysicalHitRagdollBehavior then
        Suffix := Suffix + ' ' + TCastlePhysicalHitRagdollBehavior(NodeObj).RagdollSummaryBadge
      else if NodeObj is TCastleCommonUiRouter then
        Suffix := Suffix + ' ' + TCastleCommonUiRouter(NodeObj).RouterSummaryBadge
      else if NodeObj is TCastleMvvmBinder then
        Suffix := Suffix + ' ' + TCastleMvvmBinder(NodeObj).MvvmSummaryBadge
      else if NodeObj is TCastleHlodClusterManager then
        Suffix := Suffix + ' ' + TCastleHlodClusterManager(NodeObj).HlodSummaryBadge
      else if NodeObj is TCastleRibbonTrail then
        Suffix := Suffix + ' ' + TCastleRibbonTrail(NodeObj).RibbonSummaryBadge
      else if NodeObj is TCastleLightningBeam then
        Suffix := Suffix + ' ' + TCastleLightningBeam(NodeObj).LightningSummaryBadge
      else if NodeObj is TCastlePcgSettlement then
        Suffix := Suffix + ' ' + TCastlePcgSettlement(NodeObj).SettlementSummaryBadge
      else if NodeObj is TCastleStateTreeBehavior then
        Suffix := Suffix + ' ' + TCastleStateTreeBehavior(NodeObj).StateTreeSummaryBadge
      else if NodeObj is TCastleControlRigBehavior then
        Suffix := Suffix + ' ' + TCastleControlRigBehavior(NodeObj).ControlRigSummaryBadge
      else if NodeObj is TCastleSpringArm then
        Suffix := Suffix + ' ' + TCastleSpringArm(NodeObj).SpringArmSummaryBadge
      else if NodeObj is TCastleTerrainErosionBaker then
        Suffix := Suffix + ' ' + TCastleTerrainErosionBaker(NodeObj).ErosionSummaryBadge
      else if NodeObj is TCastleMegaLightsManager then
        Suffix := Suffix + ' ' + TCastleMegaLightsManager(NodeObj).MegaLightsSummaryBadge
      else if NodeObj is TCastleLightFunctionBehavior then
        Suffix := Suffix + ' ' + TCastleLightFunctionBehavior(NodeObj).LightFunctionSummaryBadge
      else if NodeObj is TCastleGameplayCueDirector then
        Suffix := Suffix + ' ' + TCastleGameplayCueDirector(NodeObj).GameplayCueSummaryBadge
      else if NodeObj is TCastleDataLayerManager then
        Suffix := Suffix + ' ' + TCastleDataLayerManager(NodeObj).DataLayerSummaryBadge
      else if NodeObj is TCastleDataLayerTagBehavior then
        Suffix := Suffix + ' ' + TCastleDataLayerTagBehavior(NodeObj).DataLayerTagSummaryBadge
      else if NodeObj is TCastleJiggleBoneBehavior then
        Suffix := Suffix + ' ' + TCastleJiggleBoneBehavior(NodeObj).JiggleSummaryBadge
      else if NodeObj is TCastleSoundscapeDirector then
        Suffix := Suffix + ' ' + TCastleSoundscapeDirector(NodeObj).SoundscapeSummaryBadge
      else if NodeObj is TCastleChooserTable then
        Suffix := Suffix + ' ' + TCastleChooserTable(NodeObj).ChooserSummaryBadge
      else if NodeObj is TCastleGroomComponent then
        Suffix := Suffix + ' ' + TCastleGroomComponent(NodeObj).GroomSummaryBadge
      else if NodeObj is TCastleTraversalBehavior then
        Suffix := Suffix + ' ' + TCastleTraversalBehavior(NodeObj).TraversalSummaryBadge
      else if NodeObj is TCastleRuntimeVirtualTexture then
        Suffix := Suffix + ' ' + TCastleRuntimeVirtualTexture(NodeObj).RvtSummaryBadge
      else if NodeObj is TCastleMoverBehavior then
        Suffix := Suffix + ' ' + TCastleMoverBehavior(NodeObj).MoverSummaryBadge
      else if NodeObj is TCastleCameraRigRail then
        Suffix := Suffix + ' ' + TCastleCameraRigRail(NodeObj).RailSummaryBadge
      else if NodeObj is TCastleMeshletClusterer then
        Suffix := Suffix + ' ' + TCastleMeshletClusterer(NodeObj).MeshletSummaryBadge
      else if NodeObj is TCastleTetSoftBody then
        Suffix := Suffix + ' ' + TCastleTetSoftBody(NodeObj).TetSummaryBadge
      else if NodeObj is TCastleMassTrafficManager then
        Suffix := Suffix + ' ' + TCastleMassTrafficManager(NodeObj).TrafficSummaryBadge
      else if NodeObj is TCastleSurfaceGiGrid then
        Suffix := Suffix + ' ' + TCastleSurfaceGiGrid(NodeObj).GiSummaryBadge
      else if NodeObj is TCastleContextualAnimScene then
        Suffix := Suffix + ' ' + TCastleContextualAnimScene(NodeObj).ContextualSummaryBadge
      else if NodeObj is TCastleTargetingBehavior then
        Suffix := Suffix + ' ' + TCastleTargetingBehavior(NodeObj).TargetingSummaryBadge
      else if NodeObj is TCastleMutableCharacter then
        Suffix := Suffix + ' ' + TCastleMutableCharacter(NodeObj).MutableSummaryBadge
      else if NodeObj is TCastleRiverSpline then
        Suffix := Suffix + ' ' + TCastleRiverSpline(NodeObj).RiverSummaryBadge
      else if NodeObj is TCastleCameraOccluderFader then
        Suffix := Suffix + ' ' + TCastleCameraOccluderFader(NodeObj).OccluderSummaryBadge
      else if NodeObj is TCastleGameplayDebugger then
        Suffix := Suffix + ' ' + TCastleGameplayDebugger(NodeObj).DebuggerSummaryBadge
      else if NodeObj is TCastleWindFieldDirector then
        Suffix := Suffix + ' ' + TCastleWindFieldDirector(NodeObj).WindSummaryBadge
      else if NodeObj is TCastleAssetPreloadQueue then
        Suffix := Suffix + ' ' + TCastleAssetPreloadQueue(NodeObj).PreloadSummaryBadge
      else if NodeObj is TCastleSubstrateMaterial then
        Suffix := Suffix + ' ' + TCastleSubstrateMaterial(NodeObj).SubstrateSummaryBadge
      else if NodeObj is TCastleFireSpreadGrid then
        Suffix := Suffix + ' ' + TCastleFireSpreadGrid(NodeObj).FireSummaryBadge
      else if NodeObj is TCastleGameplayMessenger then
        Suffix := Suffix + ' ' + TCastleGameplayMessenger(NodeObj).MessengerSummaryBadge
      else if NodeObj is TCastleOctahedralImpostor then
        Suffix := Suffix + ' ' + TCastleOctahedralImpostor(NodeObj).ImpostorSummaryBadge
      else if NodeObj is TCastlePoseSnapshotTrail then
        Suffix := Suffix + ' ' + TCastlePoseSnapshotTrail(NodeObj).PoseSummaryBadge
      else if NodeObj is TCastleGravityField then
        Suffix := Suffix + ' ' + TCastleGravityField(NodeObj).GravitySummaryBadge
      else if NodeObj is TCastleCloudShadowProjector then
        Suffix := Suffix + ' ' + TCastleCloudShadowProjector(NodeObj).CloudSummaryBadge
      else if NodeObj is TCastleBallisticLauncher then
        Suffix := Suffix + ' ' + TCastleBallisticLauncher(NodeObj).BallisticSummaryBadge
      else if NodeObj is TCastleAcousticProbe then
        Suffix := Suffix + ' ' + TCastleAcousticProbe(NodeObj).AcousticSummaryBadge
      else if NodeObj is TCastleBlueprint then
        Suffix := Suffix + ' ' + TCastleBlueprint(NodeObj).BlueprintSummaryBadge
      else if NodeObj is TCastlePcgGraph then
        Suffix := Suffix + ' ' + TCastlePcgGraph(NodeObj).PcgSummaryBadge
      else if NodeObj is TCastleAnimBlueprint then
        Suffix := Suffix + ' ' + TCastleAnimBlueprint(NodeObj).AnimBlueprintSummaryBadge
      else if NodeObj is TCastleBehaviorTree then
        Suffix := Suffix + ' ' + TCastleBehaviorTree(NodeObj).BehaviorTreeSummaryBadge
      else if NodeObj is TCastleNiagaraSystem then
        Suffix := Suffix + ' ' + TCastleNiagaraSystem(NodeObj).NiagaraSummaryBadge
      else if NodeObj is TCastleWidgetAnimator then
        Suffix := Suffix + ' ' + TCastleWidgetAnimator(NodeObj).WidgetAnimSummaryBadge
      else if NodeObj is TCastleIkRetargeter then
        Suffix := Suffix + ' ' + TCastleIkRetargeter(NodeObj).IkRetargetSummaryBadge
      else if NodeObj is TCastlePhysicsAsset then
        Suffix := Suffix + ' ' + TCastlePhysicsAsset(NodeObj).PhAtSummaryBadge
      else if NodeObj is TCastleUvEditorMesh then
        Suffix := Suffix + ' ' + TCastleUvEditorMesh(NodeObj).UvSummaryBadge
      else if NodeObj is TCastleLevelInstance then
        Suffix := Suffix + ' ' + TCastleLevelInstance(NodeObj).LevelInstanceSummaryBadge
      else if NodeObj is TCastleMaterialInstance then
        Suffix := Suffix + ' ' + TCastleMaterialInstance(NodeObj).MaterialInstanceSummaryBadge
      else if NodeObj is TCastleMaterialParameterCollection then
        Suffix := Suffix + ' ' + TCastleMaterialParameterCollection(NodeObj).MpcSummaryBadge
      else if NodeObj is TCastleMeshEditorAsset then
        Suffix := Suffix + ' ' + TCastleMeshEditorAsset(NodeObj).MeshEditorSummaryBadge
      else if NodeObj is TCastleRecastNavMesh then
        Suffix := Suffix + ' ' + TCastleRecastNavMesh(NodeObj).RecastSummaryBadge
      else if NodeObj is TCastleLandscapeLayerTerrain then
        Suffix := Suffix + ' ' + TCastleLandscapeLayerTerrain(NodeObj).LandscapeSummaryBadge
      else if NodeObj is TCastleBlueprintScsActor then
        Suffix := Suffix + ' ' + TCastleBlueprintScsActor(NodeObj).BlueprintScsSummaryBadge
      else if NodeObj is TCastleVertexPaintMesh then
        Suffix := Suffix + ' ' + TCastleVertexPaintMesh(NodeObj).VertexPaintSummaryBadge
      else if NodeObj is TCastleTakeRecorder then
        Suffix := Suffix + ' ' + TCastleTakeRecorder(NodeObj).TakeRecorderSummaryBadge
      else if NodeObj is TCastleInterchangePipeline then
        Suffix := Suffix + ' ' + TCastleInterchangePipeline(NodeObj).InterchangeSummaryBadge
      else if NodeObj is TCastleLightmassBaker then
        Suffix := Suffix + ' ' + TCastleLightmassBaker(NodeObj).LightmassSummaryBadge
      else if NodeObj is TCastleRemoteControlPreset then
        Suffix := Suffix + ' ' + TCastleRemoteControlPreset(NodeObj).RemoteControlSummaryBadge
      else if (NodeObj is TCastleTransform) and
              (TCastleTransform(NodeObj).FindBehavior(TCastleStateGraphBehavior) <> nil) then
        Suffix := Suffix + ' ' + TCastleStateGraphBehavior(
          TCastleTransform(NodeObj).FindBehavior(TCastleStateGraphBehavior)).GraphSummaryBadge
      else if TComponent(NodeObj).Tag <> 0 then
        Suffix := Suffix + ' [Tag:' + IntToStr(TComponent(NodeObj).Tag) + ']';
    end;

    TextRect := Node.DisplayRect(true);
    C.Brush.Style := bsClear;
    if IsFilterMatch then
      C.Font.Color := clYellow
    else if (NodeObj is TComponent) and (GetComponentColorTag(TComponent(NodeObj)) > 0) then
    begin
      case GetComponentColorTag(TComponent(NodeObj)) of
        1: C.Font.Color := $6060FF; // Red
        2: C.Font.Color := $60E060; // Green
        3: C.Font.Color := $FFAA40; // Blue
        4: C.Font.Color := $40E0FF; // Yellow
        5: C.Font.Color := $FF70D8; // Purple
      end;
    end
    else if IsHidden then
      C.Font.Color := clGray
    else if UnrealStarshipThemeEnabled then
    begin
      if (NodeObj is TCastleBlueprint) or (NodeObj is TCastleBlueprintScsActor) then
        C.Font.Color := RGBToColor(104, 182, 255)
      else if (NodeObj is TCastleBehaviorTree) or (NodeObj is TCastleStateTreeBehavior) or
              (NodeObj is TCastleAnimBlueprint) then
        C.Font.Color := RGBToColor(196, 148, 255)
      else if (NodeObj is TCastleAbstractLight) or (NodeObj is TCastleTimeOfDayWeather) then
        C.Font.Color := RGBToColor(245, 196, 82)
      else if (NodeObj is TCastleScene) or (NodeObj is TCastleTerrain) then
        C.Font.Color := RGBToColor(102, 214, 158)
      else
        C.Font.Color := RGBToColor(136, 146, 162);
    end else
      C.Font.Color := clLtGray;
    C.TextOut(TextRect.Right, TextRect.Top, Suffix);
  end;

  procedure DrawUeOutlinerRowBackground;
  var
    RowR: TRect;
  begin
    RowR := Node.DisplayRect(false);
    C.Brush.Style := bsSolid;
    if cdsSelected in State then
      C.Brush.Color := UeColorSelectionRow
    else if (Node.AbsoluteIndex mod 2) = 1 then
      C.Brush.Color := UeColorZebraRowBg
    else
      C.Brush.Color := UeColorInputBg;
    C.FillRect(RowR);
  end;

  procedure DrawUeOutlinerSelectionAccent;
  var
    RowR: TRect;
  begin
    if not (cdsSelected in State) then Exit;
    RowR := Node.DisplayRect(false);
    C.Brush.Style := bsSolid;
    C.Brush.Color := UeColorAccentBlue;
    C.FillRect(Rect(RowR.Left, RowR.Top, RowR.Left + 3, RowR.Bottom));
  end;

begin
  C := ControlsTree.Canvas;
  DefaultDraw := true;

  case Stage of
    cdPrePaint:
      begin
        if UnrealStarshipThemeEnabled then
        begin
          DrawUeOutlinerRowBackground;
          C.Font.Color := UeColorTextPrimary;
        end;
      end;
    cdPostPaint:
      begin
        if Node = ControlsTreeNodeUnderMouse then
          DrawTreeNodeUnderMouse;

        { Guard against painting Node.Data while InternalCastleDesignInvalidate
          is set (e.g. if a joint freed an associated anchor before UpdateDesign
          completed its BeginUpdate/EndUpdate rebuild). }
        if UnrealStarshipThemeEnabled then
          DrawUeOutlinerSelectionAccent;

        if (not InternalCastleDesignInvalidate) and
           (Node.Data <> nil) then
          DrawTreeNodeClassName(TObject(Node.Data));
      end;
    else ; // nothing to do otherwise
  end;
end;

procedure TDesignFrame.CheckParentSelfAnchorsEqualChange(Sender: TObject);
var
  UI: TCastleUserInterface;
  OldRect: TFloatRectangle;
begin
  ParentAnchorsFrame.Visible := not CheckParentSelfAnchorsEqual.Checked;
  ParentAnchorsFrame.Enabled := not CheckParentSelfAnchorsEqual.Checked;
  if CheckParentSelfAnchorsEqual.Checked then
  begin
    UI := SelectedUserInterface;
    if UI <> nil then
    begin
      OldRect := UI.RenderRectWithBorder;

      UI.HorizontalAnchorParent := UI.HorizontalAnchorSelf;
      UI.VerticalAnchorParent := UI.VerticalAnchorSelf;

      AdjustUserInterfaceAnchorsToKeepRect(UI, OldRect);

      // update also (invisible now) ParentAnchorsFrame UI state
      UpdateAnchors(UI, false);
    end;
  end;
end;

procedure TDesignFrame.ButtonClearTranslationClick(Sender: TObject);
var
  UI: TCastleUserInterface;
begin
  UI := SelectedUserInterface;
  if UI <> nil then
  begin
    UI.Translation := TVector2.Zero;
    ModifiedOutsideObjectInspector('Clear anchor deltas for ' + UI.Name, ucHigh);
  end;
end;

procedure TDesignFrame.SimulationPlayStop;
var
  NewDesignOwner, NewDesignRoot: TComponent;
  SavedSelection: TSavedSelection;
  LoadInfo: TInternalComponentLoadInfo;
begin
  if InternalCastleApplicationMode in [appSimulation, appSimulationPaused] then
    InternalCastleApplicationMode := appDesign
  else
    InternalCastleApplicationMode := appSimulation;

  if CastleApplicationMode = appSimulation then
  begin
    DesignStateBeforePhysicsRun := ComponentToString(DesignRoot);
    DesignModifiedBeforePhysicsRun := FDesignModified;
  end else
  begin
    SavedSelection := GetSavedSelection;

    LoadInfo := TInternalComponentLoadInfo.Create;
    try
      LoadInfo.PreserveDataAcrossUndo := DesignOwner;

      NewDesignOwner := TComponent.Create(Self);
      NewDesignRoot := InternalStringToComponent(DesignStateBeforePhysicsRun, NewDesignOwner, LoadInfo);
      OpenDesign(NewDesignRoot, NewDesignOwner, FDesignUrl);
    finally FreeAndNil(LoadInfo) end;

    FDesignModified := DesignModifiedBeforePhysicsRun;
    OnUpdateFormCaption(Self);

    RestoreSavedSelection(SavedSelection);
  end;

  UpdateSimulationActions;
end;

procedure TDesignFrame.ShowAllJointsTools;
var
  V: TCastleViewport;
  BehList: TCastleBehaviorList;
  B: TCastleBehavior;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  BehList := V.Items.FindAllBehaviors(TCastleAbstractJoint);
  try
    for B in BehList do
      TCastleAbstractJoint(B).InternalCreateGizmos;
  finally FreeAndNil(BehList) end;
end;

procedure TDesignFrame.SimulationPauseUnpause;
begin
  if InternalCastleApplicationMode = appSimulationPaused then
    InternalCastleApplicationMode := appSimulation
  else
  if InternalCastleApplicationMode = appSimulation then
    InternalCastleApplicationMode := appSimulationPaused;

  UpdateSimulationActions;
end;

procedure TDesignFrame.UpdateSimulationActions;
begin
  { LCL TCustomForm.UpdateActions only automatically polls TActionLists owned directly
    by the form during idle ticks, whereas ActionListDesign is owned by TDesignFrame
    and TCastleControl renders continuously. Synchronize simulation actions and toolbar
    controls explicitly whenever the simulation state changes. }
  ActionSimulationPlayStopUpdate(ActionSimulationPlayStop);
  ActionSimulationPauseUnpauseUpdate(ActionSimulationPauseUnpause);
end;

procedure TDesignFrame.ActionSimulationPlayStopExecute(Sender: TObject);
begin
  SimulationPlayStop;
end;

procedure TDesignFrame.ActionSimulationPlayStopUpdate(Sender: TObject);
begin
  if CastleApplicationMode = appDesign then
    ActionSimulationPlayStop.ImageIndex := TImageIndex(iiSimulationPlay)
  else
    ActionSimulationPlayStop.ImageIndex := TImageIndex(iiSimulationStop);
  ActionSimulationPlayStop.Checked := CastleApplicationMode in [appSimulation, appSimulationPaused];
  if UseIconsAndColorsForDarkTheme then
    UpdateButtonForDarkTheme(ButtonSimulationPlayStop);
end;

procedure TDesignFrame.ActionSimulationPauseUnpauseUpdate(Sender: TObject);
var
  InSim: Boolean;
begin
  InSim := CastleApplicationMode in [appSimulation, appSimulationPaused];
  ActionSimulationPauseUnpause.Checked := CastleApplicationMode = appSimulationPaused;
  ActionSimulationPauseUnpause.Visible := InSim;
  if UseIconsAndColorsForDarkTheme then
    UpdateButtonForDarkTheme(ButtonSimulationPause);
  if ButtonSimulationStep <> nil then
  begin
    ButtonSimulationStep.Visible := InSim;
    ButtonSimulationStep.Enabled := InSim;
    if CastleApplicationMode = appSimulationPaused then
      ButtonSimulationStep.Hint := 'Advance physics simulation by a single frame (1/60s)'
    else
      ButtonSimulationStep.Hint := 'Pause physics simulation (click again to step 1/60s)';
  end;
  if ButtonKeepSimulation <> nil then
  begin
    ButtonKeepSimulation.Visible := InSim;
    ButtonKeepSimulation.Enabled := InSim;
  end;
end;

procedure TDesignFrame.ActionSimulationPauseUnpauseExecute(Sender: TObject);
begin
  SimulationPauseUnpause;
end;

procedure TDesignFrame.HideAllJointsTools;
var
  V: TCastleViewport;
  BehList: TCastleBehaviorList;
  B: TCastleBehavior;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  BehList := V.Items.FindAllBehaviors(TCastleAbstractJoint);
  try
    for B in BehList do
      TCastleAbstractJoint(B).InternalDestroyGizmos;
  finally FreeAndNil(BehList) end;
end;

procedure TDesignFrame.ActionPlayStopExecute(Sender: TObject);
begin
  OnRunningToggle(Self);
end;

procedure TDesignFrame.ActionApiReferenceOfCurrentExecute(Sender: TObject);
begin
  OnApiReferenceOfCurrent(Self);
end;

procedure TDesignFrame.ActionPlayStopUpdate(Sender: TObject);
var
  IsRunning: Boolean;
begin
  IsRunning := OnIsRunning();
  if IsRunning then
    ActionPlayStop.ImageIndex := TImageIndex(iiStop)
  else
    ActionPlayStop.ImageIndex := TImageIndex(iiPlay);
  ActionPlayStop.Checked := IsRunning;
  if UseIconsAndColorsForDarkTheme then
    UpdateButtonForDarkTheme(ButtonPlayStop);
end;

procedure TDesignFrame.ButtonResetTransformationClick(Sender: TObject);
var
  T: TCastleTransform;
  I: Integer;
begin
  if TransformManipulate.SelectedCount > 1 then
  begin
    for I := 0 to TransformManipulate.SelectedCount - 1 do
      TransformManipulate.Selected[I].Identity;
    ModifiedOutsideObjectInspector(
      Format('Reset transformations for %d objects', [TransformManipulate.SelectedCount]), ucHigh);
  end else
  begin
    T := CurrentTransform;
    if T <> nil then
    begin
      T.Identity;
      ModifiedOutsideObjectInspector('Reset transformations for ' + T.Name, ucHigh);
    end;
  end;
end;

procedure TDesignFrame.ToggleCoordSpace;
begin
  if TransformManipulate.CoordSpace = csLocal then
  begin
    TransformManipulate.CoordSpace := csWorld;
    if ButtonCoordSpace <> nil then
      ButtonCoordSpace.Caption := 'World';
  end else
  begin
    TransformManipulate.CoordSpace := csLocal;
    if ButtonCoordSpace <> nil then
      ButtonCoordSpace.Caption := 'Local';
  end;
end;

procedure TDesignFrame.ButtonCoordSpaceClick(Sender: TObject);
begin
  ToggleCoordSpace;
end;

procedure TDesignFrame.SpinEditSnap3DChange(Sender: TObject);
var
  SnapVal: Single;
begin
  if (SpinEditSnap3D = nil) or (TransformManipulate = nil) then Exit;
  SnapVal := SpinEditSnap3D.Value;
  if SnapVal > 0 then
  begin
    TransformManipulate.TranslateSnap := SnapVal;
    if SnapVal <= 1.0 then
      TransformManipulate.RotateSnap := DegToRad(15.0)
    else
      TransformManipulate.RotateSnap := DegToRad(SnapVal);
    TransformManipulate.ScaleSnap := SnapVal;
  end else
  begin
    TransformManipulate.TranslateSnap := 0;
    TransformManipulate.RotateSnap := 0;
    TransformManipulate.ScaleSnap := 0;
  end;
  UpdateSnapPresetButtonCaption;
end;

procedure TDesignFrame.ViewportSnapToFloor(const AlignToNormal: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SnapToFloor(AlignToNormal);
end;

procedure TDesignFrame.ButtonSnapToFloorClick(Sender: TObject);
begin
  ViewportSnapToFloor(false);
end;

procedure TDesignFrame.ButtonSnapToFloorNormalClick(Sender: TObject);
begin
  ViewportSnapToFloor(true);
end;

procedure TDesignFrame.CopyTransform;
var
  T: TCastleTransform;
  UI: TCastleUserInterface;
  Selected: TComponentList;
  SelectedCount, I: Integer;
begin
  T := CurrentTransform;
  if (T = nil) and (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    T := TransformManipulate.Selected[0];
  if T <> nil then
  begin
    FCopiedTranslation := T.Translation;
    FCopiedRotation := T.Rotation;
    FCopiedScale := T.Scale;
    FCopiedHasWorld := T.HasWorldTransform;
    if FCopiedHasWorld then
      T.GetWorldView(FCopiedWorldPos, FCopiedWorldDir, FCopiedWorldUp)
    else
    begin
      FCopiedWorldPos := T.Translation;
      FCopiedWorldDir := T.Direction;
      FCopiedWorldUp := T.Up;
    end;
    FCopiedTransformValid := true;
    if ButtonPasteTransform <> nil then
      ButtonPasteTransform.Enabled := true;
  end;

  UI := SelectedUserInterface;
  if UI = nil then
  begin
    GetSelected(Selected, SelectedCount, false);
    try
      if Selected <> nil then
        for I := 0 to SelectedCount - 1 do
          if Selected[I] is TCastleUserInterface then
          begin
            UI := TCastleUserInterface(Selected[I]);
            Break;
          end;
    finally
      FreeAndNil(Selected);
    end;
  end;

  if UI <> nil then
  begin
    FCopiedUITranslation := UI.Translation;
    FCopiedUIWidth := UI.Width;
    FCopiedUIHeight := UI.Height;
    FCopiedUIFullSize := UI.FullSize;
    FCopiedUIHorzAnchorSelf := UI.HorizontalAnchorSelf;
    FCopiedUIHorzAnchorParent := UI.HorizontalAnchorParent;
    FCopiedUIVertAnchorSelf := UI.VerticalAnchorSelf;
    FCopiedUIVertAnchorParent := UI.VerticalAnchorParent;
    FCopiedUIBorderAllSides := UI.Border.AllSides;
    FCopiedUIValid := true;
  end;
end;

procedure TDesignFrame.PasteTransform(const RotationAndScaleOnly: Boolean);

  procedure ApplyTransformTo(const T: TCastleTransform);
  var
    CurPos, CurDir, CurUp: TVector3;
    UseWorld: Boolean;
  begin
    if (T = nil) or IsComponentLocked(T) then Exit;
    UseWorld := (TransformManipulate <> nil) and
                (TransformManipulate.CoordSpace = csWorld) and
                FCopiedHasWorld and T.HasWorldTransform;
    if RotationAndScaleOnly then
    begin
      if UseWorld then
      begin
        T.GetWorldView(CurPos, CurDir, CurUp);
        T.SetWorldView(CurPos, FCopiedWorldDir, FCopiedWorldUp);
      end else
        T.Rotation := FCopiedRotation;
    end else
    begin
      if UseWorld then
        T.SetWorldView(FCopiedWorldPos, FCopiedWorldDir, FCopiedWorldUp)
      else
      begin
        T.Translation := FCopiedTranslation;
        T.Rotation := FCopiedRotation;
      end;
    end;
    T.Scale := FCopiedScale;
  end;

var
  T: TCastleTransform;
  UI: TCastleUserInterface;
  Selected: TComponentList;
  SelectedCount, I, PastedUICount: Integer;
begin
  if FCopiedTransformValid and
     ((CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0))) then
  begin
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 1) then
    begin
      for I := 0 to TransformManipulate.SelectedCount - 1 do
        ApplyTransformTo(TransformManipulate.Selected[I]);
      ModifiedOutsideObjectInspector(
        Format('Paste transform to %d objects', [TransformManipulate.SelectedCount]), ucHigh);
    end else
    begin
      T := CurrentTransform;
      if (T = nil) and (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
        T := TransformManipulate.Selected[0];
      if T <> nil then
      begin
        ApplyTransformTo(T);
        ModifiedOutsideObjectInspector('Paste transform to ' + T.Name, ucHigh);
      end;
    end;
    Exit;
  end;

  if FCopiedUIValid then
  begin
    GetSelected(Selected, SelectedCount, false);
    try
      PastedUICount := 0;
      if Selected <> nil then
        for I := 0 to SelectedCount - 1 do
          if (Selected[I] is TCastleUserInterface) and
             (Selected[I] <> DesignRoot) and
             (not IsComponentLocked(Selected[I])) then
          begin
            UI := TCastleUserInterface(Selected[I]);
            if not RotationAndScaleOnly then
            begin
              UI.HorizontalAnchorSelf := FCopiedUIHorzAnchorSelf;
              UI.HorizontalAnchorParent := FCopiedUIHorzAnchorParent;
              UI.VerticalAnchorSelf := FCopiedUIVertAnchorSelf;
              UI.VerticalAnchorParent := FCopiedUIVertAnchorParent;
              UI.Translation := FCopiedUITranslation;
            end;
            UI.Width := FCopiedUIWidth;
            UI.Height := FCopiedUIHeight;
            UI.FullSize := FCopiedUIFullSize;
            UI.Border.AllSides := FCopiedUIBorderAllSides;
            Inc(PastedUICount);
          end;
      if PastedUICount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Paste UI layout to %d control(s)', [PastedUICount]), ucHigh);
    finally
      FreeAndNil(Selected);
    end;
  end;
end;

procedure TDesignFrame.ButtonCopyTransformClick(Sender: TObject);
begin
  CopyTransform;
end;

procedure TDesignFrame.ButtonPasteTransformClick(Sender: TObject);
begin
  PasteTransform(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.MenuTreeViewItemCopyTransformClick(Sender: TObject);
begin
  CopyTransform;
end;

procedure TDesignFrame.MenuTreeViewItemPasteTransformClick(Sender: TObject);
begin
  PasteTransform(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.ToggleSelectedVisibility;
var
  I: Integer;
  C: TComponent;
  ToggledCount: Integer;
  NewExists: Boolean;
  FirstFound: Boolean;
begin
  if ControlsTree.SelectionCount = 0 then Exit;

  FirstFound := false;
  NewExists := false;
  ToggledCount := 0;

  for I := 0 to ControlsTree.SelectionCount - 1 do
  begin
    C := SelectedFromNode(ControlsTree.Selections[I]);
    if C is TCastleTransform then
    begin
      if not FirstFound then
      begin
        NewExists := not TCastleTransform(C).Exists;
        FirstFound := true;
      end;
      TCastleTransform(C).Exists := NewExists;
      Inc(ToggledCount);
    end else
    if C is TCastleUserInterface then
    begin
      if not FirstFound then
      begin
        NewExists := not TCastleUserInterface(C).Exists;
        FirstFound := true;
      end;
      TCastleUserInterface(C).Exists := NewExists;
      Inc(ToggledCount);
    end;
  end;

  if ToggledCount > 0 then
  begin
    ControlsTree.Invalidate;
    ModifiedOutsideObjectInspector(
      Format('Toggle visibility (Exists=%s) for %d component(s)',
        [BoolToStr(NewExists, true), ToggledCount]), ucHigh);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemToggleVisibilityClick(Sender: TObject);
begin
  ToggleSelectedVisibility;
end;

procedure TDesignFrame.ControlsTreeDblClick(Sender: TObject);
begin
  if CurrentTransform <> nil then
    ViewportViewSelected;
end;

procedure TDesignFrame.ControlsTreeKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if not ControlsTree.IsEditing then
  begin
    if (Key = VK_F2) and (Shift = [ssCtrl]) then
    begin
      ShowBatchRenameDialog;
      Key := 0;
    end else
    if (Key = VK_LEFT) and (Shift = [ssAlt]) then
    begin
      NavigateSelectionHistoryBack;
      Key := 0;
    end else
    if (Key = VK_RIGHT) and (Shift = [ssAlt]) then
    begin
      NavigateSelectionHistoryForward;
      Key := 0;
    end else
    if (Key = VK_PRIOR) and (ssCtrl in Shift) then
    begin
      MoveSelectedInParentOrder(true, ssShift in Shift);
      Key := 0;
    end else
    if (Key = VK_NEXT) and (ssCtrl in Shift) then
    begin
      MoveSelectedInParentOrder(false, ssShift in Shift);
      Key := 0;
    end else
    if Key = Ord('H') then
    begin
      if Shift = [] then
      begin
        ToggleSelectedVisibility;
        Key := 0;
      end else
      if Shift = [ssShift] then
      begin
        IsolateSelected;
        Key := 0;
      end else
      if Shift = [ssAlt] then
      begin
        ShowAllHidden;
        Key := 0;
      end else
      if Shift = [ssAlt, ssShift] then
      begin
        ShowArrangeInHelixDialog;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt] then
      begin
        ShowArrangeInHexGridDialog;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt, ssShift] then
      begin
        ShowArrangeOnHelicoidDialog;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssShift] then
      begin
        SelectHiddenComponents(false);
        Key := 0;
      end;
    end else
    if Key = Ord('G') then
    begin
      if Shift = [ssCtrl] then
      begin
        GroupSelectedTransforms;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssShift] then
      begin
        UngroupSelectedTransforms;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt] then
      begin
        ShowGridDuplicateDialog;
        Key := 0;
      end else
      if Shift = [ssAlt, ssShift] then
      begin
        ShowArrangeInGridDialog;
        Key := 0;
      end else
      if Shift = [ssAlt] then
      begin
        ResetSelectionTransformAttributes(true, false, false);
        Key := 0;
      end;
    end else
    if Key = Ord('L') then
    begin
      if Shift = [] then
      begin
        ToggleSelectedLock;
        Key := 0;
      end else
      if Shift = [ssAlt] then
      begin
        UnlockAll;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssShift] then
      begin
        AimSelectionAtPrimaryOrCursor;
        Key := 0;
      end else
      if Shift = [ssAlt, ssShift] then
      begin
        ShowArrangeAlongLineDialog;
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt] then
      begin
        SelectLeafTransforms(false);
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt, ssShift] then
      begin
        ShowArrangeInCornuSpiralDialog;
        Key := 0;
      end;
    end else
    if (Key = Ord('X')) and (Shift = [ssAlt, ssShift]) then
    begin
      SeparateOverlappingSelection(0.0, true);
      Key := 0;
    end else
    if (Key = Ord('T')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowProgressiveTransformDialog;
      Key := 0;
    end else
    if (Key = Ord('T')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectRotatedTransforms(false);
      Key := 0;
    end else
    if (Key = Ord('T')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowTwistTaperSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('T')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnDiniSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('Y')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInStairsDialog;
      Key := 0;
    end else
    if (Key = Ord('Y')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectOutlierTransforms(100.0);
      Key := 0;
    end else
    if (Key = Ord('F')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectTransformsInCameraFrustum;
      Key := 0;
    end else
    if (Key in [Ord('0')..Ord('9')]) and
       ((Shift = [ssCtrl, ssShift]) or (Shift = [ssShift]) or (Shift = [ssAlt, ssShift])) then
    begin
      if ssCtrl in Shift then
        SaveSelectionSet(Key - Ord('0'))
      else
        RecallSelectionSet(Key - Ord('0'), ssAlt in Shift);
      Key := 0;
    end else
    if (Key = Ord('D')) and (Shift = [ssCtrl, ssShift]) then
    begin
      ShowArrayDuplicateDialog;
      Key := 0;
    end else
    if (Key = Ord('D')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowRadialDuplicateDialog;
      Key := 0;
    end else
    if (Key = Ord('D')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowSaddleDomeDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('D')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInDiskDialog;
      Key := 0;
    end else
    if (Key = Ord('I')) and (Shift = [ssCtrl]) then
    begin
      InvertSelection;
      Key := 0;
    end else
    if Key = VK_OEM_6 then
    begin
      if Shift = [ssCtrl] then
      begin
        SelectChildren(false);
        Key := 0;
      end else
      if Shift = [ssCtrl, ssShift] then
      begin
        SelectChildren(true);
        Key := 0;
      end else
      if Shift = [ssAlt, ssShift] then
      begin
        ScaleSelectionGroupAroundPivot(Vector3(1.25, 1.25, 1.25));
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt] then
      begin
        SelectSceneMeshes(false);
        Key := 0;
      end else
      if Shift = [ssCtrl, ssAlt, ssShift] then
      begin
        ShowArrangeInCylindricalHarmonicDialog;
        Key := 0;
      end;
    end else
    if (Key = VK_OEM_4) and (Shift = [ssAlt, ssShift]) then
    begin
      ScaleSelectionGroupAroundPivot(Vector3(0.8, 0.8, 0.8));
      Key := 0;
    end else
    if (Key = VK_OEM_4) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInTorusHelixDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_4) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnCatalanSurfaceDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_1) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowRippleSelectionDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_1) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectShadowCastersAndReceivers(false);
      Key := 0;
    end else
    if (Key = VK_OEM_7) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInLemniscateDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_7) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowStereographicDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_PERIOD) and (Shift = [ssAlt, ssShift]) then
    begin
      ScaleSelectionRadialDistanceXZ(1.25);
      Key := 0;
    end else
    if (Key = VK_OEM_COMMA) and (Shift = [ssAlt, ssShift]) then
    begin
      ScaleSelectionRadialDistanceXZ(0.8);
      Key := 0;
    end else
    if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowSquashStretchSelectionDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_PERIOD) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInButterflyCurveDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_2) and (Shift = [ssAlt, ssShift]) then
    begin
      ProjectSelectionOntoSphereOrCylinder(false, false);
      Key := 0;
    end else
    if (Key = VK_OEM_2) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInClelieCurveDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_5) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeOnCylinderDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_5) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectUserInterfaceControls(false);
      Key := 0;
    end else
    if (Key = VK_OEM_5) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectPhysicsMisconfigurations(false);
      Key := 0;
    end else
    if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnDupinCyclideDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_PERIOD) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnBourSurfaceDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_2) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInLimaconCurveDialog;
      Key := 0;
    end else
    if (Key in [VK_OEM_MINUS, VK_SUBTRACT]) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectNegativeScaleTransforms(false);
      Key := 0;
    end else
    if (Key in [VK_OEM_PLUS, VK_ADD]) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnHennebergSurfaceDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_3) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnSphericalEpicycloidDialog;
      Key := 0;
    end else
    if (Key = Ord('1')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInTalbotCurveDialog;
      Key := 0;
    end else
    if (Key = Ord('0')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectFractionalUserInterfaces(false);
      Key := 0;
    end else
    if (Key = Ord('2')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnKuenSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('3')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnRichmondSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('4')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInDevilsCurveDialog;
      Key := 0;
    end else
    if (Key = Ord('5')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectMultiViewportCameras(false);
      Key := 0;
    end else
    if (Key = Ord('6')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnPluckerConoidDialog;
      Key := 0;
    end else
    if (Key = Ord('7')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnSuperellipsoidDialog;
      Key := 0;
    end else
    if (Key = Ord('8')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInGeronoLemniscateDialog;
      Key := 0;
    end else
    if (Key = Ord('9')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectClippedAndMaskedUserInterfaces(false);
      Key := 0;
    end else
    if (Key = VK_OEM_1) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInPyramidDialog;
      Key := 0;
    end else
    if (Key = VK_OEM_7) and (Shift = [ssAlt, ssShift]) then
    begin
      ClampSelectionToPrimaryBounds(true);
      Key := 0;
    end else
    if (Key = VK_OEM_3) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeOnConeDialog;
      Key := 0;
    end else
    if (Key = Ord('Q')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInTorusKnotDialog;
      Key := 0;
    end else
    if (Key = Ord('Q')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInVivianiCurveDialog;
      Key := 0;
    end else
    if (Key = Ord('Q')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowOctahedralDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('Q')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectTransformsWithMissingUrl(false);
      Key := 0;
    end else
    if (Key = Ord('R')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInSpirographDialog;
      Key := 0;
    end else
    if (Key = Ord('R')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnRomanSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('V')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInConcentricRingsDialog;
      Key := 0;
    end else
    if (Key = Ord('A')) and (Shift = [ssAlt]) then
    begin
      ShowSceneAssetStatisticsDialog;
      Key := 0;
    end else
    if (Key = Ord('A')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInArchDialog;
      Key := 0;
    end else
    if (Key = Ord('A')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowBendSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('A')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInCochleoidDialog;
      Key := 0;
    end else
    if (Key = Ord('U')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectEmptyTransforms;
      Key := 0;
    end else
    if (Key = Ord('U')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeOnTorusDialog;
      Key := 0;
    end else
    if (Key = Ord('U')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeOnEllipsoidDialog;
      Key := 0;
    end else
    if (Key = Ord('U')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectUserInterfacesWithCustomStyle(false);
      Key := 0;
    end else
    if (Key = Ord('N')) and (Shift = [ssAlt]) then
    begin
      EditSelectedComponentNote;
      Key := 0;
    end else
    if (Key = Ord('N')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectNonUniformlyScaledTransforms;
      Key := 0;
    end else
    if (Key = Ord('N')) and (Shift = [ssAlt, ssShift]) then
    begin
      NormalizeSelectionSizes(true);
      Key := 0;
    end else
    if (Key = Ord('N')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectGroupTransforms(false);
      Key := 0;
    end else
    if (Key = Ord('N')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectDefaultNamedOrDeepComponents(false);
      Key := 0;
    end else
    if (Key = Ord('Z')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInZigzagDialog;
      Key := 0;
    end else
    if (Key = Ord('K')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectTransformsWithBehaviors(false);
      Key := 0;
    end else
    if (Key = Ord('K')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInPolygonDialog;
      Key := 0;
    end else
    if (Key = Ord('K')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowShearSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('K')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnKleinBottleDialog;
      Key := 0;
    end else
    if (Key = Ord('F')) and (Shift = [ssAlt]) then
    begin
      ToggleSelectedFavorite;
      Key := 0;
    end else
    if (Key = Ord('F')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInLissajousDialog;
      Key := 0;
    end else
    if (Key = Ord('F')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeOnCubeFrameDialog;
      Key := 0;
    end else
    if (Key = Ord('F')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInFermatSpiralDialog;
      Key := 0;
    end else
    if (Key = Ord('B')) and (Shift = [ssAlt]) then
    begin
      ShowBulkPropertyMatrixDialog;
      Key := 0;
    end else
    if (Key = Ord('B')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInCatenaryDialog;
      Key := 0;
    end else
    if (Key = Ord('I')) and (Shift = [ssAlt, ssShift]) then
    begin
      ProjectSelectionOntoLine(false, false);
      Key := 0;
    end else
    if (Key = Ord('I')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectDuplicatePositionTransforms(false, 0.01);
      Key := 0;
    end else
    if (Key = Ord('I')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectDesignInstances(false);
      Key := 0;
    end else
    if (Key = Ord('I')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectOverlappingUserInterfaces(false);
      Key := 0;
    end else
    if (Key = Ord('J')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectPrimitiveShapes(false);
      Key := 0;
    end else
    if (Key = Ord('J')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowScherkDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('X')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowSpherifySelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('X')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnBoysSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('Y')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInMobiusStripDialog;
      Key := 0;
    end else
    if (Key = Ord('Y')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInBicornCurveDialog;
      Key := 0;
    end else
    if (Key = Ord('Z')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInCardioidOrHeartDialog;
      Key := 0;
    end else
    if (Key = Ord('Z')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectDegenerateUserInterfaces(false);
      Key := 0;
    end else
    if (Key = Ord('J')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectLightsAndCameras(0);
      Key := 0;
    end else
    if (Key = Ord('J')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInSpiralVortexDialog;
      Key := 0;
    end else
    if (Key = Ord('M')) and (Shift = [ssAlt, ssShift]) then
    begin
      ProjectSelectionOntoPlane(false, false);
      Key := 0;
    end else
    if (Key = Ord('M')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SnapSelectionToPrimaryBoundsSurface(true, false);
      Key := 0;
    end else
    if (Key = Ord('M')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowGyroidDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('W')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectSoundAndTriggerTransforms(false);
      Key := 0;
    end else
    if (Key = Ord('W')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInWaveDialog;
      Key := 0;
    end else
    if (Key = Ord('W')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInSphericalSpiralDialog;
      Key := 0;
    end else
    if (Key = Ord('W')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowWaveDeformSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('E')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInEllipseDialog;
      Key := 0;
    end else
    if (Key = Ord('E')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInSuperellipseDialog;
      Key := 0;
    end else
    if (Key = Ord('E')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnEnneperSurfaceDialog;
      Key := 0;
    end else
    if (Key = Ord('G')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInGearWheelDialog;
      Key := 0;
    end else
    if (Key = Ord('R')) and (Shift = [ssCtrl, ssShift]) then
    begin
      ShowReplaceComponentPalette;
      Key := 0;
    end else
    if (Key = Ord('R')) and (Shift = [ssAlt, ssShift]) then
    begin
      ReverseSelectionOrder(false, false);
      Key := 0;
    end else
    if (Key = Ord('R')) and (Shift = [ssAlt]) then
    begin
      ResetSelectionTransformAttributes(false, true, false);
      Key := 0;
    end else
    if (Key = Ord('S')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SwapSelectedTransforms;
      Key := 0;
    end else
    if (Key = Ord('S')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowScatterDuplicateDialog;
      Key := 0;
    end else
    if (Key = Ord('S')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeOnSphereDialog;
      Key := 0;
    end else
    if (Key = Ord('S')) and (Shift = [ssAlt]) then
    begin
      ResetSelectionTransformAttributes(false, false, true);
      Key := 0;
    end else
    if (Key = Ord('P')) and (Shift = [ssCtrl, ssShift]) then
    begin
      TogglePilotTransform;
      Key := 0;
    end else
    if (Key = Ord('P')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeAlongPathDialog;
      Key := 0;
    end else
    if (Key = Ord('P')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInParaboloidBowlDialog;
      Key := 0;
    end else
    if (Key = Ord('P')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeInHippopedeDialog;
      Key := 0;
    end else
    if (Key = Ord('M')) and (Shift = [ssCtrl, ssShift]) then
    begin
      MatchSelectedTransformRotation(false, false);
      Key := 0;
    end else
    if (Key = Ord('C')) and (Shift = [ssAlt]) then
    begin
      CycleSelectedColorTag(false);
      Key := 0;
    end else
    if (Key = Ord('C')) and (Shift = [ssAlt, ssShift]) then
    begin
      ShowArrangeInCircleDialog;
      Key := 0;
    end else
    if (Key = Ord('C')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      CopyTransform;
      Key := 0;
    end else
    if (Key = Ord('C')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowArrangeOnCatenoidDialog;
      Key := 0;
    end else
    if (Key = Ord('S')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectUserInterfacesBySizingMode(false);
      Key := 0;
    end else
    if (Key = Ord('V')) and (Shift = [ssCtrl, ssShift]) then
    begin
      PasteComponentHere;
      Key := 0;
    end else
    if (Key = Ord('V')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      PasteTransform(false);
      Key := 0;
    end else
    if (Key = Ord('V')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      PasteTransform(true);
      Key := 0;
    end else
    if (Key = Ord('O')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectOverlappingTransforms;
      Key := 0;
    end else
    if (Key = Ord('O')) and (Shift = [ssAlt, ssShift]) then
    begin
      CenterSelectionOriginOnChildren(false);
      Key := 0;
    end else
    if (Key = Ord('O')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInRoseCurveDialog;
      Key := 0;
    end else
    if (Key = Ord('O')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      SelectUserInterfacesOutsideParent(false);
      Key := 0;
    end else
    if (Key = Ord('B')) and (Shift = [ssCtrl, ssShift]) then
    begin
      ShowSelectByAxisRangeDialog;
      Key := 0;
    end else
    if (Key = Ord('B')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      PushSelectionOutsidePrimaryBounds(true);
      Key := 0;
    end else
    if (Key = Ord('B')) and (Shift = [ssCtrl, ssAlt, ssShift]) then
    begin
      ShowBarrelPincushionSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('E')) and (Shift = [ssCtrl, ssShift]) then
    begin
      SelectAtSameElevation(0.25);
      Key := 0;
    end else
    if ((Key = VK_OEM_PLUS) or (Key = VK_ADD)) and (Shift = [ssAlt, ssShift]) then
    begin
      ScaleSelectionPositionsFromPivot(Vector3(1.25, 1.25, 1.25));
      Key := 0;
    end else
    if ((Key = VK_OEM_MINUS) or (Key = VK_SUBTRACT)) and (Shift = [ssAlt, ssShift]) then
    begin
      ScaleSelectionPositionsFromPivot(Vector3(0.8, 0.8, 0.8));
      Key := 0;
    end else
    if (Key = VK_OEM_3) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowSwirlSelectionDialog;
      Key := 0;
    end else
    if ((Key = VK_OEM_MINUS) or (Key = VK_SUBTRACT)) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInKnotCurveDialog;
      Key := 0;
    end else
    if ((Key = VK_OEM_PLUS) or (Key = VK_ADD)) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInGeodesicDomeDialog;
      Key := 0;
    end else
    if (Key = Ord('0')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectUserInterfaceContainers(false);
      Key := 0;
    end else
    if (Key = Ord('2')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowRadialFalloffSelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('4')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInCycloidDialog;
      Key := 0;
    end else
    if (Key = Ord('6')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeOnHyperboloidDialog;
      Key := 0;
    end else
    if (Key = Ord('8')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      SelectUserInterfaceImagesAndLabels(false);
      Key := 0;
    end else
    if (Key = Ord('5')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowCylindrifySelectionDialog;
      Key := 0;
    end else
    if (Key = Ord('9')) and (Shift = [ssCtrl, ssAlt]) then
    begin
      ShowArrangeInCassiniOvalDialog;
      Key := 0;
    end;
  end;
end;

function TDesignFrame.NodeMatchesHierarchyFilter(const C: TComponent): Boolean;
var
  Query, LowerName, LowerClass, LowerNote: String;
begin
  if C = nil then Exit(false);
  Query := Trim(LowerCase(EditFindInHierarchy.Text));
  if Query = '' then Exit(true);

  LowerName := LowerCase(C.Name);
  LowerClass := LowerCase(C.ClassName);
  LowerNote := LowerCase(GetComponentNote(C));

  if (Length(Query) > 1) and (Query[1] = '+') then
  begin
    Delete(Query, 1, 1);
    if (Query = 'fav') or (Query = 'favorite') or (Query = 'star') or (Query = 'starred') then
      Result := IsComponentFavorite(C)
    else if (Query = 'note') or (Query = 'comment') then
      Result := (LowerNote <> '') or (C.Tag <> 0)
    else if (Query = 'tag') or (Query = 'color') then
      Result := (GetComponentColorTag(C) > 0) or (C.Tag <> 0)
    else if Query = 'red' then
      Result := GetComponentColorTag(C) = 1
    else if Query = 'green' then
      Result := GetComponentColorTag(C) = 2
    else if Query = 'blue' then
      Result := GetComponentColorTag(C) = 3
    else if Query = 'yellow' then
      Result := GetComponentColorTag(C) = 4
    else if Query = 'purple' then
      Result := GetComponentColorTag(C) = 5
    else
      Result := Pos(Query, LowerClass) <> 0;
  end else
    Result := (Pos(Query, LowerName) <> 0) or (Pos(Query, LowerClass) <> 0) or
              ((LowerNote <> '') and (Pos(Query, LowerNote) <> 0));
end;

procedure TDesignFrame.UpdateViewModeButtonCaption;
begin
  if ButtonViewMode = nil then Exit;
  if InternalForceWireframe = weWireframeOnly then
    ButtonViewMode.Caption := 'View: Wire'
  else if InternalForceWireframe = weSolidWireframe then
    ButtonViewMode.Caption := 'View: SolidWire'
  else if InternalForceUnlit then
    ButtonViewMode.Caption := 'View: Unlit'
  else
    ButtonViewMode.Caption := 'View: Lit';
end;

procedure TDesignFrame.CycleViewportRenderMode;
begin
  if (InternalForceWireframe = weNormal) and (not InternalForceUnlit) then
  begin
    InternalForceUnlit := true;
    InternalForceWireframe := weNormal;
  end else
  if (InternalForceWireframe = weNormal) and InternalForceUnlit then
  begin
    InternalForceUnlit := false;
    InternalForceWireframe := weWireframeOnly;
  end else
  if InternalForceWireframe = weWireframeOnly then
  begin
    InternalForceUnlit := false;
    InternalForceWireframe := weSolidWireframe;
  end else
  begin
    InternalForceUnlit := false;
    InternalForceWireframe := weNormal;
  end;
  UpdateViewModeButtonCaption;
end;

procedure TDesignFrame.ButtonViewModeClick(Sender: TObject);
begin
  CycleViewportRenderMode;
end;

function TDesignFrame.EffectiveShowStatistics: Boolean;
begin
  Result := FShowStatisticsToolbar or
    (Assigned(OnShowStatistics) and OnShowStatistics());
end;

procedure TDesignFrame.ButtonShowStatsClick(Sender: TObject);
begin
  if ButtonShowStats <> nil then
    FShowStatisticsToolbar := ButtonShowStats.Down
  else
    FShowStatisticsToolbar := not FShowStatisticsToolbar;
end;

procedure TDesignFrame.ButtonShowCollidersClick(Sender: TObject);
begin
  if ButtonShowColliders <> nil then
    ShowColliders := ButtonShowColliders.Down
  else
    ShowColliders := not ShowColliders;
end;

procedure TDesignFrame.PopulateQuickAddList(const FilterText: String);
var
  R: TRegisteredComponent;
  Category, CaptionStr, Part, ItemText, LowerFilter: String;
  Sel: TComponent;
  CanAddUI, CanAddTransform, CanAddBehavior, CanAddNonVisual: Boolean;
begin
  if FQuickAddList = nil then Exit;
  FQuickAddList.Items.BeginUpdate;
  try
    FQuickAddList.Items.Clear;
    LowerFilter := Trim(LowerCase(FilterText));

    Sel := SelectedComponent;
    if FQuickAddReplaceMode then
    begin
      CanAddTransform := (Sel is TCastleTransform) or
                         ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
      CanAddUI := (not CanAddTransform) and (Sel is TCastleUserInterface);
      CanAddBehavior := (not CanAddTransform) and (not CanAddUI) and (Sel is TCastleBehavior);
      CanAddNonVisual := (not CanAddTransform) and (not CanAddUI) and (not CanAddBehavior) and (Sel <> nil);
    end else
    begin
      CanAddUI := (Sel is TCastleUserInterface) or ((Sel = nil) and (DesignRoot is TCastleUserInterface));
      CanAddTransform := (Sel is TCastleTransform) or ((Sel = nil) and (DesignRoot is TCastleTransform)) or
                         (CurrentViewport <> nil);
      CanAddBehavior := (Sel is TCastleTransform) or (Sel is TCastleBehavior) or
                        ((Sel = nil) and (DesignRoot is TCastleTransform));
      CanAddNonVisual := true;
    end;

    for R in RegisteredComponents do
      if not R.IsDeprecated then
      begin
        if R.ComponentClass.InheritsFrom(TCastleUserInterface) then
        begin
          if not CanAddUI then Continue;
          Category := 'UI';
        end else
        if R.ComponentClass.InheritsFrom(TCastleTransform) then
        begin
          if not CanAddTransform then Continue;
          Category := 'Transform';
        end else
        if R.ComponentClass.InheritsFrom(TCastleBehavior) then
        begin
          if not CanAddBehavior then Continue;
          Category := 'Behavior';
        end else
        begin
          if not CanAddNonVisual then Continue;
          Category := 'NonVisual';
        end;

        CaptionStr := '';
        for Part in R.Caption do
        begin
          if CaptionStr <> '' then
            CaptionStr := CaptionStr + ' -> ';
          CaptionStr := CaptionStr + Part;
        end;

        ItemText := Format('[%s] %s (%s)', [
          Category, CaptionStr, R.ComponentClass.ClassName]);

        if (LowerFilter = '') or (Pos(LowerFilter, LowerCase(ItemText)) <> 0) then
          FQuickAddList.Items.AddObject(ItemText, R);
      end;

    if FQuickAddList.Items.Count > 0 then
      FQuickAddList.ItemIndex := 0;
  finally
    FQuickAddList.Items.EndUpdate;
  end;
end;

procedure TDesignFrame.QuickAddEditChange(Sender: TObject);
begin
  if FQuickAddEdit <> nil then
    PopulateQuickAddList(FQuickAddEdit.Text);
end;

procedure TDesignFrame.QuickAddEditKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if FQuickAddList = nil then Exit;
  if Key = VK_DOWN then
  begin
    if FQuickAddList.ItemIndex < FQuickAddList.Items.Count - 1 then
      FQuickAddList.ItemIndex := FQuickAddList.ItemIndex + 1;
    Key := 0;
  end else
  if Key = VK_UP then
  begin
    if FQuickAddList.ItemIndex > 0 then
      FQuickAddList.ItemIndex := FQuickAddList.ItemIndex - 1;
    Key := 0;
  end;
end;

procedure TDesignFrame.QuickAddListDblClick(Sender: TObject);
var
  ParentForm: TCustomForm;
begin
  if (FQuickAddList <> nil) and (FQuickAddList.ItemIndex >= 0) then
  begin
    ParentForm := GetParentForm(FQuickAddList);
    if ParentForm <> nil then
      ParentForm.ModalResult := mrOk;
  end;
end;

procedure TDesignFrame.ShowQuickAddPalette;
var
  Dialog: TForm;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  R: TRegisteredComponent;
  Sel: TComponent;
begin
  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick-Add Component Palette (Ctrl+P)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 520;
    Dialog.Height := 420;
    Dialog.BorderStyle := bsSizeToolWin;

    FQuickAddEdit := TEdit.Create(Dialog);
    FQuickAddEdit.Align := alTop;
    FQuickAddEdit.BorderSpacing.Around := 8;
    FQuickAddEdit.TextHint := 'Search component by name, category, or class (e.g. Scene, Light, Button, RigidBody)...';
    FQuickAddEdit.OnChange := @QuickAddEditChange;
    FQuickAddEdit.OnKeyDown := @QuickAddEditKeyDown;
    FQuickAddEdit.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Add Component';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    FQuickAddList := TListBox.Create(Dialog);
    FQuickAddList.Align := alClient;
    FQuickAddList.BorderSpacing.Left := 8;
    FQuickAddList.BorderSpacing.Right := 8;
    FQuickAddList.OnDblClick := @QuickAddListDblClick;
    FQuickAddList.Parent := Dialog;

    PopulateQuickAddList('');

    if (Dialog.ShowModal = mrOk) and
       (FQuickAddList.ItemIndex >= 0) and
       (FQuickAddList.Items.Objects[FQuickAddList.ItemIndex] is TRegisteredComponent) then
    begin
      R := TRegisteredComponent(FQuickAddList.Items.Objects[FQuickAddList.ItemIndex]);
      Sel := SelectedComponent;
      if R.ComponentClass.InheritsFrom(TCastleTransform) and
         (not (Sel is TCastleTransform)) and
         (not ((Sel = nil) and (DesignRoot is TCastleTransform))) and
         (CurrentViewport <> nil) then
        SelectedComponent := CurrentViewport;
      AddComponent(R.ComponentClass, R.OnCreate);
    end;
  finally
    FQuickAddEdit := nil;
    FQuickAddList := nil;
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonQuickAddClick(Sender: TObject);
begin
  ShowQuickAddPalette;
end;

procedure TDesignFrame.SimulationSingleStep;
var
  HandleInput: Boolean;
begin
  if CastleApplicationMode = appDesign then Exit;

  if CastleApplicationMode = appSimulation then
  begin
    SimulationPauseUnpause;
    Exit;
  end;

  InternalCastleApplicationMode := appSimulation;
  try
    HandleInput := true;
    if CurrentViewport <> nil then
      CurrentViewport.Update(1.0 / 60.0, HandleInput);
  finally
    InternalCastleApplicationMode := appSimulationPaused;
  end;
  UpdateSimulationActions;
end;

procedure TDesignFrame.ButtonSimulationStepClick(Sender: TObject);
begin
  SimulationSingleStep;
end;

procedure TDesignFrame.KeepSimulationChanges;
type
  TSimTransformState = record
    Name: String;
    Translation: TVector3;
    Rotation: TVector4;
    Scale: TVector3;
  end;
var
  States: array of TSimTransformState;
  StateCount, I, AppliedCount: Integer;
  C: TComponent;
  T: TCastleTransform;
begin
  if not (CastleApplicationMode in [appSimulation, appSimulationPaused]) then
    Exit;
  if DesignOwner = nil then
    Exit;

  SetLength(States, DesignOwner.ComponentCount);
  StateCount := 0;
  for I := 0 to DesignOwner.ComponentCount - 1 do
  begin
    C := DesignOwner.Components[I];
    if (C is TCastleTransform) and (C.Name <> '') and Selectable(C) then
    begin
      T := TCastleTransform(C);
      States[StateCount].Name := T.Name;
      States[StateCount].Translation := T.Translation;
      States[StateCount].Rotation := T.Rotation;
      States[StateCount].Scale := T.Scale;
      Inc(StateCount);
    end;
  end;

  // Stop simulation (restores DesignStateBeforePhysicsRun)
  SimulationPlayStop;

  AppliedCount := 0;
  if DesignOwner <> nil then
  begin
    for I := 0 to StateCount - 1 do
    begin
      C := DesignOwner.FindComponent(States[I].Name);
      if C is TCastleTransform then
      begin
        T := TCastleTransform(C);
        if (not TVector3.PerfectlyEquals(T.Translation, States[I].Translation)) or
           (not TVector4.PerfectlyEquals(T.Rotation, States[I].Rotation)) or
           (not TVector3.PerfectlyEquals(T.Scale, States[I].Scale)) then
        begin
          T.Translation := States[I].Translation;
          T.Rotation := States[I].Rotation;
          T.Scale := States[I].Scale;
          Inc(AppliedCount);
        end;
      end;
    end;
  end;

  if AppliedCount > 0 then
    ModifiedOutsideObjectInspector(
      Format('Keep physics simulation changes (%d transforms)', [AppliedCount]), ucHigh);
end;

procedure TDesignFrame.ButtonKeepSimulationClick(Sender: TObject);
begin
  KeepSimulationChanges;
end;

procedure TDesignFrame.TogglePivotMode;
begin
  if TransformManipulate.PivotMode = pmPrimarySelected then
  begin
    TransformManipulate.PivotMode := pmSelectionCenter;
    if ButtonPivotMode <> nil then
      ButtonPivotMode.Caption := 'Pivot: Center';
  end else
  begin
    TransformManipulate.PivotMode := pmPrimarySelected;
    if ButtonPivotMode <> nil then
      ButtonPivotMode.Caption := 'Pivot: Primary';
  end;
end;

procedure TDesignFrame.ButtonPivotModeClick(Sender: TObject);
begin
  TogglePivotMode;
end;

{$I framedesign_transform_tools.inc}
{$I framedesign_ui_tools.inc}
{$I framedesign_outliner_audit.inc}
{$I framedesign_quick_rigs.inc}

procedure TDesignFrame.ExportToModel;
begin
  if ssShift in GetKeyShiftState then
    ExportToModelWithOptions(0 {suChangeCastleDataToRelative}, false, false)
  else
    ShowExportModelDialog;
end;

function TDesignFrame.DesignerCanCopy: Boolean;
var
  Sel: TComponent;
begin
  Sel := GetSelectedComponent(false);
  Result := (Sel <> nil) and (not (csSubComponent in Sel.ComponentStyle));
end;

procedure TDesignFrame.DesignerSelectOnlyComponent(const AComponent: TComponent);
begin
  SelectedComponent := AComponent;
end;

function TDesignFrame.DesignerUniqueName(const BaseName: String): String;
begin
  if DesignOwner <> nil then
    Result := ProposeComponentName(TComponent, DesignOwner, StripNumericSuffix(BaseName))
  else
    Result := BaseName;
end;

procedure TDesignFrame.UpdateUIScalingButton;
var
  CalculatedUIScale: Single;
  NewCaption, NewHint: String;
begin
  if (ButtonUIScaling = nil) or (CastleControl = nil) or (CastleControl.Container = nil) then
    Exit;
  if CastleControl.Container.UnscaledWidth > 0 then
    CalculatedUIScale := CastleControl.Container.Width / CastleControl.Container.UnscaledWidth
  else
    CalculatedUIScale := 1.0;
  NewCaption := 'UI: ' + IntToStr(Round(CalculatedUIScale * 100)) + '%';
  NewHint := UIScalingStatusToString(true) + NL +
    'Click: Open Configure User Interface Scaling dialog' + NL +
    'Shift-click: Cycle UI Scaling mode (Enclose -> Fit -> None)';
  if ButtonUIScaling.Caption <> NewCaption then
    ButtonUIScaling.Caption := NewCaption;
  if ButtonUIScaling.Hint <> NewHint then
    ButtonUIScaling.Hint := NewHint;
end;

procedure TDesignFrame.ButtonUIScalingClick(Sender: TObject);
begin
  if (CastleControl = nil) or (CastleControl.Container = nil) then
    Exit;
  if ssShift in GetKeyShiftState then
  begin
    if CastleControl.Container.UIReferenceWidth <= 0 then
      CastleControl.Container.UIReferenceWidth := 1600;
    if CastleControl.Container.UIReferenceHeight <= 0 then
      CastleControl.Container.UIReferenceHeight := 900;
    case CastleControl.Container.UIScaling of
      usEncloseReferenceSize:
        CastleControl.Container.UIScaling := usFitReferenceSize;
      usFitReferenceSize:
        CastleControl.Container.UIScaling := usNone;
      else
        CastleControl.Container.UIScaling := usEncloseReferenceSize;
    end;
    UpdateUIScalingButton;
    CastleControl.Invalidate;
  end else
    ShowConfigureUIScalingDialog;
end;

procedure TDesignFrame.ShowConfigureUIScalingDialog;
var
  Dlg: TForm;
  LblDesc, LblRefW, LblRefH, LblExpScale, LblNote: TLabel;
  RadioMode: TRadioGroup;
  SpinRefW, SpinRefH, SpinExpScale: TFloatSpinEdit;
  BtnPanel: TButtonPanel;
begin
  if (CastleControl = nil) or (CastleControl.Container = nil) then
    Exit;

  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := 'Configure User Interface Scaling';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 500;
    Dlg.ClientHeight := 420;

    LblDesc := TLabel.Create(Dlg);
    LblDesc.Parent := Dlg;
    LblDesc.Left := 14;
    LblDesc.Top := 12;
    LblDesc.Width := 472;
    LblDesc.WordWrap := true;
    LblDesc.AutoSize := true;
    LblDesc.Caption :=
      'User interface scaling simulates a window of a particular size by adjusting the ' +
      'coordinates internally used by the UI controls. In effect, you can set hardcoded ' +
      'values for controls sizes, and they will take the same portion of the final window. ' +
      'You should still carefully set the anchors of your UI controls, as the final window ' +
      'may have various aspect ratios.';

    RadioMode := TRadioGroup.Create(Dlg);
    RadioMode.Parent := Dlg;
    RadioMode.Left := 14;
    RadioMode.Top := 92;
    RadioMode.Width := 472;
    RadioMode.Height := 168;
    RadioMode.Caption := 'UI Scaling Mode';
    RadioMode.Items.Add('No user interface scaling (usNone)');
    RadioMode.Items.Add('Window fits inside the simulated area size (usFitReferenceSize)');
    RadioMode.Items.Add('Window encloses simulated area size — Recommended (usEncloseReferenceSize)');
    RadioMode.Items.Add('Window encloses simulated area size, auto-orientation (usEncloseReferenceSizeAutoOrientation)');
    RadioMode.Items.Add('Explicit scale multiplier (usExplicitScale)');
    RadioMode.Items.Add('DPI-based physical scale (usDpiScale)');
    case CastleControl.Container.UIScaling of
      usNone: RadioMode.ItemIndex := 0;
      usFitReferenceSize: RadioMode.ItemIndex := 1;
      usEncloseReferenceSize: RadioMode.ItemIndex := 2;
      usEncloseReferenceSizeAutoOrientation: RadioMode.ItemIndex := 3;
      usExplicitScale: RadioMode.ItemIndex := 4;
      usDpiScale: RadioMode.ItemIndex := 5;
      else RadioMode.ItemIndex := 2;
    end;

    LblRefW := TLabel.Create(Dlg);
    LblRefW.Parent := Dlg;
    LblRefW.Left := 14;
    LblRefW.Top := 274;
    LblRefW.Caption := 'Reference Width (px):';

    SpinRefW := TFloatSpinEdit.Create(Dlg);
    SpinRefW.Parent := Dlg;
    SpinRefW.Left := 156;
    SpinRefW.Top := 270;
    SpinRefW.Width := 90;
    SpinRefW.DecimalPlaces := 0;
    SpinRefW.Increment := 80;
    SpinRefW.MinValue := 64;
    SpinRefW.MaxValue := 16384;
    if CastleControl.Container.UIReferenceWidth > 0 then
      SpinRefW.Value := CastleControl.Container.UIReferenceWidth
    else
      SpinRefW.Value := 1600;

    LblRefH := TLabel.Create(Dlg);
    LblRefH.Parent := Dlg;
    LblRefH.Left := 264;
    LblRefH.Top := 274;
    LblRefH.Caption := 'Reference Height (px):';

    SpinRefH := TFloatSpinEdit.Create(Dlg);
    SpinRefH.Parent := Dlg;
    SpinRefH.Left := 396;
    SpinRefH.Top := 270;
    SpinRefH.Width := 90;
    SpinRefH.DecimalPlaces := 0;
    SpinRefH.Increment := 60;
    SpinRefH.MinValue := 64;
    SpinRefH.MaxValue := 16384;
    if CastleControl.Container.UIReferenceHeight > 0 then
      SpinRefH.Value := CastleControl.Container.UIReferenceHeight
    else
      SpinRefH.Value := 900;

    LblExpScale := TLabel.Create(Dlg);
    LblExpScale.Parent := Dlg;
    LblExpScale.Left := 14;
    LblExpScale.Top := 310;
    LblExpScale.Caption := 'Explicit Scale (usExplicitScale):';

    SpinExpScale := TFloatSpinEdit.Create(Dlg);
    SpinExpScale.Parent := Dlg;
    SpinExpScale.Left := 210;
    SpinExpScale.Top := 306;
    SpinExpScale.Width := 90;
    SpinExpScale.DecimalPlaces := 2;
    SpinExpScale.Increment := 0.25;
    SpinExpScale.MinValue := 0.10;
    SpinExpScale.MaxValue := 10.0;
    if CastleControl.Container.UIExplicitScale > 0 then
      SpinExpScale.Value := CastleControl.Container.UIExplicitScale
    else
      SpinExpScale.Value := 1.0;

    LblNote := TLabel.Create(Dlg);
    LblNote.Parent := Dlg;
    LblNote.Left := 14;
    LblNote.Top := 344;
    LblNote.Width := 472;
    LblNote.WordWrap := true;
    LblNote.Caption :=
      '(From code, you can control this using Window.Container.UIScalingXxx properties or data/CastleSettings.xml.)';

    BtnPanel := TButtonPanel.Create(Dlg);
    BtnPanel.Parent := Dlg;
    BtnPanel.ShowButtons := [pbOK, pbCancel];

    if Dlg.ShowModal = mrOk then
    begin
      CastleControl.Container.UIReferenceWidth := SpinRefW.Value;
      CastleControl.Container.UIReferenceHeight := SpinRefH.Value;
      CastleControl.Container.UIExplicitScale := SpinExpScale.Value;
      case RadioMode.ItemIndex of
        0: CastleControl.Container.UIScaling := usNone;
        1: CastleControl.Container.UIScaling := usFitReferenceSize;
        2: CastleControl.Container.UIScaling := usEncloseReferenceSize;
        3: CastleControl.Container.UIScaling := usEncloseReferenceSizeAutoOrientation;
        4: CastleControl.Container.UIScaling := usExplicitScale;
        5: CastleControl.Container.UIScaling := usDpiScale;
      end;
      UpdateUIScalingButton;
      CastleControl.Invalidate;
    end;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.ButtonUIImageNativeSizeClick(Sender: TObject);
var
  Mult: Single;
begin
  if ssShift in GetKeyShiftState then
    Mult := 0.5
  else
  if ssCtrl in GetKeyShiftState then
    Mult := 2.0
  else
    Mult := 1.0;
  SetSelectedUIImageNativeSize(Mult);
end;

procedure TDesignFrame.SetSelectedUIImageNativeSize(const ScaleMultiplier: Single);
var
  Selected: TComponentList;
  SelectedCount, I, UpdatedCount: Integer;
  ImgCtrl: TCastleImageControl;
  BtnCtrl: TCastleButton;
  Img: TEncodedImage;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount = 0 then
      Exit;
    UpdatedCount := 0;
    for I := 0 to SelectedCount - 1 do
    begin
      if IsComponentLocked(Selected[I]) then
        Continue;
      if Selected[I] is TCastleImageControl then
      begin
        ImgCtrl := TCastleImageControl(Selected[I]);
        Img := ImgCtrl.Content.Image;
        if (Img <> nil) and (Img.Width > 0) and (Img.Height > 0) then
        begin
          ImgCtrl.FullSize := false;
          ImgCtrl.WidthFraction := 0;
          ImgCtrl.HeightFraction := 0;
          ImgCtrl.Stretch := true;
          ImgCtrl.Width := Max(1, Round(Img.Width * ScaleMultiplier));
          ImgCtrl.Height := Max(1, Round(Img.Height * ScaleMultiplier));
          Inc(UpdatedCount);
        end;
      end else
      if Selected[I] is TCastleButton then
      begin
        BtnCtrl := TCastleButton(Selected[I]);
        Img := BtnCtrl.CustomBackgroundNormal.Image;
        if (Img <> nil) and (Img.Width > 0) and (Img.Height > 0) then
        begin
          BtnCtrl.FullSize := false;
          BtnCtrl.AutoSize := false;
          BtnCtrl.WidthFraction := 0;
          BtnCtrl.HeightFraction := 0;
          BtnCtrl.Width := Max(1, Round(Img.Width * ScaleMultiplier));
          BtnCtrl.Height := Max(1, Round(Img.Height * ScaleMultiplier));
          Inc(UpdatedCount);
        end;
      end;
    end;
    if UpdatedCount > 0 then
      ModifiedOutsideObjectInspector('Set Size From Current Image', ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

function TDesignFrame.CurrentDesignOwner: TComponent;
begin
  Result := DesignOwner;
end;

procedure TDesignFrame.RefreshAfterMcpModify(const UndoComment: String);
begin
  if FDesignRoot = nil then
    Exit;
  UpdateDesign;
  UpdateSelectedControl;
  ModifiedOutsideObjectInspector(UndoComment, ucHigh);
end;

function TDesignFrame.McpDeleteComponent(const TargetComp: TComponent;
  out ErrorReason: String): Boolean;
begin
  ErrorReason := '';
  if TargetComp = nil then
  begin
    ErrorReason := 'Target component is nil.';
    Exit(false);
  end;
  if not Deletable(TargetComp) then
  begin
    ErrorReason := Format('Component "%s" cannot be deleted.', [TargetComp.Name]);
    Exit(false);
  end;
  ControlsTree.ClearSelection;
  FreeComponentRecursively(TargetComp);
  UpdateDesign;
  UpdateSelectedControl;
  Result := true;
end;

function TDesignFrame.McpUndoRedo(const IsRedo: Boolean;
  out ExecutedComment: String): Boolean;
begin
  ExecutedComment := '';
  if UndoSystem = nil then
    Exit(false);
  if IsRedo then
  begin
    if not UndoSystem.IsRedoPossible then
      Exit(false);
    ExecutedComment := UndoSystem.RedoComment;
    PerformRedo;
    Result := true;
  end else
  begin
    if not UndoSystem.IsUndoPossible then
      Exit(false);
    ExecutedComment := UndoSystem.UndoComment;
    PerformUndo;
    Result := true;
  end;
end;

function TDesignFrame.McpCaptureViewportImage: TRGBImage;
begin
  if (CastleControl <> nil) and (CastleControl.Container <> nil) and
     CastleControl.Container.GLInitialized then
    Result := CastleControl.Container.SaveScreen
  else
    Result := nil;
end;

function TDesignFrame.SandboxesStorageFileName: String;
var
  DataDirPath, ProjDirPath: String;
begin
  Result := '';
  if ApplicationDataOverride <> '' then
  begin
    DataDirPath := ExcludeTrailingPathDelimiter(UriToFilenameSafe(ApplicationDataOverride));
    ProjDirPath := ExtractFileDir(DataDirPath);
    if ProjDirPath <> '' then
      Result := InclPathDelim(ProjDirPath) +
        'castle-engine-output' + PathDelim + 'editor-sandboxes.json';
  end;
end;

function TDesignFrame.LiveDesignSerializedJson: String;
var
  InspectorType: TInspectorType;
begin
  if FDesignRoot = nil then
    Exit('');
  for InspectorType in TInspectorType do
    Inspector[InspectorType].SaveChanges;
  Result := ComponentToString(FDesignRoot);
end;

procedure TDesignFrame.SaveSandboxesCallback(Sender: TObject);
var
  StorageFile: String;
begin
  StorageFile := SandboxesStorageFileName;
  if (FSandboxManager <> nil) and (StorageFile <> '') then
  begin
    FSandboxManager.SaveToFile(StorageFile);
    FSandboxesLoadedFile := StorageFile;
  end;
end;

procedure TDesignFrame.ApplySerializedDesignJson(
  const NewSerializedJson, UndoComment: String);
var
  InspectorType: TInspectorType;
  SavedSel: TSavedSelection;
  LoadInfo: TInternalComponentLoadInfo;
  NewDesignOwner, NewDesignRoot: TComponent;
begin
  if Trim(NewSerializedJson) = '' then
    Exit;

  for InspectorType in TInspectorType do
    Inspector[InspectorType].SaveChanges;

  SavedSel := GetSavedSelection;
  LoadInfo := TInternalComponentLoadInfo.Create;
  try
    LoadInfo.PreserveDataAcrossUndo := DesignOwner;
    NewDesignOwner := TComponent.Create(Self);
    NewDesignRoot := InternalStringToComponent(NewSerializedJson, NewDesignOwner, LoadInfo);
    OpenDesign(NewDesignRoot, NewDesignOwner, FDesignUrl);
  finally
    FreeAndNil(LoadInfo);
  end;

  RestoreSavedSelection(SavedSel);
  ModifiedOutsideObjectInspector(UndoComment, ucHigh);
end;

procedure TDesignFrame.ShowDesignSandboxesAndDiffDialog;
var
  StorageFile: String;
  Dlg: TDesignSandboxDiffForm;
begin
  if FDesignRoot = nil then
  begin
    InfoBox('Open or create a design first to manage Design Sandboxes and inspect Visual Diffs.');
    Exit;
  end;

  StorageFile := SandboxesStorageFileName;
  if (StorageFile <> '') and (FSandboxesLoadedFile <> StorageFile) then
  begin
    FSandboxManager.LoadFromFile(StorageFile);
    FSandboxesLoadedFile := StorageFile;
  end;

  Dlg := TDesignSandboxDiffForm.CreateDialog(
    Self,
    FSandboxManager,
    FDesignUrl,
    FDesignRoot,
    @LiveDesignSerializedJson,
    @SaveSandboxesCallback,
    @ApplySerializedDesignJson);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSandboxesDiffClick(Sender: TObject);
begin
  ShowDesignSandboxesAndDiffDialog;
end;

procedure TDesignFrame.CreateTerrainBrushToolbar;
const
  ToolCaptions: array [TTerrainEditorBrushTool] of String = (
    'Raise', 'Lower', 'Smooth', 'Flatten',
    'L1 (R)', 'L2 (G)', 'L3 (B)', 'L4 (A)'
  );
  ToolHints: array [TTerrainEditorBrushTool] of String = (
    'Sculpt Raise Height (Hotkey: 1 | Hold Shift to Smooth, Ctrl to Lower)',
    'Sculpt Lower Height (Hotkey: 2 | Hold Shift to Smooth, Ctrl to Raise)',
    'Smooth Composite Terrain Surface (Hotkey: 3)',
    'Flatten Terrain Surface to Initial Click Elevation (Hotkey: 4)',
    'Paint Layer 1 Weight — Splatmap Red Channel (Hotkey: 5)',
    'Paint Layer 2 Weight — Splatmap Green Channel (Hotkey: 6)',
    'Paint Layer 3 Weight — Splatmap Blue Channel (Hotkey: 7)',
    'Paint Layer 4 Weight — Splatmap Alpha Channel (Hotkey: 8)'
  );
var
  T: TTerrainEditorBrushTool;
  LblRad, LblStr: TLabel;
begin
  PanelTerrainBrush := TPanel.Create(Self);
  PanelTerrainBrush.Align := alTop;
  PanelTerrainBrush.AutoSize := true;
  PanelTerrainBrush.BevelOuter := bvNone;
  PanelTerrainBrush.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  PanelTerrainBrush.ChildSizing.ControlsPerLine := 20;
  PanelTerrainBrush.ChildSizing.HorizontalSpacing := 4;
  PanelTerrainBrush.ChildSizing.LeftRightSpacing := 6;
  PanelTerrainBrush.ChildSizing.TopBottomSpacing := 3;
  PanelTerrainBrush.Visible := false;
  PanelTerrainBrush.Parent := PanelMiddle;
  if PanelMiddleTop.Parent = PanelMiddle then
    PanelMiddle.SetControlIndex(PanelTerrainBrush,
      PanelMiddle.GetControlIndex(PanelMiddleTop) + 1);

  for T := Low(TTerrainEditorBrushTool) to High(TTerrainEditorBrushTool) do
  begin
    ButtonTerrainTools[T] := TSpeedButton.Create(Self);
    ButtonTerrainTools[T].Caption := ToolCaptions[T];
    ButtonTerrainTools[T].Hint := ToolHints[T];
    ButtonTerrainTools[T].ShowHint := true;
    ButtonTerrainTools[T].GroupIndex := 904;
    ButtonTerrainTools[T].AllowAllUp := false;
    ButtonTerrainTools[T].Tag := Ord(T);
    ButtonTerrainTools[T].AutoSize := true;
    ButtonTerrainTools[T].Constraints.MinHeight := 28;
    ButtonTerrainTools[T].Constraints.MinWidth := 48;
    ButtonTerrainTools[T].Down := T = FTerrainBrushTool;
    ButtonTerrainTools[T].OnClick := @ButtonTerrainToolClick;
    ButtonTerrainTools[T].Parent := PanelTerrainBrush;
  end;

  LblRad := TLabel.Create(Self);
  LblRad.Caption := 'Radius:';
  LblRad.Layout := tlCenter;
  LblRad.BorderSpacing.Left := 6;
  LblRad.Parent := PanelTerrainBrush;

  SpinTerrainRadius := TFloatSpinEdit.Create(Self);
  SpinTerrainRadius.DecimalPlaces := 1;
  SpinTerrainRadius.MinValue := 0.5;
  SpinTerrainRadius.MaxValue := 500.0;
  SpinTerrainRadius.Increment := 1.0;
  SpinTerrainRadius.Value := FTerrainBrushRadius;
  SpinTerrainRadius.Width := 64;
  SpinTerrainRadius.Hint := '3D world-space brush radius (Shortcuts: [ / ] when Terrain Brush is active)';
  SpinTerrainRadius.ShowHint := true;
  SpinTerrainRadius.OnChange := @SpinTerrainRadiusChange;
  SpinTerrainRadius.Parent := PanelTerrainBrush;

  LblStr := TLabel.Create(Self);
  LblStr.Caption := 'Strength:';
  LblStr.Layout := tlCenter;
  LblStr.BorderSpacing.Left := 4;
  LblStr.Parent := PanelTerrainBrush;

  SpinTerrainStrength := TFloatSpinEdit.Create(Self);
  SpinTerrainStrength.DecimalPlaces := 2;
  SpinTerrainStrength.MinValue := 0.05;
  SpinTerrainStrength.MaxValue := 20.0;
  SpinTerrainStrength.Increment := 0.10;
  SpinTerrainStrength.Value := FTerrainBrushStrength;
  SpinTerrainStrength.Width := 64;
  SpinTerrainStrength.Hint := 'Height sculpt step (units) or Splatmap paint opacity (0..1) per brush stamp';
  SpinTerrainStrength.ShowHint := true;
  SpinTerrainStrength.OnChange := @SpinTerrainStrengthChange;
  SpinTerrainStrength.Parent := PanelTerrainBrush;

  ButtonTerrainAutoSplat := TSpeedButton.Create(Self);
  ButtonTerrainAutoSplat.Caption := 'Auto-Splat';
  ButtonTerrainAutoSplat.Hint := 'Populate initial 4-channel RGBA splatmap from current procedural Height1/Height2 & SteepEmphasize slope weights';
  ButtonTerrainAutoSplat.ShowHint := true;
  ButtonTerrainAutoSplat.AutoSize := true;
  ButtonTerrainAutoSplat.Constraints.MinHeight := 28;
  ButtonTerrainAutoSplat.BorderSpacing.Left := 6;
  ButtonTerrainAutoSplat.OnClick := @ButtonTerrainAutoSplatClick;
  ButtonTerrainAutoSplat.Parent := PanelTerrainBrush;

  ButtonTerrainSaveMaps := TSpeedButton.Create(Self);
  ButtonTerrainSaveMaps.Caption := 'Save Maps';
  ButtonTerrainSaveMaps.Hint := 'Export sculpted Heightmap PNG and painted RGBA Splatmap PNG into castle-data:/terrains/ and assign Url / SplatmapUrl';
  ButtonTerrainSaveMaps.ShowHint := true;
  ButtonTerrainSaveMaps.AutoSize := true;
  ButtonTerrainSaveMaps.Constraints.MinHeight := 28;
  ButtonTerrainSaveMaps.OnClick := @ButtonTerrainSaveMapsClick;
  ButtonTerrainSaveMaps.Parent := PanelTerrainBrush;

  LabelTerrainBrushStatus := TLabel.Create(Self);
  LabelTerrainBrushStatus.Caption := 'LMB: Paint | Shift: Smooth | Ctrl: Invert | [ / ]: Radius';
  LabelTerrainBrushStatus.Layout := tlCenter;
  LabelTerrainBrushStatus.BorderSpacing.Left := 8;
  LabelTerrainBrushStatus.Parent := PanelTerrainBrush;
end;

function FindFirstTerrainRecursive(const RootComp: TComponent): TCastleTerrain;
var
  I: Integer;
  T: TCastleTransform;
begin
  Result := nil;
  if RootComp = nil then
    Exit;
  if RootComp is TCastleTerrain then
    Exit(TCastleTerrain(RootComp));
  if RootComp is TCastleViewport then
  begin
    Result := FindFirstTerrainRecursive(TCastleViewport(RootComp).Items);
    if Result <> nil then
      Exit;
  end;
  if RootComp is TCastleTransform then
  begin
    T := TCastleTransform(RootComp);
    for I := 0 to T.Count - 1 do
      if not (csTransient in T[I].ComponentStyle) then
      begin
        Result := FindFirstTerrainRecursive(T[I]);
        if Result <> nil then
          Exit;
      end;
  end;
  if RootComp is TCastleUserInterface then
  begin
    for I := 0 to TCastleUserInterface(RootComp).ControlsCount - 1 do
      if not (csTransient in TCastleUserInterface(RootComp).Controls[I].ComponentStyle) then
      begin
        Result := FindFirstTerrainRecursive(TCastleUserInterface(RootComp).Controls[I]);
        if Result <> nil then
          Exit;
      end;
  end;
end;

function TDesignFrame.ActiveBrushTerrain: TCastleTerrain;
var
  WalkT: TCastleTransform;
begin
  Result := nil;
  WalkT := CurrentTransform;
  while WalkT <> nil do
  begin
    if WalkT is TCastleTerrain then
      Exit(TCastleTerrain(WalkT));
    WalkT := WalkT.Parent;
  end;
  Result := FindFirstTerrainRecursive(FDesignRoot);
end;

procedure TDesignFrame.UpdateTerrainBrushToolbarUI;
var
  T: TTerrainEditorBrushTool;
  TargetTerrain: TCastleTerrain;
begin
  if ButtonTerrainBrushMode <> nil then
    ButtonTerrainBrushMode.Down := FTerrainBrushActive;
  if PanelTerrainBrush <> nil then
    PanelTerrainBrush.Visible := FTerrainBrushActive;
  for T := Low(TTerrainEditorBrushTool) to High(TTerrainEditorBrushTool) do
    if ButtonTerrainTools[T] <> nil then
      ButtonTerrainTools[T].Down := T = FTerrainBrushTool;
  if LabelTerrainBrushStatus <> nil then
  begin
    TargetTerrain := ActiveBrushTerrain;
    if TargetTerrain <> nil then
      LabelTerrainBrushStatus.Caption := Format(
        'Target: %s | LMB: Paint | Shift: Smooth | Ctrl: Invert | [ / ]: Radius',
        [TargetTerrain.Name])
    else
      LabelTerrainBrushStatus.Caption :=
        'No TCastleTerrain in design — add Terrain (Experimental) first';
  end;
end;

procedure TDesignFrame.SetTerrainBrushActive(const AActive: Boolean);
var
  TargetTerrain: TCastleTerrain;
begin
  if FTerrainBrushActive = AActive then
    Exit;
  FTerrainBrushActive := AActive;
  FTerrainBrushMouseDown := false;
  FTerrainBrushHasHover := false;

  if FTerrainBrushActive then
  begin
    if FScatterBrushActive then
      SetScatterBrushActive(false);
    if Mode = moInteract then
      Mode := moSelect;
    if TransformManipulate <> nil then
      TransformManipulate.Mode := mmSelect;
    TargetTerrain := ActiveBrushTerrain;
    if (TargetTerrain <> nil) and (CurrentTransform <> TargetTerrain) then
      DesignerSelectOnlyComponent(TargetTerrain);
  end else
  begin
    if TransformManipulate <> nil then
    begin
      case Mode of
        moTranslate: TransformManipulate.Mode := mmTranslate;
        moRotate: TransformManipulate.Mode := mmRotate;
        moScale: TransformManipulate.Mode := mmScale;
        moUniversal: TransformManipulate.Mode := mmUniversal;
        else TransformManipulate.Mode := mmSelect;
      end;
    end;
  end;
  UpdateTerrainBrushToolbarUI;
end;

procedure TDesignFrame.ToggleTerrainBrushMode;
begin
  SetTerrainBrushActive(not FTerrainBrushActive);
end;

procedure TDesignFrame.SelectTerrainBrushTool(const ATool: TTerrainEditorBrushTool);
begin
  FTerrainBrushTool := ATool;
  UpdateTerrainBrushToolbarUI;
end;

procedure TDesignFrame.AdjustTerrainBrushRadius(const Factor: Single);
begin
  FTerrainBrushRadius := Clamped(FTerrainBrushRadius * Factor, 0.5, 500.0);
  if SpinTerrainRadius <> nil then
    SpinTerrainRadius.Value := FTerrainBrushRadius;
end;

procedure TDesignFrame.ApplyTerrainBrushAtWorldPoint(const HitWorldPt: TVector3;
  const Modifiers: TModifierKeys);
var
  Terrain: TCastleTerrain;
  SculptMode: TTerrainSculptBrushMode;
  OldData: TCastleTerrainData;
  SplatLayerIdx: Integer;
begin
  Terrain := ActiveBrushTerrain;
  if (Terrain = nil) or (DesignOwner = nil) then
    Exit;

  if FTerrainBrushTool in [tebtRaise, tebtLower, tebtSmooth, tebtFlatten] then
  begin
    case FTerrainBrushTool of
      tebtRaise:   SculptMode := tsbmRaise;
      tebtLower:   SculptMode := tsbmLower;
      tebtSmooth:  SculptMode := tsbmSmooth;
      tebtFlatten: SculptMode := tsbmFlatten;
      else         SculptMode := tsbmRaise;
    end;
    if mkShift in Modifiers then
      SculptMode := tsbmSmooth
    else if mkCtrl in Modifiers then
    begin
      if SculptMode = tsbmRaise then
        SculptMode := tsbmLower
      else if SculptMode = tsbmLower then
        SculptMode := tsbmRaise;
    end;

    OldData := Terrain.Data;
    Terrain.SculptHeightAtWorldPoint(HitWorldPt, FTerrainBrushRadius,
      SculptMode, FTerrainBrushStrength, FTerrainFlattenTargetY, DesignOwner, 128);
    if Terrain.Data <> OldData then
      UpdateDesign;
  end else
  begin
    SplatLayerIdx := (Ord(FTerrainBrushTool) - Ord(tebtSplat1)) + 1;
    if (mkShift in Modifiers) and (SplatLayerIdx > 1) then
      SplatLayerIdx := 1;
    Terrain.PaintSplatmapAtWorldPoint(HitWorldPt, FTerrainBrushRadius,
      SplatLayerIdx, Clamped(FTerrainBrushStrength, 0.05, 1.0), 128);
  end;
end;

function EncodeImageToPngDataUri(const Img: TEncodedImage): String;
var
  PngStream: TMemoryStream;
  B64Out: TStringStream;
  B64Stream: TBase64EncodingStream;
begin
  Result := '';
  if Img = nil then
    Exit;
  PngStream := TMemoryStream.Create;
  try
    CastleImages.SaveImage(Img, 'image/png', PngStream);
    PngStream.Position := 0;
    B64Out := TStringStream.Create('');
    try
      B64Stream := TBase64EncodingStream.Create(B64Out);
      try
        if PngStream.Size > 0 then
          B64Stream.CopyFrom(PngStream, PngStream.Size);
        B64Stream.Flush;
      finally
        FreeAndNil(B64Stream);
      end;
      Result := 'data:image/png;base64,' + B64Out.DataString;
    finally
      FreeAndNil(B64Out);
    end;
  finally
    FreeAndNil(PngStream);
  end;
end;

function FindActiveEditableTerrainImage(const DataNode: TCastleTerrainData): TCastleTerrainImage;
begin
  Result := nil;
  if DataNode is TCastleTerrainImage then
    Exit(TCastleTerrainImage(DataNode));
  if DataNode is TCastleTerrainCombine then
  begin
    if TCastleTerrainCombine(DataNode).Data2 is TCastleTerrainImage then
      Exit(TCastleTerrainImage(TCastleTerrainCombine(DataNode).Data2));
    if TCastleTerrainCombine(DataNode).Data1 is TCastleTerrainImage then
      Exit(TCastleTerrainImage(TCastleTerrainCombine(DataNode).Data1));
  end;
end;

procedure TDesignFrame.FlushTerrainBrushStrokePersistence(const Terrain: TCastleTerrain);
var
  ImgLayer: TCastleTerrainImage;
  GrayByte: TGrayscaleImage;
  SplatImg: TRGBAlphaImage;
  X, Y: Integer;
begin
  if Terrain = nil then
    Exit;

  ImgLayer := FindActiveEditableTerrainImage(Terrain.Data);
  if (ImgLayer <> nil) and (ImgLayer.Image <> nil) then
  begin
    if (ImgLayer.Url <> '') and (Pos('data:', ImgLayer.Url) <> 1) then
      ImgLayer.SaveImage(ImgLayer.Url)
    else
    begin
      GrayByte := TGrayscaleImage.Create(ImgLayer.Image.Width, ImgLayer.Image.Height);
      try
        for Y := 0 to Integer(ImgLayer.Image.Height) - 1 do
          for X := 0 to Integer(ImgLayer.Image.Width) - 1 do
            GrayByte.PixelPtr(X, Y)^ := Round(
              Clamped(ImgLayer.Image.PixelPtr(X, Y)^, 0.0, 1.0) * 255.0);
        ImgLayer.Url := EncodeImageToPngDataUri(GrayByte);
      finally
        FreeAndNil(GrayByte);
      end;
    end;
  end;

  SplatImg := Terrain.SplatmapImage;
  if (SplatImg <> nil) and ((SplatImg.Width > 1) or (SplatImg.Height > 1)) then
  begin
    if (Terrain.SplatmapUrl <> '') and (Pos('data:', Terrain.SplatmapUrl) <> 1) then
      Terrain.SaveSplatmap(Terrain.SplatmapUrl)
    else
      Terrain.SplatmapUrl := EncodeImageToPngDataUri(SplatImg);
  end;
end;

procedure TDesignFrame.SaveActiveTerrainMapsToProjectData;
var
  Terrain: TCastleTerrain;
  ImgLayer: TCastleTerrainImage;
  SplatImg: TRGBAlphaImage;
  DataDirPath, TerrainsDirPath, BaseTerrainName, HeightUrl, SplatUrl, SavedMsg: String;
begin
  Terrain := ActiveBrushTerrain;
  if Terrain = nil then
  begin
    InfoBox('Select or add a TCastleTerrain component first.');
    Exit;
  end;

  if ApplicationDataOverride = '' then
  begin
    InfoBox('Open a Castle Game Engine project first so maps can be saved into castle-data:/terrains/.');
    Exit;
  end;

  DataDirPath := ExcludeTrailingPathDelimiter(UriToFilenameSafe(ApplicationDataOverride));
  TerrainsDirPath := IncludeTrailingPathDelimiter(DataDirPath) + 'terrains';
  ForceDirectories(TerrainsDirPath);

  if Terrain.Name <> '' then
    BaseTerrainName := Terrain.Name
  else
    BaseTerrainName := 'terrain';

  SavedMsg := '';
  ImgLayer := FindActiveEditableTerrainImage(Terrain.Data);
  if (ImgLayer <> nil) and (ImgLayer.Image <> nil) then
  begin
    HeightUrl := 'castle-data:/terrains/' + BaseTerrainName + '_height.png';
    ImgLayer.SaveImage(HeightUrl);
    SavedMsg := SavedMsg + '  - Heightmap: ' + HeightUrl + NL;
  end;

  SplatImg := Terrain.SplatmapImage;
  if (SplatImg <> nil) and ((SplatImg.Width > 1) or (SplatImg.Height > 1)) then
  begin
    SplatUrl := 'castle-data:/terrains/' + BaseTerrainName + '_splat.png';
    Terrain.SaveSplatmap(SplatUrl);
    SavedMsg := SavedMsg + '  - Splatmap: ' + SplatUrl + NL;
  end;

  if SavedMsg = '' then
  begin
    InfoBox('Sculpt height or paint splatmap layers (or click Auto-Splat) first to generate terrain maps.');
    Exit;
  end;

  ModifiedOutsideObjectInspector('Save Terrain Maps for ' + BaseTerrainName, ucHigh);
  InfoBox('Saved terrain textures to project data:' + NL + SavedMsg);
end;

procedure TDesignFrame.MenuTreeViewItemTerrainBrushModeClick(Sender: TObject);
begin
  ToggleTerrainBrushMode;
end;

procedure TDesignFrame.ButtonTerrainBrushModeClick(Sender: TObject);
begin
  ToggleTerrainBrushMode;
end;

procedure TDesignFrame.ButtonTerrainToolClick(Sender: TObject);
begin
  if Sender is TComponent then
    SelectTerrainBrushTool(TTerrainEditorBrushTool(
      Clamped(TComponent(Sender).Tag, 0, Ord(High(TTerrainEditorBrushTool)))));
end;

procedure TDesignFrame.SpinTerrainRadiusChange(Sender: TObject);
begin
  if SpinTerrainRadius <> nil then
    FTerrainBrushRadius := Max(0.5, SpinTerrainRadius.Value);
end;

procedure TDesignFrame.SpinTerrainStrengthChange(Sender: TObject);
begin
  if SpinTerrainStrength <> nil then
    FTerrainBrushStrength := Max(0.05, SpinTerrainStrength.Value);
end;

procedure TDesignFrame.ButtonTerrainAutoSplatClick(Sender: TObject);
var
  Terrain: TCastleTerrain;
begin
  Terrain := ActiveBrushTerrain;
  if Terrain = nil then
  begin
    InfoBox('Select or add a TCastleTerrain component first.');
    Exit;
  end;
  Terrain.GenerateSplatmapFromProceduralLayers(128, 128);
  FlushTerrainBrushStrokePersistence(Terrain);
  ModifiedOutsideObjectInspector('Auto-Generate Splatmap on ' + Terrain.Name, ucHigh);
end;

procedure TDesignFrame.ButtonTerrainSaveMapsClick(Sender: TObject);
begin
  SaveActiveTerrainMapsToProjectData;
end;

{ PCG / Foliage Scatter Brush Mode (Phase 281) ------------------------------- }

procedure TDesignFrame.CreateScatterBrushToolbar;
var
  LblRad, LblSpace, LblCount, LblSlope: TLabel;
begin
  PanelScatterBrush := TPanel.Create(Self);
  PanelScatterBrush.Align := alTop;
  PanelScatterBrush.AutoSize := true;
  PanelScatterBrush.BevelOuter := bvNone;
  PanelScatterBrush.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  PanelScatterBrush.ChildSizing.ControlsPerLine := 22;
  PanelScatterBrush.ChildSizing.HorizontalSpacing := 4;
  PanelScatterBrush.ChildSizing.LeftRightSpacing := 6;
  PanelScatterBrush.ChildSizing.TopBottomSpacing := 3;
  PanelScatterBrush.Visible := false;
  PanelScatterBrush.Parent := PanelMiddle;
  if PanelMiddleTop.Parent = PanelMiddle then
    PanelMiddle.SetControlIndex(PanelScatterBrush,
      PanelMiddle.GetControlIndex(PanelMiddleTop) + 1);

  ButtonScatterUseSelected := TSpeedButton.Create(Self);
  ButtonScatterUseSelected.Caption := 'Set Source';
  ButtonScatterUseSelected.Hint := 'Use the currently selected TCastleTransform as the scatter prototype asset';
  ButtonScatterUseSelected.ShowHint := true;
  ButtonScatterUseSelected.AutoSize := true;
  ButtonScatterUseSelected.Constraints.MinHeight := 28;
  ButtonScatterUseSelected.OnClick := @ButtonScatterUseSelectedClick;
  ButtonScatterUseSelected.Parent := PanelScatterBrush;

  ButtonScatterPaint := TSpeedButton.Create(Self);
  ButtonScatterPaint.Caption := 'Paint';
  ButtonScatterPaint.Hint := 'Paint Poisson-spaced scatter instances onto 3D surfaces (Hotkey: 1 | Hold Ctrl to Erase)';
  ButtonScatterPaint.ShowHint := true;
  ButtonScatterPaint.GroupIndex := 906;
  ButtonScatterPaint.AllowAllUp := false;
  ButtonScatterPaint.Tag := Ord(sebtPaint);
  ButtonScatterPaint.Down := true;
  ButtonScatterPaint.AutoSize := true;
  ButtonScatterPaint.Constraints.MinHeight := 28;
  ButtonScatterPaint.Constraints.MinWidth := 48;
  ButtonScatterPaint.OnClick := @ButtonScatterToolClick;
  ButtonScatterPaint.Parent := PanelScatterBrush;

  ButtonScatterErase := TSpeedButton.Create(Self);
  ButtonScatterErase.Caption := 'Erase';
  ButtonScatterErase.Hint := 'Erase unpinned scatter instances inside brush radius while preserving [Pinned] hero overrides (Hotkey: 2)';
  ButtonScatterErase.ShowHint := true;
  ButtonScatterErase.GroupIndex := 906;
  ButtonScatterErase.AllowAllUp := false;
  ButtonScatterErase.Tag := Ord(sebtErase);
  ButtonScatterErase.AutoSize := true;
  ButtonScatterErase.Constraints.MinHeight := 28;
  ButtonScatterErase.Constraints.MinWidth := 48;
  ButtonScatterErase.OnClick := @ButtonScatterToolClick;
  ButtonScatterErase.Parent := PanelScatterBrush;

  LblRad := TLabel.Create(Self);
  LblRad.Caption := 'Radius:';
  LblRad.Layout := tlCenter;
  LblRad.BorderSpacing.Left := 6;
  LblRad.Parent := PanelScatterBrush;

  SpinScatterRadius := TFloatSpinEdit.Create(Self);
  SpinScatterRadius.DecimalPlaces := 1;
  SpinScatterRadius.MinValue := 0.5;
  SpinScatterRadius.MaxValue := 500.0;
  SpinScatterRadius.Increment := 1.0;
  SpinScatterRadius.Value := FScatterSettings.Radius;
  SpinScatterRadius.Width := 60;
  SpinScatterRadius.Hint := 'Scatter brush radius in world units (Shortcuts: [ / ])';
  SpinScatterRadius.ShowHint := true;
  SpinScatterRadius.OnChange := @SpinScatterRadiusChange;
  SpinScatterRadius.Parent := PanelScatterBrush;

  LblSpace := TLabel.Create(Self);
  LblSpace.Caption := 'Spacing:';
  LblSpace.Layout := tlCenter;
  LblSpace.BorderSpacing.Left := 4;
  LblSpace.Parent := PanelScatterBrush;

  SpinScatterMinSpacing := TFloatSpinEdit.Create(Self);
  SpinScatterMinSpacing.DecimalPlaces := 1;
  SpinScatterMinSpacing.MinValue := 0.1;
  SpinScatterMinSpacing.MaxValue := 200.0;
  SpinScatterMinSpacing.Increment := 0.5;
  SpinScatterMinSpacing.Value := FScatterSettings.MinSpacing;
  SpinScatterMinSpacing.Width := 56;
  SpinScatterMinSpacing.Hint := 'Minimum Poisson clearance distance between scattered instances (shown as cyan inner ring)';
  SpinScatterMinSpacing.ShowHint := true;
  SpinScatterMinSpacing.OnChange := @SpinScatterMinSpacingChange;
  SpinScatterMinSpacing.Parent := PanelScatterBrush;

  LblCount := TLabel.Create(Self);
  LblCount.Caption := 'Count:';
  LblCount.Layout := tlCenter;
  LblCount.BorderSpacing.Left := 4;
  LblCount.Parent := PanelScatterBrush;

  SpinScatterCount := TSpinEdit.Create(Self);
  SpinScatterCount.MinValue := 1;
  SpinScatterCount.MaxValue := 64;
  SpinScatterCount.Value := FScatterSettings.CountPerStamp;
  SpinScatterCount.Width := 48;
  SpinScatterCount.Hint := 'Maximum candidate instances spawned per brush stamp';
  SpinScatterCount.ShowHint := true;
  SpinScatterCount.OnChange := @SpinScatterCountChange;
  SpinScatterCount.Parent := PanelScatterBrush;

  LblSlope := TLabel.Create(Self);
  LblSlope.Caption := 'Max Slope°:';
  LblSlope.Layout := tlCenter;
  LblSlope.BorderSpacing.Left := 4;
  LblSlope.Parent := PanelScatterBrush;

  SpinScatterMaxSlope := TFloatSpinEdit.Create(Self);
  SpinScatterMaxSlope.DecimalPlaces := 0;
  SpinScatterMaxSlope.MinValue := 0.0;
  SpinScatterMaxSlope.MaxValue := 90.0;
  SpinScatterMaxSlope.Increment := 5.0;
  SpinScatterMaxSlope.Value := FScatterSettings.MaxSlopeDeg;
  SpinScatterMaxSlope.Width := 52;
  SpinScatterMaxSlope.Hint := 'Maximum allowed surface slope angle in degrees (rejects steeper cliffs/walls)';
  SpinScatterMaxSlope.ShowHint := true;
  SpinScatterMaxSlope.OnChange := @SpinScatterMaxSlopeChange;
  SpinScatterMaxSlope.Parent := PanelScatterBrush;

  CheckScatterAlignNormal := TCheckBox.Create(Self);
  CheckScatterAlignNormal.Caption := 'Align Normal';
  CheckScatterAlignNormal.Checked := FScatterSettings.AlignToNormal;
  CheckScatterAlignNormal.Hint := 'Orient scattered instances along the hit surface normal with random yaw jitter';
  CheckScatterAlignNormal.ShowHint := true;
  CheckScatterAlignNormal.BorderSpacing.Left := 4;
  CheckScatterAlignNormal.OnChange := @CheckScatterAlignNormalChange;
  CheckScatterAlignNormal.Parent := PanelScatterBrush;

  ButtonScatterPinSelected := TSpeedButton.Create(Self);
  ButtonScatterPinSelected.Caption := 'Pin / Unpin';
  ButtonScatterPinSelected.Hint := 'Mark or unmark selected instance(s) as [Pinned] hero artist overrides so Erase and Re-Scatter preserve them untouched';
  ButtonScatterPinSelected.ShowHint := true;
  ButtonScatterPinSelected.AutoSize := true;
  ButtonScatterPinSelected.Constraints.MinHeight := 28;
  ButtonScatterPinSelected.BorderSpacing.Left := 6;
  ButtonScatterPinSelected.OnClick := @ButtonScatterPinSelectedClick;
  ButtonScatterPinSelected.Parent := PanelScatterBrush;

  ButtonScatterRescatter := TSpeedButton.Create(Self);
  ButtonScatterRescatter.Caption := 'Re-Scatter Unpinned';
  ButtonScatterRescatter.Hint := 'Regenerate all unpinned scatter instances while preserving [Pinned] manual overrides and Poisson spacing around them';
  ButtonScatterRescatter.ShowHint := true;
  ButtonScatterRescatter.AutoSize := true;
  ButtonScatterRescatter.Constraints.MinHeight := 28;
  ButtonScatterRescatter.OnClick := @ButtonScatterRescatterClick;
  ButtonScatterRescatter.Parent := PanelScatterBrush;

  LabelScatterBrushStatus := TLabel.Create(Self);
  LabelScatterBrushStatus.Caption := 'Select a prop & click Set Source | LMB: Paint | Ctrl: Erase | [ / ]: Radius';
  LabelScatterBrushStatus.Layout := tlCenter;
  LabelScatterBrushStatus.BorderSpacing.Left := 8;
  LabelScatterBrushStatus.Parent := PanelScatterBrush;
end;

procedure TDesignFrame.SetScatterPrototype(const AProto: TCastleTransform);
begin
  if FScatterPrototype = AProto then
    Exit;
  if FScatterPrototype <> nil then
    FScatterPrototype.RemoveFreeNotification(Self);
  FScatterPrototype := AProto;
  if FScatterPrototype <> nil then
    FScatterPrototype.FreeNotification(Self);
  UpdateScatterBrushToolbarUI;
end;

function TDesignFrame.EnsureScatterTargetGroup: TCastleTransform;
var
  ExistingComp: TComponent;
begin
  if (FScatterTargetGroup <> nil) and (FScatterTargetGroup.Parent <> nil) then
    Exit(FScatterTargetGroup);

  Result := nil;
  if (CurrentViewport = nil) or (DesignOwner = nil) then
    Exit;

  ExistingComp := DesignOwner.FindComponent('PCGScatterGroup');
  if ExistingComp is TCastleTransform then
  begin
    FScatterTargetGroup := TCastleTransform(ExistingComp);
    FScatterTargetGroup.FreeNotification(Self);
    Exit(FScatterTargetGroup);
  end;

  FScatterTargetGroup := TCastleTransform.Create(DesignOwner);
  FScatterTargetGroup.Name := 'PCGScatterGroup';
  FScatterTargetGroup.FreeNotification(Self);
  CurrentViewport.Items.Add(FScatterTargetGroup);
  Result := FScatterTargetGroup;
end;

procedure TDesignFrame.UpdateScatterBrushToolbarUI;
var
  TotalCount, PinnedCount, I: Integer;
  SrcName: String;
begin
  if ButtonScatterBrushMode <> nil then
    ButtonScatterBrushMode.Down := FScatterBrushActive;
  if PanelScatterBrush <> nil then
    PanelScatterBrush.Visible := FScatterBrushActive;
  if ButtonScatterPaint <> nil then
    ButtonScatterPaint.Down := FScatterBrushTool = sebtPaint;
  if ButtonScatterErase <> nil then
    ButtonScatterErase.Down := FScatterBrushTool = sebtErase;

  if LabelScatterBrushStatus <> nil then
  begin
    if FScatterPrototype <> nil then
      SrcName := FScatterPrototype.Name
    else
      SrcName := '<None — select a prop & click Set Source>';

    TotalCount := 0;
    PinnedCount := 0;
    if FScatterTargetGroup <> nil then
      for I := 0 to FScatterTargetGroup.Count - 1 do
        if not (csTransient in FScatterTargetGroup[I].ComponentStyle) then
        begin
          Inc(TotalCount);
          if TCastleTransformManipulate.IsScatterInstancePinned(FScatterTargetGroup[I]) then
            Inc(PinnedCount);
        end;

    LabelScatterBrushStatus.Caption := Format(
      'Source: %s | Group: %d (%d [Pinned]) | LMB: Paint | Ctrl: Erase | [ / ]: Radius',
      [SrcName, TotalCount, PinnedCount]);
  end;
end;

procedure TDesignFrame.SetScatterBrushActive(const AActive: Boolean);
var
  Cand: TCastleTransform;
begin
  if FScatterBrushActive = AActive then
    Exit;
  FScatterBrushActive := AActive;
  FScatterBrushMouseDown := false;
  FScatterBrushHasHover := false;
  FScatterStrokeMutated := false;

  if FScatterBrushActive then
  begin
    if FTerrainBrushActive then
      SetTerrainBrushActive(false);
    if Mode = moInteract then
      Mode := moSelect;
    if TransformManipulate <> nil then
      TransformManipulate.Mode := mmSelect;
    if FScatterPrototype = nil then
    begin
      Cand := CurrentTransform;
      if (Cand <> nil) and (not (Cand is TCastleTerrain)) and
         ((CurrentViewport = nil) or (Cand <> CurrentViewport.Items)) and
         (Cand.Name <> 'PCGScatterGroup') then
        SetScatterPrototype(Cand);
    end;
    if (FScatterTargetGroup = nil) and (DesignOwner <> nil) and
       (DesignOwner.FindComponent('PCGScatterGroup') is TCastleTransform) then
    begin
      FScatterTargetGroup := TCastleTransform(DesignOwner.FindComponent('PCGScatterGroup'));
      FScatterTargetGroup.FreeNotification(Self);
    end;
  end else
  begin
    if TransformManipulate <> nil then
    begin
      case Mode of
        moTranslate: TransformManipulate.Mode := mmTranslate;
        moRotate: TransformManipulate.Mode := mmRotate;
        moScale: TransformManipulate.Mode := mmScale;
        moUniversal: TransformManipulate.Mode := mmUniversal;
        else TransformManipulate.Mode := mmSelect;
      end;
    end;
  end;
  UpdateScatterBrushToolbarUI;
end;

procedure TDesignFrame.ToggleScatterBrushMode;
begin
  SetScatterBrushActive(not FScatterBrushActive);
end;

procedure TDesignFrame.SelectScatterBrushTool(const ATool: TPCGScatterEditorBrushTool);
begin
  FScatterBrushTool := ATool;
  UpdateScatterBrushToolbarUI;
end;

procedure TDesignFrame.AdjustScatterBrushRadius(const Factor: Single);
begin
  FScatterSettings.Radius := Clamped(FScatterSettings.Radius * Factor, 0.5, 500.0);
  if SpinScatterRadius <> nil then
    SpinScatterRadius.Value := FScatterSettings.Radius;
end;

function TDesignFrame.RayCastScatterBrushSurface(const RayOrigin, RayDirection: TVector3;
  out HitWorldPt, HitWorldNormal: TVector3): Boolean;
begin
  HitWorldPt := TVector3.Zero;
  HitWorldNormal := Vector3(0, 1, 0);
  Result := (CurrentViewport <> nil) and (TransformManipulate <> nil) and
    TransformManipulate.RayCastScatterSurface(CurrentViewport.Items,
      FScatterTargetGroup, FScatterPrototype, RayOrigin, RayDirection,
      HitWorldPt, HitWorldNormal);
end;

function TDesignFrame.ApplyScatterBrushAtWorldPoint(const HitWorldPt: TVector3;
  const Modifiers: TModifierKeys): Boolean;
var
  IsErase: Boolean;
  TargetGrp: TCastleTransform;
begin
  Result := false;
  if (CurrentViewport = nil) or (TransformManipulate = nil) or (DesignOwner = nil) then
    Exit;

  IsErase := (FScatterBrushTool = sebtErase) xor (mkCtrl in Modifiers);
  if IsErase then
  begin
    if FScatterTargetGroup <> nil then
      Result := TransformManipulate.ScatterEraseStamp(
        FScatterTargetGroup, HitWorldPt, FScatterSettings.Radius, true) > 0;
  end else
  begin
    if FScatterPrototype = nil then
      Exit;
    TargetGrp := EnsureScatterTargetGroup;
    if TargetGrp <> nil then
      Result := TransformManipulate.ScatterPaintStamp(
        CurrentViewport.Items, FScatterPrototype, TargetGrp, DesignOwner,
        HitWorldPt, FScatterSettings) > 0;
  end;
end;

procedure TDesignFrame.TogglePinSelectedScatterInstances;
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  AnyUnpinned: Boolean;
  T: TCastleTransform;
begin
  GetSelected(Selected, SelectedCount);
  try
    AnyUnpinned := false;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleTransform) and
         (not TCastleTransformManipulate.IsScatterInstancePinned(TCastleTransform(Selected[I]))) then
      begin
        AnyUnpinned := true;
        Break;
      end;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if Selected[I] is TCastleTransform then
      begin
        T := TCastleTransform(Selected[I]);
        TCastleTransformManipulate.SetScatterInstancePinned(T, AnyUnpinned, true);
        Inc(ChangedCount);
      end;

    if ChangedCount = 0 then
    begin
      InfoBox('Select one or more TCastleTransform scatter instances first to toggle [Pinned] status.');
      Exit;
    end;

    UpdateDesign;
    UpdateScatterBrushToolbarUI;
    ControlsTree.Invalidate;
    if AnyUnpinned then
      ModifiedOutsideObjectInspector('Pin Scatter Instance(s)', ucHigh)
    else
      ModifiedOutsideObjectInspector('Unpin Scatter Instance(s)', ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.RegenerateUnpinnedScatterAction;
var
  TargetGrp: TCastleTransform;
  GroupBox: TBox3D;
  RegenSettings: TPCGScatterBrushSettings;
  CenterWorld: TVector3;
  ExistingUnpinned, Spawned, I: Integer;
begin
  if FScatterPrototype = nil then
  begin
    InfoBox('Select a TCastleTransform prop and click "Set Source" first.');
    Exit;
  end;
  TargetGrp := EnsureScatterTargetGroup;
  if (TargetGrp = nil) or (CurrentViewport = nil) or (TransformManipulate = nil) then
    Exit;

  ExistingUnpinned := 0;
  for I := 0 to TargetGrp.Count - 1 do
    if (not (csTransient in TargetGrp[I].ComponentStyle)) and
       (not TCastleTransformManipulate.IsScatterInstancePinned(TargetGrp[I])) then
      Inc(ExistingUnpinned);

  GroupBox := TargetGrp.WorldBoundingBox;
  RegenSettings := FScatterSettings;
  if not GroupBox.IsEmpty then
  begin
    CenterWorld := GroupBox.Center;
    RegenSettings.Radius := Max(FScatterSettings.Radius,
      Max(GroupBox.SizeX, GroupBox.SizeZ) * 0.55);
  end else
    CenterWorld := TVector3.Zero;

  RegenSettings.CountPerStamp := Max(ExistingUnpinned, FScatterSettings.CountPerStamp * 3);
  Spawned := TransformManipulate.RegenerateUnpinnedScatter(
    CurrentViewport.Items, FScatterPrototype, TargetGrp, DesignOwner,
    CenterWorld, RegenSettings);
  UpdateDesign;
  UpdateScatterBrushToolbarUI;
  ModifiedOutsideObjectInspector(
    Format('Re-Scatter Unpinned (%d spawned)', [Spawned]), ucHigh);
end;

procedure TDesignFrame.MenuTreeViewItemScatterBrushModeClick(Sender: TObject);
begin
  ToggleScatterBrushMode;
end;

procedure TDesignFrame.MenuTreeViewItemPinScatterInstanceClick(Sender: TObject);
begin
  TogglePinSelectedScatterInstances;
end;

procedure TDesignFrame.ButtonScatterBrushModeClick(Sender: TObject);
begin
  ToggleScatterBrushMode;
end;

procedure TDesignFrame.ButtonScatterUseSelectedClick(Sender: TObject);
var
  Cand: TCastleTransform;
begin
  Cand := CurrentTransform;
  if (Cand = nil) or (Cand is TCastleTerrain) or
     ((CurrentViewport <> nil) and (Cand = CurrentViewport.Items)) or
     (Cand = FScatterTargetGroup) then
  begin
    InfoBox('Select a prop/foliage TCastleTransform (such as a TCastleScene or primitive) in the Hierarchy first, then click "Set Source".');
    Exit;
  end;
  SetScatterPrototype(Cand);
end;

procedure TDesignFrame.ButtonScatterToolClick(Sender: TObject);
begin
  if Sender is TComponent then
    SelectScatterBrushTool(TPCGScatterEditorBrushTool(
      Clamped(TComponent(Sender).Tag, 0, Ord(High(TPCGScatterEditorBrushTool)))));
end;

procedure TDesignFrame.SpinScatterRadiusChange(Sender: TObject);
begin
  if SpinScatterRadius <> nil then
    FScatterSettings.Radius := Max(0.5, SpinScatterRadius.Value);
end;

procedure TDesignFrame.SpinScatterMinSpacingChange(Sender: TObject);
begin
  if SpinScatterMinSpacing <> nil then
    FScatterSettings.MinSpacing := Max(0.1, SpinScatterMinSpacing.Value);
end;

procedure TDesignFrame.SpinScatterCountChange(Sender: TObject);
begin
  if SpinScatterCount <> nil then
    FScatterSettings.CountPerStamp := Max(1, SpinScatterCount.Value);
end;

procedure TDesignFrame.SpinScatterMaxSlopeChange(Sender: TObject);
begin
  if SpinScatterMaxSlope <> nil then
    FScatterSettings.MaxSlopeDeg := Clamped(SpinScatterMaxSlope.Value, 0.0, 90.0);
end;

procedure TDesignFrame.CheckScatterAlignNormalChange(Sender: TObject);
begin
  if CheckScatterAlignNormal <> nil then
    FScatterSettings.AlignToNormal := CheckScatterAlignNormal.Checked;
end;

procedure TDesignFrame.ButtonScatterPinSelectedClick(Sender: TObject);
begin
  TogglePinSelectedScatterInstances;
end;

procedure TDesignFrame.ButtonScatterRescatterClick(Sender: TObject);
begin
  RegenerateUnpinnedScatterAction;
end;

{ Stylized / NPR Shader Studio & Light/Shadow Budget Visualizer (Phase 282) -- }

procedure TDesignFrame.SetLightBudgetOverlayActive(const AEnabled: Boolean);
begin
  FShowLightBudgetOverlay := AEnabled;
end;

procedure TDesignFrame.ToggleLightBudgetOverlay;
begin
  SetLightBudgetOverlayActive(not FShowLightBudgetOverlay);
end;

procedure TDesignFrame.NprStudioModifiedCallback(const UndoComment: String);
begin
  UpdateDesign;
  UpdateSelectedControl;
  ControlsTree.Invalidate;
  ModifiedOutsideObjectInspector(UndoComment, ucHigh);
end;

procedure TDesignFrame.NprStudioSelectComponentCallback(const C: TComponent);
begin
  if C <> nil then
    DesignerSelectOnlyComponent(C);
end;

procedure TDesignFrame.NprStudioToggleOverlayCallback(const AEnabled: Boolean);
begin
  SetLightBudgetOverlayActive(AEnabled);
end;

procedure TDesignFrame.ShowNprShaderStudioDialog(const OpenLightAuditTab: Boolean);
var
  Selected: TComponentList;
  SelectedCount: Integer;
  Dlg: TNprShaderStudioForm;
begin
  GetSelected(Selected, SelectedCount);
  try
    Dlg := TNprShaderStudioForm.CreateStudio(Self, FDesignRoot, DesignOwner,
      Selected, FShowLightBudgetOverlay, OpenLightAuditTab,
      @NprStudioModifiedCallback,
      @NprStudioSelectComponentCallback,
      @NprStudioToggleOverlayCallback);
    try
      Dlg.ShowModal;
    finally
      FreeAndNil(Dlg);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemNprShaderStudioClick(Sender: TObject);
begin
  ShowNprShaderStudioDialog(false);
end;

procedure TDesignFrame.MenuTreeViewItemLightBudgetOverlayClick(Sender: TObject);
begin
  ToggleLightBudgetOverlay;
end;

procedure TDesignFrame.ButtonNprShaderStudioClick(Sender: TObject);
begin
  ShowNprShaderStudioDialog(ssShift in GetKeyShiftState);
end;

{ Spatial Viewport Annotations ("Canvas Pins") & Bookmarks (Phase 283) ------- }

procedure TDesignFrame.ReviewPinsToggleOverlayCallback(const AVisible: Boolean);
begin
  FShowAnnotationPinsOverlay := AVisible;
end;

procedure TDesignFrame.ToggleAnnotationPinsOverlay;
begin
  FShowAnnotationPinsOverlay := not FShowAnnotationPinsOverlay;
end;

procedure TDesignFrame.Drop3DAnnotationPinAtCamera(
  const ACategory: TDesignAnnotationCategory);
var
  V: TCastleViewport;
  NewPin: TCastleDesignAnnotation;
begin
  V := CurrentViewport;
  if (V = nil) or (DesignOwner = nil) then
    Exit;
  NewPin := TDesignAnnotationManager.Create3DPinInViewport(
    V, DesignOwner, ACategory, '', true, 5.0);
  if NewPin <> nil then
  begin
    UpdateDesign;
    DesignerSelectOnlyComponent(NewPin);
    ModifiedOutsideObjectInspector('Drop 3D Spatial Review Pin ' + NewPin.Name, ucHigh);
  end;
end;

procedure TDesignFrame.ShowDesignAnnotationsDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  InitComp: TComponent;
  Dlg: TDesignAnnotationsForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := nil;
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount > 0 then
      InitComp := Selected[0];
  finally
    FreeAndNil(Selected);
  end;

  Dlg := TDesignAnnotationsForm.CreateManager(Self, FDesignRoot, DesignOwner,
    CurrentViewport, FDesignUrl, InitComp, FShowAnnotationPinsOverlay,
    @NprStudioModifiedCallback,
    @NprStudioSelectComponentCallback,
    @ReviewPinsToggleOverlayCallback);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemReviewPinsClick(Sender: TObject);
begin
  ShowDesignAnnotationsDialog;
end;

procedure TDesignFrame.MenuTreeViewItemDrop3DReviewPinClick(Sender: TObject);
begin
  Drop3DAnnotationPinAtCamera(dacTodo);
end;

procedure TDesignFrame.ButtonReviewPinsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    Drop3DAnnotationPinAtCamera(dacTodo)
  else
    ShowDesignAnnotationsDialog;
end;

{ Scene-Graph Non-Destructive Prefab Property Overrides (Phase 285) ---------- }

procedure TDesignFrame.ShowPrefabOverridesDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  InitComp: TComponent;
  Dlg: TPrefabOverridesForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := nil;
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount > 0 then
      InitComp := Selected[0];
  finally
    FreeAndNil(Selected);
  end;

  Dlg := TPrefabOverridesForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    InitComp, @NprStudioModifiedCallback);
  try
    Dlg.ShowModal;
  finally
    FreeAndNil(Dlg);
  end;
end;

{ Inline TCastleBehavior Inspector Cards & World Partition Minimap (Phase 286) }

procedure TDesignFrame.RefreshAttachedBehaviorCards(
  const Selected: TComponentList; const SelectedCount: Integer);
var
  InspectingB: TCastleBehavior;
  TargetT: TCastleTransform;
  Cards: TBehaviorCardSummaryArray;
  CardRow: TPanel;
  BtnInspect, BtnRemove: TSpeedButton;
  ArrowPrefix, CardText: String;
  I: Integer;
begin
  if PanelAttachedBehaviors = nil then
    Exit;

  TargetT := nil;
  InspectingB := nil;
  if (SelectedCount = 1) and (Selected <> nil) and (Selected.Count = 1) then
    TargetT := TBehaviorCompositionHelper.ResolveSelectedTransformForBehaviors(
      Selected[0], InspectingB);

  FAttachedBehaviorTargetTransform := TargetT;
  if TargetT = nil then
  begin
    PanelAttachedBehaviors.Visible := false;
    FAttachedBehaviorCardObjects := nil;
    Exit;
  end;

  Cards := TBehaviorCompositionHelper.DescribeAttachedBehaviors(TargetT);
  SetLength(FAttachedBehaviorCardObjects, Length(Cards));

  if FAttachedBehaviorCardsExpanded then
    ArrowPrefix := 'v'
  else
    ArrowPrefix := '>';
  ButtonToggleBehaviorCards.Caption := Format('%s Behaviors (%d)',
    [ArrowPrefix, Length(Cards)]);
  ButtonBackToParentTransform.Visible := InspectingB <> nil;

  PanelAttachedBehaviorCards.DisableAutoSizing;
  try
    while PanelAttachedBehaviorCards.ControlCount > 0 do
      PanelAttachedBehaviorCards.Controls[PanelAttachedBehaviorCards.ControlCount - 1].Free;

    PanelAttachedBehaviorCards.Visible := FAttachedBehaviorCardsExpanded and (Length(Cards) > 0);
    if PanelAttachedBehaviorCards.Visible then
    begin
      for I := High(Cards) downto 0 do
      begin
        FAttachedBehaviorCardObjects[I] := Cards[I].Behavior;

        CardRow := TPanel.Create(PanelAttachedBehaviorCards);
        CardRow.Align := alTop;
        CardRow.AutoSize := true;
        CardRow.BevelOuter := bvNone;
        CardRow.BorderSpacing.Around := 1;
        CardRow.Parent := PanelAttachedBehaviorCards;

        BtnRemove := TSpeedButton.Create(CardRow);
        BtnRemove.Align := alRight;
        BtnRemove.Width := 24;
        BtnRemove.Caption := 'x';
        BtnRemove.Hint := 'Detach and remove behavior ' + Cards[I].DisplayCaption;
        BtnRemove.ShowHint := true;
        BtnRemove.Tag := I;
        BtnRemove.OnClick := @ButtonRemoveBehaviorCardClick;
        BtnRemove.Parent := CardRow;

        BtnInspect := TSpeedButton.Create(CardRow);
        BtnInspect.Align := alClient;
        BtnInspect.AutoSize := true;
        BtnInspect.Flat := Cards[I].Behavior <> InspectingB;
        if Cards[I].PropertyPreview <> '' then
          CardText := Cards[I].BehaviorName + ': ' + Cards[I].PropertyPreview
        else
          CardText := Cards[I].DisplayCaption;
        if Length(CardText) > 42 then
          CardText := Copy(CardText, 1, 39) + '...';
        BtnInspect.Caption := CardText;
        BtnInspect.Hint := 'Click to inspect ' + Cards[I].DisplayCaption +
          NL + Cards[I].PropertyPreview;
        BtnInspect.ShowHint := true;
        if Cards[I].Behavior = InspectingB then
          BtnInspect.Font.Style := [Graphics.fsBold];
        BtnInspect.Tag := I;
        BtnInspect.OnClick := @ButtonInspectBehaviorCardClick;
        BtnInspect.Parent := CardRow;
      end;
    end;
  finally
    PanelAttachedBehaviorCards.EnableAutoSizing;
  end;

  PanelAttachedBehaviors.Visible := true;
end;

procedure TDesignFrame.RebuildQuickAddBehaviorPopup;
var
  Item: TMenuItem;
  I: Integer;
begin
  PopupQuickAddBehavior.Items.Clear;
  FQuickBehaviorClasses := TBehaviorCompositionHelper.ListRegisteredBehaviorClasses;
  for I := 0 to High(FQuickBehaviorClasses) do
  begin
    Item := TMenuItem.Create(PopupQuickAddBehavior);
    Item.Caption := FQuickBehaviorClasses[I].Caption;
    Item.Tag := I;
    Item.OnClick := @MenuQuickAddBehaviorItemClick;
    PopupQuickAddBehavior.Items.Add(Item);
  end;
end;

procedure TDesignFrame.ButtonToggleBehaviorCardsClick(Sender: TObject);
var
  Selected: TComponentList;
  SelectedCount: Integer;
begin
  FAttachedBehaviorCardsExpanded := not FAttachedBehaviorCardsExpanded;
  GetSelected(Selected, SelectedCount);
  try
    RefreshAttachedBehaviorCards(Selected, SelectedCount);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonBackToParentTransformClick(Sender: TObject);
begin
  if FAttachedBehaviorTargetTransform <> nil then
    DesignerSelectOnlyComponent(FAttachedBehaviorTargetTransform);
end;

procedure TDesignFrame.ButtonQuickAddBehaviorClick(Sender: TObject);
var
  Pt: TPoint;
begin
  if FAttachedBehaviorTargetTransform = nil then
    Exit;
  RebuildQuickAddBehaviorPopup;
  Pt := ButtonQuickAddBehavior.ClientToScreen(Point(0, ButtonQuickAddBehavior.Height));
  PopupQuickAddBehavior.PopUp(Pt.X, Pt.Y);
end;

procedure TDesignFrame.MenuQuickAddBehaviorItemClick(Sender: TObject);
var
  Idx: Integer;
  NewB: TCastleBehavior;
begin
  if not (Sender is TMenuItem) then
    Exit;
  Idx := TMenuItem(Sender).Tag;
  if (FAttachedBehaviorTargetTransform = nil) or (DesignOwner = nil) or
     (Idx < 0) or (Idx > High(FQuickBehaviorClasses)) then
    Exit;

  NewB := TBehaviorCompositionHelper.AttachNewBehavior(
    FAttachedBehaviorTargetTransform, DesignOwner,
    FQuickBehaviorClasses[Idx].BehaviorClass);
  if NewB <> nil then
  begin
    FAttachedBehaviorCardsExpanded := true;
    UpdateDesign;
    DesignerSelectOnlyComponent(NewB);
    ModifiedOutsideObjectInspector('Add Behavior ' + NewB.ClassName, ucHigh);
  end;
end;

procedure TDesignFrame.ButtonInspectBehaviorCardClick(Sender: TObject);
var
  Idx: Integer;
begin
  if not (Sender is TComponent) then
    Exit;
  Idx := TComponent(Sender).Tag;
  if (Idx >= 0) and (Idx <= High(FAttachedBehaviorCardObjects)) and
     (FAttachedBehaviorCardObjects[Idx] <> nil) then
    DesignerSelectOnlyComponent(FAttachedBehaviorCardObjects[Idx]);
end;

procedure TDesignFrame.ButtonRemoveBehaviorCardClick(Sender: TObject);
var
  Idx: Integer;
  TargetT: TCastleTransform;
  B: TCastleBehavior;
  BName: String;
begin
  if not (Sender is TComponent) then
    Exit;
  Idx := TComponent(Sender).Tag;
  TargetT := FAttachedBehaviorTargetTransform;
  if (TargetT = nil) or (Idx < 0) or (Idx > High(FAttachedBehaviorCardObjects)) then
    Exit;
  B := FAttachedBehaviorCardObjects[Idx];
  if B = nil then
    Exit;
  BName := B.ClassName;
  if TBehaviorCompositionHelper.DetachAndFreeBehavior(TargetT, B) then
  begin
    UpdateDesign;
    DesignerSelectOnlyComponent(TargetT);
    ModifiedOutsideObjectInspector('Remove Behavior ' + BName, ucHigh);
  end;
end;

procedure TDesignFrame.SimulateStreamingAtCurrentCamera;
var
  V: TCastleViewport;
  CamP, CamD, CamU: TVector3;
begin
  V := CurrentViewport;
  if (FDesignRoot = nil) or (V = nil) or (V.InternalCamera = nil) then
    Exit;
  V.InternalCamera.GetWorldView(CamP, CamD, CamU);
  TWorldStreamingInspector.SimulateObserverAcrossWorld(FDesignRoot, CamP);
  UpdateDesign;
end;

procedure TDesignFrame.ShowWorldMinimapDialog;
var
  Selected: TComponentList;
  SelectedCount: Integer;
  InitComp: TComponent;
  Dlg: TWorldMinimapForm;
begin
  if FDesignRoot = nil then
    Exit;
  InitComp := nil;
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount > 0 then
      InitComp := Selected[0];
  finally
    FreeAndNil(Selected);
  end;

  Dlg := TWorldMinimapForm.CreateStudio(Self, FDesignRoot, DesignOwner,
    CurrentViewport, InitComp, FShowStreamingZonesOverlay,
    @NprStudioModifiedCallback,
    @NprStudioSelectComponentCallback);
  try
    Dlg.ShowModal;
    FShowStreamingZonesOverlay := Dlg.ShowStreamingRingsIn3D;
    UpdateDesign;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TDesignFrame.ButtonWorldMinimapClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    SimulateStreamingAtCurrentCamera
  else
    ShowWorldMinimapDialog;
end;

{$I framedesign_studios.inc}

procedure TDesignFrame.SyncStudioShelfVisibility;
var
  I, FirstStudioIdx, LastStudioIdx: Integer;
  Ctrl: TControl;
begin
  if (PanelMiddleTop = nil) or (ButtonScatterBrushMode = nil) or
     (ButtonCoordSpace = nil) then
    Exit;
  FirstStudioIdx := PanelMiddleTop.GetControlIndex(ButtonScatterBrushMode) + 1;
  LastStudioIdx := PanelMiddleTop.GetControlIndex(ButtonCoordSpace) - 1;
  for I := FirstStudioIdx to LastStudioIdx do
  begin
    Ctrl := PanelMiddleTop.Controls[I];
    if Ctrl = ButtonPieLiveGraphDebugger then
      Ctrl.Visible := True
    else
      Ctrl.Visible := FStudioShelfExpanded;
  end;
  if ButtonToggleStudioShelf <> nil then
    ButtonToggleStudioShelf.Caption := IfThen(FStudioShelfExpanded, 'Tools -', 'Tools +');
end;

procedure TDesignFrame.ButtonToggleStudioShelfClick(Sender: TObject);
begin
  FStudioShelfExpanded := not FStudioShelfExpanded;
  SyncStudioShelfVisibility;
  PanelMiddleTop.Invalidate;
end;

procedure TDesignFrame.HandleUeSaveClick(Sender: TObject);
begin
  if Assigned(FOnSaveDesignRequest) then
    FOnSaveDesignRequest(Self);
end;

procedure TDesignFrame.HandleUeStudioMenuItemClick(Sender: TObject);
begin
  if Sender is TMenuItem then
    LaunchStudioById(TMenuItem(Sender).Hint);
end;

procedure TDesignFrame.HandleUeModeMenuItemClick(Sender: TObject);
begin
  if not (Sender is TMenuItem) then Exit;
  case TMenuItem(Sender).Tag of
    0: ChangeMode(moSelect);
    1: ToggleTerrainBrushMode;
    2: ToggleScatterBrushMode;
    3: ShowVertexPaintDialog;
    4: ChangeMode(moInteract);
  end;
  if BtnUeModeSelect <> nil then
    BtnUeModeSelect.Caption := TMenuItem(Sender).Caption;
end;

procedure TDesignFrame.HandleUePlayPieClick(Sender: TObject);
begin
  ActionSimulationPlayStop.Execute;
  if BtnUePlayPie <> nil then
  begin
    if CastleApplicationMode in [appSimulation, appSimulationPaused] then
    begin
      BtnUePlayPie.Caption := 'Stop PIE';
      BtnUePlayPie.Glyph := ubgStopSquare;
      BtnUePlayPie.Accent := ubaStopCrimson;
    end else
    begin
      BtnUePlayPie.Caption := 'Play PIE';
      BtnUePlayPie.Glyph := ubgPlayTriangle;
      BtnUePlayPie.Accent := ubaPlayEmerald;
    end;
  end;
end;

procedure TDesignFrame.HandleUeContentDrawerClick(Sender: TObject);
begin
  if Assigned(FOnFocusContentDrawerRequest) then
    FOnFocusContentDrawerRequest(Self);
end;

procedure TDesignFrame.HandleUeOutputLogClick(Sender: TObject);
begin
  if Assigned(FOnFocusOutputLogRequest) then
    FOnFocusOutputLogRequest(Self);
end;

procedure TDesignFrame.HandleUeCmdKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Cmd: String;
begin
  if Key <> VK_RETURN then Exit;
  Key := 0;
  Cmd := LowerCase(Trim(EditUeCmdConsole.Text));
  if Cmd = '' then Exit;
  EditUeCmdConsole.Text := '';

  if (Cmd = 'stat fps') or (Cmd = 'stats') then
    ButtonShowStatsClick(Self)
  else if Cmd = 'wireframe' then
    ButtonViewModeClick(Self)
  else if (Cmd = 'studios') or (Cmd = 'hub') then
    ShowStudioHubDialog
  else if (Cmd = 'blueprint') or (Cmd = 'bp') then
    ShowBlueprintEditorDialog
  else if (Cmd = 'niagara') or (Cmd = 'vfx') then
    ShowNiagaraStackDialog
  else if (Cmd = 'pie') or (Cmd = 'piedebug') then
    ShowPieLiveGraphDebuggerDialog
  else
    LaunchStudioById(Cmd);
end;

procedure TDesignFrame.BuildUnrealEditorBars;

  procedure AddStudioMenuEntry(const AMenu: TPopupMenu; const ACaption, AStudioId: String);
  var
    Mi: TMenuItem;
  begin
    Mi := TMenuItem.Create(Self);
    Mi.Caption := ACaption;
    Mi.Hint := AStudioId;
    Mi.OnClick := @HandleUeStudioMenuItemClick;
    AMenu.Items.Add(Mi);
  end;

  procedure AddModeEntry(const ACaption: String; const ATag: Integer);
  var
    Mi: TMenuItem;
  begin
    Mi := TMenuItem.Create(Self);
    Mi.Caption := ACaption;
    Mi.Tag := ATag;
    Mi.OnClick := @HandleUeModeMenuItemClick;
    PopupUeModes.Items.Add(Mi);
  end;

  function MakeBarBtn(const AParent: TWinControl; const ACaption, AHint: String;
    const AAlign: TAlign; const AGlyph: TUeButtonGlyph;
    const AAccent: TUeButtonAccent; const AOnClick: TNotifyEvent;
    const APopup: TPopupMenu = nil): TUeSlateButton;
  begin
    Result := TUeSlateButton.Create(Self);
    Result.Parent := AParent;
    if AAlign = alLeft then
      Result.Left := 10000 + AParent.ControlCount * 160
    else if AAlign = alRight then
      Result.Left := 0;
    Result.Align := AAlign;
    Result.AutoSize := True;
    Result.BorderSpacing.Left := 4;
    Result.BorderSpacing.Right := 2;
    Result.BorderSpacing.Top := 4;
    Result.BorderSpacing.Bottom := 4;
    Result.Caption := ACaption;
    Result.Hint := AHint;
    Result.ShowHint := True;
    Result.Glyph := AGlyph;
    Result.Accent := AAccent;
    Result.DropdownMenu := APopup;
    Result.ShowDropdownArrow := APopup <> nil;
    Result.OnClick := AOnClick;
  end;

var
  LblCmd, LblStatusRight: TLabel;
begin
  { Build UE 5.5 Top-Level Categorized Menus }
  PopupUeModes := TPopupMenu.Create(Self);
  AddModeEntry('Selection Mode', 0);
  AddModeEntry('Landscape Sculpt Mode', 1);
  AddModeEntry('Foliage / PCG Scatter Mode', 2);
  AddModeEntry('Mesh Vertex Paint Mode', 3);
  AddModeEntry('UI Interact Mode', 4);

  PopupUeQuickAdd := TPopupMenu.Create(Self);
  AddStudioMenuEntry(PopupUeQuickAdd, 'Quick-Add Component Palette (Ctrl+P)...', '');
  PopupUeQuickAdd.Items[0].OnClick := @ButtonQuickAddClick;
  AddStudioMenuEntry(PopupUeQuickAdd, 'Blueprint Actor Class (UBlueprint)...', 'blueprint_editor');
  AddStudioMenuEntry(PopupUeQuickAdd, 'PCG Procedural Biome Graph...', 'pcg_graph');
  AddStudioMenuEntry(PopupUeQuickAdd, 'Niagara VFX Emitter System...', 'niagara_stack');
  AddStudioMenuEntry(PopupUeQuickAdd, 'Landscape Edit Layers & Splines...', 'landscape_layers_splines');

  PopupUeBlueprints := TPopupMenu.Create(Self);
  AddStudioMenuEntry(PopupUeBlueprints, 'Blueprint Visual Scripting Editor (EventGraph & Nativizer)...', 'blueprint_editor');
  AddStudioMenuEntry(PopupUeBlueprints, 'Blueprint Components Viewport (SCS Subobject Tree)...', 'blueprint_scs_viewport');
  AddStudioMenuEntry(PopupUeBlueprints, 'PIE Multi-Graph Live Wire Debugger (F9 / F5 / F10 / VisLog)...', 'pie_live_graph_debugger');
  AddStudioMenuEntry(PopupUeBlueprints, 'Behavior Tree & Blackboard Editor (Observer Aborts)...', 'behavior_tree');
  AddStudioMenuEntry(PopupUeBlueprints, 'Hierarchical StateTree AI Studio...', 'state_tree');
  AddStudioMenuEntry(PopupUeBlueprints, 'Animation Blueprint Editor (AnimGraph & Notifies)...', 'anim_blueprint');

  PopupUeCinematics := TPopupMenu.Create(Self);
  AddStudioMenuEntry(PopupUeCinematics, 'Level Sequencer Multi-Track Director...', 'sequencer');
  AddStudioMenuEntry(PopupUeCinematics, 'Take Recorder & Live Link Streaming Studio...', 'take_recorder_livelink');
  AddStudioMenuEntry(PopupUeCinematics, 'Virtual Camera Priority Brain & Shake Studio...', 'virtual_camera');
  AddStudioMenuEntry(PopupUeCinematics, 'Cinematics Camera Rig Rail & Crane Studio...', 'camera_rig_rail');
  AddStudioMenuEntry(PopupUeCinematics, 'Remote Control Web Production Deck...', 'remote_control_preset');

  PopupUeMaterialsFx := TPopupMenu.Create(Self);
  AddStudioMenuEntry(PopupUeMaterialsFx, 'PBR Material Node Graph Studio...', 'material_graph');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'Material Instance & Global MPC Studio...', 'material_instance');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'Substrate Multi-Slab Layered Material Studio...', 'substrate_studio');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'Live GLSL TEffectNode Shader Codegen Studio...', 'glsl_effect_codegen');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'Niagara Modular VFX Stack & Curve Editor...', 'niagara_stack');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'GPU Lightmass Static Lightmap & AO Baker...', 'lightmass_baker');
  AddStudioMenuEntry(PopupUeMaterialsFx, 'glTF TSkinNode & X3D Mesh Buffer Studios...', 'gltf_skin_binding');

  { 1. Top UE 5.5 Level Editor Toolbar }
  PanelUeLevelToolbar := TPanel.Create(Self);
  PanelUeLevelToolbar.Parent := PanelMiddle;
  PanelUeLevelToolbar.Align := alTop;
  PanelUeLevelToolbar.Height := 38;
  PanelUeLevelToolbar.BevelOuter := bvNone;
  PanelUeLevelToolbar.Color := RGBToColor(26, 26, 26);
  PanelMiddle.SetControlIndex(PanelUeLevelToolbar, 0);

  MakeBarBtn(PanelUeLevelToolbar, 'Save', 'Save Current Design (Ctrl+S)',
    alLeft, ubgSaveDisk, ubaDefault, @HandleUeSaveClick);
  BtnUeModeSelect := MakeBarBtn(PanelUeLevelToolbar, 'Selection Mode',
    'Switch UE5 Editor Mode (Selection, Landscape, Foliage/PCG, Mesh Paint, UI Interact)',
    alLeft, ubgGridStudios, ubaDefault, nil, PopupUeModes);
  MakeBarBtn(PanelUeLevelToolbar, 'Quick Add',
    'Quickly Add Actors, Blueprints, Lights, VFX & Components to the Level',
    alLeft, ubgPlusCube, ubaPrimaryBlue, nil, PopupUeQuickAdd);
  MakeBarBtn(PanelUeLevelToolbar, 'Blueprints',
    'Open Blueprint EventGraph, SCS Viewport, PIE Live Wire Debugger, BehaviorTree & AnimBP',
    alLeft, ubgBlueprintNode, ubaDefault, nil, PopupUeBlueprints);
  MakeBarBtn(PanelUeLevelToolbar, 'Cinematics',
    'Open Level Sequencer, Take Recorder, Virtual Camera & Camera Rig Rail',
    alLeft, ubgFilmClapper, ubaDefault, nil, PopupUeCinematics);
  MakeBarBtn(PanelUeLevelToolbar, 'Materials & FX',
    'Open Material Graph, Material Instance/MPC, Substrate, Live GLSL Codegen, Niagara & Lightmass',
    alLeft, ubgSparklesFx, ubaDefault, nil, PopupUeMaterialsFx);
  MakeBarBtn(PanelUeLevelToolbar, 'Studios Hub',
    Format('Open Unified %d-Studio Search Launcher & World Health Dashboard', [TStudioHubManager.StudioCount]),
    alLeft, ubgGridStudios, ubaDefault, @ButtonStudioHubClick);

  { Right-aligned UE 5.5 Play-In-Editor & Build Transport Cluster }
  MakeBarBtn(PanelUeLevelToolbar, 'Build & Run',
    'Compile & Launch Standalone Game Executable (F9)',
    alRight, ubgRocketBuild, ubaPrimaryBlue, @ActionPlayStopExecute);
  MakeBarBtn(PanelUeLevelToolbar, 'PIE Wire Debug',
    'Open Real-Time Play-In-Editor Bi-Directional Multi-Graph Live Wire Debugger',
    alRight, ubgBlueprintNode, ubaDefault, @ButtonPieLiveGraphDebuggerClick);
  BtnUePlayPie := MakeBarBtn(PanelUeLevelToolbar, 'Play PIE',
    'Start or Stop In-Editor Simulation / Play-In-Editor (PIE)',
    alRight, ubgPlayTriangle, ubaPlayEmerald, @HandleUePlayPieClick);

  { 2. Bottom UE 5.5 Status Bar (Content Drawer Ctrl+Space + Output Log + Cmd Console) }
  PanelUeStatusBar := TPanel.Create(Self);
  PanelUeStatusBar.Parent := PanelMiddle;
  PanelUeStatusBar.Align := alBottom;
  PanelUeStatusBar.Height := 30;
  PanelUeStatusBar.BevelOuter := bvNone;
  PanelUeStatusBar.Color := UeColorStatusBarBg;

  MakeBarBtn(PanelUeStatusBar, 'Content Drawer  Ctrl+Space',
    'Toggle or Focus the Content Drawer / Asset Browser (Ctrl+Space)',
    alLeft, ubgFolderDrawer, ubaDefault, @HandleUeContentDrawerClick);
  MakeBarBtn(PanelUeStatusBar, 'Output Log',
    'Focus the Compiler & Runtime Output Log Drawer',
    alLeft, ubgTerminalLog, ubaDefault, @HandleUeOutputLogClick);

  LblCmd := TLabel.Create(Self);
  LblCmd.Parent := PanelUeStatusBar;
  LblCmd.Left := 15000;
  LblCmd.Align := alLeft;
  LblCmd.Layout := tlCenter;
  LblCmd.BorderSpacing.Left := 10;
  LblCmd.BorderSpacing.Right := 4;
  LblCmd.Font.Style := [Graphics.fsBold];
  LblCmd.Font.Color := UeColorTextMuted;
  LblCmd.Caption := 'Cmd';

  LblStatusRight := TLabel.Create(Self);
  LblStatusRight.Parent := PanelUeStatusBar;
  LblStatusRight.Align := alRight;
  LblStatusRight.Layout := tlCenter;
  LblStatusRight.BorderSpacing.Left := 10;
  LblStatusRight.BorderSpacing.Right := 10;
  LblStatusRight.Font.Color := RGBToColor(98, 206, 142);
  LblStatusRight.Caption := Format('● MCP Ready  |  %d UE Studios  |  UE 5.5 Starship UI', [TStudioHubManager.StudioCount]);

  EditUeCmdConsole := TEdit.Create(Self);
  EditUeCmdConsole.Parent := PanelUeStatusBar;
  EditUeCmdConsole.Align := alClient;
  EditUeCmdConsole.BorderSpacing.Around := 4;
  EditUeCmdConsole.Color := RGBToColor(14, 14, 14);
  EditUeCmdConsole.Font.Color := UeColorTextPrimary;
  EditUeCmdConsole.TextHint := 'Enter Console Command or Studio ID (stat fps, wireframe, blueprint, niagara, pie)...';
  EditUeCmdConsole.OnKeyDown := @HandleUeCmdKeyDown;
end;

initialization
  ColorHoverAndSelected := Yellow;

  { Enable using our property edits e.g. for TCastleScene.URL }
  CastlePropEdits.Register;
  CastleEditorPropEdits.Register;

  { Inside CGE editor,
    - CastleApplicationMode is never appRunning,
    - so CastleDesignMode is always true. }
  InternalCastleApplicationMode := appDesign;

  { Inside CGE editor, file monitor is always enabled. }
  FileMonitor.MakePossiblyEnabled;
  FileMonitor.Enabled := true;
end.
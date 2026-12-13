{
  Copyright 2018-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Project form (@link(TProjectForm)). }
unit FormProject;

{$I castleconf.inc}

{ Hack to use OpenDocument instead of ExecuteCommandNoWait to execute Delphi.
  This assumes that Delphi is associated on your system with Pascal files.
  OTOH it will work a bit nicer, not opening new Delphi instance each time,
  as Windows underneath will use DDE to communicate with Delphi BDSLauncher. }
{$define DELPHI_OPEN_SHELL}

interface

uses
  Classes, SysUtils, DOM, FileUtil, Forms, Controls, Graphics, Dialogs, Menus,
  ExtCtrls, ComCtrls, CastleShellCtrls, StdCtrls, ValEdit, ActnList, Buttons,
  AnchorDocking, XMLPropStorage, ImgList,
  ProjectUtils, Types, Contnrs, CastleControl, CastleUIControls,
  CastlePropEdits, CastleDialogs, X3DNodes, CastleFindFiles,
  DataModuleIcons, CastleClassUtils,
  EditorUtils, EditorUeTheme, FrameDesign, FrameViewFile, FormNewUnit, ToolManifest,
  ToolPackageFormat, ToolEditorUtils, ToolMcpServer, EditorMcpServer, ToolWasmPreviewServer, FormWasmPreview;

const
  DockLayoutFileName = 'layout.dock-layout';
  DockLayoutFileNameDefault = 'default.dock-layout';

type
  { Main project management. }
  TProjectForm = class(TForm)
    ActionMaximizePreview: TAction;
    ActionComponentDuplicateLinked: TAction;
    ActionUnInstall: TAction;
    ActionDevices: TAction;
    ActionSavePlatformAsDefault: TAction;
    ActionExportToModel: TAction;
    ActionCopyUrl: TAction;
    ActionRunParameterPretendTouchDevice: TAction;
    ActionFindNext: TAction;
    ActionFindToggle: TAction;
    ActionImportSketchfab: TAction;
    ActionShowStatistics: TAction;
    ActionRunParameterCapabilitiesForceFixedFunction: TAction;
    ActionRunParameterCapabilitiesForceModern: TAction;
    ActionRunParameterCapabilitiesDefault: TAction;
    ActionRunParameterDefaultWindowOrFullscreen: TAction;
    ActionRunParameterRequestWindow: TAction;
    ActionRunParameterRequestFullScreen: TAction;
    ActionRunParameterDisableFpsLimit: TAction;
    ActionRunParameterDisableSound: TAction;
    ActionPlayStop: TAction;
    ActionShowColliders: TAction;
    ActionSimulationPlayStop: TAction;
    ActionSimulationPauseUnpause: TAction;
    ActionViewportRenderNext: TAction;
    ActionViewportRenderSolidWireframe: TAction;
    ActionPhysicsHideAllJointsTools: TAction;
    ActionPhysicsShowAllJointsTools: TAction;
    ActionModeSelect: TAction;
    ActionModeTranslate: TAction;
    ActionModeRotate: TAction;
    ActionModeScale: TAction;
    ActionModeUniversal: TAction;
    ActionModeInteract: TAction;
    ActionFocusDesign: TAction;
    ActionWarningsCopyAll: TAction;
    ActionWarningsCopySelected: TAction;
    ActionWarningsClean: TAction;
    ActionViewportGridAxis: TAction;
    ActionViewportRenderWireframeOnly: TAction;
    ActionViewportRenderNormal: TAction;
    ActionComponentDuplicate: TAction;
    ActionComponentSaveSelected: TAction;
    ActionComponentDelete: TAction;
    ActionComponentCut: TAction;
    ActionComponentPaste: TAction;
    ActionComponentCopy: TAction;
    ActionViewportToggleProjection: TAction;
    ActionViewportSetup2D: TAction;
    ActionViewportAlignCameraToView: TAction;
    ActionViewportTop: TAction;
    ActionNavigationToggle2D: TAction;
    ActionViewportAlignViewToCamera: TAction;
    ActionViewportBottom: TAction;
    ActionViewportFront: TAction;
    ActionViewportBack: TAction;
    ActionViewportRight: TAction;
    ActionViewportLeft: TAction;
    ActionNavigationFly: TAction;
    ActionNavigationExamine: TAction;
    ActionNavigation2D: TAction;
    ActionViewportViewSelected: TAction;
    ActionViewportViewAll: TAction;
    ActionSystemInformation: TAction;
    ActionOutputCopyAll: TAction;
    ActionOutputCopySelected: TAction;
    ActionOutputClean: TAction;
    ActionNewSpriteSheet: TAction;
    ActionList: TActionList;
    BitBtnPlayStop: TBitBtn;
    BitBtnNewView: TBitBtn;
    LabelOpenExistingView: TLabel;
    ListOpenExistingView: TListView;
    MenuItemMaximizePreview: TMenuItem;
    MenuItemDuplicateLinkedComponent: TMenuItem;
    MenuItem10: TMenuItem;
    MenuItem11: TMenuItem;
    MenuItemNavigationFly: TMenuItem;
    MenuItem15: TMenuItem;
    MenuItem19: TMenuItem;
    MenuItem43: TMenuItem;
    MenuItemCopyUrl: TMenuItem;
    MenuItemDevices: TMenuItem;
    MenuItemUnInstall: TMenuItem;
    MenuItemInstall: TMenuItem;
    MenuItemAndroid: TMenuItem;
    Separator16: TMenuItem;
    MenuItem47: TMenuItem;
    Separator15: TMenuItem;
    MenuItemExportToModel: TMenuItem;
    MenuItemRunParameterPretendTouchDevice: TMenuItem;
    Separator14: TMenuItem;
    MenuItem21: TMenuItem;
    MenuItem22: TMenuItem;
    MenuItem24: TMenuItem;
    MenuItem27: TMenuItem;
    MenuItemPhysicsHideAllJointsTools: TMenuItem;
    MenuItem28: TMenuItem;
    MenuItemRunParameterCapabilitiesDefault: TMenuItem;
    MenuItemRunParameterCapabilitiesForceModern: TMenuItem;
    MenuItemRunParameterCapabilitiesForceFixedFunction: TMenuItem;
    MenuItem41: TMenuItem;
    MenuItemImportSketchfab: TMenuItem;
    Separator13: TMenuItem;
    Separator12: TMenuItem;
    MenuItemRunParameterDefaultWindowOrFullscreen: TMenuItem;
    Separator11: TMenuItem;
    MenuItemRunParameterRequestWindow: TMenuItem;
    MenuItemRunParameterRequestFullScreen: TMenuItem;
    MenuItemRunParameterDisableFpsLimit: TMenuItem;
    MenuItemRunParameterDisableSound: TMenuItem;
    MenuItemRunParameters: TMenuItem;
    PanelOpenExistingView: TPanel;
    PanelNoDesign: TPanel;
    PanelNoDesignTop: TPanel;
    Separator9: TMenuItem;
    MenuItem38: TMenuItem;
    MenuItemSimulationPauseUnpause: TMenuItem;
    MenuItemSimulationPlayStop: TMenuItem;
    SeparatorBeforeShowColliders: TMenuItem;
    MenuItemShowColliders: TMenuItem;
    MenuItemPhysics: TMenuItem;
    MenuItemCacheClean: TMenuItem;
    MenuItemCache: TMenuItem;
    SeparatorBeforeCache: TMenuItem;
    MenuItemWireframe: TMenuItem;
    MenuItemViewportRenderNormal: TMenuItem;
    MenuItemViewportRenderWireframeOnly: TMenuItem;
    MenuItemViewportRenderSolidWireframe: TMenuItem;
    MenuItemViewportRenderNext: TMenuItem;
    Separator10: TMenuItem;
    MenuItemPhysicsShowAllJointsTools: TMenuItem;
    MenuItem29: TMenuItem;
    MenuItem30: TMenuItem;
    MenuItem31: TMenuItem;
    MenuItem32: TMenuItem;
    Separator8: TMenuItem;
    Separator7: TMenuItem;
    MenuItem25: TMenuItem;
    MenuItem26: TMenuItem;
    Separator888888: TMenuItem;
    WarningsPopup: TPopupMenu;
    Separator6: TMenuItem;
    MenuItemViewportGridAxis: TMenuItem;
    MenuSeparator6123: TMenuItem;
    MenuSeparator6: TMenuItem;
    Separator5: TMenuItem;
    MenuItemViewportToggleProjection: TMenuItem;
    Separator4: TMenuItem;
    MenuItemViewportSetup2D: TMenuItem;
    MenuItemNavigationExamine: TMenuItem;
    Separator2: TMenuItem;
    MenuItemViewportAlignViewToCamera: TMenuItem;
    MenuItemViewportAlignCameraToView: TMenuItem;
    Separator3: TMenuItem;
    MenuItemNavigation2D: TMenuItem;
    MenuItemNavigationToggle2D: TMenuItem;
    Separator1: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    MenuItemViewportViewAll: TMenuItem;
    MenuItemViewportViewSelected: TMenuItem;
    MenuItemViewport: TMenuItem;
    MenuItemSystemInformation: TMenuItem;
    MenuItemEdit: TMenuItem;
    MenuItemOutputCopyAll: TMenuItem;
    MenuItemOutputCopySelected: TMenuItem;
    MenuItemSeparator12312123123: TMenuItem;
    MenuItemOutputClean: TMenuItem;
    MenuItemUIOutput: TMenuItem;
    MenuItemUIWarnings: TMenuItem;
    MenuItemUIFiles: TMenuItem;
    MenuItemUIRestoreDefaultDockSettings: TMenuItem;
    MenuItemEnableDisableDocking: TMenuItem;
    MenuItemUIProperties: TMenuItem;
    Separator555: TMenuItem;
    MenuItemUIHierarchy: TMenuItem;
    MenuItemUIExplorer: TMenuItem;
    MenuItemUIDesign: TMenuItem;
    Separator999: TMenuItem;
    MenuItemWindow: TMenuItem;
    MenuItemPackageFormat: TMenuItem;
    MenuItemSeparator12312332424: TMenuItem;
    MenuItemSeparator12312131: TMenuItem;
    MenuItemPlatform: TMenuItem;
    MenuItemDesignNewNonVisualCustomRoot: TMenuItem;
    MenuItemDesignNewNonVisual: TMenuItem;
    MenuItemDesignAddNonVisual: TMenuItem;
    MenuItemDesignAddBehavior: TMenuItem;
    MenuItemNewCastleSpriteSheet: TMenuItem;
    MenuItemData: TMenuItem;
    MenuItemNewSpriteSheet: TMenuItem;
    MenuItemSepraratorSLP002: TMenuItem;
    ActionRegenerateProject: TAction;
    ActionEditAssociatedUnit: TAction;
    ActionNewUnitHereClass: TAction;
    ActionNewUnitHereView: TAction;
    ActionNewUnitHereEmpty: TAction;
    ActionNewUnitHereBehavior: TAction;
    ActionNewUnitClass: TAction;
    ActionNewUnitView: TAction;
    ActionNewUnitEmpty: TAction;
    ActionNewUnitBehavior: TAction;
    ActionEditUnit: TAction;
    ActionOpenProjectCode: TAction;
    ApplicationProperties1: TApplicationProperties;
    MenuItemEditAssociatedUnit: TMenuItem;
    MenuItemRegenerateProject: TMenuItem;
    MenuItemSeparator123123345: TMenuItem;
    OpenPascalUnitDialog: TCastleOpenPascalUnitDialog;
    MenuItemPopupNewUnitEmpty: TMenuItem;
    MenuItemPopupNewUnitClass: TMenuItem;
    MenuItemPopupNewUnitView: TMenuItem;
    MenuItemPopupNewUnitBehavior: TMenuItem;
    MenuItemPopupNewUnit: TMenuItem;
    Separator333: TMenuItem;
    MenuItemNewUnitView: TMenuItem;
    MenuItemNewUnitClass: TMenuItem;
    MenuItemNewUnitEmpty: TMenuItem;
    MenuItemNewUnitBehavior: TMenuItem;
    MenuItemNewUnit: TMenuItem;
    Separator22: TMenuItem;
    MenuItemEditUnitCode: TMenuItem;
    MenuItemOpenProjectCode: TMenuItem;
    MenuItemCode: TMenuItem;
    MenuItemNewDirectory: TMenuItem;
    MenuItemShellTreeSeparator13123: TMenuItem;
    MenuItemShellTreeRefresh: TMenuItem;
    PanelWarnings: TPanel;
    ShellIcons: TImageList;
    ListWarnings: TListBox;
    MenuItemRename: TMenuItem;
    MenuItemRedo: TMenuItem;
    MenuItemUndo: TMenuItem;
    MenuItemSeparator78: TMenuItem;
    MenuItemReferenceOfCurrent: TMenuItem;
    MenuItemRefreshDir: TMenuItem;
    MenuItemSeparator123123213: TMenuItem;
    MenuItemOpenDirFromFile: TMenuItem;
    MenuItemDeleteFile: TMenuItem;
    MenuItemOpenDefault: TMenuItem;
    MenuItemShellTreeOpenDir: TMenuItem;
    MenuItemPreferences: TMenuItem;
    N1: TMenuItem;
    MenuItemDuplicateComponent: TMenuItem;
    MenuItemPasteComponent: TMenuItem;
    MenuItemCopyComponent: TMenuItem;
    MenuItemSupport: TMenuItem;
    MenuItemSeparator788: TMenuItem;
    MenuItemRestartRebuildEditor: TMenuItem;
    MenuItemSeparator1300: TMenuItem;
    MenuItemSeparator170: TMenuItem;
    MenuItemDesignNewUserInterfaceCustomRoot: TMenuItem;
    MenuItemDesignNewTransformCustomRoot: TMenuItem;
    MenuItemDesignDeleteComponent: TMenuItem;
    MenuItemDesignAddTransform: TMenuItem;
    MenuItemDesignAddUserInterface: TMenuItem;
    MenuItemSeparator150: TMenuItem;
    MenuItemDesignClose: TMenuItem;
    MenuItemDesign: TMenuItem;
    OpenDesignDialog: TCastleOpenDialog;
    MenuItemOpenDesign: TMenuItem;
    MenuItemSeparator201: TMenuItem;
    MenuItemDesignNewTransform: TMenuItem;
    MenuItemDesignNewUserInterfaceRect: TMenuItem;
    ShellListPopupMenu: TPopupMenu;
    OutputPopup: TPopupMenu;
    ShellTreePopupMenu: TPopupMenu;
    SaveDesignDialog: TCastleSaveDialog;
    MenuItemSaveAsDesign: TMenuItem;
    MenuItemSaveDesign: TMenuItem;
    ListOutput: TListBox;
    MainMenu1: TMainMenu;
    MenuItemSeparator101: TMenuItem;
    MenuItemStopProcess: TMenuItem;
    MenuItemSeprator100: TMenuItem;
    MenuItemAutoGenerateClean: TMenuItem;
    MenuItemAutoGenerateTextures: TMenuItem;
    MenuItemPackageSource: TMenuItem;
    MenuItemModeRelease: TMenuItem;
    MenuItemPackage: TMenuItem;
    Separator3333: TMenuItem;
    MenuItemModeDebug: TMenuItem;
    MenuItemSeparator3: TMenuItem;
    MenuItemSeparator2: TMenuItem;
    MenuItemReference: TMenuItem;
    MenuItemManual: TMenuItem;
    MenuItemCgeWww: TMenuItem;
    MenuItemAbout: TMenuItem;
    MenuItemSeparator: TMenuItem;
    MenuItemHelp: TMenuItem;
    MenuItemClean: TMenuItem;
    MenuItemOnlyRun: TMenuItem;
    MenuItemCompileRun: TMenuItem;
    MenuItemCompile: TMenuItem;
    MenuItemSwitchProject: TMenuItem;
    MenuItemRun: TMenuItem;
    MenuItemFile: TMenuItem;
    MenuItemQuit: TMenuItem;
    PageControlBottom: TPageControl;
    PanelAboveTabs: TPanel;
    SplitterBetweenFiles: TSplitter;
    Splitter2: TSplitter;
    TabFiles: TTabSheet;
    TabOutput: TTabSheet;
    ProcessUpdateTimer: TTimer;
    TabWarnings: TTabSheet;
    procedure ActionComponentDuplicateLinkedExecute(Sender: TObject);
    procedure ActionCopyUrlExecute(Sender: TObject);
    procedure ActionExportToModelExecute(Sender: TObject);
    procedure ActionFindNextExecute(Sender: TObject);
    procedure ActionFindToggleExecute(Sender: TObject);
    procedure ActionImportSketchfabExecute(Sender: TObject);
    procedure ActionMaximizePreviewExecute(Sender: TObject);
    procedure ActionPhysicsShowAllJointsToolsExecute(Sender: TObject);
    procedure ActionPhysicsHideAllJointsToolsExecute(Sender: TObject);
    procedure ActionFocusDesignExecute(Sender: TObject);
    procedure ActionModeInteractExecute(Sender: TObject);
    procedure ActionModeRotateExecute(Sender: TObject);
    procedure ActionModeScaleExecute(Sender: TObject);
    procedure ActionModeUniversalExecute(Sender: TObject);
    procedure ActionModeSelectExecute(Sender: TObject);
    procedure ActionModeTranslateExecute(Sender: TObject);
    procedure ActionPlayStopExecute(Sender: TObject);
    procedure ActionPlayStopUpdate(Sender: TObject);
    procedure ActionDevicesExecute(Sender: TObject);
    procedure ActionRunParameterCapabilitiesDefaultExecute(Sender: TObject);
    procedure ActionRunParameterCapabilitiesForceFixedFunctionExecute(
      Sender: TObject);
    procedure ActionRunParameterCapabilitiesForceModernExecute(Sender: TObject);
    procedure ActionRunParameterDefaultWindowOrFullscreenExecute(Sender: TObject
      );
    procedure ActionRunParameterDisableFpsLimitExecute(Sender: TObject);
    procedure ActionRunParameterDisableSoundExecute(Sender: TObject);
    procedure ActionRunParameterPretendTouchDeviceExecute(Sender: TObject);
    procedure ActionRunParameterRequestFullScreenExecute(Sender: TObject);
    procedure ActionRunParameterRequestWindowExecute(Sender: TObject);
    procedure ActionSavePlatformAsDefaultExecute(Sender: TObject);
    procedure ActionSavePlatformAsDefaultUpdate(Sender: TObject);
    procedure ActionShowCollidersExecute(Sender: TObject);
    procedure ActionSimulationPauseUnpauseExecute(Sender: TObject);
    procedure ActionSimulationPauseUnpauseUpdate(Sender: TObject);
    procedure ActionSimulationPlayStopExecute(Sender: TObject);
    procedure ActionSimulationPlayStopUpdate(Sender: TObject);
    procedure ActionUnInstallExecute(Sender: TObject);
    procedure ActionViewportGridAxisExecute(Sender: TObject);
    procedure ActionComponentCutExecute(Sender: TObject);
    procedure ActionComponentSaveSelectedExecute(Sender: TObject);
    procedure ActionViewportAlignCameraToViewExecute(Sender: TObject);
    procedure ActionViewportAlignViewToCameraExecute(Sender: TObject);
    procedure ActionViewportGridAxisUpdate(Sender: TObject);
    procedure ActionViewportRenderNextExecute(Sender: TObject);
    procedure ActionViewportRenderNormalExecute(Sender: TObject);
    procedure ActionViewportRenderSolidWireframeExecute(Sender: TObject);
    procedure ActionViewportRenderWireframeOnlyExecute(Sender: TObject);
    procedure ActionViewportToggleProjectionExecute(Sender: TObject);
    procedure ActionNavigation2DExecute(Sender: TObject);
    procedure ActionNavigationExamineExecute(Sender: TObject);
    procedure ActionNavigationFlyExecute(Sender: TObject);
    procedure ActionNavigationToggle2DExecute(Sender: TObject);
    procedure ActionSystemInformationExecute(Sender: TObject);
    procedure ActionOutputCleanExecute(Sender: TObject);
    procedure ActionNewSpriteSheetExecute(Sender: TObject);
    procedure ActionEditAssociatedUnitExecute(Sender: TObject);
    procedure ActionEditUnitExecute(Sender: TObject);
    procedure ActionNewUnitClassExecute(Sender: TObject);
    procedure ActionNewUnitEmptyExecute(Sender: TObject);
    procedure ActionNewUnitViewExecute(Sender: TObject);
    procedure ActionNewUnitBehaviorExecute(Sender: TObject);
    procedure ActionNewUnitHereClassExecute(Sender: TObject);
    procedure ActionNewUnitHereEmptyExecute(Sender: TObject);
    procedure ActionNewUnitHereViewExecute(Sender: TObject);
    procedure ActionNewUnitHereBehaviorExecute(Sender: TObject);
    procedure ActionOpenProjectCodeExecute(Sender: TObject);
    procedure ActionOutputCopyAllExecute(Sender: TObject);
    procedure ActionOutputCopySelectedExecute(Sender: TObject);
    procedure ActionOutputCopySelectedUpdate(Sender: TObject);
    procedure ActionRegenerateProjectExecute(Sender: TObject);
    procedure ActionViewportBackExecute(Sender: TObject);
    procedure ActionViewportBottomExecute(Sender: TObject);
    procedure ActionViewportFrontExecute(Sender: TObject);
    procedure ActionViewportLeftExecute(Sender: TObject);
    procedure ActionViewportRightExecute(Sender: TObject);
    procedure ActionViewportSetup2DExecute(Sender: TObject);
    procedure ActionViewportTopExecute(Sender: TObject);
    procedure ActionViewportViewAllExecute(Sender: TObject);
    procedure ActionViewportViewSelectedExecute(Sender: TObject);
    procedure ActionViewportUpdate(Sender: TObject);
    procedure ActionWarningsCleanExecute(Sender: TObject);
    procedure ActionWarningsCopyAllExecute(Sender: TObject);
    procedure ActionWarningsCopySelectedExecute(Sender: TObject);
    procedure ApplicationProperties1Activate(Sender: TObject);
    procedure ApplicationProperties1Deactivate(Sender: TObject);
    procedure ApplicationProperties1Exception(Sender: TObject; E: Exception);
    procedure FormChangeBounds(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormHide(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure ListOpenExistingViewDblClick(Sender: TObject);
    procedure ListOutputDblClick(Sender: TObject);
    procedure MenuItemCacheCleanClick(Sender: TObject);
    procedure MenuItemCacheClick(Sender: TObject);
    procedure MenuItemDesignNewNonVisualClick(Sender: TObject);
    procedure MenuItemEnableDisableDockingClick(Sender: TObject);
    procedure MenuItemInstallClick(Sender: TObject);
    procedure MenuItemNewDirectoryClick(Sender: TObject);
    procedure MenuItemRenameClick(Sender: TObject);
    procedure MenuItemShellTreeRefreshClick(Sender: TObject);
    procedure MenuItemUIDesignClick(Sender: TObject);
    procedure MenuItemUIExplorerClick(Sender: TObject);
    procedure MenuItemUIFilesClick(Sender: TObject);
    procedure MenuItemUIHierarchyClick(Sender: TObject);
    procedure MenuItemUIOutputClick(Sender: TObject);
    procedure MenuItemUIPropertiesClick(Sender: TObject);
    procedure MenuItemUIRestoreDefaultDockSettingsClick(Sender: TObject);
    procedure MenuItemUIWarningsClick(Sender: TObject);
    procedure UpdateUndo(Sender: TObject);
    procedure UpdateRenameItem(Sender: TObject);
    procedure MenuItemRedoClick(Sender: TObject);
    procedure MenuItemUndoClick(Sender: TObject);
    procedure MenuItemDeleteFileClick(Sender: TObject);
    procedure MenuItemOpenDefaultClick(Sender: TObject);
    procedure MenuItemOpenDirFromFileClick(Sender: TObject);
    procedure MenuItemPreferencesClick(Sender: TObject);
    procedure MenuItemAutoGenerateCleanClick(Sender: TObject);
    procedure MenuItemAboutClick(Sender: TObject);
    procedure MenuItemAutoGenerateTexturesClick(Sender: TObject);
    procedure MenuItemStopProcessClick(Sender: TObject);
    procedure MenuItemCgeWwwClick(Sender: TObject);
    procedure MenuItemCleanClick(Sender: TObject);
    procedure MenuItemCompileClick(Sender: TObject);
    procedure MenuItemCompileRunClick(Sender: TObject);
    procedure ActionCopyComponentExecute(Sender: TObject);
    procedure MenuItemDesignCloseClick(Sender: TObject);
    procedure ActionDeleteComponentExecute(Sender: TObject);
    procedure ActionDuplicateComponentExecute(Sender: TObject);
    procedure MenuItemManualClick(Sender: TObject);
    procedure MenuItemModeDebugClick(Sender: TObject);
    procedure MenuItemDesignNewUserInterfaceRectClick(Sender: TObject);
    procedure MenuItemDesignNewTransformClick(Sender: TObject);
    procedure MenuItemOnlyRunClick(Sender: TObject);
    procedure MenuItemOpenDesignClick(Sender: TObject);
    procedure MenuItemPackageClick(Sender: TObject);
    procedure MenuItemPackageSourceClick(Sender: TObject);
    procedure ActionPasteComponentExecute(Sender: TObject);
    procedure MenuItemQuitClick(Sender: TObject);
    procedure MenuItemReferenceClick(Sender: TObject);
    procedure MenuItemModeReleaseClick(Sender: TObject);
    procedure MenuItemReferenceOfCurrentClick(Sender: TObject);
    procedure MenuItemRefreshDirClick(Sender: TObject);
    procedure MenuItemRestartRebuildEditorClick(Sender: TObject);
    procedure MenuItemSaveAsDesignClick(Sender: TObject);
    procedure MenuItemSaveDesignClick(Sender: TObject);
    procedure MenuItemShellTreeOpenDirClick(Sender: TObject);
    procedure MenuItemSupportClick(Sender: TObject);
    procedure MenuItemSwitchProjectClick(Sender: TObject);
    procedure ProcessUpdateTimerTimer(Sender: TObject);
    procedure ShellListPopupMenuPopup(Sender: TObject);
  private
    type
      // Argument for RefreshFiles
      TRefreshFiles = (
        // only files (not directories) within current directory changed
        rfFilesInCurrentDir,
        // files or directories, but only within current directory (not outside) changed
        rfEverythingInCurrentDir,
        // everything potentially changed
        rfEverything
      );
    var
      Manifest: TCastleManifest;
      ProjectName: String;
      ProjectPath, ProjectPathUrl, ProjectStandaloneSource,
        ProjectLazarus, ProjectDelphi: String;
      BuildMode: TBuildMode;
      OutputList: TOutputList;
      RunningProcess: TAsynchronousProcessQueue;
      Design: TDesignFrame;
      DesignObserver: TFreeNotificationObserver;
      ShellListView1: TCastleShellListView;
      ShellTreeView1: TCastleShellTreeView;
      ViewFileFrame: TViewFileFrame;
      SplitterBetweenViewFile: TSplitter;
      Docking: Boolean;
      WantedDocking: Boolean;
      ErrorShownRefreshFilesMissingDirectory: Boolean;
      { Non-zero prevents the ShellListViewSelectItem from updating
        preview window (ViewFileFrame). }
      ShellListViewUpdating: Cardinal;
      PlatformsInfo: TPlatformInfoList;
      { TMenuItem that corresponds to TPlatformInfo
        with TPlatformInfo.UseDefault. }
      MenuItemDefaultPlatform: TMenuItem;
      { TMenuItem that corresponds to "Same As Editor" platform }
      MenuItemSameAsEditorPlatform: TMenuItem;
      CurrentPlatformInfo: Integer; //< Index to PlatformsInfo
      CurrentPackageFormat: TPackageFormat;
      ProjectViews: TProjectViewList;
      { Anchor docking forms }
      DesignForm: TForm;
      DesignHierarchyForm: TForm;
      DesignPropertiesForm: TForm;
      DesignExplorerForm: TForm;
      DesignFilesForm: TForm;
      DesignOutputForm: TForm;
      DesignWarningsForm: TForm;
      PanelFilesContainer: TPanel;
      PanelFilesTop: TPanel;
      EditFileFilter: TEdit;
      BtnFilterAll: TSpeedButton;
      BtnFilter3D: TSpeedButton;
      BtnFilterDesigns: TSpeedButton;
      BtnFilterImages: TSpeedButton;
      BtnFilterAudio: TSpeedButton;
      BtnFilterCode: TSpeedButton;
      BtnFilesViewStyle: TSpeedButton;
      MenuItemVerboseBuildTool: TMenuItem;
      MenuItemOutputWordWrap: TMenuItem;
      MenuItemProjectOptions: TMenuItem;
      TabComponents: TTabSheet;
      PanelComponentsTop: TPanel;
      EditComponentPaletteFilter: TEdit;
      BtnCompAll: TSpeedButton;
      BtnCompUI: TSpeedButton;
      BtnCompTransform: TSpeedButton;
      BtnCompBehavior: TSpeedButton;
      BtnCompNonVisual: TSpeedButton;
      ListViewComponents: TListView;
      ComponentPaletteIcons: TImageList;
      FCurrentComponentPaletteCategory: Integer;
      FCurrentAssetCategoryMask: String;
      FLastActivateRefreshTick: QWord;
      FMcpBridge: TEditorMcpBridge;
      MenuItemMcpRoot: TMenuItem;
      MenuItemMcpStatus: TMenuItem;
      MenuItemMcpModes: array [TMcpAutonomyMode] of TMenuItem;
      MenuItemMcpPort: TMenuItem;
      MenuItemMcpAuthToken: TMenuItem;
      MenuItemMcpCopyConfig: TMenuItem;
      MenuItemDesignSandboxesDiff: TMenuItem;
      MenuItemTerrainBrushMode: TMenuItem;
      MenuItemScatterBrushMode: TMenuItem;
      MenuItemPinScatterInstances: TMenuItem;
      MenuItemNprShaderStudio: TMenuItem;
      MenuItemLightBudgetOverlay: TMenuItem;
      MenuItemReviewPins: TMenuItem;
      MenuItemDrop3DReviewPin: TMenuItem;
      FWasmPreviewServer: TWasmPreviewHttpServer;
      MenuItemWasmPreview: TMenuItem;
      MenuItemPrefabOverrides: TMenuItem;
      MenuItemWorldMinimap: TMenuItem;
      MenuItemSequencer: TMenuItem;
      MenuItemStateGraph: TMenuItem;
      MenuItemParticleStudio: TMenuItem;
      MenuItemNavNetwork: TMenuItem;
      MenuItemAudioMixer: TMenuItem;
      MenuItemAssetGraph: TMenuItem;
      MenuItemPostProcess: TMenuItem;
      MenuItemLocalization: TMenuItem;
      MenuItemResponsiveSim: TMenuItem;
      MenuItemVariantManager: TMenuItem;
      MenuItemSplineStudio: TMenuItem;
      MenuItemDecalStudio: TMenuItem;
      MenuItemTimeOfDayStudio: TMenuItem;
      MenuItemDataTableStudio: TMenuItem;
      MenuItemModularSnap: TMenuItem;
      MenuItemDialogueQuest: TMenuItem;
      MenuItemFoliageBiome: TMenuItem;
      MenuItemIkRig: TMenuItem;
      MenuItemDestructible: TMenuItem;
      MenuItemFrameProfiler: TMenuItem;
      MenuItemMaterialGraph: TMenuItem;
      MenuItemWaterStudio: TMenuItem;
      MenuItemCsgStudio: TMenuItem;
      MenuItemAbilityStudio: TMenuItem;
      MenuItemInputStudio: TMenuItem;
      MenuItemVirtualCamera: TMenuItem;
      MenuItemClothStudio: TMenuItem;
      MenuItemUtilityAi: TMenuItem;
      MenuItemSaveReplay: TMenuItem;
      MenuItemStudioHub: TMenuItem;
      MenuItemVehicleStudio: TMenuItem;
      MenuItemBlendMontage: TMenuItem;
      MenuItemEqsStudio: TMenuItem;
      MenuItemInventoryStudio: TMenuItem;
      MenuItemNetcodeStudio: TMenuItem;
      MenuItemMetaSoundStudio: TMenuItem;
      MenuItemTilemapStudio: TMenuItem;
      MenuItemVolumetricStudio: TMenuItem;
      MenuItemGeometryScript: TMenuItem;
      MenuItemPlaytestGauntlet: TMenuItem;
      MenuItemMotionMatching: TMenuItem;
      MenuItemMassEntity: TMenuItem;
      MenuItemVoxelStudio: TMenuItem;
      MenuItemFluidStudio: TMenuItem;
      MenuItemRagdollStudio: TMenuItem;
      MenuItemCommonUiStudio: TMenuItem;
      MenuItemHlodStudio: TMenuItem;
      MenuItemRibbonStudio: TMenuItem;
      MenuItemSettlementStudio: TMenuItem;
      MenuItemTelemetryInsights: TMenuItem;
      MenuItemStateTree: TMenuItem;
      MenuItemControlRig: TMenuItem;
      MenuItemSpringArm: TMenuItem;
      MenuItemErosionStudio: TMenuItem;
      MenuItemMegaLights: TMenuItem;
      MenuItemGameplayCue: TMenuItem;
      MenuItemDataLayers: TMenuItem;
      MenuItemJiggleBone: TMenuItem;
      MenuItemSoundscape: TMenuItem;
      MenuItemRegressionHarness: TMenuItem;
      MenuItemChooserTable: TMenuItem;
      MenuItemGroomStudio: TMenuItem;
      MenuItemTraversalStudio: TMenuItem;
      MenuItemRvtStudio: TMenuItem;
      MenuItemMoverStudio: TMenuItem;
      MenuItemCameraRail: TMenuItem;
      MenuItemMeshletStudio: TMenuItem;
      MenuItemTetSoftBody: TMenuItem;
      MenuItemMassTraffic: TMenuItem;
      MenuItemLiveCookAuditor: TMenuItem;
      MenuItemSurfaceGiStudio: TMenuItem;
      MenuItemContextualAnim: TMenuItem;
      MenuItemTargetingStudio: TMenuItem;
      MenuItemMutableStudio: TMenuItem;
      MenuItemRiverStudio: TMenuItem;
      MenuItemOccluderFader: TMenuItem;
      MenuItemGameplayDebugger: TMenuItem;
      MenuItemWindStudio: TMenuItem;
      MenuItemPreloadStudio: TMenuItem;
      MenuItemCollabPresence: TMenuItem;
      MenuItemSubstrateStudio: TMenuItem;
      MenuItemFireGrid2D: TMenuItem;
      MenuItemGameplayMessenger: TMenuItem;
      MenuItemOctahedralImpostor: TMenuItem;
      MenuItemPoseSnapshot: TMenuItem;
      MenuItemMacroRecorder: TMenuItem;
      MenuItemGravityField: TMenuItem;
      MenuItemCloudShadows: TMenuItem;
      MenuItemPrefabDiffMerge: TMenuItem;
      MenuItemBallisticStudio: TMenuItem;
      MenuItemAcousticSpace: TMenuItem;
      MenuItemBudgetTreemap: TMenuItem;
      MenuItemLodInstancing: TMenuItem;
      MenuItemShaderComplexity: TMenuItem;
      MenuItemBlueprintEditor: TMenuItem;
      MenuItemPcgGraph: TMenuItem;
      MenuItemAnimBlueprint: TMenuItem;
      MenuItemBehaviorTree: TMenuItem;
      MenuItemNiagaraStack: TMenuItem;
      MenuItemWidgetAnim: TMenuItem;
      MenuItemIkRetargeter: TMenuItem;
      MenuItemPhysicsAsset: TMenuItem;
      MenuItemUvEditor: TMenuItem;
      MenuItemLevelInstance: TMenuItem;
      MenuItemMaterialInstance: TMenuItem;
      MenuItemMeshEditor: TMenuItem;
      MenuItemRecastNavMesh: TMenuItem;
      MenuItemLandscapeLayers: TMenuItem;
      MenuItemBlueprintScs: TMenuItem;
      MenuItemVertexPaint: TMenuItem;
      MenuItemTakeRecorder: TMenuItem;
      MenuItemInterchange: TMenuItem;
      MenuItemLightmassBaker: TMenuItem;
      MenuItemRemoteControl: TMenuItem;
      MenuItemDockableWorkspace: TMenuItem;
      MenuItemSubEditorViewport: TMenuItem;
      MenuItemGltfSkinBinding: TMenuItem;
      MenuItemX3DMeshBufferBinding: TMenuItem;
      MenuItemGlslEffectCodegen: TMenuItem;
      MenuItemPieLiveGraphDebugger: TMenuItem;
      MenuItemGpuInstancedBatches: TMenuItem;
      MenuItemGpuNiagaraRenderer: TMenuItem;
      MenuItemAssetReferenceViewer: TMenuItem;
      MenuItemRhiComputeBridge: TMenuItem;
      MenuItemMovieRenderQueue: TMenuItem;
      MenuItemVirtualShadowMaps: TMenuItem;
      MenuItemPcgBiomeCore: TMenuItem;
      MenuItemChaosVisualDebugger: TMenuItem;
      MenuItemMetaHumanRigLogic: TMenuItem;
      MenuItemModularControlRig: TMenuItem;
      MenuItemGameplayCameraSystem: TMenuItem;
      MenuItemZenDdcIoStore: TMenuItem;
      MenuItemPixelStreaming2: TMenuItem;
      MenuItemFunctionalTestFrontend: TMenuItem;
      MenuItemDataflowFracture: TMenuItem;
      MenuItemChaosClothPanel: TMenuItem;
      MenuItemNaniteTessellation: TMenuItem;
      MenuItemHeterogeneousVolumes: TMenuItem;
      MenuItemSkeletalDeformerMl: TMenuItem;
      MenuItemNDisplayIcvfx: TMenuItem;
      MenuItemDmxLightingConsole: TMenuItem;
      MenuItemZoneGraphSmartObjects: TMenuItem;
      MenuItemWorldPartition2dGrid: TMenuItem;
      MenuItemUnrealHordeUba: TMenuItem;
      MenuItemUsdStageLayer: TMenuItem;
      MenuItemComposurePlate: TMenuItem;
      MenuItemMotionDesignCloner: TMenuItem;
      MenuItemChaosModularVehicle: TMenuItem;
      MenuItemWaterBuoyancyPontoons: TMenuItem;
      MenuItemNiagaraFluidsGrid3d: TMenuItem;
      MenuItemMassAvoidanceLod: TMenuItem;
      MenuItemMotionWarpingWindows: TMenuItem;
      MenuItemWidgetReflectorSlate: TMenuItem;
      MenuItemZenCookOnTheFly: TMenuItem;
      MenuItemPathTracerReference: TMenuItem;
      MenuItemLandscapeGrassWpo: TMenuItem;
      MenuItemRbfPoseDriver: TMenuItem;
      MenuItemAudioInsightsModulation: TMenuItem;
      MenuItemNavMeshInvokerPool: TMenuItem;
      MenuItemDataValidationGate: TMenuItem;
      MenuItemPcgSubdivisionGrammar: TMenuItem;
      MenuItemSequencerTimeWarpLayers: TMenuItem;
      MenuItemLumenCardAtlas: TMenuItem;
      MenuItemMemoryInsightsLlm: TMenuItem;
      MenuItemSvtVirtualTexturePool: TMenuItem;
      MenuItemChaosCachePlayer: TMenuItem;
      MenuItemNaniteSkeletalSkinning: TMenuItem;
      MenuItemPsoPrecacheBundling: TMenuItem;
      MenuItemInstancedStructBag: TMenuItem;
      MenuItemModelingCageBaker: TMenuItem;
      MenuItemAnimNextSchedule: TMenuItem;
      MenuItemColorCorrectRegions: TMenuItem;
      MenuItemElectraImgMediaExr: TMenuItem;
      MenuItemAssetAuditPakchunk: TMenuItem;
      MenuItemDaySequenceVault: TMenuItem;
      MenuItemMetaHumanAnimatorSolve: TMenuItem;
      MenuItemTextureGraphBaker: TMenuItem;
      MenuItemRewindDebuggerTrace: TMenuItem;
      MenuItemSwitchboardConcert: TMenuItem;
      MenuItemNetworkInsightsPushModel: TMenuItem;
      MenuItemPixelInspectorRdg: TMenuItem;
      MenuItemPcgGpuComputeHlsl: TMenuItem;
      MenuItemMaterialAnalyzerVgpr: TMenuItem;
      MenuItemProjectLauncherDlc: TMenuItem;
      MenuItemAnimationWarping: TMenuItem;
      MenuItemSkeletalMergeAnimSharing: TMenuItem;
      MenuItemSubstrateGlintLut: TMenuItem;
      MenuItemSparseVolumeTexVdb: TMenuItem;
      MenuItemChaosFleshMuscles: TMenuItem;
      MenuItemAudioMotorSimRpm: TMenuItem;
      MenuItemChaosNetworkedPhysics: TMenuItem;
      MenuItemCameraLensFileFiz: TMenuItem;
      MenuItemRigVmBytecodeOpt: TMenuItem;
      MenuItemCsvProfilerPerfReport: TMenuItem;
      MenuItemTemporalSuperRes: TMenuItem;
      MenuItemFastGeoStreaming: TMenuItem;
      MenuItemLumenHwrtHitLighting: TMenuItem;
      MenuItemGasPredictionKey: TMenuItem;
      MenuItemControlRigPhysics: TMenuItem;
      MenuItemCommonLoadingScreen: TMenuItem;
      MenuItemMassReplicationBubble: TMenuItem;
      MenuItemDynamicMeshBvhSculpt: TMenuItem;
      MenuItemChaosVehicleAeroTherm: TMenuItem;
      MenuItemAutomationDriverSlate: TMenuItem;
      MenuItemMovieRenderGraph: TMenuItem;
      MenuItemLiveLinkHubRouter: TMenuItem;
      MenuItemCharacterTrajectoryPred: TMenuItem;
      MenuItemMetaSoundBuilderGraph: TMenuItem;
      MenuItemLandscapePatchStack: TMenuItem;
      MenuItemNiagaraVectorVmSimd: TMenuItem;
      MenuItemEnhancedInputComboAudit: TMenuItem;
      MenuItemSlatePostBufferBlur: TMenuItem;
      MenuItemTaskGraphSchedulerProf: TMenuItem;
      MenuItemIoStoreOnDemandHttp: TMenuItem;
    procedure CreateMcpServerMenu;
    procedure UpdateMcpMenuState;
    procedure MenuItemMcpRootClick(Sender: TObject);
    procedure MenuItemMcpModeClick(Sender: TObject);
    procedure MenuItemMcpPortClick(Sender: TObject);
    procedure MenuItemMcpAuthTokenClick(Sender: TObject);
    procedure MenuItemMcpCopyConfigClick(Sender: TObject);
    procedure MenuItemDesignSandboxesDiffClick(Sender: TObject);
    procedure MenuItemTerrainBrushModeClick(Sender: TObject);
    procedure MenuItemScatterBrushModeClick(Sender: TObject);
    procedure MenuItemPinScatterInstancesClick(Sender: TObject);
    procedure MenuItemNprShaderStudioClick(Sender: TObject);
    procedure MenuItemLightBudgetOverlayClick(Sender: TObject);
    procedure MenuItemReviewPinsClick(Sender: TObject);
    procedure MenuItemDrop3DReviewPinClick(Sender: TObject);
    procedure MenuItemWasmPreviewClick(Sender: TObject);
    procedure WasmPreviewServerLog(const Msg: String);
    procedure CompileWebTargetFromPreviewDialog;
    procedure MenuItemPrefabOverridesClick(Sender: TObject);
    procedure MenuItemWorldMinimapClick(Sender: TObject);
    procedure MenuItemSequencerClick(Sender: TObject);
    procedure MenuItemStateGraphClick(Sender: TObject);
    procedure MenuItemParticleStudioClick(Sender: TObject);
    procedure MenuItemNavNetworkClick(Sender: TObject);
    procedure MenuItemAudioMixerClick(Sender: TObject);
    procedure MenuItemAssetGraphClick(Sender: TObject);
    procedure MenuItemPostProcessClick(Sender: TObject);
    procedure MenuItemLocalizationClick(Sender: TObject);
    procedure MenuItemResponsiveSimClick(Sender: TObject);
    procedure MenuItemVariantManagerClick(Sender: TObject);
    procedure MenuItemSplineStudioClick(Sender: TObject);
    procedure MenuItemDecalStudioClick(Sender: TObject);
    procedure MenuItemTimeOfDayStudioClick(Sender: TObject);
    procedure MenuItemDataTableStudioClick(Sender: TObject);
    procedure MenuItemModularSnapClick(Sender: TObject);
    procedure MenuItemDialogueQuestClick(Sender: TObject);
    procedure MenuItemFoliageBiomeClick(Sender: TObject);
    procedure MenuItemIkRigClick(Sender: TObject);
    procedure MenuItemDestructibleClick(Sender: TObject);
    procedure MenuItemFrameProfilerClick(Sender: TObject);
    procedure MenuItemMaterialGraphClick(Sender: TObject);
    procedure MenuItemWaterStudioClick(Sender: TObject);
    procedure MenuItemCsgStudioClick(Sender: TObject);
    procedure MenuItemAbilityStudioClick(Sender: TObject);
    procedure MenuItemInputStudioClick(Sender: TObject);
    procedure MenuItemVirtualCameraClick(Sender: TObject);
    procedure MenuItemClothStudioClick(Sender: TObject);
    procedure MenuItemUtilityAiClick(Sender: TObject);
    procedure MenuItemSaveReplayClick(Sender: TObject);
    procedure MenuItemStudioHubClick(Sender: TObject);
    procedure MenuItemVehicleStudioClick(Sender: TObject);
    procedure MenuItemBlendMontageClick(Sender: TObject);
    procedure MenuItemEqsStudioClick(Sender: TObject);
    procedure MenuItemInventoryStudioClick(Sender: TObject);
    procedure MenuItemNetcodeStudioClick(Sender: TObject);
    procedure MenuItemMetaSoundStudioClick(Sender: TObject);
    procedure MenuItemTilemapStudioClick(Sender: TObject);
    procedure MenuItemVolumetricStudioClick(Sender: TObject);
    procedure MenuItemGeometryScriptClick(Sender: TObject);
    procedure MenuItemPlaytestGauntletClick(Sender: TObject);
    procedure MenuItemMotionMatchingClick(Sender: TObject);
    procedure MenuItemMassEntityClick(Sender: TObject);
    procedure MenuItemVoxelStudioClick(Sender: TObject);
    procedure MenuItemFluidStudioClick(Sender: TObject);
    procedure MenuItemRagdollStudioClick(Sender: TObject);
    procedure MenuItemCommonUiStudioClick(Sender: TObject);
    procedure MenuItemHlodStudioClick(Sender: TObject);
    procedure MenuItemRibbonStudioClick(Sender: TObject);
    procedure MenuItemSettlementStudioClick(Sender: TObject);
    procedure MenuItemTelemetryInsightsClick(Sender: TObject);
    procedure MenuItemStateTreeClick(Sender: TObject);
    procedure MenuItemControlRigClick(Sender: TObject);
    procedure MenuItemSpringArmClick(Sender: TObject);
    procedure MenuItemErosionStudioClick(Sender: TObject);
    procedure MenuItemMegaLightsClick(Sender: TObject);
    procedure MenuItemGameplayCueClick(Sender: TObject);
    procedure MenuItemDataLayersClick(Sender: TObject);
    procedure MenuItemJiggleBoneClick(Sender: TObject);
    procedure MenuItemSoundscapeClick(Sender: TObject);
    procedure MenuItemRegressionHarnessClick(Sender: TObject);
    procedure MenuItemChooserTableClick(Sender: TObject);
    procedure MenuItemGroomStudioClick(Sender: TObject);
    procedure MenuItemTraversalStudioClick(Sender: TObject);
    procedure MenuItemRvtStudioClick(Sender: TObject);
    procedure MenuItemMoverStudioClick(Sender: TObject);
    procedure MenuItemCameraRailClick(Sender: TObject);
    procedure MenuItemMeshletStudioClick(Sender: TObject);
    procedure MenuItemTetSoftBodyClick(Sender: TObject);
    procedure MenuItemMassTrafficClick(Sender: TObject);
    procedure MenuItemLiveCookAuditorClick(Sender: TObject);
    procedure MenuItemSurfaceGiStudioClick(Sender: TObject);
    procedure MenuItemContextualAnimClick(Sender: TObject);
    procedure MenuItemTargetingStudioClick(Sender: TObject);
    procedure MenuItemMutableStudioClick(Sender: TObject);
    procedure MenuItemRiverStudioClick(Sender: TObject);
    procedure MenuItemOccluderFaderClick(Sender: TObject);
    procedure MenuItemGameplayDebuggerClick(Sender: TObject);
    procedure MenuItemWindStudioClick(Sender: TObject);
    procedure MenuItemPreloadStudioClick(Sender: TObject);
    procedure MenuItemCollabPresenceClick(Sender: TObject);
    procedure MenuItemSubstrateStudioClick(Sender: TObject);
    procedure MenuItemFireGrid2DClick(Sender: TObject);
    procedure MenuItemGameplayMessengerClick(Sender: TObject);
    procedure MenuItemOctahedralImpostorClick(Sender: TObject);
    procedure MenuItemPoseSnapshotClick(Sender: TObject);
    procedure MenuItemMacroRecorderClick(Sender: TObject);
    procedure MenuItemGravityFieldClick(Sender: TObject);
    procedure MenuItemCloudShadowsClick(Sender: TObject);
    procedure MenuItemPrefabDiffMergeClick(Sender: TObject);
    procedure MenuItemBallisticStudioClick(Sender: TObject);
    procedure MenuItemAcousticSpaceClick(Sender: TObject);
    procedure MenuItemBudgetTreemapClick(Sender: TObject);
    procedure MenuItemLodInstancingClick(Sender: TObject);
    procedure MenuItemShaderComplexityClick(Sender: TObject);
    procedure MenuItemBlueprintEditorClick(Sender: TObject);
    procedure MenuItemPcgGraphClick(Sender: TObject);
    procedure MenuItemAnimBlueprintClick(Sender: TObject);
    procedure MenuItemBehaviorTreeClick(Sender: TObject);
    procedure MenuItemNiagaraStackClick(Sender: TObject);
    procedure MenuItemWidgetAnimClick(Sender: TObject);
    procedure MenuItemIkRetargeterClick(Sender: TObject);
    procedure MenuItemPhysicsAssetClick(Sender: TObject);
    procedure MenuItemUvEditorClick(Sender: TObject);
    procedure MenuItemLevelInstanceClick(Sender: TObject);
    procedure MenuItemMaterialInstanceClick(Sender: TObject);
    procedure MenuItemMeshEditorClick(Sender: TObject);
    procedure MenuItemRecastNavMeshClick(Sender: TObject);
    procedure MenuItemLandscapeLayersClick(Sender: TObject);
    procedure MenuItemBlueprintScsClick(Sender: TObject);
    procedure MenuItemVertexPaintClick(Sender: TObject);
    procedure MenuItemTakeRecorderClick(Sender: TObject);
    procedure MenuItemInterchangeClick(Sender: TObject);
    procedure MenuItemLightmassBakerClick(Sender: TObject);
    procedure MenuItemRemoteControlClick(Sender: TObject);
    procedure MenuItemDockableWorkspaceClick(Sender: TObject);
    procedure MenuItemSubEditorViewportClick(Sender: TObject);
    procedure MenuItemGltfSkinBindingClick(Sender: TObject);
    procedure MenuItemX3DMeshBufferBindingClick(Sender: TObject);
    procedure MenuItemGlslEffectCodegenClick(Sender: TObject);
    procedure MenuItemPieLiveGraphDebuggerClick(Sender: TObject);
    procedure MenuItemGpuInstancedBatchesClick(Sender: TObject);
    procedure MenuItemGpuNiagaraRendererClick(Sender: TObject);
    procedure MenuItemAssetReferenceViewerClick(Sender: TObject);
    procedure MenuItemRhiComputeBridgeClick(Sender: TObject);
    procedure MenuItemMovieRenderQueueClick(Sender: TObject);
    procedure MenuItemVirtualShadowMapsClick(Sender: TObject);
    procedure MenuItemPcgBiomeCoreClick(Sender: TObject);
    procedure MenuItemChaosVisualDebuggerClick(Sender: TObject);
    procedure MenuItemMetaHumanRigLogicClick(Sender: TObject);
    procedure MenuItemModularControlRigClick(Sender: TObject);
    procedure MenuItemGameplayCameraSystemClick(Sender: TObject);
    procedure MenuItemZenDdcIoStoreClick(Sender: TObject);
    procedure MenuItemPixelStreaming2Click(Sender: TObject);
    procedure MenuItemFunctionalTestFrontendClick(Sender: TObject);
    procedure MenuItemDataflowFractureClick(Sender: TObject);
    procedure MenuItemChaosClothPanelClick(Sender: TObject);
    procedure MenuItemNaniteTessellationClick(Sender: TObject);
    procedure MenuItemHeterogeneousVolumesClick(Sender: TObject);
    procedure MenuItemSkeletalDeformerMlClick(Sender: TObject);
    procedure MenuItemNDisplayIcvfxClick(Sender: TObject);
    procedure MenuItemDmxLightingConsoleClick(Sender: TObject);
    procedure MenuItemZoneGraphSmartObjectsClick(Sender: TObject);
    procedure MenuItemWorldPartition2dGridClick(Sender: TObject);
    procedure MenuItemUnrealHordeUbaClick(Sender: TObject);
    procedure MenuItemUsdStageLayerClick(Sender: TObject);
    procedure MenuItemComposurePlateClick(Sender: TObject);
    procedure MenuItemMotionDesignClonerClick(Sender: TObject);
    procedure MenuItemChaosModularVehicleClick(Sender: TObject);
    procedure MenuItemWaterBuoyancyPontoonsClick(Sender: TObject);
    procedure MenuItemNiagaraFluidsGrid3dClick(Sender: TObject);
    procedure MenuItemMassAvoidanceLodClick(Sender: TObject);
    procedure MenuItemMotionWarpingWindowsClick(Sender: TObject);
    procedure MenuItemWidgetReflectorSlateClick(Sender: TObject);
    procedure MenuItemZenCookOnTheFlyClick(Sender: TObject);
    procedure MenuItemPathTracerReferenceClick(Sender: TObject);
    procedure MenuItemLandscapeGrassWpoClick(Sender: TObject);
    procedure MenuItemRbfPoseDriverClick(Sender: TObject);
    procedure MenuItemAudioInsightsModulationClick(Sender: TObject);
    procedure MenuItemNavMeshInvokerPoolClick(Sender: TObject);
    procedure MenuItemDataValidationGateClick(Sender: TObject);
    procedure MenuItemPcgSubdivisionGrammarClick(Sender: TObject);
    procedure MenuItemSequencerTimeWarpLayersClick(Sender: TObject);
    procedure MenuItemLumenCardAtlasClick(Sender: TObject);
    procedure MenuItemMemoryInsightsLlmClick(Sender: TObject);
    procedure MenuItemSvtVirtualTexturePoolClick(Sender: TObject);
    procedure MenuItemChaosCachePlayerClick(Sender: TObject);
    procedure MenuItemNaniteSkeletalSkinningClick(Sender: TObject);
    procedure MenuItemPsoPrecacheBundlingClick(Sender: TObject);
    procedure MenuItemInstancedStructBagClick(Sender: TObject);
    procedure MenuItemModelingCageBakerClick(Sender: TObject);
    procedure MenuItemAnimNextScheduleClick(Sender: TObject);
    procedure MenuItemColorCorrectRegionsClick(Sender: TObject);
    procedure MenuItemElectraImgMediaExrClick(Sender: TObject);
    procedure MenuItemAssetAuditPakchunkClick(Sender: TObject);
    procedure MenuItemDaySequenceVaultClick(Sender: TObject);
    procedure MenuItemMetaHumanAnimatorSolveClick(Sender: TObject);
    procedure MenuItemTextureGraphBakerClick(Sender: TObject);
    procedure MenuItemRewindDebuggerTraceClick(Sender: TObject);
    procedure MenuItemSwitchboardConcertClick(Sender: TObject);
    procedure MenuItemNetworkInsightsPushModelClick(Sender: TObject);
    procedure MenuItemPixelInspectorRdgClick(Sender: TObject);
    procedure MenuItemPcgGpuComputeHlslClick(Sender: TObject);
    procedure MenuItemMaterialAnalyzerVgprClick(Sender: TObject);
    procedure MenuItemProjectLauncherDlcClick(Sender: TObject);
    procedure MenuItemAnimationWarpingClick(Sender: TObject);
    procedure MenuItemSkeletalMergeAnimSharingClick(Sender: TObject);
    procedure MenuItemSubstrateGlintLutClick(Sender: TObject);
    procedure MenuItemSparseVolumeTexVdbClick(Sender: TObject);
    procedure MenuItemChaosFleshMusclesClick(Sender: TObject);
    procedure MenuItemAudioMotorSimRpmClick(Sender: TObject);
    procedure MenuItemChaosNetworkedPhysicsClick(Sender: TObject);
    procedure MenuItemCameraLensFileFizClick(Sender: TObject);
    procedure MenuItemRigVmBytecodeOptClick(Sender: TObject);
    procedure MenuItemCsvProfilerPerfReportClick(Sender: TObject);
    procedure MenuItemTemporalSuperResClick(Sender: TObject);
    procedure MenuItemFastGeoStreamingClick(Sender: TObject);
    procedure MenuItemLumenHwrtHitLightingClick(Sender: TObject);
    procedure MenuItemGasPredictionKeyClick(Sender: TObject);
    procedure MenuItemControlRigPhysicsClick(Sender: TObject);
    procedure MenuItemCommonLoadingScreenClick(Sender: TObject);
    procedure MenuItemMassReplicationBubbleClick(Sender: TObject);
    procedure MenuItemDynamicMeshBvhSculptClick(Sender: TObject);
    procedure MenuItemChaosVehicleAeroThermClick(Sender: TObject);
    procedure MenuItemAutomationDriverSlateClick(Sender: TObject);
    procedure MenuItemMovieRenderGraphClick(Sender: TObject);
    procedure MenuItemLiveLinkHubRouterClick(Sender: TObject);
    procedure MenuItemCharacterTrajectoryPredClick(Sender: TObject);
    procedure MenuItemMetaSoundBuilderGraphClick(Sender: TObject);
    procedure MenuItemLandscapePatchStackClick(Sender: TObject);
    procedure MenuItemNiagaraVectorVmSimdClick(Sender: TObject);
    procedure MenuItemEnhancedInputComboAuditClick(Sender: TObject);
    procedure MenuItemSlatePostBufferBlurClick(Sender: TObject);
    procedure MenuItemTaskGraphSchedulerProfClick(Sender: TObject);
    procedure MenuItemIoStoreOnDemandHttpClick(Sender: TObject);
    procedure EditFileFilterChange(Sender: TObject);
    procedure BtnAssetFilterClick(Sender: TObject);
    procedure BtnFilesViewStyleClick(Sender: TObject);
    procedure CreateComponentsPaletteTab;
    procedure RefreshComponentsPalette;
    procedure EditComponentPaletteFilterChange(Sender: TObject);
    procedure BtnComponentCategoryClick(Sender: TObject);
    procedure ListViewComponentsDblClick(Sender: TObject);
    procedure MenuItemVerboseBuildToolClick(Sender: TObject);
    procedure MenuItemOutputWordWrapClick(Sender: TObject);
    procedure MenuItemProjectOptionsClick(Sender: TObject);
    procedure ShowProjectOptionsDialog;
    procedure OutputCountsChanged(Sender: TObject);
    procedure UpdateShellListMask;
    procedure BuildToolCall(const Commands: array of String;
      const RestartOnSuccess: Boolean = false);
    procedure BuildToolCallFinished(Sender: TObject);
    procedure ListOpenExistingViewRefresh;
    procedure MenuItemAddComponentClick(Sender: TObject);
    procedure MenuItemDesignNewCustomRootClick(Sender: TObject);
    procedure MenuItemPackageFormatChangeClick(Sender: TObject);
    { Open Pascal file in preferred code editor.
      Line = -1 means to not use any particular line.
      Column = -1 means to not use any particular column. }
    procedure OpenPascal(const FileName: String;
      Line: Integer = -1;
      Column: Integer = -1);
    procedure RefreshFiles(const RefreshNecessary: TRefreshFiles);
    procedure RefreshAllFiles(Sender: TObject);
    (*Runs custom code editor.
      Use this only when CodeEditor = ceCustom.
      CustomCodeEditorCommand is the command to use (like CodeEditorCommand
      or CodeEditorCommandProject).
      PascalFileName will be used as ${PAS} macro value.
      Line and Column, if not -1, will be passed as ${LINE} ${COLUMN macros. *)
    procedure RunCustomCodeEditor(const CustomCodeEditorCommand: String;
      const PascalFileName: String;
      const Line: Integer = -1;
      const Column: Integer = -1);
    procedure IsRunningChanged;
    procedure FreeProcess;
    procedure RunningToggle(Sender: TObject);
    function IsRunning: Boolean;
    procedure ShellListViewDoubleClick(Sender: TObject);
    procedure ShellListViewSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure ShowNewUnitForm(const AUnitType: TNewUnitType;
      const UnitOutputDirFromFileBrowser: Boolean);
    function ShowStatistics: Boolean;
    procedure UpdateFormCaption(Sender: TObject);
    { Propose saving the hierarchy.
      Returns should we continue (user did not cancel). }
    function ProposeSaveDesign: Boolean;
    { Propose saving the current design (if any) and then (unless user said "cancel")
      open the given design URL. }
    procedure ProposeOpenDesign(const DesignUrl: String);
    { Call always when Design<>nil value changed. }
    procedure DesignExistenceChanged;
    { Create Design, if nil. }
    procedure NeedsDesignFrame;
    { Separated procedure to not duplicate code in various ways to create new
      Design }
    procedure NewDesign(const ComponentClass: TComponentClass;
      const ComponentOnCreate: TNotifyEvent);
    { Separated procedure to not duplicate code in various ways to open Design
      (files view, menu) }
    procedure OpenDesign(const DesignUrl: String);
    procedure WarningNotification(const Category, Message: string);
    { Clears all warnings and hides warnings tab }
    procedure ClearAllWarnings;
    { Update ViewFileFrame existence and visibility to show currently
      selected item in ShellListView1. }
    procedure ViewFileFrameUpdate;
    procedure LoadDockLayout;
    procedure SaveDockLayout;
    procedure MenuItemPlatformChangeClick(Sender: TObject);
    procedure RestartEditor(Sender: TObject);
    procedure CurrentViewportChanged(Sender: TObject);
    { Question about saving during physics simulation. }
    function SaveDuringPhysicsSimulation: Boolean;
    function IsCreatingNewDesignAvailable: Boolean;
    procedure DesignObserverFreeNotification(const Sender: TFreeNotificationObserver);
    { Based on project (in ProjectPath), update MenuItemDefaultPlatform.Caption. }
    procedure UpdateMenuItemDefaultPlatform;
    procedure ShellListExcludedCountChanged(Sender: TObject);
  public
    { Open a project, given an absolute path to CastleEngineManifest.xml }
    procedure OpenProject(const ManifestUrl: String);

    { Can we right now add imported thing from this URL? }
    function CanAddImported(const AddUrl: String): Boolean;

    { Import URL (to instantiate it in design) now. }
    procedure AddImported(const AddUrl: String);

    { MCP host integration helpers used by TEditorMcpBridge. }
    function McpGetDesignFrame: TDesignFrame;
    function McpGetOutputList: TOutputList;
    function McpSaveCurrentDesign(out ErrorReason: String): Boolean;
    function McpRunBuildCommand(const CommandName: String;
      out StatusMessage: String): Boolean;
  end;

var
  ProjectForm: TProjectForm;

implementation

{$R *.lfm}

uses TypInfo, LCLType, RegExpr, StrUtils, LCLVersion,
  CastleXmlUtils, CastleLCLUtils, CastleOpenDocument, CastleUriUtils,
  CastleFilesUtils, CastleUtils, CastleVectors, CastleColors, CastleConfig,
  CastleScene, CastleViewport, CastleCameras,
  CastleTransform, CastleControls, CastleDownload, CastleApplicationProperties,
  CastleLog, CastleComponentSerialize, CastleSceneCore, CastleStringUtils,
  CastleFonts, X3DLoad, CastleFileFilters, CastleImages, CastleSoundEngine,
  CastleLclEditHack, CastleRenderOptions, CastleTimeUtils,
  CastleInternalFileMonitor, CastleInternalProjectLocalSettings,
  CastleInternalArchitectures, CastleInternalProcess,
  FormAbout, FormChooseProject, FormPreferences, FormSpriteSheetEditor,
  FormSystemInformation, FormRestartCustomEditor, FormImportSketchfab, FormAssetGraph,
  ToolCompilerInfo, ToolCommonUtils, ToolProcess, ToolFpcVersion, ToolProcessRun,
  ToolAssetReferenceViewer;

{$ifdef LCLGTK2}
  { TODO:
    LCL on GTK2 has random crashes at TProjectForm freeing
    (from Application.ReleaseComponents).
    The current workaround is rather brutal but effective,
    we let old TProjectForm instances leak (but we free Design with
    really heavy resources),
    and we close with Halt. }
  {$define CASTLE_CLOSE_HACK}
{$endif}

procedure TProjectForm.MenuItemQuitClick(Sender: TObject);
begin
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to close editor.');
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    {$ifdef CASTLE_CLOSE_HACK}
    Halt;
    {$else}
    Application.Terminate;
    {$endif}
  end;
end;

procedure TProjectForm.MenuItemReferenceClick(Sender: TObject);
begin
  OpenUrl(ApiReferenceUrl + 'index.html');
end;

procedure TProjectForm.MenuItemModeReleaseClick(Sender: TObject);
begin
  BuildMode := bmRelease;
  MenuItemModeRelease.Checked := true;
end;

procedure TProjectForm.MenuItemReferenceOfCurrentClick(Sender: TObject);
var
  Url: String;
begin
  Url := ApiReferenceUrl + 'index.html';
  if Design <> nil then
    Design.CurrentComponentApiUrl(Url);
  OpenUrl(Url);
end;

procedure TProjectForm.MenuItemRefreshDirClick(Sender: TObject);
begin
  RefreshFiles(rfEverythingInCurrentDir);
end;

procedure TProjectForm.MenuItemRestartRebuildEditorClick(Sender: TObject);
begin
  BuildToolCall(['editor-rebuild-if-needed'], true);
end;

procedure TProjectForm.MenuItemSaveAsDesignClick(Sender: TObject);
begin
  if not SaveDuringPhysicsSimulation then
    Exit;

  Assert(Design <> nil); // menu item is disabled otherwise
  PrepareSaveDesignDialog(SaveDesignDialog, Design.DesignRoot);
  SaveDesignDialog.Url := Design.DesignUrl;
  if SaveDesignDialog.Execute then
  begin
    Design.SaveDesign(SaveDesignDialog.Url);
    UserConfig.SetValue('ProjectForm_LastDesignUrl', Design.DesignUrl);
    UserConfig.Save;

    // make sure to show new file in "Files" in editor
    RefreshFiles(rfFilesInCurrentDir);
  end;

  { On GTK, this happens when we open a dialog box, like open/save.
    It's important to stop treating keys/mouse as pressed then.

    Testcase:
    - Make new design,
    - add 3D viewport,
    - press right mouse button and S (to move back),
    - press Ctrl (invokes Save dialog),
    - release all keys, press "Cancel",
    -> without this line, TCastleControl would think "S" key is still down.

    Note:
    - TCastleControl.DoExit is not called in this case.
    - Form OnDeactive is also not called (matches docs on
      https://wiki.lazarus.freepascal.org/Event_order#Form.OnDeactivate ).
    - ApplicationProperties1Deactivate is not effective workaround for this
      (workarounds "open" but not "save" testcase for some reason,
      maybe because of "S" and Ctrl+S interaction).
  }
  Design.ReleaseAllKeysAndMouse;
end;

procedure TProjectForm.MenuItemSaveDesignClick(Sender: TObject);
begin
  if not SaveDuringPhysicsSimulation then
    Exit;

  Assert(Design <> nil); // menu item is disabled otherwise

  if Design.DesignUrl = '' then
    MenuItemSaveAsDesignClick(Sender)
  else
  begin
    Design.SaveDesign(Design.DesignUrl);

    // make sure to show new file in "Files" in editor
    RefreshFiles(rfFilesInCurrentDir);
  end;
end;

procedure TProjectForm.MenuItemShellTreeOpenDirClick(Sender: TObject);
var
  Dir: String;
begin
  if ShellTreeView1.Selected <> nil then
  begin
    Dir := ShellTreeView1.GetPathFromNode(ShellTreeView1.Selected);
    OpenDocument(Dir);
  end;
end;

procedure TProjectForm.MenuItemSupportClick(Sender: TObject);
begin
  OpenUrl('https://patreon.com/castleengine/');
end;

procedure TProjectForm.MenuItemCgeWwwClick(Sender: TObject);
begin
  OpenUrl('https://castle-engine.io/');
end;

procedure TProjectForm.MenuItemAboutClick(Sender: TObject);
begin
  AboutForm.ShowModal;
end;

procedure TProjectForm.MenuItemAutoGenerateTexturesClick(Sender: TObject);
begin
  BuildToolCall(['auto-generate-textures']);
end;

procedure TProjectForm.MenuItemStopProcessClick(Sender: TObject);
begin
  if RunningProcess = nil then
    raise EInternalError.Create('No process is running now');

  OutputList.AddSeparator;
  OutputList.AddLine('Stopping the process.', okInfo);
  RunningProcess.TerminateChildrenHarder;
  FreeProcess;
end;

procedure TProjectForm.FormCloseQuery(Sender: TObject; var CanClose: boolean);

  function HandleNonModalAssociatedForm(Form: TForm): Boolean;
  begin
    Result := true;
    if (Form <> nil) and Form.Visible then
    begin
      if not Form.CloseQuery then
      begin
        CanClose := false;
        Exit(false);
      end;
    end;
  end;

begin
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to turn off the editor.');
    CanClose := false;
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    { Close associated windows if visible }
    if not HandleNonModalAssociatedForm(SpriteSheetEditorForm) then
    begin
      CanClose := false;
      Exit;
    end;
    if not HandleNonModalAssociatedForm(ImportSketchfabForm) then
    begin
      CanClose := false;
      Exit;
    end;

    Application.Terminate;
  end else
    CanClose := false;
end;

procedure TProjectForm.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  SaveDockLayout;
  {$ifdef CASTLE_CLOSE_HACK}
  // TODO: Hack to avoid LCL crashes. Memory will leak
  // (trying to manually free ProjectForm from ChooseProjectForm would also crash).
  CloseAction := caHide;
  {$endif}
end;

procedure TProjectForm.ActionNewSpriteSheetExecute(Sender: TObject);
begin
  if SpriteSheetEditorForm = nil then
    SpriteSheetEditorForm := TSpriteSheetEditorForm.Create(Application);

  SpriteSheetEditorForm.Show;
  SpriteSheetEditorForm.NewSpriteSheet;
end;

procedure TProjectForm.ActionOutputCleanExecute(Sender: TObject);
begin
  if OutputList <> nil then
    OutputList.Clear
  else
    ListOutput.Clear;
end;

procedure TProjectForm.ActionSystemInformationExecute(Sender: TObject);
begin
  if SystemInformationForm = nil then
    SystemInformationForm := TSystemInformationForm.Create(Application);
  SystemInformationForm.Show;
end;

procedure TProjectForm.ActionNavigationToggle2DExecute(Sender: TObject);
begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
  begin
    { This comparison also determines what happens if current navigation
      is neither 2D, nor Fly.
      In this case we want to switch to 2D, because all other navigations
      are more 3D. }
    if Design.CurrentViewport.InternalDesignNavigationType = dn2D then
    begin
      Design.CurrentViewport.InternalDesignNavigationType := dnFly;
      ActionNavigationFly.Checked := true;
    end else
    begin
      Design.CurrentViewport.InternalDesignNavigationType := dn2D;
      ActionNavigation2D.Checked := true;
    end;
  end;
end;

procedure TProjectForm.ActionNavigationFlyExecute(Sender: TObject);
begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
  begin
    Design.CurrentViewport.InternalDesignNavigationType := dnFly;
    ActionNavigationFly.Checked := true;
  end;
end;

procedure TProjectForm.ActionNavigation2DExecute(Sender: TObject);
begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
  begin
    Design.CurrentViewport.InternalDesignNavigationType := dn2D;
    ActionNavigation2D.Checked := true;
  end;
end;

procedure TProjectForm.ActionNavigationExamineExecute(Sender: TObject);
begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
  begin
    Design.CurrentViewport.InternalDesignNavigationType := dnExamine;
    ActionNavigationExamine.Checked := true;
  end;
end;

procedure TProjectForm.ActionViewportToggleProjectionExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportToggleProjection;
end;

procedure TProjectForm.ActionViewportAlignViewToCameraExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportAlignViewToCamera;
end;

procedure TProjectForm.ActionViewportGridAxisUpdate(Sender: TObject);
begin
  ActionViewportGridAxis.Checked :=
    (Design <> nil) and
    (Design.CurrentViewport <> nil) and
    Design.CurrentViewport.InternalGridAxis;
  ActionViewportUpdate(Sender);
end;

procedure TProjectForm.ActionViewportRenderNextExecute(Sender: TObject);
begin
  if (InternalForceWireframe = weNormal) and (not InternalForceUnlit) then
  begin
    InternalForceUnlit := true;
    InternalForceWireframe := weNormal;
    if Design <> nil then
      Design.UpdateViewModeButtonCaption;
  end else
  if (InternalForceWireframe = weNormal) and InternalForceUnlit then
    ActionViewportRenderWireframeOnlyExecute(nil)
  else
  if InternalForceWireframe = weWireframeOnly then
    ActionViewportRenderSolidWireframeExecute(nil)
  else
    ActionViewportRenderNormalExecute(nil);
end;

procedure TProjectForm.ActionViewportRenderNormalExecute(Sender: TObject);
begin
  InternalForceUnlit := false;
  InternalForceWireframe := weNormal;
  ActionViewportRenderNormal.Checked := true;
  if Design <> nil then
    Design.UpdateViewModeButtonCaption;
end;

procedure TProjectForm.ActionViewportRenderSolidWireframeExecute(Sender: TObject);
begin
  InternalForceUnlit := false;
  InternalForceWireframe := weSolidWireframe;
  ActionViewportRenderSolidWireframe.Checked := true;
  if Design <> nil then
    Design.UpdateViewModeButtonCaption;
end;

procedure TProjectForm.ActionViewportRenderWireframeOnlyExecute(Sender: TObject);
begin
  InternalForceUnlit := false;
  InternalForceWireframe := weWireframeOnly;
  ActionViewportRenderWireframeOnly.Checked := true;
  if Design <> nil then
    Design.UpdateViewModeButtonCaption;
end;

procedure TProjectForm.ActionViewportAlignCameraToViewExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportAlignCameraToView;
end;

procedure TProjectForm.ActionComponentCutExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.CutComponent;
end;

procedure TProjectForm.ActionViewportGridAxisExecute(Sender: TObject);
begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
    Design.CurrentViewport.InternalGridAxis := not Design.CurrentViewport.InternalGridAxis;
end;

procedure TProjectForm.ActionPhysicsShowAllJointsToolsExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ShowAllJointsTools;
end;

procedure TProjectForm.ActionImportSketchfabExecute(Sender: TObject);
begin
  if ImportSketchfabForm = nil then
    ImportSketchfabForm := TImportSketchfabForm.Create(Application);

  ImportSketchfabForm.ProjectPath := ProjectPath;
  ImportSketchfabForm.OnRefreshFiles := @RefreshAllFiles;
  ImportSketchfabForm.OnCanAddImported := @CanAddImported;
  ImportSketchfabForm.OnAddImported := @AddImported;
  ImportSketchfabForm.Show;
end;

procedure TProjectForm.ActionMaximizePreviewExecute(Sender: TObject);
begin
  ActionMaximizePreview.Checked := not ActionMaximizePreview.Checked;
  if Design <> nil then
    Design.MaximizePreview := ActionMaximizePreview.Checked;
  SetEnabledVisible(PageControlBottom, not ActionMaximizePreview.Checked);
end;

procedure TProjectForm.ActionFindNextExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.FindNext;
end;

procedure TProjectForm.ActionCopyUrlExecute(Sender: TObject);
var
  SelectedFileName, Url: String;
begin
  if ShellListView1.Selected <> nil then
  begin
    SelectedFileName := ShellListView1.GetPathFromItem(ShellListView1.Selected);
    Url := FilenameToUriSafe(SelectedFileName);
    Url := MaybeUseDataProtocol(Url);
    Clipboard.AsText := Url;
  end;
end;

procedure TProjectForm.ActionComponentDuplicateLinkedExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.DuplicateLinkedComponent;
end;

procedure TProjectForm.ActionExportToModelExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ExportToModel;
end;

procedure TProjectForm.ActionFindToggleExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.FindToggle;
  ActionFindToggle.Checked := Design.IsFindActive;
end;

procedure TProjectForm.ActionPhysicsHideAllJointsToolsExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.HideAllJointsTools;
end;

procedure TProjectForm.ActionFocusDesignExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.FocusDesign;
end;

procedure TProjectForm.ActionModeInteractExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moInteract);
end;

procedure TProjectForm.ActionModeRotateExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moRotate);
end;

procedure TProjectForm.ActionModeScaleExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moScale);
end;

procedure TProjectForm.ActionModeUniversalExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moUniversal);
end;

procedure TProjectForm.ActionModeSelectExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moSelect);
end;

procedure TProjectForm.ActionModeTranslateExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ChangeMode(moTranslate);
end;

procedure TProjectForm.ActionPlayStopExecute(Sender: TObject);
begin
  RunningToggle(Sender);
end;

procedure TProjectForm.ActionPlayStopUpdate(Sender: TObject);
var
  NowIsRunning: Boolean;
begin
  NowIsRunning := IsRunning;
  if NowIsRunning then
    ActionPlayStop.ImageIndex := TImageIndex(iiStop)
  else
    ActionPlayStop.ImageIndex := TImageIndex(iiPlay);
  ActionPlayStop.Checked := NowIsRunning;

  BitBtnPlayStop.ImageIndex := ActionPlayStop.ImageIndex;
  if NowIsRunning then
  begin
    BitBtnPlayStop.Caption := 'Stop';
    BitBtnPlayStop.Hint := 'Break Compilation or Run (Ctrl + F2)';
  end else
  begin
    BitBtnPlayStop.Caption := 'Compile and Run';
    BitBtnPlayStop.Hint := 'Compile and Run (F9)';
  end;
  //BitBtnPlayStop.Checked := NowIsRunning;
end;

procedure TProjectForm.ActionDevicesExecute(Sender: TObject);
begin
  BuildToolCall(['devices']);
end;

procedure TProjectForm.ActionRunParameterCapabilitiesDefaultExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionRunParameterCapabilitiesForceFixedFunctionExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionRunParameterCapabilitiesForceModernExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionRunParameterDefaultWindowOrFullscreenExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionRunParameterDisableFpsLimitExecute(Sender: TObject);
begin
  (Sender as TAction).Checked := not (Sender as TAction).Checked;
end;

procedure TProjectForm.ActionRunParameterDisableSoundExecute(Sender: TObject);
begin
  (Sender as TAction).Checked := not (Sender as TAction).Checked;
end;

procedure TProjectForm.ActionRunParameterPretendTouchDeviceExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := not (Sender as TAction).Checked;
end;

procedure TProjectForm.ActionRunParameterRequestFullScreenExecute(
  Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionRunParameterRequestWindowExecute(Sender: TObject);
begin
  (Sender as TAction).Checked := true; // GroupIndex will make others unselected
end;

procedure TProjectForm.ActionSavePlatformAsDefaultExecute(Sender: TObject);
var
  LocalProjectSettingsOwner: TComponent;
  LocalProjectSettings: TCastleProjectLocalSettings;
  P: TPlatformInfo;
begin
  P := PlatformsInfo[CurrentPlatformInfo];

  if P.UseDefault then
    raise EInternalError.Create('Cannot save "Default" as the new platform, it would make no sense (would be confusing if saving default changes what the default implies)');

  LocalProjectSettingsOwner := TComponent.Create(nil);
  try
    LocalProjectSettings := ProjectGetLocalSettings(ProjectPath, true, LocalProjectSettingsOwner);

    if MenuItemSameAsEditorPlatform.Checked then
    begin
      { "Same As Editor" platform.
        Note that we detect this using MenuItemSameAsEditorPlatform,
        not rule like

          (P.Target = targetCustom) and
          (P.OS = DefaultOS) and
          (P.CPU = DefaultCPU)

        because the rule above would prevent from setting current platform
        explicitly (like "Linux / x86_64") as the default. }

      LocalProjectSettings.UsePlatformDefaults := false;
    end else
    begin
      { Other explicit platform }
      LocalProjectSettings.UsePlatformDefaults := true;
      LocalProjectSettings.DefaultTarget := P.Target;
      LocalProjectSettings.DefaultOS := P.OS;
      LocalProjectSettings.DefaultCPU := P.CPU;
    end;

    ProjectSetLocalSettings(ProjectPath, LocalProjectSettings);
  finally FreeAndNil(LocalProjectSettingsOwner) end;

  UpdateMenuItemDefaultPlatform;
end;

procedure TProjectForm.ActionSavePlatformAsDefaultUpdate(Sender: TObject);
begin
  ActionSavePlatformAsDefault.Enabled :=
    (PlatformsInfo <> nil) and // this can be called before FormCreate
    Between(CurrentPlatformInfo, 0, PlatformsInfo.Count - 1) and
    (not PlatformsInfo[CurrentPlatformInfo].UseDefault);
end;

procedure TProjectForm.ActionShowCollidersExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.ShowColliders := not Design.ShowColliders;
  ActionShowColliders.Checked := Design.ShowColliders;
end;

procedure TProjectForm.ActionSimulationPauseUnpauseExecute(Sender: TObject);
begin
  Assert(Design <> nil);
  Design.SimulationPauseUnpause;
end;

procedure TProjectForm.ActionSimulationPauseUnpauseUpdate(Sender: TObject);
begin
  ActionSimulationPauseUnpause.Enabled := (Design <> nil) and
    (CastleApplicationMode in [appSimulation, appSimulationPaused]);
  ActionSimulationPauseUnpause.Checked := (Design <> nil) and
    (CastleApplicationMode = appSimulationPaused);
end;

procedure TProjectForm.ActionSimulationPlayStopExecute(Sender: TObject);
begin
  Assert(Design <> nil);
  Design.SimulationPlayStop;
end;

procedure TProjectForm.ActionSimulationPlayStopUpdate(Sender: TObject);
begin
  ActionSimulationPlayStop.Enabled := Design <> nil;
  ActionSimulationPlayStop.Checked := (Design <> nil) and
    (CastleApplicationMode in [appSimulation, appSimulationPaused]);
end;

procedure TProjectForm.ActionUnInstallExecute(Sender: TObject);
begin
  BuildToolCall(['uninstall']);
end;

procedure TProjectForm.ActionComponentSaveSelectedExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.SaveSelected;
end;

procedure TProjectForm.ApplicationProperties1Activate(Sender: TObject);
var
  NowTick: QWord;
begin
  { On Linux/GTK2, TApplicationProperties.OnActivate is not always fired when
    switching back to the editor with Alt+Tab, so we also wire TForm.OnActivate
    on TProjectForm and dockable forms to this handler and debounce duplicate
    notifications within 250 ms. }
  NowTick := GetTickCount64;
  if (FLastActivateRefreshTick <> 0) and (NowTick - FLastActivateRefreshTick < 250) then
    Exit;
  FLastActivateRefreshTick := NowTick;

  { Refresh contents of selected dir, and tree of subdirectories,
    in case user created some files/directories in other applications. }
  RefreshFiles(rfEverything);
  FileMonitor.CheckChanges;
end;

procedure TProjectForm.ApplicationProperties1Deactivate(Sender: TObject);
begin
  { On GTK, this happens when we open a dialog box, like open/save.
    It's important to stop treating keys/mouse as pressed then.

    Testcase:
    - Make new design,
    - add 3D viewport,
    - press right mouse button and W (to move forward),
    - release mouse,
    - press Ctrl+O (invokes Open dialog),
    - release all keys, press "Cancel",
    -> without this line, TCastleControl would think "W" key is still down.

    Note: TCastleControl.DoExit is not called in this case.
    Form OnDeactive is also not called (matches docs on
    https://wiki.lazarus.freepascal.org/Event_order#Form.OnDeactivate ).
  }

  if Design <> nil then
    Design.ReleaseAllKeysAndMouse;
end;

procedure TProjectForm.ActionOpenProjectCodeExecute(Sender: TObject);

  procedure AutoGenerateProgramIfMissing(const TargetFile: String);
  var
    BuildToolExe: String;
  begin
    if (TargetFile <> '') and (not RegularFileExists(TargetFile)) then
    begin
      BuildToolExe := FindExeCastleTool('castle-engine');
      if BuildToolExe <> '' then
      begin
        try
          ExecuteCommandSimple(ProjectPath, BuildToolExe, ['generate-program']);
          RefreshFiles(rfFilesInCurrentDir);
        except
          on E: Exception do
            WritelnWarning('Failed to auto-generate program files before opening IDE: ' + E.Message);
        end;
      end;
    end;
  end;

var
  Exe, DelphiExe: String;
  IgnoredFoundDelphiVersion: TDelphiVersion;
  Ce: TCodeEditor;
begin
  if CodeEditor = ceAutodetect then
    Ce := AutodetectCodeEditor
  else
    Ce := CodeEditor;

  case Ce of
    ceCustom:
      begin
        if CodeEditorCommandProject <> '' then
          RunCustomCodeEditor(CodeEditorCommandProject, '')
        else
        if ProjectStandaloneSource <> '' then
          RunCustomCodeEditor(CodeEditorCommand, ProjectStandaloneSource)
        else
          { We should not really pass directory name
            as PascalFileName to RunCustomCodeEditor,
            but in this case we kind of have no choice: we want to run custom editor
            with something. }
          RunCustomCodeEditor(CodeEditorCommand, ProjectPath);
      end;
    ceLazarus:
      begin
        Exe := FindExeLazarusIDE;

        { Open through LPI to change the project. Auto-generate if LPI/LPR is missing. }
        if ProjectLazarus <> '' then
        begin
          AutoGenerateProgramIfMissing(ProjectLazarus);
          ExecuteCommandNoWait(CreateTemporaryDir, Exe, [ProjectLazarus]);
        end else
          ErrorBox('Lazarus project not defined (neither "standalone_source" nor "lazarus_project" were specified in CastleEngineManifest.xml).' + NL +
            NL +
            'Create Lazarus project (e.g. by "castle-engine generate-program") and update CastleEngineManifest.xml.');
      end;
    ceDelphi:
      begin
        FindDelphiPath(true, DelphiExe, IgnoredFoundDelphiVersion);

        { Open through DPROJ, this seems to be the only thing that works reliably. }
        if ProjectDelphi = '' then
        begin
          ErrorBox('Delphi project not defined (neither "standalone_source" nor "delphi_project" were specified in CastleEngineManifest.xml).' + NL +
            NL +
            'Create Delphi project (e.g. by "castle-engine generate-program") and update CastleEngineManifest.xml.');
          Exit;
        end;
        AutoGenerateProgramIfMissing(ProjectDelphi);
        if not RegularFileExists(ProjectDelphi) then
        begin
          ErrorBox(Format('Delphi project file does not exist: %s.' + NL +
            NL +
            'Create Delphi project (by "castle-engine generate-program" or using Delphi).', [
            ProjectDelphi
          ]));
          Exit;
        end;

        {$ifdef DELPHI_OPEN_SHELL}
        OpenDocument(ProjectDelphi); // hack to open Pascal names in existing Delphi window, using DDE
        {$else}
        ExecuteCommandNoWait(ProjectPath, DelphiExe, [
          ProjectDelphi
          //ProjectStandaloneSource
        ]);
        {$endif}
      end;
    ceVSCode:
      begin
        Exe := FindExeVSCode(true);
        ExecuteCommandNoWait(ProjectPath, Exe, [
          { --add would add project to workspace in current window.
            See OpenPascal for comments. }
          //'--add',

          { We pass relative filenames, not absolute, to avoid
            VS Code on Windows inability to deal with spaces in filenames.
            See OpenPascal for comments. }
          '.'
        ], [ecNoConsole]);
      end;
    else raise EInternalError.Create('CodeEditor?');
  end;
end;

procedure TProjectForm.ActionOutputCopyAllExecute(Sender: TObject);
begin
  Clipboard.AsText := ListOutput.Items.Text;
end;

procedure TProjectForm.ActionOutputCopySelectedExecute(Sender: TObject);
begin
  Clipboard.AsText := ListOutput.GetSelectedText;
end;

procedure TProjectForm.ActionOutputCopySelectedUpdate(Sender: TObject);
begin
  (Sender as TAction).Enabled := ListOutput.SelCount <> 0;
end;

procedure TProjectForm.ActionRegenerateProjectExecute(Sender: TObject);
begin
  BuildToolCall(['generate-program']);
end;

procedure TProjectForm.ActionViewportBackExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAxis(Vector3(0, 0, 1), Vector3(0, 1, 0));
end;

procedure TProjectForm.ActionViewportBottomExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAxis(Vector3(0, 1, 0), Vector3(0, 0, -1));
end;

procedure TProjectForm.ActionViewportFrontExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAxis(Vector3(0, 0, -1), Vector3(0, 1, 0));
end;

procedure TProjectForm.ActionViewportLeftExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAxis(Vector3(1, 0, 0), Vector3(0, 1, 0));
end;

procedure TProjectForm.ActionViewportRightExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAxis(Vector3(-1, 0, 0), Vector3(0, 1, 0));
end;

procedure TProjectForm.ActionViewportSetup2DExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportSetup2D;
end;

procedure TProjectForm.ActionViewportTopExecute(Sender: TObject);
begin
  if Design <> nil then
    { up -Z better than up +Z: makes more natural rotation when using 1/3/7 }
    Design.ViewportViewAxis(Vector3(0, -1, 0), Vector3(0, 0, -1));
end;

procedure TProjectForm.ActionViewportViewAllExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewAll;
end;

procedure TProjectForm.ActionViewportViewSelectedExecute(Sender: TObject);
begin
  if Design <> nil then
    Design.ViewportViewSelected;
end;

procedure TProjectForm.ActionViewportUpdate(Sender: TObject);
var
  ViewportActionsAllowed: Boolean;
begin
  ViewportActionsAllowed := (Design <> nil) and (Design.CurrentViewport <> nil);
  (Sender as TAction).Enabled := ViewportActionsAllowed;
  { Note: Do not disable MenuItemViewport here when CurrentViewport = nil,
    because on some LCL widgetsets disabling a parent top-level menu item stops
    OnUpdate from firing on its child actions. Top-level MenuItemViewport.Enabled
    is instead synchronized with Design <> nil in DesignExistenceChanged. }
end;

procedure TProjectForm.ActionWarningsCleanExecute(Sender: TObject);
begin
  ClearAllWarnings;
end;

procedure TProjectForm.ActionWarningsCopyAllExecute(Sender: TObject);
begin
  Clipboard.AsText := ListWarnings.Items.Text;
end;

procedure TProjectForm.ActionWarningsCopySelectedExecute(Sender: TObject);
//var
//  S: String;
begin
  Clipboard.AsText := ListWarnings.GetSelectedText;
  //S := '';
  //for I := 0 to ListWarnings.SelCount - 1 do
  //  S := SAppendPart(S, NL, ListWarnings.Selected[I]);
  //Clipboard.AsText := S;
end;

procedure TProjectForm.ActionEditUnitExecute(Sender: TObject);
begin
  if OpenPascalUnitDialog.Execute then
    OpenPascal(OpenPascalUnitDialog.FileName);
end;

procedure TProjectForm.ActionEditAssociatedUnitExecute(Sender: TObject);
var
  AUnitName, UnitFileNameAbsolute: String;
begin
  AUnitName := DeleteUriExt(ExtractUriName(Design.DesignUrl));
  UnitFileNameAbsolute := Manifest.SearchPascalUnit(AUnitName);
  if UnitFileNameAbsolute <> '' then
    OpenPascal(UnitFileNameAbsolute)
  else
    ErrorBox('Cannot find Pascal unit ' + AUnitName + ' (filename like "' + AUnitName + '.pas") among the search paths listed in CastleEngineManifest.xml');
end;

procedure TProjectForm.ActionNewUnitClassExecute(Sender: TObject);
begin
  ShowNewUnitForm(utClass, false);
end;

procedure TProjectForm.ActionNewUnitEmptyExecute(Sender: TObject);
begin
  ShowNewUnitForm(utEmpty, false);
end;

procedure TProjectForm.ActionNewUnitViewExecute(Sender: TObject);
begin
  ShowNewUnitForm(utView, false);
end;

procedure TProjectForm.ActionNewUnitBehaviorExecute(Sender: TObject);
begin
  ShowNewUnitForm(utBehavior, false);
end;

procedure TProjectForm.ActionNewUnitHereClassExecute(Sender: TObject);
begin
  ShowNewUnitForm(utClass, true);
end;

procedure TProjectForm.ActionNewUnitHereEmptyExecute(Sender: TObject);
begin
  ShowNewUnitForm(utEmpty, true);
end;

procedure TProjectForm.ActionNewUnitHereViewExecute(Sender: TObject);
begin
  ShowNewUnitForm(utView, true);
end;

procedure TProjectForm.ActionNewUnitHereBehaviorExecute(Sender: TObject);
begin
  ShowNewUnitForm(utBehavior, true);
end;

procedure TProjectForm.ShowNewUnitForm(const AUnitType: TNewUnitType;
  const UnitOutputDirFromFileBrowser: Boolean);

  { Check if unit is on search path, as we don't edit CastleEngineManifest.xml
    search paths automatically now. }
  procedure CheckNewUnitOnSearchPath;
  var
    UnitBaseName: String;
  begin
    if NewUnitForm.CreatedUnitRelative <> '' then
    begin
      UnitBaseName := DeleteFileExt(ExtractFileName(NewUnitForm.CreatedUnitRelative));
      if Manifest.SearchPascalUnit(UnitBaseName) = '' then
      begin
        WarningBox(Format('Created unit "%s" not found on the search path. Make sure that subdirectory "%s" is listed among search paths inside CastleEngineManifest.xml.', [
          NewUnitForm.CreatedUnitRelative,
          ExtractFilePath(NewUnitForm.CreatedUnitRelative)
        ]));
      end;
    end;
  end;

  { Propose to open design or unit code immediately. }
  procedure ProposeToOpenNewFile;
  begin
    if NewUnitForm.CreatedDesignRelative <> '' then
    begin
      Assert(NewUnitForm.CreatedUnitRelative <> '');
      if YesNoBox('Open design', Format(
        'Created unit: %s' + NL +
        NL +
        'Created user interface design: %s' + NL +
        NL +
        'Open the user interface design now?', [
        NewUnitForm.CreatedUnitRelative,
        NewUnitForm.CreatedDesignRelative
      ])) then
        OpenDesign(NewUnitForm.CreatedDesignAbsolute);
    end else
    if NewUnitForm.CreatedUnitRelative <> '' then
    begin
      if YesNoBox('Edit unit', Format(
        'Created unit: %s' + NL +
        NL +
        'Edit the unit code now?', [
        NewUnitForm.CreatedUnitRelative
      ])) then
        OpenPascal(NewUnitForm.CreatedUnitAbsolute);
    end;
  end;

var
  UnitOutputPath: String;
begin
  { calculate UnitOutputPath }
  if UnitOutputDirFromFileBrowser then
  begin
    UnitOutputPath := ShellListView1.Root;
  end else
  begin
    { place code in code/ subdirectory, if possible }
    UnitOutputPath := CombinePaths(Manifest.Path, 'code');
    if not DirectoryExists(UnitOutputPath) then
      UnitOutputPath := Manifest.Path;
  end;
  UnitOutputPath := InclPathDelim(UnitOutputPath);

  NewUnitForm.InitializeUi(AUnitType, UnitOutputPath, Manifest);

  if NewUnitForm.ShowModal = mrOK then
  begin
    ListOpenExistingViewRefresh;
    CheckNewUnitOnSearchPath;
    ProposeToOpenNewFile;
    RefreshFiles(rfEverything); // NewUnitForm maybe created dirs
  end;
end;

function TProjectForm.ShowStatistics: Boolean;
begin
  Result := ActionShowStatistics.Checked;
end;

procedure TProjectForm.ApplicationProperties1Exception(Sender: TObject;
  E: Exception);
begin
  { In case of CGE editor, exceptions are nothing alarming.

    We may raise exception during normal execution e.g.
    - when you try to do invalid file operation (creating dir with invalid name,
      deleting something to which you have no permission),
    - renaming component to invalid value,
    - in general doing anything that causes exception in FPC or CGE code.

    So display a normal dialog box about them, user-friendly
    (don't even show exception class for now),
    instead of the default LCL dialog that proposes to kill the application. }
  ErrorBox(E.Message);
end;

procedure TProjectForm.FormChangeBounds(Sender: TObject);
begin
  { Update inspector data for property editors needed by color pick to show in
    right position. }
  if Design <> nil then
    Design.UpdateEditorDataForPropertyEditors;
end;

procedure TProjectForm.LoadDockLayout;
var
  XMLConfig: TXMLConfigStorage;
  Site: TAnchorDockHostSite;
  URLFileName: String;
begin
  if not Docking then Exit;
  URLFileName := 'castle-config:/' + DockLayoutFileName;
  { Try to load default layout if user layout is not exist }
  if not UriFileExists(URLFileName) then
    URLFileName := InternalCastleDesignData + 'layouts/' + DockLayoutFileNameDefault;
  try
    XMLConfig := TXMLConfigStorage.Create(UriToFilenameSafe(URLFileName), True);
    try
      DockMaster.LoadLayoutFromConfig(XMLConfig, True);
    finally
      FreeAndNil(XMLConfig);
    end;
  except
    on E: Exception do
    begin
      { If no default layout setting is found, we manually dock design form to
        main form, and let other forms scatter around. }
      ErrorBox('Error while loading layout:' + NL + E.Message + NL + NL +
        'The editor will try to use default layout instead.');
      Site := DockMaster.GetAnchorSite(DesignForm);
      DockMaster.ManualDock(Site, Self, alClient);
    end;
  end;
end;

procedure TProjectForm.SaveDockLayout;
var
  XMLConfig: TXMLConfigStorage;
begin
  if not Docking then Exit;
  try
    XMLConfig := TXMLConfigStorage.Create(UriToFilenameSafe('castle-config:/' + DockLayoutFileName), false);
    try
      DockMaster.SaveLayoutToConfig(XMLConfig);
      XMLConfig.WriteToDisk;
    finally
      FreeAndNil(XMLConfig);
    end;
  except
    on E: Exception do
      ErrorBox('Error saving layout:' + NL + E.Message);
  end;
end;

procedure TProjectForm.UpdateMenuItemDefaultPlatform;
var
  Target: TTarget;
  OS: TOS;
  CPU: TCPU;
  MiCaption: String;
begin
  { Determine the Target / OS / CPU just like the build tool }
  Target := targetCustom;
  OS := DefaultOS;
  CPU := DefaultCPU;
  ProjectOverridePlatform(ProjectPath, Target, OS, CPU);

  MiCaption := 'Default';
  if Target = targetCustom then
    MiCaption += ' (' + OSToString(OS) + ' / ' + CPUToString(CPU) + ')'
  else
    MiCaption += ' (' + TargetToString(Target) + ')';
  MenuItemDefaultPlatform.Caption := MiCaption;
end;

procedure TProjectForm.FormCreate(Sender: TObject);

  { We create some components by code, this way we don't have to put
    in package TCastleShellTreeView and TCastleShellListView,
    making compiling CGE editor a bit easier. }
  procedure CreateShellViews;
  const
    { Similar to paths removed by build-tool "clean", or excluded by default by
      build-tool "package". This should be configurable some day. }
    ExcludeMask = 'castle-engine-output;*~;*.bak;*.exe;*.dll';

    function CreateFilterButton(const ACaption, AHint: String; const ATag: Integer): TSpeedButton;
    begin
      Result := TSpeedButton.Create(Self);
      Result.Caption := ACaption;
      Result.Hint := AHint;
      Result.ShowHint := true;
      Result.Tag := ATag;
      Result.GroupIndex := 701;
      Result.AllowAllUp := false;
      Result.AutoSize := true;
      Result.Constraints.MinHeight := 26;
      Result.Constraints.MinWidth := 42;
      Result.Align := alLeft;
      Result.BorderSpacing.Left := 2;
      Result.BorderSpacing.Top := 2;
      Result.BorderSpacing.Bottom := 2;
      Result.OnClick := @BtnAssetFilterClick;
      Result.Parent := PanelFilesTop;
    end;

  begin
    ShellTreeView1 := TCastleShellTreeView.Create(Self);
    ShellTreeView1.Parent := TabFiles;
    ShellTreeView1.Width := MulDiv(250, PixelsPerInch, 96);
    ShellTreeView1.Align := alLeft;
    ShellTreeView1.FileSortType := fstAlphabet;
    ShellTreeView1.HotTrack := True;
    ShellTreeView1.ReadOnly := True;
    ShellTreeView1.ShowRoot := False;
    ShellTreeView1.TabOrder := 0;
    ShellTreeView1.Options := [tvoAutoItemHeight, tvoHideSelection, tvoHotTrack, tvoKeepCollapsedNodes, tvoReadOnly, tvoShowButtons, tvoShowLines, tvoToolTips, tvoThemedDraw];
    ShellTreeView1.ObjectTypes := [otFolders];
    ShellTreeView1.ExcludeMask := ExcludeMask;
    ShellTreeView1.PopupMenu := ShellTreePopupMenu;

    PanelFilesContainer := TPanel.Create(Self);
    PanelFilesContainer.Parent := TabFiles;
    PanelFilesContainer.Align := alClient;
    PanelFilesContainer.BevelOuter := bvNone;

    PanelFilesTop := TPanel.Create(Self);
    PanelFilesTop.Parent := PanelFilesContainer;
    PanelFilesTop.Align := alTop;
    PanelFilesTop.AutoSize := true;
    PanelFilesTop.BevelOuter := bvNone;

    BtnFilterCode := CreateFilterButton('Code', 'Show Pascal source and shader files (*.pas, *.inc, *.glsl...)', 5);
    BtnFilterAudio := CreateFilterButton('Audio', 'Show audio files (*.wav, *.ogg)', 4);
    BtnFilterImages := CreateFilterButton('Images', 'Show texture and image files (*.png, *.jpg, *.dds, *.ktx...)', 3);
    BtnFilterDesigns := CreateFilterButton('Designs', 'Show CGE design files (*.castle-user-interface, *.castle-transform...)', 2);
    BtnFilter3D := CreateFilterButton('3D/Scenes', 'Show 3D/2D scene and sprite sheet files (*.gltf, *.glb, *.x3d, *.obj...)', 1);
    BtnFilterAll := CreateFilterButton('All', 'Show all files in folder', 0);
    BtnFilterAll.Down := true;

    BtnFilesViewStyle := TSpeedButton.Create(Self);
    BtnFilesViewStyle.Caption := 'View: Details';
    BtnFilesViewStyle.Hint := 'Cycle Files panel view style: Details (vsReport) -> List (vsList) -> Icons (vsIcon) -> Small Icons (vsSmallIcon)';
    BtnFilesViewStyle.ShowHint := true;
    BtnFilesViewStyle.AutoSize := true;
    BtnFilesViewStyle.Constraints.MinHeight := 26;
    BtnFilesViewStyle.Constraints.MinWidth := 74;
    BtnFilesViewStyle.Align := alRight;
    BtnFilesViewStyle.BorderSpacing.Right := 2;
    BtnFilesViewStyle.BorderSpacing.Top := 2;
    BtnFilesViewStyle.BorderSpacing.Bottom := 2;
    BtnFilesViewStyle.OnClick := @BtnFilesViewStyleClick;
    BtnFilesViewStyle.Parent := PanelFilesTop;

    EditFileFilter := TEdit.Create(Self);
    EditFileFilter.Parent := PanelFilesTop;
    EditFileFilter.Align := alClient;
    EditFileFilter.BorderSpacing.Around := 2;
    EditFileFilter.TextHint := 'Search files in folder (name or *.ext)...';
    EditFileFilter.Hint := 'Filter files displayed in the Content Browser by name substring or wildcard mask';
    EditFileFilter.ShowHint := true;
    EditFileFilter.OnChange := @EditFileFilterChange;

    ShellListView1 := TCastleShellListView.Create(Self);
    ShellListView1.Parent := PanelFilesContainer;
    ShellListView1.Align := alClient;
    ShellListView1.ReadOnly := True;
    ShellListView1.SortColumn := 0;
    ShellListView1.TabOrder := 1;
    ShellListView1.ObjectTypes := [otNonFolders, otFolders];
    { Without this, files are in undefined order
      (it seems SortColumn=0 above doesn't work). }
    ShellListView1.FileSortType := fstFoldersFirst;
    ShellListView1.ExcludeMask := ExcludeMask;
    ShellListView1.OnDblClick := @ShellListViewDoubleClick;
    ShellListView1.ShowHint := true;
    ShellListView1.RowSelect := true;
    ShellListView1.OnSelectItem := @ShellListViewSelectItem;
    ShellListView1.Hint := 'Double-click to open.' + NL +
      NL +
      '- Scenes and images open in engine viewers (castle-model-viewer, castle-image-viewer).' + NL +
      '- Designs open in this editor.' + NL +
      '- Pascal files open in the code editor.' + NL +
      '- Other files open in OS default applications.';
    ShellListView1.PopupMenu := ShellListPopupMenu;
    ShellListView1.SmallImages := ShellIcons;
    ShellListView1.LargeImages := ShellIcons;
    ShellListView1.DragMode := dmAutomatic;
    ShellListView1.OnExcludedCountChanged := @ShellListExcludedCountChanged;

    ShellTreeView1.ShellListView := ShellListView1;
    ShellListView1.ShellTreeView := ShellTreeView1;
  end;

  procedure BuildPlatformsMenu;

    function AddPlatform(const Name: String;
      const UseDefault: Boolean;
      const Target: TTarget; const OS: TOS; const CPU: TCPU): TMenuItem;
    var
      Mi: TMenuItem;
      MiCaption: String;
      P: TPlatformInfo;
    begin
      Mi := TMenuItem.Create(MenuItemPlatform);
      MiCaption := Name;
      if (not UseDefault) and (Target = targetCustom) then
        MiCaption += ' (' + OSToString(OS) + ' / ' + CPUToString(CPU) + ')';
      Mi.Caption := MiCaption;
      Mi.Tag := PlatformsInfo.Count;
      Mi.OnClick := @MenuItemPlatformChangeClick;
      Mi.GroupIndex := 200;
      Mi.RadioItem := true;
      Mi.ShowAlwaysCheckable := true;
      Mi.Checked := Mi.Tag = CurrentPlatformInfo;

      // Insert new menu item before the "Save Chosen Platform..." item
      MenuItemPlatform.Insert(MenuItemPlatform.Count - 2, Mi);
      //MenuItemPlatform.Add(Mi);

      Result := Mi;

      P := TPlatformInfo.Create;
      P.UseDefault := UseDefault;
      P.Target := Target;
      P.OS := OS;
      P.CPU := CPU;
      PlatformsInfo.Add(P);
    end;

    procedure AddPlatformSeparator;
    var
      Mi: TMenuItem;
    begin
      Mi := TMenuItem.Create(MenuItemPlatform);
      Mi.Caption := '-';

      // Insert new menu item before the "Save Chosen Platform..." item
      MenuItemPlatform.Insert(MenuItemPlatform.Count - 2, Mi);
      //MenuItemPlatform.Add(Mi);
    end;

  begin
    PlatformsInfo := TPlatformInfoList.Create(true);
    MenuItemDefaultPlatform :=
      AddPlatform('Default', true, targetCustom, DefaultOS, DefaultCPU);
    AddPlatformSeparator;
    MenuItemSameAsEditorPlatform :=
      AddPlatform('Same As Editor', false, targetCustom, DefaultOS, DefaultCPU);
    AddPlatformSeparator;
    AddPlatform('Web', false, targetWeb, { OS and CPU ignored } DefaultOS, DefaultCPU);
    AddPlatformSeparator;
    AddPlatform('Android (Arm 32-bit and 64-bit)', false, targetAndroid, { OS and CPU ignored } DefaultOS, DefaultCPU);
    AddPlatform('Android (emulator 32-bit)', false, targetCustom, Android, i386);
    AddPlatform('Android (emulator 64-bit)', false, targetCustom, Android, x86_64);
    AddPlatformSeparator;
    AddPlatform('iOS (Arm 32-bit and 64-bit)', false, targetIOS, { OS and CPU ignored } DefaultOS, DefaultCPU);
    AddPlatformSeparator;
    AddPlatform('Linux 32-bit', false, targetCustom, Linux, i386);
    AddPlatform('Linux 64-bit', false, targetCustom, Linux, x86_64);
    AddPlatform('Linux Arm 32-bit', false, targetCustom, Linux, Arm);
    AddPlatform('Linux Arm 64-bit', false, targetCustom, Linux, Aarch64);
    AddPlatformSeparator;
    AddPlatform('Windows 32-bit', false, targetCustom, Win32, i386);
    AddPlatform('Windows 64-bit', false, targetCustom, Win64, x86_64);
    AddPlatformSeparator;
    AddPlatform('macOS Intel', false, targetCustom, Darwin, x86_64);
    AddPlatform('macOS Silicon', false, targetCustom, Darwin, Aarch64);
    AddPlatform('macOS Universal Binary (x86_64 + aarch64)', false, targetMacOS, { OS and CPU ignored } DefaultOS, DefaultCPU);
    AddPlatformSeparator;
    AddPlatform('FreeBSD 32-bit', false, targetCustom, FreeBSD, i386);
    AddPlatform('FreeBSD 64-bit', false, targetCustom, FreeBSD, x86_64);
    AddPlatformSeparator;
    AddPlatform('Nintendo Switch', false, targetNintendoSwitch, { OS and CPU ignored } DefaultOS, DefaultCPU);
  end;

  procedure BuildPackageFormatsMenu;
  const
    PackageFormatCaptions: array [TPackageFormat] of string = (
      'Default',
      'Directory',
      'Compressed zip',
      'Compressed tar.gz',
      'Debian Package (DEB)',
      'Android APK',
      'Android App Bundle (AAB)',
      'iOS Xcode Project',
      'iOS Archive -> Development',
      'iOS Archive -> ad-hoc',
      'iOS Archive -> AppStore',
      'Nintendo Switch Project',
      'macOS App Bundle (APP)',
      'macOS App Bundle (APP) zip',
      'Web build zipped'
    );
  var
    Mi: TMenuItem;
    P: TPackageFormat;
  begin
    for P in TPackageFormat do
    begin
      Mi := TMenuItem.Create(MenuItemPackageFormat);
      Mi.Caption := PackageFormatCaptions[P];
      Mi.Tag := Ord(P);
      Mi.OnClick := @MenuItemPackageFormatChangeClick;
      Mi.GroupIndex := 210;
      Mi.RadioItem := true;
      Mi.ShowAlwaysCheckable := true;
      Mi.Checked := P = CurrentPackageFormat;
      MenuItemPackageFormat.Add(Mi);
    end;
  end;

var
  EnableDocking: Boolean;
  MiSep: TMenuItem;
begin
  DesignObserver := TFreeNotificationObserver.Create(Self);
  DesignObserver.OnFreeNotification := {$ifdef FPC}@{$endif} DesignObserverFreeNotification;
  EnableDocking := UriFileExists('castle-config:/enable-docking.txt');
  MenuItemWindow.SetEnabledVisible(EnableDocking);
  Docking := EnableDocking and UserConfig.GetValue('ProjectForm_Docking', false);
  OutputList := TOutputList.Create(ListOutput);
  OutputList.OnCountsChanged := @OutputCountsChanged;
  OutputList.WordWrap := UserConfig.GetValue('ProjectForm_OutputWordWrap', false);

  MiSep := TMenuItem.Create(OutputPopup);
  MiSep.Caption := '-';
  OutputPopup.Items.Add(MiSep);
  MenuItemOutputWordWrap := TMenuItem.Create(OutputPopup);
  MenuItemOutputWordWrap.Caption := 'Word Wrap Output';
  MenuItemOutputWordWrap.AutoCheck := true;
  MenuItemOutputWordWrap.ShowAlwaysCheckable := true;
  MenuItemOutputWordWrap.Checked := OutputList.WordWrap;
  MenuItemOutputWordWrap.OnClick := @MenuItemOutputWordWrapClick;
  OutputPopup.Items.Add(MenuItemOutputWordWrap);

  MiSep := TMenuItem.Create(MenuItemRun);
  MiSep.Caption := '-';
  MenuItemRun.Add(MiSep);
  MenuItemVerboseBuildTool := TMenuItem.Create(MenuItemRun);
  MenuItemVerboseBuildTool.Caption := 'Verbose Build Tool Output (--verbose)';
  MenuItemVerboseBuildTool.AutoCheck := true;
  MenuItemVerboseBuildTool.ShowAlwaysCheckable := true;
  MenuItemVerboseBuildTool.Checked := UserConfig.GetValue('ProjectForm_VerboseBuildTool', false);
  MenuItemVerboseBuildTool.OnClick := @MenuItemVerboseBuildToolClick;
  MenuItemRun.Add(MenuItemVerboseBuildTool);

  FMcpBridge := TEditorMcpBridge.CreateForProjectForm(Self);
  CreateMcpServerMenu;
  FMcpBridge.LoadFromConfig;
  UpdateMcpMenuState;

  FWasmPreviewServer := TWasmPreviewHttpServer.Create(Self);
  FWasmPreviewServer.Port := Word(Clamped(
    UserConfig.GetValue('ProjectForm_WasmPreviewPort', TWasmPreviewHttpServer.DefaultWasmPreviewPort),
    1024, 65535));
  FWasmPreviewServer.OnLog := @WasmPreviewServerLog;

  MenuItemWasmPreview := TMenuItem.Create(MenuItemRun);
  MenuItemWasmPreview.Caption := 'WebAssembly (targetWeb) Live Preview Server && Bundle Profiler...';
  MenuItemWasmPreview.OnClick := @MenuItemWasmPreviewClick;
  MenuItemRun.Add(MenuItemWasmPreview);

  MiSep := TMenuItem.Create(MenuItemDesign);
  MiSep.Caption := '-';
  MenuItemDesign.Add(MiSep);
  MenuItemStudioHub := TMenuItem.Create(MenuItemDesign);
  MenuItemStudioHub.Caption := 'Unified Editor Studio Hub && World Readiness Dashboard...';
  MenuItemStudioHub.OnClick := @MenuItemStudioHubClick;
  MenuItemDesign.Add(MenuItemStudioHub);

  MenuItemDesignSandboxesDiff := TMenuItem.Create(MenuItemDesign);
  MenuItemDesignSandboxesDiff.Caption := 'Design Sandboxes && Visual Diff / Merge...';
  MenuItemDesignSandboxesDiff.OnClick := @MenuItemDesignSandboxesDiffClick;
  MenuItemDesign.Add(MenuItemDesignSandboxesDiff);

  MenuItemTerrainBrushMode := TMenuItem.Create(MenuItemDesign);
  MenuItemTerrainBrushMode.Caption := 'Terrain Sculpt && Splatmap Brush Mode (Alt+T)';
  MenuItemTerrainBrushMode.OnClick := @MenuItemTerrainBrushModeClick;
  MenuItemDesign.Add(MenuItemTerrainBrushMode);

  MenuItemScatterBrushMode := TMenuItem.Create(MenuItemDesign);
  MenuItemScatterBrushMode.Caption := 'PCG / Foliage Scatter Brush Mode (Alt+P)';
  MenuItemScatterBrushMode.OnClick := @MenuItemScatterBrushModeClick;
  MenuItemDesign.Add(MenuItemScatterBrushMode);

  MenuItemPinScatterInstances := TMenuItem.Create(MenuItemDesign);
  MenuItemPinScatterInstances.Caption := 'Pin / Unpin Selected Scatter Instance(s) ([Pinned])';
  MenuItemPinScatterInstances.OnClick := @MenuItemPinScatterInstancesClick;
  MenuItemDesign.Add(MenuItemPinScatterInstances);

  MenuItemNprShaderStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemNprShaderStudio.Caption := 'Stylized / NPR Shader Studio && Light Budget Audit...';
  MenuItemNprShaderStudio.OnClick := @MenuItemNprShaderStudioClick;
  MenuItemDesign.Add(MenuItemNprShaderStudio);

  MenuItemLightBudgetOverlay := TMenuItem.Create(MenuItemDesign);
  MenuItemLightBudgetOverlay.Caption := 'Toggle 3D Light && Shadow Budget Complexity Overlay';
  MenuItemLightBudgetOverlay.OnClick := @MenuItemLightBudgetOverlayClick;
  MenuItemDesign.Add(MenuItemLightBudgetOverlay);

  MenuItemReviewPins := TMenuItem.Create(MenuItemDesign);
  MenuItemReviewPins.Caption := 'Spatial Review Pins ("Canvas Pins") && Camera Bookmarks...';
  MenuItemReviewPins.OnClick := @MenuItemReviewPinsClick;
  MenuItemDesign.Add(MenuItemReviewPins);

  MenuItemDrop3DReviewPin := TMenuItem.Create(MenuItemDesign);
  MenuItemDrop3DReviewPin.Caption := 'Drop 3D Spatial Review Pin at Current Camera';
  MenuItemDrop3DReviewPin.OnClick := @MenuItemDrop3DReviewPinClick;
  MenuItemDesign.Add(MenuItemDrop3DReviewPin);

  MenuItemPrefabOverrides := TMenuItem.Create(MenuItemDesign);
  MenuItemPrefabOverrides.Caption := 'Prefab Property Overrides (Set / Revert / Apply to Source)...';
  MenuItemPrefabOverrides.OnClick := @MenuItemPrefabOverridesClick;
  MenuItemDesign.Add(MenuItemPrefabOverrides);

  MenuItemWorldMinimap := TMenuItem.Create(MenuItemDesign);
  MenuItemWorldMinimap.Caption := 'World Partition 2D Minimap & Streaming Zones...';
  MenuItemWorldMinimap.OnClick := @MenuItemWorldMinimapClick;
  MenuItemDesign.Add(MenuItemWorldMinimap);

  MenuItemSequencer := TMenuItem.Create(MenuItemDesign);
  MenuItemSequencer.Caption := 'Cinematic Sequencer & Multi-Track Timeline...';
  MenuItemSequencer.OnClick := @MenuItemSequencerClick;
  MenuItemDesign.Add(MenuItemSequencer);

  MenuItemStateGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemStateGraph.Caption := 'Visual State Machine & Behavior Graph (StateTree)...';
  MenuItemStateGraph.OnClick := @MenuItemStateGraphClick;
  MenuItemDesign.Add(MenuItemStateGraph);

  MenuItemParticleStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemParticleStudio.Caption := '3D VFX Particle Emitter & Preset Studio...';
  MenuItemParticleStudio.OnClick := @MenuItemParticleStudioClick;
  MenuItemDesign.Add(MenuItemParticleStudio);

  MenuItemNavNetwork := TMenuItem.Create(MenuItemDesign);
  MenuItemNavNetwork.Caption := 'AI Waypoints, A* NavGrid & Perception Studio...';
  MenuItemNavNetwork.OnClick := @MenuItemNavNetworkClick;
  MenuItemDesign.Add(MenuItemNavNetwork);

  MenuItemAudioMixer := TMenuItem.Create(MenuItemDesign);
  MenuItemAudioMixer.Caption := 'Spatial Audio Mixer, Buses & Reverb Zones...';
  MenuItemAudioMixer.OnClick := @MenuItemAudioMixerClick;
  MenuItemDesign.Add(MenuItemAudioMixer);

  MenuItemAssetGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemAssetGraph.Caption := 'Bidirectional Asset Reference Graph & Orphan Sweeper...';
  MenuItemAssetGraph.OnClick := @MenuItemAssetGraphClick;
  MenuItemDesign.Add(MenuItemAssetGraph);

  MenuItemPostProcess := TMenuItem.Create(MenuItemDesign);
  MenuItemPostProcess.Caption := 'Post-Processing Volumes & Look-Dev Studio...';
  MenuItemPostProcess.OnClick := @MenuItemPostProcessClick;
  MenuItemDesign.Add(MenuItemPostProcess);

  MenuItemLocalization := TMenuItem.Create(MenuItemDesign);
  MenuItemLocalization.Caption := 'Localization (i18n) Extractor & Pseudo-L10n Auditor...';
  MenuItemLocalization.OnClick := @MenuItemLocalizationClick;
  MenuItemDesign.Add(MenuItemLocalization);

  MenuItemResponsiveSim := TMenuItem.Create(MenuItemDesign);
  MenuItemResponsiveSim.Caption := 'Multi-Resolution Responsive UI & Safe-Area Simulator...';
  MenuItemResponsiveSim.OnClick := @MenuItemResponsiveSimClick;
  MenuItemDesign.Add(MenuItemResponsiveSim);

  MenuItemVariantManager := TMenuItem.Create(MenuItemDesign);
  MenuItemVariantManager.Caption := 'Variant Manager & Scene Configuration Sets...';
  MenuItemVariantManager.OnClick := @MenuItemVariantManagerClick;
  MenuItemDesign.Add(MenuItemVariantManager);

  MenuItemSplineStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemSplineStudio.Caption := '3D Spline Paths, Road/River Extruder & Scatter Studio...';
  MenuItemSplineStudio.OnClick := @MenuItemSplineStudioClick;
  MenuItemDesign.Add(MenuItemSplineStudio);

  MenuItemDecalStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemDecalStudio.Caption := 'Projected Surface Decals & Weathering Studio...';
  MenuItemDecalStudio.OnClick := @MenuItemDecalStudioClick;
  MenuItemDesign.Add(MenuItemDecalStudio);

  MenuItemTimeOfDayStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemTimeOfDayStudio.Caption := 'Dynamic Time-of-Day, Solar Ephemeris & Weather Studio...';
  MenuItemTimeOfDayStudio.OnClick := @MenuItemTimeOfDayStudioClick;
  MenuItemDesign.Add(MenuItemTimeOfDayStudio);

  MenuItemDataTableStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemDataTableStudio.Caption := 'DataTables, Gameplay Tags & Balance Curve Studio...';
  MenuItemDataTableStudio.OnClick := @MenuItemDataTableStudioClick;
  MenuItemDesign.Add(MenuItemDataTableStudio);

  MenuItemModularSnap := TMenuItem.Create(MenuItemDesign);
  MenuItemModularSnap.Caption := 'Modular Socket Snapping & Dungeon Grammar Studio...';
  MenuItemModularSnap.OnClick := @MenuItemModularSnapClick;
  MenuItemDesign.Add(MenuItemModularSnap);

  MenuItemDialogueQuest := TMenuItem.Create(MenuItemDesign);
  MenuItemDialogueQuest.Caption := 'Branching Dialogue, Quest Objectives & Narrative Studio...';
  MenuItemDialogueQuest.OnClick := @MenuItemDialogueQuestClick;
  MenuItemDesign.Add(MenuItemDialogueQuest);

  MenuItemFoliageBiome := TMenuItem.Create(MenuItemDesign);
  MenuItemFoliageBiome.Caption := 'Procedural Foliage Ecosystems & Multi-LOD Proxy Studio...';
  MenuItemFoliageBiome.OnClick := @MenuItemFoliageBiomeClick;
  MenuItemDesign.Add(MenuItemFoliageBiome);

  MenuItemIkRig := TMenuItem.Create(MenuItemDesign);
  MenuItemIkRig.Caption := 'Analytical Two-Bone IK & Look-At Motion Rig Studio...';
  MenuItemIkRig.OnClick := @MenuItemIkRigClick;
  MenuItemDesign.Add(MenuItemIkRig);

  MenuItemDestructible := TMenuItem.Create(MenuItemDesign);
  MenuItemDestructible.Caption := 'Destructible Voronoi Fracture & Debris Lifecycle Studio...';
  MenuItemDestructible.OnClick := @MenuItemDestructibleClick;
  MenuItemDesign.Add(MenuItemDestructible);

  MenuItemFrameProfiler := TMenuItem.Create(MenuItemDesign);
  MenuItemFrameProfiler.Caption := 'Frame Budget Profiler, Draw-Call / VRAM & Scalability Studio...';
  MenuItemFrameProfiler.OnClick := @MenuItemFrameProfilerClick;
  MenuItemDesign.Add(MenuItemFrameProfiler);

  MenuItemMaterialGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemMaterialGraph.Caption := 'Node-Based PBR Material & Shader Effect Graph Studio...';
  MenuItemMaterialGraph.OnClick := @MenuItemMaterialGraphClick;
  MenuItemDesign.Add(MenuItemMaterialGraph);

  MenuItemWaterStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemWaterStudio.Caption := 'Gerstner Ocean / River Water & 4-Pontoon Buoyancy Studio...';
  MenuItemWaterStudio.OnClick := @MenuItemWaterStudioClick;
  MenuItemDesign.Add(MenuItemWaterStudio);

  MenuItemCsgStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemCsgStudio.Caption := 'CSG / Boolean Greybox Architecture & Mesh Modeler Studio...';
  MenuItemCsgStudio.OnClick := @MenuItemCsgStudioClick;
  MenuItemDesign.Add(MenuItemCsgStudio);

  MenuItemAbilityStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemAbilityStudio.Caption := 'Gameplay Ability, Status Buff/Debuff & Attribute (GAS) Studio...';
  MenuItemAbilityStudio.OnClick := @MenuItemAbilityStudioClick;
  MenuItemDesign.Add(MenuItemAbilityStudio);

  MenuItemInputStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemInputStudio.Caption := 'Enhanced Input Action Mapping, Chord Triggers & Rebinding Studio...';
  MenuItemInputStudio.OnClick := @MenuItemInputStudioClick;
  MenuItemDesign.Add(MenuItemInputStudio);

  MenuItemVirtualCamera := TMenuItem.Create(MenuItemDesign);
  MenuItemVirtualCamera.Caption := 'Virtual Camera Priority Blending, Dolly Rail & Trauma Shake Studio...';
  MenuItemVirtualCamera.OnClick := @MenuItemVirtualCameraClick;
  MenuItemDesign.Add(MenuItemVirtualCamera);

  MenuItemClothStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemClothStudio.Caption := 'Verlet Cloth / Cape / Banner & Catenary Rope Wind Studio...';
  MenuItemClothStudio.OnClick := @MenuItemClothStudioClick;
  MenuItemDesign.Add(MenuItemClothStudio);

  MenuItemUtilityAi := TMenuItem.Create(MenuItemDesign);
  MenuItemUtilityAi.Caption := 'Smart Objects, RVO Crowd Separation & Utility AI Studio...';
  MenuItemUtilityAi.OnClick := @MenuItemUtilityAiClick;
  MenuItemDesign.Add(MenuItemUtilityAi);

  MenuItemSaveReplay := TMenuItem.Create(MenuItemDesign);
  MenuItemSaveReplay.Caption := 'SaveGame Slot Manager, World Checkpoints & Replay Scrub Studio...';
  MenuItemSaveReplay.OnClick := @MenuItemSaveReplayClick;
  MenuItemDesign.Add(MenuItemSaveReplay);

  MenuItemVehicleStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemVehicleStudio.Caption := 'Chaos Wheeled Vehicle, Suspension & Drivetrain Studio...';
  MenuItemVehicleStudio.OnClick := @MenuItemVehicleStudioClick;
  MenuItemDesign.Add(MenuItemVehicleStudio);

  MenuItemBlendMontage := TMenuItem.Create(MenuItemDesign);
  MenuItemBlendMontage.Caption := '2D Locomotion Blend Space, Motion Warping & Anim Montage Studio...';
  MenuItemBlendMontage.OnClick := @MenuItemBlendMontageClick;
  MenuItemDesign.Add(MenuItemBlendMontage);

  MenuItemEqsStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemEqsStudio.Caption := 'Environment Query System (EQS) Tactical Cover & Flank Studio...';
  MenuItemEqsStudio.OnClick := @MenuItemEqsStudioClick;
  MenuItemDesign.Add(MenuItemEqsStudio);

  MenuItemInventoryStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemInventoryStudio.Caption := 'RPG Inventory Grid, Equipment Paperdoll, Crafting & Loot Studio...';
  MenuItemInventoryStudio.OnClick := @MenuItemInventoryStudioClick;
  MenuItemDesign.Add(MenuItemInventoryStudio);

  MenuItemNetcodeStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemNetcodeStudio.Caption := 'Iris Netcode Replication, Relevancy & Hitbox Rewind Studio...';
  MenuItemNetcodeStudio.OnClick := @MenuItemNetcodeStudioClick;
  MenuItemDesign.Add(MenuItemNetcodeStudio);

  MenuItemMetaSoundStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemMetaSoundStudio.Caption := 'MetaSound Procedural PCM Synth, Surface Footsteps & Quartz Studio...';
  MenuItemMetaSoundStudio.OnClick := @MenuItemMetaSoundStudioClick;
  MenuItemDesign.Add(MenuItemMetaSoundStudio);

  MenuItemTilemapStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemTilemapStudio.Caption := '2D / 2.5D Bitmask Auto-Tilemap, Greedy Collider & Flipbook Studio...';
  MenuItemTilemapStudio.OnClick := @MenuItemTilemapStudioClick;
  MenuItemDesign.Add(MenuItemTilemapStudio);

  MenuItemVolumetricStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemVolumetricStudio.Caption := 'Volumetric Height Fog, God-Rays & Reflection Probe Studio...';
  MenuItemVolumetricStudio.OnClick := @MenuItemVolumetricStudioClick;
  MenuItemDesign.Add(MenuItemVolumetricStudio);

  MenuItemGeometryScript := TMenuItem.Create(MenuItemDesign);
  MenuItemGeometryScript.Caption := 'Geometry Script Procedural Mesh Stack & 3D L-System Studio...';
  MenuItemGeometryScript.OnClick := @MenuItemGeometryScriptClick;
  MenuItemDesign.Add(MenuItemGeometryScript);

  MenuItemPlaytestGauntlet := TMenuItem.Create(MenuItemDesign);
  MenuItemPlaytestGauntlet.Caption := 'Gauntlet Automated Playtest Bot & CI Smoke-Test Studio...';
  MenuItemPlaytestGauntlet.OnClick := @MenuItemPlaytestGauntletClick;
  MenuItemDesign.Add(MenuItemPlaytestGauntlet);

  MenuItemMotionMatching := TMenuItem.Create(MenuItemDesign);
  MenuItemMotionMatching.Caption := 'Motion Matching, Pose Search Trajectory & Inertialization Studio...';
  MenuItemMotionMatching.OnClick := @MenuItemMotionMatchingClick;
  MenuItemDesign.Add(MenuItemMotionMatching);

  MenuItemMassEntity := TMenuItem.Create(MenuItemDesign);
  MenuItemMassEntity.Caption := 'MassEntity Data-Oriented SoA Crowd & Flow-Field Studio...';
  MenuItemMassEntity.OnClick := @MenuItemMassEntityClick;
  MenuItemDesign.Add(MenuItemMassEntity);

  MenuItemVoxelStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemVoxelStudio.Caption := '3D Voxel SDF Cave, Overhang & Marching-Tetrahedra Studio...';
  MenuItemVoxelStudio.OnClick := @MenuItemVoxelStudioClick;
  MenuItemDesign.Add(MenuItemVoxelStudio);

  MenuItemFluidStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemFluidStudio.Caption := '2.5D Shallow-Water Fluid, Waterfall & Foam Studio...';
  MenuItemFluidStudio.OnClick := @MenuItemFluidStudioClick;
  MenuItemDesign.Add(MenuItemFluidStudio);

  MenuItemRagdollStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemRagdollStudio.Caption := 'Physical Animation Hit-Reaction & Articulated Ragdoll Studio...';
  MenuItemRagdollStudio.OnClick := @MenuItemRagdollStudioClick;
  MenuItemDesign.Add(MenuItemRagdollStudio);

  MenuItemCommonUiStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemCommonUiStudio.Caption := 'CommonUI Gamepad Focus, Prompt Glyphs & MVVM Studio...';
  MenuItemCommonUiStudio.OnClick := @MenuItemCommonUiStudioClick;
  MenuItemDesign.Add(MenuItemCommonUiStudio);

  MenuItemHlodStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemHlodStudio.Caption := 'World Partition HLOD Spatial Cluster & Draw-Call Studio...';
  MenuItemHlodStudio.OnClick := @MenuItemHlodStudioClick;
  MenuItemDesign.Add(MenuItemHlodStudio);

  MenuItemRibbonStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemRibbonStudio.Caption := 'Niagara Ribbon Slash Trail & Arc Lightning VFX Studio...';
  MenuItemRibbonStudio.OnClick := @MenuItemRibbonStudioClick;
  MenuItemDesign.Add(MenuItemRibbonStudio);

  MenuItemSettlementStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemSettlementStudio.Caption := 'PCG Biome Settlement, Road Graph & Building Lot Studio...';
  MenuItemSettlementStudio.OnClick := @MenuItemSettlementStudioClick;
  MenuItemDesign.Add(MenuItemSettlementStudio);

  MenuItemTelemetryInsights := TMenuItem.Create(MenuItemDesign);
  MenuItemTelemetryInsights.Caption := 'Unreal Insights Live Telemetry, Flame-Graph & Chrome-Trace Studio...';
  MenuItemTelemetryInsights.OnClick := @MenuItemTelemetryInsightsClick;
  MenuItemDesign.Add(MenuItemTelemetryInsights);

  MenuItemStateTree := TMenuItem.Create(MenuItemDesign);
  MenuItemStateTree.Caption := 'StateTree Hierarchical AI, Evaluators & Task Studio...';
  MenuItemStateTree.OnClick := @MenuItemStateTreeClick;
  MenuItemDesign.Add(MenuItemStateTree);

  MenuItemControlRig := TMenuItem.Create(MenuItemDesign);
  MenuItemControlRig.Caption := 'Control Rig Multi-Bone FABRIK, Twist & Wave Studio...';
  MenuItemControlRig.OnClick := @MenuItemControlRigClick;
  MenuItemDesign.Add(MenuItemControlRig);

  MenuItemSpringArm := TMenuItem.Create(MenuItemDesign);
  MenuItemSpringArm.Caption := 'Spring-Arm Camera Whisker Occlusion & Lag Studio...';
  MenuItemSpringArm.OnClick := @MenuItemSpringArmClick;
  MenuItemDesign.Add(MenuItemSpringArm);

  MenuItemErosionStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemErosionStudio.Caption := 'Landscape Thermal & Hydraulic Erosion Baker Studio...';
  MenuItemErosionStudio.OnClick := @MenuItemErosionStudioClick;
  MenuItemDesign.Add(MenuItemErosionStudio);

  MenuItemMegaLights := TMenuItem.Create(MenuItemDesign);
  MenuItemMegaLights.Caption := 'MegaLights Clustered Light-Grid, Gobo & Flicker Studio...';
  MenuItemMegaLights.OnClick := @MenuItemMegaLightsClick;
  MenuItemDesign.Add(MenuItemMegaLights);

  MenuItemGameplayCue := TMenuItem.Create(MenuItemDesign);
  MenuItemGameplayCue.Caption := 'Gameplay Cue, Hit-Stop & Floating Damage-Number Studio...';
  MenuItemGameplayCue.OnClick := @MenuItemGameplayCueClick;
  MenuItemDesign.Add(MenuItemGameplayCue);

  MenuItemDataLayers := TMenuItem.Create(MenuItemDesign);
  MenuItemDataLayers.Caption := 'World Partition Runtime Data Layers Studio...';
  MenuItemDataLayers.OnClick := @MenuItemDataLayersClick;
  MenuItemDesign.Add(MenuItemDataLayers);

  MenuItemJiggleBone := TMenuItem.Create(MenuItemDesign);
  MenuItemJiggleBone.Caption := 'Secondary-Motion Jiggle Bone Springs Studio...';
  MenuItemJiggleBone.OnClick := @MenuItemJiggleBoneClick;
  MenuItemDesign.Add(MenuItemJiggleBone);

  MenuItemSoundscape := TMenuItem.Create(MenuItemDesign);
  MenuItemSoundscape.Caption := 'Ambient Soundscape Biome & Acoustic Occlusion Studio...';
  MenuItemSoundscape.OnClick := @MenuItemSoundscapeClick;
  MenuItemDesign.Add(MenuItemSoundscape);

  MenuItemRegressionHarness := TMenuItem.Create(MenuItemDesign);
  MenuItemRegressionHarness.Caption := 'Deterministic Golden-Snapshot & Drift Auditor Studio...';
  MenuItemRegressionHarness.OnClick := @MenuItemRegressionHarnessClick;
  MenuItemDesign.Add(MenuItemRegressionHarness);

  MenuItemChooserTable := TMenuItem.Create(MenuItemDesign);
  MenuItemChooserTable.Caption := 'Chooser Tables Context-Driven Asset Selector Studio...';
  MenuItemChooserTable.OnClick := @MenuItemChooserTableClick;
  MenuItemDesign.Add(MenuItemChooserTable);

  MenuItemGroomStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemGroomStudio.Caption := 'Groom Strand Hair & Fur Clump Cards Studio...';
  MenuItemGroomStudio.OnClick := @MenuItemGroomStudioClick;
  MenuItemDesign.Add(MenuItemGroomStudio);

  MenuItemTraversalStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemTraversalStudio.Caption := 'Parkour Traversal Vault, Mantle & Warp Studio...';
  MenuItemTraversalStudio.OnClick := @MenuItemTraversalStudioClick;
  MenuItemDesign.Add(MenuItemTraversalStudio);

  MenuItemRvtStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemRvtStudio.Caption := 'Runtime Virtual Texture & Snow/Mud Trail Studio...';
  MenuItemRvtStudio.OnClick := @MenuItemRvtStudioClick;
  MenuItemDesign.Add(MenuItemRvtStudio);

  MenuItemMoverStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemMoverStudio.Caption := 'Chaos Mover 2.0 Rollback Character Modes Studio...';
  MenuItemMoverStudio.OnClick := @MenuItemMoverStudioClick;
  MenuItemDesign.Add(MenuItemMoverStudio);

  MenuItemCameraRail := TMenuItem.Create(MenuItemDesign);
  MenuItemCameraRail.Caption := 'Camera Rig Rail Auto-Dolly & Co-Op Framing Studio...';
  MenuItemCameraRail.OnClick := @MenuItemCameraRailClick;
  MenuItemDesign.Add(MenuItemCameraRail);

  MenuItemMeshletStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemMeshletStudio.Caption := 'Nanite Meshlet Cluster & Normal-Cone Culler Studio...';
  MenuItemMeshletStudio.OnClick := @MenuItemMeshletStudioClick;
  MenuItemDesign.Add(MenuItemMeshletStudio);

  MenuItemTetSoftBody := TMenuItem.Create(MenuItemDesign);
  MenuItemTetSoftBody.Caption := 'Chaos Flesh Tetrahedral Volume-XPBD Soft-Body Studio...';
  MenuItemTetSoftBody.OnClick := @MenuItemTetSoftBodyClick;
  MenuItemDesign.Add(MenuItemTetSoftBody);

  MenuItemMassTraffic := TMenuItem.Create(MenuItemDesign);
  MenuItemMassTraffic.Caption := 'MassTraffic Multi-Lane Signal & IDM Headway Studio...';
  MenuItemMassTraffic.OnClick := @MenuItemMassTrafficClick;
  MenuItemDesign.Add(MenuItemMassTraffic);

  MenuItemLiveCookAuditor := TMenuItem.Create(MenuItemDesign);
  MenuItemLiveCookAuditor.Caption := 'Live Coding RTTI Broker & Release Cook Auditor Studio...';
  MenuItemLiveCookAuditor.OnClick := @MenuItemLiveCookAuditorClick;
  MenuItemDesign.Add(MenuItemLiveCookAuditor);

  MenuItemSurfaceGiStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemSurfaceGiStudio.Caption := 'Lumen Surface Cache SH2 GI Probes & Sky-Occlusion Studio...';
  MenuItemSurfaceGiStudio.OnClick := @MenuItemSurfaceGiStudioClick;
  MenuItemDesign.Add(MenuItemSurfaceGiStudio);

  MenuItemContextualAnim := TMenuItem.Create(MenuItemDesign);
  MenuItemContextualAnim.Caption := 'Contextual Paired Animation & Docking Studio...';
  MenuItemContextualAnim.OnClick := @MenuItemContextualAnimClick;
  MenuItemDesign.Add(MenuItemContextualAnim);

  MenuItemTargetingStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemTargetingStudio.Caption := 'Targeting System Preset Lock-On & Aim-Assist Studio...';
  MenuItemTargetingStudio.OnClick := @MenuItemTargetingStudioClick;
  MenuItemDesign.Add(MenuItemTargetingStudio);

  MenuItemMutableStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemMutableStudio.Caption := 'Mutable Modular Character Customizer Studio...';
  MenuItemMutableStudio.OnClick := @MenuItemMutableStudioClick;
  MenuItemDesign.Add(MenuItemMutableStudio);

  MenuItemRiverStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemRiverStudio.Caption := 'River Spline Rapids, Width/Depth & Drift Studio...';
  MenuItemRiverStudio.OnClick := @MenuItemRiverStudioClick;
  MenuItemDesign.Add(MenuItemRiverStudio);

  MenuItemOccluderFader := TMenuItem.Create(MenuItemDesign);
  MenuItemOccluderFader.Caption := 'Smart Camera Occluder Cutaway & Foliage Parting Studio...';
  MenuItemOccluderFader.OnClick := @MenuItemOccluderFaderClick;
  MenuItemDesign.Add(MenuItemOccluderFader);

  MenuItemGameplayDebugger := TMenuItem.Create(MenuItemDesign);
  MenuItemGameplayDebugger.Caption := 'GameplayDebugger Live 3D HUD & Hotkey Channels Studio...';
  MenuItemGameplayDebugger.OnClick := @MenuItemGameplayDebuggerClick;
  MenuItemDesign.Add(MenuItemGameplayDebugger);

  MenuItemWindStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemWindStudio.Caption := 'Procedural Foliage Wind Gust Field & Shockwave Studio...';
  MenuItemWindStudio.OnClick := @MenuItemWindStudioClick;
  MenuItemDesign.Add(MenuItemWindStudio);

  MenuItemPreloadStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemPreloadStudio.Caption := 'Async Asset Preloader & VRAM Residency Studio...';
  MenuItemPreloadStudio.OnClick := @MenuItemPreloadStudioClick;
  MenuItemDesign.Add(MenuItemPreloadStudio);

  MenuItemCollabPresence := TMenuItem.Create(MenuItemDesign);
  MenuItemCollabPresence.Caption := 'Multi-User Collaborative Presence & Locks Studio...';
  MenuItemCollabPresence.OnClick := @MenuItemCollabPresenceClick;
  MenuItemDesign.Add(MenuItemCollabPresence);

  MenuItemSubstrateStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemSubstrateStudio.Caption := 'Substrate Multi-Slab Material Mixer Studio...';
  MenuItemSubstrateStudio.OnClick := @MenuItemSubstrateStudioClick;
  MenuItemDesign.Add(MenuItemSubstrateStudio);





  MenuItemFireGrid2D := TMenuItem.Create(MenuItemDesign);
  MenuItemFireGrid2D.Caption := 'Niagara Grid2D Cellular Fire Spread Studio...';
  MenuItemFireGrid2D.OnClick := @MenuItemFireGrid2DClick;
  MenuItemDesign.Add(MenuItemFireGrid2D);

  MenuItemGameplayMessenger := TMenuItem.Create(MenuItemDesign);
  MenuItemGameplayMessenger.Caption := 'Gameplay Message Bus & Squad Bark Studio...';
  MenuItemGameplayMessenger.OnClick := @MenuItemGameplayMessengerClick;
  MenuItemDesign.Add(MenuItemGameplayMessenger);

  MenuItemOctahedralImpostor := TMenuItem.Create(MenuItemDesign);
  MenuItemOctahedralImpostor.Caption := 'Octahedral Billboard Impostor Studio...';
  MenuItemOctahedralImpostor.OnClick := @MenuItemOctahedralImpostorClick;
  MenuItemDesign.Add(MenuItemOctahedralImpostor);

  MenuItemPoseSnapshot := TMenuItem.Create(MenuItemDesign);
  MenuItemPoseSnapshot.Caption := 'Skeletal Pose Snapshot & Dash Ghost Studio...';
  MenuItemPoseSnapshot.OnClick := @MenuItemPoseSnapshotClick;
  MenuItemDesign.Add(MenuItemPoseSnapshot);

  MenuItemMacroRecorder := TMenuItem.Create(MenuItemDesign);
  MenuItemMacroRecorder.Caption := 'Editor Action Macro Recorder & 96-Studio Hub...';
  MenuItemMacroRecorder.OnClick := @MenuItemMacroRecorderClick;
  MenuItemDesign.Add(MenuItemMacroRecorder);





  MenuItemGravityField := TMenuItem.Create(MenuItemDesign);
  MenuItemGravityField.Caption := 'Dynamic Gravity Well & Planetary Walk Studio...';
  MenuItemGravityField.OnClick := @MenuItemGravityFieldClick;
  MenuItemDesign.Add(MenuItemGravityField);

  MenuItemCloudShadows := TMenuItem.Create(MenuItemDesign);
  MenuItemCloudShadows.Caption := '2.5D Atmospheric Cloud Shadow & God-Ray Studio...';
  MenuItemCloudShadows.OnClick := @MenuItemCloudShadowsClick;
  MenuItemDesign.Add(MenuItemCloudShadows);




  MenuItemPrefabDiffMerge := TMenuItem.Create(MenuItemDesign);
  MenuItemPrefabDiffMerge.Caption := 'Three-Way Scene & Prefab Diff/Merge & 106-Studio Hub...';
  MenuItemPrefabDiffMerge.OnClick := @MenuItemPrefabDiffMergeClick;
  MenuItemDesign.Add(MenuItemPrefabDiffMerge);

  MenuItemBallisticStudio := TMenuItem.Create(MenuItemDesign);
  MenuItemBallisticStudio.Caption := 'Ballistic Trajectory & Ricochet/Penetration Studio...';
  MenuItemBallisticStudio.OnClick := @MenuItemBallisticStudioClick;
  MenuItemDesign.Add(MenuItemBallisticStudio);

  MenuItemAcousticSpace := TMenuItem.Create(MenuItemDesign);
  MenuItemAcousticSpace.Caption := 'Acoustic Raytraced Reverb (RT60) & Diffraction Studio...';
  MenuItemAcousticSpace.OnClick := @MenuItemAcousticSpaceClick;
  MenuItemDesign.Add(MenuItemAcousticSpace);








  MenuItemBudgetTreemap := TMenuItem.Create(MenuItemDesign);
  MenuItemBudgetTreemap.Caption := 'Squarified Scene Budget Treemap & 116-Studio Hub...';
  MenuItemBudgetTreemap.OnClick := @MenuItemBudgetTreemapClick;
  MenuItemDesign.Add(MenuItemBudgetTreemap);










  MenuItemLodInstancing := TMenuItem.Create(MenuItemDesign);
  MenuItemLodInstancing.Caption := 'Automated LOD Chain & GPU Instancing Optimizer (100 UE Studios)...';
  MenuItemLodInstancing.OnClick := @MenuItemLodInstancingClick;
  MenuItemDesign.Add(MenuItemLodInstancing);










  MenuItemShaderComplexity := TMenuItem.Create(MenuItemDesign);
  MenuItemShaderComplexity.Caption := 'Viewport Overdraw & Shader ALU Complexity Auditor...';
  MenuItemShaderComplexity.OnClick := @MenuItemShaderComplexityClick;
  MenuItemDesign.Add(MenuItemShaderComplexity);

  MenuItemBlueprintEditor := TMenuItem.Create(MenuItemDesign);
  MenuItemBlueprintEditor.Caption := 'Blueprint Visual Scripting Editor (EventGraph, Construction & Nativizer)...';
  MenuItemBlueprintEditor.OnClick := @MenuItemBlueprintEditorClick;
  MenuItemDesign.Add(MenuItemBlueprintEditor);

  MenuItemPcgGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemPcgGraph.Caption := 'PCG Visual Node Graph Editor (Point-Cloud DAG & Inspector)...';
  MenuItemPcgGraph.OnClick := @MenuItemPcgGraphClick;
  MenuItemDesign.Add(MenuItemPcgGraph);

  MenuItemAnimBlueprint := TMenuItem.Create(MenuItemDesign);
  MenuItemAnimBlueprint.Caption := 'Animation Blueprint Editor (AnimGraph & AnimNotify Tracks)...';
  MenuItemAnimBlueprint.OnClick := @MenuItemAnimBlueprintClick;
  MenuItemDesign.Add(MenuItemAnimBlueprint);

  MenuItemBehaviorTree := TMenuItem.Create(MenuItemDesign);
  MenuItemBehaviorTree.Caption := 'Behavior Tree & Blackboard Visual Editor (Observer Aborts)...';
  MenuItemBehaviorTree.OnClick := @MenuItemBehaviorTreeClick;
  MenuItemDesign.Add(MenuItemBehaviorTree);

  MenuItemNiagaraStack := TMenuItem.Create(MenuItemDesign);
  MenuItemNiagaraStack.Caption := 'Niagara Modular Emitter Stack & Curve Editor...';
  MenuItemNiagaraStack.OnClick := @MenuItemNiagaraStackClick;
  MenuItemDesign.Add(MenuItemNiagaraStack);

  MenuItemWidgetAnim := TMenuItem.Create(MenuItemDesign);
  MenuItemWidgetAnim.Caption := 'UMG Widget Animation Timeline & Anchor Slot Designer...';
  MenuItemWidgetAnim.OnClick := @MenuItemWidgetAnimClick;
  MenuItemDesign.Add(MenuItemWidgetAnim);

  MenuItemIkRetargeter := TMenuItem.Create(MenuItemDesign);
  MenuItemIkRetargeter.Caption := 'Skeletal IK Retargeter (UIKRetargeter & 7-Chain FK/IK)...';
  MenuItemIkRetargeter.OnClick := @MenuItemIkRetargeterClick;
  MenuItemDesign.Add(MenuItemIkRetargeter);

  MenuItemPhysicsAsset := TMenuItem.Create(MenuItemDesign);
  MenuItemPhysicsAsset.Caption := 'Physics Asset Editor (PhAT — Capsules, Joint Cones & Ragdoll Poke)...';
  MenuItemPhysicsAsset.OnClick := @MenuItemPhysicsAssetClick;
  MenuItemDesign.Add(MenuItemPhysicsAsset);

  MenuItemUvEditor := TMenuItem.Create(MenuItemDesign);
  MenuItemUvEditor.Caption := 'Modeling Mode UV Editor & Texel-Density Studio...';
  MenuItemUvEditor.OnClick := @MenuItemUvEditorClick;
  MenuItemDesign.Add(MenuItemUvEditor);

  MenuItemLevelInstance := TMenuItem.Create(MenuItemDesign);
  MenuItemLevelInstance.Caption := 'Level Instances, Packed Level Actors & OFPA Studio...';
  MenuItemLevelInstance.OnClick := @MenuItemLevelInstanceClick;
  MenuItemDesign.Add(MenuItemLevelInstance);

  MenuItemMaterialInstance := TMenuItem.Create(MenuItemDesign);
  MenuItemMaterialInstance.Caption := 'Material Instance Editor & Material Parameter Collections (MPC)...';
  MenuItemMaterialInstance.OnClick := @MenuItemMaterialInstanceClick;
  MenuItemDesign.Add(MenuItemMaterialInstance);

  MenuItemMeshEditor := TMenuItem.Create(MenuItemDesign);
  MenuItemMeshEditor.Caption := 'Static & Skeletal Mesh Asset Editor (Sockets & Auto-Convex)...';
  MenuItemMeshEditor.OnClick := @MenuItemMeshEditorClick;
  MenuItemDesign.Add(MenuItemMeshEditor);

  MenuItemRecastNavMesh := TMenuItem.Create(MenuItemDesign);
  MenuItemRecastNavMesh.Caption := '3D Polygonal Recast NavMesh Volume & NavLinkProxy Studio...';
  MenuItemRecastNavMesh.OnClick := @MenuItemRecastNavMeshClick;
  MenuItemDesign.Add(MenuItemRecastNavMesh);

  MenuItemLandscapeLayers := TMenuItem.Create(MenuItemDesign);
  MenuItemLandscapeLayers.Caption := 'Landscape Edit Layers & Terrain-Carving Splines Studio...';
  MenuItemLandscapeLayers.OnClick := @MenuItemLandscapeLayersClick;
  MenuItemDesign.Add(MenuItemLandscapeLayers);

  MenuItemBlueprintScs := TMenuItem.Create(MenuItemDesign);
  MenuItemBlueprintScs.Caption := 'Blueprint Components Viewport & Inherited Subobject Tree (SCS)...';
  MenuItemBlueprintScs.OnClick := @MenuItemBlueprintScsClick;
  MenuItemDesign.Add(MenuItemBlueprintScs);

  MenuItemVertexPaint := TMenuItem.Create(MenuItemDesign);
  MenuItemVertexPaint.Caption := 'Viewport Mesh Vertex Paint Mode & Multi-Layer Blend Studio...';
  MenuItemVertexPaint.OnClick := @MenuItemVertexPaintClick;
  MenuItemDesign.Add(MenuItemVertexPaint);

  MenuItemTakeRecorder := TMenuItem.Create(MenuItemDesign);
  MenuItemTakeRecorder.Caption := 'Take Recorder & Live Link Real-Time Streaming Studio...';
  MenuItemTakeRecorder.OnClick := @MenuItemTakeRecorderClick;
  MenuItemDesign.Add(MenuItemTakeRecorder);

  MenuItemInterchange := TMenuItem.Create(MenuItemDesign);
  MenuItemInterchange.Caption := 'Interchange Asset Import Pipeline & Reimport Rules Studio...';
  MenuItemInterchange.OnClick := @MenuItemInterchangeClick;
  MenuItemDesign.Add(MenuItemInterchange);

  MenuItemLightmassBaker := TMenuItem.Create(MenuItemDesign);
  MenuItemLightmassBaker.Caption := 'Static Lightmap & Ambient Occlusion Atlas Baker (GPU Lightmass)...';
  MenuItemLightmassBaker.OnClick := @MenuItemLightmassBakerClick;
  MenuItemDesign.Add(MenuItemLightmassBaker);

  MenuItemRemoteControl := TMenuItem.Create(MenuItemDesign);
  MenuItemRemoteControl.Caption := 'Remote Control Web Preset Studio (URemoteControlPreset)...';
  MenuItemRemoteControl.OnClick := @MenuItemRemoteControlClick;
  MenuItemDesign.Add(MenuItemRemoteControl);

  MenuItemDockableWorkspace := TMenuItem.Create(MenuItemDesign);
  MenuItemDockableWorkspace.Caption := 'Non-Modal Multi-Tab Workspace & Layout Studio (FTabManager)...';
  MenuItemDockableWorkspace.OnClick := @MenuItemDockableWorkspaceClick;
  MenuItemDesign.Add(MenuItemDockableWorkspace);

  MenuItemSubEditorViewport := TMenuItem.Create(MenuItemDesign);
  MenuItemSubEditorViewport.Caption := 'Embedded 3D TCastleControl Sub-Editor Viewport Studio (SEditorViewport)...';
  MenuItemSubEditorViewport.OnClick := @MenuItemSubEditorViewportClick;
  MenuItemDesign.Add(MenuItemSubEditorViewport);

  MenuItemGltfSkinBinding := TMenuItem.Create(MenuItemDesign);
  MenuItemGltfSkinBinding.Caption := 'glTF / X3D TSkinNode & USkeleton Live Scene Binding Studio (Persona)...';
  MenuItemGltfSkinBinding.OnClick := @MenuItemGltfSkinBindingClick;
  MenuItemDesign.Add(MenuItemGltfSkinBinding);

  MenuItemX3DMeshBufferBinding := TMenuItem.Create(MenuItemDesign);
  MenuItemX3DMeshBufferBinding.Caption := 'X3D IndexedFaceSet / IndexedTriangleSet Mesh, RGBA, Hull & UV1/UV2 Buffer Studio...';
  MenuItemX3DMeshBufferBinding.OnClick := @MenuItemX3DMeshBufferBindingClick;
  MenuItemDesign.Add(MenuItemX3DMeshBufferBinding);

  MenuItemGlslEffectCodegen := TMenuItem.Create(MenuItemDesign);
  MenuItemGlslEffectCodegen.Caption := 'Live GLSL TEffectNode Composable Shader Codegen Studio (FHLSLMaterialTranslator)...';
  MenuItemGlslEffectCodegen.OnClick := @MenuItemGlslEffectCodegenClick;
  MenuItemDesign.Add(MenuItemGlslEffectCodegen);

  MenuItemPieLiveGraphDebugger := TMenuItem.Create(MenuItemDesign);
  MenuItemPieLiveGraphDebugger.Caption := 'PIE Bi-Directional Blueprint, Behavior Tree, StateTree & AnimBP Live Wire Debugger...';
  MenuItemPieLiveGraphDebugger.OnClick := @MenuItemPieLiveGraphDebuggerClick;
  MenuItemDesign.Add(MenuItemPieLiveGraphDebugger);

  MenuItemGpuInstancedBatches := TMenuItem.Create(MenuItemDesign);
  MenuItemGpuInstancedBatches.Caption := 'Hardware-Instanced GPU Transform-Matrix Batch Studio (ISM / HISM & FInstanceSceneData)...';
  MenuItemGpuInstancedBatches.OnClick := @MenuItemGpuInstancedBatchesClick;
  MenuItemDesign.Add(MenuItemGpuInstancedBatches);

  MenuItemGpuNiagaraRenderer := TMenuItem.Create(MenuItemDesign);
  MenuItemGpuNiagaraRenderer.Caption := 'GPU Niagara Sprite, Velocity-Spark & Trail-Ribbon Streamer (UNiagaraRendererProperties)...';
  MenuItemGpuNiagaraRenderer.OnClick := @MenuItemGpuNiagaraRendererClick;
  MenuItemDesign.Add(MenuItemGpuNiagaraRenderer);

  MenuItemAssetReferenceViewer := TMenuItem.Create(MenuItemDesign);
  MenuItemAssetReferenceViewer.Caption := 'Content Browser Custom Asset Thumbnails, Tab Router & Reference Viewer (EdGraph_ReferenceViewer)...';
  MenuItemAssetReferenceViewer.OnClick := @MenuItemAssetReferenceViewerClick;
  MenuItemDesign.Add(MenuItemAssetReferenceViewer);

  MenuItemRhiComputeBridge := TMenuItem.Create(MenuItemDesign);
  MenuItemRhiComputeBridge.Caption := 'Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query Bridge Studio (FRDGBuilder)...';
  MenuItemRhiComputeBridge.OnClick := @MenuItemRhiComputeBridgeClick;
  MenuItemDesign.Add(MenuItemRhiComputeBridge);

  MenuItemMovieRenderQueue := TMenuItem.Create(MenuItemDesign);
  MenuItemMovieRenderQueue.Caption := 'Movie Render Queue & Multi-Pass AOV Render Graph Studio (UMovieGraphConfig)...';
  MenuItemMovieRenderQueue.OnClick := @MenuItemMovieRenderQueueClick;
  MenuItemDesign.Add(MenuItemMovieRenderQueue);

  MenuItemVirtualShadowMaps := TMenuItem.Create(MenuItemDesign);
  MenuItemVirtualShadowMaps.Caption := 'Virtual Shadow Maps (VSM) Clipmap & 16K Page Cache Visualizer (FVirtualShadowMapArray)...';
  MenuItemVirtualShadowMaps.OnClick := @MenuItemVirtualShadowMapsClick;
  MenuItemDesign.Add(MenuItemVirtualShadowMaps);

  MenuItemPcgBiomeCore := TMenuItem.Create(MenuItemDesign);
  MenuItemPcgBiomeCore.Caption := 'PCG Biome Core & Hierarchical Ecotone Grid Studio (UPCGBiomeCore)...';
  MenuItemPcgBiomeCore.OnClick := @MenuItemPcgBiomeCoreClick;
  MenuItemDesign.Add(MenuItemPcgBiomeCore);

  MenuItemChaosVisualDebugger := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosVisualDebugger.Caption := 'Chaos Visual Debugger (CVD) Frame Scrubber, Manifolds & SQ Studio (FChaosVDRuntimeModule)...';
  MenuItemChaosVisualDebugger.OnClick := @MenuItemChaosVisualDebuggerClick;
  MenuItemDesign.Add(MenuItemChaosVisualDebugger);

  MenuItemMetaHumanRigLogic := TMenuItem.Create(MenuItemDesign);
  MenuItemMetaHumanRigLogic.Caption := 'MetaHuman Facial ControlBoard & RigLogic 52-FACS Studio (FRigLogic / .dna)...';
  MenuItemMetaHumanRigLogic.OnClick := @MenuItemMetaHumanRigLogicClick;
  MenuItemDesign.Add(MenuItemMetaHumanRigLogic);

  MenuItemModularControlRig := TMenuItem.Create(MenuItemDesign);
  MenuItemModularControlRig.Caption := 'Modular Control Rig Socket Connector & Multi-Limb Studio (UModularRig)...';
  MenuItemModularControlRig.OnClick := @MenuItemModularControlRigClick;
  MenuItemDesign.Add(MenuItemModularControlRig);

  MenuItemGameplayCameraSystem := TMenuItem.Create(MenuItemDesign);
  MenuItemGameplayCameraSystem.Caption := 'Gameplay Camera System Node Evaluator & BlendStack Studio (UCameraAsset)...';
  MenuItemGameplayCameraSystem.OnClick := @MenuItemGameplayCameraSystemClick;
  MenuItemDesign.Add(MenuItemGameplayCameraSystem);

  MenuItemZenDdcIoStore := TMenuItem.Create(MenuItemDesign);
  MenuItemZenDdcIoStore.Caption := 'Zen Server, Derived Data Cache (DDC) & .utoc/.ucas IoStore Studio (FIoStoreWriter)...';
  MenuItemZenDdcIoStore.OnClick := @MenuItemZenDdcIoStoreClick;
  MenuItemDesign.Add(MenuItemZenDdcIoStore);

  MenuItemPixelStreaming2 := TMenuItem.Create(MenuItemDesign);
  MenuItemPixelStreaming2.Caption := 'Pixel Streaming 2 WebRTC ABR & Browser Input Studio (UPixelStreaming2Plugin)...';
  MenuItemPixelStreaming2.OnClick := @MenuItemPixelStreaming2Click;
  MenuItemDesign.Add(MenuItemPixelStreaming2);

  MenuItemFunctionalTestFrontend := TMenuItem.Create(MenuItemDesign);
  MenuItemFunctionalTestFrontend.Caption := 'Session Frontend Functional Tests & Ground-Truth Image Diff Studio (AFunctionalTest)...';
  MenuItemFunctionalTestFrontend.OnClick := @MenuItemFunctionalTestFrontendClick;
  MenuItemDesign.Add(MenuItemFunctionalTestFrontend);

  MenuItemDataflowFracture := TMenuItem.Create(MenuItemDesign);
  MenuItemDataflowFracture.Caption := 'Chaos Fracture & UDataflow Geometry Collection Studio (UGeometryCollection)...';
  MenuItemDataflowFracture.OnClick := @MenuItemDataflowFractureClick;
  MenuItemDesign.Add(MenuItemDataflowFracture);

  MenuItemChaosClothPanel := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosClothPanel.Caption := 'Chaos Cloth 2D Sewing Pattern Tailor & 3D Garment Draping Studio (UChaosClothAsset)...';
  MenuItemChaosClothPanel.OnClick := @MenuItemChaosClothPanelClick;
  MenuItemDesign.Add(MenuItemChaosClothPanel);

  MenuItemNaniteTessellation := TMenuItem.Create(MenuItemDesign);
  MenuItemNaniteTessellation.Caption := 'Nanite Adaptive Tessellation & Micro-Displacement Studio (FNaniteTessellation)...';
  MenuItemNaniteTessellation.OnClick := @MenuItemNaniteTessellationClick;
  MenuItemDesign.Add(MenuItemNaniteTessellation);

  MenuItemHeterogeneousVolumes := TMenuItem.Create(MenuItemDesign);
  MenuItemHeterogeneousVolumes.Caption := 'Local Fog Volumes & Sparse VDB Heterogeneous Volumes Studio (UHeterogeneousVolumeComponent)...';
  MenuItemHeterogeneousVolumes.OnClick := @MenuItemHeterogeneousVolumesClick;
  MenuItemDesign.Add(MenuItemHeterogeneousVolumes);

  MenuItemSkeletalDeformerMl := TMenuItem.Create(MenuItemDesign);
  MenuItemSkeletalDeformerMl.Caption := 'Optimus Deformer Graph & Neural Morph ML Deformer Studio (UMLDeformerAsset)...';
  MenuItemSkeletalDeformerMl.OnClick := @MenuItemSkeletalDeformerMlClick;
  MenuItemDesign.Add(MenuItemSkeletalDeformerMl);

  MenuItemNDisplayIcvfx := TMenuItem.Create(MenuItemDesign);
  MenuItemNDisplayIcvfx.Caption := 'nDisplay Curved LED Volume, Inner Frustum & OCIO Studio (ADisplayClusterRootActor)...';
  MenuItemNDisplayIcvfx.OnClick := @MenuItemNDisplayIcvfxClick;
  MenuItemDesign.Add(MenuItemNDisplayIcvfx);

  MenuItemDmxLightingConsole := TMenuItem.Create(MenuItemDesign);
  MenuItemDmxLightingConsole.Caption := 'DMX (sACN / Art-Net) Universe Patcher, Pixel Mapper & Truss Studio (UDMXLibrary)...';
  MenuItemDmxLightingConsole.OnClick := @MenuItemDmxLightingConsoleClick;
  MenuItemDesign.Add(MenuItemDmxLightingConsole);

  MenuItemZoneGraphSmartObjects := TMenuItem.Create(MenuItemDesign);
  MenuItemZoneGraphSmartObjects.Caption := 'ZoneGraph Pedestrian Bezier Lanes & MassSmartObject Slot Studio (AZoneShape)...';
  MenuItemZoneGraphSmartObjects.OnClick := @MenuItemZoneGraphSmartObjectsClick;
  MenuItemDesign.Add(MenuItemZoneGraphSmartObjects);

  MenuItemWorldPartition2dGrid := TMenuItem.Create(MenuItemDesign);
  MenuItemWorldPartition2dGrid.Caption := 'World Partition 2D Editor Map, Region Loader & Multi-Grid Studio (SWorldPartitionEditorGrid2D)...';
  MenuItemWorldPartition2dGrid.OnClick := @MenuItemWorldPartition2dGridClick;
  MenuItemDesign.Add(MenuItemWorldPartition2dGrid);

  MenuItemUnrealHordeUba := TMenuItem.Create(MenuItemDesign);
  MenuItemUnrealHordeUba.Caption := 'Horde BuildGraph DAG & Unreal Build Accelerator (UBA) Farm Studio (UbaVisualizer)...';
  MenuItemUnrealHordeUba.OnClick := @MenuItemUnrealHordeUbaClick;
  MenuItemDesign.Add(MenuItemUnrealHordeUba);

  MenuItemUsdStageLayer := TMenuItem.Create(MenuItemDesign);
  MenuItemUsdStageLayer.Caption := 'OpenUSD Stage LIVRPS Sublayer Composer, VariantSets & Payload Studio (AUsdStageActor)...';
  MenuItemUsdStageLayer.OnClick := @MenuItemUsdStageLayerClick;
  MenuItemDesign.Add(MenuItemUsdStageLayer);

  MenuItemComposurePlate := TMenuItem.Create(MenuItemDesign);
  MenuItemComposurePlate.Caption := 'Composure Real-Time Media Plate, Despill Chromakey & CG Holdout Studio (ACompositingElement)...';
  MenuItemComposurePlate.OnClick := @MenuItemComposurePlateClick;
  MenuItemDesign.Add(MenuItemComposurePlate);

  MenuItemMotionDesignCloner := TMenuItem.Create(MenuItemDesign);
  MenuItemMotionDesignCloner.Caption := 'Motion Design (Project Avalanche) 3D Cloner & Effector Studio (UCEClonerComponent)...';
  MenuItemMotionDesignCloner.OnClick := @MenuItemMotionDesignClonerClick;
  MenuItemDesign.Add(MenuItemMotionDesignCloner);

  MenuItemChaosModularVehicle := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosModularVehicle.Caption := 'Chaos Modular Vehicle & UClusterUnionComponent Mass-Inertia Studio...';
  MenuItemChaosModularVehicle.OnClick := @MenuItemChaosModularVehicleClick;
  MenuItemDesign.Add(MenuItemChaosModularVehicle);

  MenuItemWaterBuoyancyPontoons := TMenuItem.Create(MenuItemDesign);
  MenuItemWaterBuoyancyPontoons.Caption := 'Water Gerstner Ocean Spectrum & 4-Pontoon UBuoyancyComponent Studio...';
  MenuItemWaterBuoyancyPontoons.OnClick := @MenuItemWaterBuoyancyPontoonsClick;
  MenuItemDesign.Add(MenuItemWaterBuoyancyPontoons);

  MenuItemNiagaraFluidsGrid3d := TMenuItem.Create(MenuItemDesign);
  MenuItemNiagaraFluidsGrid3d.Caption := 'Niagara Fluids Grid3D Pressure-Jacobi Plume & FLIP Splash Tank Studio...';
  MenuItemNiagaraFluidsGrid3d.OnClick := @MenuItemNiagaraFluidsGrid3dClick;
  MenuItemDesign.Add(MenuItemNiagaraFluidsGrid3d);

  MenuItemMassAvoidanceLod := TMenuItem.Create(MenuItemDesign);
  MenuItemMassAvoidanceLod.Caption := 'MassAvoidance Predictive TTC Steering & 4-Bucket MassLOD Studio...';
  MenuItemMassAvoidanceLod.OnClick := @MenuItemMassAvoidanceLodClick;
  MenuItemDesign.Add(MenuItemMassAvoidanceLod);

  MenuItemMotionWarpingWindows := TMenuItem.Create(MenuItemDesign);
  MenuItemMotionWarpingWindows.Caption := 'Motion Warping Multi-Window SkewWarp Sync-Point Studio (UMotionWarpingComponent)...';
  MenuItemMotionWarpingWindows.OnClick := @MenuItemMotionWarpingWindowsClick;
  MenuItemDesign.Add(MenuItemMotionWarpingWindows);

  MenuItemWidgetReflectorSlate := TMenuItem.Create(MenuItemDesign);
  MenuItemWidgetReflectorSlate.Caption := 'Widget Reflector Hit-Test Picker & Slate Insights Paint Studio (SWidgetReflector)...';
  MenuItemWidgetReflectorSlate.OnClick := @MenuItemWidgetReflectorSlateClick;
  MenuItemDesign.Add(MenuItemWidgetReflectorSlate);

  MenuItemZenCookOnTheFly := TMenuItem.Create(MenuItemDesign);
  MenuItemZenCookOnTheFly.Caption := 'Zen Cook-On-The-Fly Live Target-Device Streamer Studio (ICookOnTheFlyNetworkServer)...';
  MenuItemZenCookOnTheFly.OnClick := @MenuItemZenCookOnTheFlyClick;
  MenuItemDesign.Add(MenuItemZenCookOnTheFly);

  MenuItemPathTracerReference := TMenuItem.Create(MenuItemDesign);
  MenuItemPathTracerReference.Caption := 'Reference Path Tracer Progressive MIS & OIDN Denoiser Studio (FPathTracingRenderer)...';
  MenuItemPathTracerReference.OnClick := @MenuItemPathTracerReferenceClick;
  MenuItemDesign.Add(MenuItemPathTracerReference);

  MenuItemLandscapeGrassWpo := TMenuItem.Create(MenuItemDesign);
  MenuItemLandscapeGrassWpo.Caption := 'ULandscapeGrassType Sub-Tiles & Nanite WPO Cutoff Studio (FLandscapeGrassMapsBuilder)...';
  MenuItemLandscapeGrassWpo.OnClick := @MenuItemLandscapeGrassWpoClick;
  MenuItemDesign.Add(MenuItemLandscapeGrassWpo);

  MenuItemRbfPoseDriver := TMenuItem.Create(MenuItemDesign);
  MenuItemRbfPoseDriver.Caption := 'UPoseAsset & RBF AnimNode_PoseDriver Corrective Morph Studio (FRBFParams)...';
  MenuItemRbfPoseDriver.OnClick := @MenuItemRbfPoseDriverClick;
  MenuItemDesign.Add(MenuItemRbfPoseDriver);

  MenuItemAudioInsightsModulation := TMenuItem.Create(MenuItemDesign);
  MenuItemAudioInsightsModulation.Caption := 'Audio Insights & Audio Modulation ControlBus Matrix Studio (USoundControlBusMix)...';
  MenuItemAudioInsightsModulation.OnClick := @MenuItemAudioInsightsModulationClick;
  MenuItemDesign.Add(MenuItemAudioInsightsModulation);

  MenuItemNavMeshInvokerPool := TMenuItem.Create(MenuItemDesign);
  MenuItemNavMeshInvokerPool.Caption := 'UNavigationInvokerComponent Tile Pool & FNavigationOctree Studio...';
  MenuItemNavMeshInvokerPool.OnClick := @MenuItemNavMeshInvokerPoolClick;
  MenuItemDesign.Add(MenuItemNavMeshInvokerPool);

  MenuItemDataValidationGate := TMenuItem.Create(MenuItemDesign);
  MenuItemDataValidationGate.Caption := 'Data Validation (UEditorValidatorBase) & Changelist Gate Studio...';
  MenuItemDataValidationGate.OnClick := @MenuItemDataValidationGateClick;
  MenuItemDesign.Add(MenuItemDataValidationGate);

  MenuItemPcgSubdivisionGrammar := TMenuItem.Create(MenuItemDesign);
  MenuItemPcgSubdivisionGrammar.Caption := 'PCG Subdivision Grammar Shape-Grammar Facade & Viaduct Studio (PCGGrammar)...';
  MenuItemPcgSubdivisionGrammar.OnClick := @MenuItemPcgSubdivisionGrammarClick;
  MenuItemDesign.Add(MenuItemPcgSubdivisionGrammar);

  MenuItemSequencerTimeWarpLayers := TMenuItem.Create(MenuItemDesign);
  MenuItemSequencerTimeWarpLayers.Caption := 'Sequencer Time Warp, Additive Anim Layers & 3D Motion Trail Studio...';
  MenuItemSequencerTimeWarpLayers.OnClick := @MenuItemSequencerTimeWarpLayersClick;
  MenuItemDesign.Add(MenuItemSequencerTimeWarpLayers);

  MenuItemLumenCardAtlas := TMenuItem.Create(MenuItemDesign);
  MenuItemLumenCardAtlas.Caption := 'Lumen OBB Mesh Cards & Surface Cache Coverage Studio (FLumenCardBuildData)...';
  MenuItemLumenCardAtlas.OnClick := @MenuItemLumenCardAtlasClick;
  MenuItemDesign.Add(MenuItemLumenCardAtlas);

  MenuItemMemoryInsightsLlm := TMenuItem.Create(MenuItemDesign);
  MenuItemMemoryInsightsLlm.Caption := 'Memory Insights A..B Leak Hunter & LLM Tag Budget Studio (FLowLevelMemTracker)...';
  MenuItemMemoryInsightsLlm.OnClick := @MenuItemMemoryInsightsLlmClick;
  MenuItemDesign.Add(MenuItemMemoryInsightsLlm);

  MenuItemSvtVirtualTexturePool := TMenuItem.Create(MenuItemDesign);
  MenuItemSvtVirtualTexturePool.Caption := 'Streaming Virtual Texturing (SVT) & UDIM Tile Pool Studio (UVirtualTexture2D)...';
  MenuItemSvtVirtualTexturePool.OnClick := @MenuItemSvtVirtualTexturePoolClick;
  MenuItemDesign.Add(MenuItemSvtVirtualTexturePool);

  MenuItemChaosCachePlayer := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosCachePlayer.Caption := 'Chaos Caching Record & Deterministic Scrub Studio (AChaosCacheManager)...';
  MenuItemChaosCachePlayer.OnClick := @MenuItemChaosCachePlayerClick;
  MenuItemDesign.Add(MenuItemChaosCachePlayer);

  MenuItemNaniteSkeletalSkinning := TMenuItem.Create(MenuItemDesign);
  MenuItemNaniteSkeletalSkinning.Caption := 'Nanite Skeletal Mesh & Bone-Cluster Skinning Studio (FNaniteSkinningSceneExtension)...';
  MenuItemNaniteSkeletalSkinning.OnClick := @MenuItemNaniteSkeletalSkinningClick;
  MenuItemDesign.Add(MenuItemNaniteSkeletalSkinning);

  MenuItemPsoPrecacheBundling := TMenuItem.Create(MenuItemDesign);
  MenuItemPsoPrecacheBundling.Caption := 'Automated PSO Precaching & .upipelinecache Hitch Eliminator Studio (FPSOPrecacheManager)...';
  MenuItemPsoPrecacheBundling.OnClick := @MenuItemPsoPrecacheBundlingClick;
  MenuItemDesign.Add(MenuItemPsoPrecacheBundling);

  MenuItemInstancedStructBag := TMenuItem.Create(MenuItemDesign);
  MenuItemInstancedStructBag.Caption := 'CoreUObject FInstancedStruct & FInstancedPropertyBag Studio (UPropertyBag)...';
  MenuItemInstancedStructBag.OnClick := @MenuItemInstancedStructBagClick;
  MenuItemDesign.Add(MenuItemInstancedStructBag);

  MenuItemModelingCageBaker := TMenuItem.Create(MenuItemDesign);
  MenuItemModelingCageBaker.Caption := 'Modeling Mode High-to-Low Cage Map Baker Studio (UBakeMeshAttributeMapsTool)...';
  MenuItemModelingCageBaker.OnClick := @MenuItemModelingCageBakerClick;
  MenuItemDesign.Add(MenuItemModelingCageBaker);

  MenuItemAnimNextSchedule := TMenuItem.Create(MenuItemDesign);
  MenuItemAnimNextSchedule.Caption := 'AnimNext Worker-Thread FDecorator Pose Schedule Studio (UAnimNextModule)...';
  MenuItemAnimNextSchedule.OnClick := @MenuItemAnimNextScheduleClick;
  MenuItemDesign.Add(MenuItemAnimNextSchedule);

  MenuItemColorCorrectRegions := TMenuItem.Create(MenuItemDesign);
  MenuItemColorCorrectRegions.Caption := 'Color Correct Regions 3D ASC-CDL & Kelvin Studio (AColorCorrectRegion)...';
  MenuItemColorCorrectRegions.OnClick := @MenuItemColorCorrectRegionsClick;
  MenuItemDesign.Add(MenuItemColorCorrectRegions);

  MenuItemElectraImgMediaExr := TMenuItem.Create(MenuItemDesign);
  MenuItemElectraImgMediaExr.Caption := 'Electra & ImgMedia Tiled OpenEXR Mip Streamer Studio (UImgMediaSource)...';
  MenuItemElectraImgMediaExr.OnClick := @MenuItemElectraImgMediaExrClick;
  MenuItemDesign.Add(MenuItemElectraImgMediaExr);

  MenuItemAssetAuditPakchunk := TMenuItem.Create(MenuItemDesign);
  MenuItemAssetAuditPakchunk.Caption := 'Asset Audit & UPrimaryAssetLabel Pakchunk Partitioner Studio (UAssetManager)...';
  MenuItemAssetAuditPakchunk.OnClick := @MenuItemAssetAuditPakchunkClick;
  MenuItemDesign.Add(MenuItemAssetAuditPakchunk);

  MenuItemDaySequenceVault := TMenuItem.Create(MenuItemDesign);
  MenuItemDaySequenceVault.Caption := 'Day Sequence & CelestialVault Ephemeris Studio (ADaySequenceActor)...';
  MenuItemDaySequenceVault.OnClick := @MenuItemDaySequenceVaultClick;
  MenuItemDesign.Add(MenuItemDaySequenceVault);

  MenuItemMetaHumanAnimatorSolve := TMenuItem.Create(MenuItemDesign);
  MenuItemMetaHumanAnimatorSolve.Caption := 'MetaHuman Animator Depth & Audio Speech2Face Studio (UMetaHumanPerformance)...';
  MenuItemMetaHumanAnimatorSolve.OnClick := @MenuItemMetaHumanAnimatorSolveClick;
  MenuItemDesign.Add(MenuItemMetaHumanAnimatorSolve);

  MenuItemTextureGraphBaker := TMenuItem.Create(MenuItemDesign);
  MenuItemTextureGraphBaker.Caption := 'Texture Graph Procedural Synthesis & ORM Packer Studio (UTextureGraph)...';
  MenuItemTextureGraphBaker.OnClick := @MenuItemTextureGraphBakerClick;
  MenuItemDesign.Add(MenuItemTextureGraphBaker);

  MenuItemRewindDebuggerTrace := TMenuItem.Create(MenuItemDesign);
  MenuItemRewindDebuggerTrace.Caption := 'Rewind Debugger Multi-Track Animation & PoseSearch Studio (SRewindDebugger)...';
  MenuItemRewindDebuggerTrace.OnClick := @MenuItemRewindDebuggerTraceClick;
  MenuItemDesign.Add(MenuItemRewindDebuggerTrace);

  MenuItemSwitchboardConcert := TMenuItem.Create(MenuItemDesign);
  MenuItemSwitchboardConcert.Caption := 'Switchboard & Multi-User ConcertSync Cluster Studio (SwitchboardListener)...';
  MenuItemSwitchboardConcert.OnClick := @MenuItemSwitchboardConcertClick;
  MenuItemDesign.Add(MenuItemSwitchboardConcert);

  MenuItemNetworkInsightsPushModel := TMenuItem.Create(MenuItemDesign);
  MenuItemNetworkInsightsPushModel.Caption := 'Network Insights & PushModel Bitstream Studio (FNetworkingInsightsModule)...';
  MenuItemNetworkInsightsPushModel.OnClick := @MenuItemNetworkInsightsPushModelClick;
  MenuItemDesign.Add(MenuItemNetworkInsightsPushModel);

  MenuItemPixelInspectorRdg := TMenuItem.Create(MenuItemDesign);
  MenuItemPixelInspectorRdg.Caption := 'Pixel Inspector & Render Resource Viewer RDG Studio (FPixelInspectorModule)...';
  MenuItemPixelInspectorRdg.OnClick := @MenuItemPixelInspectorRdgClick;
  MenuItemDesign.Add(MenuItemPixelInspectorRdg);

  MenuItemPcgGpuComputeHlsl := TMenuItem.Create(MenuItemDesign);
  MenuItemPcgGpuComputeHlsl.Caption := 'PCG GPU Compute & Custom HLSL Spawner Studio (UPCGCustomHLSLSettings)...';
  MenuItemPcgGpuComputeHlsl.OnClick := @MenuItemPcgGpuComputeHlslClick;
  MenuItemDesign.Add(MenuItemPcgGpuComputeHlsl);

  MenuItemMaterialAnalyzerVgpr := TMenuItem.Create(MenuItemDesign);
  MenuItemMaterialAnalyzerVgpr.Caption := 'Material Analyzer & Shader VGPR Wave Occupancy Studio (SMaterialAnalyzer)...';
  MenuItemMaterialAnalyzerVgpr.OnClick := @MenuItemMaterialAnalyzerVgprClick;
  MenuItemDesign.Add(MenuItemMaterialAnalyzerVgpr);

  MenuItemProjectLauncherDlc := TMenuItem.Create(MenuItemDesign);
  MenuItemProjectLauncherDlc.Caption := 'Project Launcher & DLC Release Matrix Studio (SProjectLauncher)...';
  MenuItemProjectLauncherDlc.OnClick := @MenuItemProjectLauncherDlcClick;
  MenuItemDesign.Add(MenuItemProjectLauncherDlc);

  MenuItemAnimationWarping := TMenuItem.Create(MenuItemDesign);
  MenuItemAnimationWarping.Caption := 'Animation Warping Orientation, Stride & Slope Studio (AnimationWarping)...';
  MenuItemAnimationWarping.OnClick := @MenuItemAnimationWarpingClick;
  MenuItemDesign.Add(MenuItemAnimationWarping);

  MenuItemSkeletalMergeAnimSharing := TMenuItem.Create(MenuItemDesign);
  MenuItemSkeletalMergeAnimSharing.Caption := 'Skeletal Merging & Animation Sharing Crowd Studio (UAnimationSharingManager)...';
  MenuItemSkeletalMergeAnimSharing.OnClick := @MenuItemSkeletalMergeAnimSharingClick;
  MenuItemDesign.Add(MenuItemSkeletalMergeAnimSharing);

  MenuItemSubstrateGlintLut := TMenuItem.Create(MenuItemDesign);
  MenuItemSubstrateGlintLut.Caption := 'Substrate Stochastic Glints & USpecularProfile LUT Studio (r.Substrate.Glints)...';
  MenuItemSubstrateGlintLut.OnClick := @MenuItemSubstrateGlintLutClick;
  MenuItemDesign.Add(MenuItemSubstrateGlintLut);

  MenuItemSparseVolumeTexVdb := TMenuItem.Create(MenuItemDesign);
  MenuItemSparseVolumeTexVdb.Caption := 'Sparse Volume Textures OpenVDB Page-Table Streamer Studio (UAnimatedSparseVolumeTexture)...';
  MenuItemSparseVolumeTexVdb.OnClick := @MenuItemSparseVolumeTexVdbClick;
  MenuItemDesign.Add(MenuItemSparseVolumeTexVdb);

  MenuItemChaosFleshMuscles := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosFleshMuscles.Caption := 'Chaos Flesh Muscle-Fiber Contraction & Bulge Studio (UFleshAsset)...';
  MenuItemChaosFleshMuscles.OnClick := @MenuItemChaosFleshMusclesClick;
  MenuItemDesign.Add(MenuItemChaosFleshMuscles);

  MenuItemAudioMotorSimRpm := TMenuItem.Create(MenuItemDesign);
  MenuItemAudioMotorSimRpm.Caption := 'AudioMotorSim & MetaSound 6-Speed RPM Synth Studio (UAudioMotorModelComponent)...';
  MenuItemAudioMotorSimRpm.OnClick := @MenuItemAudioMotorSimRpmClick;
  MenuItemDesign.Add(MenuItemAudioMotorSimRpm);

  MenuItemChaosNetworkedPhysics := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosNetworkedPhysics.Caption := 'Chaos Networked Physics & 120Hz Async Rewind Studio (UNetworkPhysicsComponent)...';
  MenuItemChaosNetworkedPhysics.OnClick := @MenuItemChaosNetworkedPhysicsClick;
  MenuItemDesign.Add(MenuItemChaosNetworkedPhysics);

  MenuItemCameraLensFileFiz := TMenuItem.Create(MenuItemDesign);
  MenuItemCameraLensFileFiz.Caption := 'Camera Calibration & ULensFile FIZ / Nodal Offset Studio (ULensFile)...';
  MenuItemCameraLensFileFiz.OnClick := @MenuItemCameraLensFileFizClick;
  MenuItemDesign.Add(MenuItemCameraLensFileFiz);

  MenuItemRigVmBytecodeOpt := TMenuItem.Create(MenuItemDesign);
  MenuItemRigVmBytecodeOpt.Caption := 'RigVM Bytecode & AST Lazy-Branch Optimizer Studio (URigVMCompiler)...';
  MenuItemRigVmBytecodeOpt.OnClick := @MenuItemRigVmBytecodeOptClick;
  MenuItemDesign.Add(MenuItemRigVmBytecodeOpt);

  MenuItemCsvProfilerPerfReport := TMenuItem.Create(MenuItemDesign);
  MenuItemCsvProfilerPerfReport.Caption := 'CSV Profiler & PerfReportTool Regression Gate Studio (FCsvProfiler)...';
  MenuItemCsvProfilerPerfReport.OnClick := @MenuItemCsvProfilerPerfReportClick;
  MenuItemDesign.Add(MenuItemCsvProfilerPerfReport);

  MenuItemTemporalSuperRes := TMenuItem.Create(MenuItemDesign);
  MenuItemTemporalSuperRes.Caption := 'Temporal Super Resolution (TSR 1080p -> 4K) Upscaler Studio (r.TSR)...';
  MenuItemTemporalSuperRes.OnClick := @MenuItemTemporalSuperResClick;
  MenuItemDesign.Add(MenuItemTemporalSuperRes);

  MenuItemFastGeoStreaming := TMenuItem.Create(MenuItemDesign);
  MenuItemFastGeoStreaming.Caption := 'FastGeo Actorless World Partition Streaming Studio (FFastGeoContainer)...';
  MenuItemFastGeoStreaming.OnClick := @MenuItemFastGeoStreamingClick;
  MenuItemDesign.Add(MenuItemFastGeoStreaming);

  MenuItemLumenHwrtHitLighting := TMenuItem.Create(MenuItemDesign);
  MenuItemLumenHwrtHitLighting.Caption := 'Lumen Hardware Ray Tracing Hit Lighting Studio (r.Lumen.HardwareRayTracing)...';
  MenuItemLumenHwrtHitLighting.OnClick := @MenuItemLumenHwrtHitLightingClick;
  MenuItemDesign.Add(MenuItemLumenHwrtHitLighting);

  MenuItemGasPredictionKey := TMenuItem.Create(MenuItemDesign);
  MenuItemGasPredictionKey.Caption := 'GAS FPredictionKey Speculative Activation & Rollback Studio (UAbilitySystemComponent)...';
  MenuItemGasPredictionKey.OnClick := @MenuItemGasPredictionKeyClick;
  MenuItemDesign.Add(MenuItemGasPredictionKey);

  MenuItemControlRigPhysics := TMenuItem.Create(MenuItemDesign);
  MenuItemControlRigPhysics.Caption := 'Control Rig Physics In-Rig World-Space RBAN Studio (URigPhysicsSolverComponent)...';
  MenuItemControlRigPhysics.OnClick := @MenuItemControlRigPhysicsClick;
  MenuItemDesign.Add(MenuItemControlRigPhysics);

  MenuItemCommonLoadingScreen := TMenuItem.Create(MenuItemDesign);
  MenuItemCommonLoadingScreen.Caption := 'CommonLoadingScreen & Slate Movie-Thread Holdout Studio (ULoadingScreenManager)...';
  MenuItemCommonLoadingScreen.OnClick := @MenuItemCommonLoadingScreenClick;
  MenuItemDesign.Add(MenuItemCommonLoadingScreen);

  MenuItemMassReplicationBubble := TMenuItem.Create(MenuItemDesign);
  MenuItemMassReplicationBubble.Caption := 'MassReplication Quantized Client Bubble Studio (AMassClientBubbleInfoBase)...';
  MenuItemMassReplicationBubble.OnClick := @MenuItemMassReplicationBubbleClick;
  MenuItemDesign.Add(MenuItemMassReplicationBubble);

  MenuItemDynamicMeshBvhSculpt := TMenuItem.Create(MenuItemDesign);
  MenuItemDynamicMeshBvhSculpt.Caption := 'GeometryCore FDynamicMesh3 & AABBTree Boolean Sculpt Studio (UDynamicMeshComponent)...';
  MenuItemDynamicMeshBvhSculpt.OnClick := @MenuItemDynamicMeshBvhSculptClick;
  MenuItemDesign.Add(MenuItemDynamicMeshBvhSculpt);

  MenuItemChaosVehicleAeroTherm := TMenuItem.Create(MenuItemDesign);
  MenuItemChaosVehicleAeroTherm.Caption := 'Chaos Vehicles Aerofoil Downforce, DRS & Tire Thermal Studio (FVehicleAerofoilConfig)...';
  MenuItemChaosVehicleAeroTherm.OnClick := @MenuItemChaosVehicleAeroThermClick;
  MenuItemDesign.Add(MenuItemChaosVehicleAeroTherm);

  MenuItemAutomationDriverSlate := TMenuItem.Create(MenuItemDesign);
  MenuItemAutomationDriverSlate.Caption := 'Automation Driver Slate UI Locator & WCAG Crawler Studio (IAutomationDriver)...';
  MenuItemAutomationDriverSlate.OnClick := @MenuItemAutomationDriverSlateClick;
  MenuItemDesign.Add(MenuItemAutomationDriverSlate);

  MenuItemMovieRenderGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemMovieRenderGraph.Caption := 'Movie Render Graph Layers & Cryptomatte EXR Studio (UMovieGraphConfig)...';
  MenuItemMovieRenderGraph.OnClick := @MenuItemMovieRenderGraphClick;
  MenuItemDesign.Add(MenuItemMovieRenderGraph);

  MenuItemLiveLinkHubRouter := TMenuItem.Create(MenuItemDesign);
  MenuItemLiveLinkHubRouter.Caption := 'Live Link Hub Timecode Subject Router Studio (FLiveLinkHubModule)...';
  MenuItemLiveLinkHubRouter.OnClick := @MenuItemLiveLinkHubRouterClick;
  MenuItemDesign.Add(MenuItemLiveLinkHubRouter);

  MenuItemCharacterTrajectoryPred := TMenuItem.Create(MenuItemDesign);
  MenuItemCharacterTrajectoryPred.Caption := 'Character Trajectory Past/Future Predictor Studio (UCharacterTrajectoryComponent)...';
  MenuItemCharacterTrajectoryPred.OnClick := @MenuItemCharacterTrajectoryPredClick;
  MenuItemDesign.Add(MenuItemCharacterTrajectoryPred);

  MenuItemMetaSoundBuilderGraph := TMenuItem.Create(MenuItemDesign);
  MenuItemMetaSoundBuilderGraph.Caption := 'MetaSound Builder Dynamic Graph & Page Preset Studio (UMetaSoundBuilderSubsystem)...';
  MenuItemMetaSoundBuilderGraph.OnClick := @MenuItemMetaSoundBuilderGraphClick;
  MenuItemDesign.Add(MenuItemMetaSoundBuilderGraph);

  MenuItemLandscapePatchStack := TMenuItem.Create(MenuItemDesign);
  MenuItemLandscapePatchStack.Caption := 'Landscape Patch Non-Destructive Blueprint Stack Studio (ULandscapePatchManager)...';
  MenuItemLandscapePatchStack.OnClick := @MenuItemLandscapePatchStackClick;
  MenuItemDesign.Add(MenuItemLandscapePatchStack);

  MenuItemNiagaraVectorVmSimd := TMenuItem.Create(MenuItemDesign);
  MenuItemNiagaraVectorVmSimd.Caption := 'Niagara VectorVM 4-Wide SIMD Optimizer Studio (FVectorVMOptimizeContext)...';
  MenuItemNiagaraVectorVmSimd.OnClick := @MenuItemNiagaraVectorVmSimdClick;
  MenuItemDesign.Add(MenuItemNiagaraVectorVmSimd);

  MenuItemEnhancedInputComboAudit := TMenuItem.Create(MenuItemDesign);
  MenuItemEnhancedInputComboAudit.Caption := 'Enhanced Input Combo & Keybind Conflict Auditor Studio (UInputTriggerCombo)...';
  MenuItemEnhancedInputComboAudit.OnClick := @MenuItemEnhancedInputComboAuditClick;
  MenuItemDesign.Add(MenuItemEnhancedInputComboAudit);

  MenuItemSlatePostBufferBlur := TMenuItem.Create(MenuItemDesign);
  MenuItemSlatePostBufferBlur.Caption := 'Slate PostBuffer Backbuffer Blur & UI Mask Studio (USlateFXSubsystem)...';
  MenuItemSlatePostBufferBlur.OnClick := @MenuItemSlatePostBufferBlurClick;
  MenuItemDesign.Add(MenuItemSlatePostBufferBlur);

  MenuItemTaskGraphSchedulerProf := TMenuItem.Create(MenuItemDesign);
  MenuItemTaskGraphSchedulerProf.Caption := 'TaskGraph & LowLevelTasks Critical-Path Profiler Studio (FScheduler)...';
  MenuItemTaskGraphSchedulerProf.OnClick := @MenuItemTaskGraphSchedulerProfClick;
  MenuItemDesign.Add(MenuItemTaskGraphSchedulerProf);

  MenuItemIoStoreOnDemandHttp := TMenuItem.Create(MenuItemDesign);
  MenuItemIoStoreOnDemandHttp.Caption := 'IoStore On-Demand HTTP Chunk Streamer Studio (UIoStoreOnDemandSubsystem)...';
  MenuItemIoStoreOnDemandHttp.OnClick := @MenuItemIoStoreOnDemandHttpClick;
  MenuItemDesign.Add(MenuItemIoStoreOnDemandHttp);

  MenuItemProjectOptions := TMenuItem.Create(MenuItemFile);
  MenuItemProjectOptions.Caption := 'Project Options (CastleEngineManifest.xml)...';
  MenuItemProjectOptions.OnClick := @MenuItemProjectOptionsClick;
  MenuItemFile.Insert(0, MenuItemProjectOptions);
  MiSep := TMenuItem.Create(MenuItemFile);
  MiSep.Caption := '-';
  MenuItemFile.Insert(1, MiSep);
  BuildComponentsMenu(
    MenuItemDesignNewUserInterfaceCustomRoot,
    MenuItemDesignNewTransformCustomRoot,
    nil,
    MenuItemDesignNewNonVisualCustomRoot,
    @MenuItemDesignNewCustomRootClick);
  BuildComponentsMenu(
    MenuItemDesignAddUserInterface,
    MenuItemDesignAddTransform,
    MenuItemDesignAddBehavior,
    MenuItemDesignAddNonVisual,
    @MenuItemAddComponentClick);
  CreateShellViews;
  CreateComponentsPaletteTab;
  BuildPlatformsMenu;
  BuildPackageFormatsMenu;
  ApplicationProperties.OnWarning.Add(@WarningNotification);
  OnActivate := @ApplicationProperties1Activate;
  ProjectViews := TProjectViewList.Create;
  if Docking then
  begin
    // Create dockable forms
    //  DockMaster.DockSitesCanBeMinimized := True;
    if UnrealStarshipThemeEnabled then
      RegisterUnrealAnchorDockHeaderStyle;
    DockMaster.MakeDockSite(Self, [akBottom], admrpNone);
    DesignForm := TForm.CreateNew(nil);
    DesignForm.Name := 'DesignForm';
    DesignForm.Caption := 'Viewport';
    DesignForm.DesignTimePPI := DesignTimePPI;
    DesignForm.OnActivate := @ApplicationProperties1Activate;
    DesignHierarchyForm := TForm.CreateNew(nil);
    DesignHierarchyForm.Name := 'DesignHierarchyForm';
    DesignHierarchyForm.Caption := 'Outliner';
    { We need to set the DesignTimePPI on new forms,
      otherwise when user has system-wide font scaling 125% then the layout
      from the initial LoadDockLayout call is not correct (and only calling
      later "Restore Default Docking Layout" helps). }
    DesignHierarchyForm.DesignTimePPI := DesignTimePPI;
    DesignHierarchyForm.OnActivate := @ApplicationProperties1Activate;
    DesignPropertiesForm := TForm.CreateNew(nil);
    DesignPropertiesForm.Name := 'DesignPropertiesForm';
    DesignPropertiesForm.Caption := 'Details';
    DesignPropertiesForm.DesignTimePPI := DesignTimePPI;
    DesignPropertiesForm.OnActivate := @ApplicationProperties1Activate;
    DesignExplorerForm := TForm.CreateNew(nil);
    DesignExplorerForm.Name := 'DesignExplorerForm';
    DesignExplorerForm.Caption := 'Content Browser';
    DesignExplorerForm.DesignTimePPI := DesignTimePPI;
    DesignExplorerForm.OnActivate := @ApplicationProperties1Activate;
    DesignFilesForm := TForm.CreateNew(nil);
    DesignFilesForm.Name := 'DesignFilesForm';
    DesignFilesForm.Caption := 'Content Drawer';
    DesignFilesForm.DesignTimePPI := DesignTimePPI;
    DesignFilesForm.OnActivate := @ApplicationProperties1Activate;
    DesignOutputForm := TForm.CreateNew(nil);
    DesignOutputForm.Name := 'DesignOutputForm';
    DesignOutputForm.Caption := 'Output Log';
    DesignOutputForm.DesignTimePPI := DesignTimePPI;
    DesignOutputForm.OnActivate := @ApplicationProperties1Activate;
    DesignWarningsForm := TForm.CreateNew(nil);
    DesignWarningsForm.Name := 'DesignWarningsForm';
    DesignWarningsForm.Caption := 'Message Log';
    DesignWarningsForm.DesignTimePPI := DesignTimePPI;
    DesignWarningsForm.OnActivate := @ApplicationProperties1Activate;
    DockMaster.MakeDockable(DesignForm, true, true);
    DockMaster.MakeDockable(DesignHierarchyForm, true, true);
    DockMaster.MakeDockable(DesignPropertiesForm, true, true);
    DockMaster.MakeDockable(DesignExplorerForm, true, true);
    DockMaster.MakeDockable(DesignFilesForm, true, true);
    DockMaster.MakeDockable(DesignOutputForm, true, true);
    DockMaster.MakeDockable(DesignWarningsForm, true, true);

    PageControlBottom.Parent := DesignExplorerForm;
    PageControlBottom.Align := alClient;
    PanelFilesContainer.Parent := DesignFilesForm;
    ShellTreeView1.Align := alClient;
    PanelFilesContainer.Align := alClient;
    ListOutput.Parent := DesignOutputForm;
    ListWarnings.Parent := DesignWarningsForm;
    PanelWarnings.Parent := DesignWarningsForm;
    // Hide splitters, as they aren't needed anymore since we use docked forms
    Splitter2.Visible := false;
    SplitterBetweenFiles.Visible := false;
    // Hide bottom tab's header
    PageControlBottom.ShowTabs := false;

    LoadDockLayout;
  end;
  WantedDocking := Docking;
  MenuItemEnableDisableDocking.Checked := Docking;
  MenuItemUIRestoreDefaultDockSettings.Enabled := Docking;
  MenuItemUIDesign.Enabled := Docking;
  MenuItemUIExplorer.Enabled := Docking;
  MenuItemUIHierarchy.Enabled := Docking;
  MenuItemUIProperties.Enabled := Docking;
  MenuItemUIFiles.Enabled := Docking;
  MenuItemUIOutput.Enabled := Docking;
  MenuItemUIWarnings.Enabled := Docking;

  if UnrealStarshipThemeEnabled then
  begin
    TabFiles.Caption := 'Content Drawer';
    TabOutput.Caption := 'Output Log';
    if Screen.Width >= 1440 then
    begin
      Position := poDesigned;
      Left := 0;
      Top := 0;
      Width := Screen.Width;
      Height := Screen.Height;
    end;
    ApplyUnrealThemeToControlTree(Self, True);
    if Docking then
    begin
      ApplyUnrealThemeToControlTree(DesignForm, True);
      ApplyUnrealThemeToControlTree(DesignHierarchyForm, True);
      ApplyUnrealThemeToControlTree(DesignPropertiesForm, True);
      ApplyUnrealThemeToControlTree(DesignExplorerForm, True);
      ApplyUnrealThemeToControlTree(DesignFilesForm, True);
      ApplyUnrealThemeToControlTree(DesignOutputForm, True);
      ApplyUnrealThemeToControlTree(DesignWarningsForm, True);
      ApplyUnrealThemeToDockSites;
    end;
  end;
end;

procedure TProjectForm.FormDestroy(Sender: TObject);
begin
  UserConfig.SetValue('ProjectForm_Docking', WantedDocking);
  FormHide(Self); //to save config properly
  ApplicationProperties.OnWarning.Remove(@WarningNotification);
  FreeProcess;
  FreeAndNil(FWasmPreviewServer);
  FreeAndNil(FMcpBridge);
  FreeAndNil(OutputList);
  FreeAndNil(Manifest);
  FreeAndNil(DesignForm);
  FreeAndNil(DesignHierarchyForm);
  FreeAndNil(DesignPropertiesForm);
  FreeAndNil(DesignExplorerForm);
  FreeAndNil(DesignFilesForm);
  FreeAndNil(DesignOutputForm);
  FreeAndNil(DesignWarningsForm);
  FreeAndNil(PlatformsInfo);
  FreeAndNil(ProjectViews);
  FreeAndNil(Design);

  { It is important to reset ApplicationDataOverride
    *after* FreeAndNil(Design), which in turn freed components like
    TCastleScene that possibly interacted with FileMonitor.

    That's because TCastleScene doing FileMonitor.Watch of
    e.g. "castle-data:/soldier.gltf" with one ApplicationDataOverride value,
    and then doing Unwatch on the same "castle-data:/soldier.gltf"
    but *after* ApplicationDataOverride changed,
    is effectively talking about 2 different files.

    And FileMonitor detects it, as it remembers "final" URLs,
    with castle-data resolved (and that's good).

    Testcase: Open 3D FPS game template (it has 4 soldiers),
    open play view,
    close the editor with Alt + F4.
    There should be no warnings that we "cannot unwatch .../soldier.gltf" }
  ApplicationDataOverride := '';
end;

procedure TProjectForm.DesignObserverFreeNotification(const Sender: TFreeNotificationObserver);
begin
  // set property to nil when the referenced component is freed
  Design := nil;
end;

procedure TProjectForm.FormHide(Sender: TObject);

  function WindowStateToStr(const AWindowState: TWindowState): String;
  begin
    case AWindowState of
      wsNormal: Result := 'wsNormal';
      wsMinimized: Result := 'wsMinimized';
      wsMaximized: Result := 'wsMaximized';
      wsFullScreen: Result := 'wsFullScreen';
    end;
  end;

begin
  if not Docking then
  begin
    UserConfig.SetValue('ProjectForm_Saved', true);
    UserConfig.SetValue('ProjectForm_Width', Width);
    UserConfig.SetValue('ProjectForm_Height', Height);
    UserConfig.SetValue('ProjectForm_Left', Left);
    UserConfig.SetValue('ProjectForm_Top', Top);
    UserConfig.SetValue('ProjectForm_WindowState', WindowStateToStr(WindowState));
    UserConfig.SetValue('ProjectForm_PageControlBottom.Height', PageControlBottom.Height);
    if Design <> nil then
    begin
      UserConfig.SetValue('ProjectForm_DesignSaved', true);
      UserConfig.SetValue('ProjectForm_Design.PanelRight.Width', Design.PanelRight.Width);
      UserConfig.SetValue('ProjectForm_Design.PanelLeft.Width', Design.PanelLeft.Width);
    end;
    UserConfig.Save;
  end;
end;

procedure TProjectForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { UE 5.5 Ctrl+Space Content Drawer shortcut }
  if (Key = VK_SPACE) and (Shift = [ssCtrl]) then
  begin
    if Docking then
      MenuItemUIFilesClick(nil)
    else
      PageControlBottom.ActivePage := TabFiles;
    Key := 0;
    Exit;
  end;
  { See CastleLclEditHack for an expanation of this hack. }
  ProcessKeyToPerformEdit(ActiveControl, Key, Shift);
end;

procedure TProjectForm.FormShow(Sender: TObject);

  function StrToWindowState(const AWindowStateStr: String): TWindowState;
  begin
    case AWindowStateStr of
      'wsNormal': Result := wsNormal;
      'wsMaximized': Result := wsMaximized;
      else
        Result := wsNormal; //treat wsMinimized and any other value as wsNormal
    end;
  end;

var
  NewWidth, NewHeight, NewLeft, NewTop, NewControlHeight: Integer;
  NewWindowState: TWindowState;
begin
  if (not Docking) and UserConfig.GetValue('ProjectForm_Saved', false) then
  begin
    NewWidth := UserConfig.GetValue('ProjectForm_Width', -MaxInt);
    NewHeight := UserConfig.GetValue('ProjectForm_Height', -MaxInt);
    NewLeft := UserConfig.GetValue('ProjectForm_Left', -MaxInt);
    NewTop := UserConfig.GetValue('ProjectForm_Top', -MaxInt);
    NewControlHeight := UserConfig.GetValue('ProjectForm_PageControlBottom.Height', -MaxInt);
    NewWindowState := StrToWindowState(UserConfig.GetValue('ProjectForm_WindowState', 'wsNormal'));

    { Apply new values.
      Note that we don't apply position/size values when NewWindowState <> wsMaximized,
      as on Windows this causes form to flicker when it appears (initially with invalid sizes
      inside a maximized form). }
    case NewWindowState of
      wsNormal:
        begin
          WindowState := NewWindowState;
          if (NewWidth + NewLeft <= Screen.Width + 32) and (NewWidth > 128) and
             (NewHeight + NewTop <= Screen.Height + 32) and (NewHeight > 128) and
             (NewControlHeight < NewHeight) and (NewControlHeight >= 0) and
             (NewLeft > -32) and (NewTop > -32) then
          begin
            Width := NewWidth;
            Height := NewHeight;
            Left := NewLeft;
            Top := NewTop;
            PageControlBottom.Height := NewControlHeight;
          end;
        end;
      wsMaximized:
        begin
          WindowState := NewWindowState;
          { We use NewControlHeight, just like with wsNormal, but with a different condition. }
          if (NewControlHeight <= Screen.Height - 32) and (NewControlHeight >= 0) then
          begin
            PageControlBottom.Height := NewControlHeight;
          end;
        end;
      else ; // do not restore other state, like wsMinimized
    end;
  end;
  if UnrealStarshipThemeEnabled and Docking then
    ApplyUnrealThemeToDockSites;
end;

procedure TProjectForm.ListOpenExistingViewDblClick(Sender: TObject);
var
  DesignUrl: String;
begin
  if ListOpenExistingView.ItemIndex <> -1 then
  begin
    DesignUrl := ProjectViews[ListOpenExistingView.ItemIndex].Url;
    ProposeOpenDesign(DesignUrl);
  end;
end;

procedure TProjectForm.ListOutputDblClick(Sender: TObject);

  { For a filename in output, return absolute filename or raise exception. }
  function FilenameFromOutput(const S: String): String;
  var
    Test: String;
    CgeFileInfo: TFileInfo;
  begin
    // absolute filename
    if IsPathAbsolute(S) then
      Exit(S);

    // filename relative to project root
    Test := CombinePaths(ProjectPath, S);
    if FileExists(Test) then
      Exit(Test);

    // filename that has to be found on search paths
    if CharsPos(AllowDirectorySeparators, S) = 0 then
    begin
      Test := Manifest.SearchPascalFile(S);
      if Test <> '' then
         Exit(Test);
    end;

    // filename in CGE sources
    if (CastleEnginePath <> '') and
       FindFirstFile(CastleEnginePath, S, false, [ffRecursive], CgeFileInfo) then
      Exit(CgeFileInfo.AbsoluteName);

    raise Exception.CreateFmt('Cannot find Pascal filename "%s"', [S]);
  end;

var
  R: TRegExpr;
  Line: String;
begin
  // jump to source code line in case of error message, or expand/collapse multiline log section

  if ListOutput.ItemIndex = -1 then
    Exit;
  if (OutputList <> nil) and OutputList.ToggleExpandItem(ListOutput.ItemIndex) then
    Exit;
  Line := TrimLeft(ListOutput.Items[ListOutput.ItemIndex]);

  R := TRegExpr.Create;
  try
    R.Expression := '^([^()]+)\(([\d]+),([\d]+)\) (Error|Fatal|Warning|Note):';

    if R.Exec(Line) then
    begin
      OpenPascal(FilenameFromOutput(R.Match[1]), StrToInt(R.Match[2]), StrToInt(R.Match[3]));
      Exit;
    end;

    R.Expression := '^([^()]+)\(([\d]+)\) (Error|Fatal|Warning|Note):';
    if R.Exec(Line) then
    begin
      OpenPascal(FilenameFromOutput(R.Match[1]), StrToInt(R.Match[2]));
      Exit;
    end;

    R.Expression := '^Compiling ([^()]+)';
    if R.Exec(Line) then
    begin
      OpenPascal(FilenameFromOutput(R.Match[1]));
      Exit;
    end;
  finally
    FreeAndNil(R);
  end;
end;

procedure TProjectForm.MenuItemCacheCleanClick(Sender: TObject);
begin
  BuildToolCall(['cache-clean']);
end;

procedure TProjectForm.MenuItemCacheClick(Sender: TObject);
begin
  BuildToolCall(['cache']);
end;

procedure TProjectForm.MenuItemDesignNewNonVisualClick(Sender: TObject);
begin
  if not IsCreatingNewDesignAvailable then
    Exit;

  if ProposeSaveDesign then
    NewDesign(TCastleComponent, nil);
end;

procedure TProjectForm.MenuItemEnableDisableDockingClick(Sender: TObject);
begin
  InfoBox('Please close the project window and open it again to activate / deactivate the Docking Layout.');
  WantedDocking := not WantedDocking;
  MenuItemEnableDisableDocking.Checked := WantedDocking;
end;

procedure TProjectForm.MenuItemInstallClick(Sender: TObject);
begin
  BuildToolCall(['install']);
end;

procedure TProjectForm.MenuItemNewDirectoryClick(Sender: TObject);
var
  NewDir, FullNewDir: String;
begin
  if InputQuery('New Directory', 'Create a new directory:', NewDir) then
  begin
    FullNewDir := InclPathDelim(ShellListView1.Root) + NewDir;
    if not CreateDir(FullNewDir) then
      raise Exception.CreateFmt('Creating new directory "%s" failed', [FullNewDir]);
    RefreshFiles(rfEverythingInCurrentDir);
    // Select newly added dir
    ShellListView1.SelectedFileNameInRoot := NewDir;
  end;
end;

procedure TProjectForm.MenuItemRenameClick(Sender: TObject);
begin
  Design.RenameSelectedItem;
end;

procedure TProjectForm.MenuItemShellTreeRefreshClick(Sender: TObject);
begin
  RefreshFiles(rfEverything);
end;

procedure TProjectForm.MenuItemUIDesignClick(Sender: TObject);
begin
  DockMaster.MakeDockable(DesignForm, True, True);
end;

procedure TProjectForm.MenuItemUIExplorerClick(Sender: TObject);
begin
  DockMaster.MakeDockable(DesignExplorerForm, True, True);
end;

procedure TProjectForm.MenuItemUIFilesClick(Sender: TObject);
begin
  if Docking then
    DockMaster.MakeDockable(DesignFilesForm, True, True)
  else
  begin
    SetEnabledVisible(PageControlBottom, true);
    PageControlBottom.ActivePage := TabFiles;
  end;
end;

procedure TProjectForm.MenuItemUIHierarchyClick(Sender: TObject);
begin
  DockMaster.MakeDockable(DesignHierarchyForm, True, True);
end;

procedure TProjectForm.MenuItemUIOutputClick(Sender: TObject);
begin
  if Docking then
    DockMaster.MakeDockable(DesignOutputForm, True, True)
  else
  begin
    SetEnabledVisible(PageControlBottom, true);
    PageControlBottom.ActivePage := TabOutput;
  end;
end;

procedure TProjectForm.MenuItemUIPropertiesClick(Sender: TObject);
begin
  DockMaster.MakeDockable(DesignPropertiesForm, True, True);
end;

procedure TProjectForm.MenuItemUIRestoreDefaultDockSettingsClick(Sender: TObject
  );
var
  DockLayoutUrl: String;
begin
  { Simply remove the dock ui config file in order to restore default settings }
  DockLayoutUrl := 'castle-config:/' + DockLayoutFileName;
  if UriFileExists(DockLayoutUrl) then
    CheckDeleteFile(UriToFilenameSafe(DockLayoutUrl));
  LoadDockLayout;
end;

procedure TProjectForm.MenuItemUIWarningsClick(Sender: TObject);
begin
  DockMaster.MakeDockable(DesignWarningsForm, True, True);
end;

procedure TProjectForm.UpdateRenameItem(Sender: TObject);
begin
  if (Design <> nil) and Design.RenameSelectedPossible then
    MenuItemRename.Enabled := true
  else
    MenuItemRename.Enabled := false;
end;

procedure TProjectForm.UpdateUndo(Sender: TObject);
begin
  { It is important to disable these actions, as e.g. calling
    TUndoSystem.Undo when IsUndoPossible=false will result in an exception.
    Testcase: right after loading the design, undo should not be possible,
    Ctrl+Z should do nothing. }
  if Design <> nil then
  begin
    MenuItemUndo.Enabled := Design.UndoSystem.IsUndoPossible;
    MenuItemUndo.Caption := Design.UndoSystem.UndoComment;
    MenuItemRedo.Enabled := Design.UndoSystem.IsRedoPossible;
    MenuItemRedo.Caption := Design.UndoSystem.RedoComment;
  end else
  begin
    MenuItemUndo.Enabled := false;
    MenuItemRedo.Enabled := false;
  end;
end;

procedure TProjectForm.MenuItemRedoClick(Sender: TObject);
begin
  Design.PerformRedo;
end;

procedure TProjectForm.MenuItemUndoClick(Sender: TObject);
begin
  Design.PerformUndo;
end;

procedure TProjectForm.MenuItemDeleteFileClick(Sender: TObject);
var
  SelectedFileName: String;
begin
  if ShellListView1.Selected <> nil then
  begin
    SelectedFileName := ShellListView1.GetPathFromItem(ShellListView1.Selected);
    if DirectoryExists(SelectedFileName) then
    begin
      if MessageDlg('Delete Directory', 'Delete directory "' + SelectedFileName + '"?',
        mtConfirmation, mbYesNo, 0) = mrYes then
      begin
        RemoveNonEmptyDir(SelectedFileName);
        RefreshFiles(rfEverythingInCurrentDir);
      end;
    end else
    begin
      if MessageDlg('Delete File', 'Delete file "' + SelectedFileName + '"?',
        mtConfirmation, mbYesNo, 0) = mrYes then
      begin
        CheckDeleteFile(SelectedFileName);
        RefreshFiles(rfFilesInCurrentDir);
      end;
    end;
  end;
end;

procedure TProjectForm.MenuItemOpenDefaultClick(Sender: TObject);
begin
  ShellListViewDoubleClick(ShellListView1);
end;

procedure TProjectForm.MenuItemOpenDirFromFileClick(Sender: TObject);
begin
  OpenDocument(ShellListView1.Root);
end;

procedure TProjectForm.MenuItemPreferencesClick(Sender: TObject);
begin
  PreferencesForm.ShowModal;
end;

procedure TProjectForm.MenuItemAutoGenerateCleanClick(Sender: TObject);
begin
  BuildToolCall(['auto-generate-clean']);
end;

procedure TProjectForm.MenuItemCleanClick(Sender: TObject);
begin
  BuildToolCall(['clean']);
end;

procedure TProjectForm.MenuItemCompileClick(Sender: TObject);
begin
  BuildToolCall(['compile']);
end;

procedure TProjectForm.MenuItemCompileRunClick(Sender: TObject);
begin
  if ProposeSaveDesign then
  begin
    RunningApplication := true;
    SoundEngineSetVolume;
    if PlatformsInfo[CurrentPlatformInfo].Target = targetAndroid then
      BuildToolCall(['package', 'install', 'run'])
    else
      BuildToolCall(['compile', 'run']);
  end;
end;

procedure TProjectForm.ActionCopyComponentExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.CopyComponent;
end;

procedure TProjectForm.MenuItemDesignCloseClick(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise

  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to close design.');
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    UserConfig.SetValue('ProjectForm_Design.PanelRight.Width', Design.PanelRight.Width);
    UserConfig.SetValue('ProjectForm_Design.PanelLeft.Width', Design.PanelLeft.Width);
    UserConfig.SetValue('ProjectForm_DesignSaved', true);
    if ProjectName <> '' then
      UserConfig.SetValue('ProjectForm_LastDesignUrl_' + ProjectName, '');
    UserConfig.Save;
    FreeAndNil(Design);
    DesignExistenceChanged;
  end;
end;

procedure TProjectForm.ActionDeleteComponentExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.DeleteComponent;
end;

procedure TProjectForm.ActionDuplicateComponentExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.DuplicateComponent;
end;

procedure TProjectForm.MenuItemManualClick(Sender: TObject);
begin
  OpenUrl('https://castle-engine.io/manual');
end;

procedure TProjectForm.MenuItemModeDebugClick(Sender: TObject);
begin
  BuildMode := bmDebug;
  MenuItemModeDebug.Checked := true;
end;

procedure TProjectForm.ListOpenExistingViewRefresh;
var
  ListItem: TListItem;
  MaskSearched: String;
  View: TProjectView;
  ColIdx, ActiveSortCol: Integer;
begin
  ProjectViews.ScanProject(ProjectPathUrl, Manifest.ProposedUnitPrefix, MaskSearched);

  // update LabelOpenExistingView to show mask used for views
  LabelOpenExistingView.Caption := 'Open Existing View (' + MaskSearched + ') :';

  { Synchronize column SortIndicator with ListOpenExistingView.SortColumn
    (defaulting to column 0 "Name" ascending when SortColumn < 0). }
  ActiveSortCol := ListOpenExistingView.SortColumn;
  if ActiveSortCol < 0 then
    ActiveSortCol := 0;
  for ColIdx := 0 to ListOpenExistingView.Columns.Count - 1 do
    if ColIdx = ActiveSortCol then
    begin
      if ListOpenExistingView.SortDirection = sdDescending then
        ListOpenExistingView.Columns[ColIdx].SortIndicator := siDescending
      else
        ListOpenExistingView.Columns[ColIdx].SortIndicator := siAscending;
    end else
      ListOpenExistingView.Columns[ColIdx].SortIndicator := siNone;

  { copy ProjectViews contents -> ListOpenExistingView GUI contents }
  ListOpenExistingView.Items.Clear;
  for View in ProjectViews do
  begin
    ListItem := ListOpenExistingView.Items.Add;
    ListItem.Caption := View.Name;
    ListItem.SubItems.Append(View.Path);
    ListItem.SubItems.Append(View.LastModified);
  end;
end;

procedure TProjectForm.DesignExistenceChanged;
var
  NewPanelRightWidth, NewPanelLeftWidth: Integer;
begin
  MenuItemSaveAsDesign.Enabled := Design <> nil;
  MenuItemSaveDesign.Enabled := Design <> nil;
  MenuItemDesignClose.Enabled := Design <> nil;
  if MenuItemDesignSandboxesDiff <> nil then
    MenuItemDesignSandboxesDiff.Enabled := Design <> nil;
  if MenuItemTerrainBrushMode <> nil then
    MenuItemTerrainBrushMode.Enabled := Design <> nil;
  if MenuItemScatterBrushMode <> nil then
    MenuItemScatterBrushMode.Enabled := Design <> nil;
  if MenuItemPinScatterInstances <> nil then
    MenuItemPinScatterInstances.Enabled := Design <> nil;
  if MenuItemNprShaderStudio <> nil then
    MenuItemNprShaderStudio.Enabled := Design <> nil;
  if MenuItemLightBudgetOverlay <> nil then
    MenuItemLightBudgetOverlay.Enabled := Design <> nil;
  if MenuItemReviewPins <> nil then
    MenuItemReviewPins.Enabled := Design <> nil;
  if MenuItemDrop3DReviewPin <> nil then
    MenuItemDrop3DReviewPin.Enabled := Design <> nil;
  if MenuItemPrefabOverrides <> nil then
    MenuItemPrefabOverrides.Enabled := Design <> nil;
  if MenuItemWorldMinimap <> nil then
    MenuItemWorldMinimap.Enabled := Design <> nil;
  if MenuItemSequencer <> nil then
    MenuItemSequencer.Enabled := Design <> nil;
  if MenuItemStateGraph <> nil then
    MenuItemStateGraph.Enabled := Design <> nil;
  if MenuItemParticleStudio <> nil then
    MenuItemParticleStudio.Enabled := Design <> nil;
  if MenuItemNavNetwork <> nil then
    MenuItemNavNetwork.Enabled := Design <> nil;
  if MenuItemAudioMixer <> nil then
    MenuItemAudioMixer.Enabled := Design <> nil;
  if MenuItemAssetGraph <> nil then
    MenuItemAssetGraph.Enabled := (Design <> nil) or (ProjectPath <> '');
  if MenuItemPostProcess <> nil then
    MenuItemPostProcess.Enabled := Design <> nil;
  if MenuItemLocalization <> nil then
    MenuItemLocalization.Enabled := Design <> nil;
  if MenuItemResponsiveSim <> nil then
    MenuItemResponsiveSim.Enabled := Design <> nil;
  if MenuItemVariantManager <> nil then
    MenuItemVariantManager.Enabled := Design <> nil;
  if MenuItemSplineStudio <> nil then
    MenuItemSplineStudio.Enabled := Design <> nil;
  if MenuItemDecalStudio <> nil then
    MenuItemDecalStudio.Enabled := Design <> nil;
  if MenuItemTimeOfDayStudio <> nil then
    MenuItemTimeOfDayStudio.Enabled := Design <> nil;
  if MenuItemDataTableStudio <> nil then
    MenuItemDataTableStudio.Enabled := Design <> nil;
  if MenuItemModularSnap <> nil then
    MenuItemModularSnap.Enabled := Design <> nil;
  if MenuItemDialogueQuest <> nil then
    MenuItemDialogueQuest.Enabled := Design <> nil;
  if MenuItemFoliageBiome <> nil then
    MenuItemFoliageBiome.Enabled := Design <> nil;
  if MenuItemIkRig <> nil then
    MenuItemIkRig.Enabled := Design <> nil;
  if MenuItemDestructible <> nil then
    MenuItemDestructible.Enabled := Design <> nil;
  if MenuItemFrameProfiler <> nil then
    MenuItemFrameProfiler.Enabled := Design <> nil;
  if MenuItemMaterialGraph <> nil then
    MenuItemMaterialGraph.Enabled := Design <> nil;
  if MenuItemWaterStudio <> nil then
    MenuItemWaterStudio.Enabled := Design <> nil;
  if MenuItemCsgStudio <> nil then
    MenuItemCsgStudio.Enabled := Design <> nil;
  if MenuItemAbilityStudio <> nil then
    MenuItemAbilityStudio.Enabled := Design <> nil;
  if MenuItemInputStudio <> nil then
    MenuItemInputStudio.Enabled := Design <> nil;
  if MenuItemVirtualCamera <> nil then
    MenuItemVirtualCamera.Enabled := Design <> nil;
  if MenuItemClothStudio <> nil then
    MenuItemClothStudio.Enabled := Design <> nil;
  if MenuItemUtilityAi <> nil then
    MenuItemUtilityAi.Enabled := Design <> nil;
  if MenuItemSaveReplay <> nil then
    MenuItemSaveReplay.Enabled := Design <> nil;
  if MenuItemStudioHub <> nil then
    MenuItemStudioHub.Enabled := Design <> nil;
  MenuItemDesignAddTransform.Enabled := Design <> nil;
  MenuItemDesignAddUserInterface.Enabled := Design <> nil;
  MenuItemDesignAddBehavior.Enabled := Design <> nil;
  MenuItemDesignAddNonVisual.Enabled := Design <> nil;
  ActionComponentDelete.Enabled := Design <> nil;
  ActionComponentCopy.Enabled := Design <> nil;
  ActionComponentPaste.Enabled := Design <> nil;
  ActionComponentCut.Enabled := Design <> nil;
  ActionComponentDuplicate.Enabled := Design <> nil;
  ActionComponentDuplicateLinked.Enabled := Design <> nil;
  ActionComponentSaveSelected.Enabled := Design <> nil;
  ActionEditAssociatedUnit.Enabled := Design <> nil;
  ActionFocusDesign.Enabled := Design <> nil;
  ActionModeInteract.Enabled := Design <> nil;
  ActionModeSelect.Enabled := Design <> nil;
  ActionModeTranslate.Enabled := Design <> nil;
  ActionModeRotate.Enabled := Design <> nil;
  ActionModeScale.Enabled := Design <> nil;
  ActionModeUniversal.Enabled := Design <> nil;
  ActionShowStatistics.Enabled := Design <> nil;
  ActionExportToModel.Enabled := Design <> nil;

  // disable ActionFindToggle, as cannot focus when edit hidden
  ActionFindToggle.Enabled := (Design <> nil) and (not ActionMaximizePreview.Checked);
  ActionFindToggle.Checked := (Design <> nil) and Design.IsFindActive;
  // disable ActionFindNext for consistency with ActionFindToggle,
  // and would be confusing when hierarchy not visible
  ActionFindNext.Enabled := (Design <> nil) and (not ActionMaximizePreview.Checked);

  { Options that toggle InternalForceWireframe could actually work with Design=nil,
    with current implementation.
    But their effect would be invisible, so better disable. }
  ActionViewportRenderNormal.Enabled := Design <> nil;
  ActionViewportRenderWireframeOnly.Enabled := Design <> nil;
  ActionViewportRenderSolidWireframe.Enabled := Design <> nil;
  ActionViewportRenderNext.Enabled := Design <> nil;
  MenuItemWireframe.Enabled := Design <> nil;
  MenuItemViewport.Enabled := Design <> nil;

  UpdateUndo(nil);
  UpdateRenameItem(nil);
  UpdateFormCaption(nil);

  if (Design <> nil) and
     UserConfig.GetValue('ProjectForm_DesignSaved', false) and
     (not Docking) then
  begin
    NewPanelRightWidth := UserConfig.GetValue('ProjectForm_Design.PanelRight.Width', -MaxInt);
    NewPanelLeftWidth := UserConfig.GetValue('ProjectForm_Design.PanelLeft.Width', -MaxInt);
    if (NewPanelRightWidth >= 0) and (NewPanelLeftWidth >= 0) and
      (NewPanelRightWidth + NewPanelLeftWidth <= Width) then
    begin
      Design.PanelRight.Width := NewPanelRightWidth;
      Design.PanelLeft.Width := NewPanelLeftWidth;
    end;
  end;

  SetEnabledVisible(PanelNoDesign, Design = nil);

  if Design = nil then
    ListOpenExistingViewRefresh;

  { Synchronize action state with new design.
    Testcase:
    - open project
    - open design
    - toggle "Show Colliders" to true by clicking in menu
    - close design
    - open design again
    - -> desired effect: "Show Colliders" is synchronized with Design.ShowColliders,
      which means it is reset to false now.
  }
  if Design <> nil then
    ActionShowColliders.Checked := Design.ShowColliders;
end;

procedure TProjectForm.ProposeOpenDesign(const DesignUrl: String);
begin
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to open design.');
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    if DragManager.IsDragging then
      DragManager.DragStop(false);
    SetCaptureControl(nil);
    OpenDesign(DesignUrl);
    if Design <> nil then
    begin
      Design.ReleaseAllKeysAndMouse;
      Design.FocusDesign;
    end;
  end;
end;

procedure TProjectForm.NeedsDesignFrame;
begin
  if Design = nil then
  begin
    Design := TDesignFrame.Create(Self);
    DesignObserver.Observed := Design;
    Design.OnUpdateFormCaption := @UpdateFormCaption;
    Design.UndoSystem.OnUpdateUndo := @UpdateUndo;
    Design.OnSelectionChanged := @UpdateRenameItem;
    Design.OnCurrentViewportChanged := @CurrentViewportChanged;
    Design.OnProposeOpenDesign := @ProposeOpenDesign;
    Design.OnIsRunning  := @IsRunning;
    Design.OnShowStatistics  := @ShowStatistics;
    Design.OnRunningToggle  := @RunningToggle;
    Design.OnApiReferenceOfCurrent := @MenuItemReferenceOfCurrentClick;
    Design.OnSaveDesignRequest := @MenuItemSaveDesignClick;
    Design.OnFocusContentDrawerRequest := @MenuItemUIFilesClick;
    Design.OnFocusOutputLogRequest := @MenuItemUIOutputClick;
    Design.MaximizePreview := ActionMaximizePreview.Checked;

    { on GTK3, changing Align on a control with Parent may result in calling
      Paint on it, which calls our TDesignFrame.TDesignerLayer.Render.
      So we have assigned everything necessary for correct render
      (like OnShowStatistics) earlier. }
    Design.Parent := PanelAboveTabs;
    Design.Align := alClient;

    // Update Design.ActionPlayStop, after OnIsRunning and OnRunningToggle are set
    Design.ActionPlayStopUpdate(Design.ActionPlayStop);

    DesignExistenceChanged;
    if Docking then
    begin
      // Transfer controls to dock forms, and modify it's align rule
      Design.Parent := DesignForm;
      Design.PanelLeft.Parent := DesignHierarchyForm;
      Design.PanelRight.Parent := DesignPropertiesForm;
      Design.Align := alClient;
      Design.PanelLeft.Align := alClient;
      Design.PanelRight.Align := alClient;
      // Hide splitters, as they dont need anymore since we use docked forms
      Design.SplitterLeft.Visible := False;
      Design.SplitterRight.Visible := False;
      if UnrealStarshipThemeEnabled then
      begin
        ApplyUnrealThemeToControlTree(DesignForm, True);
        ApplyUnrealThemeToControlTree(DesignHierarchyForm, True);
        ApplyUnrealThemeToControlTree(DesignPropertiesForm, True);
        ApplyUnrealThemeToDockSites;
      end;
    end;
  end;
end;

procedure TProjectForm.CurrentViewportChanged(Sender: TObject);

  procedure UnselectAll;
  begin
    ActionNavigation2D.Checked := false;
    ActionNavigationFly.Checked := false;
    ActionNavigationExamine.Checked := false;
  end;

begin
  if (Design <> nil) and (Design.CurrentViewport <> nil) then
  begin
    { update menu state from Design.CurrentViewport.InternalDesignNavigationType }
    case Design.CurrentViewport.InternalDesignNavigationType of
      dn2D     : ActionNavigation2D.Checked := true;
      dnFly    : ActionNavigationFly.Checked := true;
      dnExamine: ActionNavigationExamine.Checked := true;
      else UnselectAll;
    end;
  end else
    UnselectAll;
end;

function TProjectForm.SaveDuringPhysicsSimulation: Boolean;
begin
  Result := true;
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    Result := YesNoBox('The editor is during of physics simulation.'+ NL +
      'Saving the design will save the current state, not the state before the start of the simulation. Do you want to continue?');
  end;
end;

function TProjectForm.IsCreatingNewDesignAvailable: Boolean;
begin
  Result := true;
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to create new design.');
    Result := false;
  end;
end;

procedure TProjectForm.NewDesign(const ComponentClass: TComponentClass;
  const ComponentOnCreate: TNotifyEvent);
begin
  NeedsDesignFrame;
  ClearAllWarnings;
  Design.NewDesign(ComponentClass, ComponentOnCreate);
end;

procedure TProjectForm.OpenDesign(const DesignUrl: String);
begin
  NeedsDesignFrame;
  ClearAllWarnings;
  try
    Design.OpenDesign(DesignUrl);
    UserConfig.SetValue('ProjectForm_LastDesignUrl', Design.DesignUrl);
    if ProjectName <> '' then
      UserConfig.SetValue('ProjectForm_LastDesignUrl_' + ProjectName, Design.DesignUrl);
    UserConfig.Save;
  except
    { In case Design.OpenDesign raised exception (e.g. file unreadable or invalid),
      do not leave Design in half-uninitialized state (e.g. treeview will not
      show anything valid). }
    FreeAndNil(Design);
    DesignExistenceChanged;
    raise;
  end;
end;

procedure TProjectForm.WarningNotification(const Category, Message: string);
var
  FixedMessage: String;
begin
  FixedMessage := Message;

  { Cocoa LCL list cannot display multi-line items correctly
    (the item height is always as if we had single line).

    Testcase: PNG 2-line warning:
      'Initializing dynamic LibPng library failed.' + NL +
      '  Loading PNG will use a slower approach.'
    which is normal on macOS.

    So remove newlines from the message. }

  {$ifdef LCLCocoa}
  FixedMessage := SReplaceChars(FixedMessage, #10, ' '); // replace Unix newlines with spaces
  FixedMessage := SDeleteChars(FixedMessage, [#13]); // remove leftovers from Windows newlines
  {$endif LCLCocoa}

  if Category <> '' then
    ListWarnings.Items.Add(Category + ': ' + FixedMessage)
  else
    ListWarnings.Items.Add(FixedMessage);
  TabWarnings.Caption := 'Warnings (' + IntToStr(ListWarnings.Count) + ')';
  TabWarnings.TabVisible := true;
end;

procedure TProjectForm.ClearAllWarnings;
begin
  ListWarnings.Clear;
  TabWarnings.TabVisible := false;
end;

procedure TProjectForm.OutputCountsChanged(Sender: TObject);
var
  NewCaption: String;
begin
  if OutputList = nil then
    Exit;
  if (OutputList.ErrorsCount > 0) and (OutputList.WarningsCount > 0) then
    NewCaption := Format('Output (%d errors, %d warnings)', [
      OutputList.ErrorsCount, OutputList.WarningsCount])
  else
  if OutputList.ErrorsCount > 0 then
    NewCaption := Format('Output (%d errors)', [OutputList.ErrorsCount])
  else
  if OutputList.WarningsCount > 0 then
    NewCaption := Format('Output (%d warnings)', [OutputList.WarningsCount])
  else
    NewCaption := 'Output';

  TabOutput.Caption := NewCaption;
  if DesignOutputForm <> nil then
    DesignOutputForm.Caption := NewCaption;
end;

procedure TProjectForm.BtnFilesViewStyleClick(Sender: TObject);
begin
  if ShellListView1 = nil then
    Exit;
  case ShellListView1.ViewStyle of
    vsReport:
      begin
        ShellListView1.ViewStyle := vsList;
        if BtnFilesViewStyle <> nil then
          BtnFilesViewStyle.Caption := 'View: List';
      end;
    vsList:
      begin
        ShellListView1.ViewStyle := vsIcon;
        if BtnFilesViewStyle <> nil then
          BtnFilesViewStyle.Caption := 'View: Icons';
      end;
    vsIcon:
      begin
        ShellListView1.ViewStyle := vsSmallIcon;
        if BtnFilesViewStyle <> nil then
          BtnFilesViewStyle.Caption := 'View: Small';
      end;
    else
      begin
        ShellListView1.ViewStyle := vsReport;
        if BtnFilesViewStyle <> nil then
          BtnFilesViewStyle.Caption := 'View: Details';
      end;
  end;
end;

procedure TProjectForm.CreateComponentsPaletteTab;

  procedure AddCategoryBadgeIcon(const BgColor, BorderColor: TColor; const BadgeText: String);
  var
    Bmp: TBitmap;
    TW, TH: Integer;
  begin
    Bmp := TBitmap.Create;
    try
      Bmp.SetSize(48, 48);
      Bmp.Canvas.Brush.Color := BgColor;
      Bmp.Canvas.Pen.Color := BorderColor;
      Bmp.Canvas.Pen.Width := 2;
      Bmp.Canvas.RoundRect(2, 2, 46, 46, 10, 10);
      Bmp.Canvas.Font.Color := clWhite;
      Bmp.Canvas.Font.Bold := true;
      Bmp.Canvas.Font.Size := 13;
      TW := Bmp.Canvas.TextWidth(BadgeText);
      TH := Bmp.Canvas.TextHeight(BadgeText);
      Bmp.Canvas.Brush.Style := bsClear;
      Bmp.Canvas.TextOut((48 - TW) div 2, (48 - TH) div 2, BadgeText);
      ComponentPaletteIcons.Add(Bmp, nil);
    finally
      FreeAndNil(Bmp);
    end;
  end;

  function CreateCompCategoryBtn(const ACaption, AHint: String; const ATag: Integer): TSpeedButton;
  begin
    Result := TSpeedButton.Create(Self);
    Result.Caption := ACaption;
    Result.Hint := AHint;
    Result.ShowHint := true;
    Result.GroupIndex := 191;
    Result.Tag := ATag;
    Result.AutoSize := true;
    Result.Constraints.MinHeight := 26;
    Result.Constraints.MinWidth := 56;
    Result.Align := alRight;
    Result.BorderSpacing.Right := 2;
    Result.BorderSpacing.Top := 2;
    Result.BorderSpacing.Bottom := 2;
    Result.OnClick := @BtnComponentCategoryClick;
    Result.Parent := PanelComponentsTop;
  end;

begin
  TabComponents := TTabSheet.Create(Self);
  TabComponents.Parent := PageControlBottom;
  TabComponents.Caption := 'Components';

  ComponentPaletteIcons := TImageList.Create(Self);
  ComponentPaletteIcons.Width := 48;
  ComponentPaletteIcons.Height := 48;
  AddCategoryBadgeIcon($00A8581E, $00E89040, 'UI'); // 0: 2D User Interface
  AddCategoryBadgeIcon($0044881E, $0070C840, '3D'); // 1: 3D Transform
  AddCategoryBadgeIcon($001E78C8, $0040A8F8, 'BH'); // 2: Behavior
  AddCategoryBadgeIcon($00883878, $00C868B8, 'NV'); // 3: Non-Visual

  PanelComponentsTop := TPanel.Create(Self);
  PanelComponentsTop.Parent := TabComponents;
  PanelComponentsTop.Align := alTop;
  PanelComponentsTop.AutoSize := true;
  PanelComponentsTop.BevelOuter := bvNone;

  BtnCompNonVisual := CreateCompCategoryBtn('Non-Visual', 'Show non-visual components (TCastleSound, TCastleFont, TCastleComponentFactory...)', 4);
  BtnCompBehavior := CreateCompCategoryBtn('Behavior', 'Show 3D/2D behaviors (TCastleBillboard, TCastleSoundSource, colliders, RigidBody...)', 3);
  BtnCompTransform := CreateCompCategoryBtn('3D Transform', 'Show 3D transforms and scenes (TCastleScene, TCastleBox, lights, cameras...)', 2);
  BtnCompUI := CreateCompCategoryBtn('2D UI', 'Show 2D User Interface controls (TCastleButton, TCastleLabel, TCastleImageControl, groups...)', 1);
  BtnCompAll := CreateCompCategoryBtn('All', 'Show all registered serializable CGE components', 0);
  BtnCompAll.Down := true;
  FCurrentComponentPaletteCategory := 0;

  EditComponentPaletteFilter := TEdit.Create(Self);
  EditComponentPaletteFilter.Parent := PanelComponentsTop;
  EditComponentPaletteFilter.Align := alClient;
  EditComponentPaletteFilter.BorderSpacing.Around := 2;
  EditComponentPaletteFilter.TextHint := 'Search components by name or class (double-click to add to selected parent, Shift+double-click keeps parent selected)...';
  EditComponentPaletteFilter.Hint := 'Filter registered CGE components by caption or class name';
  EditComponentPaletteFilter.ShowHint := true;
  EditComponentPaletteFilter.OnChange := @EditComponentPaletteFilterChange;

  ListViewComponents := TListView.Create(Self);
  ListViewComponents.Parent := TabComponents;
  ListViewComponents.Align := alClient;
  ListViewComponents.ViewStyle := vsIcon;
  ListViewComponents.ReadOnly := true;
  ListViewComponents.LargeImages := ComponentPaletteIcons;
  ListViewComponents.SmallImages := ComponentPaletteIcons;
  ListViewComponents.ShowHint := true;
  ListViewComponents.Hint := 'Double-click a component icon to add it to the currently selected parent in the open design (hold Shift to keep parent selected).';
  ListViewComponents.OnDblClick := @ListViewComponentsDblClick;

  RefreshComponentsPalette;
end;

procedure TProjectForm.RefreshComponentsPalette;
var
  R: TRegisteredComponent;
  CatIndex: Integer;
  DispCaption, Query: String;
  Item: TListItem;
begin
  if ListViewComponents = nil then
    Exit;

  if EditComponentPaletteFilter <> nil then
    Query := LowerCase(Trim(EditComponentPaletteFilter.Text))
  else
    Query := '';

  ListViewComponents.Items.BeginUpdate;
  try
    ListViewComponents.Items.Clear;
    for R in RegisteredComponents do
      if not R.IsDeprecated then
      begin
        if R.ComponentClass.InheritsFrom(TCastleUserInterface) then
          CatIndex := 1
        else
        if R.ComponentClass.InheritsFrom(TCastleTransform) then
          CatIndex := 2
        else
        if R.ComponentClass.InheritsFrom(TCastleBehavior) then
          CatIndex := 3
        else
          CatIndex := 4;

        if (FCurrentComponentPaletteCategory <> 0) and
           (FCurrentComponentPaletteCategory <> CatIndex) then
          Continue;

        if Length(R.Caption) > 0 then
          DispCaption := R.Caption[High(R.Caption)] + ' (' + R.ComponentClass.ClassName + ')'
        else
          DispCaption := R.ComponentClass.ClassName;

        if (Query <> '') and
           (Pos(Query, LowerCase(DispCaption)) = 0) then
          Continue;

        Item := ListViewComponents.Items.Add;
        Item.Caption := DispCaption;
        Item.ImageIndex := CatIndex - 1;
        Item.Data := Pointer(R);
      end;
  finally
    ListViewComponents.Items.EndUpdate;
  end;
end;

procedure TProjectForm.EditComponentPaletteFilterChange(Sender: TObject);
begin
  RefreshComponentsPalette;
end;

procedure TProjectForm.BtnComponentCategoryClick(Sender: TObject);
begin
  if Sender is TComponent then
    FCurrentComponentPaletteCategory := TComponent(Sender).Tag
  else
    FCurrentComponentPaletteCategory := 0;
  RefreshComponentsPalette;
end;

procedure TProjectForm.ListViewComponentsDblClick(Sender: TObject);
var
  R: TRegisteredComponent;
begin
  if (ListViewComponents = nil) or (ListViewComponents.Selected = nil) then
    Exit;
  R := TRegisteredComponent(ListViewComponents.Selected.Data);
  if R = nil then
    Exit;
  if Design = nil then
  begin
    InfoBox('Open or create a design first before adding components from the Components palette.');
    Exit;
  end;
  Design.AddComponent(R.ComponentClass, R.OnCreate);
end;

procedure TProjectForm.MenuItemVerboseBuildToolClick(Sender: TObject);
begin
  if MenuItemVerboseBuildTool = nil then
    Exit;
  UserConfig.SetValue('ProjectForm_VerboseBuildTool', MenuItemVerboseBuildTool.Checked);
  UserConfig.Save;
end;

procedure TProjectForm.MenuItemOutputWordWrapClick(Sender: TObject);
begin
  if (MenuItemOutputWordWrap = nil) or (OutputList = nil) then
    Exit;
  OutputList.WordWrap := MenuItemOutputWordWrap.Checked;
  UserConfig.SetValue('ProjectForm_OutputWordWrap', MenuItemOutputWordWrap.Checked);
  UserConfig.Save;
end;

procedure TProjectForm.MenuItemProjectOptionsClick(Sender: TObject);
begin
  ShowProjectOptionsDialog;
end;

procedure TProjectForm.ShowProjectOptionsDialog;
const
  OrientationValues: array [0..5] of String = (
    '',
    'any',
    'landscape',
    'sensor_landscape',
    'portrait',
    'sensor_portrait'
  );
var
  ManifestFile, ManifestUrl, CurOrientation, CurIconPath: String;
  Doc: TXMLDocument;
  RootEl, VersionEl, IconsEl, IconEl: TDOMElement;
  I, OrientationIdx: Integer;
  DialogForm: TForm;
  LblCaption, LblQualifiedName, LblAuthor, LblVersion, LblVersionCode,
    LblOrientation, LblIconPath: TLabel;
  EditCaption, EditQualifiedName, EditAuthor, EditVersionValue,
    EditVersionCode, EditIconPath: TEdit;
  ComboOrientation: TComboBox;
  CheckFullscreenImmersive: TCheckBox;
  BtnOpenXml, BtnOk, BtnCancel: TButton;
  ParsedVersionCode: Int64;
begin
  ManifestFile := CombinePaths(ProjectPath, 'CastleEngineManifest.xml');
  if not RegularFileExists(ManifestFile) then
  begin
    ErrorBox(Format('Project manifest file "%s" does not exist.', [ManifestFile]));
    Exit;
  end;

  ManifestUrl := FilenameToUriSafe(ManifestFile);
  URLReadXML(Doc, ManifestUrl);
  try
    RootEl := Doc.DocumentElement;
    if (RootEl = nil) or (RootEl.TagName <> 'project') then
    begin
      ErrorBox('Invalid CastleEngineManifest.xml: root element must be <project>.');
      Exit;
    end;

    DialogForm := TForm.CreateNew(Self);
    try
      DialogForm.Caption := 'Project Options (CastleEngineManifest.xml)';
      DialogForm.Position := poMainFormCenter;
      DialogForm.BorderStyle := bsDialog;
      DialogForm.ClientWidth := 480;
      DialogForm.ClientHeight := 346;
      DialogForm.DesignTimePPI := 96;

      LblCaption := TLabel.Create(DialogForm);
      LblCaption.Parent := DialogForm;
      LblCaption.Left := 14;
      LblCaption.Top := 18;
      LblCaption.Caption := 'Project Caption:';

      EditCaption := TEdit.Create(DialogForm);
      EditCaption.Parent := DialogForm;
      EditCaption.Left := 170;
      EditCaption.Top := 14;
      EditCaption.Width := 294;
      EditCaption.Text := RootEl.AttributeStringDef('caption', '');

      LblQualifiedName := TLabel.Create(DialogForm);
      LblQualifiedName.Parent := DialogForm;
      LblQualifiedName.Left := 14;
      LblQualifiedName.Top := 54;
      LblQualifiedName.Caption := 'Qualified Name:';

      EditQualifiedName := TEdit.Create(DialogForm);
      EditQualifiedName.Parent := DialogForm;
      EditQualifiedName.Left := 170;
      EditQualifiedName.Top := 50;
      EditQualifiedName.Width := 294;
      EditQualifiedName.TextHint := 'e.g. com.mycompany.myproject';
      EditQualifiedName.Text := RootEl.AttributeStringDef('qualified_name', '');

      LblAuthor := TLabel.Create(DialogForm);
      LblAuthor.Parent := DialogForm;
      LblAuthor.Left := 14;
      LblAuthor.Top := 90;
      LblAuthor.Caption := 'Author:';

      EditAuthor := TEdit.Create(DialogForm);
      EditAuthor.Parent := DialogForm;
      EditAuthor.Left := 170;
      EditAuthor.Top := 86;
      EditAuthor.Width := 294;
      EditAuthor.Text := RootEl.AttributeStringDef('author', '');

      VersionEl := RootEl.ChildElement('version', false);

      LblVersion := TLabel.Create(DialogForm);
      LblVersion.Parent := DialogForm;
      LblVersion.Left := 14;
      LblVersion.Top := 126;
      LblVersion.Caption := 'Version Value:';

      EditVersionValue := TEdit.Create(DialogForm);
      EditVersionValue.Parent := DialogForm;
      EditVersionValue.Left := 170;
      EditVersionValue.Top := 122;
      EditVersionValue.Width := 130;
      if VersionEl <> nil then
        EditVersionValue.Text := VersionEl.AttributeStringDef('value', '0.1')
      else
        EditVersionValue.Text := '0.1';

      LblVersionCode := TLabel.Create(DialogForm);
      LblVersionCode.Parent := DialogForm;
      LblVersionCode.Left := 314;
      LblVersionCode.Top := 126;
      LblVersionCode.Caption := 'Code:';

      EditVersionCode := TEdit.Create(DialogForm);
      EditVersionCode.Parent := DialogForm;
      EditVersionCode.Left := 364;
      EditVersionCode.Top := 122;
      EditVersionCode.Width := 100;
      if VersionEl <> nil then
        EditVersionCode.Text := IntToStr(VersionEl.AttributeCardinalDef('code', 1))
      else
        EditVersionCode.Text := '1';

      LblOrientation := TLabel.Create(DialogForm);
      LblOrientation.Parent := DialogForm;
      LblOrientation.Left := 14;
      LblOrientation.Top := 162;
      LblOrientation.Caption := 'Screen Orientation:';

      ComboOrientation := TComboBox.Create(DialogForm);
      ComboOrientation.Parent := DialogForm;
      ComboOrientation.Left := 170;
      ComboOrientation.Top := 158;
      ComboOrientation.Width := 294;
      ComboOrientation.Style := csDropDownList;
      ComboOrientation.Items.Add('(Default / Unspecified)');
      ComboOrientation.Items.Add('any');
      ComboOrientation.Items.Add('landscape');
      ComboOrientation.Items.Add('sensor_landscape');
      ComboOrientation.Items.Add('portrait');
      ComboOrientation.Items.Add('sensor_portrait');
      CurOrientation := RootEl.AttributeStringDef('screen_orientation', '');
      OrientationIdx := 0;
      for I := 0 to High(OrientationValues) do
        if SameText(CurOrientation, OrientationValues[I]) then
        begin
          OrientationIdx := I;
          Break;
        end;
      ComboOrientation.ItemIndex := OrientationIdx;

      CheckFullscreenImmersive := TCheckBox.Create(DialogForm);
      CheckFullscreenImmersive.Parent := DialogForm;
      CheckFullscreenImmersive.Left := 170;
      CheckFullscreenImmersive.Top := 196;
      CheckFullscreenImmersive.Caption := 'Android Fullscreen Immersive (fullscreen_immersive)';
      CheckFullscreenImmersive.Checked := RootEl.AttributeBooleanDef('fullscreen_immersive', true);

      CurIconPath := '';
      IconsEl := RootEl.ChildElement('icons', false);
      if IconsEl <> nil then
      begin
        IconEl := IconsEl.ChildElement('icon', false);
        if IconEl <> nil then
          CurIconPath := IconEl.AttributeStringDef('path', '');
      end;

      LblIconPath := TLabel.Create(DialogForm);
      LblIconPath.Parent := DialogForm;
      LblIconPath.Left := 14;
      LblIconPath.Top := 234;
      LblIconPath.Caption := 'Primary Icon Path:';

      EditIconPath := TEdit.Create(DialogForm);
      EditIconPath.Parent := DialogForm;
      EditIconPath.Left := 170;
      EditIconPath.Top := 230;
      EditIconPath.Width := 294;
      EditIconPath.TextHint := 'e.g. icon.png (relative to project root)';
      EditIconPath.Text := CurIconPath;

      BtnOpenXml := TButton.Create(DialogForm);
      BtnOpenXml.Parent := DialogForm;
      BtnOpenXml.Left := 14;
      BtnOpenXml.Top := 294;
      BtnOpenXml.Width := 180;
      BtnOpenXml.Height := 32;
      BtnOpenXml.Caption := 'Open Manifest XML...';
      BtnOpenXml.ModalResult := mrRetry;

      BtnOk := TButton.Create(DialogForm);
      BtnOk.Parent := DialogForm;
      BtnOk.Left := 284;
      BtnOk.Top := 294;
      BtnOk.Width := 86;
      BtnOk.Height := 32;
      BtnOk.Caption := 'OK';
      BtnOk.Default := true;
      BtnOk.ModalResult := mrOk;

      BtnCancel := TButton.Create(DialogForm);
      BtnCancel.Parent := DialogForm;
      BtnCancel.Left := 378;
      BtnCancel.Top := 294;
      BtnCancel.Width := 86;
      BtnCancel.Height := 32;
      BtnCancel.Caption := 'Cancel';
      BtnCancel.Cancel := true;
      BtnCancel.ModalResult := mrCancel;

      case DialogForm.ShowModal of
        mrRetry:
          OpenDocument(ManifestFile);
        mrOk:
          begin
            if Trim(EditCaption.Text) <> '' then
              RootEl.AttributeSet('caption', Trim(EditCaption.Text))
            else
              RootEl.RemoveAttribute('caption');

            if Trim(EditQualifiedName.Text) <> '' then
              RootEl.AttributeSet('qualified_name', Trim(EditQualifiedName.Text))
            else
              RootEl.RemoveAttribute('qualified_name');

            if Trim(EditAuthor.Text) <> '' then
              RootEl.AttributeSet('author', Trim(EditAuthor.Text))
            else
              RootEl.RemoveAttribute('author');

            if (ComboOrientation.ItemIndex > 0) and
               (ComboOrientation.ItemIndex <= High(OrientationValues)) then
              RootEl.AttributeSet('screen_orientation', OrientationValues[ComboOrientation.ItemIndex])
            else
              RootEl.RemoveAttribute('screen_orientation');

            if not CheckFullscreenImmersive.Checked then
              RootEl.AttributeSet('fullscreen_immersive', false)
            else
              RootEl.RemoveAttribute('fullscreen_immersive');

            if Trim(EditVersionValue.Text) <> '' then
            begin
              if VersionEl = nil then
                VersionEl := RootEl.CreateChild('version');
              VersionEl.AttributeSet('value', Trim(EditVersionValue.Text));
              if TryStrToInt64(Trim(EditVersionCode.Text), ParsedVersionCode) and (ParsedVersionCode >= 0) and
                 ((ParsedVersionCode > 1) or VersionEl.HasAttribute('code')) then
                VersionEl.AttributeSet('code', Cardinal(ParsedVersionCode));
            end;

            if Trim(EditIconPath.Text) <> '' then
            begin
              if IconsEl = nil then
                IconsEl := RootEl.CreateChild('icons');
              IconEl := IconsEl.ChildElement('icon', false);
              if IconEl = nil then
                IconEl := IconsEl.CreateChild('icon');
              IconEl.AttributeSet('path', Trim(EditIconPath.Text));
            end;

            URLWriteXML(Doc, ManifestUrl);

            FreeAndNil(Manifest);
            Manifest := TCastleManifest.CreateFromUrl(ManifestUrl);
            ProjectName := Manifest.Name;
            UpdateFormCaption(nil);
          end;
      end;
    finally
      FreeAndNil(DialogForm);
    end;
  finally
    FreeAndNil(Doc);
  end;
end;

procedure TProjectForm.MenuItemDesignNewUserInterfaceRectClick(Sender: TObject);
begin
  if not IsCreatingNewDesignAvailable then
    Exit;

  if ProposeSaveDesign then
    NewDesign(TCastleUserInterface, nil);
end;

procedure TProjectForm.MenuItemDesignNewTransformClick(Sender: TObject);
begin
  if not IsCreatingNewDesignAvailable then
    Exit;

  if ProposeSaveDesign then
    NewDesign(TCastleTransform, nil);
end;

procedure TProjectForm.MenuItemOnlyRunClick(Sender: TObject);
begin
  if ProposeSaveDesign then
  begin
    RunningApplication := true;
    SoundEngineSetVolume;
    BuildToolCall(['run']);
  end;
end;

procedure TProjectForm.MenuItemOpenDesignClick(Sender: TObject);
begin
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to open design.');
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    if Design <> nil then
      OpenDesignDialog.Url := Design.DesignUrl
    else
      OpenDesignDialog.Url := UserConfig.GetValue('ProjectForm_LastDesignUrl', '');
    if OpenDesignDialog.Execute then
    begin
      OpenDesign(OpenDesignDialog.Url);
    end;
  end;
end;

procedure TProjectForm.MenuItemPackageClick(Sender: TObject);
begin
  BuildToolCall(['package']);
end;

procedure TProjectForm.MenuItemPackageSourceClick(Sender: TObject);
begin
  BuildToolCall(['package-source']);
end;

procedure TProjectForm.ActionPasteComponentExecute(Sender: TObject);
begin
  Assert(Design <> nil); // menu item is disabled otherwise
  Design.PasteComponent;
end;

procedure TProjectForm.MenuItemSwitchProjectClick(Sender: TObject);

  function HandleNonModalAssociatedForm(var Form: TForm): Boolean;
  begin
    Result := true;
    if (Form <> nil) and Form.Visible then
    begin
      if not Form.CloseQuery then
        Exit(false);
      Form.Close; // not needed on GTK2, maybe add ifdef?
      // Calling Release seems safer than FreeAndNil(Form) below,
      // though tests didn't actually show any difference now.
      Form.Release;
    end;
    //FreeAndNil(Form);
  end;

begin
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    InfoBox('Stop the physics simulation to be able to switch project.');
    Exit;
  end;

  if ProposeSaveDesign then
  begin
    { Close and free associated windows.
      Reason for free: E.g. ImportSketchfabForm has some "links" to current project,
      like TImportSketchfabForm.OnAddImported, so it's simpler to just
      free it and recreate in new projects. }
    if not HandleNonModalAssociatedForm(TForm(SpriteSheetEditorForm)) then
      Exit;
    if not HandleNonModalAssociatedForm(TForm(ImportSketchfabForm)) then
      Exit;

    {$ifdef CASTLE_CLOSE_HACK}
    if Design <> nil then
    begin
      FreeAndNil(Design);
      DesignExistenceChanged;
    end;

    { Call Close, not Release.
     Avoids crashes on closing sometimes.
     Testcase: open escape-universe, open loading design, "Close and SWitch Project". }
    OnCloseQuery := nil;
    Close;
    {$else}
    Release; // do not call MenuItemDesignClose, to avoid OnCloseQuery
    {$endif}

    ChooseProjectForm.Show;
  end;
end;

procedure TProjectForm.ProcessUpdateTimerTimer(Sender: TObject);
begin
  if RunningProcess <> nil then
  begin
    RunningProcess.Update;
    if not RunningProcess.Running then
      FreeProcess;
  end;
end;

procedure TProjectForm.ShellListPopupMenuPopup(Sender: TObject);
begin
  MenuItemOpenDefault.Enabled := ShellListView1.Selected <> nil;
  MenuItemDeleteFile.Enabled := ShellListView1.Selected <> nil;
  ActionCopyUrl.Enabled := ShellListView1.Selected <> nil;
end;

procedure TProjectForm.FreeProcess;
begin
  FreeAndNil(RunningProcess);
  ProcessUpdateTimer.Enabled := false;
  IsRunningChanged;
end;

procedure TProjectForm.ShellListViewSelectItem(Sender: TObject;
  Item: TListItem; Selected: Boolean);
begin
  if ShellListViewUpdating = 0 then
    ViewFileFrameUpdate;
end;

procedure TProjectForm.ViewFileFrameUpdate;

  { Make sure ViewFileFrame is created and visible.
    For now we create ViewFileFrame on-demand, just in case there's a problem
    with initializing 2nd OpenGL context on some computer. }
  procedure NeedsViewFile;
  begin
    if ViewFileFrame = nil then
    begin
      ViewFileFrame := TViewFileFrame.Create(Self);
      ViewFileFrame.Parent := TabFiles;
      ViewFileFrame.Align := alRight;

      SplitterBetweenViewFile := TSplitter.Create(Self);
      SplitterBetweenViewFile.Parent := TabFiles;
      SplitterBetweenViewFile.Align := alRight;
    end;
    ViewFileFrame.Enabled := true;
    ViewFileFrame.Visible := true;
    SplitterBetweenViewFile.Enabled := true;
    SplitterBetweenViewFile.Visible := true;
  end;

var
  SelectedFileName, SelectedURL: String;
begin
  if ShellListView1.Selected <> nil then
  begin
    SelectedFileName := ShellListView1.GetPathFromItem(ShellListView1.Selected);
    SelectedURL := FilenameToUriSafe(SelectedFileName);

    { Check for images first because TCastleScene can now load images. }
    if LoadImage_FileFilters.Matches(SelectedURL) then
    begin
      NeedsViewFile;
      ViewFileFrame.LoadImage(SelectedURL);
      Exit;
    end;

    if TFileFilterList.Matches(LoadScene_FileFilters, SelectedURL) then
    begin
      NeedsViewFile;
      ViewFileFrame.LoadScene(SelectedURL);
      Exit;
    end;

    if TFileFilterList.Matches(LoadSound_FileFilters, SelectedURL) then
    begin
      NeedsViewFile;
      ViewFileFrame.LoadSound(SelectedURL);
      Exit;
    end;
  end;

  { if control reached here, hide ViewFileFrame if needed }
  if ViewFileFrame <> nil then
  begin
    ViewFileFrame.ClearLoaded; // stops playing preview sound
    ViewFileFrame.Enabled := false;
    ViewFileFrame.Visible := false;
    SplitterBetweenViewFile.Enabled := false;
    SplitterBetweenViewFile.Visible := false;
  end;
end;

procedure TProjectForm.RunCustomCodeEditor(
  const CustomCodeEditorCommand: String; const PascalFileName: String;
  const Line: Integer; const Column: Integer);

  { Copied from FPC packages/fcl-process/src/processbody.inc
    (licence "LGPL with static linking exception", so compatible with us). }
  procedure CommandToList(S : String; List : TStringList);

    Function GetNextWord : String;

    Const
      WhiteSpace = [' ',#9,#10,#13];
      Literals = ['"',''''];

    Var
      Wstart,wend : Integer;
      InLiteral : Boolean;
      LastLiteral : Char;

    begin
      WStart:=1;
      While (WStart<=Length(S)) and charinset(S[WStart],WhiteSpace) do
        Inc(WStart);
      WEnd:=WStart;
      InLiteral:=False;
      LastLiteral:=#0;
      While (Wend<=Length(S)) and (Not charinset(S[Wend],WhiteSpace) or InLiteral) do
        begin
        if charinset(S[Wend],Literals) then
          If InLiteral then
            InLiteral:=Not (S[Wend]=LastLiteral)
          else
            begin
            InLiteral:=True;
            LastLiteral:=S[Wend];
            end;
         inc(wend);
         end;

       Result:=Copy(S,WStart,WEnd-WStart);

       if  (Length(Result) > 0)
       and (Result[1] = Result[Length(Result)]) // if 1st char = last char and..
       and (Result[1] in Literals) then // it's one of the literals, then
         Result:=Copy(Result, 2, Length(Result) - 2); //delete the 2 (but not others in it)

       While (WEnd<=Length(S)) and (S[Wend] in WhiteSpace) do
         inc(Wend);
       Delete(S,1,WEnd-1);

    end;

  Var
    W : String;

  begin
    While Length(S)>0 do
      begin
      W:=GetNextWord;
      If (W<>'') then
        List.Add(W);
      end;
  end;
  { End of copy from FPC. }

var
  Exe: String;
  Parameters: TCastleStringList;
  I: Integer;
  Macros: TStringStringMap;
begin
  Parameters := TCastleStringList.Create;
  try
    CommandToList(CustomCodeEditorCommand, Parameters);
    if Parameters.Count = 0 then
      raise Exception.CreateFmt('Code editor command was split into zero items: "%s"', [CustomCodeEditorCommand]);
    Exe := Parameters[0];
    Parameters.Delete(0);
    Macros := TStringStringMap.Create;
    try
      Macros.Add('${PAS}', PascalFileName);
      Macros.Add('${STANDALONE_SOURCE}', ProjectStandaloneSource);
      Macros.Add('${PROJECT_DIR}', ProjectPath);
      if Line <> -1 then
        Macros.Add('${LINE}', IntToStr(Line));
      if Column <> -1 then
        Macros.Add('${COLUMN}', IntToStr(Column));
      for I := 0 to Parameters.Count - 1 do
        Parameters[I] := SReplacePatterns(Parameters[I], Macros, true);
    finally FreeAndNil(Macros) end;
    ExecuteCommandNoWait(CreateTemporaryDir, Exe, Parameters.ToArray);
  finally FreeAndNil(Parameters) end;
end;

function TProjectForm.IsRunning: Boolean;
begin
  Result := RunningProcess <> nil;
end;

procedure TProjectForm.RunningToggle(Sender: TObject);
begin
  if RunningProcess = nil then
    MenuItemCompileRunClick(MenuItemCompileRun)
  else
    MenuItemStopProcessClick(MenuItemStopProcess);
end;

procedure TProjectForm.OpenPascal(const FileName: String; Line: Integer;
  Column: Integer);
var
  Exe, DelphiExe, VsCodeFileArgument: String;
  IgnoredFoundDelphiVersion: TDelphiVersion;
  Ce: TCodeEditor;
begin
  if CodeEditor = ceAutodetect then
    Ce := AutodetectCodeEditor
  else
    Ce := CodeEditor;

  case Ce of
    ceCustom:
      begin
        if (Line <> -1) and
           (CodeEditorCommandLineColumn <> '') then
        begin
          if Column = -1 then
            Column := 1; // we don't have a command to open only at line, so use column = 1
          RunCustomCodeEditor(CodeEditorCommandLineColumn, FileName, Line, Column);
        end else
          RunCustomCodeEditor(CodeEditorCommand, FileName);
      end;
    ceLazarus:
      begin
        Exe := FindExeLazarusIDE;

        if ProjectLazarus = '' then
        begin
          WritelnWarning('Lazarus project not defined (neither "standalone_source" nor "lazarus_project" were specified in CastleEngineManifest.xml), the file will be opened without changing Lazarus project.');
          ExecuteCommandNoWait(CreateTemporaryDir, Exe, [FileName]);
        end else
        if not LazarusVersion.AtLeast(2, 2, 0) then
        begin
          { Before Lazarus 2.2, that brought fix to https://gitlab.com/freepascal.org/lazarus/lazarus/-/issues/39338 ,
            using LPI on the command-line didn't work OK.

            Lazarus < 2.2 opens LPI as a regular XML file then, without changing the project.
            Moreover:
            - using LPR doesn't change the project either
            - using *only* LPI asks to change the project, even if it's already the current project
              (so we cannot fix the problem by executing it twice in a row, once with LPI once with PAS
              -- it would show dialog box every time)
          }

          WritelnWarning('Lazarus is older than 2.2, file will be opened without changing Lazarus project.');
          ExecuteCommandNoWait(CreateTemporaryDir, Exe, [FileName]);
        end else
        begin
          // pass both project name, and particular filename, to open file within this project.
          ExecuteCommandNoWait(CreateTemporaryDir, Exe, [ProjectLazarus, FileName])
        end;
      end;
    ceDelphi:
      begin
        FindDelphiPath(true, DelphiExe, IgnoredFoundDelphiVersion);

        { Open through DPROJ }
        (*
        if ProjectDelphi = '' then
        begin
          ErrorBox('Delphi project not defined (neither "standalone_source" nor "delphi_project" were specified in CastleEngineManifest.xml).' + NL +
            NL +
            'Create Delphi project (e.g. by "castle-engine generate-program") and update CastleEngineManifest.xml.');
          Exit;
        end;
        if not RegularFileExists(ProjectDelphi) then
        begin
          ErrorBox(Format('Delphi project file does not exist: %s.' + NL +
            NL +
            'Create Delphi project (by "castle-engine generate-program" or using Delphi).', [
            ProjectDelphi
          ]));
          Exit;
        end;
        *)

        { We use DelphiExe, which is BDS.exe.

          Notes:

          - Do not use BDSLauncher.exe. BDSLauncher is defined in registry as the application
            doing "shell open", but using BDSLauncher is not so easy: we would need
            then to pass filename using DDE (Windows inter-process communication API).
            Using just BDS is simpler.

          - Multiple filenames are not supported.
            We cannot point to the project *and* filename within, it seems.
            TODO: Need to use Delphi DDE for this?

          - We cannot open in existing Delphi instance?
            TODO: Need to use Delphi DDE for this?

          - Using /np doesn't work, in fact it makes the following filename ignored.
            Maybe BDS doesn't understand /np at all, and treats it as another filename?
            And only 1 filename is handler, as stated above.
        }

        {$ifdef DELPHI_OPEN_SHELL}
        OpenDocument(FileName); // hack to open Pascal names in existing Delphi window, using DDE
        {$else}
        ExecuteCommandNoWait(ProjectPath, DelphiExe, [
          FileName
        ]);
        {$endif}

      end;
    ceVSCode:
      begin
        Exe := FindExeVSCode(true);

        { Explanation of ExtractRelativePath:

          We pass relative filenames, not absolute, to avoid
          VS Code on Windows inability to deal with spaces in filenames.
          Other solutions tried:

          - calling code.exe without intermediate code.cmd
          - using vscode:// URL with spaces encoded using %20.

          See EditorUtils -- nothing helped.

          Using relative paths is a workaround, as long as you don't
          place Pascal code in subdirectory with spaces. }
        VsCodeFileArgument := ExtractRelativePath(ProjectPath, FileName);

        { Explanation of '.':

          How to open a project?
          -add would add project to workspace in current window.
          It avoids opening new window ever,
          but it seems more confusing than helpful in our case
          -- it creates multi-root workspace which may be surprising to users.

          Instead we just pass project dir, as ".", to make sure this is
          opened as a workspace.
          See https://code.visualstudio.com/docs/editor/command-line ,
          https://stackoverflow.com/questions/29955785/opening-microsoft-visual-studio-code-from-command-prompt-windows
          //'--add'
        }

        if Line <> -1 then
        begin
          VsCodeFileArgument += ':' + IntToStr(Line);
          if Column <> -1 then
            VsCodeFileArgument += ':' + IntToStr(Column);
          ExecuteCommandNoWait(ProjectPath, Exe, ['.', '--goto', VsCodeFileArgument],
            [ecNoConsole]);
        end else
          ExecuteCommandNoWait(ProjectPath, Exe, ['.', VsCodeFileArgument],
            [ecNoConsole]);
      end;
    else raise EInternalError.Create('CodeEditor?');
  end;
end;

procedure TProjectForm.ShellListViewDoubleClick(Sender: TObject);

  procedure OpenWithCastleTool(const ToolName: String;
    const SelectedURL: String;
    const Arguments: array of String);
  var
    Exe: String;
  begin
    Exe := FindExeCastleTool(ToolName);
    if Exe = '' then
    begin
      ErrorBox(Format('Cannot find Castle Game Engine tool "%s", opening "%s" failed. Make sure CGE is installed correctly, the tool should be distributed along with engine binary.',
        [ToolName, SelectedURL]));
      Exit;
    end;

    ExecuteCommandNoWait(CreateTemporaryDir, Exe, Arguments);
  end;

  procedure OpenLazarusProject(const FileName: String);
  var
    Exe: String;
  begin
    Exe := FindExeLazarusIDE;
    ExecuteCommandNoWait(CreateTemporaryDir, Exe, [FileName]);
  end;

var
  SelectedFileName, Ext, SelectedURL, RoutedStudioId: String;
  RoutedKind: TCgeCustomAssetKind;
begin
  { Forcefully stop dragging.

    This workarounds LCL error with GTK 2 backend:
    1. if you open another design (xxx.castle-transform
       or xxx.castle-user-interface) by double-clicking (*not* by menu item "open...")
    2. and it causes a dialog box "save this design" (you can answer yes or no,
       doesn't matter)
    3. .. then the dragging remains "true" (even though you're no longer pressing
       down the mouse button).

    This causes weird behavior if you then do some mouse-down + move + mouse-up
    in newly opened design.
    - e.g. mouse look by right-click on any viewport in newly opened design.
    - or left click (mouse down and up) anywhere on UI.
    ... They will all try to drag-and-drop the design you have just opened onto
    itself.

    We also clear SetCaptureControl(nil) here and in ProposeOpenDesign after
    any modal confirmation dialog so that the very first mouse-down on the newly
    opened TCastleControl is delivered immediately without requiring an extra click.
  }
  if DragManager.IsDragging then
  begin
    DragManager.DragStop(false);
    WritelnLog('Forcefully breaking drag-and-drop on double-click to workaround LCL bug, afterwards IsDragging: %s', [
      BoolToStr(DragManager.IsDragging, true)
    ]);
  end;
  SetCaptureControl(nil);

  if ShellListView1.Selected <> nil then
  begin
    SelectedFileName := ShellListView1.GetPathFromItem(ShellListView1.Selected);
    if DirectoryExists(SelectedFileName) then
    begin
      ShellTreeView1.Path := SelectedFileName;
      Exit;
    end;

    SelectedURL := FilenameToUriSafe(SelectedFileName);
    Ext := ExtractFileExt(SelectedFileName);

    { Phase 409: Route UE5-style custom project assets (.castle-bp, .castle-mi,
      .castle-mpc, .castle-bt, .castle-abp, .castle-pcg, .castle-niagara, etc.)
      directly into their owning non-modal Studio tab on double-click. }
    if (Design <> nil) and
       TAssetReferenceRegistry.RouteAssetFileToStudioId(SelectedFileName, RoutedStudioId, RoutedKind) then
    begin
      Design.LaunchStudioById(RoutedStudioId);
      Exit;
    end;

    { Check for images first because TCastleScene can now load images. }
    if LoadImage_FileFilters.Matches(SelectedURL) then
    begin
      OpenWithCastleTool('castle-image-viewer', SelectedURL, [SelectedURL]);
      Exit;
    end;

    { Check for Castle Sprite Sheets, to open them in sprite editor }
    if (UriMimeType(SelectedURL) = 'application/x-castle-sprite-sheet') then
    begin
      if SpriteSheetEditorForm = nil then
        SpriteSheetEditorForm := TSpriteSheetEditorForm.Create(Application);
      SpriteSheetEditorForm.Show;
      SpriteSheetEditorForm.OpenSpriteSheet(SelectedURL, true);
      Exit;
    end;

    if TFileFilterList.Matches(LoadScene_FileFilters, SelectedURL) then
    begin
      OpenWithCastleTool('castle-model-viewer', SelectedURL,
        ['--project', ProjectPathUrl, SelectedURL]);
      Exit;
    end;

    if TFileFilterList.Matches(LoadSound_FileFilters, SelectedURL) then
    begin
      if FindExeCastleTool('castle-audio-player') <> '' then
        OpenWithCastleTool('castle-audio-player', SelectedURL, [SelectedURL])
      else
      begin
        ViewFileFrameUpdate;
        if ViewFileFrame <> nil then
          ViewFileFrame.TogglePlaySound;
      end;
      Exit;
    end;

    if AnsiSameText(Ext, '.castle-user-interface') or
       AnsiSameText(Ext, '.castle-transform') or
       AnsiSameText(Ext, '.castle-component') then
    begin
      ProposeOpenDesign(SelectedURL);
      Exit;
    end;

    if AnsiSameText(Ext, '.pas') or
       AnsiSameText(Ext, '.inc') or
       AnsiSameText(Ext, '.pp') or
       AnsiSameText(Ext, '.lpr') or
       AnsiSameText(Ext, '.dpr') then
    begin
      OpenPascal(SelectedFileName);
      Exit;
    end;

    if AnsiSameText(Ext, '.lpi') then
    begin
      OpenLazarusProject(SelectedFileName);
      Exit;
    end;

    if not OpenDocument(SelectedFileName) then
      ErrorBox(Format('Opening "%s" failed.', [SelectedFileName]));
  end;
end;

procedure TProjectForm.BuildToolCall(const Commands: array of String;
  const RestartOnSuccess: Boolean);

  procedure AddPlatformParameters(const Params: TStrings; const PlatformInfo: TPlatformInfo);
  begin
    if PlatformInfo.UseDefault then
      // do not add extra parameters
      Exit;

    if PlatformInfo.Target <> targetCustom then
    begin
      Params.Add('--target=' + TargetToString(PlatformInfo.Target));
    end else
    begin
      Params.Add('--os=' + OSToString(PlatformInfo.OS));
      Params.Add('--cpu=' + CPUToString(PlatformInfo.CPU));
    end;
  end;

  procedure AddModeParameters(const Params: TStrings);
  var
    ModeString: String;
  begin
    case BuildMode of
      bmDebug  : ModeString := '--mode=debug';
      bmRelease: ModeString := '--mode=release';
      {$ifndef COMPILER_CASE_ANALYSIS}
      else raise EInternalError.Create('BuildMode?');
      {$endif}
    end;
    Params.Add(ModeString);
  end;

  procedure AddCompilerParameters(const Params: TStrings);
  begin
    if Compiler <> DefaultCompiler then
      Params.Add('--compiler=' + CompilerToString(Compiler));
    if MSBuildDontPassEnginePaths then
      Params.Add('--msbuild-dont-pass-engine-paths');
  end;

  procedure AddPackageFormatParameters(const Params: TStrings; const Format: TPackageFormat);
  begin
    if Format <> pfDefault then
      Params.Add('--package-format=' + PackageFormatToString(Format));
  end;

  { Add parameters for "castle-engine run".
    Call it last, because it has to add also "--" that delimits build tool params
    from application params. }
  procedure AddRunParameters(const Params: TStrings);
  begin
    Params.Add('--');
    if ActionRunParameterDisableSound.Checked then
      Params.Add('--no-sound');
    if ActionRunParameterDisableFpsLimit.Checked then
      Params.Add('--no-limit-fps');
    if ActionRunParameterPretendTouchDevice.Checked then
      Params.Add('--pretend-touch-device');
    if ActionRunParameterRequestFullScreen.Checked then
      Params.Add('--fullscreen');
    if ActionRunParameterRequestWindow.Checked then
      Params.Add('--window');
    if ActionRunParameterCapabilitiesForceFixedFunction.Checked then
      Params.Add('--capabilities=force-fixed-function');
    if ActionRunParameterCapabilitiesForceModern.Checked then
      Params.Add('--capabilities=force-modern');
  end;

var
  BuildToolExe, Command: String;
  QueueItem: TAsynchronousProcessQueue.TQueueItem;
begin
  if RunningProcess <> nil then
    raise EInternalError.Create('It should not be possible to call this when RunningProcess <> nil');

  BuildToolExe := FindExeCastleTool('castle-engine');
  if BuildToolExe = '' then
  begin
    ErrorBox('Cannot find build tool (castle-engine). Set the $CASTLE_ENGINE_PATH or $PATH environment variables or place all tools in CGE bin/ subdirectory.');
    Exit;
  end;

  OutputList.Clear;
  PageControlBottom.ActivePage := TabOutput;
  ProcessUpdateTimer.Enabled := true;

  RunningProcess := TAsynchronousProcessQueue.Create;
  RunningProcess.OutputList := OutputList;

  for Command in Commands do
  begin
    QueueItem := TAsynchronousProcessQueue.TQueueItem.Create;
    QueueItem.ExeName := BuildToolExe;
    QueueItem.CurrentDirectory := ProjectPath;
    QueueItem.Parameters.Add(Command);
    if (MenuItemVerboseBuildTool <> nil) and MenuItemVerboseBuildTool.Checked then
      QueueItem.Parameters.Add('--verbose');
    // add --mode=xxx parameter
    if not (
        // we list the few commands that ignore --mode below
        (Command = 'package-source') or
        (Command = 'clean') or
        (Command = 'auto-generate-textures') or
        (Command = 'auto-generate-clean') or
        (Command = 'generate-program') or
        (Command = 'editor') or
        (Command = 'editor-rebuild-if-needed') or
        (Command = 'editor-run') or
        (Command = 'cache') or
        (Command = 'devices')
      ) then
      AddModeParameters(QueueItem.Parameters);
    // add --compiler parameter
    if (Command = 'compile') or
       (Command = 'package') or
       (Command = 'install') or
       (Command = 'uninstall') or
       (Command = 'run') then
      AddCompilerParameters(QueueItem.Parameters);
    // add --target, --os, --cpu parameters
    if (Command = 'compile') or
       (Command = 'run') or
       (Command = 'package') or
       (Command = 'install') or
       (Command = 'uninstall') or
       (Command = 'cache') then
      AddPlatformParameters(QueueItem.Parameters, PlatformsInfo[CurrentPlatformInfo]);
    // add --package-format
    if (Command = 'package') or
       (Command = 'install') then
      AddPackageFormatParameters(QueueItem.Parameters, CurrentPackageFormat);
    // editor always add --fast to package, as its more comfortable for normal development
    if (Command = 'package') then
      QueueItem.Parameters.Add('--fast');
    // add --target, --os, --cpu parameters
    if (Command = 'run') then
      AddRunParameters(QueueItem.Parameters);
    RunningProcess.Queue.Add(QueueItem);
  end;

  if RestartOnSuccess then
    RunningProcess.OnSuccessfullyFinishedAll := @RestartEditor;
  RunningProcess.OnFinished := @BuildToolCallFinished;

  RunningProcess.Start;

  IsRunningChanged;
end;

procedure TProjectForm.RestartEditor(Sender: TObject);
var
  BuildToolExe: String;
begin
  if ProposeSaveDesign then
  begin
    { Run custom editor, and finish current process.
      We use --wait-for-process-exit primarily because on Windows,
      we need to "unlock" the exe, to be able to copy new exe over the old exe
      (otherwise recompiling the custom editor could not just place
      new editor at the same exe).
      It is also sensible on all platforms, to make sure previous editor closes
      stuf (e.g. config files) reliably. }
    BuildToolExe := FindExeCastleTool('castle-engine');
    if BuildToolExe = '' then
    begin
      ErrorBox('Cannot find build tool (castle-engine). Set the $CASTLE_ENGINE_PATH or $PATH environment variables or place all tools in CGE bin/ subdirectory.');
      Exit;
    end;

    ExecuteCommandNoWait(ProjectPath, BuildToolExe,
      ['editor-run', '--gui-errors', '--wait-for-process-exit', IntToStr(CurrentProcessId)],
      [ecNoConsole]);

    { Once ProposeSaveDesign and ExecuteCommandNoWait are both successful,
      we want to terminate ASAP as user is waiting for new editor to run. }
    Application.Terminate;
  end;
end;

procedure TProjectForm.BuildToolCallFinished(Sender: TObject);
begin
  // bring back volume, in case MuteOnRun
  RunningApplication := false;
  SoundEngineSetVolume;
  RefreshFiles(rfFilesInCurrentDir); // show new files created by "package"
end;

procedure TProjectForm.MenuItemAddComponentClick(Sender: TObject);
var
  R: TRegisteredComponent;
begin
  R := TRegisteredComponent(Pointer((Sender as TComponent).Tag));
  Design.AddComponent(R.ComponentClass, R.OnCreate);
end;

procedure TProjectForm.MenuItemDesignNewCustomRootClick(Sender: TObject);
var
  R: TRegisteredComponent;
begin
  if not IsCreatingNewDesignAvailable then
    Exit;

  if ProposeSaveDesign then
  begin
    R := TRegisteredComponent(Pointer((Sender as TComponent).Tag));
    NewDesign(R.ComponentClass, R.OnCreate);
  end;
end;

procedure TProjectForm.IsRunningChanged;
var
  EnableRun: Boolean;
begin
  EnableRun := not IsRunning;

  MenuItemCompile.Enabled := EnableRun;
  MenuItemCompileRun.Enabled := EnableRun;
  MenuItemOnlyRun.Enabled := EnableRun;
  MenuItemClean.Enabled := EnableRun;
  MenuItemPackage.Enabled := EnableRun;
  MenuItemPackageSource.Enabled := EnableRun;
  MenuItemInstall.Enabled := EnableRun;
  MenuItemAutoGenerateTextures.Enabled := EnableRun;
  MenuItemAutoGenerateClean.Enabled := EnableRun;
  MenuItemRestartRebuildEditor.Enabled := EnableRun;
  MenuItemCache.Enabled := EnableRun;
  MenuItemCacheClean.Enabled := EnableRun;
  ActionRegenerateProject.Enabled := EnableRun;
  ActionDevices.Enabled := EnableRun;
  ActionUnInstall.Enabled := EnableRun;

  MenuItemStopProcess.Enabled := not EnableRun;

  // Looks like we need to call this manually
  // (to update because of ActionPlayStopExecute or when process starts/stops independently)
  if Design <> nil then
    Design.ActionPlayStopUpdate(Design.ActionPlayStop);
end;

procedure TProjectForm.UpdateFormCaption(Sender: TObject);
var
  S: String;
begin
  if Design <> nil then
    S := Design.FormCaption
  else
    S := '';
  S := S + SQuoteLCLCaption(ProjectName);
  if InternalCustomComponentsForProject <> '' then
  begin
    if InternalCustomComponentsForProject = ProjectName then
      S := S + ' (With Custom Components)'
    else
      S := S + ' (With Custom Components from ' + InternalCustomComponentsForProject + ')';
  end;
  Caption := S + ' | Castle Game Engine';
end;

function TProjectForm.ProposeSaveDesign: Boolean;
var
  Mr: TModalResult;
  DesignName: String;
begin
  Result := true;

  if Design <> nil then
  begin
    Design.BeforeProposeSaveDesign;
    if Design.DesignModified then
    begin
      if Design.DesignUrl <> '' then
        DesignName := '"' + Design.DesignUrl + '"'
      else
        DesignName := '<unnnamed>';
      Mr := MessageDlg('Save Design',
        'Design ' + DesignName + ' was modified but not saved yet. Save it now?',
        mtConfirmation, mbYesNoCancel, 0);
      case Mr of
        mrYes: MenuItemSaveDesign.Click;
        mrCancel: Result := false;
      end;
    end;
  end;
end;

procedure TProjectForm.OpenProject(const ManifestUrl: String);
begin
  { Below we assume ManifestUrl contains an absolute path,
    otherwise ProjectPathUrl could be '',
    and OpenDesignDialog.InitialDir would be left '' and so on. }

  FreeAndNil(Manifest); // free previous manifest, if any
  Manifest := TCastleManifest.CreateFromUrl(ManifestUrl);

  ProjectName := Manifest.Name;
  ProjectPath := Manifest.Path;
  ProjectPathUrl := Manifest.PathUrl;
  ProjectStandaloneSource := Manifest.StandaloneSource;
  ProjectLazarus := Manifest.LazarusProject;
  ProjectDelphi := Manifest.DelphiProject;

  { Make some fields absolute paths, or empty }
  if ProjectStandaloneSource <> '' then
    ProjectStandaloneSource := CombinePaths(ProjectPath, ProjectStandaloneSource);
  if ProjectLazarus <> '' then
    ProjectLazarus := CombinePaths(ProjectPath, ProjectLazarus);
  if ProjectDelphi <> '' then
    ProjectDelphi := CombinePaths(ProjectPath, ProjectDelphi);

  { override ApplicationData interpretation, and castle-data:/xxx URL,
    while this project is open. }
  ApplicationDataOverride := CombineUri(ProjectPathUrl, 'data/');

  { adjust some InitialDir values to make open dialogs natural }
  OpenDesignDialog.InitialDir := UriToFilenameSafe(ApplicationDataOverride);
  SaveDesignDialog.InitialDir := UriToFilenameSafe(ApplicationDataOverride);
  OpenPascalUnitDialog.InitialDir := ProjectPath;

  ShellTreeView1.Root := ProjectPath;

  // It's too easy to change it visually and forget, so we set it from code
  PageControlBottom.ActivePage := TabFiles;
  IsRunningChanged;

  BuildMode := bmDebug;
  MenuItemModeDebug.Checked := true;

  DesignExistenceChanged;
  UpdateFormCaption(nil); // make form Caption reflect project name (although this is now done also by DesignExistenceChanged)
  UpdateMenuItemDefaultPlatform;

  { Auto-open the last opened design in this project, or the only existing view
    design in the project when only one exists. }
  if Design = nil then
  begin
    if (ProjectName <> '') and
       (UserConfig.GetValue('ProjectForm_LastDesignUrl_' + ProjectName, '') <> '') and
       UriFileExists(UserConfig.GetValue('ProjectForm_LastDesignUrl_' + ProjectName, '')) then
    begin
      try
        OpenDesign(UserConfig.GetValue('ProjectForm_LastDesignUrl_' + ProjectName, ''));
      except
        on E: Exception do
          WritelnWarning('Could not auto-open last project design: ' + E.Message);
      end;
    end else
    if (ProjectViews <> nil) and (ProjectViews.Count = 1) and
       UriFileExists(ProjectViews[0].Url) then
    begin
      try
        OpenDesign(ProjectViews[0].Url);
      except
        on E: Exception do
          WritelnWarning('Could not auto-open single project view design: ' + E.Message);
      end;
    end;
  end;

  if (Manifest.EditorUnits <> '') and
     (ProjectName <> InternalCustomComponentsForProject) then
  begin
    RestartCustomEditorForm.Initialize(ProjectName, ProjectPath);
    case RestartCustomEditorForm.ShowModal of
      mrOK: MenuItemRestartRebuildEditorClick(nil);
      mrYesToAll: RestartEditor(nil);
    end;
    //WritelnWarning('Project uses custom components (declares editor_units in CastleEngineManifest.xml), but this is not a custom editor build.' + NL + 'Use the menu item "Project -> Restart Editor (With Custom Components)" to build and run correct editor.');
  end;
end;

procedure TProjectForm.RefreshAllFiles(Sender: TObject);
begin
  RefreshFiles(rfEverything);
end;

procedure TProjectForm.RefreshFiles(const RefreshNecessary: TRefreshFiles);
var
  DirToRefresh, ErrorStr, TreeViewPath, SavedSelectedFileNameInRoot: String;
  SavedListViewOrigin: TPoint;
begin
  DirToRefresh := CombinePaths(ShellTreeView1.Root, ShellTreeView1.Path);
  if not DirectoryExists(DirToRefresh) then
  begin
    ErrorStr := Format('Directory "%s" no longer exists.', [DirToRefresh]);
    if not ErrorShownRefreshFilesMissingDirectory then
    begin
      { Set it before showing ErrorBox,
        as going back from ErrorBox can again cause this method to be called,
        so it may be in recursive call. }
      ErrorShownRefreshFilesMissingDirectory := true;
      ErrorBox(ErrorStr + NL +
        NL +
        'Further errors about this will be only shown as warnings.');
    end else
      WritelnWarning(ErrorStr);
    Exit;
  end;

  { save and restore selected file when refreshing.
    This way Alt+Tab doesn't deselect file. }
  SavedSelectedFileNameInRoot := ShellListView1.SelectedFileNameInRoot;
  SavedListViewOrigin := ShellListView1.ViewOrigin;
  Inc(ShellListViewUpdating);

  try
    ShellListView1.RefreshContents;

    { It is important to refresh ShellTreeView1 e.g. when new directory
      was added, otherwise user could not navigate
      into newly created directories, since they must exist in ShellTreeView1. }

    case RefreshNecessary of
      { Unfortunately this special implementation of "refresh current dir"
        doesn't work for non-root directories. }
      //rfEverythingInCurrentDir:
      //  ShellTreeView1.Refresh(ShellTreeView1.Selected);
      rfEverythingInCurrentDir, rfEverything:
        begin
          TreeViewPath := ShellTreeView1.Path;
          ShellTreeView1.Refresh(nil);
          ShellTreeView1.Path := TreeViewPath;
        end;
      else ; // no need to do for others
    end;

    ShellListView1.SelectedFileNameInRoot := SavedSelectedFileNameInRoot;
    ShellListView1.ViewOrigin := SavedListViewOrigin;

  finally
    { we update ViewFileFrame after everything is done,
      this way it doesn't blink off/on when doing Alt+Tab }
    Dec(ShellListViewUpdating);
    if ShellListViewUpdating = 0 then
      ViewFileFrameUpdate;
  end;
end;

procedure TProjectForm.MenuItemPlatformChangeClick(Sender: TObject);
var
  Mi: TMenuItem;
begin
  Mi := Sender as TMenuItem;
  CurrentPlatformInfo := Mi.Tag;
  Mi.Checked := true;
end;

procedure TProjectForm.MenuItemPackageFormatChangeClick(Sender: TObject);
var
  Mi: TMenuItem;
begin
  Mi := Sender as TMenuItem;
  CurrentPackageFormat := TPackageFormat(Mi.Tag);
  Mi.Checked := true;
end;

function TProjectForm.CanAddImported(const AddUrl: String): Boolean;
begin
  Result := (Design <> nil) and Design.CanAddImported(AddUrl);
end;

procedure TProjectForm.ShellListExcludedCountChanged(Sender: TObject);
begin
  if (EditFileFilter = nil) or (ShellListView1 = nil) then
    Exit;
  if ShellListView1.ExcludedCount > 0 then
    EditFileFilter.TextHint := Format('Search files in folder (%d shown, %d hidden by ExcludeMask)...', [
      ShellListView1.Items.Count, ShellListView1.ExcludedCount])
  else
    EditFileFilter.TextHint := Format('Search files in folder (%d items, name or *.ext)...', [
      ShellListView1.Items.Count]);
end;

procedure TProjectForm.AddImported(const AddUrl: String);
begin
  if Design <> nil then
  begin
    if Design.AddImported(AddUrl) = nil then
      ErrorBox(Format('Coult not import "%s". Make sure the current design has a viewport selected', [
        UriDisplay(AddUrl)
      ]));
  end;
end;

procedure TProjectForm.UpdateShellListMask;
var
  Query, CombinedMask: String;
begin
  if ShellListView1 = nil then Exit;
  if EditFileFilter <> nil then
    Query := Trim(EditFileFilter.Text)
  else
    Query := '';

  if Query = '' then
    CombinedMask := FCurrentAssetCategoryMask
  else
  begin
    if (Pos('*', Query) <> 0) or (Pos('?', Query) <> 0) then
    begin
      if FCurrentAssetCategoryMask = '' then
        CombinedMask := Query
      else
        CombinedMask := Query + ';' + FCurrentAssetCategoryMask;
    end else
    begin
      if FCurrentAssetCategoryMask = '' then
        CombinedMask := '*' + Query + '*'
      else
        CombinedMask := StringReplace(FCurrentAssetCategoryMask, '*.', '*' + Query + '*.', [rfReplaceAll]);
    end;
  end;

  ShellListView1.Mask := CombinedMask;
end;

procedure TProjectForm.EditFileFilterChange(Sender: TObject);
begin
  UpdateShellListMask;
end;

procedure TProjectForm.BtnAssetFilterClick(Sender: TObject);
var
  TagIndex: Integer;
begin
  if Sender is TComponent then
    TagIndex := TComponent(Sender).Tag
  else
    TagIndex := 0;

  case TagIndex of
    1: FCurrentAssetCategoryMask := '*.gltf;*.glb;*.x3d;*.x3dv;*.wrl;*.obj;*.dae;*.stl;*.md3;*.ifc;*.plist;*.castle-sprite-sheet;*.starling-xml;*.cocos2d-plist';
    2: FCurrentAssetCategoryMask := '*.castle-user-interface;*.castle-transform;*.castle-component';
    3: FCurrentAssetCategoryMask := '*.png;*.jpg;*.jpeg;*.dds;*.ktx;*.tga;*.bmp;*.ppm;*.rgbe;*.webp';
    4: FCurrentAssetCategoryMask := '*.wav;*.ogg';
    5: FCurrentAssetCategoryMask := '*.pas;*.inc;*.pp;*.lpr;*.dpr;*.glsl;*.vs;*.fs';
    else FCurrentAssetCategoryMask := '';
  end;

  UpdateShellListMask;
end;

function TProjectForm.McpGetDesignFrame: TDesignFrame;
begin
  Result := Design;
end;

function TProjectForm.McpGetOutputList: TOutputList;
begin
  Result := OutputList;
end;

function TProjectForm.McpSaveCurrentDesign(out ErrorReason: String): Boolean;
begin
  ErrorReason := '';
  if Design = nil then
  begin
    ErrorReason := 'No design is currently open.';
    Exit(false);
  end;
  if CastleApplicationMode in [appSimulation, appSimulationPaused] then
  begin
    ErrorReason := 'Cannot save design while physics simulation is active.';
    Exit(false);
  end;
  if Design.DesignUrl = '' then
  begin
    ErrorReason := 'Current design has not been saved to a file URL yet; save it once in the editor first.';
    Exit(false);
  end;
  try
    Design.SaveDesign(Design.DesignUrl);
    Result := true;
  except
    on E: Exception do
    begin
      ErrorReason := 'SaveDesign failed: ' + E.Message;
      Result := false;
    end;
  end;
end;

function TProjectForm.McpRunBuildCommand(const CommandName: String;
  out StatusMessage: String): Boolean;
begin
  StatusMessage := '';
  if IsRunning then
  begin
    StatusMessage := 'Another build or run process is already active.';
    Exit(false);
  end;
  if CommandName = 'compile' then
  begin
    BuildToolCall(['compile']);
    StatusMessage := 'Started asynchronous castle-engine compile.';
    Result := true;
  end else
  if CommandName = 'clean' then
  begin
    BuildToolCall(['clean']);
    StatusMessage := 'Started asynchronous castle-engine clean.';
    Result := true;
  end else
  begin
    StatusMessage := 'Unsupported build command "' + CommandName + '" (expected "compile" or "clean").';
    Result := false;
  end;
end;

procedure TProjectForm.CreateMcpServerMenu;
const
  ModeCaptions: array [TMcpAutonomyMode] of String = (
    'Disabled (Reject All Requests)',
    'Read-Only (Inspect Hierarchy, Properties, Screenshot & Logs)',
    'Edit With Undo (Add / Modify / Layout / Delete + Undo)',
    'Full Control (Allow Saving Designs & Compiling Project)'
  );
var
  MiSep: TMenuItem;
  M: TMcpAutonomyMode;
begin
  MenuItemMcpRoot := TMenuItem.Create(MenuItemRun);
  MenuItemMcpRoot.Caption := 'MCP Server (AI Agent Bridge)';
  MenuItemMcpRoot.OnClick := @MenuItemMcpRootClick;
  MenuItemRun.Add(MenuItemMcpRoot);

  MenuItemMcpStatus := TMenuItem.Create(MenuItemMcpRoot);
  MenuItemMcpStatus.Caption := 'Status: Stopped';
  MenuItemMcpStatus.Enabled := false;
  MenuItemMcpRoot.Add(MenuItemMcpStatus);

  MiSep := TMenuItem.Create(MenuItemMcpRoot);
  MiSep.Caption := '-';
  MenuItemMcpRoot.Add(MiSep);

  for M in TMcpAutonomyMode do
  begin
    MenuItemMcpModes[M] := TMenuItem.Create(MenuItemMcpRoot);
    MenuItemMcpModes[M].Caption := ModeCaptions[M];
    MenuItemMcpModes[M].Tag := Ord(M);
    MenuItemMcpModes[M].GroupIndex := 245;
    MenuItemMcpModes[M].RadioItem := true;
    MenuItemMcpModes[M].ShowAlwaysCheckable := true;
    MenuItemMcpModes[M].OnClick := @MenuItemMcpModeClick;
    MenuItemMcpRoot.Add(MenuItemMcpModes[M]);
  end;

  MiSep := TMenuItem.Create(MenuItemMcpRoot);
  MiSep.Caption := '-';
  MenuItemMcpRoot.Add(MiSep);

  MenuItemMcpPort := TMenuItem.Create(MenuItemMcpRoot);
  MenuItemMcpPort.Caption := 'Configure Localhost Port...';
  MenuItemMcpPort.OnClick := @MenuItemMcpPortClick;
  MenuItemMcpRoot.Add(MenuItemMcpPort);

  MenuItemMcpAuthToken := TMenuItem.Create(MenuItemMcpRoot);
  MenuItemMcpAuthToken.Caption := 'Configure Bearer Auth Token...';
  MenuItemMcpAuthToken.OnClick := @MenuItemMcpAuthTokenClick;
  MenuItemMcpRoot.Add(MenuItemMcpAuthToken);

  MenuItemMcpCopyConfig := TMenuItem.Create(MenuItemMcpRoot);
  MenuItemMcpCopyConfig.Caption := 'Copy MCP Client Config JSON (Claude / Cursor / VS Code / Antigravity)';
  MenuItemMcpCopyConfig.OnClick := @MenuItemMcpCopyConfigClick;
  MenuItemMcpRoot.Add(MenuItemMcpCopyConfig);
end;

procedure TProjectForm.UpdateMcpMenuState;
var
  M: TMcpAutonomyMode;
begin
  if (FMcpBridge = nil) or (MenuItemMcpStatus = nil) then
    Exit;
  MenuItemMcpStatus.Caption := 'Status: ' + FMcpBridge.StatusSummary;
  for M in TMcpAutonomyMode do
    if MenuItemMcpModes[M] <> nil then
      MenuItemMcpModes[M].Checked := FMcpBridge.Server.AutonomyMode = M;
  if MenuItemMcpPort <> nil then
    MenuItemMcpPort.Caption := Format('Configure Localhost Port (Current: %d)...',
      [FMcpBridge.Server.Port]);
  if MenuItemMcpAuthToken <> nil then
  begin
    if FMcpBridge.Server.AuthToken <> '' then
      MenuItemMcpAuthToken.Caption := 'Configure Bearer Auth Token (Set)...'
    else
      MenuItemMcpAuthToken.Caption := 'Configure Bearer Auth Token (None)...';
  end;
end;

procedure TProjectForm.MenuItemMcpRootClick(Sender: TObject);
begin
  UpdateMcpMenuState;
end;

procedure TProjectForm.MenuItemMcpModeClick(Sender: TObject);
var
  NewMode: TMcpAutonomyMode;
begin
  if (FMcpBridge = nil) or not (Sender is TComponent) then
    Exit;
  NewMode := TMcpAutonomyMode(Clamped(TComponent(Sender).Tag,
    Ord(Low(TMcpAutonomyMode)), Ord(High(TMcpAutonomyMode))));
  FMcpBridge.ApplyAutonomyMode(NewMode, true);
  UpdateMcpMenuState;
end;

procedure TProjectForm.MenuItemMcpPortClick(Sender: TObject);
var
  PortStr: String;
  ParsedPort: Integer;
begin
  if FMcpBridge = nil then
    Exit;
  PortStr := IntToStr(FMcpBridge.Server.Port);
  if InputQuery('MCP Server Port',
       'Localhost (127.0.0.1) TCP port for Castle Game Engine MCP server (1024..65535):',
       PortStr) then
  begin
    if TryStrToInt(Trim(PortStr), ParsedPort) and (ParsedPort >= 1024) and (ParsedPort <= 65535) then
    begin
      FMcpBridge.ApplyPort(Word(ParsedPort), true);
      UpdateMcpMenuState;
    end else
      ErrorBox('Please enter a valid unprivileged TCP port between 1024 and 65535.');
  end;
end;

procedure TProjectForm.MenuItemMcpAuthTokenClick(Sender: TObject);
var
  TokenStr: String;
begin
  if FMcpBridge = nil then
    Exit;
  TokenStr := FMcpBridge.Server.AuthToken;
  if InputQuery('MCP Bearer Auth Token',
       'Optional Bearer token required in HTTP Authorization header (leave empty to allow any local client):',
       TokenStr) then
  begin
    FMcpBridge.ApplyAuthToken(TokenStr, true);
    UpdateMcpMenuState;
  end;
end;

procedure TProjectForm.MenuItemMcpCopyConfigClick(Sender: TObject);
begin
  if FMcpBridge = nil then
    Exit;
  Clipboard.AsText := FMcpBridge.Server.ClientConfigJson;
  if OutputList <> nil then
    OutputList.AddLine('[MCP] Copied mcpServers client configuration JSON to clipboard (' +
      FMcpBridge.Server.EndpointUrl + ').', okImportantInfo);
end;

procedure TProjectForm.MenuItemDesignSandboxesDiffClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDesignSandboxesAndDiffDialog;
end;

procedure TProjectForm.MenuItemTerrainBrushModeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ToggleTerrainBrushMode;
end;

procedure TProjectForm.MenuItemScatterBrushModeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ToggleScatterBrushMode;
end;

procedure TProjectForm.MenuItemPinScatterInstancesClick(Sender: TObject);
begin
  if Design <> nil then
    Design.TogglePinSelectedScatterInstances;
end;

procedure TProjectForm.MenuItemNprShaderStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNprShaderStudioDialog(false);
end;

procedure TProjectForm.MenuItemLightBudgetOverlayClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ToggleLightBudgetOverlay;
end;

procedure TProjectForm.MenuItemReviewPinsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDesignAnnotationsDialog;
end;

procedure TProjectForm.MenuItemDrop3DReviewPinClick(Sender: TObject);
begin
  if Design <> nil then
    Design.Drop3DAnnotationPinAtCamera;
end;

procedure TProjectForm.WasmPreviewServerLog(const Msg: String);
begin
  if OutputList <> nil then
    OutputList.AddLine(Msg, okInfo);
end;

procedure TProjectForm.CompileWebTargetFromPreviewDialog;
var
  I, WebIdx, SavedIdx: Integer;
begin
  if IsRunning then
  begin
    InfoBox('Another build or run process is currently active.');
    Exit;
  end;
  WebIdx := -1;
  if PlatformsInfo <> nil then
    for I := 0 to PlatformsInfo.Count - 1 do
      if (not PlatformsInfo[I].UseDefault) and (PlatformsInfo[I].Target = targetWeb) then
      begin
        WebIdx := I;
        Break;
      end;

  if WebIdx >= 0 then
  begin
    SavedIdx := CurrentPlatformInfo;
    try
      CurrentPlatformInfo := WebIdx;
      BuildToolCall(['compile']);
    finally
      CurrentPlatformInfo := SavedIdx;
    end;
  end else
    BuildToolCall(['compile']);
end;

procedure TProjectForm.MenuItemWasmPreviewClick(Sender: TObject);
var
  Dlg: TWasmPreviewForm;
begin
  if FWasmPreviewServer = nil then
    Exit;
  if FWasmPreviewServer.DocumentRoot = '' then
    FWasmPreviewServer.DocumentRoot := TWasmBundleProfiler.DefaultDistDirectoryForProject(ProjectPath);
  Dlg := TWasmPreviewForm.CreateDialog(Self, FWasmPreviewServer,
    TWasmBundleProfiler.DefaultDataDirectoryForProject(ProjectPath),
    @CompileWebTargetFromPreviewDialog);
  try
    Dlg.ShowModal;
    UserConfig.SetValue('ProjectForm_WasmPreviewPort', FWasmPreviewServer.Port);
    UserConfig.Save;
  finally
    FreeAndNil(Dlg);
  end;
end;

procedure TProjectForm.MenuItemPrefabOverridesClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPrefabOverridesDialog;
end;

procedure TProjectForm.MenuItemWorldMinimapClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWorldMinimapDialog;
end;

procedure TProjectForm.MenuItemSequencerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSequencerDialog;
end;

procedure TProjectForm.MenuItemStateGraphClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowStateGraphDialog;
end;

procedure TProjectForm.MenuItemParticleStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowParticleStudioDialog;
end;

procedure TProjectForm.MenuItemNavNetworkClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNavNetworkDialog;
end;

procedure TProjectForm.MenuItemAudioMixerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAudioMixerDialog;
end;

procedure TProjectForm.MenuItemAssetGraphClick(Sender: TObject);
var
  Dlg: TAssetGraphForm;
begin
  if Design <> nil then
    Design.ShowAssetGraphDialog
  else if DirectoryExists(CombinePaths(ProjectPath, 'data')) then
  begin
    Dlg := TAssetGraphForm.CreateStudio(Self, CombinePaths(ProjectPath, 'data'), '');
    try
      Dlg.ShowModal;
    finally
      FreeAndNil(Dlg);
    end;
  end;
end;

procedure TProjectForm.MenuItemPostProcessClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPostProcessStudioDialog;
end;

procedure TProjectForm.MenuItemLocalizationClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLocalizationDialog;
end;

procedure TProjectForm.MenuItemResponsiveSimClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowResponsiveSimDialog;
end;

procedure TProjectForm.MenuItemVariantManagerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVariantManagerDialog;
end;

procedure TProjectForm.MenuItemSplineStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSplineStudioDialog;
end;

procedure TProjectForm.MenuItemDecalStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDecalStudioDialog;
end;

procedure TProjectForm.MenuItemTimeOfDayStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTimeOfDayStudioDialog;
end;

procedure TProjectForm.MenuItemDataTableStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDataTableStudioDialog;
end;

procedure TProjectForm.MenuItemModularSnapClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowModularSnapDialog;
end;

procedure TProjectForm.MenuItemDialogueQuestClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDialogueQuestDialog;
end;

procedure TProjectForm.MenuItemWaterStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWaterStudioDialog;
end;

procedure TProjectForm.MenuItemCsgStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCsgStudioDialog;
end;

procedure TProjectForm.MenuItemAbilityStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAbilityStudioDialog;
end;

procedure TProjectForm.MenuItemInputStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowInputStudioDialog;
end;

procedure TProjectForm.MenuItemVirtualCameraClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVirtualCameraDialog;
end;

procedure TProjectForm.MenuItemClothStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowClothStudioDialog;
end;

procedure TProjectForm.MenuItemUtilityAiClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowUtilityAiDialog;
end;

procedure TProjectForm.MenuItemSaveReplayClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSaveReplayDialog;
end;

procedure TProjectForm.MenuItemStudioHubClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowStudioHubDialog;
end;

procedure TProjectForm.MenuItemVehicleStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVehicleStudioDialog;
end;

procedure TProjectForm.MenuItemBlendMontageClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBlendMontageDialog;
end;

procedure TProjectForm.MenuItemEqsStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowEqsStudioDialog;
end;

procedure TProjectForm.MenuItemInventoryStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowInventoryStudioDialog;
end;

procedure TProjectForm.MenuItemNetcodeStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNetcodeStudioDialog;
end;

procedure TProjectForm.MenuItemMetaSoundStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMetaSoundStudioDialog;
end;

procedure TProjectForm.MenuItemTilemapStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTilemapStudioDialog;
end;

procedure TProjectForm.MenuItemVolumetricStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVolumetricStudioDialog;
end;

procedure TProjectForm.MenuItemGeometryScriptClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGeometryScriptDialog;
end;

procedure TProjectForm.MenuItemPlaytestGauntletClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPlaytestGauntletDialog;
end;

procedure TProjectForm.MenuItemMotionMatchingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMotionMatchingDialog;
end;

procedure TProjectForm.MenuItemMassEntityClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMassEntityDialog;
end;

procedure TProjectForm.MenuItemVoxelStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVoxelStudioDialog;
end;

procedure TProjectForm.MenuItemFluidStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFluidStudioDialog;
end;

procedure TProjectForm.MenuItemRagdollStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRagdollStudioDialog;
end;

procedure TProjectForm.MenuItemCommonUiStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCommonUiStudioDialog;
end;

procedure TProjectForm.MenuItemHlodStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowHlodStudioDialog;
end;

procedure TProjectForm.MenuItemRibbonStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRibbonStudioDialog;
end;

procedure TProjectForm.MenuItemSettlementStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSettlementStudioDialog;
end;

procedure TProjectForm.MenuItemTelemetryInsightsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTelemetryInsightsDialog;
end;

procedure TProjectForm.MenuItemStateTreeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowStateTreeDialog;
end;

procedure TProjectForm.MenuItemControlRigClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowControlRigDialog;
end;

procedure TProjectForm.MenuItemSpringArmClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSpringArmDialog;
end;

procedure TProjectForm.MenuItemErosionStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowErosionStudioDialog;
end;

procedure TProjectForm.MenuItemMegaLightsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMegaLightsDialog;
end;

procedure TProjectForm.MenuItemGameplayCueClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGameplayCueDialog;
end;

procedure TProjectForm.MenuItemDataLayersClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDataLayersDialog;
end;

procedure TProjectForm.MenuItemJiggleBoneClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowJiggleBoneDialog;
end;

procedure TProjectForm.MenuItemSoundscapeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSoundscapeDialog;
end;

procedure TProjectForm.MenuItemRegressionHarnessClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRegressionHarnessDialog;
end;

procedure TProjectForm.MenuItemChooserTableClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChooserTableDialog;
end;

procedure TProjectForm.MenuItemGroomStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGroomStudioDialog;
end;

procedure TProjectForm.MenuItemTraversalStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTraversalStudioDialog;
end;

procedure TProjectForm.MenuItemRvtStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRvtStudioDialog;
end;

procedure TProjectForm.MenuItemMoverStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMoverStudioDialog;
end;

procedure TProjectForm.MenuItemCameraRailClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCameraRailDialog;
end;

procedure TProjectForm.MenuItemMeshletStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMeshletStudioDialog;
end;

procedure TProjectForm.MenuItemTetSoftBodyClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTetSoftBodyDialog;
end;

procedure TProjectForm.MenuItemMassTrafficClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMassTrafficDialog;
end;

procedure TProjectForm.MenuItemLiveCookAuditorClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLiveCookAuditorDialog;
end;

procedure TProjectForm.MenuItemSurfaceGiStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSurfaceGiStudioDialog;
end;

procedure TProjectForm.MenuItemContextualAnimClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowContextualAnimDialog;
end;

procedure TProjectForm.MenuItemTargetingStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTargetingStudioDialog;
end;

procedure TProjectForm.MenuItemMutableStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMutableStudioDialog;
end;

procedure TProjectForm.MenuItemRiverStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRiverStudioDialog;
end;

procedure TProjectForm.MenuItemOccluderFaderClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowOccluderFaderDialog;
end;

procedure TProjectForm.MenuItemGameplayDebuggerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGameplayDebuggerDialog;
end;

procedure TProjectForm.MenuItemWindStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWindStudioDialog;
end;

procedure TProjectForm.MenuItemPreloadStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPreloadStudioDialog;
end;

procedure TProjectForm.MenuItemCollabPresenceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCollabPresenceDialog;
end;

procedure TProjectForm.MenuItemSubstrateStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSubstrateStudioDialog;
end;





procedure TProjectForm.MenuItemFireGrid2DClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFireGrid2DDialog;
end;

procedure TProjectForm.MenuItemGameplayMessengerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGameplayMessengerDialog;
end;

procedure TProjectForm.MenuItemOctahedralImpostorClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowOctahedralImpostorDialog;
end;

procedure TProjectForm.MenuItemPoseSnapshotClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPoseSnapshotDialog;
end;

procedure TProjectForm.MenuItemMacroRecorderClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMacroRecorderDialog;
end;





procedure TProjectForm.MenuItemGravityFieldClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGravityFieldDialog;
end;

procedure TProjectForm.MenuItemCloudShadowsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCloudShadowsDialog;
end;




procedure TProjectForm.MenuItemPrefabDiffMergeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPrefabDiffMergeDialog;
end;

procedure TProjectForm.MenuItemBallisticStudioClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBallisticStudioDialog;
end;

procedure TProjectForm.MenuItemAcousticSpaceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAcousticSpaceDialog;
end;








procedure TProjectForm.MenuItemBudgetTreemapClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBudgetTreemapDialog;
end;










procedure TProjectForm.MenuItemLodInstancingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLodInstancingDialog;
end;










procedure TProjectForm.MenuItemShaderComplexityClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowShaderComplexityDialog;
end;

procedure TProjectForm.MenuItemBlueprintEditorClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBlueprintEditorDialog;
end;

procedure TProjectForm.MenuItemPcgGraphClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPcgGraphDialog;
end;

procedure TProjectForm.MenuItemAnimBlueprintClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAnimBlueprintDialog;
end;

procedure TProjectForm.MenuItemBehaviorTreeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBehaviorTreeDialog;
end;

procedure TProjectForm.MenuItemNiagaraStackClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNiagaraStackDialog;
end;

procedure TProjectForm.MenuItemWidgetAnimClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWidgetAnimDialog;
end;

procedure TProjectForm.MenuItemIkRetargeterClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowIkRetargeterDialog;
end;

procedure TProjectForm.MenuItemPhysicsAssetClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPhysicsAssetDialog;
end;

procedure TProjectForm.MenuItemUvEditorClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowUvEditorDialog;
end;

procedure TProjectForm.MenuItemLevelInstanceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLevelInstanceDialog;
end;

procedure TProjectForm.MenuItemMaterialInstanceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMaterialInstanceDialog;
end;

procedure TProjectForm.MenuItemMeshEditorClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMeshEditorDialog;
end;

procedure TProjectForm.MenuItemRecastNavMeshClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRecastNavMeshDialog;
end;

procedure TProjectForm.MenuItemLandscapeLayersClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLandscapeLayersDialog;
end;

procedure TProjectForm.MenuItemBlueprintScsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowBlueprintScsDialog;
end;

procedure TProjectForm.MenuItemVertexPaintClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVertexPaintDialog;
end;

procedure TProjectForm.MenuItemTakeRecorderClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTakeRecorderDialog;
end;

procedure TProjectForm.MenuItemInterchangeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowInterchangeDialog;
end;

procedure TProjectForm.MenuItemLightmassBakerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLightmassBakerDialog;
end;

procedure TProjectForm.MenuItemRemoteControlClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRemoteControlDialog;
end;

procedure TProjectForm.MenuItemDockableWorkspaceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDockableWorkspaceDialog;
end;

procedure TProjectForm.MenuItemSubEditorViewportClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSubEditorViewportDialog;
end;

procedure TProjectForm.MenuItemGltfSkinBindingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGltfSkinBindingDialog;
end;

procedure TProjectForm.MenuItemX3DMeshBufferBindingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowX3DMeshBufferBindingDialog;
end;

procedure TProjectForm.MenuItemGlslEffectCodegenClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGlslEffectCodegenDialog;
end;

procedure TProjectForm.MenuItemPieLiveGraphDebuggerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPieLiveGraphDebuggerDialog;
end;

procedure TProjectForm.MenuItemGpuInstancedBatchesClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGpuInstancedBatchesDialog;
end;

procedure TProjectForm.MenuItemGpuNiagaraRendererClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGpuNiagaraRendererDialog;
end;

procedure TProjectForm.MenuItemAssetReferenceViewerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAssetReferenceViewerDialog;
end;

procedure TProjectForm.MenuItemRhiComputeBridgeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRhiComputeBridgeDialog;
end;

procedure TProjectForm.MenuItemMovieRenderQueueClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMovieRenderQueueDialog;
end;

procedure TProjectForm.MenuItemVirtualShadowMapsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowVirtualShadowMapsDialog;
end;

procedure TProjectForm.MenuItemPcgBiomeCoreClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPcgBiomeCoreDialog;
end;

procedure TProjectForm.MenuItemChaosVisualDebuggerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosVisualDebuggerDialog;
end;

procedure TProjectForm.MenuItemMetaHumanRigLogicClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMetaHumanRigLogicDialog;
end;

procedure TProjectForm.MenuItemModularControlRigClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowModularControlRigDialog;
end;

procedure TProjectForm.MenuItemGameplayCameraSystemClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGameplayCameraSystemDialog;
end;

procedure TProjectForm.MenuItemZenDdcIoStoreClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowZenDdcIoStoreDialog;
end;

procedure TProjectForm.MenuItemPixelStreaming2Click(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPixelStreaming2Dialog;
end;

procedure TProjectForm.MenuItemFunctionalTestFrontendClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFunctionalTestFrontendDialog;
end;

procedure TProjectForm.MenuItemDataflowFractureClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDataflowFractureDialog;
end;

procedure TProjectForm.MenuItemChaosClothPanelClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosClothPanelDialog;
end;

procedure TProjectForm.MenuItemNaniteTessellationClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNaniteTessellationDialog;
end;

procedure TProjectForm.MenuItemHeterogeneousVolumesClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowHeterogeneousVolumesDialog;
end;

procedure TProjectForm.MenuItemSkeletalDeformerMlClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSkeletalDeformerMlDialog;
end;

procedure TProjectForm.MenuItemNDisplayIcvfxClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNDisplayIcvfxDialog;
end;

procedure TProjectForm.MenuItemDmxLightingConsoleClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDmxLightingConsoleDialog;
end;

procedure TProjectForm.MenuItemZoneGraphSmartObjectsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowZoneGraphSmartObjectsDialog;
end;

procedure TProjectForm.MenuItemWorldPartition2dGridClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWorldPartition2dGridDialog;
end;

procedure TProjectForm.MenuItemUnrealHordeUbaClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowUnrealHordeUbaDialog;
end;

procedure TProjectForm.MenuItemUsdStageLayerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowUsdStageLayerDialog;
end;

procedure TProjectForm.MenuItemComposurePlateClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowComposurePlateDialog;
end;

procedure TProjectForm.MenuItemMotionDesignClonerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMotionDesignClonerDialog;
end;

procedure TProjectForm.MenuItemChaosModularVehicleClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosModularVehicleDialog;
end;

procedure TProjectForm.MenuItemWaterBuoyancyPontoonsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWaterBuoyancyPontoonsDialog;
end;

procedure TProjectForm.MenuItemNiagaraFluidsGrid3dClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNiagaraFluidsGrid3dDialog;
end;

procedure TProjectForm.MenuItemMassAvoidanceLodClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMassAvoidanceLodDialog;
end;

procedure TProjectForm.MenuItemMotionWarpingWindowsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMotionWarpingWindowsDialog;
end;

procedure TProjectForm.MenuItemWidgetReflectorSlateClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowWidgetReflectorSlateDialog;
end;

procedure TProjectForm.MenuItemZenCookOnTheFlyClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowZenCookOnTheFlyDialog;
end;

procedure TProjectForm.MenuItemPathTracerReferenceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPathTracerReferenceDialog;
end;

procedure TProjectForm.MenuItemLandscapeGrassWpoClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLandscapeGrassWpoDialog;
end;

procedure TProjectForm.MenuItemRbfPoseDriverClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRbfPoseDriverDialog;
end;

procedure TProjectForm.MenuItemAudioInsightsModulationClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAudioInsightsModulationDialog;
end;

procedure TProjectForm.MenuItemNavMeshInvokerPoolClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNavMeshInvokerPoolDialog;
end;

procedure TProjectForm.MenuItemDataValidationGateClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDataValidationGateDialog;
end;

procedure TProjectForm.MenuItemPcgSubdivisionGrammarClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPcgSubdivisionGrammarDialog;
end;

procedure TProjectForm.MenuItemSequencerTimeWarpLayersClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSequencerTimeWarpLayersDialog;
end;

procedure TProjectForm.MenuItemLumenCardAtlasClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLumenCardAtlasDialog;
end;

procedure TProjectForm.MenuItemMemoryInsightsLlmClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMemoryInsightsLlmDialog;
end;

procedure TProjectForm.MenuItemSvtVirtualTexturePoolClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSvtVirtualTexturePoolDialog;
end;

procedure TProjectForm.MenuItemChaosCachePlayerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosCachePlayerDialog;
end;

procedure TProjectForm.MenuItemNaniteSkeletalSkinningClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNaniteSkeletalSkinningDialog;
end;

procedure TProjectForm.MenuItemPsoPrecacheBundlingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPsoPrecacheBundlingDialog;
end;

procedure TProjectForm.MenuItemInstancedStructBagClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowInstancedStructBagDialog;
end;

procedure TProjectForm.MenuItemModelingCageBakerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowModelingCageBakerDialog;
end;

procedure TProjectForm.MenuItemAnimNextScheduleClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAnimNextScheduleDialog;
end;

procedure TProjectForm.MenuItemColorCorrectRegionsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowColorCorrectRegionsDialog;
end;

procedure TProjectForm.MenuItemElectraImgMediaExrClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowElectraImgMediaExrDialog;
end;

procedure TProjectForm.MenuItemAssetAuditPakchunkClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAssetAuditPakchunkDialog;
end;

procedure TProjectForm.MenuItemDaySequenceVaultClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDaySequenceVaultDialog;
end;

procedure TProjectForm.MenuItemMetaHumanAnimatorSolveClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMetaHumanAnimatorSolveDialog;
end;

procedure TProjectForm.MenuItemTextureGraphBakerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTextureGraphBakerDialog;
end;

procedure TProjectForm.MenuItemRewindDebuggerTraceClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRewindDebuggerTraceDialog;
end;

procedure TProjectForm.MenuItemSwitchboardConcertClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSwitchboardConcertDialog;
end;

procedure TProjectForm.MenuItemNetworkInsightsPushModelClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNetworkInsightsPushModelDialog;
end;

procedure TProjectForm.MenuItemPixelInspectorRdgClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPixelInspectorRdgDialog;
end;

procedure TProjectForm.MenuItemPcgGpuComputeHlslClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowPcgGpuComputeHlslDialog;
end;

procedure TProjectForm.MenuItemMaterialAnalyzerVgprClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMaterialAnalyzerVgprDialog;
end;

procedure TProjectForm.MenuItemProjectLauncherDlcClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowProjectLauncherDlcDialog;
end;

procedure TProjectForm.MenuItemAnimationWarpingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAnimationWarpingDialog;
end;

procedure TProjectForm.MenuItemSkeletalMergeAnimSharingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSkeletalMergeAnimSharingDialog;
end;

procedure TProjectForm.MenuItemSubstrateGlintLutClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSubstrateGlintLutDialog;
end;

procedure TProjectForm.MenuItemSparseVolumeTexVdbClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSparseVolumeTexVdbDialog;
end;

procedure TProjectForm.MenuItemChaosFleshMusclesClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosFleshMusclesDialog;
end;

procedure TProjectForm.MenuItemAudioMotorSimRpmClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAudioMotorSimRpmDialog;
end;

procedure TProjectForm.MenuItemChaosNetworkedPhysicsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosNetworkedPhysicsDialog;
end;

procedure TProjectForm.MenuItemCameraLensFileFizClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCameraLensFileFizDialog;
end;

procedure TProjectForm.MenuItemRigVmBytecodeOptClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowRigVmBytecodeOptDialog;
end;

procedure TProjectForm.MenuItemCsvProfilerPerfReportClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCsvProfilerPerfReportDialog;
end;

procedure TProjectForm.MenuItemTemporalSuperResClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTemporalSuperResDialog;
end;

procedure TProjectForm.MenuItemFastGeoStreamingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFastGeoStreamingDialog;
end;

procedure TProjectForm.MenuItemLumenHwrtHitLightingClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLumenHwrtHitLightingDialog;
end;

procedure TProjectForm.MenuItemGasPredictionKeyClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowGasPredictionKeyDialog;
end;

procedure TProjectForm.MenuItemControlRigPhysicsClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowControlRigPhysicsDialog;
end;

procedure TProjectForm.MenuItemCommonLoadingScreenClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCommonLoadingScreenDialog;
end;

procedure TProjectForm.MenuItemMassReplicationBubbleClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMassReplicationBubbleDialog;
end;

procedure TProjectForm.MenuItemDynamicMeshBvhSculptClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDynamicMeshBvhSculptDialog;
end;

procedure TProjectForm.MenuItemChaosVehicleAeroThermClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowChaosVehicleAeroThermDialog;
end;

procedure TProjectForm.MenuItemAutomationDriverSlateClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowAutomationDriverSlateDialog;
end;

procedure TProjectForm.MenuItemMovieRenderGraphClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMovieRenderGraphDialog;
end;

procedure TProjectForm.MenuItemLiveLinkHubRouterClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLiveLinkHubRouterDialog;
end;

procedure TProjectForm.MenuItemCharacterTrajectoryPredClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowCharacterTrajectoryPredDialog;
end;

procedure TProjectForm.MenuItemMetaSoundBuilderGraphClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMetaSoundBuilderGraphDialog;
end;

procedure TProjectForm.MenuItemLandscapePatchStackClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowLandscapePatchStackDialog;
end;

procedure TProjectForm.MenuItemNiagaraVectorVmSimdClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowNiagaraVectorVmSimdDialog;
end;

procedure TProjectForm.MenuItemEnhancedInputComboAuditClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowEnhancedInputComboAuditDialog;
end;

procedure TProjectForm.MenuItemSlatePostBufferBlurClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowSlatePostBufferBlurDialog;
end;

procedure TProjectForm.MenuItemTaskGraphSchedulerProfClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowTaskGraphSchedulerProfDialog;
end;

procedure TProjectForm.MenuItemIoStoreOnDemandHttpClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowIoStoreOnDemandHttpDialog;
end;

procedure TProjectForm.MenuItemMaterialGraphClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowMaterialGraphDialog;
end;

procedure TProjectForm.MenuItemFrameProfilerClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFrameProfilerDialog;
end;

procedure TProjectForm.MenuItemDestructibleClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowDestructibleDialog;
end;

procedure TProjectForm.MenuItemIkRigClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowIkRigDialog;
end;

procedure TProjectForm.MenuItemFoliageBiomeClick(Sender: TObject);
begin
  if Design <> nil then
    Design.ShowFoliageBiomeDialog;
end;

initialization
  // initialize CGE log
  ApplicationProperties.ApplicationName := 'castle-editor';
  // Useful for testing of custom editor run by "Restart Editor", to see the log easily on Unix
  // LogFileName := FileNameAutoInc('/tmp/castle-editor-%d.log');
  InitializeLog;
end.

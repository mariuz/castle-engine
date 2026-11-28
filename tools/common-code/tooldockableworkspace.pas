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

{ Unreal Engine 5.5-style Non-Modal Multi-Tab Workspace & Layout Manager
  (Slate FTabManager / FLayoutSaveRestore / Ctrl+Space Content Drawer Parity)
  supporting idempotent non-modal studio tab invocation, pinned tab protection,
  multi-monitor floating window tear-off & re-docking, live Viewport/Outliner
  selection-to-studio context routing, 6 built-in UE5 Workspace Layout Presets,
  and named custom JSON layout save/load (Phase 401 — Horizon 14). }
unit ToolDockableWorkspace;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, fpjson, jsonparser,
  CastleUtils, CastleClassUtils, CastleTransform,
  ToolStudioHub;

type
  TWorkspaceLayoutPreset = (
    wlpUe5DefaultEditor,
    wlpUe4ClassicLayout,
    wlpScriptingAndBlueprints,
    wlpAnimationAndRigging,
    wlpMaterialsAndLookDev,
    wlpWorldBuildingAndPcg
  );

  TWorkspaceDockZone = (
    wdzCenterTabStack,
    wdzRightInspectorStack,
    wdzBottomDrawerStack,
    wdzLeftUtilityStack,
    wdzFloatingSecondaryWindow
  );

  TDockStudioTabEntry = record
    StudioId: String;
    DisplayTitle: String;
    ShortBadge: String;
    DockZone: TWorkspaceDockZone;
    IsPinned: Boolean;
    IsFloatingWindow: Boolean;
    FloatLeft, FloatTop, FloatWidth, FloatHeight: Integer;
    ActivationCount: Integer;
    BoundComponentName: String;
  end;
  TDockStudioTabEntryArray = array of TDockStudioTabEntry;

  TSavedWorkspaceLayout = record
    LayoutName: String;
    SerializedJson: String;
  end;
  TSavedWorkspaceLayoutArray = array of TSavedWorkspaceLayout;

  TWorkspaceSelectionSyncEvent = procedure(const SelectedComp: TComponent;
    const RecommendedStudioId: String) of object;

  TDockableWorkspaceManager = class
  private
    class var FSharedWorkspace: TDockableWorkspaceManager;
  private
    FActivePreset: TWorkspaceLayoutPreset;
    FActiveLayoutName: String;
    FNonModalStudiosEnabled: Boolean;
    FAutoSyncTabsOnSelection: Boolean;

    { UE5 Ctrl+Space Content Drawer state }
    FContentDrawerOpen: Boolean;
    FContentDrawerPinnedInLayout: Boolean;

    { Panel split ratios (0..1) }
    FCenterViewportRatioW: Single;
    FRightOutlinerSplitH: Single;
    FBottomDrawerHeightPx: Integer;

    FOpenTabs: TDockStudioTabEntryArray;
    FActiveTabStudioId: String;
    FSavedCustomLayouts: TSavedWorkspaceLayoutArray;

    FLastSelectedComponentName: String;
    FLastSelectedClassName: String;
    FRecommendedContextStudioId: String;
    FSelectionSyncCount: Integer;
    FOnSelectionSync: TWorkspaceSelectionSyncEvent;
  public
    class function SharedWorkspace: TDockableWorkspaceManager; static;
    class destructor DestroyShared;

    constructor Create;
    procedure ResetToUe5Default;

    class function ResolveContextStudioForComponent(const AComp: TComponent): String; static;

    { Built-in UE5 Workspace Layout Presets & Custom Named Layouts }
    procedure ApplyLayoutPreset(const APreset: TWorkspaceLayoutPreset);
    procedure SaveCustomNamedLayout(const ALayoutName: String);
    function LoadCustomNamedLayout(const ALayoutName: String): Boolean;
    function ExportLayoutJson: String;
    function ImportLayoutJson(const AJsonStr: String): Boolean;

    { Slate FTabManager::TryInvokeTab idempotent non-modal tab lifecycle }
    function FindOpenTabIndex(const AStudioId: String): Integer;
    function OpenOrFocusTab(const AStudioId: String;
      const ADockZone: TWorkspaceDockZone = wdzCenterTabStack;
      const APinned: Boolean = False): Integer;
    function CloseTab(const AStudioId: String; const AForceClosePinned: Boolean = False): Boolean;
    function CloseAllUnpinnedTabs: Integer;
    procedure CloseAllTabs;
    procedure SetTabPinned(const AStudioId: String; const APinned: Boolean);

    { Multi-monitor tear-off floating window & re-docking }
    function TearOffTabToFloatingWindow(const AStudioId: String;
      const ALeft: Integer = 180; const ATop: Integer = 110;
      const AWidth: Integer = 1280; const AHeight: Integer = 740): Boolean;
    function RedockFloatingTab(const AStudioId: String;
      const ADockZone: TWorkspaceDockZone = wdzCenterTabStack): Boolean;

    { UE5 Ctrl+Space Content Drawer slide-up & auto-hide on viewport click }
    procedure ToggleContentDrawerCtrlSpace;
    procedure SetContentDrawerPinnedInLayout(const APinned: Boolean);
    procedure NotifyViewportClicked;

    { Live Viewport / Outliner selection synchronization }
    procedure NotifySelectionChanged(const ASelectedComp: TComponent);

    function OpenTabCount: Integer;
    function FloatingTabCount: Integer;
    function PinnedTabCount: Integer;
    function CustomSavedLayoutCount: Integer;
    function WorkspaceSummaryBadge: String;
    function GenerateMarkdownReport: String;

    property ActivePreset: TWorkspaceLayoutPreset read FActivePreset;
    property ActiveLayoutName: String read FActiveLayoutName;
    property NonModalStudiosEnabled: Boolean
      read FNonModalStudiosEnabled write FNonModalStudiosEnabled;
    property AutoSyncTabsOnSelection: Boolean
      read FAutoSyncTabsOnSelection write FAutoSyncTabsOnSelection;
    property ContentDrawerOpen: Boolean read FContentDrawerOpen;
    property ContentDrawerPinnedInLayout: Boolean read FContentDrawerPinnedInLayout;
    property CenterViewportRatioW: Single read FCenterViewportRatioW write FCenterViewportRatioW;
    property RightOutlinerSplitH: Single read FRightOutlinerSplitH write FRightOutlinerSplitH;
    property BottomDrawerHeightPx: Integer read FBottomDrawerHeightPx write FBottomDrawerHeightPx;
    property OpenTabs: TDockStudioTabEntryArray read FOpenTabs;
    property ActiveTabStudioId: String read FActiveTabStudioId;
    property SavedCustomLayouts: TSavedWorkspaceLayoutArray read FSavedCustomLayouts;
    property LastSelectedComponentName: String read FLastSelectedComponentName;
    property LastSelectedClassName: String read FLastSelectedClassName;
    property RecommendedContextStudioId: String read FRecommendedContextStudioId;
    property SelectionSyncCount: Integer read FSelectionSyncCount;
    property OnSelectionSync: TWorkspaceSelectionSyncEvent
      read FOnSelectionSync write FOnSelectionSync;
  end;

function WorkspacePresetDisplayName(const APreset: TWorkspaceLayoutPreset): String;
function WorkspaceDockZoneDisplayName(const AZone: TWorkspaceDockZone): String;

implementation

uses
  CastleBlueprint, CastleBlueprintScs, CastlePcgGraph, CastleAnimBlueprint,
  CastleBehaviorTree, CastleNiagaraStack, CastleWidgetAnim, CastleIkRetargeter,
  CastlePhysicsAsset, CastleUvEditor, CastleLevelInstance, CastleMaterialInstance,
  CastleMeshEditor, CastleRecastNavMesh, CastleLandscapeLayers, CastleVertexPaint,
  CastleTakeRecorder, CastleInterchange, CastleLightmassBaker, CastleRemoteControl,
  CastleMaterialGraph, CastleSubstrateMaterial, CastleStateTree, CastleSequencer;

function WorkspacePresetDisplayName(const APreset: TWorkspaceLayoutPreset): String;
begin
  case APreset of
    wlpUe5DefaultEditor:       Result := 'UE5 Default Editor Layout (Ctrl+Space Auto-Hide Drawer)';
    wlpUe4ClassicLayout:       Result := 'UE4 Classic Layout (Pinned Bottom Content Browser)';
    wlpScriptingAndBlueprints: Result := 'Scripting & Blueprints (EventGraph + SCS + BehaviorTree)';
    wlpAnimationAndRigging:    Result := 'Animation & Rigging (AnimBP + IK Retargeter + PhAT)';
    wlpMaterialsAndLookDev:    Result := 'Materials & Look-Dev (MatInstance + Lightmass + RemoteWeb)';
    wlpWorldBuildingAndPcg:    Result := 'World Building & PCG (Landscape + PCG Graph + Recast 3D)';
  end;
end;

function WorkspaceDockZoneDisplayName(const AZone: TWorkspaceDockZone): String;
begin
  case AZone of
    wdzCenterTabStack:          Result := 'Center Viewport Tab Well';
    wdzRightInspectorStack:     Result := 'Right Details / Inspector Stack';
    wdzBottomDrawerStack:       Result := 'Bottom Shelf / Timeline Stack';
    wdzLeftUtilityStack:        Result := 'Left Place-Actors / Tool Shelf';
    wdzFloatingSecondaryWindow: Result := 'Floating Tear-Off Monitor Window';
  end;
end;

{ TDockableWorkspaceManager }

class function TDockableWorkspaceManager.SharedWorkspace: TDockableWorkspaceManager;
begin
  if FSharedWorkspace = nil then
    FSharedWorkspace := TDockableWorkspaceManager.Create;
  Result := FSharedWorkspace;
end;

class destructor TDockableWorkspaceManager.DestroyShared;
begin
  FreeAndNil(FSharedWorkspace);
end;

constructor TDockableWorkspaceManager.Create;
begin
  inherited Create;
  ResetToUe5Default;
end;

procedure TDockableWorkspaceManager.ResetToUe5Default;
begin
  FNonModalStudiosEnabled := True;
  FAutoSyncTabsOnSelection := True;
  FSelectionSyncCount := 0;
  FLastSelectedComponentName := '';
  FLastSelectedClassName := '';
  FRecommendedContextStudioId := '';
  SetLength(FSavedCustomLayouts, 0);
  ApplyLayoutPreset(wlpUe5DefaultEditor);
end;

class function TDockableWorkspaceManager.ResolveContextStudioForComponent(
  const AComp: TComponent): String;
begin
  Result := '';
  if AComp = nil then Exit;
  if AComp is TCastleBlueprint then Exit('blueprint_editor');
  if AComp is TCastleBlueprintScsActor then Exit('blueprint_scs_viewport');
  if AComp is TCastlePcgGraph then Exit('pcg_graph');
  if AComp is TCastleAnimBlueprint then Exit('anim_blueprint');
  if AComp is TCastleBehaviorTree then Exit('behavior_tree');
  if AComp is TCastleNiagaraSystem then Exit('niagara_stack');
  if AComp is TCastleWidgetAnimator then Exit('umg_widget_anim');
  if AComp is TCastleIkRetargeter then Exit('ik_retargeter');
  if AComp is TCastlePhysicsAsset then Exit('physics_asset_phat');
  if AComp is TCastleUvEditorMesh then Exit('uv_editor');
  if AComp is TCastleLevelInstance then Exit('level_instance_ofpa');
  if (AComp is TCastleMaterialInstance) or (AComp is TCastleMaterialParameterCollection) then
    Exit('material_instance');
  if AComp is TCastleMeshEditorAsset then Exit('static_skeletal_mesh_editor');
  if AComp is TCastleRecastNavMesh then Exit('recast_navmesh');
  if AComp is TCastleLandscapeLayerTerrain then Exit('landscape_layers_splines');
  if AComp is TCastleVertexPaintMesh then Exit('mesh_vertex_paint');
  if AComp is TCastleTakeRecorder then Exit('take_recorder_livelink');
  if AComp is TCastleInterchangePipeline then Exit('interchange_pipeline');
  if AComp is TCastleLightmassBaker then Exit('lightmass_baker');
  if AComp is TCastleRemoteControlPreset then Exit('remote_control_preset');
  if AComp is TCastleMaterialGraph then Exit('material_graph');
  if AComp is TCastleSubstrateMaterial then Exit('substrate_studio');
  if AComp is TCastleStateTreeBehavior then Exit('state_tree');
  if AComp is TCastleSequencePlayer then Exit('sequencer');
end;

procedure TDockableWorkspaceManager.ApplyLayoutPreset(
  const APreset: TWorkspaceLayoutPreset);
begin
  FActivePreset := APreset;
  FActiveLayoutName := WorkspacePresetDisplayName(APreset);
  CloseAllTabs;

  case APreset of
    wlpUe5DefaultEditor:
      begin
        FCenterViewportRatioW := 0.74;
        FRightOutlinerSplitH := 0.42;
        FBottomDrawerHeightPx := 240;
        FContentDrawerPinnedInLayout := False;
        FContentDrawerOpen := False;
      end;

    wlpUe4ClassicLayout:
      begin
        FCenterViewportRatioW := 0.72;
        FRightOutlinerSplitH := 0.45;
        FBottomDrawerHeightPx := 260;
        FContentDrawerPinnedInLayout := True;
        FContentDrawerOpen := True;
      end;

    wlpScriptingAndBlueprints:
      begin
        FCenterViewportRatioW := 0.68;
        FRightOutlinerSplitH := 0.40;
        FBottomDrawerHeightPx := 220;
        FContentDrawerPinnedInLayout := False;
        FContentDrawerOpen := False;
        OpenOrFocusTab('blueprint_editor', wdzCenterTabStack, True);
        OpenOrFocusTab('blueprint_scs_viewport', wdzCenterTabStack, False);
        OpenOrFocusTab('behavior_tree', wdzRightInspectorStack, False);
        FActiveTabStudioId := 'blueprint_editor';
      end;

    wlpAnimationAndRigging:
      begin
        FCenterViewportRatioW := 0.68;
        FRightOutlinerSplitH := 0.40;
        FBottomDrawerHeightPx := 240;
        FContentDrawerPinnedInLayout := False;
        FContentDrawerOpen := False;
        OpenOrFocusTab('anim_blueprint', wdzCenterTabStack, True);
        OpenOrFocusTab('ik_retargeter', wdzCenterTabStack, False);
        OpenOrFocusTab('physics_asset_phat', wdzRightInspectorStack, False);
        FActiveTabStudioId := 'anim_blueprint';
      end;

    wlpMaterialsAndLookDev:
      begin
        FCenterViewportRatioW := 0.70;
        FRightOutlinerSplitH := 0.44;
        FBottomDrawerHeightPx := 230;
        FContentDrawerPinnedInLayout := True;
        FContentDrawerOpen := True;
        OpenOrFocusTab('material_instance', wdzCenterTabStack, True);
        OpenOrFocusTab('lightmass_baker', wdzCenterTabStack, False);
        OpenOrFocusTab('remote_control_preset', wdzRightInspectorStack, False);
        FActiveTabStudioId := 'material_instance';
      end;

    wlpWorldBuildingAndPcg:
      begin
        FCenterViewportRatioW := 0.72;
        FRightOutlinerSplitH := 0.42;
        FBottomDrawerHeightPx := 240;
        FContentDrawerPinnedInLayout := False;
        FContentDrawerOpen := False;
        OpenOrFocusTab('landscape_layers_splines', wdzCenterTabStack, True);
        OpenOrFocusTab('pcg_graph', wdzBottomDrawerStack, False);
        OpenOrFocusTab('recast_navmesh', wdzRightInspectorStack, False);
        FActiveTabStudioId := 'landscape_layers_splines';
      end;
  end;
end;

function TDockableWorkspaceManager.FindOpenTabIndex(const AStudioId: String): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FOpenTabs) do
    if SameText(FOpenTabs[I].StudioId, AStudioId) then
      Exit(I);
  Result := -1;
end;

function TDockableWorkspaceManager.OpenOrFocusTab(const AStudioId: String;
  const ADockZone: TWorkspaceDockZone; const APinned: Boolean): Integer;
var
  CatEntry: TStudioCatalogEntry;
begin
  if Trim(AStudioId) = '' then Exit(-1);

  Result := FindOpenTabIndex(AStudioId);
  if Result >= 0 then
  begin
    Inc(FOpenTabs[Result].ActivationCount);
    if APinned then
      FOpenTabs[Result].IsPinned := True;
    FActiveTabStudioId := FOpenTabs[Result].StudioId;
    Exit(Result);
  end;

  Result := Length(FOpenTabs);
  SetLength(FOpenTabs, Result + 1);
  FOpenTabs[Result] := Default(TDockStudioTabEntry);
  FOpenTabs[Result].StudioId := AStudioId;
  if TStudioHubManager.FindStudioById(AStudioId, CatEntry) then
  begin
    FOpenTabs[Result].DisplayTitle := CatEntry.Title;
    FOpenTabs[Result].ShortBadge := CatEntry.ShortBadge;
  end else
  begin
    FOpenTabs[Result].DisplayTitle := AStudioId;
    FOpenTabs[Result].ShortBadge := AStudioId;
  end;
  FOpenTabs[Result].DockZone := ADockZone;
  FOpenTabs[Result].IsPinned := APinned;
  FOpenTabs[Result].IsFloatingWindow := (ADockZone = wdzFloatingSecondaryWindow);
  FOpenTabs[Result].FloatLeft := 160 + Result * 28;
  FOpenTabs[Result].FloatTop := 96 + Result * 24;
  FOpenTabs[Result].FloatWidth := 1280;
  FOpenTabs[Result].FloatHeight := 740;
  FOpenTabs[Result].ActivationCount := 1;
  FOpenTabs[Result].BoundComponentName := FLastSelectedComponentName;
  FActiveTabStudioId := AStudioId;
end;

function TDockableWorkspaceManager.CloseTab(const AStudioId: String;
  const AForceClosePinned: Boolean): Boolean;
var
  Idx, I: Integer;
begin
  Idx := FindOpenTabIndex(AStudioId);
  if Idx < 0 then Exit(False);
  if FOpenTabs[Idx].IsPinned and (not AForceClosePinned) then
    Exit(False);

  for I := Idx to High(FOpenTabs) - 1 do
    FOpenTabs[I] := FOpenTabs[I + 1];
  SetLength(FOpenTabs, Length(FOpenTabs) - 1);

  if SameText(FActiveTabStudioId, AStudioId) then
  begin
    if Length(FOpenTabs) > 0 then
      FActiveTabStudioId := FOpenTabs[High(FOpenTabs)].StudioId
    else
      FActiveTabStudioId := '';
  end;
  Result := True;
end;

function TDockableWorkspaceManager.CloseAllUnpinnedTabs: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := High(FOpenTabs) downto 0 do
    if not FOpenTabs[I].IsPinned then
      if CloseTab(FOpenTabs[I].StudioId, False) then
        Inc(Result);
end;

procedure TDockableWorkspaceManager.CloseAllTabs;
begin
  SetLength(FOpenTabs, 0);
  FActiveTabStudioId := '';
end;

procedure TDockableWorkspaceManager.SetTabPinned(const AStudioId: String;
  const APinned: Boolean);
var
  Idx: Integer;
begin
  Idx := FindOpenTabIndex(AStudioId);
  if Idx >= 0 then
    FOpenTabs[Idx].IsPinned := APinned;
end;

function TDockableWorkspaceManager.TearOffTabToFloatingWindow(
  const AStudioId: String;
  const ALeft, ATop, AWidth, AHeight: Integer): Boolean;
var
  Idx: Integer;
begin
  Idx := FindOpenTabIndex(AStudioId);
  if Idx < 0 then Exit(False);
  FOpenTabs[Idx].DockZone := wdzFloatingSecondaryWindow;
  FOpenTabs[Idx].IsFloatingWindow := True;
  FOpenTabs[Idx].FloatLeft := ALeft;
  FOpenTabs[Idx].FloatTop := ATop;
  FOpenTabs[Idx].FloatWidth := Max(360, AWidth);
  FOpenTabs[Idx].FloatHeight := Max(260, AHeight);
  FActiveTabStudioId := FOpenTabs[Idx].StudioId;
  Result := True;
end;

function TDockableWorkspaceManager.RedockFloatingTab(const AStudioId: String;
  const ADockZone: TWorkspaceDockZone): Boolean;
var
  Idx: Integer;
  TargetZone: TWorkspaceDockZone;
begin
  Idx := FindOpenTabIndex(AStudioId);
  if Idx < 0 then Exit(False);
  if ADockZone = wdzFloatingSecondaryWindow then
    TargetZone := wdzCenterTabStack
  else
    TargetZone := ADockZone;
  FOpenTabs[Idx].DockZone := TargetZone;
  FOpenTabs[Idx].IsFloatingWindow := False;
  Result := True;
end;

procedure TDockableWorkspaceManager.ToggleContentDrawerCtrlSpace;
begin
  if FContentDrawerPinnedInLayout then
    FContentDrawerOpen := True
  else
    FContentDrawerOpen := not FContentDrawerOpen;
end;

procedure TDockableWorkspaceManager.SetContentDrawerPinnedInLayout(
  const APinned: Boolean);
begin
  FContentDrawerPinnedInLayout := APinned;
  if APinned then
    FContentDrawerOpen := True;
end;

procedure TDockableWorkspaceManager.NotifyViewportClicked;
begin
  { UE5 behavior: unpinned Ctrl+Space Content Drawer auto-hides when clicking 3D Viewport! }
  if not FContentDrawerPinnedInLayout then
    FContentDrawerOpen := False;
end;

procedure TDockableWorkspaceManager.NotifySelectionChanged(
  const ASelectedComp: TComponent);
var
  I: Integer;
begin
  Inc(FSelectionSyncCount);
  if ASelectedComp <> nil then
  begin
    FLastSelectedComponentName := ASelectedComp.Name;
    FLastSelectedClassName := ASelectedComp.ClassName;
    FRecommendedContextStudioId := ResolveContextStudioForComponent(ASelectedComp);
  end else
  begin
    FLastSelectedComponentName := '';
    FLastSelectedClassName := '';
    FRecommendedContextStudioId := '';
  end;

  if FAutoSyncTabsOnSelection then
    for I := 0 to High(FOpenTabs) do
    begin
      FOpenTabs[I].BoundComponentName := FLastSelectedComponentName;
      if (FRecommendedContextStudioId <> '') and
         SameText(FOpenTabs[I].StudioId, FRecommendedContextStudioId) then
        FActiveTabStudioId := FOpenTabs[I].StudioId;
    end;

  if Assigned(FOnSelectionSync) then
    FOnSelectionSync(ASelectedComp, FRecommendedContextStudioId);
end;

function TDockableWorkspaceManager.ExportLayoutJson: String;
var
  RootObj, TObj: TJSONObject;
  TabsArr: TJSONArray;
  I: Integer;
begin
  RootObj := TJSONObject.Create;
  try
    RootObj.Add('layoutName', FActiveLayoutName);
    RootObj.Add('presetOrd', Ord(FActivePreset));
    RootObj.Add('nonModal', FNonModalStudiosEnabled);
    RootObj.Add('autoSync', FAutoSyncTabsOnSelection);
    RootObj.Add('drawerOpen', FContentDrawerOpen);
    RootObj.Add('drawerPinned', FContentDrawerPinnedInLayout);
    RootObj.Add('centerRatioW', FCenterViewportRatioW);
    RootObj.Add('rightSplitH', FRightOutlinerSplitH);
    RootObj.Add('bottomDrawerPx', FBottomDrawerHeightPx);
    RootObj.Add('activeTab', FActiveTabStudioId);

    TabsArr := TJSONArray.Create;
    for I := 0 to High(FOpenTabs) do
    begin
      TObj := TJSONObject.Create;
      TObj.Add('id', FOpenTabs[I].StudioId);
      TObj.Add('zone', Ord(FOpenTabs[I].DockZone));
      TObj.Add('pinned', FOpenTabs[I].IsPinned);
      TObj.Add('floating', FOpenTabs[I].IsFloatingWindow);
      TObj.Add('fx', FOpenTabs[I].FloatLeft);
      TObj.Add('fy', FOpenTabs[I].FloatTop);
      TObj.Add('fw', FOpenTabs[I].FloatWidth);
      TObj.Add('fh', FOpenTabs[I].FloatHeight);
      TabsArr.Add(TObj);
    end;
    RootObj.Add('tabs', TabsArr);
    Result := RootObj.AsJSON;
  finally
    FreeAndNil(RootObj);
  end;
end;

function TDockableWorkspaceManager.ImportLayoutJson(const AJsonStr: String): Boolean;
var
  Parsed: TJSONData;
  RootObj, TObj: TJSONObject;
  TabsArr: TJSONArray;
  I, TabIdx: Integer;
  Z: TWorkspaceDockZone;
begin
  Result := False;
  if Trim(AJsonStr) = '' then Exit;
  Parsed := nil;
  try
    try
      Parsed := GetJSON(AJsonStr);
    except
      Exit(False);
    end;
    if not (Parsed is TJSONObject) then Exit(False);
    RootObj := TJSONObject(Parsed);

    CloseAllTabs;
    FActiveLayoutName := RootObj.Get('layoutName', FActiveLayoutName);
    FActivePreset := TWorkspaceLayoutPreset(EnsureRange(
      RootObj.Get('presetOrd', 0), 0, Ord(High(TWorkspaceLayoutPreset))));
    FNonModalStudiosEnabled := RootObj.Get('nonModal', True);
    FAutoSyncTabsOnSelection := RootObj.Get('autoSync', True);
    FContentDrawerOpen := RootObj.Get('drawerOpen', False);
    FContentDrawerPinnedInLayout := RootObj.Get('drawerPinned', False);
    FCenterViewportRatioW := RootObj.Get('centerRatioW', 0.72);
    FRightOutlinerSplitH := RootObj.Get('rightSplitH', 0.42);
    FBottomDrawerHeightPx := RootObj.Get('bottomDrawerPx', 240);

    if RootObj.Find('tabs') is TJSONArray then
    begin
      TabsArr := TJSONArray(RootObj.Find('tabs'));
      for I := 0 to TabsArr.Count - 1 do
        if TabsArr.Items[I] is TJSONObject then
        begin
          TObj := TJSONObject(TabsArr.Items[I]);
          Z := TWorkspaceDockZone(EnsureRange(TObj.Get('zone', 0),
            0, Ord(High(TWorkspaceDockZone))));
          TabIdx := OpenOrFocusTab(TObj.Get('id', ''), Z, TObj.Get('pinned', False));
          if (TabIdx >= 0) and TObj.Get('floating', False) then
            TearOffTabToFloatingWindow(FOpenTabs[TabIdx].StudioId,
              TObj.Get('fx', 180), TObj.Get('fy', 110),
              TObj.Get('fw', 1280), TObj.Get('fh', 740));
        end;
    end;
    FActiveTabStudioId := RootObj.Get('activeTab', FActiveTabStudioId);
    Result := True;
  finally
    FreeAndNil(Parsed);
  end;
end;

procedure TDockableWorkspaceManager.SaveCustomNamedLayout(const ALayoutName: String);
var
  CleanName: String;
  I, Idx: Integer;
begin
  CleanName := Trim(ALayoutName);
  if CleanName = '' then
    CleanName := 'Custom_UE5_Workspace';
  FActiveLayoutName := CleanName;

  Idx := -1;
  for I := 0 to High(FSavedCustomLayouts) do
    if SameText(FSavedCustomLayouts[I].LayoutName, CleanName) then
    begin
      Idx := I;
      Break;
    end;
  if Idx < 0 then
  begin
    Idx := Length(FSavedCustomLayouts);
    SetLength(FSavedCustomLayouts, Idx + 1);
    FSavedCustomLayouts[Idx].LayoutName := CleanName;
  end;
  FSavedCustomLayouts[Idx].SerializedJson := ExportLayoutJson;
end;

function TDockableWorkspaceManager.LoadCustomNamedLayout(
  const ALayoutName: String): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FSavedCustomLayouts) do
    if SameText(FSavedCustomLayouts[I].LayoutName, ALayoutName) then
      Exit(ImportLayoutJson(FSavedCustomLayouts[I].SerializedJson));
  Result := False;
end;

function TDockableWorkspaceManager.OpenTabCount: Integer;
begin
  Result := Length(FOpenTabs);
end;

function TDockableWorkspaceManager.FloatingTabCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FOpenTabs) do
    if FOpenTabs[I].IsFloatingWindow then
      Inc(Result);
end;

function TDockableWorkspaceManager.PinnedTabCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FOpenTabs) do
    if FOpenTabs[I].IsPinned then
      Inc(Result);
end;

function TDockableWorkspaceManager.CustomSavedLayoutCount: Integer;
begin
  Result := Length(FSavedCustomLayouts);
end;

function TDockableWorkspaceManager.WorkspaceSummaryBadge: String;
begin
  Result := Format('[Workspace:%dTabs (%dPin/%dFloat) Drawer=%s]',
    [OpenTabCount, PinnedTabCount, FloatingTabCount,
     BoolToStr(FContentDrawerOpen, 'Open', 'AutoHide')]);
end;

function TDockableWorkspaceManager.GenerateMarkdownReport: String;
var
  SB: TStringBuilder;
  I: Integer;
  T: TDockStudioTabEntry;
begin
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# Non-Modal Multi-Tab Workspace & Layout Report (Phase 401 — UE 5.5 Slate FTabManager Parity)');
    SB.AppendLine(Format('- **Active Workspace Layout**: `%s` (Non-Modal Mode: `%s`, Selection Auto-Sync: `%s`)',
      [FActiveLayoutName,
       BoolToStr(FNonModalStudiosEnabled, 'ENABLED', 'Modal Fallback'),
       BoolToStr(FAutoSyncTabsOnSelection, 'ON', 'OFF')]));
    SB.AppendLine(Format('- **Tab Stack & Content Drawer**: `%d` Open Studio Tabs (`%d` Pinned, `%d` Floating) | `Ctrl+Space` Drawer: `%s` (Pinned=`%s`)',
      [OpenTabCount, PinnedTabCount, FloatingTabCount,
       BoolToStr(FContentDrawerOpen, 'OPEN', 'COLLAPSED'),
       BoolToStr(FContentDrawerPinnedInLayout, 'True', 'False')]));
    if FLastSelectedComponentName <> '' then
      SB.AppendLine(Format('- **Live Selection Context**: `%s` (`%s`) -> Context Studio: `%s`',
        [FLastSelectedComponentName, FLastSelectedClassName, FRecommendedContextStudioId]));
    SB.AppendLine;
    SB.AppendLine('| Studio Tab | Badge | Slate Dock Zone | State | Bound Selection |');
    SB.AppendLine('| :--- | :--- | :--- | :--- | :--- |');
    for I := 0 to High(FOpenTabs) do
    begin
      T := FOpenTabs[I];
      SB.AppendLine(Format('| `%s` | `[%s]` | `%s` | `%s%s` | `%s` |',
        [T.StudioId, T.ShortBadge, WorkspaceDockZoneDisplayName(T.DockZone),
         BoolToStr(SameText(T.StudioId, FActiveTabStudioId), 'ACTIVE ', ''),
         BoolToStr(T.IsPinned, '[PINNED]', 'Unpinned'),
         T.BoundComponentName]));
    end;
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

end.

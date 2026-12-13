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

{ Automated tests for Phase 401 (Horizon 14): Non-Modal Multi-Tab Workspace,
  Live Selection Sync, Ctrl+Space Content Drawer & Saved Layout Presets
  (Slate FTabManager Parity), 121-Studio Hub & 44th MCP Tool
  (cge_manage_workspace_layout). }
unit TestToolDockableWorkspace;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester, CastleUIControls, CastleViewport,
  CastleBlueprint, CastleMaterialInstance, CastleLightmassBaker, CastleRemoteControl,
  ToolDockableWorkspace, ToolStudioHub, ToolMcpServer;

type
  TTestToolDockableWorkspace = class(TCastleTestCase)
  published
    procedure TestIdempotentTabInvokePinnedCloseGuardFloatingTearOffAndCtrlSpaceDrawer;
    procedure TestLiveSelectionContextStudioRoutingAndNamedCustomLayoutRoundtrip;
    procedure TestUnified121StudioHubAnd44thMcpManageWorkspaceLayout;
  end;

implementation

procedure TTestToolDockableWorkspace.TestIdempotentTabInvokePinnedCloseGuardFloatingTearOffAndCtrlSpaceDrawer;
var
  WS: TDockableWorkspaceManager;
  Idx, ClosedCnt: Integer;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  WS.ResetToUe5Default;

  { 1. UE5 Default Layout starts with collapsed unpinned Ctrl+Space Content Drawer }
  AssertFalse(WS.ContentDrawerOpen);
  AssertFalse(WS.ContentDrawerPinnedInLayout);

  { Ctrl+Space slides Content Drawer up; clicking 3D Viewport auto-dismisses it! }
  WS.ToggleContentDrawerCtrlSpace;
  AssertTrue(WS.ContentDrawerOpen);
  WS.NotifyViewportClicked;
  AssertFalse(WS.ContentDrawerOpen);

  { UE4 Classic Layout pins Content Browser permanently open across viewport clicks }
  WS.ApplyLayoutPreset(wlpUe4ClassicLayout);
  AssertTrue(WS.ContentDrawerPinnedInLayout);
  AssertTrue(WS.ContentDrawerOpen);
  WS.NotifyViewportClicked;
  AssertTrue(WS.ContentDrawerOpen);

  { 2. Scripting Layout opens 3 non-modal tabs (blueprint_editor pinned) }
  WS.ApplyLayoutPreset(wlpScriptingAndBlueprints);
  AssertEquals(3, WS.OpenTabCount);
  AssertEquals(1, WS.PinnedTabCount);
  AssertEquals('blueprint_editor', WS.ActiveTabStudioId);

  { Re-invoking an already-open tab focuses it WITHOUT duplicating the tab! }
  Idx := WS.OpenOrFocusTab('behavior_tree');
  AssertTrue(Idx >= 0);
  AssertEquals(3, WS.OpenTabCount);
  AssertEquals('behavior_tree', WS.ActiveTabStudioId);
  AssertEquals(2, WS.OpenTabs[Idx].ActivationCount);

  { 3. Multi-monitor tear-off floating window & re-docking }
  AssertTrue(WS.TearOffTabToFloatingWindow('behavior_tree', 320, 140, 1440, 820));
  AssertEquals(1, WS.FloatingTabCount);
  AssertEquals(1440, WS.OpenTabs[Idx].FloatWidth);
  AssertTrue(WS.RedockFloatingTab('behavior_tree', wdzRightInspectorStack));
  AssertEquals(0, WS.FloatingTabCount);

  { 4. CloseAllUnpinnedTabs closes 2 unpinned tabs while preserving pinned blueprint_editor! }
  ClosedCnt := WS.CloseAllUnpinnedTabs;
  AssertEquals(2, ClosedCnt);
  AssertEquals(1, WS.OpenTabCount);
  AssertEquals('blueprint_editor', WS.OpenTabs[0].StudioId);
end;

procedure TTestToolDockableWorkspace.TestLiveSelectionContextStudioRoutingAndNamedCustomLayoutRoundtrip;
var
  WS: TDockableWorkspaceManager;
  OwnerComp: TComponent;
  Bp: TCastleBlueprint;
  Mi: TCastleMaterialInstance;
  Lm: TCastleLightmassBaker;
  Rc: TCastleRemoteControlPreset;
  SavedJson: String;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  WS.ResetToUe5Default;

  OwnerComp := TComponent.Create(nil);
  try
    Bp := TCastleBlueprint.Create(OwnerComp);
    Bp.Name := 'BP_HeroCharacter';
    Mi := TCastleMaterialInstance.Create(OwnerComp);
    Mi.Name := 'MI_GoldTrim';
    Lm := TCastleLightmassBaker.Create(OwnerComp);
    Lm.Name := 'Lightmass_Crypt';
    Rc := TCastleRemoteControlPreset.Create(OwnerComp);
    Rc.Name := 'RCP_StageDeck';

    { Open Look-Dev workspace (material_instance, lightmass_baker, remote_control_preset) }
    WS.ApplyLayoutPreset(wlpMaterialsAndLookDev);
    AssertEquals('material_instance', WS.ActiveTabStudioId);

    { Selecting Lightmass_Crypt automatically focuses open lightmass_baker tab & binds name! }
    WS.NotifySelectionChanged(Lm);
    AssertEquals('lightmass_baker', WS.RecommendedContextStudioId);
    AssertEquals('lightmass_baker', WS.ActiveTabStudioId);
    AssertEquals('Lightmass_Crypt', WS.LastSelectedComponentName);

    WS.NotifySelectionChanged(Rc);
    AssertEquals('remote_control_preset', WS.RecommendedContextStudioId);
    AssertEquals('remote_control_preset', WS.ActiveTabStudioId);

    WS.NotifySelectionChanged(Bp);
    AssertEquals('blueprint_editor', WS.RecommendedContextStudioId);
    WS.NotifySelectionChanged(Mi);
    AssertEquals('material_instance', WS.RecommendedContextStudioId);

    { Save custom named dual-monitor layout with a floating RemoteWeb deck }
    WS.TearOffTabToFloatingWindow('remote_control_preset', 400, 120, 1200, 700);
    WS.SaveCustomNamedLayout('ICVFX_DualScreen_LookDev');
    AssertEquals(1, WS.CustomSavedLayoutCount);
    SavedJson := WS.ExportLayoutJson;

    { Switch to World Building preset, then restore named custom layout }
    WS.ApplyLayoutPreset(wlpWorldBuildingAndPcg);
    AssertEquals(0, WS.FloatingTabCount);
    AssertEquals('landscape_layers_splines', WS.ActiveTabStudioId);

    AssertTrue(WS.LoadCustomNamedLayout('ICVFX_DualScreen_LookDev'));
    AssertEquals('ICVFX_DualScreen_LookDev', WS.ActiveLayoutName);
    AssertEquals(1, WS.FloatingTabCount);
    AssertTrue(WS.FindOpenTabIndex('remote_control_preset') >= 0);

    { Direct JSON export/import roundtrip }
    WS.CloseAllTabs;
    AssertEquals(0, WS.OpenTabCount);
    AssertTrue(WS.ImportLayoutJson(SavedJson));
    AssertEquals(3, WS.OpenTabCount);
    AssertEquals(1, WS.FloatingTabCount);
  finally
    FreeAndNil(OwnerComp);
    WS.ResetToUe5Default;
  end;
end;

procedure TTestToolDockableWorkspace.TestUnified121StudioHubAnd44thMcpManageWorkspaceLayout;
var
  Entry: TStudioCatalogEntry;
  Mcp: TCastleMcpServer;
  OwnerComp, RootUi: TComponent;
  VP: TCastleViewport;
  ListResp, CallResp, MdReport: String;
  ParsedResp, InnerData: TJSONData;
  ToolsArr: TJSONArray;
  FoundTool: Boolean;
  I: Integer;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('dockable_workspace', Entry));
  AssertEquals(401, Entry.PhaseNumber);

  TDockableWorkspaceManager.SharedWorkspace.ResetToUe5Default;
  OwnerComp := TComponent.Create(nil);
  Mcp := TCastleMcpServer.Create(nil);
  try
    RootUi := TCastleUserInterface.Create(OwnerComp);
    RootUi.Name := 'RootUi';
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'ViewportMain';
    TCastleUserInterface(RootUi).InsertFront(VP);

    Mcp.AutonomyMode := mamFullControl;
    Mcp.StandaloneDesignRoot := RootUi;
    Mcp.StandaloneDesignOwner := OwnerComp;

    ListResp := Mcp.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list"}');
    ParsedResp := GetJSON(ListResp);
    try
      ToolsArr := ParsedResp.FindPath('result.tools') as TJSONArray;
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
      FoundTool := False;
      for I := 0 to ToolsArr.Count - 1 do
        if TJSONObject(ToolsArr.Items[I]).Get('name', '') = 'cge_manage_workspace_layout' then
          FoundTool := True;
      AssertTrue(FoundTool);
    finally
      FreeAndNil(ParsedResp);
    end;

    { 1. Apply Scripting & Blueprints layout via MCP }
    CallResp := Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_manage_workspace_layout","arguments":{"action":"apply_preset","preset":"scripting"}}}');
    ParsedResp := GetJSON(CallResp);
    try
      InnerData := GetJSON((ParsedResp.FindPath('result.content[0].text')).AsString);
      try
        AssertEquals(3, TJSONObject(InnerData).Get('openTabCount', 0));
        AssertEquals(1, TJSONObject(InnerData).Get('pinnedTabCount', 0));
        AssertEquals(TStudioHubManager.StudioCount, TJSONObject(InnerData).Get('studioCatalogCount', 0));
      finally
        FreeAndNil(InnerData);
      end;
    finally
      FreeAndNil(ParsedResp);
    end;

    { 2. Toggle Ctrl+Space Content Drawer & tear off tab via MCP }
    Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"cge_manage_workspace_layout","arguments":{"action":"toggle_content_drawer"}}}');
    CallResp := Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"cge_manage_workspace_layout","arguments":{"action":"tear_off_tab","studioId":"blueprint_scs_viewport"}}}');
    ParsedResp := GetJSON(CallResp);
    try
      InnerData := GetJSON((ParsedResp.FindPath('result.content[0].text')).AsString);
      try
        AssertTrue(TJSONObject(InnerData).Get('contentDrawerOpen', False));
        AssertEquals(1, TJSONObject(InnerData).Get('floatingTabCount', 0));
      finally
        FreeAndNil(InnerData);
      end;
    finally
      FreeAndNil(ParsedResp);
    end;

    MdReport := TStudioHubManager.BuildExecutiveMarkdownReport(RootUi, OwnerComp);
    AssertTrue(Pos('`220` across `6` domains', MdReport) > 0);
  finally
    FreeAndNil(Mcp);
    FreeAndNil(OwnerComp);
    TDockableWorkspaceManager.SharedWorkspace.ResetToUe5Default;
  end;
end;

initialization
  RegisterTest(TTestToolDockableWorkspace);

end.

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

{ Unreal Engine 5.5-style Non-Modal Multi-Tab Workspace & Layout Manager Studio
  (Slate FTabManager / Window -> Load Layout / Ctrl+Space Content Drawer)
  visualizing the live 5-zone docked layout, active non-modal studio tab bar,
  floating tear-off secondary windows, and saved layout presets
  (Phase 401 — 121 UE Studios / 44 MCP — Horizon 14). }
unit FormDockableWorkspace;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleUtils, ToolStudioHub, ToolDockableWorkspace;

type
  TWorkspaceLaunchStudioCallback = function(const AStudioId: String): Boolean of object;

  TDockableWorkspaceForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnLaunchStudio: TWorkspaceLaunchStudioCallback;

    FLblStatus: TLabel;
    FPaintDockBlueprint: TPaintBox;
    FPaintTabInspector: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RefreshFromWorkspace;

    procedure PaintWorkspaceLayoutBlueprint(Sender: TObject);
    procedure PaintOpenTabAndPresetInspector(Sender: TObject);

    procedure BtnPresetDefaultClick(Sender: TObject);
    procedure BtnPresetScriptingClick(Sender: TObject);
    procedure BtnPresetLookDevClick(Sender: TObject);
    procedure BtnToggleDrawerCtrlSpaceClick(Sender: TObject);
    procedure BtnTearOffActiveClick(Sender: TObject);
    procedure BtnSaveCustomLayoutClick(Sender: TObject);
    procedure BtnLaunchActiveTabsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnLaunchStudio: TWorkspaceLaunchStudioCallback = nil);
  end;

implementation

constructor TDockableWorkspaceForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnLaunchStudio: TWorkspaceLaunchStudioCallback);
begin
  inherited CreateNew(AOwner);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnLaunchStudio := AOnLaunchStudio;

  Caption := 'Non-Modal Multi-Tab Workspace & Layout Studio (Slate FTabManager — 121 UE Studios / 44 MCP)';
  Position := poScreenCenter;
  Width := 1340;
  Height := 760;

  BuildUi;
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BuildUi;
var
  PnlTop, PnlToolbar, PnlBottom, PnlRight: TPanel;
  BtnDef, BtnScript, BtnLook, BtnDrawer, BtnFloat, BtnSave, BtnSpawnTabs, BtnCopy, BtnClose: TButton;
  XPos: Integer;

  function MakeToolbarBtn(const ACaption: String; const AWidth: Integer;
    const AClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := PnlToolbar;
    Result.Left := XPos;
    Result.Top := 6;
    Result.Width := AWidth;
    Result.Height := 30;
    Result.Caption := ACaption;
    Result.OnClick := AClick;
    Inc(XPos, AWidth + 5);
  end;

begin
  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 42;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(34, 37, 45);

  PnlTop := TPanel.Create(Self);
  PnlTop.Parent := Self;
  PnlTop.Align := alTop;
  PnlTop.Top := 0;
  PnlTop.Height := 32;
  PnlTop.BevelOuter := bvNone;
  PnlTop.Color := RGBToColor(26, 28, 34);
  PnlToolbar.Top := 32;

  FLblStatus := TLabel.Create(Self);
  FLblStatus.Parent := PnlTop;
  FLblStatus.Left := 12;
  FLblStatus.Top := 8;
  FLblStatus.Font.Color := RGBToColor(225, 232, 245);
  FLblStatus.Font.Style := [fsBold];
  FLblStatus.Caption := 'Non-Modal Multi-Tab Workspace & Layout Manager Ready.';

  XPos := 8;
  BtnDef := MakeToolbarBtn('UE5 Default', 104, @BtnPresetDefaultClick);
  BtnScript := MakeToolbarBtn('Scripting Layout', 132, @BtnPresetScriptingClick);
  BtnLook := MakeToolbarBtn('LookDev Layout', 128, @BtnPresetLookDevClick);
  BtnDrawer := MakeToolbarBtn('Ctrl+Space Drawer', 142, @BtnToggleDrawerCtrlSpaceClick);
  BtnFloat := MakeToolbarBtn('Tear-Off Floating', 138, @BtnTearOffActiveClick);
  BtnSave := MakeToolbarBtn('Save Custom Layout', 150, @BtnSaveCustomLayoutClick);
  BtnSpawnTabs := MakeToolbarBtn('Spawn Live Tabs', 132, @BtnLaunchActiveTabsClick);
  BtnCopy := MakeToolbarBtn('Copy Report', 100, @BtnCopyReportClick);
  BtnClose := MakeToolbarBtn('Close', 66, nil);
  BtnClose.ModalResult := mrOk;
  if (BtnDef <> nil) and (BtnScript <> nil) and (BtnLook <> nil) and
     (BtnDrawer <> nil) and (BtnFloat <> nil) and (BtnSave <> nil) and
     (BtnSpawnTabs <> nil) and (BtnCopy <> nil) then ;

  PnlBottom := TPanel.Create(Self);
  PnlBottom.Parent := Self;
  PnlBottom.Align := alBottom;
  PnlBottom.Height := 128;
  PnlBottom.BevelOuter := bvNone;

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBottom;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssVertical;
  FMemoReport.Font.Name := 'Consolas';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(18, 20, 26);
  FMemoReport.Font.Color := RGBToColor(208, 218, 232);

  PnlRight := TPanel.Create(Self);
  PnlRight.Parent := Self;
  PnlRight.Align := alRight;
  PnlRight.Width := 598;
  PnlRight.BevelOuter := bvNone;

  FPaintTabInspector := TPaintBox.Create(Self);
  FPaintTabInspector.Parent := PnlRight;
  FPaintTabInspector.Align := alClient;
  FPaintTabInspector.OnPaint := @PaintOpenTabAndPresetInspector;

  FPaintDockBlueprint := TPaintBox.Create(Self);
  FPaintDockBlueprint.Parent := Self;
  FPaintDockBlueprint.Align := alClient;
  FPaintDockBlueprint.OnPaint := @PaintWorkspaceLayoutBlueprint;
end;

procedure TDockableWorkspaceForm.RefreshFromWorkspace;
var
  WS: TDockableWorkspaceManager;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  FLblStatus.Caption := Format(
    'Layout: %s  |  Non-Modal Tabs: %d (%d Pinned, %d Floating)  |  Ctrl+Space Drawer: %s  |  Saved Layouts: %d',
    [WS.ActiveLayoutName,
     WS.OpenTabCount,
     WS.PinnedTabCount,
     WS.FloatingTabCount,
     IfThen(WS.ContentDrawerOpen, 'OPEN', 'Auto-Hidden'),
     WS.CustomSavedLayoutCount]);

  FMemoReport.Lines.Text := WS.GenerateMarkdownReport;
  FPaintDockBlueprint.Invalidate;
  FPaintTabInspector.Invalidate;
end;

procedure TDockableWorkspaceForm.PaintWorkspaceLayoutBlueprint(Sender: TObject);
var
  C: TCanvas;
  WS: TDockableWorkspaceManager;
  W, H, FrameX1, FrameY1, FrameX2, FrameY2, SplitX, SplitRightY, DrawerY: Integer;
  TabX, I: Integer;
  T: TDockStudioTabEntry;
  PillLabel: String;
begin
  C := FPaintDockBlueprint.Canvas;
  WS := TDockableWorkspaceManager.SharedWorkspace;
  W := Max(360, FPaintDockBlueprint.Width);
  H := Max(320, FPaintDockBlueprint.Height);

  C.Brush.Color := RGBToColor(17, 20, 27);
  C.FillRect(0, 0, W, H);

  C.Brush.Color := RGBToColor(28, 34, 46);
  C.FillRect(0, 0, W, 30);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(126, 206, 255);
  C.TextOut(12, 7, 'Slate FTabManager Multi-Zone Dock Layout & Non-Modal Tab Well');
  C.Font.Style := [];

  FrameX1 := 18;
  FrameY1 := 44;
  FrameX2 := W - 18;
  FrameY2 := H - 36;
  SplitX := FrameX1 + Round((FrameX2 - FrameX1) * WS.CenterViewportRatioW);
  SplitRightY := FrameY1 + Round((FrameY2 - FrameY1) * WS.RightOutlinerSplitH);
  if WS.ContentDrawerOpen then
    DrawerY := FrameY2 - 104
  else
    DrawerY := FrameY2 - 28;

  { 1. Center Level Viewport + Docked Non-Modal Studio Tab Bar }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 30, 42);
  C.Pen.Color := RGBToColor(76, 152, 232);
  C.Pen.Width := 2;
  C.RoundRect(FrameX1, FrameY1, SplitX - 6, DrawerY - 6, 8, 8);
  C.Pen.Width := 1;

  { Docked Tab Strip at top of Center Zone }
  C.Brush.Color := RGBToColor(19, 23, 32);
  C.FillRect(FrameX1 + 2, FrameY1 + 2, SplitX - 8, FrameY1 + 32);

  { Level Viewport primary tab }
  C.Brush.Color := RGBToColor(36, 52, 78);
  C.Pen.Color := RGBToColor(98, 178, 255);
  C.RoundRect(FrameX1 + 8, FrameY1 + 5, FrameX1 + 138, FrameY1 + 30, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(196, 228, 255);
  C.TextOut(FrameX1 + 14, FrameY1 + 9, '3D Viewport *');
  C.Font.Style := [];

  TabX := FrameX1 + 144;
  for I := 0 to WS.OpenTabCount - 1 do
  begin
    T := WS.OpenTabs[I];
    if T.IsFloatingWindow then Continue;
    if TabX + 114 > SplitX - 12 then Break;

    C.Brush.Style := bsSolid;
    if SameText(T.StudioId, WS.ActiveTabStudioId) then
    begin
      C.Brush.Color := RGBToColor(46, 98, 158);
      C.Pen.Color := RGBToColor(136, 218, 255);
    end else
    begin
      C.Brush.Color := RGBToColor(30, 36, 48);
      C.Pen.Color := RGBToColor(68, 82, 106);
    end;
    C.RoundRect(TabX, FrameY1 + 5, TabX + 110, FrameY1 + 30, 6, 6);

    PillLabel := T.ShortBadge + IfThen(T.IsPinned, ' *', ' x');
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(232, 242, 255);
    C.TextOut(TabX + 10, FrameY1 + 9, PillLabel);
    C.Font.Style := [];
    Inc(TabX, 116);
  end;

  { Center Viewport Interior Schematic }
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(138, 214, 255);
  C.TextOut(FrameX1 + 16, FrameY1 + 52, 'LIVE NON-MODAL 3D VIEWPORT + STUDIO TAB WELL');
  C.Font.Style := [];
  C.Font.Color := RGBToColor(172, 192, 220);
  C.TextOut(FrameX1 + 16, FrameY1 + 76,
    'Edit Blueprints, Materials & PCG side-by-side without blocking 3D.');
  if WS.LastSelectedComponentName <> '' then
  begin
    C.Font.Color := RGBToColor(118, 242, 168);
    C.TextOut(FrameX1 + 16, FrameY1 + 102, Format(
      'Selection Sync: %s -> [%s]',
      [WS.LastSelectedComponentName, WS.RecommendedContextStudioId]));
  end;

  { 2. Right-Top World Outliner Dock }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(25, 29, 39);
  C.Pen.Color := RGBToColor(92, 214, 152);
  C.RoundRect(SplitX, FrameY1, FrameX2, SplitRightY - 4, 8, 8);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(118, 238, 174);
  C.TextOut(SplitX + 12, FrameY1 + 10, 'World Outliner');
  C.Font.Style := [];
  C.Font.Color := RGBToColor(168, 186, 212);
  C.TextOut(SplitX + 12, FrameY1 + 34, '+ ViewportMain');
  C.TextOut(SplitX + 20, FrameY1 + 54, '+-- BP_Paladin');
  C.TextOut(SplitX + 20, FrameY1 + 74, '+-- MI_Armor');

  { 3. Right-Bottom Details Inspector Dock }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(25, 29, 39);
  C.Pen.Color := RGBToColor(255, 198, 92);
  C.RoundRect(SplitX, SplitRightY + 2, FrameX2, FrameY2, 8, 8);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 214, 112);
  C.TextOut(SplitX + 12, SplitRightY + 12, 'Details Inspector');
  C.Font.Style := [];
  C.Font.Color := RGBToColor(168, 186, 212);
  C.TextOut(SplitX + 12, SplitRightY + 36, 'Transform (X/Y/Z)');
  C.TextOut(SplitX + 12, SplitRightY + 56, 'Live Studio Props');

  { 4. Bottom Ctrl+Space Content Drawer }
  C.Brush.Style := bsSolid;
  if WS.ContentDrawerOpen then
  begin
    C.Brush.Color := RGBToColor(28, 38, 52);
    C.Pen.Color := RGBToColor(112, 218, 255);
  end else
  begin
    C.Brush.Color := RGBToColor(22, 25, 34);
    C.Pen.Color := RGBToColor(68, 78, 98);
  end;
  C.RoundRect(FrameX1, DrawerY, SplitX - 6, FrameY2, 8, 8);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(216, 234, 255);
  C.TextOut(FrameX1 + 14, DrawerY + 7, Format(
    'Content Drawer (Ctrl+Space)  —  %s  |  %s',
    [IfThen(WS.ContentDrawerOpen, 'SLID UP & VISIBLE', 'Collapsed Status Pill'),
     IfThen(WS.ContentDrawerPinnedInLayout, '[Pinned in Layout]', '[Auto-Hide on Viewport Click]')]));
  C.Font.Style := [];

  { 5. Floating Secondary Monitor Window Overlay (when any tab is torn off!) }
  for I := 0 to WS.OpenTabCount - 1 do
    if WS.OpenTabs[I].IsFloatingWindow then
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(36, 32, 54);
      C.Pen.Color := RGBToColor(216, 146, 255);
      C.Pen.Width := 2;
      C.RoundRect(FrameX1 + 120, FrameY1 + 142, SplitX - 36, DrawerY - 22, 10, 10);
      C.Pen.Width := 1;
      C.Brush.Style := bsClear;
      C.Font.Style := [fsBold];
      C.Font.Color := RGBToColor(232, 182, 255);
      C.TextOut(FrameX1 + 134, FrameY1 + 152,
        Format('FLOATING TEAR-OFF WINDOW: %s (%dx%d)',
          [WS.OpenTabs[I].DisplayTitle, WS.OpenTabs[I].FloatWidth, WS.OpenTabs[I].FloatHeight]));
      C.Font.Style := [];
      Break;
    end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(184, 202, 228);
  C.TextOut(16, H - 24,
    'AnchorDocking + Non-Modal Studio Manager keeps 3D Viewport live while sub-editors stay open.');
  C.Brush.Style := bsSolid;
end;

procedure TDockableWorkspaceForm.PaintOpenTabAndPresetInspector(Sender: TObject);
var
  C: TCanvas;
  WS: TDockableWorkspaceManager;
  W, H, I, RowY: Integer;
  T: TDockStudioTabEntry;
  P: TWorkspaceLayoutPreset;
begin
  C := FPaintTabInspector.Canvas;
  WS := TDockableWorkspaceManager.SharedWorkspace;
  W := Max(360, FPaintTabInspector.Width);
  H := Max(320, FPaintTabInspector.Height);

  C.Brush.Color := RGBToColor(24, 26, 33);
  C.FillRect(0, 0, W, H);

  C.Brush.Color := RGBToColor(34, 38, 48);
  C.FillRect(0, 0, W, 30);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 214, 112);
  C.TextOut(12, 7, 'Open Non-Modal Studio Tabs & UE5 Workspace Presets');
  C.Font.Style := [];

  { Section 1: Open Non-Modal Tabs }
  C.Brush.Color := RGBToColor(29, 33, 43);
  C.FillRect(10, 38, W - 10, 62);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(172, 188, 214);
  C.TextOut(18, 43, 'Studio Tab [Badge]');
  C.TextOut(268, 43, 'Dock Zone');
  C.TextOut(494, 43, 'Pin / State');
  C.Font.Style := [];

  if WS.OpenTabCount = 0 then
  begin
    C.Font.Color := RGBToColor(148, 166, 194);
    C.TextOut(18, 74, '0 studio tabs docked — click "Scripting Layout" or "LookDev Layout".');
  end else
    for I := 0 to Min(4, WS.OpenTabCount - 1) do
    begin
      T := WS.OpenTabs[I];
      RowY := 66 + I * 46;
      C.Brush.Style := bsSolid;
      if SameText(T.StudioId, WS.ActiveTabStudioId) then
        C.Brush.Color := RGBToColor(34, 48, 68)
      else
        C.Brush.Color := RGBToColor(27, 30, 39);
      C.FillRect(10, RowY, W - 10, RowY + 42);

      C.Brush.Style := bsClear;
      C.Font.Style := [fsBold];
      C.Font.Color := RGBToColor(122, 238, 174);
      C.TextOut(18, RowY + 6, Copy(T.StudioId, 1, 22) + ' [' + T.ShortBadge + ']');
      C.Font.Style := [];

      C.Font.Color := RGBToColor(196, 210, 232);
      C.TextOut(268, RowY + 6, Copy(WorkspaceDockZoneDisplayName(T.DockZone), 1, 26));

      if T.IsFloatingWindow then
        C.Font.Color := RGBToColor(224, 168, 255)
      else if T.IsPinned then
        C.Font.Color := RGBToColor(255, 216, 98)
      else
        C.Font.Color := RGBToColor(158, 182, 214);
      C.TextOut(494, RowY + 6,
        IfThen(T.IsFloatingWindow, 'FLOATING', IfThen(T.IsPinned, 'PINNED *', 'Docked')));

      C.Font.Color := RGBToColor(142, 162, 192);
      C.TextOut(18, RowY + 24, Format('%s  (Activations: %d)',
        [Copy(T.DisplayTitle, 1, 58), T.ActivationCount]));
    end;

  { Section 2: 6 Built-in UE5 Workspace Layout Presets }
  RowY := 304;
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(29, 33, 43);
  C.FillRect(10, RowY, W - 10, RowY + 24);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(172, 188, 214);
  C.TextOut(18, RowY + 4, 'Window -> Load Layout Presets (Unreal Engine 5.5)');
  C.Font.Style := [];

  for P := Low(TWorkspaceLayoutPreset) to High(TWorkspaceLayoutPreset) do
  begin
    RowY := 332 + Ord(P) * 32;
    if RowY + 28 > H - 8 then Break;
    C.Brush.Style := bsSolid;
    if P = WS.ActivePreset then
      C.Brush.Color := RGBToColor(34, 52, 74)
    else
      C.Brush.Color := RGBToColor(26, 29, 38);
    C.FillRect(10, RowY, W - 10, RowY + 28);

    C.Brush.Style := bsClear;
    if P = WS.ActivePreset then
    begin
      C.Font.Style := [fsBold];
      C.Font.Color := RGBToColor(118, 224, 255);
      C.TextOut(18, RowY + 6, 'ACTIVE -> ' + WorkspacePresetDisplayName(P));
      C.Font.Style := [];
    end else
    begin
      C.Font.Color := RGBToColor(188, 204, 228);
      C.TextOut(18, RowY + 6, WorkspacePresetDisplayName(P));
    end;
  end;
  C.Brush.Style := bsSolid;
end;

procedure TDockableWorkspaceForm.BtnPresetDefaultClick(Sender: TObject);
begin
  TDockableWorkspaceManager.SharedWorkspace.ApplyLayoutPreset(wlpUe5DefaultEditor);
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnPresetScriptingClick(Sender: TObject);
begin
  TDockableWorkspaceManager.SharedWorkspace.ApplyLayoutPreset(wlpScriptingAndBlueprints);
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnPresetLookDevClick(Sender: TObject);
begin
  TDockableWorkspaceManager.SharedWorkspace.ApplyLayoutPreset(wlpMaterialsAndLookDev);
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnToggleDrawerCtrlSpaceClick(Sender: TObject);
begin
  TDockableWorkspaceManager.SharedWorkspace.ToggleContentDrawerCtrlSpace;
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnTearOffActiveClick(Sender: TObject);
var
  WS: TDockableWorkspaceManager;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  if WS.ActiveTabStudioId = '' then
    WS.OpenOrFocusTab('blueprint_editor', wdzCenterTabStack, True);
  WS.TearOffTabToFloatingWindow(WS.ActiveTabStudioId, 210, 120, 1280, 720);
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnSaveCustomLayoutClick(Sender: TObject);
var
  WS: TDockableWorkspaceManager;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  WS.SaveCustomNamedLayout(Format('SavedLayout_%d', [WS.CustomSavedLayoutCount + 1]));
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnLaunchActiveTabsClick(Sender: TObject);
var
  WS: TDockableWorkspaceManager;
  I: Integer;
begin
  WS := TDockableWorkspaceManager.SharedWorkspace;
  if Assigned(FOnLaunchStudio) then
    for I := 0 to WS.OpenTabCount - 1 do
      FOnLaunchStudio(WS.OpenTabs[I].StudioId);
  RefreshFromWorkspace;
end;

procedure TDockableWorkspaceForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
  FLblStatus.Caption := 'Copied Non-Modal Workspace & Layout Report to Clipboard.';
end;

end.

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

{ Unreal Engine 5.5 Dynamic `UNavigationInvokerComponent` Active Tile Pool &
  `FNavigationOctree` Dirty Rebuild Studio (@link(TNavMeshInvokerPoolForm) —
  Phase 445). }
unit FormNavMeshInvokerPool;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNavMeshInvokerPool;

type
  TNavMeshInvokerPoolModifiedCallback = procedure(const UndoComment: String) of object;

  TNavMeshInvokerPoolForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNavMeshInvokerPoolModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FMgr: TNavMeshInvokerPoolManager;
    FLastReport: TNavInvokerPoolReport;

    FLblSummary: TLabel;
    FPaintNav: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildNavScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintInvokerTileMapAndRadii(Sender: TObject);

    procedure BtnCycleScenarioClick(Sender: TObject);
    procedure BtnCyclePoolCapClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNavMeshInvokerPoolModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNavMeshInvokerPoolForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNavMeshInvokerPoolModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FMgr := TNavMeshInvokerPoolManager.Create;

  Caption := 'UE 5.5 UNavigationInvokerComponent Tile Pool & FNavigationOctree Studio (Phase 445)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildNavScene;
  RefreshView;
end;

destructor TNavMeshInvokerPoolForm.Destroy;
begin
  FreeAndNil(FMgr);
  inherited Destroy;
end;

procedure TNavMeshInvokerPoolForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNavMeshInvokerPoolForm.BuildUi;
var
  PnlToolbar, PnlHeader, PnlBody, PnlCenter: TPanel;
  LblTitle: TLabel;
  BtnClose: TButton;

  procedure AddBtn(const ACaption: String; const AHandler: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := PnlToolbar;
    B.Left := 10000 + PnlToolbar.ControlCount * 210;
    B.Align := alLeft;
    B.AutoSize := True;
    B.BorderSpacing.Around := 4;
    B.Caption := ACaption;
    B.OnClick := AHandler;
  end;

begin
  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 32, 34);

  AddBtn('Cycle Invoker Scenario', @BtnCycleScenarioClick);
  AddBtn('Cycle FixedTilePoolSize (14/32/56)', @BtnCyclePoolCapClick);
  AddBtn('Copy NavInvoker Report', @BtnCopyReportClick);

  BtnClose := TButton.Create(Self);
  BtnClose.Parent := PnlToolbar;
  BtnClose.Align := alRight;
  BtnClose.AutoSize := True;
  BtnClose.BorderSpacing.Around := 4;
  BtnClose.Caption := 'Close';
  BtnClose.ModalResult := mrClose;

  PnlHeader := TPanel.Create(Self);
  PnlHeader.Parent := Self;
  PnlHeader.Align := alTop;
  PnlHeader.Height := 50;
  PnlHeader.BevelOuter := bvNone;
  PnlHeader.Color := RGBToColor(20, 20, 22);

  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := PnlHeader;
  LblTitle.Align := alTop;
  LblTitle.ShowAccelChar := False;
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 UNavigationInvokerComponent + FNavigationOctree — Active Tile Pool + Dirty Bounds Rebuild';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.ShowAccelChar := False;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(96, 222, 152);
  FLblSummary.Caption := 'Ready.';

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(16, 16, 18);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 485;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 540;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 495;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(18, 20, 24);

  FPaintNav := TPaintBox.Create(Self);
  FPaintNav.Parent := PnlCenter;
  FPaintNav.Align := alClient;
  FPaintNav.OnPaint := @PaintInvokerTileMapAndRadii;

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBody;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssAutoBoth;
  FMemoReport.Font.Name := 'Monospace';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(16, 16, 18);
  FMemoReport.Font.Color := RGBToColor(218, 224, 234);
end;

procedure TNavMeshInvokerPoolForm.RebuildNavScene;
begin
  FLastReport := FMgr.EvaluateInvokerTilePool;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FMgr.SpawnNavInvokerGridInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 4.10, 4.90),
      Vector3(0.0, -0.64, -0.77).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FMgr.SpawnNavInvokerGridInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate NavMesh Invoker Pool');
  end;
end;

procedure TNavMeshInvokerPoolForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Pool Cap: %d | Active: %d + Retained: %d + Dirty: %d | Nav RAM Saved: %.1f%%',
    [FLastReport.MaxTilePoolBudget,
     FLastReport.ActiveGeneratedTiles,
     FLastReport.RetainedHysteresisTiles,
     FLastReport.DirtyOctreeRebuiltTiles,
     FLastReport.RamSavedVsFullWorldBakePct]);

  FMemoReport.Lines.Text :=
    TNavMeshInvokerPoolManager.BuildMarkdownReport(FLastReport, FMgr);
  FPaintNav.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNavMeshInvokerPoolForm.PaintInvokerTileMapAndRadii(Sender: TObject);
var
  C: TCanvas;
  W, H, X, Z, GridL, GridT, CellS, I, IX, IZ, RG, RR, YCursor: Integer;
  St: TNavTilePoolCellState;
  Inv: TNavInvokerSource;
begin
  C := FPaintNav.Canvas;
  W := FPaintNav.Width;
  H := FPaintNav.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '8x8 Recast Tile Pool (Green=Gen, Blue=Retain, Red=Dirty):');

  GridL := 64;
  GridT := 40;
  CellS := 44;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(GridL - 4, GridT - 4, GridL + 8 * CellS + 4, GridT + 8 * CellS + 4);

  C.ClipRect := Rect(GridL - 3, GridT - 3, GridL + 8 * CellS + 3, GridT + 8 * CellS + 3);
  C.Clipping := True;

  for Z := 0 to 7 do
    for X := 0 to 7 do
    begin
      St := FMgr.GetCellState(X, Z);
      C.Brush.Style := bsSolid;
      case St of
        ntpcsActiveGeneratedTile:       C.Brush.Color := RGBToColor(38, 182, 102);
        ntpcsRetainedRemovalHysteresis: C.Brush.Color := RGBToColor(44, 128, 212);
        ntpcsDirtyOctreeRebuilding:     C.Brush.Color := RGBToColor(226, 86, 54);
        ntpcsUnallocatedOutside:        C.Brush.Color := RGBToColor(34, 38, 46);
      end;
      C.Pen.Color := RGBToColor(22, 26, 32);
      C.Rectangle(
        GridL + X * CellS,
        GridT + Z * CellS,
        GridL + (X + 1) * CellS - 2,
        GridT + (Z + 1) * CellS - 2);
    end;

  for I := 0 to 1 do
  begin
    Inv := FMgr.GetInvoker(I);
    IX := GridL + 4 * CellS + Round((Inv.WorldPosXZ.X / 28.0) * CellS);
    IZ := GridT + 4 * CellS + Round((Inv.WorldPosXZ.Y / 28.0) * CellS);
    RG := Round((Inv.GenerationRadiusM / 28.0) * CellS);
    RR := Round((Inv.RemovalRadiusM / 28.0) * CellS);

    C.Brush.Style := bsClear;
    C.Pen.Color := RGBToColor(96, 248, 162);
    C.Ellipse(IX - RG, IZ - RG, IX + RG, IZ + RG);
    C.Pen.Color := RGBToColor(92, 186, 252);
    C.Ellipse(IX - RR, IZ - RR, IX + RR, IZ + RR);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(252, 214, 58);
    C.Ellipse(IX - 6, IZ - 6, IX + 6, IZ + 6);
  end;
  C.Clipping := False;

  YCursor := GridT + 8 * CellS + 24;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'UNavigationInvokerComponent Radii & Tile Residency:');
  Inc(YCursor, 26);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 1 do
  begin
    Inv := FMgr.GetInvoker(I);
    C.Font.Color := RGBToColor(232, 238, 248);
    C.TextOut(18, YCursor, Format('%s  |  GenRadius=%.0fm  |  RemovalRadius=%.0fm',
      [Inv.InvokerActorName, Inv.GenerationRadiusM, Inv.RemovalRadiusM]));
    Inc(YCursor, 24);
  end;
  C.Font.Color := RGBToColor(112, 232, 168);
  C.TextOut(18, YCursor + 4, Format(
    'Cold Tiles: %d / 64 (%.1f%% Nav RAM Saved) | Rebuild: %.2f ms',
    [FLastReport.UnallocatedColdTiles,
     FLastReport.RamSavedVsFullWorldBakePct,
     FLastReport.OctreeDirtyRebuildMs]));
end;

procedure TNavMeshInvokerPoolForm.BtnCycleScenarioClick(Sender: TObject);
begin
  case FMgr.Scenario of
    nispTwoSquadsConvergingOpenWorld:      FMgr.Scenario := nispSingleHeroTightPoolBudget;
    nispSingleHeroTightPoolBudget:         FMgr.Scenario := nispDynamicBridgeCollapseDirtyRebuild;
    nispDynamicBridgeCollapseDirtyRebuild: FMgr.Scenario := nispTwoSquadsConvergingOpenWorld;
  end;
  RebuildNavScene;
  RefreshView;
end;

procedure TNavMeshInvokerPoolForm.BtnCyclePoolCapClick(Sender: TObject);
begin
  if FMgr.MaxTilePoolSize <= 16 then
    FMgr.MaxTilePoolSize := 32
  else if FMgr.MaxTilePoolSize <= 36 then
    FMgr.MaxTilePoolSize := 56
  else
    FMgr.MaxTilePoolSize := 14;
  RebuildNavScene;
  RefreshView;
end;

procedure TNavMeshInvokerPoolForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

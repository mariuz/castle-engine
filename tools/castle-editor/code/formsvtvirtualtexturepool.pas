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

{ Unreal Engine 5.5 Streaming Virtual Texturing (`SVT`) `UDIM` Multi-Tile
  Feedback Buffer & Physical Tile Pool Studio
  (@link(TSvtVirtualTexturePoolForm) — Phase 451). }
unit FormSvtVirtualTexturePool;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSvtVirtualTexturePool;

type
  TSvtVirtualTextureModifiedCallback = procedure(const UndoComment: String) of object;

  TSvtVirtualTexturePoolForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSvtVirtualTextureModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAuditor: TSvtVirtualTexturePoolAuditor;
    FLastReport: TSvtVirtualTexturePoolReport;

    FLblSummary: TLabel;
    FPaintSvt: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildSvtScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintUdimGridAndPhysicalPools(Sender: TObject);

    procedure BtnCycleFeedbackClick(Sender: TObject);
    procedure BtnCyclePoolScaleClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSvtVirtualTextureModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSvtVirtualTexturePoolForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSvtVirtualTextureModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAuditor := TSvtVirtualTexturePoolAuditor.Create;

  Caption := 'UE 5.5 Streaming Virtual Texturing (SVT) & UDIM Tile Pool Studio (Phase 451)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildSvtScene;
  RefreshView;
end;

destructor TSvtVirtualTexturePoolForm.Destroy;
begin
  FreeAndNil(FAuditor);
  inherited Destroy;
end;

procedure TSvtVirtualTexturePoolForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSvtVirtualTexturePoolForm.BuildUi;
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

  AddBtn('Cycle Feedback Camera View', @BtnCycleFeedbackClick);
  AddBtn('Cycle r.VT.PoolSizeScale (1x/2x)', @BtnCyclePoolScaleClick);
  AddBtn('Copy SVT Pool Report', @BtnCopyReportClick);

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
    'UE 5.5 Streaming Virtual Texturing (UVirtualTexture2D) — UDIM 1001..1034 Feedback + 136px Physical Pools';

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

  FPaintSvt := TPaintBox.Create(Self);
  FPaintSvt.Parent := PnlCenter;
  FPaintSvt.Align := alClient;
  FPaintSvt.OnPaint := @PaintUdimGridAndPhysicalPools;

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

procedure TSvtVirtualTexturePoolForm.RebuildSvtScene;
begin
  FLastReport := FAuditor.AuditSvtPool;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAuditor.SpawnSvtUdimMatrixInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.45, 3.85, 4.75),
      Vector3(-0.52, -0.56, -0.64).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAuditor.SpawnSvtUdimMatrixInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit SVT Virtual Texture Pool');
  end;
end;

procedure TSvtVirtualTexturePoolForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Pool: %.1f MB (%.1f%% VRAM Saved) | Tiles: %d/%d | Transcode: %.2f ms | Mip Drops: %d',
    [FLastReport.ActivePoolRamMB,
     FLastReport.VramSavedPct,
     FLastReport.TotalResidentPhysicalTiles,
     FLastReport.TotalPoolCapacityTiles,
     FLastReport.AsyncTranscodeMs,
     FLastReport.MipDropThrashCount]);

  FMemoReport.Lines.Text :=
    TSvtVirtualTexturePoolAuditor.BuildMarkdownReport(FLastReport, FAuditor);
  FPaintSvt.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSvtVirtualTexturePoolForm.PaintUdimGridAndPhysicalPools(Sender: TObject);
var
  C: TCanvas;
  W, H, U, V, Idx, GridL, GridT, CellW, CellH, X0, Y0, BarW, I, YCursor: Integer;
  T: TSvtUdimTileEntry;
  P: TSvtPhysicalPoolBucket;
begin
  C := FPaintSvt.Canvas;
  W := FPaintSvt.Width;
  H := FPaintSvt.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '4x4 UDIM 1001..1034 Page Table & GPU Feedback Mips:');

  GridL := 22;
  GridT := 38;
  CellW := (W - 44) div 4;
  CellH := 68;

  for V := 0 to 3 do
    for U := 0 to 3 do
    begin
      Idx := V * 4 + U;
      T := FAuditor.GetUdimTile(Idx);
      X0 := GridL + U * CellW;
      Y0 := GridT + (3 - V) * CellH;

      C.Brush.Style := bsSolid;
      if T.IsThrashingDrop then
      begin
        C.Brush.Color := RGBToColor(112, 32, 38);
        C.Pen.Color := RGBToColor(250, 88, 92);
      end else
      if T.ResidentMip = 0 then
      begin
        C.Brush.Color := RGBToColor(26, 98, 66);
        C.Pen.Color := RGBToColor(72, 234, 152);
      end else
      if T.ResidentMip <= 2 then
      begin
        C.Brush.Color := RGBToColor(26, 68, 108);
        C.Pen.Color := RGBToColor(78, 186, 252);
      end else
      begin
        C.Brush.Color := RGBToColor(30, 36, 46);
        C.Pen.Color := RGBToColor(78, 92, 114);
      end;
      C.Rectangle(X0, Y0, X0 + CellW - 4, Y0 + CellH - 4);

      C.Brush.Style := bsClear;
      C.Font.Size := 8;
      C.Font.Style := [fsBold];
      C.Font.Color := RGBToColor(242, 246, 252);
      C.TextOut(X0 + 7, Y0 + 7, Format('UDIM %d', [T.UdimCode]));

      C.Font.Style := [];
      C.Font.Color := RGBToColor(196, 224, 248);
      C.TextOut(X0 + 7, Y0 + 26, Format('Mip %d (%d tl)', [T.ResidentMip, T.PhysicalTilesUsed]));
      if T.IsThrashingDrop then
      begin
        C.Font.Color := RGBToColor(255, 162, 162);
        C.TextOut(X0 + 7, Y0 + 44, 'POOL DROP!');
      end else
      begin
        C.Font.Color := RGBToColor(138, 226, 178);
        C.TextOut(X0 + 7, Y0 + 44, 'Resident OK');
      end;
    end;

  YCursor := GridT + 4 * CellH + 18;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'FVirtualTextureSystem Physical Format Pools (136x136):');
  Inc(YCursor, 26);

  for I := 0 to 2 do
  begin
    P := FAuditor.GetPhysicalPool(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 32, 44);
    C.Pen.Color := RGBToColor(58, 154, 232);
    C.Rectangle(18, YCursor, W - 18, YCursor + 78);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, P.FormatName);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 208, 232);
    C.TextOut(28, YCursor + 26, Format('%d / %d Tiles (%.1f%%)  |  Pool RAM: %.1f MB',
      [P.AllocatedTiles, P.CapacityTiles, P.OccupancyPct, P.PoolRamMB]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 50, W - 32, YCursor + 64);
    BarW := Round(EnsureRange(P.OccupancyPct / 100.0, 0.03, 1.0) * (W - 60));
    if P.OccupancyPct > 95.0 then
      C.Brush.Color := RGBToColor(246, 86, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 50, 28 + BarW, YCursor + 64);

    Inc(YCursor, 88);
  end;
end;

procedure TSvtVirtualTexturePoolForm.BtnCycleFeedbackClick(Sender: TObject);
begin
  case FAuditor.Scenario of
    sfsCloseUpHero1001to1004Mip0:  FAuditor.Scenario := sfsWideEstablishingMip3to5;
    sfsWideEstablishingMip3to5:    FAuditor.Scenario := sfsPoolOverflowEvictionThrash;
    sfsPoolOverflowEvictionThrash: FAuditor.Scenario := sfsCloseUpHero1001to1004Mip0;
  end;
  RebuildSvtScene;
  RefreshView;
end;

procedure TSvtVirtualTexturePoolForm.BtnCyclePoolScaleClick(Sender: TObject);
begin
  if FAuditor.PoolSizeScale < 1.5 then
    FAuditor.PoolSizeScale := 2.0
  else
    FAuditor.PoolSizeScale := 1.0;
  RebuildSvtScene;
  RefreshView;
end;

procedure TSvtVirtualTexturePoolForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

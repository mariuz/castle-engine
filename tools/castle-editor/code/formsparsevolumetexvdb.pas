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

{ Unreal Engine 5.5 `Sparse Volume Textures` (`UAnimatedSparseVolumeTexture` &
  `FStreamingManagerSVT`) OpenVDB Page-Table Streamer Studio
  (@link(TSparseVolumeTexVdbForm) — Phase 474, 194 UE Studios). }
unit FormSparseVolumeTexVdb;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSparseVolumeTexVdb;

type
  TSparseVolumeTexVdbModifiedCallback = procedure(const UndoComment: String) of object;

  TSparseVolumeTexVdbForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSparseVolumeTexVdbModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FStreamer: TSparseVolumeTexVdbStreamer;
    FLastReport: TSparseVolumeVdbReport;

    FLblSummary: TLabel;
    FPaintMips: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildVdbScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSvtPageTableMips(Sender: TObject);

    procedure BtnSparseMipStreamerClick(Sender: TObject);
    procedure BtnLockedMipZeroClick(Sender: TObject);
    procedure BtnNaiveDenseVolumeClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSparseVolumeTexVdbModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSparseVolumeTexVdbForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSparseVolumeTexVdbModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FStreamer := TSparseVolumeTexVdbStreamer.Create;

  Caption := 'UE 5.5 Sparse Volume Textures (UAnimatedSparseVolumeTexture) OpenVDB Studio (Phase 474)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildVdbScene;
  RefreshView;
end;

destructor TSparseVolumeTexVdbForm.Destroy;
begin
  FreeAndNil(FStreamer);
  inherited Destroy;
end;

procedure TSparseVolumeTexVdbForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSparseVolumeTexVdbForm.BuildUi;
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

  AddBtn('SVT Demand Mip Streamer (68.4 MB, 91.6% Saved)', @BtnSparseMipStreamerClick);
  AddBtn('Locked Mip 0 Sparse Pool (112.8 MB)', @BtnLockedMipZeroClick);
  AddBtn('Dense 3D Volume Baseline (816 MB!)', @BtnNaiveDenseVolumeClick);
  AddBtn('Copy SVT OpenVDB Report', @BtnCopyReportClick);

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
    'UE 5.5 Sparse Volume Textures (UAnimatedSparseVolumeTexture + FStreamingManagerSVT) — 16^3 Brick Page Table';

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

  FPaintMips := TPaintBox.Create(Self);
  FPaintMips.Parent := PnlCenter;
  FPaintMips.Align := alClient;
  FPaintMips.OnPaint := @PaintSvtPageTableMips;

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

procedure TSparseVolumeTexVdbForm.RebuildVdbScene;
begin
  FLastReport := FStreamer.StreamVdbSequence;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FStreamer.SpawnSparseVdbBricksInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(4.10, 2.35, 5.20),
      Vector3(-0.60, -0.26, -0.76).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FStreamer.SpawnSparseVdbBricksInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Stream Sparse Volume Texture OpenVDB Sequence');
  end;
end;

procedure TSparseVolumeTexVdbForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Bricks (16^3): %d | VRAM: %.1f MB / %.1f MB Dense (%.1f%% Saved) | Stream I/O: %.1f MB/s',
    [FLastReport.TotalBrickPoolBricks,
     FLastReport.ResidentVramMb,
     FLastReport.DenseEquivalentVramMb,
     FLastReport.EmptyVoxelSavingsPct,
     FLastReport.StreamingIoBandwidthMbSec]);

  FMemoReport.Lines.Text := TSparseVolumeTexVdbStreamer.BuildMarkdownReport(FLastReport, FStreamer);
  FPaintMips.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSparseVolumeTexVdbForm.PaintSvtPageTableMips(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, CellW, CellH, RowTop, BarW, I: Integer;
  Occupied: Boolean;
  M: TSvtMipLevelResidency;
begin
  C := FPaintMips.Canvas;
  W := FPaintMips.Width;
  H := FPaintMips.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, 'SVT 16^3 Brick Page-Table Slice (91.6% Null Air Skipped):');

  CellW := Max(18, (W - 36) div 14);
  CellH := 22;
  C.Brush.Style := bsSolid;
  for GY := 0 to 5 do
    for GX := 0 to 13 do
    begin
      Occupied := Abs(GX - 6.5) <= (1.6 + (5 - GY) * 0.55);
      if Occupied then
        C.Brush.Color := RGBToColor(Byte(240 - GY * 22), Byte(132 - GY * 14), 48)
      else if FStreamer.Mode = svsNaiveDense3dVolumeTexture then
        C.Brush.Color := RGBToColor(112, 36, 42)
      else
        C.Brush.Color := RGBToColor(24, 28, 34);
      C.Pen.Color := RGBToColor(40, 46, 54);
      C.Rectangle(16 + GX * CellW, 38 + GY * CellH, 16 + (GX + 1) * CellW, 38 + (GY + 1) * CellH);
    end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(175, 190, 210);
  C.Font.Style := [];
  C.TextOut(16, 176, 'Amber = Resident 16^3 VDB Plume Brick | Slate = Unallocated Null Tile');

  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 208, 'FStreamingManagerSVT Mip Chain Residency (Mips 0..4):');

  for I := 0 to 4 do
  begin
    M := FStreamer.GetMipResidency(I);
    RowTop := 236 + I * 80;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    C.Pen.Color := RGBToColor(58, 78, 96);
    C.Rectangle(16, RowTop, W - 16, RowTop + 68);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(240, 244, 250);
    C.Font.Style := [fsBold];
    C.TextOut(24, RowTop + 8, M.GridResolution);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(140, 224, 178);
    C.TextOut(24, RowTop + 28, Format('Bricks: %d / %d Dense | Resident: %.2f MB (%.1f%% Non-Empty)',
      [M.OccupiedBricks16, M.DenseEquivalentBricks, M.ResidentVramMb, M.NonEmptyOccupancyPct]));

    BarW := Round(EnsureRange(M.OccupiedBricks16 / Max(1, M.DenseEquivalentBricks), 0.08, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    if FStreamer.Mode = svsNaiveDense3dVolumeTexture then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(242, 148, 56);
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 50, 24 + BarW, RowTop + 58);
    C.Pen.Style := psSolid;
  end;
end;

procedure TSparseVolumeTexVdbForm.BtnSparseMipStreamerClick(Sender: TObject);
begin
  FStreamer.Mode := svsSparseBrickMipStreamer;
  RebuildVdbScene;
  RefreshView;
end;

procedure TSparseVolumeTexVdbForm.BtnLockedMipZeroClick(Sender: TObject);
begin
  FStreamer.Mode := svsResidentMipZeroLocked;
  RebuildVdbScene;
  RefreshView;
end;

procedure TSparseVolumeTexVdbForm.BtnNaiveDenseVolumeClick(Sender: TObject);
begin
  FStreamer.Mode := svsNaiveDense3dVolumeTexture;
  RebuildVdbScene;
  RefreshView;
end;

procedure TSparseVolumeTexVdbForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

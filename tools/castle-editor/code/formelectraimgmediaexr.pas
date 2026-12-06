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

{ Unreal Engine 5.5 `Electra Media Player` & `ImgMedia` (`UImgMediaSource` &
  `UMediaPlateComponent`) Tiled OpenEXR Mip-Sequence Cache & SMPTE A/V Sync
  Studio (@link(TElectraImgMediaExrForm) — Phase 459). }
unit FormElectraImgMediaExr;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolElectraImgMediaExr;

type
  TElectraImgMediaModifiedCallback = procedure(const UndoComment: String) of object;

  TElectraImgMediaExrForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TElectraImgMediaModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FStreamer: TElectraImgMediaExrStreamer;
    FLastReport: TElectraImgMediaReport;

    FLblSummary: TLabel;
    FPaintExr: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildMediaScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintExrTileMaskAndPlates(Sender: TObject);

    procedure BtnSmartMipTilesClick(Sender: TObject);
    procedure BtnCloseUpHeroClick(Sender: TObject);
    procedure BtnNaive4KStallClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TElectraImgMediaModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TElectraImgMediaExrForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TElectraImgMediaModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FStreamer := TElectraImgMediaExrStreamer.Create;

  Caption := 'UE 5.5 Electra & ImgMedia Tiled OpenEXR Mip Streamer Studio (Phase 459)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildMediaScene;
  RefreshView;
end;

destructor TElectraImgMediaExrForm.Destroy;
begin
  FreeAndNil(FStreamer);
  inherited Destroy;
end;

procedure TElectraImgMediaExrForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TElectraImgMediaExrForm.BuildUi;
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

  AddBtn('Smart EXR Mip + Tile Culling', @BtnSmartMipTilesClick);
  AddBtn('Close-Up 4K Mip0 Frustum', @BtnCloseUpHeroClick);
  AddBtn('Naive Full-4K EXR Overload', @BtnNaive4KStallClick);
  AddBtn('Copy ImgMedia Report', @BtnCopyReportClick);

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
    'UE 5.5 Electra + ImgMedia (UImgMediaSource) — Tiled OpenEXR Camera-Distance Mips + PTS A/V Clock Sync';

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

  FPaintExr := TPaintBox.Create(Self);
  FPaintExr.Parent := PnlCenter;
  FPaintExr.Align := alClient;
  FPaintExr.OnPaint := @PaintExrTileMaskAndPlates;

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

procedure TElectraImgMediaExrForm.RebuildMediaScene;
begin
  FLastReport := FStreamer.StreamImgMediaSequence;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FStreamer.SpawnMediaScreensInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.95, 2.15, 4.95),
      Vector3(-0.18, -0.22, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FStreamer.SpawnMediaScreensInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Stream ImgMedia OpenEXR Mips');
  end;
end;

procedure TElectraImgMediaExrForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'NVMe Read: %.1f MB/s (%.1f%% Saved) | A/V PTS Drift: %.2f ms | Dropped Frames: %d',
    [FLastReport.TotalDiskReadMBps,
     FLastReport.BandwidthSavedPct,
     FLastReport.AvPtsSyncDriftMs,
     FLastReport.DroppedExrFrames]);

  FMemoReport.Lines.Text :=
    TElectraImgMediaExrStreamer.BuildMarkdownReport(FLastReport, FStreamer);
  FPaintExr.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TElectraImgMediaExrForm.PaintExrTileMaskAndPlates(Sender: TObject);
var
  C: TCanvas;
  W, H, TX, TY, CellW, CellH, I, BarW, YCursor: Integer;
  P: TImgMediaExrPlateTrack;
begin
  C := FPaintExr.Canvas;
  W := FPaintExr.Width;
  H := FPaintExr.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '16x8 Tiled OpenEXR Frustum Residency (Green=Streamed):');

  CellW := (W - 40) div 16;
  CellH := 18;
  for TY := 0 to 7 do
    for TX := 0 to 15 do
    begin
      C.Brush.Style := bsSolid;
      if FLastReport.DroppedExrFrames > 0 then
        C.Brush.Color := RGBToColor(196, 62, 66)
      else if (TX >= 2) and (TX <= 13) and (TY >= 1) and (TY <= 6) then
        C.Brush.Color := RGBToColor(44, 194, 128)
      else
        C.Brush.Color := RGBToColor(32, 38, 48);
      C.Pen.Color := RGBToColor(20, 24, 30);
      C.Rectangle(20 + TX * CellW, 36 + TY * CellH, 20 + (TX + 1) * CellW - 2, 36 + (TY + 1) * CellH - 2);
    end;

  YCursor := 202;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'UMediaPlateComponent EXR Mip & Ring-Buffer Tracks:');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    P := FStreamer.GetPlateTrack(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 32, 44);
    C.Pen.Color := RGBToColor(58, 162, 236);
    C.Rectangle(18, YCursor, W - 18, YCursor + 94);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  (Dist: %.1f m)', [P.PlateActorName, P.CameraDistanceM]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, Format('Selected EXR Level: Mip%d  |  Active Tiles: %d / %d',
      [P.SelectedExrMip, P.ActiveExrTiles, P.TotalExrTiles]));
    C.TextOut(28, YCursor + 48, Format('NVMe Bandwidth: %.1f MB/s  |  Ring Buffer: %.0f%%',
      [P.StreamBandwidthMBps, P.RingBufferFillPct]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 70, W - 32, YCursor + 82);
    BarW := Round(EnsureRange(P.RingBufferFillPct / 100.0, 0.05, 1.0) * (W - 60));
    if P.RingBufferFillPct < 50.0 then
      C.Brush.Color := RGBToColor(246, 82, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 70, 28 + BarW, YCursor + 82);

    Inc(YCursor, 104);
  end;
end;

procedure TElectraImgMediaExrForm.BtnSmartMipTilesClick(Sender: TObject);
begin
  FStreamer.Preset := imspSmartCameraDistanceMipTiles;
  RebuildMediaScene;
  RefreshView;
end;

procedure TElectraImgMediaExrForm.BtnCloseUpHeroClick(Sender: TObject);
begin
  FStreamer.Preset := imspHeroCloseUpMip0FrustumCrop;
  RebuildMediaScene;
  RefreshView;
end;

procedure TElectraImgMediaExrForm.BtnNaive4KStallClick(Sender: TObject);
begin
  FStreamer.Preset := imspNaiveFull4KUnmipmappedStall;
  RebuildMediaScene;
  RefreshView;
end;

procedure TElectraImgMediaExrForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 Local Fog Volumes & Sparse VDB Heterogeneous Volume
  Raymarcher Studio (@link(THeterogeneousVolumesForm) —
  `UHeterogeneousVolumeComponent` Parity, Phase 424). }
unit FormHeterogeneousVolumes;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolHeterogeneousVolumes;

type
  THeterogeneousVolumesModifiedCallback = procedure(const UndoComment: String) of object;

  THeterogeneousVolumesForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: THeterogeneousVolumesModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FMarcher: THeterogeneousVolumeMarcher;
    FLastReport: THeterogeneousVolumeReport;

    FLblSummary: TLabel;
    FPaintVdb: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildVolumes;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRaymarchedPlumeAndBlackbodyRamp(Sender: TObject);

    procedure BtnFireballClick(Sender: TObject);
    procedure BtnSmokeClick(Sender: TObject);
    procedure BtnLocalFogClick(Sender: TObject);
    procedure BtnCycleKelvinClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: THeterogeneousVolumesModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor THeterogeneousVolumesForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: THeterogeneousVolumesModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FMarcher := THeterogeneousVolumeMarcher.Create;

  Caption := 'UE 5.5 Local Fog Volumes & Sparse VDB Heterogeneous Volume Raymarcher Studio (Phase 424)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildVolumes;
  RefreshView;
end;

destructor THeterogeneousVolumesForm.Destroy;
begin
  FreeAndNil(FMarcher);
  inherited Destroy;
end;

procedure THeterogeneousVolumesForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure THeterogeneousVolumesForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 175;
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

  AddBtn('Pyroclastic Fireball VDB', @BtnFireballClick);
  AddBtn('Dense Smoke Column', @BtnSmokeClick);
  AddBtn('Swamp Local Fog Basin', @BtnLocalFogClick);
  AddBtn('Cycle Blackbody (K)', @BtnCycleKelvinClick);
  AddBtn('Copy Volume Report', @BtnCopyReportClick);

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
    'UE 5.5 Heterogeneous Volumes + ULocalFogVolumeComponent — Sparse 8x8x8 NanoVDB Brick Skip + Planckian Blackbody Raymarch';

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
  FViewportHost.Width := 480;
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

  FPaintVdb := TPaintBox.Create(Self);
  FPaintVdb.Parent := PnlCenter;
  FPaintVdb.Align := alClient;
  FPaintVdb.OnPaint := @PaintRaymarchedPlumeAndBlackbodyRamp;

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

procedure THeterogeneousVolumesForm.RebuildVolumes;
begin
  FLastReport := FMarcher.MarchHeterogeneousVolume;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FMarcher.SpawnVolumetricStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.2, 2.4, 3.8),
      Vector3(-0.56, -0.26, -0.78).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FMarcher.SpawnVolumetricStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('March Heterogeneous Volume');
  end;
end;

procedure THeterogeneousVolumesForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Bricks: %d/%d (%.1f%% Empty Skip) | Peak: %.0f K | LocalFog Opacity: %.1f%%',
    [THeterogeneousVolumeMarcher.PresetTitle(FLastReport.Preset),
     FLastReport.OccupiedSparseBrickCount,
     FLastReport.TotalCandidateBrickSlots,
     FLastReport.EmptySpaceSkipPercent,
     FLastReport.PeakTemperatureKelvin,
     FLastReport.AnalyticLocalFogOpticalDepth * 100.0]);

  FMemoReport.Lines.Text :=
    THeterogeneousVolumeMarcher.BuildMarkdownReport(FLastReport);
  FPaintVdb.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure THeterogeneousVolumesForm.PaintRaymarchedPlumeAndBlackbodyRamp(Sender: TObject);
var
  C: TCanvas;
  W, H, SX, SY, CellSz, LeftX, TopY, RampY, RampW, I: Integer;
  ColV: TVector3;
begin
  C := FPaintVdb.Canvas;
  W := FPaintVdb.Width;
  H := FPaintVdb.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  LeftX := 24;
  TopY := 38;
  CellSz := 11;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(LeftX, 12, 'Beer-Lambert + Blackbody Raymarched Heterogeneous Slice:');

  for SY := 0 to 31 do
    for SX := 0 to 31 do
    begin
      ColV := FMarcher.GetSliceRadiance(SX, SY);
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(
        EnsureRange(Round(ColV.X * 255), 0, 255),
        EnsureRange(Round(ColV.Y * 255), 0, 255),
        EnsureRange(Round(ColV.Z * 255), 0, 255));
      C.FillRect(LeftX + SX * CellSz, TopY + SY * CellSz,
                 LeftX + (SX + 1) * CellSz, TopY + (SY + 1) * CellSz);
    end;

  RampY := TopY + 32 * CellSz + 32;
  RampW := W - 48;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(250, 186, 82);
  C.TextOut(LeftX, RampY - 22, 'Planckian Blackbody Emission Spectrum (800 K -> 4200 K):');

  for I := 0 to 63 do
  begin
    ColV := THeterogeneousVolumeMarcher.BlackbodyKelvinToRgb(800.0 + (I / 63.0) * 3400.0);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      EnsureRange(Round(ColV.X * 255), 0, 255),
      EnsureRange(Round(ColV.Y * 255), 0, 255),
      EnsureRange(Round(ColV.Z * 255), 0, 255));
    C.FillRect(LeftX + (I * RampW) div 64, RampY,
               LeftX + ((I + 1) * RampW) div 64 + 1, RampY + 28);
  end;

  C.Brush.Style := bsClear;
  C.Font.Style := [];
  C.Font.Color := RGBToColor(186, 206, 228);
  C.TextOut(LeftX, RampY + 40, Format(
    'Sparse NanoVDB Skip: %.1f%% empty bricks skipped (%d / %d occupied)',
    [FLastReport.EmptySpaceSkipPercent,
     FLastReport.OccupiedSparseBrickCount,
     FLastReport.TotalCandidateBrickSlots]));
  C.TextOut(LeftX, RampY + 62, Format(
    'ULocalFogVolumeComponent Analytic Integral: %.1f%% optical in-scatter (0 ray steps)',
    [FLastReport.AnalyticLocalFogOpticalDepth * 100.0]));
end;

procedure THeterogeneousVolumesForm.BtnFireballClick(Sender: TObject);
begin
  FMarcher.Preset := hvpPyroclasticFireballPlume;
  RebuildVolumes;
  RefreshView;
end;

procedure THeterogeneousVolumesForm.BtnSmokeClick(Sender: TObject);
begin
  FMarcher.Preset := hvpDenseIndustrialSmoke;
  RebuildVolumes;
  RefreshView;
end;

procedure THeterogeneousVolumesForm.BtnLocalFogClick(Sender: TObject);
begin
  FMarcher.Preset := hvpSwampLocalGroundFog;
  RebuildVolumes;
  RefreshView;
end;

procedure THeterogeneousVolumesForm.BtnCycleKelvinClick(Sender: TObject);
begin
  if FMarcher.BlackbodyScaleKelvin >= 4200.0 then
    FMarcher.BlackbodyScaleKelvin := 2000.0
  else
    FMarcher.BlackbodyScaleKelvin := FMarcher.BlackbodyScaleKelvin + 1100.0;
  RebuildVolumes;
  RefreshView;
end;

procedure THeterogeneousVolumesForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 Virtual Shadow Maps (`VSM`) Clipmap & `16K` Page Cache
  Visualizer Studio (@link(TVirtualShadowMapsForm) — `FVirtualShadowMapArray` &
  `Virtual Shadow Map -> Cached Page` Parity, Phase 412). }
unit FormVirtualShadowMaps;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolVirtualShadowMaps;

type
  TVirtualShadowMapsModifiedCallback = procedure(const UndoComment: String) of object;

  TVirtualShadowMapsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TVirtualShadowMapsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FVsm: TVirtualShadowMapManager;
    FLastReport: TVsmTelemetryReport;
    FCamPos: TVector3;

    FLblSummary: TLabel;
    FPaintVsm: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure SyncPreviewScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintVsmCachedPagesAndClipmaps(Sender: TObject);

    procedure BtnStepMovableClick(Sender: TObject);
    procedure BtnStepStaticOnlyClick(Sender: TObject);
    procedure BtnScrollCameraClick(Sender: TObject);
    procedure BtnResetCacheClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TVirtualShadowMapsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TVirtualShadowMapsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TVirtualShadowMapsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FVsm := TVirtualShadowMapManager.Create;
  FCamPos := Vector3(0.0, 2.5, 0.0);

  Caption := 'UE 5.5 Virtual Shadow Maps (VSM) Clipmap & 16K Page Cache Visualizer (FVirtualShadowMapArray — Phase 412)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  { Prime frame 1 (cold) + frame 2 (warm static cache + dynamic invalidation) }
  FVsm.StepVsmFrame(FCamPos, False);
  FLastReport := FVsm.StepVsmFrame(FCamPos, True);
  SyncPreviewScene;
  RefreshView;
end;

destructor TVirtualShadowMapsForm.Destroy;
begin
  FreeAndNil(FVsm);
  inherited Destroy;
end;

procedure TVirtualShadowMapsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TVirtualShadowMapsForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 180;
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

  AddBtn('Step Movable Actor (Invalidate Red)', @BtnStepMovableClick);
  AddBtn('Step Static Frame (100% Green Cache)', @BtnStepStaticOnlyClick);
  AddBtn('Scroll Camera (+Toroidal Edge)', @BtnScrollCameraClick);
  AddBtn('Flush VSM Cache', @BtnResetCacheClick);
  AddBtn('Copy VSM Report', @BtnCopyReportClick);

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
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 Virtual Shadow Maps (16384x16384 Virtual Address Space) — Cached Static (Green) vs. Movable Invalidated (Red) Pages';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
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

  FPaintVsm := TPaintBox.Create(Self);
  FPaintVsm.Parent := PnlCenter;
  FPaintVsm.Align := alClient;
  FPaintVsm.OnPaint := @PaintVsmCachedPagesAndClipmaps;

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

procedure TVirtualShadowMapsForm.SyncPreviewScene;
begin
  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FVsm.SpawnVsmCourtyardShowcaseInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(4.6, 3.9, 5.4),
      Vector3(-0.56, -0.45, -0.69).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FVsm.SpawnVsmCourtyardShowcaseInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Update VSM Shadow Stage');
  end;
end;

procedure TVirtualShadowMapsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '16Kx16K VSM | Pool: %d/%d Pages (%.1f MB vs %.0f MB Dense = -%.1f%% VRAM) | Cache Hit: %.1f%% | Invalidated: %d | SMRT Penumbra: %.1f mm',
    [FLastReport.AllocatedPhysicalPages,
     FLastReport.MaxPhysicalPoolPages,
     FLastReport.PhysicalPoolUsedMegabytes,
     FLastReport.DenseUnvirtualizedMegabytes,
     FLastReport.VramSavingsPercent,
     FLastReport.CacheHitRatePercent,
     FLastReport.InvalidatedDynamicPages,
     FLastReport.SampleContactPenumbraMm]);

  FMemoReport.Lines.Text :=
    TVirtualShadowMapManager.BuildMarkdownReport(FLastReport);
  FPaintVsm.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TVirtualShadowMapsForm.BtnStepMovableClick(Sender: TObject);
begin
  FLastReport := FVsm.StepVsmFrame(FCamPos, True);
  SyncPreviewScene;
  RefreshView;
end;

procedure TVirtualShadowMapsForm.BtnStepStaticOnlyClick(Sender: TObject);
begin
  FLastReport := FVsm.StepVsmFrame(FCamPos, False);
  RefreshView;
end;

procedure TVirtualShadowMapsForm.BtnScrollCameraClick(Sender: TObject);
begin
  FCamPos := FCamPos + Vector3(0.85, 0.0, 0.45);
  FLastReport := FVsm.StepVsmFrame(FCamPos, True);
  RefreshView;
end;

procedure TVirtualShadowMapsForm.BtnResetCacheClick(Sender: TObject);
begin
  FVsm.ResetCacheHistory;
  FLastReport := FVsm.StepVsmFrame(FCamPos, True);
  RefreshView;
end;

procedure TVirtualShadowMapsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TVirtualShadowMapsForm.PaintVsmCachedPagesAndClipmaps(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GZ, CellSz, GridLeft, GridTop, RingTop, CX, CY, R, L: Integer;
  St: TVsmPageCacheState;
begin
  C := FPaintVsm.Canvas;
  W := FPaintVsm.Width;
  H := FPaintVsm.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Section 1: UE 5.5 'Virtual Shadow Map -> Cached Page' Viewmode Grid }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, 'VSM Clipmap L0 Page Table (Green=Cached, Red=Movable, Cyan=Scroll)');

  GridLeft := 14;
  GridTop := 34;
  CellSz := Min(288, W - 32) div 16;

  for GZ := 0 to 15 do
    for GX := 0 to 15 do
    begin
      St := FVsm.DiagnosticL0Grid[GZ, GX];
      C.Brush.Style := bsSolid;
      case St of
        vpcsUnmappedEmpty:
          begin
            C.Brush.Color := RGBToColor(24, 26, 32);
            C.Pen.Color := RGBToColor(40, 44, 52);
          end;
        vpcsCachedCleanStatic:
          begin
            C.Brush.Color := RGBToColor(32, 118, 62);
            C.Pen.Color := RGBToColor(78, 214, 122);
          end;
        vpcsNewlyAllocated:
          begin
            C.Brush.Color := RGBToColor(28, 96, 168);
            C.Pen.Color := RGBToColor(92, 196, 255);
          end;
        vpcsInvalidatedByDynamicActor:
          begin
            C.Brush.Color := RGBToColor(178, 42, 46);
            C.Pen.Color := RGBToColor(255, 112, 108);
          end;
      end;
      C.Rectangle(
        GridLeft + GX * CellSz + 1,
        GridTop + GZ * CellSz + 1,
        GridLeft + (GX + 1) * CellSz,
        GridTop + (GZ + 1) * CellSz);
    end;

  { Legend cards to the right of the 16x16 VSM grid }
  CX := GridLeft + 16 * CellSz + 14;
  C.Font.Style := [fsBold];
  C.Brush.Style := bsClear;

  C.Font.Color := RGBToColor(92, 232, 138);
  C.TextOut(CX, GridTop + 6, Format('Cached Static: %d', [FLastReport.CachedCleanPages]));
  C.Font.Style := [];
  C.Font.Color := RGBToColor(176, 188, 204);
  C.TextOut(CX, GridTop + 24, '0 GPU caster draws!');

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 116, 112);
  C.TextOut(CX, GridTop + 56, Format('Movable Dirty: %d', [FLastReport.InvalidatedDynamicPages]));
  C.Font.Style := [];
  C.Font.Color := RGBToColor(176, 188, 204);
  C.TextOut(CX, GridTop + 74, 'Knight + WPO Canopy');

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(102, 204, 255);
  C.TextOut(CX, GridTop + 106, Format('Scroll Edge: %d', [FLastReport.NewlyAllocatedPages]));
  C.Font.Style := [];
  C.Font.Color := RGBToColor(176, 188, 204);
  C.TextOut(CX, GridTop + 124, 'Toroidal ring shift');

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 208, 104);
  C.TextOut(CX, GridTop + 158, Format('Cache Hit: %.1f%%', [FLastReport.CacheHitRatePercent]));
  C.Font.Style := [];
  C.Font.Color := RGBToColor(176, 188, 204);
  C.TextOut(CX, GridTop + 176, Format('VRAM -%.2f%%', [FLastReport.VramSavingsPercent]));

  { Section 2: 6 Concentric Directional Clipmaps L0..L5 Diagram }
  RingTop := GridTop + 16 * CellSz + 20;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(135, 204, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, RingTop, 'Concentric Directional Clipmaps L0 (+-8m, 0.98mm/tx) .. L5 (+-256m)');

  CX := 125;
  CY := RingTop + 142;
  for L := 5 downto 0 do
  begin
    R := 18 + L * 18;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(20 + (5 - L) * 6, 30 + (5 - L) * 10, 46 + (5 - L) * 14);
    C.Pen.Color := RGBToColor(78 + (5 - L) * 24, 152 + (5 - L) * 16, 245);
    C.Rectangle(CX - R, CY - R, CX + R, CY + R);
  end;

  { Clipmap resolution readout table beside concentric rings }
  for L := 0 to High(FLastReport.Clipmaps) do
  begin
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(256, RingTop + 30 + L * 36,
      Format('L%d (+-%.0fm): %.2f mm/tx',
        [L, FLastReport.Clipmaps[L].HalfExtentMeters, FLastReport.Clipmaps[L].TexelSizeMillimeters]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(156, 218, 176);
    C.TextOut(256, RingTop + 46 + L * 36,
      Format('%d cached / %d dirty pages',
        [FLastReport.Clipmaps[L].CachedStaticPages, FLastReport.Clipmaps[L].InvalidatedDynamicPages]));
  end;
end;

end.

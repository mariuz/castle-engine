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

{ Unreal Engine 5.5 GPU Niagara Sprite, Velocity-Spark & Trail-Ribbon Studio
  (@link(TGpuNiagaraRendererForm) — `UNiagaraSpriteRendererProperties` &
  `UNiagaraRibbonRendererProperties` Parity, Phase 408). }
unit FormGpuNiagaraRenderer;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors, CastleUtils,
  CastleNiagaraStack,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGpuNiagaraRenderer;

type
  TGpuNiagaraRendererModifiedCallback = procedure(const UndoComment: String) of object;

  TGpuNiagaraRendererForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGpuNiagaraRendererModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPreviewBatchScene: TCastleScene;
    FNiagaraHandle: TGpuNiagaraRendererHandle;
    FLastReport: TNiagaraGpuStreamReport;
    FActivePreset: TNiagaraSystemPreset;
    FActiveMode: TGpuNiagaraRenderMode;

    FLblSummary: TLabel;
    FPaintInspector: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildShowcase(const APreset: TNiagaraSystemPreset;
      const AMode: TGpuNiagaraRenderMode);
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintNiagaraGpuInspector(Sender: TObject);

    procedure BtnArcaneSpritesClick(Sender: TObject);
    procedure BtnAnvilSparksClick(Sender: TObject);
    procedure BtnPortalRibbonsClick(Sender: TObject);
    procedure BtnStepStreamVboClick(Sender: TObject);
    procedure BtnCycleSubUvClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGpuNiagaraRendererModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TGpuNiagaraRendererForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGpuNiagaraRendererModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FNiagaraHandle := TGpuNiagaraRendererHandle.Create;
  FNiagaraHandle.SubUvGridDim := 2;
  FActivePreset := nspArcaneVortexPortal;
  FActiveMode := gnrmContinuousTrailRibbons;

  Caption := 'UE 5.5 GPU Niagara Sprite, Velocity-Spark & Trail-Ribbon Streamer (UNiagaraRendererProperties — Phase 408)';
  Width := 1380;
  Height := 800;
  Position := poScreenCenter;
  Color := RGBToColor(22, 22, 24);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildShowcase(FActivePreset, FActiveMode);
  RefreshView;
end;

destructor TGpuNiagaraRendererForm.Destroy;
begin
  if (FPreviewBatchScene <> nil) and (FPreviewBatchScene.RootNode <> nil) then
    FPreviewBatchScene.SetEffects([]);
  FreeAndNil(FNiagaraHandle);
  inherited Destroy;
end;

procedure TGpuNiagaraRendererForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGpuNiagaraRendererForm.BuildUi;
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

  AddBtn('Portal Plasma Ribbons (Trail Strip)', @BtnPortalRibbonsClick);
  AddBtn('Arcane Vortex Sprites (Billboards)', @BtnArcaneSpritesClick);
  AddBtn('Anvil Bounce Sparks (Velocity-Aligned)', @BtnAnvilSparksClick);
  AddBtn('Step Sim + Stream VBO (+4 Frames)', @BtnStepStreamVboClick);
  AddBtn('Cycle SubUV (1x1 / 2x2 / 4x4)', @BtnCycleSubUvClick);
  AddBtn('Copy Niagara GPU Report', @BtnCopyReportClick);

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
    'UE 5.5 UNiagaraSpriteRendererProperties & UNiagaraRibbonRendererProperties — Dynamic Single-Draw GPU VBO Streamer';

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
  PnlBody.Color := RGBToColor(17, 17, 19);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 520;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 600;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 455;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(20, 22, 26);

  FPaintInspector := TPaintBox.Create(Self);
  FPaintInspector.Parent := PnlCenter;
  FPaintInspector.Align := alClient;
  FPaintInspector.OnPaint := @PaintNiagaraGpuInspector;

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

procedure TGpuNiagaraRendererForm.RebuildShowcase(
  const APreset: TNiagaraSystemPreset;
  const AMode: TGpuNiagaraRenderMode);
var
  DummyRep: TNiagaraGpuStreamReport;
  DesignHandle: TGpuNiagaraRendererHandle;
begin
  FActivePreset := APreset;
  FActiveMode := AMode;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPreviewBatchScene := TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
      FViewportHost.Viewport, Self, APreset, AMode,
      FNiagaraHandle.SubUvGridDim, 14, FNiagaraHandle, FLastReport);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.4, 2.5, 4.4),
      Vector3(-0.56, -0.28, -0.78).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    DesignHandle := TGpuNiagaraRendererHandle.Create;
    try
      TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
        FDesignRoot, FDesignOwner, APreset, AMode,
        FNiagaraHandle.SubUvGridDim, 10, DesignHandle, DummyRep);
    finally
      FreeAndNil(DesignHandle);
    end;
    NotifyModified('Spawn GPU Niagara VBO Batch');
  end;
end;

procedure TGpuNiagaraRendererForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | %s | %d Alive (%d SubSparks) -> %d Draw Call (-%.1f%%) | %d Verts / %d Tris (%.1f KB) | SubUV %dx%d | Frames: %d',
    [TGpuNiagaraBatchStreamer.PresetTitle(FLastReport.Preset),
     TGpuNiagaraBatchStreamer.RenderModeTitle(FLastReport.RenderMode),
     FLastReport.ActiveParticles,
     FLastReport.SubSparkParticles,
     FLastReport.GpuBatchedDrawCalls,
     FLastReport.DrawCallReductionPercent,
     FLastReport.VerticesStreamed,
     FLastReport.TrianglesStreamed,
     FLastReport.DynamicVboBytes / 1024.0,
     FLastReport.SubUvGridDim,
     FLastReport.SubUvGridDim,
     FLastReport.FrameStreamCount]);

  FMemoReport.Lines.Text :=
    TGpuNiagaraBatchStreamer.BuildMarkdownReport(FLastReport, FNiagaraHandle);
  FPaintInspector.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGpuNiagaraRendererForm.BtnPortalRibbonsClick(Sender: TObject);
begin
  RebuildShowcase(nspArcaneVortexPortal, gnrmContinuousTrailRibbons);
  RefreshView;
end;

procedure TGpuNiagaraRendererForm.BtnArcaneSpritesClick(Sender: TObject);
begin
  RebuildShowcase(nspArcaneVortexPortal, gnrmCameraFacingSprites);
  RefreshView;
end;

procedure TGpuNiagaraRendererForm.BtnAnvilSparksClick(Sender: TObject);
begin
  RebuildShowcase(nspAnvilSparksCollisionBurst, gnrmVelocityAlignedSparks);
  RefreshView;
end;

procedure TGpuNiagaraRendererForm.BtnStepStreamVboClick(Sender: TObject);
var
  I: Integer;
  CamPos, CamDir, CamUp: TVector3;
begin
  if (FNiagaraHandle = nil) or (FNiagaraHandle.System = nil) then Exit;
  CamPos := Vector3(3.4, 2.5, 4.4);
  CamUp := Vector3(0, 1, 0);
  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
    FViewportHost.Viewport.Camera.GetView(CamPos, CamDir, CamUp);

  for I := 1 to 4 do
  begin
    FNiagaraHandle.System.StepSystem(1.0 / 30.0);
    TGpuNiagaraBatchStreamer.StreamNiagaraFrameToGpu(
      FNiagaraHandle, CamPos, CamUp, FLastReport);
  end;
  RefreshView;
end;

procedure TGpuNiagaraRendererForm.BtnCycleSubUvClick(Sender: TObject);
var
  CamPos, CamDir, CamUp: TVector3;
begin
  case FNiagaraHandle.SubUvGridDim of
    1: FNiagaraHandle.SubUvGridDim := 2;
    2: FNiagaraHandle.SubUvGridDim := 4;
  else
    FNiagaraHandle.SubUvGridDim := 1;
  end;
  CamPos := Vector3(3.4, 2.5, 4.4);
  CamUp := Vector3(0, 1, 0);
  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
    FViewportHost.Viewport.Camera.GetView(CamPos, CamDir, CamUp);
  TGpuNiagaraBatchStreamer.StreamNiagaraFrameToGpu(
    FNiagaraHandle, CamPos, CamUp, FLastReport);
  RefreshView;
end;

procedure TGpuNiagaraRendererForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TGpuNiagaraRendererForm.PaintNiagaraGpuInspector(Sender: TObject);
var
  C: TCanvas;
  W, H, Dim, TotalCells, CellSz, GX, GY, Idx, I, FrmIdx: Integer;
  GridLeft, GridTop, HistTop, BarW, BX, BarH, StrideTop, SlotW, SX: Integer;
  CellCounts: array[0..15] of Integer;
  AgeBins: array[0..7] of Integer;
  Parts: TNiagaraParticleArray;
  DummyU0, DummyV0, DummyU1, DummyV1, T01: Single;
  MaxAgeBin, BinIdx: Integer;
begin
  C := FPaintInspector.Canvas;
  W := FPaintInspector.Width;
  H := FPaintInspector.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Header section }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, 'UE 5.5 Niagara GPU SubUV Flipbook & Trail VBO Telemetry');

  { Metric cards }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 34, 48);
  C.Pen.Color := RGBToColor(68, 138, 224);
  C.RoundRect(14, 34, 220, 82, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(135, 198, 255);
  C.TextOut(22, 40, 'Single-Draw GPU Batch');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(22, 58, Format('%d Alive -> 1 VBO (-%.1f%%)',
    [FLastReport.ActiveParticles, FLastReport.DrawCallReductionPercent]));

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 44, 34);
  C.Pen.Color := RGBToColor(72, 196, 122);
  C.RoundRect(230, 34, W - 14, 82, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(118, 236, 158);
  C.TextOut(238, 40, 'Zero-Recompile Stream');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(238, 58, Format('%d GLSL | %d VBO Frames',
    [FLastReport.ShaderCompileCount, FLastReport.FrameStreamCount]));

  { SubUV Flipbook Occupancy Grid }
  for I := 0 to 15 do CellCounts[I] := 0;
  for I := 0 to 7 do AgeBins[I] := 0;

  Dim := EnsureRange(FLastReport.SubUvGridDim, 1, 4);
  TotalCells := Dim * Dim;
  if (FNiagaraHandle <> nil) and (FNiagaraHandle.System <> nil) then
  begin
    Parts := FNiagaraHandle.System.Particles;
    for I := 0 to High(Parts) do
      if Parts[I].Alive then
      begin
        TGpuNiagaraBatchStreamer.ComputeSubUvRect(
          Parts[I].NormalizedAge, Dim, DummyU0, DummyV0, DummyU1, DummyV1, FrmIdx);
        if (FrmIdx >= 0) and (FrmIdx < 16) then
          Inc(CellCounts[FrmIdx]);
        BinIdx := EnsureRange(Trunc(Parts[I].NormalizedAge * 8.0), 0, 7);
        Inc(AgeBins[BinIdx]);
      end;
  end;

  GridTop := 96;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(196, 162, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, GridTop,
    Format('SubUV Flipbook Frame Occupancy (%dx%d = %d Tiles)', [Dim, Dim, TotalCells]));

  GridLeft := 14;
  CellSz := Min(220, W - 28) div Dim;
  for GY := 0 to Dim - 1 do
    for GX := 0 to Dim - 1 do
    begin
      Idx := GY * Dim + GX;
      T01 := Idx / Max(1, TotalCells - 1);
      C.Brush.Style := bsSolid;
      if CellCounts[Idx] > 0 then
      begin
        C.Brush.Color := RGBToColor(
          Round(34 + 62 * T01),
          Round(48 + 30 * (1.0 - T01)),
          Round(88 - 34 * T01));
        C.Pen.Color := RGBToColor(
          Round(92 + 150 * T01),
          Round(186 - 60 * T01),
          Round(250 - 120 * T01));
      end else
      begin
        C.Brush.Color := RGBToColor(24, 26, 30);
        C.Pen.Color := RGBToColor(58, 62, 72);
      end;
      C.RoundRect(
        GridLeft + GX * CellSz + 2,
        GridTop + 22 + GY * CellSz + 2,
        GridLeft + (GX + 1) * CellSz - 2,
        GridTop + 22 + (GY + 1) * CellSz - 2, 6, 6);

      C.Brush.Style := bsClear;
      C.Font.Style := [fsBold];
      C.Font.Color := clWhite;
      C.TextOut(GridLeft + GX * CellSz + 8, GridTop + 22 + GY * CellSz + 6,
        Format('F%d: %d', [Idx, CellCounts[Idx]]));
    end;

  { Right side of SubUV grid: Particle NormalizedAge Histogram }
  HistTop := GridTop;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(112, 214, 255);
  C.Brush.Style := bsClear;
  C.TextOut(250, HistTop, 'Particle NormalizedAge Curve');

  MaxAgeBin := 1;
  for I := 0 to 7 do
    MaxAgeBin := Max(MaxAgeBin, AgeBins[I]);

  BarW := Max(14, (W - 268) div 8);
  for I := 0 to 7 do
  begin
    BX := 250 + I * BarW;
    BarH := Round((AgeBins[I] / MaxAgeBin) * 165.0);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 28, 34);
    C.Pen.Color := RGBToColor(46, 52, 62);
    C.Rectangle(BX + 2, HistTop + 26, BX + BarW - 2, HistTop + 200);

    if BarH > 0 then
    begin
      T01 := I / 7.0;
      C.Brush.Color := RGBToColor(
        Round(56 + 190 * T01),
        Round(196 - 84 * T01),
        Round(250 - 175 * T01));
      C.Pen.Color := C.Brush.Color;
      C.Rectangle(BX + 3, HistTop + 200 - BarH, BX + BarW - 3, HistTop + 199);
    end;
  end;

  { Bottom section: 48-Byte Niagara GPU Vertex Stride Diagram }
  StrideTop := GridTop + 242;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(125, 200, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, StrideTop,
    'UE 5.5 Niagara Dynamic VBO Vertex Stride (48 Bytes / Vertex + 32-bit Index Stream)');

  SlotW := (W - 28) div 4;
  for I := 0 to 3 do
  begin
    SX := 14 + I * SlotW;
    C.Brush.Style := bsSolid;
    case I of
      0: begin C.Brush.Color := RGBToColor(28, 46, 72); C.Pen.Color := RGBToColor(78, 152, 236); end;
      1: begin C.Brush.Color := RGBToColor(64, 34, 62); C.Pen.Color := RGBToColor(232, 108, 196); end;
      2: begin C.Brush.Color := RGBToColor(28, 54, 48); C.Pen.Color := RGBToColor(78, 212, 176); end;
      3: begin C.Brush.Color := RGBToColor(62, 46, 26); C.Pen.Color := RGBToColor(242, 176, 78); end;
    end;
    C.RoundRect(SX + 2, StrideTop + 24, SX + SlotW - 2, StrideTop + 78, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    case I of
      0: C.TextOut(SX + 8, StrideTop + 30, 'Position (12B)');
      1: C.TextOut(SX + 8, StrideTop + 30, 'ColorRGBA (16B)');
      2: C.TextOut(SX + 8, StrideTop + 30, 'SubUV ST (8B)');
      3: C.TextOut(SX + 8, StrideTop + 30, 'a_niagara (12B)');
    end;
    C.Font.Style := [];
    C.Font.Color := RGBToColor(192, 202, 216);
    case I of
      0: C.TextOut(SX + 8, StrideTop + 50, 'TCoordinateNode');
      1: C.TextOut(SX + 8, StrideTop + 50, 'LUT Alpha Fade');
      2: C.TextOut(SX + 8, StrideTop + 50, 'Flipbook Tile UV');
      3: C.TextOut(SX + 8, StrideTop + 50, 'QuadUV + NormAge');
    end;
  end;
end;

end.

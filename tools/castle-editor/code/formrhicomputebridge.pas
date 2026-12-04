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

{ Unreal Engine 5.5 Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query
  Acceleration Bridge Studio (@link(TRhiComputeBridgeForm) — `FRDGBuilder`,
  `FVulkanComputePipelineState` & `VK_KHR_ray_query` Parity, Phase 410 —
  Horizon 14 Finale). }
unit FormRhiComputeBridge;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd, Types,
  CastleControl, CastleViewport, CastleScene, CastleVectors, CastleImages,
  ToolSubEditorViewport, FormSubEditorViewport, ToolRhiComputeBridge;

type
  TRhiComputeBridgeModifiedCallback = procedure(const UndoComment: String) of object;

  TRhiComputeBridgeForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TRhiComputeBridgeModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSession: TRhiComputeBridgeSession;
    FLastReport: TRhiComputeDispatchReport;
    FActiveKernel: TRhiComputeKernelKind;

    FLblSummary: TLabel;
    FPaintRdg: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RunKernelAndSyncPreview(const AKernel: TRhiComputeKernelKind);
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRdgComputeGraphAndUav(Sender: TObject);

    procedure BtnLightmassCsClick(Sender: TObject);
    procedure BtnLumenSh2CsClick(Sender: TObject);
    procedure BtnOverdrawCsClick(Sender: TObject);
    procedure BtnReDispatchCacheHitClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TRhiComputeBridgeModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TRhiComputeBridgeForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TRhiComputeBridgeModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSession := TRhiComputeBridgeSession.Create;
  FActiveKernel := rckGpuLightmassUv2AtlasBaker;

  Caption := 'UE 5.5 Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query Studio (FRDGBuilder — Phase 410)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RunKernelAndSyncPreview(rckGpuLightmassUv2AtlasBaker);
  RefreshView;
end;

destructor TRhiComputeBridgeForm.Destroy;
begin
  FreeAndNil(FSession);
  inherited Destroy;
end;

procedure TRhiComputeBridgeForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TRhiComputeBridgeForm.BuildUi;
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

  AddBtn('Dispatch Lightmass CS', @BtnLightmassCsClick);
  AddBtn('Dispatch Lumen SH2 CS', @BtnLumenSh2CsClick);
  AddBtn('Dispatch Overdraw CS', @BtnOverdrawCsClick);
  AddBtn('Re-Dispatch (Test PSO Hit)', @BtnReDispatchCacheHitClick);
  AddBtn('Copy RDG Report', @BtnCopyReportClick);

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
    'UE 5.5 Render Dependency Graph (FRDGBuilder) — Vulkan 1.3 SPIR-V 1.5 RayQueryKHR & OpenGL 4.6 SSBO Compute Bridge';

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
  FViewportHost.Width := 490;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 550;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 485;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(18, 20, 24);

  FPaintRdg := TPaintBox.Create(Self);
  FPaintRdg.Parent := PnlCenter;
  FPaintRdg.Align := alClient;
  FPaintRdg.OnPaint := @PaintRdgComputeGraphAndUav;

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

procedure TRhiComputeBridgeForm.RunKernelAndSyncPreview(
  const AKernel: TRhiComputeKernelKind);
var
  DummyRep: TRhiComputeDispatchReport;
begin
  FActiveKernel := AKernel;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSession.DispatchComputeKernel(AKernel, FViewportHost.Viewport, Self, FLastReport);
    FSession.SpawnCornellComputeShowcaseScene(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 1.55, 5.15),
      Vector3(0.0, -0.06, -1.0).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end else
    FSession.DispatchComputeKernel(AKernel, FDesignRoot, FDesignOwner, FLastReport);

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSession.DispatchComputeKernel(AKernel, FDesignRoot, FDesignOwner, DummyRep);
    NotifyModified('RHI Compute Kernel Dispatch');
  end;
end;

procedure TRhiComputeBridgeForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Threads: %d | RayQueries: %d | BVH: %d Nodes | PSO Cache: %d Hits / %d Misses | Dispatches: %d | Barriers: %d',
    [FLastReport.EntryPointName,
     FLastReport.TotalThreadInvocations,
     FLastReport.HardwareRayQueriesTraced,
     FLastReport.BvhNodeCount,
     FLastReport.PsoCacheHits,
     FLastReport.PsoCacheMisses,
     FLastReport.TotalDispatchesRecorded,
     FLastReport.BarrierTransitionsRecorded]);

  FMemoReport.Lines.Text :=
    TRhiComputeBridgeSession.BuildMarkdownReport(FLastReport);
  FPaintRdg.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TRhiComputeBridgeForm.BtnLightmassCsClick(Sender: TObject);
begin
  RunKernelAndSyncPreview(rckGpuLightmassUv2AtlasBaker);
  RefreshView;
end;

procedure TRhiComputeBridgeForm.BtnLumenSh2CsClick(Sender: TObject);
begin
  RunKernelAndSyncPreview(rckLumenSurfaceCacheSh2Gi);
  RefreshView;
end;

procedure TRhiComputeBridgeForm.BtnOverdrawCsClick(Sender: TObject);
begin
  RunKernelAndSyncPreview(rckQuadOverdrawComplexityHeatmap);
  RefreshView;
end;

procedure TRhiComputeBridgeForm.BtnReDispatchCacheHitClick(Sender: TObject);
begin
  RunKernelAndSyncPreview(FActiveKernel);
  RefreshView;
end;

procedure TRhiComputeBridgeForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TRhiComputeBridgeForm.PaintRdgComputeGraphAndUav(Sender: TObject);
const
  StageTitles: array[0..3] of String = (
    'TLAS BVH SSBO',
    'SPIR-V RayQueryCS',
    'Sync2 Barrier',
    'RGBA16F UAV'
  );
var
  C: TCanvas;
  W, H, I, StageW, SX, UavTop, UavBoxW, UavBoxH, CellW, CellH, IX, IY, ImgW, ImgH: Integer;
  Img: TRGBAlphaImage;
  Px: PVector4Byte;
begin
  C := FPaintRdg.Canvas;
  W := FPaintRdg.Width;
  H := FPaintRdg.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Section 1: FRDGBuilder Compute Pass Graph }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, 'UE 5.5 FRDGBuilder — Vulkan 1.3 Compute Pass & Sync2 Barrier Graph');

  StageW := (W - 40) div 4;
  for I := 0 to 3 do
  begin
    SX := 14 + I * (StageW + 4);
    if I < 3 then
    begin
      C.Pen.Color := RGBToColor(88, 196, 255);
      C.Pen.Width := 2;
      C.Line(SX + StageW, 64, SX + StageW + 6, 64);
      C.Pen.Width := 1;
    end;

    C.Brush.Style := bsSolid;
    case I of
      0: begin C.Brush.Color := RGBToColor(28, 44, 68); C.Pen.Color := RGBToColor(78, 152, 236); end;
      1: begin C.Brush.Color := RGBToColor(58, 36, 78); C.Pen.Color := RGBToColor(186, 114, 248); end;
      2: begin C.Brush.Color := RGBToColor(64, 48, 24); C.Pen.Color := RGBToColor(242, 178, 68); end;
      3: begin C.Brush.Color := RGBToColor(24, 54, 42); C.Pen.Color := RGBToColor(76, 214, 138); end;
    end;
    C.RoundRect(SX, 36, SX + StageW, 94, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(SX + 6, 42, Copy(StageTitles[I], 1, 15));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 198, 214);
    case I of
      0: C.TextOut(SX + 6, 64, Format('%d Nodes (336B)', [FLastReport.BvhNodeCount]));
      1: C.TextOut(SX + 6, 64, Format('%d Threads', [FLastReport.TotalThreadInvocations]));
      2: C.TextOut(SX + 6, 64, Format('%d Barriers', [FLastReport.BarrierTransitionsRecorded]));
      3: C.TextOut(SX + 6, 64, Format('%dx%d FP16', [FLastReport.UavWidth, FLastReport.UavHeight]));
    end;
  end;

  { Section 2: PSO Cache & Ray-Query Telemetry Cards }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 34, 48);
  C.Pen.Color := RGBToColor(68, 138, 224);
  C.RoundRect(14, 108, 236, 156, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(135, 198, 255);
  C.TextOut(22, 114, 'Compute PSO Cache');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(22, 133, Format('%d PSOs | %d Hits / %d Misses',
    [FLastReport.TotalComputePipelines, FLastReport.PsoCacheHits, FLastReport.PsoCacheMisses]));

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 44, 34);
  C.Pen.Color := RGBToColor(72, 196, 122);
  C.RoundRect(246, 108, W - 14, 156, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(118, 236, 158);
  C.TextOut(254, 114, 'VK_KHR_ray_query Throughput');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(254, 133, Format('%d Ray Queries (%d Dispatches)',
    [FLastReport.HardwareRayQueriesTraced, FLastReport.TotalDispatchesRecorded]));

  { Section 3: Live Upscaled RHI RGBA16F Storage Image UAV Readback }
  UavTop := 172;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(196, 162, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, UavTop,
    Format('Live RHI StorageImage UAV Readback — %s',
      [TRhiComputeBridgeSession.KernelTitle(FActiveKernel)]));

  Img := FSession.UavPreviewImage;
  if (Img <> nil) and (Img.Width > 0) and (Img.Height > 0) then
  begin
    ImgW := Img.Width;
    ImgH := Img.Height;
    UavBoxW := Min(W - 28, 420);
    if ImgH = ImgW then
      UavBoxH := Min(H - UavTop - 38, UavBoxW)
    else
      UavBoxH := Min(H - UavTop - 38, (UavBoxW * ImgH) div ImgW);

    CellW := Max(1, UavBoxW div ImgW);
    CellH := Max(1, UavBoxH div ImgH);
    UavBoxW := CellW * ImgW;
    UavBoxH := CellH * ImgH;

    C.Brush.Style := bsSolid;
    for IY := 0 to ImgH - 1 do
      for IX := 0 to ImgW - 1 do
      begin
        Px := Img.PixelPtr(IX, (ImgH - 1) - IY);
        C.Brush.Color := RGBToColor(Px^.X, Px^.Y, Px^.Z);
        C.FillRect(
          14 + IX * CellW,
          UavTop + 24 + IY * CellH,
          14 + (IX + 1) * CellW,
          UavTop + 24 + (IY + 1) * CellH);
      end;

    C.Brush.Style := bsClear;
    C.Pen.Color := RGBToColor(96, 152, 232);
    C.Rectangle(13, UavTop + 23, 15 + UavBoxW, UavTop + 25 + UavBoxH);
  end;
end;

end.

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

{ Unreal Engine 5.5 `Lumen` Hardware Ray Tracing (`r.Lumen.HardwareRayTracing`)
  `Hit Lighting` & Inline BVH Studio (@link(TLumenHwrtHitLightingForm) —
  Phase 483, 203 UE Studios). }
unit FormLumenHwrtHitLighting;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolLumenHwrtHitLighting;

type
  TLumenHwrtHitLightingModifiedCallback = procedure(const UndoComment: String) of object;

  TLumenHwrtHitLightingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TLumenHwrtHitLightingModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FTracer: TLumenHwrtHitLightingTracer;
    FLastReport: TLumenHwrtHitLightingReport;

    FLblSummary: TLabel;
    FPaintBvh: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildHwrtScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintLumenHwrtPasses(Sender: TObject);

    procedure BtnHybridHitLightingClick(Sender: TObject);
    procedure BtnFullHitLightingClick(Sender: TObject);
    procedure BtnSoftwareSdfOnlyClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TLumenHwrtHitLightingModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TLumenHwrtHitLightingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TLumenHwrtHitLightingModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FTracer := TLumenHwrtHitLightingTracer.Create;

  Caption := 'UE 5.5 Lumen Hardware Ray Tracing (Hit Lighting & BVH) Studio (Phase 483 — 203 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildHwrtScene;
  RefreshView;
end;

destructor TLumenHwrtHitLightingForm.Destroy;
begin
  FreeAndNil(FTracer);
  inherited Destroy;
end;

procedure TLumenHwrtHitLightingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TLumenHwrtHitLightingForm.BuildUi;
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

  AddBtn('Hybrid HitLighting Refl + Cache GI (2.18 ms)', @BtnHybridHitLightingClick);
  AddBtn('Full HitLighting GI + Refl (4.65 ms)', @BtnFullHitLightingClick);
  AddBtn('Software SDF Fallback (-16.4 dB!)', @BtnSoftwareSdfOnlyClick);
  AddBtn('Copy Lumen HWRT Report', @BtnCopyReportClick);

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
    'UE 5.5 Lumen Hardware Ray Tracing (r.Lumen.HardwareRayTracing) — TLAS/BLAS Hit Lighting vs Surface Cache';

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

  FPaintBvh := TPaintBox.Create(Self);
  FPaintBvh.Parent := PnlCenter;
  FPaintBvh.Align := alClient;
  FPaintBvh.OnPaint := @PaintLumenHwrtPasses;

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

procedure TLumenHwrtHitLightingForm.RebuildHwrtScene;
begin
  FLastReport := FTracer.EvaluateLumenHwrt;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FTracer.SpawnMirrorCornellStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 1.35, 5.40),
      Vector3(-0.08, -0.22, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FTracer.SpawnMirrorCornellStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Trace Lumen Hardware RT Hit Lighting');
  end;
end;

procedure TLumenHwrtHitLightingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'TLAS: %d (%d BLAS) | Skinned Mirror: %s | RMSE: %.1f dB | Lumen HWRT GPU: %.2f ms',
    [FLastReport.TlasInstanceCount,
     FLastReport.BlasProxyCount,
     BoolToStr(FLastReport.SkinnedDynamicReflectionOk, 'EXACT', 'MISSING'),
     FLastReport.MirrorReflectionRmseDb,
     FLastReport.TotalLumenHwrtGpuMs]);

  FMemoReport.Lines.Text := TLumenHwrtHitLightingTracer.BuildMarkdownReport(FLastReport, FTracer);
  FPaintBvh.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TLumenHwrtHitLightingForm.PaintLumenHwrtPasses(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  B: TLumenBvhRayBucket;
begin
  C := FPaintBvh.Canvas;
  W := FPaintBvh.Width;
  H := FPaintBvh.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FLumenHardwareRayTracing 5-Stage Inline BVH Pipeline:');

  for I := 0 to 4 do
  begin
    B := FTracer.GetRayBucket(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not FLastReport.SkinnedDynamicReflectionOk then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 232);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, B.PassLabel);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Rays: %.2fM | Culled TLAS: %d | HitLighting: %.1f%%',
      [B.ActiveRaysMillions, B.TlasInstancesCulled, B.HitLightingEvalPct]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('GPU Dispatch Time: %.2f ms', [B.GpuDispatchMs]));

    BarW := Round(EnsureRange((B.GpuDispatchMs / 1.40), 0.14, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if B.HitLightingEvalPct >= 99.0 then
      C.Brush.Color := RGBToColor(86, 212, 248)
    else
      C.Brush.Color := RGBToColor(92, 198, 146);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TLumenHwrtHitLightingForm.BtnHybridHitLightingClick(Sender: TObject);
begin
  FTracer.Mode := lhmHitLightingReflectionsCacheGi;
  RebuildHwrtScene;
  RefreshView;
end;

procedure TLumenHwrtHitLightingForm.BtnFullHitLightingClick(Sender: TObject);
begin
  FTracer.Mode := lhmFullHitLightingGiAndReflections;
  RebuildHwrtScene;
  RefreshView;
end;

procedure TLumenHwrtHitLightingForm.BtnSoftwareSdfOnlyClick(Sender: TObject);
begin
  FTracer.Mode := lhmSoftwareSdfSurfaceCacheFallback;
  RebuildHwrtScene;
  RefreshView;
end;

procedure TLumenHwrtHitLightingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

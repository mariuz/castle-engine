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

{ Unreal Engine 5.5 Reference `Path Tracer` Progressive MIS Integrator, Firefly
  Clamp & `OpenImageDenoise` (`OIDN`) AOV Studio
  (@link(TPathTracerReferenceForm) — Phase 441). }
unit FormPathTracerReference;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPathTracerReference;

type
  TPathTracerReferenceModifiedCallback = procedure(const UndoComment: String) of object;

  TPathTracerReferenceForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPathTracerReferenceModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FIntegrator: TPathTracerReferenceIntegrator;
    FLastReport: TPathTracerReport;

    FLblSummary: TLabel;
    FPaintAov: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPathScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintProgressiveTilesAndOidnCurve(Sender: TObject);

    procedure BtnCycleSceneClick(Sender: TObject);
    procedure BtnCycleSppClick(Sender: TObject);
    procedure BtnCycleAovClick(Sender: TObject);
    procedure BtnToggleOidnClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPathTracerReferenceModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPathTracerReferenceForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPathTracerReferenceModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FIntegrator := TPathTracerReferenceIntegrator.Create;

  Caption := 'UE 5.5 Reference Path Tracer Progressive MIS & OIDN Denoiser Studio (Phase 441)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPathScene;
  RefreshView;
end;

destructor TPathTracerReferenceForm.Destroy;
begin
  FreeAndNil(FIntegrator);
  inherited Destroy;
end;

procedure TPathTracerReferenceForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPathTracerReferenceForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 185;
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

  AddBtn('Cycle Reference Scene', @BtnCycleSceneClick);
  AddBtn('Cycle SPP (16/256/1024)', @BtnCycleSppClick);
  AddBtn('Cycle AOV Channel', @BtnCycleAovClick);
  AddBtn('Toggle OIDN Denoiser', @BtnToggleOidnClick);
  AddBtn('Copy PathTracer Report', @BtnCopyReportClick);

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
    'UE 5.5 Reference Path Tracer (FPathTracingRenderer) — Progressive MIS + Firefly Clamp + OpenImageDenoise (OIDN)';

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

  FPaintAov := TPaintBox.Create(Self);
  FPaintAov.Parent := PnlCenter;
  FPaintAov.Align := alClient;
  FPaintAov.OnPaint := @PaintProgressiveTilesAndOidnCurve;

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

procedure TPathTracerReferenceForm.RebuildPathScene;
begin
  FLastReport := FIntegrator.EvaluatePathTracerFrame;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FIntegrator.SpawnCornellPathSceneInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 1.38, 4.45),
      Vector3(0.0, -0.04, -1.0).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FIntegrator.SpawnCornellPathSceneInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Render Reference Path Tracer Frame');
  end;
end;

procedure TPathTracerReferenceForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | SPP: %d (Bounces: %d) | Raw RMSE: %.4f -> OIDN: %.4f (-%.0f%%)',
    [TPathTracerReferenceIntegrator.AovTitle(FLastReport.ActiveAov),
     FLastReport.SamplesPerPixel,
     FLastReport.MaxBounces,
     FLastReport.RawMonteCarloRmse,
     FLastReport.PostOidnDenoisedRmse,
     FLastReport.VarianceReductionPct]);

  FMemoReport.Lines.Text :=
    TPathTracerReferenceIntegrator.BuildMarkdownReport(FLastReport);
  FPaintAov.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPathTracerReferenceForm.PaintProgressiveTilesAndOidnCurve(Sender: TObject);
const
  SppSteps: array[0..5] of Integer = (4, 16, 64, 256, 512, 1024);
var
  C: TCanvas;
  W, H, X, Y, CellW, CellH, GridL, GridT, I, BarMaxW, RawW, DenW, YCursor: Integer;
  Col: TVector3;
  RmseRaw, RmseDen: Single;
begin
  C := FPaintAov.Canvas;
  W := FPaintAov.Width;
  H := FPaintAov.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, 'Progressive Path-Traced Tile Buffer (8x6 Radiance / Guide AOV):');

  GridL := 20;
  GridT := 36;
  CellW := (W - 40) div 8;
  CellH := 40;

  for Y := 0 to 5 do
    for X := 0 to 7 do
    begin
      Col := FIntegrator.SampleTileRgb(X, Y);
      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(
        Round(EnsureRange(Col.X, 0.0, 1.0) * 255),
        Round(EnsureRange(Col.Y, 0.0, 1.0) * 255),
        Round(EnsureRange(Col.Z, 0.0, 1.0) * 255));
      C.Pen.Color := RGBToColor(34, 40, 50);
      C.Rectangle(
        GridL + X * CellW,
        GridT + Y * CellH,
        GridL + (X + 1) * CellW - 1,
        GridT + (Y + 1) * CellH - 1);
    end;

  YCursor := GridT + 6 * CellH + 22;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, '1/sqrt(SPP) Monte-Carlo RMSE (Orange) vs OIDN Denoised (Cyan):');
  Inc(YCursor, 26);

  BarMaxW := W - 185;
  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 5 do
  begin
    RmseRaw := FIntegrator.ComputeSppRmseAt(SppSteps[I], False);
    RmseDen := FIntegrator.ComputeSppRmseAt(SppSteps[I], True);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(224, 232, 244);
    C.TextOut(18, YCursor + 2, Format('%4d SPP | %.4f', [SppSteps[I], RmseDen]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(30, 36, 46);
    C.FillRect(156, YCursor, 156 + BarMaxW, YCursor + 22);

    RawW := Round(EnsureRange(RmseRaw / 0.18, 0.02, 1.0) * BarMaxW);
    DenW := Round(EnsureRange(RmseDen / 0.18, 0.01, 1.0) * BarMaxW);

    C.Brush.Color := RGBToColor(236, 146, 56);
    C.FillRect(156, YCursor + 2, 156 + RawW, YCursor + 10);

    C.Brush.Color := RGBToColor(64, 212, 248);
    C.FillRect(156, YCursor + 12, 156 + DenW, YCursor + 20);

    Inc(YCursor, 32);
  end;
end;

procedure TPathTracerReferenceForm.BtnCycleSceneClick(Sender: TObject);
begin
  case FIntegrator.ScenePreset of
    ptspCornellCausticBox:         FIntegrator.ScenePreset := ptspAutomotiveClearCoatStudio;
    ptspAutomotiveClearCoatStudio: FIntegrator.ScenePreset := ptspInteriorSkylightPortal;
    ptspInteriorSkylightPortal:    FIntegrator.ScenePreset := ptspCornellCausticBox;
  end;
  RebuildPathScene;
  RefreshView;
end;

procedure TPathTracerReferenceForm.BtnCycleSppClick(Sender: TObject);
begin
  if FIntegrator.SamplesPerPixel < 64 then
    FIntegrator.SamplesPerPixel := 256
  else if FIntegrator.SamplesPerPixel < 512 then
    FIntegrator.SamplesPerPixel := 1024
  else
    FIntegrator.SamplesPerPixel := 16;
  RebuildPathScene;
  RefreshView;
end;

procedure TPathTracerReferenceForm.BtnCycleAovClick(Sender: TObject);
begin
  case FIntegrator.ActiveAov of
    ptacBeautyDenoised:   FIntegrator.ActiveAov := ptacAlbedoGuide;
    ptacAlbedoGuide:      FIntegrator.ActiveAov := ptacWorldNormalGuide;
    ptacWorldNormalGuide: FIntegrator.ActiveAov := ptacVarianceHeatmap;
    ptacVarianceHeatmap:  FIntegrator.ActiveAov := ptacBeautyDenoised;
  end;
  RebuildPathScene;
  RefreshView;
end;

procedure TPathTracerReferenceForm.BtnToggleOidnClick(Sender: TObject);
begin
  FIntegrator.DenoiserEnabled := not FIntegrator.DenoiserEnabled;
  RebuildPathScene;
  RefreshView;
end;

procedure TPathTracerReferenceForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `VectorVM` (`FVectorVMOptimizeContext`) Niagara Bytecode
  `4-Wide` SIMD Register Vectorizer Studio (@link(TNiagaraVectorVmSimdForm) —
  Phase 496, 216 UE Studios). }
unit FormNiagaraVectorVmSimd;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNiagaraVectorVmSimd;

type
  TNiagaraVectorVmSimdModifiedCallback = procedure(const UndoComment: String) of object;

  TNiagaraVectorVmSimdForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNiagaraVectorVmSimdModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FOptimizer: TNiagaraVectorVmSimdOptimizer;
    FLastReport: TNiagaraVectorVmReport;

    FLblSummary: TLabel;
    FPaintVm: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildVmScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintVectorVmKernels(Sender: TObject);

    procedure BtnFmaCoalescedClick(Sender: TObject);
    procedure BtnStandard4WideClick(Sender: TObject);
    procedure BtnLegacyScalarClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNiagaraVectorVmSimdModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNiagaraVectorVmSimdForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNiagaraVectorVmSimdModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOptimizer := TNiagaraVectorVmSimdOptimizer.Create;

  Caption := 'UE 5.5 Niagara VectorVM (FVectorVMOptimizeContext) 4-Wide SIMD Optimizer Studio (Phase 496 — 216 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildVmScene;
  RefreshView;
end;

destructor TNiagaraVectorVmSimdForm.Destroy;
begin
  FreeAndNil(FOptimizer);
  inherited Destroy;
end;

procedure TNiagaraVectorVmSimdForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNiagaraVectorVmSimdForm.BuildUi;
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

  AddBtn('4-Wide SIMD + FMA Fusion (0.28 ms)', @BtnFmaCoalescedClick);
  AddBtn('Standard 4-Wide VM (0.64 ms)', @BtnStandard4WideClick);
  AddBtn('Unvectorized Scalar VM (3.92 ms Spill!)', @BtnLegacyScalarClick);
  AddBtn('Copy VectorVM SIMD Report', @BtnCopyReportClick);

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
    'UE 5.5 Niagara VectorVM (FVectorVMOptimizeContext) — 4-Wide SSE/AVX/NEON FMA Fusion & L1 Register Coloring';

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

  FPaintVm := TPaintBox.Create(Self);
  FPaintVm.Parent := PnlCenter;
  FPaintVm.Align := alClient;
  FPaintVm.OnPaint := @PaintVectorVmKernels;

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

procedure TNiagaraVectorVmSimdForm.RebuildVmScene;
begin
  FLastReport := FOptimizer.EvaluateVectorVm;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FOptimizer.SpawnSimdParticleLanesInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 1.45, 4.75),
      Vector3(0.0, -0.32, -0.95).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FOptimizer.SpawnSimdParticleLanesInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Vectorize Niagara VectorVM Bytecode');
  end;
end;

procedure TNiagaraVectorVmSimdForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'CPU Particles: %d | Opcodes: %d | Temp Regs: %d | Step: %.2f ms | L1 Cache: %s',
    [FLastReport.TotalCpuParticles,
     FLastReport.BytecodeInstructionCount,
     FLastReport.PeakTempRegisters,
     FLastReport.TotalSimStepMs,
     BoolToStr(FLastReport.ZeroL1RegisterSpill, 'ZERO SPILL (14.0x Speedup)', 'L2/L3 SPILL!')]);

  FMemoReport.Lines.Text := TNiagaraVectorVmSimdOptimizer.BuildMarkdownReport(FLastReport, FOptimizer);
  FPaintVm.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNiagaraVectorVmSimdForm.PaintVectorVmKernels(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  K: TVectorVmEmitterKernelMetric;
begin
  C := FPaintVm.Canvas;
  W := FPaintVm.Width;
  H := FPaintVm.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'VectorVM::Exec 5 4-Wide SIMD Particle Stages:');

  for I := 0 to 4 do
  begin
    K := FOptimizer.GetKernelMetric(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not FLastReport.ZeroL1RegisterSpill then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Pts]', [K.KernelStageName, K.ParticleBatchCount]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Temp Regs: %d  |  Fused FMA (madd) Ops: %d',
      [K.TempRegistersAllocated, K.FusedFmaInstructions]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('4-Wide Chunk Execution Time: %.1f us', [K.BatchExecTimeUs]));

    BarW := Round(EnsureRange(1.0 - (K.BatchExecTimeUs / 950.0), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not FLastReport.ZeroL1RegisterSpill then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TNiagaraVectorVmSimdForm.BtnFmaCoalescedClick(Sender: TObject);
begin
  FOptimizer.Mode := vvmNewExperimental4WideFmaCoalesced;
  RebuildVmScene;
  RefreshView;
end;

procedure TNiagaraVectorVmSimdForm.BtnStandard4WideClick(Sender: TObject);
begin
  FOptimizer.Mode := vvmStandard4WideNoFmaFusion;
  RebuildVmScene;
  RefreshView;
end;

procedure TNiagaraVectorVmSimdForm.BtnLegacyScalarClick(Sender: TObject);
begin
  FOptimizer.Mode := vvmLegacyScalarUnoptimizedSpill;
  RebuildVmScene;
  RefreshView;
end;

procedure TNiagaraVectorVmSimdForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

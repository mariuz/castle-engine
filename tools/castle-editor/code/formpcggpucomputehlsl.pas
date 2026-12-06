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

{ Unreal Engine 5.5 `PCG GPU Compute` (`UPCGCustomHLSLSettings` & `bExecuteOnGPU`)
  Zero-Readback Indirect Instance Spawner Studio
  (@link(TPcgGpuComputeHlslForm) — Phase 468, 188 UE Studios). }
unit FormPcgGpuComputeHlsl;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPcgGpuComputeHlsl;

type
  TPcgGpuComputeHlslModifiedCallback = procedure(const UndoComment: String) of object;

  TPcgGpuComputeHlslForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPcgGpuComputeHlslModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSpawner: TPcgGpuComputeHlslSpawner;
    FLastReport: TPcgGpuComputeReport;

    FLblSummary: TLabel;
    FPaintKernels: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildScatterScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintHlslKernels(Sender: TObject);

    procedure BtnGpuZeroReadbackClick(Sender: TObject);
    procedure BtnHybridReadbackClick(Sender: TObject);
    procedure BtnLegacyCpuGraphClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPcgGpuComputeHlslModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPcgGpuComputeHlslForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPcgGpuComputeHlslModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSpawner := TPcgGpuComputeHlslSpawner.Create;

  Caption := 'UE 5.5 PCG GPU Compute & Custom HLSL Spawner Studio (UPCGCustomHLSLSettings — Phase 468)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildScatterScene;
  RefreshView;
end;

destructor TPcgGpuComputeHlslForm.Destroy;
begin
  FreeAndNil(FSpawner);
  inherited Destroy;
end;

procedure TPcgGpuComputeHlslForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPcgGpuComputeHlslForm.BuildUi;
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

  AddBtn('ExecuteOnGPU Indirect (0.38 ms)', @BtnGpuZeroReadbackClick);
  AddBtn('Hybrid Collision Readback', @BtnHybridReadbackClick);
  AddBtn('Legacy CPU Point Graph (18.6 ms)', @BtnLegacyCpuGraphClick);
  AddBtn('Copy PCG GPU Report', @BtnCopyReportClick);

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
    'UE 5.5 PCG GPU Compute (UPCGCustomHLSLSettings) — Zero-Readback RHI Indirect Instance Spawner';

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

  FPaintKernels := TPaintBox.Create(Self);
  FPaintKernels.Parent := PnlCenter;
  FPaintKernels.Align := alClient;
  FPaintKernels.OnPaint := @PaintHlslKernels;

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

procedure TPcgGpuComputeHlslForm.RebuildScatterScene;
begin
  FLastReport := FSpawner.DispatchGpuGraph;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSpawner.SpawnGpuScatterPreviewInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.85, 2.75, 4.95),
      Vector3(-0.16, -0.40, -0.90).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSpawner.SpawnGpuScatterPreviewInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Dispatch PCG GPU Compute HLSL Kernel');
  end;
end;

procedure TPcgGpuComputeHlslForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Instances: %d | Dispatch: %.2f ms (%.1fx Speedup) | PCIe Readback: %.1f MB',
    [FLastReport.TotalSpawnedInstances,
     FLastReport.TotalFrameCostMs,
     FLastReport.SpeedupVsCpuX,
     FLastReport.PcieReadbackMB]);

  FMemoReport.Lines.Text :=
    TPcgGpuComputeHlslSpawner.BuildMarkdownReport(FLastReport, FSpawner);
  FPaintKernels.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPcgGpuComputeHlslForm.PaintHlslKernels(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  K: TPcgHlslKernelDispatch;
begin
  C := FPaintKernels.Canvas;
  W := FPaintKernels.Width;
  H := FPaintKernels.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 16;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'UPCGCustomHLSLSettings 5-Stage GPU Compute DAG:');
  Inc(YCursor, 30);

  for I := 0 to 4 do
  begin
    K := FSpawner.GetKernelDispatch(I);
    C.Brush.Style := bsSolid;
    if K.ZeroCpuReadback then
    begin
      C.Brush.Color := RGBToColor(22, 40, 32);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 174, 242);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 104);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 10, Format('%s  [%s]', [K.KernelName, K.ThreadGroupGrid]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 32, Format('Active Points / Survivors: %d  |  GPU Time: %.2f ms',
      [K.DispatchedInstances, K.GpuKernelTimeMs]));
    C.TextOut(28, YCursor + 52, Format('Memory Path: %s',
      [BoolToStr(K.ZeroCpuReadback, 'Direct RHI UAV -> IndirectISM (0 Readback)', 'Staged PCIe Readback')]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 78, W - 32, YCursor + 90);
    BarW := Round(EnsureRange(K.DispatchedInstances / 262144.0, 0.12, 1.0) * (W - 60));
    if K.ZeroCpuReadback then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 78, 28 + BarW, YCursor + 90);

    Inc(YCursor, 116);
  end;
end;

procedure TPcgGpuComputeHlslForm.BtnGpuZeroReadbackClick(Sender: TObject);
begin
  FSpawner.Backend := pcbGpuIndirectZeroReadback;
  RebuildScatterScene;
  RefreshView;
end;

procedure TPcgGpuComputeHlslForm.BtnHybridReadbackClick(Sender: TObject);
begin
  FSpawner.Backend := pcbHybridPartitionedReadback;
  RebuildScatterScene;
  RefreshView;
end;

procedure TPcgGpuComputeHlslForm.BtnLegacyCpuGraphClick(Sender: TObject);
begin
  FSpawner.Backend := pcbLegacyCpuPointGraph;
  RebuildScatterScene;
  RefreshView;
end;

procedure TPcgGpuComputeHlslForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

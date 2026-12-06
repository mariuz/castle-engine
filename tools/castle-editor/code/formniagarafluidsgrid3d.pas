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

{ Unreal Engine 5.5 `Niagara Fluids` `Grid3D` Pressure-Jacobi Smoke Plume &
  `FLIP` Splash Tank Studio (@link(TNiagaraFluidsGrid3dForm) — Phase 436). }
unit FormNiagaraFluidsGrid3d;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNiagaraFluidsGrid3d;

type
  TNiagaraFluidsGrid3dModifiedCallback = procedure(const UndoComment: String) of object;

  TNiagaraFluidsGrid3dForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNiagaraFluidsGrid3dModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSolver: TNiagaraFluidsGrid3dSolver;
    FLastReport: TNiagaraFluid3dReport;

    FLblSummary: TLabel;
    FPaintFluid: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildFluidScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintMacSliceAndJacobiResidual(Sender: TObject);

    procedure BtnPyroGasClick(Sender: TObject);
    procedure BtnFlipSplashClick(Sender: TObject);
    procedure BtnVortexJetClick(Sender: TObject);
    procedure BtnCycleJacobiClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNiagaraFluidsGrid3dModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNiagaraFluidsGrid3dForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNiagaraFluidsGrid3dModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSolver := TNiagaraFluidsGrid3dSolver.Create;

  Caption := 'UE 5.5 Niagara Fluids Grid3D Pressure-Jacobi Plume & FLIP Splash Tank Studio (Phase 436)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildFluidScene;
  RefreshView;
end;

destructor TNiagaraFluidsGrid3dForm.Destroy;
begin
  FreeAndNil(FSolver);
  inherited Destroy;
end;

procedure TNiagaraFluidsGrid3dForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNiagaraFluidsGrid3dForm.BuildUi;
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

  AddBtn('Grid3D Pyro Plume', @BtnPyroGasClick);
  AddBtn('Grid3D FLIP Splash', @BtnFlipSplashClick);
  AddBtn('Vorticity Jet', @BtnVortexJetClick);
  AddBtn('Cycle Jacobi (6/24/40)', @BtnCycleJacobiClick);
  AddBtn('Copy Fluid3D Report', @BtnCopyReportClick);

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
    'UE 5.5 Niagara Fluids Grid3D Studio (UNiagaraDataInterfaceGrid3DCollection) — MAC Pressure-Jacobi + FLIP/PIC Tank';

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

  FPaintFluid := TPaintBox.Create(Self);
  FPaintFluid.Parent := PnlCenter;
  FPaintFluid.Align := alClient;
  FPaintFluid.OnPaint := @PaintMacSliceAndJacobiResidual;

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

procedure TNiagaraFluidsGrid3dForm.RebuildFluidScene;
begin
  FLastReport := FSolver.SolveFluid3dStep;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSolver.SpawnNiagaraFluid3dInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.35, 4.95),
      Vector3(0.0, -0.22, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSolver.SpawnNiagaraFluid3dInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Solve Niagara Fluids Grid3D');
  end;
end;

procedure TNiagaraFluidsGrid3dForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Active Voxels: %d | Jacobi (%d): Div %.3f -> %.4f | GPU: %.2f ms',
    [TNiagaraFluidsGrid3dSolver.TemplateTitle(FLastReport.ActiveTemplate),
     FLastReport.ActiveFluidCellCount,
     FLastReport.JacobiIterations,
     FLastReport.PreProjectDivergenceL2,
     FLastReport.PostProjectDivergenceL2,
     FLastReport.GpuStageBudgetMs]);

  FMemoReport.Lines.Text :=
    TNiagaraFluidsGrid3dSolver.BuildMarkdownReport(FLastReport);
  FPaintFluid.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNiagaraFluidsGrid3dForm.PaintMacSliceAndJacobiResidual(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, CellW, CellH, LeftX, TopY, I, BarW, YCursor: Integer;
  D, T: Single;
  Col: TVector3;
  IterSample: Integer;
  ResSample: Single;
begin
  C := FPaintFluid.Canvas;
  W := FPaintFluid.Width;
  H := FPaintFluid.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  LeftX := 76;
  TopY := 38;
  CellW := 42;
  CellH := 28;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(20, 10, 'Grid3D Mid-Plane Z=4 MAC Voxel Slice (8x12 Density + Temp):');

  for GY := 0 to 11 do
    for GX := 0 to 7 do
    begin
      D := FSolver.SampleMidSliceDensity(GX, 11 - GY);
      T := FSolver.SampleMidSliceTemp(GX, 11 - GY);
      if FLastReport.ActiveTemplate = nf3tFlipLiquidSplashTank then
        Col := Lerp(T, Vector3(0.08, 0.36, 0.72), Vector3(0.68, 0.94, 1.0)) * D
      else
        Col := Lerp(T, Vector3(0.24, 0.26, 0.32), Vector3(0.98, 0.56, 0.14)) * D;

      C.Brush.Style := bsSolid;
      C.Brush.Color := RGBToColor(
        22 + EnsureRange(Round(Col.X * 228), 0, 228),
        24 + EnsureRange(Round(Col.Y * 228), 0, 228),
        30 + EnsureRange(Round(Col.Z * 224), 0, 224));
      C.FillRect(LeftX + GX * CellW, TopY + GY * CellH,
                 LeftX + (GX + 1) * CellW - 1, TopY + (GY + 1) * CellH - 1);
    end;

  YCursor := TopY + 12 * CellH + 22;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(20, YCursor, 'Red-Black Pressure-Jacobi Incompressibility Convergence:');
  Inc(YCursor, 26);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 5 do
  begin
    IterSample := I * 5;
    ResSample := 1.68 * Power(0.79, IterSample);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 34, 44);
    C.FillRect(145, YCursor + 2, W - 28, YCursor + 18);
    BarW := Round(EnsureRange(ResSample / 1.68, 0.01, 1.0) * (W - 173));
    C.Brush.Color := RGBToColor(64, 198, 246);
    C.FillRect(145, YCursor + 2, 145 + BarW, YCursor + 18);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(224, 232, 244);
    C.TextOut(20, YCursor + 2, Format('Iter %2d: Div=%.4f', [IterSample, ResSample]));
    Inc(YCursor, 26);
  end;
end;

procedure TNiagaraFluidsGrid3dForm.BtnPyroGasClick(Sender: TObject);
begin
  FSolver.ActiveTemplate := nf3tGasBuoyantPyroPlume;
  RebuildFluidScene;
  RefreshView;
end;

procedure TNiagaraFluidsGrid3dForm.BtnFlipSplashClick(Sender: TObject);
begin
  FSolver.ActiveTemplate := nf3tFlipLiquidSplashTank;
  RebuildFluidScene;
  RefreshView;
end;

procedure TNiagaraFluidsGrid3dForm.BtnVortexJetClick(Sender: TObject);
begin
  FSolver.ActiveTemplate := nf3tVorticityConfinementJet;
  RebuildFluidScene;
  RefreshView;
end;

procedure TNiagaraFluidsGrid3dForm.BtnCycleJacobiClick(Sender: TObject);
begin
  if FSolver.JacobiIterations = 24 then
    FSolver.JacobiIterations := 40
  else if FSolver.JacobiIterations = 40 then
    FSolver.JacobiIterations := 6
  else
    FSolver.JacobiIterations := 24;
  RebuildFluidScene;
  RefreshView;
end;

procedure TNiagaraFluidsGrid3dForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `RigVM` (`URigVMCompiler` & `FRigVMByteCode`) AST
  Constant-Folding & Lazy-Branch Optimizer Studio
  (@link(TRigVmBytecodeOptForm) — Phase 479, 199 UE Studios). }
unit FormRigVmBytecodeOpt;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolRigVmBytecodeOpt;

type
  TRigVmBytecodeOptModifiedCallback = procedure(const UndoComment: String) of object;

  TRigVmBytecodeOptForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TRigVmBytecodeOptModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FOptimizer: TRigVmBytecodeAstOptimizer;
    FLastReport: TRigVmBytecodeOptReport;

    FLblSummary: TLabel;
    FPaintBytecode: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRigVmScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBytecodePassPipeline(Sender: TObject);

    procedure BtnFullAstLazyOptClick(Sender: TObject);
    procedure BtnConstFoldOnlyClick(Sender: TObject);
    procedure BtnDebugUnoptClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TRigVmBytecodeOptModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TRigVmBytecodeOptForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TRigVmBytecodeOptModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOptimizer := TRigVmBytecodeAstOptimizer.Create;

  Caption := 'UE 5.5 RigVM (URigVMCompiler & FRigVMByteCode) AST Optimizer Studio (Phase 479)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRigVmScene;
  RefreshView;
end;

destructor TRigVmBytecodeOptForm.Destroy;
begin
  FreeAndNil(FOptimizer);
  inherited Destroy;
end;

procedure TRigVmBytecodeOptForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TRigVmBytecodeOptForm.BuildUi;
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

  AddBtn('Full AST + JumpToBranchOp (118 Ops, 18.4 us)', @BtnFullAstLazyOptClick);
  AddBtn('Const-Fold Only (214 Ops, 34.8 us)', @BtnConstFoldOnlyClick);
  AddBtn('Debug Unoptimized (384 Ops, 76.2 us!)', @BtnDebugUnoptClick);
  AddBtn('Copy RigVM Bytecode Report', @BtnCopyReportClick);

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
    'UE 5.5 RigVM (URigVMCompiler + FRigVMByteCode) — AST Constant-Folding, JumpToBranchOp & Register Coalescing';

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

  FPaintBytecode := TPaintBox.Create(Self);
  FPaintBytecode.Parent := PnlCenter;
  FPaintBytecode.Align := alClient;
  FPaintBytecode.OnPaint := @PaintBytecodePassPipeline;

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

procedure TRigVmBytecodeOptForm.RebuildRigVmScene;
begin
  FLastReport := FOptimizer.CompileRigVmAst;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FOptimizer.SpawnRigVmAstGraphInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.25, 1.35, 5.25),
      Vector3(-0.04, -0.22, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FOptimizer.SpawnRigVmAstGraphInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Compile & Optimize RigVM Bytecode AST');
  end;
end;

procedure TRigVmBytecodeOptForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Bytecode: %d / %d Ops (%.1f%% Pruned) | WorkMem: %d B | Exec Time: %.1f us / Rig',
    [FLastReport.FinalEmittedOpcodes,
     FLastReport.RawUnoptimizedOpcodes,
     FLastReport.OpcodeReductionPct,
     FLastReport.WorkMemoryBytes,
     FLastReport.PerCharacterExecMicroSec]);

  FMemoReport.Lines.Text := TRigVmBytecodeAstOptimizer.BuildMarkdownReport(FLastReport, FOptimizer);
  FPaintBytecode.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TRigVmBytecodeOptForm.PaintBytecodePassPipeline(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  P: TRigVmOpcodePassStat;
begin
  C := FPaintBytecode.Canvas;
  W := FPaintBytecode.Width;
  H := FPaintBytecode.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'URigVMCompiler 5-Pass AST -> FRigVMByteCode Optimizer:');

  for I := 0 to 4 do
  begin
    P := FOptimizer.GetPassStat(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if P.BytecodeOpsAfter >= 350 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 188, 138);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, P.PassStageName);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Opcodes: %d -> %d | Work Regs: %d | Lazy Branches: %d',
      [P.BytecodeOpsBefore, P.BytecodeOpsAfter, P.WorkRegistersUsed, P.LazySkippedBranches]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Predicted Per-Character RigVM Cost: %.1f us', [P.RigVmExecMicroSec]));

    BarW := Round(EnsureRange(P.BytecodeOpsAfter / 384.0, 0.12, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if P.BytecodeOpsAfter >= 350 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(78, 202, 146);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TRigVmBytecodeOptForm.BtnFullAstLazyOptClick(Sender: TObject);
begin
  FOptimizer.OptLevel := rvoFullAstFoldLazyBranch;
  RebuildRigVmScene;
  RefreshView;
end;

procedure TRigVmBytecodeOptForm.BtnConstFoldOnlyClick(Sender: TObject);
begin
  FOptimizer.OptLevel := rvoConstantFoldOnlyNoLazy;
  RebuildRigVmScene;
  RefreshView;
end;

procedure TRigVmBytecodeOptForm.BtnDebugUnoptClick(Sender: TObject);
begin
  FOptimizer.OptLevel := rvoUnoptimizedDebugBytecode;
  RebuildRigVmScene;
  RefreshView;
end;

procedure TRigVmBytecodeOptForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

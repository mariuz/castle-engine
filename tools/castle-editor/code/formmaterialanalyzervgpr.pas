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

{ Unreal Engine 5.5 `Material Analyzer` (`SMaterialAnalyzer`) Static-Switch
  Permutation Reducer & `Shader Statistics` (`VGPR` Wave Occupancy) Studio
  (@link(TMaterialAnalyzerVgprForm) — Phase 469, 189 UE Studios). }
unit FormMaterialAnalyzerVgpr;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMaterialAnalyzerVgpr;

type
  TMaterialAnalyzerVgprModifiedCallback = procedure(const UndoComment: String) of object;

  TMaterialAnalyzerVgprForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMaterialAnalyzerVgprModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FOpt: TMaterialAnalyzerVgprOptimizer;
    FLastReport: TMaterialAnalyzerVgprReport;

    FLblSummary: TLabel;
    FPaintVgpr: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildVgprScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSwitchGroups(Sender: TObject);

    procedure BtnConsolidatedUniformsClick(Sender: TObject);
    procedure BtnHalfFloatVgprClick(Sender: TObject);
    procedure BtnRawExplosionClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMaterialAnalyzerVgprModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMaterialAnalyzerVgprForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMaterialAnalyzerVgprModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOpt := TMaterialAnalyzerVgprOptimizer.Create;

  Caption := 'UE 5.5 Material Analyzer & Shader VGPR Wave Occupancy Studio (SMaterialAnalyzer — Phase 469)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildVgprScene;
  RefreshView;
end;

destructor TMaterialAnalyzerVgprForm.Destroy;
begin
  FreeAndNil(FOpt);
  inherited Destroy;
end;

procedure TMaterialAnalyzerVgprForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMaterialAnalyzerVgprForm.BuildUi;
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

  AddBtn('Consolidate StaticSwitches (90.6%)', @BtnConsolidatedUniformsClick);
  AddBtn('min16float Half-Precision (75% Waves)', @BtnHalfFloatVgprClick);
  AddBtn('Audit Raw 64-ShaderMap Explosion', @BtnRawExplosionClick);
  AddBtn('Copy MaterialAnalyzer Report', @BtnCopyReportClick);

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
    'UE 5.5 Material Analyzer + Shader Statistics — StaticSwitch Consolidation + VGPR SIMD Wave Occupancy';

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

  FPaintVgpr := TPaintBox.Create(Self);
  FPaintVgpr.Parent := PnlCenter;
  FPaintVgpr.Align := alClient;
  FPaintVgpr.OnPaint := @PaintSwitchGroups;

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

procedure TMaterialAnalyzerVgprForm.RebuildVgprScene;
begin
  FLastReport := FOpt.AnalyzePermutations;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FOpt.SpawnOccupancyTowersInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.70, 2.30, 4.90),
      Vector3(-0.14, -0.26, -0.95).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FOpt.SpawnOccupancyTowersInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Analyze Material Permutations & VGPR Occupancy');
  end;
end;

procedure TMaterialAnalyzerVgprForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'ShaderMaps: %d (%.1f%% Saved) | Bytecode: %.1f MB | Peak VGPRs: %d | SIMD Waves: %.0f%%',
    [FLastReport.CompiledPermutations,
     FLastReport.PermutationReductionPct,
     FLastReport.ShaderBytecodeMB,
     FLastReport.PeakVgprCount,
     FLastReport.MeanSimdOccupancyPct]);

  FMemoReport.Lines.Text :=
    TMaterialAnalyzerVgprOptimizer.BuildMarkdownReport(FLastReport, FOpt);
  FPaintVgpr.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMaterialAnalyzerVgprForm.PaintSwitchGroups(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  G: TMaterialInstanceSwitchGroup;
begin
  C := FPaintVgpr.Canvas;
  W := FPaintVgpr.Width;
  H := FPaintVgpr.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 16;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'SMaterialAnalyzer Permutation & RDNA3/Ada VGPR Audit:');
  Inc(YCursor, 30);

  for I := 0 to 4 do
  begin
    G := FOpt.GetSwitchGroup(I);
    C.Brush.Style := bsSolid;
    if G.AllocatedVgprs >= 96 then
    begin
      C.Brush.Color := RGBToColor(58, 24, 28);
      C.Pen.Color := RGBToColor(248, 84, 88);
    end else
    if G.AllocatedVgprs <= 48 then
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
    C.TextOut(28, YCursor + 10, Format('%s  [%d Child MIs -> %d ShaderMap(s)]',
      [G.GroupLabel, G.ChildInstanceCount, G.UniqueShaderMaps]));

    C.Font.Style := [];
    if G.AllocatedVgprs >= 96 then
      C.Font.Color := RGBToColor(252, 134, 134)
    else
      C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 32, Format('Vector Registers: %d VGPRs  |  SIMD Wavefront Occupancy: %.0f%%',
      [G.AllocatedVgprs, G.SimdWaveOccupancyPct]));
    C.TextOut(28, YCursor + 52, Format('Recommendation: %s',
      [BoolToStr(G.UniqueShaderMaps > 2, 'Merge StaticBoolParameter into Uniform Scalar!', 'Optimal Shared ShaderMap')]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 78, W - 32, YCursor + 90);
    BarW := Round(EnsureRange(G.SimdWaveOccupancyPct / 100.0, 0.15, 1.0) * (W - 60));
    if G.AllocatedVgprs >= 96 then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else if G.AllocatedVgprs <= 48 then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 78, 28 + BarW, YCursor + 90);

    Inc(YCursor, 116);
  end;
end;

procedure TMaterialAnalyzerVgprForm.BtnConsolidatedUniformsClick(Sender: TObject);
begin
  FOpt.Mode := mamConsolidatedDynamicUniforms;
  RebuildVgprScene;
  RefreshView;
end;

procedure TMaterialAnalyzerVgprForm.BtnHalfFloatVgprClick(Sender: TObject);
begin
  FOpt.Mode := mamHalfFloatVgprWaveBoost;
  RebuildVgprScene;
  RefreshView;
end;

procedure TMaterialAnalyzerVgprForm.BtnRawExplosionClick(Sender: TObject);
begin
  FOpt.Mode := mamUnoptimizedSwitchExplosion;
  RebuildVgprScene;
  RefreshView;
end;

procedure TMaterialAnalyzerVgprForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

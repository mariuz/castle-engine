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

{ Unreal Engine 5.5 `Substrate` Stochastic Microfacet `Glints` &
  `USpecularProfile` 2D `(NoV x NoL)` LUT Studio
  (@link(TSubstrateGlintLutForm) — Phase 473, 193 UE Studios). }
unit FormSubstrateGlintLut;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSubstrateGlintLut;

type
  TSubstrateGlintLutModifiedCallback = procedure(const UndoComment: String) of object;

  TSubstrateGlintLutForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSubstrateGlintLutModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TSubstrateGlintLutEvaluator;
    FLastReport: TSubstrateGlintLutReport;

    FLblSummary: TLabel;
    FPaintLut: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildOrbScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSpecularLutAndGlints(Sender: TObject);

    procedure BtnAutomotiveFlakeClick(Sender: TObject);
    procedure BtnIridescentBeetleClick(Sender: TObject);
    procedure BtnNaiveScalarClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSubstrateGlintLutModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSubstrateGlintLutForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSubstrateGlintLutModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TSubstrateGlintLutEvaluator.Create;

  Caption := 'UE 5.5 Substrate Stochastic Glints & USpecularProfile LUT Studio (Phase 473)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildOrbScene;
  RefreshView;
end;

destructor TSubstrateGlintLutForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TSubstrateGlintLutForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSubstrateGlintLutForm.BuildUi;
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

  AddBtn('Automotive Flake (Log10=5.4, 64x64 LUT)', @BtnAutomotiveFlakeClick);
  AddBtn('Iridescent Scarab (128x64 NoV x NoL LUT)', @BtnIridescentBeetleClick);
  AddBtn('Legacy Scalar Schlick F0 (No Glints)', @BtnNaiveScalarClick);
  AddBtn('Copy Substrate Glint Report', @BtnCopyReportClick);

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
    'UE 5.5 Substrate Stochastic Microfacet Glints (r.Substrate.Glints) + USpecularProfile 2D (NoV x NoL) LUT';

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

  FPaintLut := TPaintBox.Create(Self);
  FPaintLut.Parent := PnlCenter;
  FPaintLut.Align := alClient;
  FPaintLut.OnPaint := @PaintSpecularLutAndGlints;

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

procedure TSubstrateGlintLutForm.RebuildOrbScene;
begin
  FLastReport := FEval.EvaluateGlintSlab;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnGlintOrbInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.15, 1.95, 3.85),
      Vector3(-0.62, -0.34, -0.71).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnGlintOrbInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Substrate Glints & USpecularProfile LUT');
  end;
end;

procedure TSubstrateGlintLutForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Glints: %s (Log10=%.1f) | LUT: %s | Sparkle: %.1fx | Flicker: %.1f dB | %d B/px (%.2f ms)',
    [BoolToStr(FLastReport.GlintsEnabled, 'ON', 'OFF'),
     FLastReport.GlintLogDensity,
     FLastReport.SpecularLutTexels,
     FLastReport.PeakGlintContrastRatio,
     FLastReport.TemporalFireflyFlickerDb,
     FLastReport.SubstrateBytesPerPixel,
     FLastReport.GpuEvalCostMs]);

  FMemoReport.Lines.Text := TSubstrateGlintLutEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintLut.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSubstrateGlintLutForm.PaintSpecularLutAndGlints(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, CellW, CellH, RowTop, BarW, I: Integer;
  RCol, GCol, BCol: Byte;
  B: TSpecularProfileBand;
begin
  C := FPaintLut.Canvas;
  W := FPaintLut.Width;
  H := FPaintLut.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, 'USpecularProfile 2D (NoV x NoL) Fresnel LUT Heatmap:');

  CellW := Max(18, (W - 36) div 12);
  CellH := 25;
  C.Brush.Style := bsSolid;
  for GY := 0 to 5 do
    for GX := 0 to 11 do
    begin
      B := FEval.GetProfileBand(Min(4, GX div 3));
      RCol := Byte(EnsureRange(Round((B.LutFresnelRgb.X * (0.72 + GY * 0.06)) * 255), 24, 255));
      GCol := Byte(EnsureRange(Round((B.LutFresnelRgb.Y * (0.68 + GX * 0.03)) * 255), 24, 255));
      BCol := Byte(EnsureRange(Round((B.LutFresnelRgb.Z * (0.64 + (5 - GY) * 0.07)) * 255), 24, 255));
      C.Brush.Color := RGBToColor(RCol, GCol, BCol);
      C.Pen.Color := RGBToColor(32, 36, 42);
      C.Rectangle(16 + GX * CellW, 38 + GY * CellH, 16 + (GX + 1) * CellW, 38 + (GY + 1) * CellH);
    end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(175, 190, 210);
  C.Font.Style := [];
  C.TextOut(16, 196, 'X: View Angle NoV (0..90 deg)  |  Y: Light Angle NoL');

  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 228, 'Stochastic Beckmann Glint Footprint Bands (5 Angles):');

  for I := 0 to 4 do
  begin
    B := FEval.GetProfileBand(I);
    RowTop := 256 + I * 76;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 32, 38);
    C.Pen.Color := RGBToColor(58, 72, 88);
    C.Rectangle(16, RowTop, W - 16, RowTop + 66);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(240, 244, 250);
    C.Font.Style := [fsBold];
    C.TextOut(24, RowTop + 8, B.BandLabel);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 212, 255);
    C.TextOut(24, RowTop + 28, Format('Microfacets/px: %d | Sparkle: %.2fx | RGB(%.2f, %.2f, %.2f)',
      [B.ActiveMicrofacetsInFootprint, B.SparkleIntensityScale,
       B.LutFresnelRgb.X, B.LutFresnelRgb.Y, B.LutFresnelRgb.Z]));

    BarW := Round(EnsureRange(B.SparkleIntensityScale / 2.0, 0.06, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      Byte(EnsureRange(Round(B.LutFresnelRgb.X * 255), 40, 255)),
      Byte(EnsureRange(Round(B.LutFresnelRgb.Y * 255), 40, 255)),
      Byte(EnsureRange(Round(B.LutFresnelRgb.Z * 255), 40, 255)));
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 50, 24 + BarW, RowTop + 58);
    C.Pen.Style := psSolid;
  end;
end;

procedure TSubstrateGlintLutForm.BtnAutomotiveFlakeClick(Sender: TObject);
begin
  FEval.Preset := sgpAutomotiveMetallicFlake;
  RebuildOrbScene;
  RefreshView;
end;

procedure TSubstrateGlintLutForm.BtnIridescentBeetleClick(Sender: TObject);
begin
  FEval.Preset := sgpIridescentBeetleCarapace;
  RebuildOrbScene;
  RefreshView;
end;

procedure TSubstrateGlintLutForm.BtnNaiveScalarClick(Sender: TObject);
begin
  FEval.Preset := sgpNaiveIsotropicMipBlur;
  RebuildOrbScene;
  RefreshView;
end;

procedure TSubstrateGlintLutForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

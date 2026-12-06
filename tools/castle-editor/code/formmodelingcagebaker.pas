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

{ Unreal Engine 5.5 Modeling Mode `UBakeMeshAttributeMapsTool` & `FMeshMapBaker`
  High-to-Low Poly Cage Raycast Map Baker Studio
  (@link(TModelingCageBakerForm) — Phase 456). }
unit FormModelingCageBaker;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolModelingCageBaker;

type
  TModelingCageBakerModifiedCallback = procedure(const UndoComment: String) of object;

  TModelingCageBakerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TModelingCageBakerModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FBaker: TModelingCageAttributeBaker;
    FLastReport: TModelingCageBakeReport;

    FLblSummary: TLabel;
    FPaintBake: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCageScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSwatchesAndBakerPasses(Sender: TObject);

    procedure BtnOptimalCageClick(Sender: TObject);
    procedure BtnTightRayMissClick(Sender: TObject);
    procedure BtnUltra4KBentClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TModelingCageBakerModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TModelingCageBakerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TModelingCageBakerModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FBaker := TModelingCageAttributeBaker.Create;

  Caption := 'UE 5.5 Modeling Mode High-to-Low Cage Map Baker Studio (Phase 456)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCageScene;
  RefreshView;
end;

destructor TModelingCageBakerForm.Destroy;
begin
  FreeAndNil(FBaker);
  inherited Destroy;
end;

procedure TModelingCageBakerForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TModelingCageBakerForm.BuildUi;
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

  AddBtn('Optimal +35mm Cage (0% Miss)', @BtnOptimalCageClick);
  AddBtn('Tight +4mm Cage (Ray-Miss!)', @BtnTightRayMissClick);
  AddBtn('4096px 64-Ray BentNormal', @BtnUltra4KBentClick);
  AddBtn('Copy Baker Report', @BtnCopyReportClick);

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
    'UE 5.5 Modeling Mode BakeMaps (UBakeMeshAttributeMapsTool) — Normal + Curvature + SSS Thickness + BentNormal';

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

  FPaintBake := TPaintBox.Create(Self);
  FPaintBake.Parent := PnlCenter;
  FPaintBake.Align := alClient;
  FPaintBake.OnPaint := @PaintSwatchesAndBakerPasses;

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

procedure TModelingCageBakerForm.RebuildCageScene;
begin
  FLastReport := FBaker.BakeHighToLowMaps;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FBaker.SpawnCageEnvelopeInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.85, 2.55, 4.15),
      Vector3(-0.54, -0.34, -0.77).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FBaker.SpawnCageEnvelopeInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Bake High-to-Low Cage Maps');
  end;
end;

procedure TModelingCageBakerForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '2.4M -> 4.8K Tris | Cage: +%.1f mm | Ray-Miss: %.1f%% | Gutter: %d px | Bake: %.1f ms',
    [FLastReport.CageOffsetMm,
     FLastReport.RayMissArtifactPct,
     FLastReport.UvGutterDilationPx,
     FLastReport.TotalBakeTimeMs]);

  FMemoReport.Lines.Text :=
    TModelingCageAttributeBaker.BuildMarkdownReport(FLastReport, FBaker);
  FPaintBake.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TModelingCageBakerForm.PaintSwatchesAndBakerPasses(Sender: TObject);
const
  SwatchCols: array[0..3] of TColor = (
    $00FF8080, { Tangent Normal Lavender-Blue }
    $00A8A8A8, { Curvature Grayscale }
    $005874E8, { Subsurface Warm Coral/Amber }
    $00E6B472  { BentNormal Hemisphere }
  );
  ShortLabels: array[0..3] of String = ('Normal', 'Curvature', 'Thickness', 'BentNormal');
var
  C: TCanvas;
  W, H, I, SwW, X0, BarW, YCursor: Integer;
  M: TBakedAttributeMapChannel;
begin
  C := FPaintBake.Canvas;
  W := FPaintBake.Width;
  H := FPaintBake.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '4x Baked UV0 Map Previews (4px Gutter Dilation):');

  SwW := (W - 44) div 4;
  for I := 0 to 3 do
  begin
    X0 := 18 + I * (SwW + 3);
    C.Brush.Style := bsSolid;
    C.Brush.Color := SwatchCols[I];
    C.Pen.Color := RGBToColor(230, 236, 246);
    C.Rectangle(X0, 36, X0 + SwW - 2, 142);

    if FLastReport.RayMissArtifactPct > 0.1 then
    begin
      C.Brush.Color := RGBToColor(246, 48, 52);
      C.FillRect(X0 + 18, 58, X0 + 44, 78);
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(20, 24, 32);
    C.FillRect(X0 + 2, 118, X0 + SwW - 4, 140);
    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(X0 + 8, 121, ShortLabels[I]);
  end;

  YCursor := 162;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'FMeshMapBaker Multi-Pass Raycast Telemetry:');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    M := FBaker.GetBakedMap(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 32, 44);
    C.Pen.Color := RGBToColor(58, 158, 234);
    C.Rectangle(18, YCursor, W - 18, YCursor + 94);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  (%dx%d)', [M.MapAssetName, M.ResolutionPx, M.ResolutionPx]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 210, 234);
    C.TextOut(28, YCursor + 28, M.BakerPassType);
    C.TextOut(28, YCursor + 48, Format('Samples: %d spp  |  Valid Hits: %.1f%%  |  Pass: %.1f ms',
      [M.SamplesPerTexel, M.ValidHitPct, M.BakePassTimeMs]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 70, W - 32, YCursor + 82);
    BarW := Round(EnsureRange(M.ValidHitPct / 100.0, 0.05, 1.0) * (W - 60));
    if M.ValidHitPct < 99.0 then
      C.Brush.Color := RGBToColor(246, 82, 84)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 70, 28 + BarW, YCursor + 82);

    Inc(YCursor, 104);
  end;
end;

procedure TModelingCageBakerForm.BtnOptimalCageClick(Sender: TObject);
begin
  FBaker.Preset := cbpOptimalInflatedCage35mm;
  RebuildCageScene;
  RefreshView;
end;

procedure TModelingCageBakerForm.BtnTightRayMissClick(Sender: TObject);
begin
  FBaker.Preset := cbpUnderExtrudedTightCage4mm;
  RebuildCageScene;
  RefreshView;
end;

procedure TModelingCageBakerForm.BtnUltra4KBentClick(Sender: TObject);
begin
  FBaker.Preset := cbpUltra4KBentNormal64Rays;
  RebuildCageScene;
  RefreshView;
end;

procedure TModelingCageBakerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 Nanite Programmable Adaptive Tessellation &
  Micro-Displacement Studio (@link(TNaniteTessellationForm) —
  `FNaniteTessellation` Parity, Phase 423). }
unit FormNaniteTessellation;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNaniteTessellation;

type
  TNaniteTessellationModifiedCallback = procedure(const UndoComment: String) of object;

  TNaniteTessellationForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNaniteTessellationModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TNaniteTessellationEvaluator;
    FLastReport: TNaniteTessellationReport;

    FLblSummary: TLabel;
    FPaintDisp: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildTessellation;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintDisplacementMapAndDiceProfile(Sender: TObject);

    procedure BtnCobbleClick(Sender: TObject);
    procedure BtnBasaltClick(Sender: TObject);
    procedure BtnReliefClick(Sender: TObject);
    procedure BtnCycleDiceRateClick(Sender: TObject);
    procedure BtnToggleHeatClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNaniteTessellationModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNaniteTessellationForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNaniteTessellationModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TNaniteTessellationEvaluator.Create;

  Caption := 'UE 5.5 Nanite Programmable Adaptive Tessellation & Micro-Displacement Studio (Phase 423)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildTessellation;
  RefreshView;
end;

destructor TNaniteTessellationForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TNaniteTessellationForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNaniteTessellationForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 170;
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

  AddBtn('Cobblestone Pavers', @BtnCobbleClick);
  AddBtn('Molten Basalt Lava', @BtnBasaltClick);
  AddBtn('Carved Rosette Relief', @BtnReliefClick);
  AddBtn('Cycle Edge Dice (2px/4px)', @BtnCycleDiceRateClick);
  AddBtn('Toggle Density Heat', @BtnToggleHeatClick);
  AddBtn('Copy Nanite Report', @BtnCopyReportClick);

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
    'UE 5.5 Nanite Adaptive Tessellation (FNaniteTessellation) — Screen-Space 2px Barycentric Dice + Crack-Free Scalar Displacement';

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
  FViewportHost.Width := 480;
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

  FPaintDisp := TPaintBox.Create(Self);
  FPaintDisp.Parent := PnlCenter;
  FPaintDisp.Align := alClient;
  FPaintDisp.OnPaint := @PaintDisplacementMapAndDiceProfile;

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

procedure TNaniteTessellationForm.RebuildTessellation;
begin
  FLastReport := FEval.EvaluateNaniteTessellation;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnTessellatedSurfaceInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.1, 2.8, 3.4),
      Vector3(-0.56, -0.50, -0.66).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnTessellatedSurfaceInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Nanite Tessellation');
  end;
end;

procedure TNaniteTessellationForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Dice: %.1fpx | %d -> %d Micro-Tris (%.0fx) | Mag: %.1fcm (Ctr %.2f) | Seam Cracks: %d',
    [TNaniteTessellationEvaluator.SurfaceTitle(FLastReport.SurfaceKind),
     FLastReport.TargetEdgePixels,
     FLastReport.BaseCageTriangleCount,
     FLastReport.MicroTessellatedTriangleCount,
     FLastReport.TessellationAmplificationX,
     FLastReport.DisplacementMagnitudeCm,
     FLastReport.DisplacementCenter01,
     FLastReport.SharedEdgeCrackCount]);

  FMemoReport.Lines.Text :=
    TNaniteTessellationEvaluator.BuildMarkdownReport(FLastReport);
  FPaintDisp.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNaniteTessellationForm.PaintDisplacementMapAndDiceProfile(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, CellSz, MapL, MapT, ProfT, ProfW, X0, Y0, YCenter: Integer;
  H01: Single;
  Gray: Byte;
begin
  C := FPaintDisp.Canvas;
  W := FPaintDisp.Width;
  H := FPaintDisp.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  MapL := 22;
  MapT := 36;
  CellSz := 8;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(MapL, 10, 'Material.Displacement Scalar Heightmap & Center Reference:');

  for GY := 0 to 39 do
    for GX := 0 to 39 do
    begin
      H01 := FEval.GetGridHeight01(GX, GY);
      Gray := EnsureRange(Round(H01 * 235) + 16, 0, 255);
      C.Brush.Style := bsSolid;
      if (FEval.SurfaceKind = ndsMoltenBasaltFissures) and (H01 < 0.22) then
        C.Brush.Color := RGBToColor(248, 96, 36)
      else
        C.Brush.Color := RGBToColor(Gray, Gray, Min(255, Gray + 14));
      C.FillRect(MapL + GX * CellSz, MapT + GY * CellSz,
                 MapL + (GX + 1) * CellSz, MapT + (GY + 1) * CellSz);
    end;

  { Cross-Section Displacement Profile showing Center=0.5 Reference Line }
  ProfT := MapT + 40 * CellSz + 36;
  ProfW := W - 44;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(MapL, ProfT - 24, Format(
    'Cross-Section Micro-Displacement Profile (Mag %.1f cm, Center %.2f):',
    [FLastReport.DisplacementMagnitudeCm, FLastReport.DisplacementCenter01]));

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(58, 68, 86);
  C.Rectangle(MapL, ProfT, MapL + ProfW, H - 24);

  YCenter := (ProfT + H - 24) div 2;
  C.Pen.Color := RGBToColor(250, 198, 56);
  C.Pen.Style := psDash;
  C.MoveTo(MapL + 4, YCenter);
  C.LineTo(MapL + ProfW - 4, YCenter);
  C.Pen.Style := psSolid;

  C.Pen.Color := RGBToColor(68, 224, 152);
  C.Pen.Width := 2;
  for GX := 0 to 79 do
  begin
    H01 := FEval.SampleNormalizedHeight01(GX / 79.0, 0.50);
    X0 := MapL + 6 + Round((GX / 79.0) * (ProfW - 12));
    Y0 := YCenter - Round((H01 - FLastReport.DisplacementCenter01) * 115.0);
    if GX = 0 then C.MoveTo(X0, Y0) else C.LineTo(X0, Y0);
  end;
  C.Pen.Width := 1;
end;

procedure TNaniteTessellationForm.BtnCobbleClick(Sender: TObject);
begin
  FEval.SurfaceKind := ndsCobblestoneCourtyard;
  RebuildTessellation;
  RefreshView;
end;

procedure TNaniteTessellationForm.BtnBasaltClick(Sender: TObject);
begin
  FEval.SurfaceKind := ndsMoltenBasaltFissures;
  RebuildTessellation;
  RefreshView;
end;

procedure TNaniteTessellationForm.BtnReliefClick(Sender: TObject);
begin
  FEval.SurfaceKind := ndsCarvedCelticRelief;
  RebuildTessellation;
  RefreshView;
end;

procedure TNaniteTessellationForm.BtnCycleDiceRateClick(Sender: TObject);
begin
  if FEval.TargetEdgePixels < 3.0 then
    FEval.TargetEdgePixels := 4.0
  else
    FEval.TargetEdgePixels := 2.0;
  RebuildTessellation;
  RefreshView;
end;

procedure TNaniteTessellationForm.BtnToggleHeatClick(Sender: TObject);
begin
  FEval.ShowDensityHeat := not FEval.ShowDensityHeat;
  RebuildTessellation;
  RefreshView;
end;

procedure TNaniteTessellationForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

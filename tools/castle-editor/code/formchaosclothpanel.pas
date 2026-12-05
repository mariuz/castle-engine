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

{ Unreal Engine 5.5 Chaos Cloth 2D Sewing Pattern Tailor, Seam Stitches &
  3D Garment Draping Studio (@link(TChaosClothPanelForm) — `UChaosClothAsset`
  Parity, Phase 422). }
unit FormChaosClothPanel;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosClothPanel;

type
  TChaosClothPanelModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosClothPanelForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosClothPanelModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FTailor: TChaosClothPanelTailor;
    FLastReport: TChaosClothTailorReport;

    FLblSummary: TLabel;
    FPaintPattern: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGarment;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure Paint2dPatternSheetAndSeams(Sender: TObject);

    procedure BtnSilkClick(Sender: TObject);
    procedure BtnWoolClick(Sender: TObject);
    procedure BtnKevlarClick(Sender: TObject);
    procedure BtnCycleWindClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosClothPanelModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosClothPanelForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosClothPanelModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FTailor := TChaosClothPanelTailor.Create;

  Caption := 'UE 5.5 Chaos Cloth Asset 2D Sewing Pattern Tailor & 3D Garment Draping Studio (Phase 422)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGarment;
  RefreshView;
end;

destructor TChaosClothPanelForm.Destroy;
begin
  FreeAndNil(FTailor);
  inherited Destroy;
end;

procedure TChaosClothPanelForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosClothPanelForm.BuildUi;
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

  AddBtn('Pleated Silk Tunic', @BtnSilkClick);
  AddBtn('Heavy Wool Surcoat', @BtnWoolClick);
  AddBtn('Ballistic Kevlar Vest', @BtnKevlarClick);
  AddBtn('Cycle Wind Gust', @BtnCycleWindClick);
  AddBtn('Copy Cloth Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Cloth Asset (UChaosClothAsset) — 2D Sewing Pattern Sheet, 10 Welded Seam Stitches + XPBD 3D Mannequin Draping';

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

  FPaintPattern := TPaintBox.Create(Self);
  FPaintPattern.Parent := PnlCenter;
  FPaintPattern.Align := alClient;
  FPaintPattern.OnPaint := @Paint2dPatternSheetAndSeams;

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

procedure TChaosClothPanelForm.RebuildGarment;
begin
  FLastReport := FTailor.TailorAndDrapeGarment;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FTailor.SpawnDrapedMannequinInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(1.85, 1.45, 2.55),
      Vector3(-0.56, -0.18, -0.81).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FTailor.SpawnDrapedMannequinInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Tailor Chaos Cloth Garment');
  end;
end;

procedure TChaosClothPanelForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Panels: %d | Seams: %d (Max %.2fmm) | Warp: %.0f N/m | Hem Drop: %.0fmm | Penetrations: %d',
    [TChaosClothPanelTailor.FabricTitle(FLastReport.FabricPreset),
     FLastReport.PatternPanelCount,
     FLastReport.SeamStitchCount,
     FLastReport.MaxSeamResidualMm,
     FLastReport.WarpStretchStiffness,
     FLastReport.DrapedHemDropMeters * 1000.0,
     FLastReport.CapsulePenetrationCount]);

  FMemoReport.Lines.Text :=
    TChaosClothPanelTailor.BuildMarkdownReport(FLastReport, FTailor);
  FPaintPattern.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosClothPanelForm.Paint2dPatternSheetAndSeams(Sender: TObject);
var
  C: TCanvas;
  W, H, SheetL, SheetT, SheetW, SheetH, I, R0X, R0Y, R1X, R1Y, AX, AY, BX, BY: Integer;
  P, PA, PB: TClothPatternPanel2D;
  St: TClothSeamStitchPair;
begin
  C := FPaintPattern.Canvas;
  W := FPaintPattern.Width;
  H := FPaintPattern.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  SheetL := 18;
  SheetT := 36;
  SheetW := W - 36;
  SheetH := 380;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(SheetL, 10, '2D Sewing Pattern Sheet & Gold Seam Stitch Threads (UE 5.5):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(58, 68, 86);
  C.Rectangle(SheetL, SheetT, SheetL + SheetW, SheetT + SheetH);

  { Draw all 6 2D Pattern Panels }
  for I := 0 to 5 do
  begin
    P := FTailor.GetPanel(I);
    R0X := SheetL + Round(P.PatternRectMinUV.X * SheetW);
    R0Y := SheetT + Round(P.PatternRectMinUV.Y * SheetH);
    R1X := SheetL + Round(P.PatternRectMaxUV.X * SheetW);
    R1Y := SheetT + Round(P.PatternRectMaxUV.Y * SheetH);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      Round(P.PanelTintRgb.X * 150),
      Round(P.PanelTintRgb.Y * 150),
      Round(P.PanelTintRgb.Z * 150));
    C.Pen.Color := RGBToColor(148, 214, 252);
    C.Rectangle(R0X, R0Y, R1X, R1Y);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(244, 248, 252);
    C.TextOut(R0X + 6, R0Y + 8, Format('#%d %s', [I, Copy(P.PanelName, 7, 24)]));
  end;

  { Draw Gold Seam Stitch Threads connecting Panel Centers }
  C.Pen.Color := RGBToColor(252, 208, 62);
  C.Pen.Style := psDash;
  for I := 0 to 9 do
  begin
    St := FTailor.GetStitch(I);
    PA := FTailor.GetPanel(St.PanelA);
    PB := FTailor.GetPanel(St.PanelB);
    AX := SheetL + Round(0.5 * (PA.PatternRectMinUV.X + PA.PatternRectMaxUV.X) * SheetW);
    AY := SheetT + Round(0.5 * (PA.PatternRectMinUV.Y + PA.PatternRectMaxUV.Y) * SheetH);
    BX := SheetL + Round(0.5 * (PB.PatternRectMinUV.X + PB.PatternRectMaxUV.X) * SheetW);
    BY := SheetT + Round(0.5 * (PB.PatternRectMinUV.Y + PB.PatternRectMaxUV.Y) * SheetH);
    C.MoveTo(AX, AY);
    C.LineTo(BX, BY);
  end;
  C.Pen.Style := psSolid;

  { Seam Stitch Audit Table }
  SheetT := SheetT + SheetH + 16;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(SheetL, SheetT, 'Welded Seam Stitch Pairs (0.00 Capsule Penetrations):');
  Inc(SheetT, 22);

  C.Font.Style := [];
  for I := 0 to 9 do
  begin
    if SheetT > H - 20 then Break;
    St := FTailor.GetStitch(I);
    C.Font.Color := RGBToColor(218, 226, 238);
    C.TextOut(SheetL, SheetT, Format(
      '[Stitch #%d] %-20s : Panel #%d <-> Panel #%d  (Residual %.2f mm)',
      [St.StitchIndex, St.SeamLabel, St.PanelA, St.PanelB, St.ResidualGapMillimeters]));
    Inc(SheetT, 20);
  end;
end;

procedure TChaosClothPanelForm.BtnSilkClick(Sender: TObject);
begin
  FTailor.FabricPreset := cfpSilkFlowingTunic;
  RebuildGarment;
  RefreshView;
end;

procedure TChaosClothPanelForm.BtnWoolClick(Sender: TObject);
begin
  FTailor.FabricPreset := cfpHeavyWoolSurcoat;
  RebuildGarment;
  RefreshView;
end;

procedure TChaosClothPanelForm.BtnKevlarClick(Sender: TObject);
begin
  FTailor.FabricPreset := cfpTacticalBallisticVest;
  RebuildGarment;
  RefreshView;
end;

procedure TChaosClothPanelForm.BtnCycleWindClick(Sender: TObject);
begin
  if FTailor.WindVelocityMps > 9.0 then
    FTailor.WindVelocityMps := 0.0
  else
    FTailor.WindVelocityMps := FTailor.WindVelocityMps + 4.5;
  RebuildGarment;
  RefreshView;
end;

procedure TChaosClothPanelForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `ColorCorrectRegions` (`AColorCorrectRegion` &
  `AColorCorrectWindow`) 3D Bounded `ASC-CDL` (`Slope/Offset/Power`) & Kelvin
  Grading Studio (@link(TColorCorrectRegionsForm) — Phase 458). }
unit FormColorCorrectRegions;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolColorCorrectRegions;

type
  TColorCorrectModifiedCallback = procedure(const UndoComment: String) of object;

  TColorCorrectRegionsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TColorCorrectModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FGrader: TColorCorrectRegionsGrader;
    FLastReport: TColorCorrectRegionsReport;

    FLblSummary: TLabel;
    FPaintCdl: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRegionsScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCdlWheelsAndRegionStack(Sender: TObject);

    procedure BtnWarmTealCinemaClick(Sender: TObject);
    procedure BtnCyberNeonClick(Sender: TObject);
    procedure BtnNeutralD65Click(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TColorCorrectModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TColorCorrectRegionsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TColorCorrectModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FGrader := TColorCorrectRegionsGrader.Create;

  Caption := 'UE 5.5 Color Correct Regions (AColorCorrectRegion & ASC-CDL) Studio (Phase 458)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRegionsScene;
  RefreshView;
end;

destructor TColorCorrectRegionsForm.Destroy;
begin
  FreeAndNil(FGrader);
  inherited Destroy;
end;

procedure TColorCorrectRegionsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TColorCorrectRegionsForm.BuildUi;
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

  AddBtn('Warm Key + Teal Shadows', @BtnWarmTealCinemaClick);
  AddBtn('Cyber-Neon ICVFX Window', @BtnCyberNeonClick);
  AddBtn('Neutral D65 Reference', @BtnNeutralD65Click);
  AddBtn('Copy ASC-CDL Report', @BtnCopyReportClick);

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
    'UE 5.5 Color Correct Regions (AColorCorrectRegion + AColorCorrectWindow) — ASC-CDL Slope/Offset/Power + Kelvin';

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

  FPaintCdl := TPaintBox.Create(Self);
  FPaintCdl.Parent := PnlCenter;
  FPaintCdl.Align := alClient;
  FPaintCdl.OnPaint := @PaintCdlWheelsAndRegionStack;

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

procedure TColorCorrectRegionsForm.RebuildRegionsScene;
begin
  FLastReport := FGrader.EvaluateColorRegions;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FGrader.SpawnColorRegionsInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.55, 2.25, 4.95),
      Vector3(-0.10, -0.24, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FGrader.SpawnColorRegionsInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Grade AColorCorrectRegion Volumes');
  end;
end;

procedure TColorCorrectRegionsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Regions: %d | Probe Out: (%.2f, %.2f, %.2f) | Top: %s | dKelvin: %.0fK',
    [FLastReport.ActiveRegionCount,
     FLastReport.HeroProbeOutputRgb.X,
     FLastReport.HeroProbeOutputRgb.Y,
     FLastReport.HeroProbeOutputRgb.Z,
     FLastReport.DominantRegionName,
     FLastReport.MeanKelvinShift]);

  FMemoReport.Lines.Text :=
    TColorCorrectRegionsGrader.BuildMarkdownReport(FLastReport, FGrader);
  FPaintCdl.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TColorCorrectRegionsForm.PaintCdlWheelsAndRegionStack(Sender: TObject);
const
  WheelTitles: array[0..2] of String = ('Shadows (Offset)', 'Midtones (Power)', 'Highlights (Slope)');
var
  C: TCanvas;
  W, H, I, CX, CY, Rad, PX, PY, YCursor: Integer;
  R0, R: TColorCorrectRegionVolume;
begin
  C := FPaintCdl.Canvas;
  W := FPaintCdl.Width;
  H := FPaintCdl.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, 'ASC-CDL Color Wheels (Shadows / Midtones / Highlights):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 62, 78);
  C.Rectangle(18, 36, W - 18, 206);

  C.ClipRect := Rect(19, 37, W - 19, 205);
  C.Clipping := True;

  R0 := FGrader.GetRegion(0);
  Rad := 52;
  CY := 112;
  for I := 0 to 2 do
  begin
    CX := 92 + I * 154;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(32, 38, 48);
    C.Pen.Color := RGBToColor(92, 138, 194);
    C.Ellipse(CX - Rad, CY - Rad, CX + Rad, CY + Rad);

    C.Pen.Color := RGBToColor(54, 66, 84);
    C.Line(CX - Rad, CY, CX + Rad, CY);
    C.Line(CX, CY - Rad, CX, CY + Rad);

    case I of
      0: begin PX := CX + Round(R0.CdlOffset.X * 420); PY := CY - Round(R0.CdlOffset.Z * 420); end;
      1: begin PX := CX + Round((1.0 - R0.CdlPower.X) * 260); PY := CY - Round((1.0 - R0.CdlPower.Z) * 260); end;
    else
      begin PX := CX + Round((R0.CdlSlope.X - 1.0) * 110); PY := CY - Round((R0.CdlSlope.Z - 1.0) * 110); end;
    end;

    C.Brush.Color := RGBToColor(252, 206, 68);
    C.Pen.Color := RGBToColor(255, 255, 255);
    C.Ellipse(PX - 7, PY - 7, PX + 7, PY + 7);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(214, 226, 242);
    C.TextOut(CX - 48, 176, WheelTitles[I]);
  end;
  C.Clipping := False;

  YCursor := 224;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'Priority-Sorted AColorCorrectRegion / Window Stack:');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    R := FGrader.GetRegion(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 32, 44);
    C.Pen.Color := RGBToColor(62, 168, 238);
    C.Rectangle(18, YCursor, W - 18, YCursor + 88);

    { Graded Swatch }
    C.Brush.Color := RGBToColor(
      Round(R.GradedLinearRgb.X * 255),
      Round(R.GradedLinearRgb.Y * 255),
      Round(R.GradedLinearRgb.Z * 255));
    C.Rectangle(W - 76, YCursor + 14, W - 30, YCursor + 74);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('[Prio %d]  %s', [R.PriorityOrder, R.ActorName]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, Format('%s  |  WhiteTemp: %.0f K  |  Falloff: %.2f',
      [R.ShapeType, R.TemperatureKelvin, R.FalloffWeight]));
    C.TextOut(28, YCursor + 48, Format('Slope(%.2f, %.2f, %.2f)  Power(%.2f, %.2f, %.2f)',
      [R.CdlSlope.X, R.CdlSlope.Y, R.CdlSlope.Z, R.CdlPower.X, R.CdlPower.Y, R.CdlPower.Z]));

    Inc(YCursor, 98);
  end;
end;

procedure TColorCorrectRegionsForm.BtnWarmTealCinemaClick(Sender: TObject);
begin
  FGrader.LookPreset := cclpTealShadowsWarmKeyCinema;
  RebuildRegionsScene;
  RefreshView;
end;

procedure TColorCorrectRegionsForm.BtnCyberNeonClick(Sender: TObject);
begin
  FGrader.LookPreset := cclpCyberNeonMagentaWindow;
  RebuildRegionsScene;
  RefreshView;
end;

procedure TColorCorrectRegionsForm.BtnNeutralD65Click(Sender: TObject);
begin
  FGrader.LookPreset := cclpNeutralBypassD65;
  RebuildRegionsScene;
  RefreshView;
end;

procedure TColorCorrectRegionsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

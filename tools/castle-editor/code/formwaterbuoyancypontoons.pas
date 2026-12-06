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

{ Unreal Engine 5.5 `Water` Multi-Wave Gerstner Ocean Spectrum & 4-Pontoon
  Hydrodynamic Buoyancy Studio (@link(TWaterBuoyancyPontoonsForm) —
  `AWaterBodyOcean` & `UBuoyancyComponent` Parity, Phase 435). }
unit FormWaterBuoyancyPontoons;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolWaterBuoyancyPontoons;

type
  TWaterBuoyancyPontoonsModifiedCallback = procedure(const UndoComment: String) of object;

  TWaterBuoyancyPontoonsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TWaterBuoyancyPontoonsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSim: TWaterBuoyancyPontoonSimulator;
    FLastReport: TWaterBuoyancyReport;

    FLblSummary: TLabel;
    FPaintWave: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildWaterScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWaveProfileAndPontoons(Sender: TObject);

    procedure BtnCalmSwellClick(Sender: TObject);
    procedure BtnGaleSeaClick(Sender: TObject);
    procedure BtnHeavyCargoClick(Sender: TObject);
    procedure BtnStepWavePhaseClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TWaterBuoyancyPontoonsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TWaterBuoyancyPontoonsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TWaterBuoyancyPontoonsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSim := TWaterBuoyancyPontoonSimulator.Create;

  Caption := 'UE 5.5 Water Gerstner Ocean Spectrum & 4-Pontoon UBuoyancyComponent Studio (Phase 435)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildWaterScene;
  RefreshView;
end;

destructor TWaterBuoyancyPontoonsForm.Destroy;
begin
  FreeAndNil(FSim);
  inherited Destroy;
end;

procedure TWaterBuoyancyPontoonsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TWaterBuoyancyPontoonsForm.BuildUi;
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

  AddBtn('Beaufort 2 Harbor', @BtnCalmSwellClick);
  AddBtn('Beaufort 7 Gale Sea', @BtnGaleSeaClick);
  AddBtn('Heavy Cargo Ballast', @BtnHeavyCargoClick);
  AddBtn('Advance Wave +0.8s', @BtnStepWavePhaseClick);
  AddBtn('Copy Water Report', @BtnCopyReportClick);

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
    'UE 5.5 Water Ocean + UBuoyancyComponent Studio — 6-Wave Dispersion Gerstner Spectrum + 4-Pontoon Archimedes Lift';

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

  FPaintWave := TPaintBox.Create(Self);
  FPaintWave.Parent := PnlCenter;
  FPaintWave.Align := alClient;
  FPaintWave.OnPaint := @PaintWaveProfileAndPontoons;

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

procedure TWaterBuoyancyPontoonsForm.RebuildWaterScene;
begin
  FLastReport := FSim.EvaluatePontoonBuoyancy;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSim.SpawnGerstnerHullInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.15, 2.75, 4.25),
      Vector3(-0.54, -0.44, -0.72).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSim.SpawnGerstnerHullInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Simulate Gerstner Water & Pontoon Buoyancy');
  end;
end;

procedure TWaterBuoyancyPontoonsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Buoyancy: %.2f kN (%d/4 Pontoons) | Pitch: %.1f deg | Roll: %.1f deg',
    [TWaterBuoyancyPontoonSimulator.SeaStateTitle(FLastReport.SeaState),
     FLastReport.TotalBuoyancyForceKn,
     FLastReport.SubmergedPontoonCount,
     FLastReport.HullPitchDeg,
     FLastReport.HullRollDeg]);

  FMemoReport.Lines.Text :=
    TWaterBuoyancyPontoonSimulator.BuildMarkdownReport(FLastReport, FSim);
  FPaintWave.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TWaterBuoyancyPontoonsForm.PaintWaveProfileAndPontoons(Sender: TObject);
var
  C: TCanvas;
  W, H, MidY, I, X0, Y0, X1, Y1, BarW, YCursor: Integer;
  WZ0, WZ1: Single;
  Pt: TPontoonSampleState;
begin
  C := FPaintWave.Canvas;
  W := FPaintWave.Width;
  H := FPaintWave.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, 'Longitudinal Gerstner Wave Cross-Section + Submerged Draft:');

  MidY := 148;
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(22, 28, 38);
  C.Pen.Color := RGBToColor(48, 60, 78);
  C.Rectangle(18, 36, W - 18, 260);

  { Draw Longitudinal Wave Curve Z = -3.2 .. +3.2 }
  C.Pen.Width := 3;
  C.Pen.Color := RGBToColor(68, 198, 252);
  for I := 0 to 63 do
  begin
    WZ0 := -3.2 + (I / 64.0) * 6.4;
    WZ1 := -3.2 + ((I + 1) / 64.0) * 6.4;
    X0 := 22 + Round((I / 64.0) * (W - 44));
    X1 := 22 + Round(((I + 1) / 64.0) * (W - 44));
    Y0 := MidY - Round(FSim.SampleGerstnerHeight(0.0, WZ0) * 95.0);
    Y1 := MidY - Round(FSim.SampleGerstnerHeight(0.0, WZ1) * 95.0);
    C.Line(X0, Y0, X1, Y1);
  end;
  C.Pen.Width := 1;

  { 4 Pontoon Displacement Cards }
  YCursor := 280;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'UBuoyancyComponent 4-Pontoon Archimedes Force Gauges:');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    Pt := FSim.GetPontoon(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 42);
    C.Pen.Color := RGBToColor(58, 138, 214);
    C.Rectangle(18, YCursor, W - 18, YCursor + 66);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 250);
    C.TextOut(28, YCursor + 6, Format('%s | Upward Buoyancy: %.2f kN',
      [Pt.SocketName, Pt.BuoyantForceKn]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 212, 238);
    C.TextOut(28, YCursor + 25, Format('Wave Height: %.2f m | Immersion: %.0f%% (%.2f m)',
      [Pt.WaveHeightM, Pt.SubmergedRatio01 * 100.0, Pt.SubmergedDepthM]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 58);
    BarW := Round(Pt.SubmergedRatio01 * (W - 60));
    C.Brush.Color := RGBToColor(52, 212, 148);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 58);

    Inc(YCursor, 76);
  end;
end;

procedure TWaterBuoyancyPontoonsForm.BtnCalmSwellClick(Sender: TObject);
begin
  FSim.SeaState := wsspCalmHarborSwell;
  RebuildWaterScene;
  RefreshView;
end;

procedure TWaterBuoyancyPontoonsForm.BtnGaleSeaClick(Sender: TObject);
begin
  FSim.SeaState := wsspBeaufort7GaleCrossSea;
  RebuildWaterScene;
  RefreshView;
end;

procedure TWaterBuoyancyPontoonsForm.BtnHeavyCargoClick(Sender: TObject);
begin
  FSim.SeaState := wsspHeavyCargoBallastTrim;
  RebuildWaterScene;
  RefreshView;
end;

procedure TWaterBuoyancyPontoonsForm.BtnStepWavePhaseClick(Sender: TObject);
begin
  FSim.SimTimeSec := FSim.SimTimeSec + 0.8;
  RebuildWaterScene;
  RefreshView;
end;

procedure TWaterBuoyancyPontoonsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

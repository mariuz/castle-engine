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

{ Unreal Engine 5.5 `AudioMotorSim` (`UAudioMotorModelComponent`) &
  `MetaSound` 6-Speed Granular RPM, Downshift Blip & Turbo Synth Studio
  (@link(TAudioMotorSimRpmForm) — Phase 476, 196 UE Studios). }
unit FormAudioMotorSimRpm;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAudioMotorSimRpm;

type
  TAudioMotorSimRpmModifiedCallback = procedure(const UndoComment: String) of object;

  TAudioMotorSimRpmForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAudioMotorSimRpmModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSynth: TAudioMotorSimRpmSynthesizer;
    FLastReport: TAudioMotorSimRpmReport;

    FLblSummary: TLabel;
    FPaintRpm: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildMotorScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSixSpeedRpmSawtooth(Sender: TObject);

    procedure BtnUpshiftTurboClick(Sender: TObject);
    procedure BtnDownshiftBlipClick(Sender: TObject);
    procedure BtnStaticPitchLoopClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAudioMotorSimRpmModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAudioMotorSimRpmForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAudioMotorSimRpmModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSynth := TAudioMotorSimRpmSynthesizer.Create;

  Caption := 'UE 5.5 AudioMotorSim & MetaSound 6-Speed Granular RPM Synth Studio (Phase 476)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildMotorScene;
  RefreshView;
end;

destructor TAudioMotorSimRpmForm.Destroy;
begin
  FreeAndNil(FSynth);
  inherited Destroy;
end;

procedure TAudioMotorSimRpmForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAudioMotorSimRpmForm.BuildUi;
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

  AddBtn('WOT 6-Speed Upshift + 18.4 PSI Turbo', @BtnUpshiftTurboClick);
  AddBtn('4->3 Heel-Toe Rev-Match Blip (+68%)', @BtnDownshiftBlipClick);
  AddBtn('Naive Single-Loop Pitch (-8.2 dB!)', @BtnStaticPitchLoopClick);
  AddBtn('Copy AudioMotorSim Report', @BtnCopyReportClick);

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
    'UE 5.5 AudioMotorSim (UAudioMotorModelComponent) + MetaSound 8-Band Granular RPM & Turbo Wastegate Synth';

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

  FPaintRpm := TPaintBox.Create(Self);
  FPaintRpm.Parent := PnlCenter;
  FPaintRpm.Align := alClient;
  FPaintRpm.OnPaint := @PaintSixSpeedRpmSawtooth;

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

procedure TAudioMotorSimRpmForm.RebuildMotorScene;
begin
  FLastReport := FSynth.SynthesizeMotorAcousticState;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSynth.SpawnDynoExhaustRigInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.95, 1.85, 4.35),
      Vector3(-0.52, -0.32, -0.79).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSynth.SpawnDynoExhaustRigInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Synthesize AudioMotorSim RPM State');
  end;
end;

procedure TAudioMotorSimRpmForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Gear %d @ %.0f RPM | Boost: %.1f PSI | Rev-Blip: %.0f%% | Crackle: %.1f Hz | Formant: %.1f dB',
    [FLastReport.ActiveGear,
     FLastReport.CurrentEngineRpm,
     FLastReport.TurboBoostPsi,
     FLastReport.RevMatchThrottleBlipPct,
     FLastReport.ExhaustOverrunCrackleRateHz,
     FLastReport.FormantArtifactDistortionDb]);

  FMemoReport.Lines.Text := TAudioMotorSimRpmSynthesizer.BuildMarkdownReport(FLastReport, FSynth);
  FPaintRpm.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAudioMotorSimRpmForm.PaintSixSpeedRpmSawtooth(Sender: TObject);
var
  C: TCanvas;
  W, H, I, SegW, X0, X1, YEntry, YRed, RowTop, BarW: Integer;
  G: TMotorGearAcousticStage;
begin
  C := FPaintRpm.Canvas;
  W := FPaintRpm.Width;
  H := FPaintRpm.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, '6-Speed FMotorSimGearCurve Sawtooth RPM Envelope:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 34);
  C.Pen.Color := RGBToColor(52, 64, 78);
  C.Rectangle(16, 38, W - 16, 184);

  SegW := Max(30, (W - 52) div 6);
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(248, 168, 56);
  for I := 0 to 5 do
  begin
    G := FSynth.GetGearStage(I);
    X0 := 26 + I * SegW;
    X1 := X0 + SegW - 4;
    YEntry := 174 - Round((G.EntryRpm / 9000.0) * 124);
    YRed := 174 - Round((G.RedlineRpm / 9000.0) * 124);
    C.Line(X0, YEntry, X1, YRed);
    if I < 5 then
      C.Line(X1, YRed, X1 + 4, 174 - Round((FSynth.GetGearStage(I + 1).EntryRpm / 9000.0) * 124));
  end;
  C.Pen.Width := 1;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 198, 'MetaSound 8-Band Granular Crossfade & Boost per Gear:');

  for I := 0 to 5 do
  begin
    G := FSynth.GetGearStage(I);
    RowTop := 224 + I * 70;
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if G.GearIndex = FLastReport.ActiveGear then
      C.Pen.Color := RGBToColor(96, 222, 152)
    else
      C.Pen.Color := RGBToColor(52, 64, 78);
    C.Rectangle(16, RowTop, W - 16, RowTop + 60);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(24, RowTop + 6, Format('Gear %d (Ratio %.2f:1)  [%.0f -> %.0f RPM]',
      [G.GearIndex, G.GearRatio, G.EntryRpm, G.RedlineRpm]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(24, RowTop + 25, Format('Turbo Spool: %.1f PSI | Granular Seam: %.2f dB',
      [G.BoostPsi, G.GranularBlendCrossfadeDb]));

    BarW := Round(EnsureRange(G.BoostPsi / 20.0, 0.10, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(78, 192, 242);
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 45, 24 + BarW, RowTop + 53);
    C.Pen.Style := psSolid;
  end;
end;

procedure TAudioMotorSimRpmForm.BtnUpshiftTurboClick(Sender: TObject);
begin
  FSynth.Profile := amdFullThrottleUpshiftTurbo;
  RebuildMotorScene;
  RefreshView;
end;

procedure TAudioMotorSimRpmForm.BtnDownshiftBlipClick(Sender: TObject);
begin
  FSynth.Profile := amdHeelToeDownshiftRevBlip;
  RebuildMotorScene;
  RefreshView;
end;

procedure TAudioMotorSimRpmForm.BtnStaticPitchLoopClick(Sender: TObject);
begin
  FSynth.Profile := amdStaticPitchShiftLoopBaseline;
  RebuildMotorScene;
  RefreshView;
end;

procedure TAudioMotorSimRpmForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `Audio Insights` Voice Profiler & `Audio Modulation`
  (`USoundControlBusMix`) Matrix Studio (@link(TAudioInsightsModulationForm) —
  Phase 444). }
unit FormAudioInsightsModulation;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAudioInsightsModulation;

type
  TAudioInsightsModulationModifiedCallback = procedure(const UndoComment: String) of object;

  TAudioInsightsModulationForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAudioInsightsModulationModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TAudioInsightsModulationEvaluator;
    FLastReport: TAudioInsightsModulationReport;

    FLblSummary: TLabel;
    FPaintMod: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildAudioScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintControlBusesAndVoices(Sender: TObject);

    procedure BtnCycleMixClick(Sender: TObject);
    procedure BtnCycleVoiceCapClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAudioInsightsModulationModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAudioInsightsModulationForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAudioInsightsModulationModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TAudioInsightsModulationEvaluator.Create;

  Caption := 'UE 5.5 Audio Insights & Audio Modulation ControlBus Matrix Studio (Phase 444)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildAudioScene;
  RefreshView;
end;

destructor TAudioInsightsModulationForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TAudioInsightsModulationForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAudioInsightsModulationForm.BuildUi;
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

  AddBtn('Cycle ControlBusMix Snapshot', @BtnCycleMixClick);
  AddBtn('Cycle Physical Voice Cap (3/5/7)', @BtnCycleVoiceCapClick);
  AddBtn('Copy Audio Insights Report', @BtnCopyReportClick);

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
    'UE 5.5 Audio Insights + Audio Modulation (USoundControlBusMix) — Multiplicative Bus Matrix + Voice Virtualization';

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

  FPaintMod := TPaintBox.Create(Self);
  FPaintMod.Parent := PnlCenter;
  FPaintMod.Align := alClient;
  FPaintMod.OnPaint := @PaintControlBusesAndVoices;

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

procedure TAudioInsightsModulationForm.RebuildAudioScene;
begin
  FLastReport := FEval.EvaluateAudioInsightsFrame;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnAudioEmitterStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.65, 5.20),
      Vector3(0.0, -0.56, -0.83).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnAudioEmitterStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Modulate Audio Insights ControlBuses');
  end;
end;

procedure TAudioInsightsModulationForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Voices: %d Phys / %d Virt | LPF: %.0f Hz | Loudness: %.1f LUFS (%.1f dBTP)',
    [FLastReport.PhysicalRenderedVoices,
     FLastReport.VirtualizedLoopVoices,
     FLastReport.FinalMasterLpfCutoffHz,
     FLastReport.IntegratedLoudnessLufs,
     FLastReport.TruePeakDbTP]);

  FMemoReport.Lines.Text :=
    TAudioInsightsModulationEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintMod.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAudioInsightsModulationForm.PaintControlBusesAndVoices(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  B: TSoundControlBusStage;
  V: TAudioInsightsVoiceSlot;
begin
  C := FPaintMod.Canvas;
  W := FPaintMod.Width;
  H := FPaintMod.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'USoundControlBus Multiplicative Modulation Matrix (0..1 Norm):');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    B := FEval.GetControlBus(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 42);
    C.Pen.Color := RGBToColor(58, 152, 232);
    C.Rectangle(18, YCursor, W - 18, YCursor + 68);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  ->  %s', [B.BusName, B.DisplayEngineeringValue]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(192, 208, 230);
    C.TextOut(28, YCursor + 24, Format('MixStage: %.2f  x  LFO/Env: %.2f  =  FinalNorm: %.3f',
      [B.MixStageValue, B.LfoOrEnvValue, B.FinalNormalized]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 58);
    BarW := Round(EnsureRange(B.FinalNormalized, 0.03, 1.0) * (W - 60));
    C.Brush.Color := RGBToColor(64, 218, 148);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 58);

    Inc(YCursor, 76);
  end;

  Inc(YCursor, 8);
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'Audio Insights Active Physical vs Virtualized Voices:');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 7 do
  begin
    if YCursor > H - 20 then Break;
    V := FEval.GetVoiceSlot(I);
    if V.IsVirtualizedSilentLoop then
      C.Font.Color := RGBToColor(186, 142, 246)
    else
      C.Font.Color := RGBToColor(112, 234, 168);
    C.TextOut(18, YCursor, Format('%-31s | %5.1fm | %6.1fdB | %s',
      [V.SoundAssetName, V.DistanceM, V.VolumeDb,
       BoolToStr(V.IsVirtualizedSilentLoop, 'VIRTUAL', 'PHYSICAL')]));
    Inc(YCursor, 22);
  end;
end;

procedure TAudioInsightsModulationForm.BtnCycleMixClick(Sender: TObject);
begin
  case FEval.ActiveMix of
    ammpCombatConcussionShellshock: FEval.ActiveMix := ammpUnderwaterSubmersionMuffle;
    ammpUnderwaterSubmersionMuffle: FEval.ActiveMix := ammpExplorationClearDynamicMix;
    ammpExplorationClearDynamicMix: FEval.ActiveMix := ammpCombatConcussionShellshock;
  end;
  RebuildAudioScene;
  RefreshView;
end;

procedure TAudioInsightsModulationForm.BtnCycleVoiceCapClick(Sender: TObject);
begin
  if FEval.MaxPhysicalVoiceCap <= 3 then
    FEval.MaxPhysicalVoiceCap := 5
  else if FEval.MaxPhysicalVoiceCap <= 5 then
    FEval.MaxPhysicalVoiceCap := 7
  else
    FEval.MaxPhysicalVoiceCap := 3;
  RebuildAudioScene;
  RefreshView;
end;

procedure TAudioInsightsModulationForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

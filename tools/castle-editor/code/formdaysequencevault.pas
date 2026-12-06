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

{ Unreal Engine 5.5 `Day Sequence` (`ADaySequenceActor`), Spatial Priority
  `UDaySequenceModifierComponent` Volumes & `CelestialVault` Star/Lunar Studio
  (@link(TDaySequenceVaultForm) — Phase 461, 181 UE Studios). }
unit FormDaySequenceVault;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolDaySequenceVault;

type
  TDaySequenceVaultModifiedCallback = procedure(const UndoComment: String) of object;

  TDaySequenceVaultForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TDaySequenceVaultModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FVault: TDaySequenceCelestialVault;
    FLastReport: TDaySequenceVaultReport;

    FLblSummary: TLabel;
    FPaintVault: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildVaultScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintVaultStack(Sender: TObject);

    procedure BtnMidnightVaultClick(Sender: TObject);
    procedure BtnSwampDuskOverrideClick(Sender: TObject);
    procedure BtnSolarShrineGoldenClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TDaySequenceVaultModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TDaySequenceVaultForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TDaySequenceVaultModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FVault := TDaySequenceCelestialVault.Create;

  Caption := 'UE 5.5 Day Sequence & CelestialVault Ephemeris Studio (ADaySequenceActor — Phase 461)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildVaultScene;
  RefreshView;
end;

destructor TDaySequenceVaultForm.Destroy;
begin
  FreeAndNil(FVault);
  inherited Destroy;
end;

procedure TDaySequenceVaultForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TDaySequenceVaultForm.BuildUi;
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

  AddBtn('CelestialVault Midnight (1420 Stars)', @BtnMidnightVaultClick);
  AddBtn('Swamp Dusk Modifier (Prio 80)', @BtnSwampDuskOverrideClick);
  AddBtn('Solar Shrine Golden Hour (Prio 100)', @BtnSolarShrineGoldenClick);
  AddBtn('Copy DaySequence Report', @BtnCopyReportClick);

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
    'UE 5.5 Day Sequence + CelestialVault — Spatial UDaySequenceModifierComponent Volumes + HIP Star Dome';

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

  FPaintVault := TPaintBox.Create(Self);
  FPaintVault.Parent := PnlCenter;
  FPaintVault.Align := alClient;
  FPaintVault.OnPaint := @PaintVaultStack;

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

procedure TDaySequenceVaultForm.RebuildVaultScene;
begin
  FLastReport := FVault.EvaluateVault;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FVault.SpawnCelestialDomeInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.65, 2.25, 5.10),
      Vector3(-0.12, -0.24, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FVault.SpawnCelestialDomeInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Day Sequence CelestialVault');
  end;
end;

procedure TDaySequenceVaultForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Solar Time: %.2fh (Alt %.1f deg) | Sun: %.2f lx | Stars: %d | Dominant: %s',
    [FLastReport.EvaluatedSolarHour,
     FLastReport.SolarAltitudeDeg,
     FLastReport.DirectionalSunLux,
     FLastReport.VisibleCatalogStars,
     FLastReport.DominantModifierName]);

  FMemoReport.Lines.Text :=
    TDaySequenceCelestialVault.BuildMarkdownReport(FLastReport, FVault);
  FPaintVault.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TDaySequenceVaultForm.PaintVaultStack(Sender: TObject);
var
  C: TCanvas;
  W, H, I, SX, SY, BarW, YCursor: Integer;
  M: TDaySequenceModifierEntry;
begin
  C := FPaintVault.Canvas;
  W := FPaintVault.Width;
  H := FPaintVault.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'CelestialVault Sky Almanac & Diurnal Curve Preview:');
  Inc(YCursor, 24);

  { Sky dome strip }
  C.Brush.Style := bsSolid;
  if FVault.Scenario = dssOverworldMidnightVault then
    C.Brush.Color := RGBToColor(14, 22, 42)
  else if FVault.Scenario = dssSwampModifierDuskBlend then
    C.Brush.Color := RGBToColor(58, 34, 44)
  else
    C.Brush.Color := RGBToColor(68, 52, 26);
  C.Pen.Color := RGBToColor(78, 128, 196);
  C.Rectangle(18, YCursor, W - 18, YCursor + 128);

  for I := 0 to 35 do
  begin
    SX := 32 + ((I * 73) mod Max(1, W - 64));
    SY := YCursor + 14 + ((I * 37) mod 96);
    if FLastReport.VisibleCatalogStars > 0 then
    begin
      C.Brush.Color := RGBToColor(210, 232, 255);
      C.FillRect(SX, SY, SX + 3, SY + 3);
    end;
  end;

  C.Brush.Style := bsClear;
  C.Font.Size := 8;
  C.Font.Color := RGBToColor(232, 240, 252);
  C.TextOut(28, YCursor + 102, Format('Ephemeris: %.2fh  |  Visible HIP Stars: %d  |  Moon Illum: %.1f%%',
    [FLastReport.EvaluatedSolarHour, FLastReport.VisibleCatalogStars, FLastReport.LunarPhaseIllumPct]));
  Inc(YCursor, 146);

  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(110, 224, 162);
  C.TextOut(18, YCursor, 'UDaySequenceModifierComponent Priority Volume Stack:');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    M := FVault.GetModifier(I);
    C.Brush.Style := bsSolid;
    if M.BlendWeight > 0.5 then
    begin
      C.Brush.Color := RGBToColor(24, 42, 34);
      C.Pen.Color := RGBToColor(68, 222, 152);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 30, 40);
      C.Pen.Color := RGBToColor(58, 134, 198);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 94);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  [Prio %d]', [M.VolumeName, M.PriorityOrder]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 212, 236);
    C.TextOut(28, YCursor + 28, Format('Target Curve Time: %.2fh  |  Fog Multiplier: %.2fx',
      [M.TargetTimeHours, M.FogDensityScale]));
    C.TextOut(28, YCursor + 46, Format('Directional Sun Cap: %.2f lx  |  Blend Weight: %.2f',
      [M.SunLuxCap, M.BlendWeight]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 70, W - 32, YCursor + 82);
    BarW := Round(EnsureRange(M.BlendWeight, 0.04, 1.0) * (W - 60));
    if M.BlendWeight > 0.5 then
      C.Brush.Color := RGBToColor(64, 218, 148)
    else
      C.Brush.Color := RGBToColor(68, 162, 232);
    C.FillRect(28, YCursor + 70, 28 + BarW, YCursor + 82);

    Inc(YCursor, 104);
  end;
end;

procedure TDaySequenceVaultForm.BtnMidnightVaultClick(Sender: TObject);
begin
  FVault.Scenario := dssOverworldMidnightVault;
  RebuildVaultScene;
  RefreshView;
end;

procedure TDaySequenceVaultForm.BtnSwampDuskOverrideClick(Sender: TObject);
begin
  FVault.Scenario := dssSwampModifierDuskBlend;
  RebuildVaultScene;
  RefreshView;
end;

procedure TDaySequenceVaultForm.BtnSolarShrineGoldenClick(Sender: TObject);
begin
  FVault.Scenario := dssSolarShrineGoldenHour;
  RebuildVaultScene;
  RefreshView;
end;

procedure TDaySequenceVaultForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

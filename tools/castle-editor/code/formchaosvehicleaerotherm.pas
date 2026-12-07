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

{ Unreal Engine 5.5 `Chaos Vehicles` Aerofoil Downforce, `DRS` Stall Flap,
  Slipstream Draft & 3-Layer Tire Thermal Studio
  (@link(TChaosVehicleAeroThermForm) — Phase 489, 209 UE Studios). }
unit FormChaosVehicleAeroTherm;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosVehicleAeroTherm;

type
  TChaosVehicleAeroThermModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosVehicleAeroThermForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosVehicleAeroThermModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEvaluator: TChaosVehicleAeroThermalEvaluator;
    FLastReport: TVehicleAeroThermalReport;

    FLblSummary: TLabel;
    FPaintAero: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildAeroScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintAeroThermalTelemetry(Sender: TObject);

    procedure BtnHighDownforceClick(Sender: TObject);
    procedure BtnDrsSlipstreamClick(Sender: TObject);
    procedure BtnBlisteredTiresClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosVehicleAeroThermModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosVehicleAeroThermForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosVehicleAeroThermModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEvaluator := TChaosVehicleAeroThermalEvaluator.Create;

  Caption := 'UE 5.5 Chaos Vehicles Aerofoil Downforce, DRS & Tire Thermal Studio (Phase 489 — 209 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildAeroScene;
  RefreshView;
end;

destructor TChaosVehicleAeroThermForm.Destroy;
begin
  FreeAndNil(FEvaluator);
  inherited Destroy;
end;

procedure TChaosVehicleAeroThermForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosVehicleAeroThermForm.BuildUi;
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

  AddBtn('High Downforce + 94 C Window (3.42 G)', @BtnHighDownforceClick);
  AddBtn('DRS Flap + Slipstream (338 km/h)', @BtnDrsSlipstreamClick);
  AddBtn('138 C Blistered Tires + Aero Stall', @BtnBlisteredTiresClick);
  AddBtn('Copy Aero & Thermal Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Vehicles (FVehicleAerofoilConfig) — Splitter/Diffuser Downforce, DRS & 3-Layer Tire Thermals';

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

  FPaintAero := TPaintBox.Create(Self);
  FPaintAero.Parent := PnlCenter;
  FPaintAero.Align := alClient;
  FPaintAero.OnPaint := @PaintAeroThermalTelemetry;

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

procedure TChaosVehicleAeroThermForm.RebuildAeroScene;
begin
  FLastReport := FEvaluator.EvaluateAeroThermals;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEvaluator.SpawnAeroTunnelCarInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(-3.35, 1.55, 3.65),
      Vector3(0.64, -0.34, -0.68).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEvaluator.SpawnAeroTunnelCarInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Chaos Vehicle Aero & Tire Thermals');
  end;
end;

procedure TChaosVehicleAeroThermForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Speed: %.0f km/h | Downforce: %.0f N | Drag: %.0f N | Peak Lateral: %.2f G | Tires: %s',
    [FLastReport.SpeedKmh,
     FLastReport.TotalDownforceNewtons,
     FLastReport.TotalAeroDragNewtons,
     FLastReport.PeakCorneringLateralG,
     BoolToStr(FLastReport.OptimalThermalGripWindow, '85..105 C OPTIMAL', '138 C BLISTERED!')]);

  FMemoReport.Lines.Text := TChaosVehicleAeroThermalEvaluator.BuildMarkdownReport(FLastReport, FEvaluator);
  FPaintAero.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosVehicleAeroThermForm.PaintAeroThermalTelemetry(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TVehicleAeroSurfaceMetric;
begin
  C := FPaintAero.Canvas;
  W := FPaintAero.Width;
  H := FPaintAero.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FVehicleAerofoilConfig & 3-Layer Tire Telemetry:');

  for I := 0 to 4 do
  begin
    S := FEvaluator.GetSurfaceMetric(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not FLastReport.OptimalThermalGripWindow then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [Grip %.2fx]', [S.SurfaceName, S.LateralGripMultiplier]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Aero Downforce: %.0f N  |  Drag Load: %.0f N',
      [S.DownforceNewtons, S.DragNewtons]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Core/Carcass/Surface Tire Temp: %.1f C', [S.TireSurfaceTempC]));

    BarW := Round(EnsureRange(S.DownforceNewtons / 4300.0, 0.14, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not FLastReport.OptimalThermalGripWindow then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TChaosVehicleAeroThermForm.BtnHighDownforceClick(Sender: TObject);
begin
  FEvaluator.Mode := vatActiveAeroHighDownforceWindow;
  RebuildAeroScene;
  RefreshView;
end;

procedure TChaosVehicleAeroThermForm.BtnDrsSlipstreamClick(Sender: TObject);
begin
  FEvaluator.Mode := vatDrsSlipstreamStraightaway;
  RebuildAeroScene;
  RefreshView;
end;

procedure TChaosVehicleAeroThermForm.BtnBlisteredTiresClick(Sender: TObject);
begin
  FEvaluator.Mode := vatOverheatedBlisteredTiresZeroAero;
  RebuildAeroScene;
  RefreshView;
end;

procedure TChaosVehicleAeroThermForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

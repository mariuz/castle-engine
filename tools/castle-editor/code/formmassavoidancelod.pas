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

{ Unreal Engine 5.5 `MassAvoidance` Predictive `TTC` Steering Forces & 4-Bucket
  `MassLOD` Collector Studio (@link(TMassAvoidanceLodForm) — Phase 437). }
unit FormMassAvoidanceLod;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMassAvoidanceLod;

type
  TMassAvoidanceLodModifiedCallback = procedure(const UndoComment: String) of object;

  TMassAvoidanceLodForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMassAvoidanceLodModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TMassAvoidanceLodEvaluator;
    FLastReport: TMassAvoidanceLodReport;

    FLblSummary: TLabel;
    FPaintAvoid: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildAvoidanceScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintAvoidanceVectorsAndLodRings(Sender: TObject);

    procedure BtnCycleScenarioClick(Sender: TObject);
    procedure BtnPanViewerClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMassAvoidanceLodModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMassAvoidanceLodForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMassAvoidanceLodModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TMassAvoidanceLodEvaluator.Create;

  Caption := 'UE 5.5 MassAvoidance Predictive TTC Steering & 4-Bucket MassLOD Studio (Phase 437)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildAvoidanceScene;
  RefreshView;
end;

destructor TMassAvoidanceLodForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TMassAvoidanceLodForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMassAvoidanceLodForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 205;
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

  AddBtn('Cycle Crowd Scenario', @BtnCycleScenarioClick);
  AddBtn('Shift MassLOD Viewer Origin', @BtnPanViewerClick);
  AddBtn('Copy MassAvoidance Report', @BtnCopyReportClick);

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
    'UE 5.5 MassAvoidance + MassSimulationLOD (UMassMovingAvoidanceProcessor) — Predictive TTC Forces + 60/20/5/0Hz Buckets';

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

  FPaintAvoid := TPaintBox.Create(Self);
  FPaintAvoid.Parent := PnlCenter;
  FPaintAvoid.Align := alClient;
  FPaintAvoid.OnPaint := @PaintAvoidanceVectorsAndLodRings;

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

procedure TMassAvoidanceLodForm.RebuildAvoidanceScene;
begin
  FLastReport := FEval.EvaluateAvoidanceAndLod;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnMassAvoidanceInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 4.15, 4.85),
      Vector3(0.0, -0.64, -0.77).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnMassAvoidanceInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate MassAvoidance & MassLOD');
  end;
end;

procedure TMassAvoidanceLodForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Overlaps: %d | LOD [H:%d M:%d L:%d Off:%d] | CPU Saved: %.1f%% | Mean Force: %.1f N',
    [FLastReport.CapsuleOverlapCount,
     FLastReport.HighLodCount,
     FLastReport.MediumLodCount,
     FLastReport.LowLodCount,
     FLastReport.OffLodCount,
     FLastReport.LodTickCpuSavedPct,
     FLastReport.MeanSteeringForceN]);

  FMemoReport.Lines.Text :=
    TMassAvoidanceLodEvaluator.BuildMarkdownReport(FLastReport);
  FPaintAvoid.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMassAvoidanceLodForm.PaintAvoidanceVectorsAndLodRings(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, I, PX, PY, VX, VY, R1, R2, R3, YCursor: Integer;
  ScalePx: Single;
  Pil: TVector2;
  Ag: TMassAvoidanceAgent;
begin
  C := FPaintAvoid.Canvas;
  W := FPaintAvoid.Width;
  H := FPaintAvoid.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  CX := W div 2;
  CY := 230;
  ScalePx := 64.0;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '2D MassAvoidance TTC Vectors + MassSimulationLOD Rings:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(CX - 210, CY - 185, CX + 210, CY + 185);

  C.ClipRect := Rect(CX - 209, CY - 184, CX + 209, CY + 184);
  C.Clipping := True;

  { Draw MassLOD Concentric Rings around Viewer }
  VX := CX + Round(FEval.ViewerPosXZ.X * ScalePx);
  VY := CY + Round(FEval.ViewerPosXZ.Y * ScalePx);
  R1 := Round(1.55 * ScalePx);
  R2 := Round(2.75 * ScalePx);
  R3 := Round(3.75 * ScalePx);
  C.Brush.Style := bsClear;
  C.Pen.Color := RGBToColor(58, 198, 122);
  C.Ellipse(VX - R1, VY - R1, VX + R1, VY + R1);
  C.Pen.Color := RGBToColor(62, 162, 238);
  C.Ellipse(VX - R2, VY - R2, VX + R2, VY + R2);
  C.Pen.Color := RGBToColor(218, 168, 54);
  C.Ellipse(VX - R3, VY - R3, VX + R3, VY + R3);

  { Draw 4 Standing Pillars }
  for I := 0 to 3 do
  begin
    Pil := FEval.GetPillarXZ(I);
    PX := CX + Round(Pil.X * ScalePx);
    PY := CY + Round(Pil.Y * ScalePx);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(92, 102, 118);
    C.Pen.Color := RGBToColor(210, 220, 234);
    C.Ellipse(PX - 18, PY - 18, PX + 18, PY + 18);
  end;

  { Draw 32 Agents + Velocity Vectors }
  for I := 0 to 31 do
  begin
    Ag := FEval.GetAgent(I);
    PX := CX + Round(Ag.WorldPos.X * ScalePx);
    PY := CY + Round(Ag.WorldPos.Z * ScalePx);

    C.Pen.Color := RGBToColor(238, 242, 250);
    C.Line(PX, PY,
      PX + Round(Ag.DesiredVel.X * 12.0),
      PY + Round(Ag.DesiredVel.Z * 12.0));

    C.Brush.Style := bsSolid;
    case Ag.LodBucket of
      mslbHigh60Hz:   C.Brush.Color := RGBToColor(58, 224, 138);
      mslbMedium20Hz: C.Brush.Color := RGBToColor(64, 184, 248);
      mslbLow5Hz:     C.Brush.Color := RGBToColor(246, 188, 58);
      mslbOffCulled:  C.Brush.Color := RGBToColor(124, 96, 134);
    end;
    C.Ellipse(PX - 6, PY - 6, PX + 6, PY + 6);
  end;
  C.Clipping := False;

  YCursor := CY + 202;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'UMassSimulationLODProcessor Bucket Distribution:');
  Inc(YCursor, 26);

  C.Font.Style := [];
  C.Font.Color := RGBToColor(224, 232, 244);
  C.TextOut(18, YCursor, Format(
    'High (60Hz): %2d entities  |  Medium (20Hz): %2d entities',
    [FLastReport.HighLodCount, FLastReport.MediumLodCount]));
  Inc(YCursor, 24);
  C.TextOut(18, YCursor, Format(
    'Low  ( 5Hz): %2d entities  |  Off    ( 0Hz): %2d entities  ->  %.1f%% CPU Saved',
    [FLastReport.LowLodCount, FLastReport.OffLodCount, FLastReport.LodTickCpuSavedPct]));
end;

procedure TMassAvoidanceLodForm.BtnCycleScenarioClick(Sender: TObject);
begin
  case FEval.Scenario of
    mcspCounterFlowCorridor32: FEval.Scenario := mcspFourWayConcourseCross;
    mcspFourWayConcourseCross: FEval.Scenario := mcspDensePillarBottleneck;
    mcspDensePillarBottleneck: FEval.Scenario := mcspCounterFlowCorridor32;
  end;
  RebuildAvoidanceScene;
  RefreshView;
end;

procedure TMassAvoidanceLodForm.BtnPanViewerClick(Sender: TObject);
begin
  FEval.ViewerPosXZ := Vector2(-FEval.ViewerPosXZ.X * 0.85 + 0.35, -FEval.ViewerPosXZ.Y);
  RebuildAvoidanceScene;
  RefreshView;
end;

procedure TMassAvoidanceLodForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

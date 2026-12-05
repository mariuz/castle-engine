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

{ Unreal Engine 5.5 `nDisplay` Curved LED Volume, Inner Frustum & OCIO Virtual
  Production Studio (@link(TNDisplayIcvfxForm) — `ADisplayClusterRootActor`
  Parity, Phase 426). }
unit FormNDisplayIcvfx;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNDisplayIcvfx;

type
  TNDisplayIcvfxModifiedCallback = procedure(const UndoComment: String) of object;

  TNDisplayIcvfxForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNDisplayIcvfxModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FConfig: TNDisplayIcvfxConfigurator;
    FLastReport: TNDisplayIcvfxReport;

    FLblSummary: TLabel;
    FPaintStage: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildStage;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintTopDownLedArcAndClusterNodes(Sender: TObject);

    procedure BtnPanCameraClick(Sender: TObject);
    procedure BtnToggleChromakeyClick(Sender: TObject);
    procedure BtnOcioPqClick(Sender: TObject);
    procedure BtnOcioRec709Click(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNDisplayIcvfxModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNDisplayIcvfxForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNDisplayIcvfxModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FConfig := TNDisplayIcvfxConfigurator.Create;

  Caption := 'UE 5.5 nDisplay Curved LED Volume, Inner Frustum & OCIO Virtual Production Studio (Phase 426)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildStage;
  RefreshView;
end;

destructor TNDisplayIcvfxForm.Destroy;
begin
  FreeAndNil(FConfig);
  inherited Destroy;
end;

procedure TNDisplayIcvfxForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNDisplayIcvfxForm.BuildUi;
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

  AddBtn('Pan Tracked Camera', @BtnPanCameraClick);
  AddBtn('Toggle Green Chromakey', @BtnToggleChromakeyClick);
  AddBtn('OCIO PQ ST.2084 HDR', @BtnOcioPqClick);
  AddBtn('OCIO Rec.709 Monitor', @BtnOcioRec709Click);
  AddBtn('Copy nDisplay Report', @BtnCopyReportClick);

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
    'UE 5.5 nDisplay + ICVFX Stage (ADisplayClusterRootActor) — 250-deg Curved LED Wall, Off-Axis Inner Frustum + OCIO 1500-nit HDR';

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

  FPaintStage := TPaintBox.Create(Self);
  FPaintStage.Parent := PnlCenter;
  FPaintStage.Align := alClient;
  FPaintStage.OnPaint := @PaintTopDownLedArcAndClusterNodes;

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

procedure TNDisplayIcvfxForm.RebuildStage;
begin
  FLastReport := FConfig.EvaluateIcvfxStage;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FConfig.SpawnIcvfxVolumeInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.2, 3.6, 4.9),
      Vector3(-0.04, -0.52, -0.85).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FConfig.SpawnIcvfxVolumeInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Configure nDisplay ICVFX Stage');
  end;
end;

procedure TNDisplayIcvfxForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Inner Frustum: %d/%d Cabinets (Yaw %.0f deg) | Genlock 24Hz Drift: %.1f us | Peak: %.0f nits',
    [TNDisplayIcvfxConfigurator.OcioTitle(FLastReport.OcioTransform),
     FLastReport.InnerFrustumCabinetCount,
     FLastReport.TotalLedCabinetCount,
     FLastReport.CameraTrackYawDeg,
     FLastReport.MaxGenlockDriftMicroseconds,
     FLastReport.PeakWallLuminanceNits]);

  FMemoReport.Lines.Text :=
    TNDisplayIcvfxConfigurator.BuildMarkdownReport(FLastReport, FConfig);
  FPaintStage.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNDisplayIcvfxForm.PaintTopDownLedArcAndClusterNodes(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, RadPx, I, PX, PY, CamX, CamY, Lx, Ly, Rx, Ry, YCursor: Integer;
  YawDeg, Rad, HalfCone: Single;
  N: TNDisplayClusterNodeStatus;
begin
  C := FPaintStage.Canvas;
  W := FPaintStage.Width;
  H := FPaintStage.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'Top-Down Curved LED Volume & Off-Axis Inner Frustum Projection:');

  CX := W div 2;
  CY := 196;
  RadPx := 135;
  HalfCone := 28.0 + FLastReport.InnerFrustumOverscanPercent * 0.65;

  { Draw 18 LED Cabinet Columns along 250-deg Arc }
  for I := 0 to 17 do
  begin
    YawDeg := -125.0 + (I / 17.0) * 250.0;
    Rad := DegToRad(YawDeg);
    PX := CX + Round(Sin(Rad) * RadPx);
    PY := CY - Round(Cos(Rad) * RadPx);

    C.Brush.Style := bsSolid;
    if Abs(YawDeg - FLastReport.CameraTrackYawDeg) <= HalfCone then
    begin
      if FLastReport.ChromakeyModeEnabled then
        C.Brush.Color := RGBToColor(42, 232, 82)
      else
        C.Brush.Color := RGBToColor(250, 158, 56);
    end else
      C.Brush.Color := RGBToColor(54, 118, 218);
    C.FillRect(PX - 7, PY - 7, PX + 7, PY + 7);
  end;

  { Tracked Camera & Inner Frustum Wedge Rays }
  CamX := CX;
  CamY := CY + 62;
  Rad := DegToRad(FLastReport.CameraTrackYawDeg - HalfCone);
  Lx := CX + Round(Sin(Rad) * RadPx);
  Ly := CY - Round(Cos(Rad) * RadPx);
  Rad := DegToRad(FLastReport.CameraTrackYawDeg + HalfCone);
  Rx := CX + Round(Sin(Rad) * RadPx);
  Ry := CY - Round(Cos(Rad) * RadPx);

  C.Pen.Color := RGBToColor(92, 242, 158);
  C.Pen.Width := 2;
  C.MoveTo(CamX, CamY); C.LineTo(Lx, Ly);
  C.MoveTo(CamX, CamY); C.LineTo(Rx, Ry);
  C.Pen.Width := 1;
  C.Brush.Color := RGBToColor(252, 212, 58);
  C.Ellipse(CamX - 9, CamY - 9, CamX + 9, CamY + 9);

  { 4-Node Genlock Cluster Status Cards }
  YCursor := 358;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'nDisplay Multi-GPU Cluster Nodes (Genlock 24.000 Hz Sync):');
  Inc(YCursor, 24);

  for I := 0 to 3 do
  begin
    N := FConfig.GetClusterNode(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 38);
    C.Pen.Color := RGBToColor(62, 186, 134);
    C.Rectangle(18, YCursor, W - 18, YCursor + 58);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 248);
    C.TextOut(26, YCursor + 6, Format('%s — %s', [N.NodeId, N.ViewportSliceLabel]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(168, 224, 194);
    C.TextOut(26, YCursor + 28, Format('%s | GPU Frame: %.1f ms | Genlock Drift: %.1f us [LOCKED]',
      [N.ResolutionStr, N.FrameTimeMs, N.PhaseDriftUs]));
    Inc(YCursor, 66);
  end;
end;

procedure TNDisplayIcvfxForm.BtnPanCameraClick(Sender: TObject);
begin
  if FConfig.CameraTrackYawDeg >= 55.0 then
    FConfig.CameraTrackYawDeg := -55.0
  else
    FConfig.CameraTrackYawDeg := FConfig.CameraTrackYawDeg + 28.0;
  RebuildStage;
  RefreshView;
end;

procedure TNDisplayIcvfxForm.BtnToggleChromakeyClick(Sender: TObject);
begin
  FConfig.ChromakeyEnabled := not FConfig.ChromakeyEnabled;
  RebuildStage;
  RefreshView;
end;

procedure TNDisplayIcvfxForm.BtnOcioPqClick(Sender: TObject);
begin
  FConfig.OcioTransform := iocsAcesCgToPqSt2084;
  RebuildStage;
  RefreshView;
end;

procedure TNDisplayIcvfxForm.BtnOcioRec709Click(Sender: TObject);
begin
  FConfig.OcioTransform := iocsAcesCgToRec709Sdr;
  RebuildStage;
  RefreshView;
end;

procedure TNDisplayIcvfxForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `Chaos Modular Vehicle` & `UClusterUnionComponent` Live
  Weld/Detach Mass-Inertia Sim Studio (@link(TChaosModularVehicleForm) —
  Phase 434). }
unit FormChaosModularVehicle;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosModularVehicle;

type
  TChaosModularVehicleModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosModularVehicleForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosModularVehicleModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSim: TChaosModularVehicleSimulator;
    FLastReport: TChaosModularClusterReport;

    FLblSummary: TLabel;
    FPaintCluster: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildClusterScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintClusterBlueprintAndCom(Sender: TObject);

    procedure BtnFull8RigClick(Sender: TObject);
    procedure BtnPortDetachClick(Sender: TObject);
    procedure BtnJetScoutClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosModularVehicleModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosModularVehicleForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosModularVehicleModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSim := TChaosModularVehicleSimulator.Create;

  Caption := 'UE 5.5 Chaos Modular Vehicle & UClusterUnionComponent Mass-Inertia Studio (Phase 434)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildClusterScene;
  RefreshView;
end;

destructor TChaosModularVehicleForm.Destroy;
begin
  FreeAndNil(FSim);
  inherited Destroy;
end;

procedure TChaosModularVehicleForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosModularVehicleForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 195;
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

  AddBtn('Full 8-Module Union', @BtnFull8RigClick);
  AddBtn('Break Port Booster + Wheel', @BtnPortDetachClick);
  AddBtn('Lightweight Jet Scout', @BtnJetScoutClick);
  AddBtn('Copy Cluster Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Modular Vehicle + UClusterUnionComponent — Constructible Weld/Detach, Steiner Inertia + Thruster Yaw';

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

  FPaintCluster := TPaintBox.Create(Self);
  FPaintCluster.Parent := PnlCenter;
  FPaintCluster.Align := alClient;
  FPaintCluster.OnPaint := @PaintClusterBlueprintAndCom;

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

procedure TChaosModularVehicleForm.RebuildClusterScene;
begin
  FLastReport := FSim.EvaluateClusterUnion;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSim.SpawnModularClusterInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.45, 2.55, 3.65),
      Vector3(-0.52, -0.44, -0.73).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSim.SpawnModularClusterInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Simulate Chaos Modular Vehicle ClusterUnion');
  end;
end;

procedure TChaosModularVehicleForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Welded: %d/8 | Mass: %.0f kg | CoM.X: %.3f m | T/W: %.2f | Yaw Torque: %.0f Nm',
    [TChaosModularVehicleSimulator.PresetTitle(FLastReport.ActivePreset),
     FLastReport.AttachedModuleCount,
     FLastReport.TotalClusterMassKg,
     FLastReport.CompositeCenterOfMass.X,
     FLastReport.ThrustToWeightRatio,
     FLastReport.AsymmetricYawTorqueNm]);

  FMemoReport.Lines.Text :=
    TChaosModularVehicleSimulator.BuildMarkdownReport(FLastReport, FSim);
  FPaintCluster.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosModularVehicleForm.PaintClusterBlueprintAndCom(Sender: TObject);
var
  C: TCanvas;
  W, H, CX, CY, I, X0, Y0, X1, Y1, ComX, ComY, YCursor: Integer;
  ScalePx: Single;
  Pt: TChaosUnionModulePart;
begin
  C := FPaintCluster.Canvas;
  W := FPaintCluster.Width;
  H := FPaintCluster.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  CX := W div 2;
  CY := 215;
  ScalePx := 82.0;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(16, 10, 'Top-Down UClusterUnionComponent Chassis + CoM Crosshair:');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(52, 60, 74);
  C.Rectangle(CX - 185, CY - 175, CX + 185, CY + 175);

  for I := 0 to 7 do
  begin
    Pt := FSim.GetModulePart(I);
    X0 := CX + Round((Pt.LocalOffsetM.X - Pt.HalfExtentsM.X) * ScalePx);
    Y0 := CY + Round((Pt.LocalOffsetM.Z - Pt.HalfExtentsM.Z) * ScalePx);
    X1 := CX + Round((Pt.LocalOffsetM.X + Pt.HalfExtentsM.X) * ScalePx);
    Y1 := CY + Round((Pt.LocalOffsetM.Z + Pt.HalfExtentsM.Z) * ScalePx);

    C.Brush.Style := bsSolid;
    if not Pt.AttachedToUnion then
    begin
      C.Brush.Color := RGBToColor(86, 34, 34);
      C.Pen.Color := RGBToColor(238, 86, 86);
    end else
    begin
      case Pt.Role of
        cmsrChassisCore:      C.Brush.Color := RGBToColor(46, 98, 174);
        cmsrPoweredWheel:     C.Brush.Color := RGBToColor(58, 66, 82);
        cmsrVectoredThruster: C.Brush.Color := RGBToColor(38, 168, 134);
        cmsrPayloadTurret:    C.Brush.Color := RGBToColor(184, 132, 42);
      end;
      C.Pen.Color := RGBToColor(220, 232, 248);
    end;
    C.Rectangle(X0, Y0, X1, Y1);
  end;

  { Composite Center-of-Mass Golden Crosshair }
  ComX := CX + Round(FLastReport.CompositeCenterOfMass.X * ScalePx);
  ComY := CY + Round(FLastReport.CompositeCenterOfMass.Z * ScalePx);
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(255, 218, 54);
  C.Line(ComX - 14, ComY, ComX + 14, ComY);
  C.Line(ComX, ComY - 14, ComX, ComY + 14);
  C.Pen.Width := 1;

  YCursor := CY + 190;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(16, YCursor, 'Constructible Module Socket Table (Mass, Thrust + Weld State):');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 7 do
  begin
    if YCursor > H - 20 then Break;
    Pt := FSim.GetModulePart(I);
    if Pt.AttachedToUnion then
      C.Font.Color := RGBToColor(218, 228, 242)
    else
      C.Font.Color := RGBToColor(248, 118, 118);
    C.TextOut(16, YCursor, Format('%-22s | %5.0f kg | %5.0f N | %s',
      [Pt.PartName, Pt.MassKg, Pt.PropulsionForceN,
       BoolToStr(Pt.AttachedToUnion, 'WELDED IN UNION', 'DETACHED DEBRIS')]));
    Inc(YCursor, 22);
  end;
end;

procedure TChaosModularVehicleForm.BtnFull8RigClick(Sender: TObject);
begin
  FSim.ActivePreset := cmrpFullArmored8ModuleUnion;
  RebuildClusterScene;
  RefreshView;
end;

procedure TChaosModularVehicleForm.BtnPortDetachClick(Sender: TObject);
begin
  FSim.ActivePreset := cmrpPortSideDetachedDamage;
  RebuildClusterScene;
  RefreshView;
end;

procedure TChaosModularVehicleForm.BtnJetScoutClick(Sender: TObject);
begin
  FSim.ActivePreset := cmrpLightweightJetScout;
  RebuildClusterScene;
  RefreshView;
end;

procedure TChaosModularVehicleForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

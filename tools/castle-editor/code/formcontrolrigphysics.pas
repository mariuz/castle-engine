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

{ Unreal Engine 5.5 `Control Rig Physics` (`URigPhysicsSolverComponent`)
  In-Rig World-Space RBAN Chain Studio (@link(TControlRigPhysicsForm) —
  Phase 485, 205 UE Studios). }
unit FormControlRigPhysics;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolControlRigPhysics;

type
  TControlRigPhysicsModifiedCallback = procedure(const UndoComment: String) of object;

  TControlRigPhysicsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TControlRigPhysicsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSim: TControlRigPhysicsSimulator;
    FLastReport: TControlRigPhysicsReport;

    FLblSummary: TLabel;
    FPaintChains: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRigPhysScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRigPhysicsChains(Sender: TObject);

    procedure BtnWorldSpaceDampedClick(Sender: TObject);
    procedure BtnComponentSpaceClick(Sender: TObject);
    procedure BtnKinematicClipClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TControlRigPhysicsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TControlRigPhysicsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TControlRigPhysicsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSim := TControlRigPhysicsSimulator.Create;

  Caption := 'UE 5.5 Control Rig Physics (URigPhysicsSolverComponent) Studio (Phase 485 — 205 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRigPhysScene;
  RefreshView;
end;

destructor TControlRigPhysicsForm.Destroy;
begin
  FreeAndNil(FSim);
  inherited Destroy;
end;

procedure TControlRigPhysicsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TControlRigPhysicsForm.BuildUi;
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

  AddBtn('World-Space + Capsules (0.0 mm Clip)', @BtnWorldSpaceDampedClick);
  AddBtn('Component-Space Local (4.2 deg Trail)', @BtnComponentSpaceClick);
  AddBtn('Pure FK Keyframe (46.5 mm Clip!)', @BtnKinematicClipClick);
  AddBtn('Copy ControlRigPhysics Report', @BtnCopyReportClick);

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
    'UE 5.5 Control Rig Physics (URigPhysicsSolverComponent) — In-Rig World-Space RBAN Chains & Capsule Colliders';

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

  FPaintChains := TPaintBox.Create(Self);
  FPaintChains.Parent := PnlCenter;
  FPaintChains.Align := alClient;
  FPaintChains.OnPaint := @PaintRigPhysicsChains;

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

procedure TControlRigPhysicsForm.RebuildRigPhysScene;
begin
  FLastReport := FSim.StepRigPhysicsSolver;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSim.SpawnRigPhysicsCharacterInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(-2.65, 0.95, 3.65),
      Vector3(0.58, -0.18, -0.79).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSim.SpawnRigPhysicsCharacterInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Step ControlRigPhysics World-Space Chains');
  end;
end;

procedure TControlRigPhysicsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Bodies: %d vs %d Capsules | Clip: %.1f mm | Sweep Angle: %.1f deg | Solver CPU: %.2f ms',
    [FLastReport.TotalPhysicsBodies,
     FLastReport.CharacterColliderCapsules,
     FLastReport.MaxBodyPenetrationMm,
     FLastReport.CentrifugalLagAngleDeg,
     FLastReport.TotalControlRigPhysMs]);

  FMemoReport.Lines.Text := TControlRigPhysicsSimulator.BuildMarkdownReport(FLastReport, FSim);
  FPaintChains.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TControlRigPhysicsForm.PaintRigPhysicsChains(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  Ch: TRigPhysicsChainSolve;
begin
  C := FPaintChains.Canvas;
  W := FPaintChains.Width;
  H := FPaintChains.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FRigUnit_HierarchyAddPhysicsBody 5 Secondary Chains:');

  for I := 0 to 4 do
  begin
    Ch := FSim.GetChainSolve(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if Ch.CapsulePenetrationMm > 1.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Bodies]', [Ch.ChainName, Ch.SimulatedBodies]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('World-Space Inertia Blend: %.2f | Capsule Clip: %.1f mm',
      [Ch.WorldSpaceBlend, Ch.CapsulePenetrationMm]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('In-Rig RBAN Substep Cost: %.1f us', [Ch.RigSolverCpuMicroSec]));

    BarW := Round(EnsureRange(Ch.WorldSpaceBlend, 0.15, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if Ch.CapsulePenetrationMm > 1.0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(78, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TControlRigPhysicsForm.BtnWorldSpaceDampedClick(Sender: TObject);
begin
  FSim.Mode := crpWorldSpaceCoriolisDamped;
  RebuildRigPhysScene;
  RefreshView;
end;

procedure TControlRigPhysicsForm.BtnComponentSpaceClick(Sender: TObject);
begin
  FSim.Mode := crpComponentSpaceStiffSpring;
  RebuildRigPhysScene;
  RefreshView;
end;

procedure TControlRigPhysicsForm.BtnKinematicClipClick(Sender: TObject);
begin
  FSim.Mode := crpUncollidedKinematicClip;
  RebuildRigPhysScene;
  RefreshView;
end;

procedure TControlRigPhysicsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

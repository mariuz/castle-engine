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

{ Unreal Engine 5.5 `Chaos Networked Physics` & `Async Physics Tick`
  (`120Hz` Rewind / Resimulation Ring Buffer) Studio
  (@link(TChaosNetworkedPhysicsForm) — Phase 477, 197 UE Studios & 120th MCP). }
unit FormChaosNetworkedPhysics;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosNetworkedPhysics;

type
  TChaosNetworkedPhysicsModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosNetworkedPhysicsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosNetworkedPhysicsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FRewinder: TChaosNetworkedPhysicsRewinder;
    FLastReport: TChaosNetworkedPhysicsReport;

    FLblSummary: TLabel;
    FPaintRing: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildNetPhysScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintRingBufferTimeline(Sender: TObject);

    procedure BtnIslandScopedClick(Sender: TObject);
    procedure BtnFullWorldNaiveClick(Sender: TObject);
    procedure BtnExtrapolatedSnapClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosNetworkedPhysicsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosNetworkedPhysicsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosNetworkedPhysicsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FRewinder := TChaosNetworkedPhysicsRewinder.Create;

  Caption := 'UE 5.5 Chaos Networked Physics & 120Hz Async Rewind Studio (Phase 477 — 120th MCP)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildNetPhysScene;
  RefreshView;
end;

destructor TChaosNetworkedPhysicsForm.Destroy;
begin
  FreeAndNil(FRewinder);
  inherited Destroy;
end;

procedure TChaosNetworkedPhysicsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosNetworkedPhysicsForm.BuildUi;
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

  AddBtn('120Hz Island Rewind (14 Bodies, 0.42 ms)', @BtnIslandScopedClick);
  AddBtn('Full-World Resim (320 Bodies, 5.85 ms!)', @BtnFullWorldNaiveClick);
  AddBtn('Dead-Reckoning Snap (64.5 cm Error!)', @BtnExtrapolatedSnapClick);
  AddBtn('Copy Networked Physics Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Networked Physics & 120Hz Async Tick — InputHistory / StateHistory Island Rollback';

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

  FPaintRing := TPaintBox.Create(Self);
  FPaintRing.Parent := PnlCenter;
  FPaintRing.Align := alClient;
  FPaintRing.OnPaint := @PaintRingBufferTimeline;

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

procedure TChaosNetworkedPhysicsForm.RebuildNetPhysScene;
begin
  FLastReport := FRewinder.EvaluateRewindResimulation;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FRewinder.SpawnRollbackArenaInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 2.55, 5.45),
      Vector3(-0.08, -0.44, -0.89).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FRewinder.SpawnRollbackArenaInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Resimulate Chaos Networked Physics Island');
  end;
end;

procedure TChaosNetworkedPhysicsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Tick: %d Hz | Rewound: %d Ticks | Resim Bodies: %d / %d | Snap Error: %.2f cm | CPU: %.2f ms',
    [FLastReport.FixedAsyncTickHz,
     FLastReport.RewoundTicksOnMispredict,
     FLastReport.ResimulatedIslandBodies,
     FLastReport.TotalRigidBodiesInWorld,
     FLastReport.MaxCorrectionSnapCm,
     FLastReport.TotalResimCpuCostMs]);

  FMemoReport.Lines.Text := TChaosNetworkedPhysicsRewinder.BuildMarkdownReport(FLastReport, FRewinder);
  FPaintRing.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosNetworkedPhysicsForm.PaintRingBufferTimeline(Sender: TObject);
var
  C: TCanvas;
  W, H, Slot, SlotW, RowTop, BarW, I: Integer;
  F: TAsyncPhysicsRingFrame;
begin
  C := FPaintRing.Canvas;
  W := FPaintRing.Width;
  H := FPaintRing.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 14, '64-Frame StateHistory Ring Buffer (11-Tick Rollback):');

  SlotW := Max(12, (W - 36) div 24);
  C.Brush.Style := bsSolid;
  for Slot := 0 to 23 do
  begin
    if (Slot >= 12) and (Slot <= 22) then
      C.Brush.Color := RGBToColor(64, 198, 138)
    else
      C.Brush.Color := RGBToColor(34, 42, 52);
    C.Pen.Color := RGBToColor(56, 68, 82);
    C.Rectangle(16 + Slot * SlotW, 38, 16 + (Slot + 1) * SlotW - 2, 74);
  end;

  C.Brush.Style := bsClear;
  C.Font.Style := [];
  C.Font.Color := RGBToColor(168, 210, 192);
  C.TextOut(16, 82, 'Emerald = Rewound & Resimulated 120Hz Ticks (#4814..#4824)');

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(16, 114, 'Misprediction Convergence Audit (5 Server Snapshots):');

  for I := 0 to 4 do
  begin
    F := FRewinder.GetRingFrame(I);
    RowTop := 142 + I * 96;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if F.ResidualErrorAfterCm > 5.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(72, 184, 132);
    C.Rectangle(16, RowTop, W - 16, RowTop + 84);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(24, RowTop + 8, Format('Physics Tick #%d  [RTT %.1f ms | %d Awake Islands]',
      [F.PhysicsTickFrame, F.RttLatencyMs, F.AwakeIslandsResimulated]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(24, RowTop + 30, Format('Drift Before Rewind: %.1f cm -> Residual After: %.2f cm (%.3f ms)',
      [F.PositionErrorBeforeCm, F.ResidualErrorAfterCm, F.ResimStepCostMs]));

    BarW := Round(EnsureRange(1.0 - (F.ResidualErrorAfterCm / 70.0), 0.10, 1.0) * (W - 56));
    C.Brush.Style := bsSolid;
    if F.ResidualErrorAfterCm > 5.0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(72, 198, 138);
    C.Pen.Style := psClear;
    C.Rectangle(24, RowTop + 58, 24 + BarW, RowTop + 70);
    C.Pen.Style := psSolid;
  end;
end;

procedure TChaosNetworkedPhysicsForm.BtnIslandScopedClick(Sender: TObject);
begin
  FRewinder.Mode := nprIslandScoped120HzResim;
  RebuildNetPhysScene;
  RefreshView;
end;

procedure TChaosNetworkedPhysicsForm.BtnFullWorldNaiveClick(Sender: TObject);
begin
  FRewinder.Mode := nprFullWorldNaiveResim;
  RebuildNetPhysScene;
  RefreshView;
end;

procedure TChaosNetworkedPhysicsForm.BtnExtrapolatedSnapClick(Sender: TObject);
begin
  FRewinder.Mode := nprExtrapolatedRubberbandSnap;
  RebuildNetPhysScene;
  RefreshView;
end;

procedure TChaosNetworkedPhysicsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

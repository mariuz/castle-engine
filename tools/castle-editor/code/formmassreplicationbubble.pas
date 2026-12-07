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

{ Unreal Engine 5.5 `MassReplication` (`AMassClientBubbleInfoBase`) Quantized
  Crowd Network Bubble Studio (@link(TMassReplicationBubbleForm) — Phase 487,
  207 UE Studios & 130th MCP Milestone). }
unit FormMassReplicationBubble;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMassReplicationBubble;

type
  TMassReplicationBubbleModifiedCallback = procedure(const UndoComment: String) of object;

  TMassReplicationBubbleForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMassReplicationBubbleModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FRep: TMassReplicationBubbleReplicator;
    FLastReport: TMassReplicationBubbleReport;

    FLblSummary: TLabel;
    FPaintRings: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildMassNetScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintClientBubbleLodRings(Sender: TObject);

    procedure BtnQuantizedBubbleClick(Sender: TObject);
    procedure BtnFullFloatBubbleClick(Sender: TObject);
    procedure BtnNaiveActorChannelsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMassReplicationBubbleModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMassReplicationBubbleForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMassReplicationBubbleModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FRep := TMassReplicationBubbleReplicator.Create;

  Caption := 'UE 5.5 MassReplication Client Bubble Studio (Phase 487 — 207 Studios & 130th MCP!)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildMassNetScene;
  RefreshView;
end;

destructor TMassReplicationBubbleForm.Destroy;
begin
  FreeAndNil(FRep);
  inherited Destroy;
end;

procedure TMassReplicationBubbleForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMassReplicationBubbleForm.BuildUi;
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

  AddBtn('Quantized 7B Bubble (18.4 KB/s)', @BtnQuantizedBubbleClick);
  AddBtn('Full-Float Bubble (92.6 KB/s)', @BtnFullFloatBubbleClick);
  AddBtn('1,200 AActor Channels (1,420 KB/s!)', @BtnNaiveActorChannelsClick);
  AddBtn('Copy MassReplication Report', @BtnCopyReportClick);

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
    'UE 5.5 MassReplication (AMassClientBubbleInfoBase) — 1,200-Entity Quantized FastArray LOD Bubbles (130th MCP!)';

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

  FPaintRings := TPaintBox.Create(Self);
  FPaintRings.Parent := PnlCenter;
  FPaintRings.Align := alClient;
  FPaintRings.OnPaint := @PaintClientBubbleLodRings;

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

procedure TMassReplicationBubbleForm.RebuildMassNetScene;
begin
  FLastReport := FRep.EvaluateClientBubble;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FRep.SpawnMassBubbleRingsInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.45, 3.35, 4.85),
      Vector3(-0.54, -0.48, -0.69).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FRep.SpawnMassBubbleRingsInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate MassReplication Client Bubble');
  end;
end;

procedure TMassReplicationBubbleForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Crowd: %d Ents | Bandwidth: %.1f KB/s (%.1f%% Saved) | Server Gather: %.2f ms',
    [FLastReport.TotalCrowdEntities,
     FLastReport.PerClientBandwidthKbSec,
     FLastReport.BandwidthSavingsPct,
     FLastReport.ServerRepGatherCpuMs]);

  FMemoReport.Lines.Text := TMassReplicationBubbleReplicator.BuildMarkdownReport(FLastReport, FRep);
  FPaintRings.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMassReplicationBubbleForm.PaintClientBubbleLodRings(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  R: TMassBubbleLodRing;
begin
  C := FPaintRings.Canvas;
  W := FPaintRings.Width;
  H := FPaintRings.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'AMassClientBubbleInfoBase 4-Ring LOD Frequency Grid:');

  for I := 0 to 3 do
  begin
    R := FRep.GetLodRing(I);
    RowTop := 52 + I * 136;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if FLastReport.PerClientBandwidthKbSec > 500.0 then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 118);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 12, Format('%s  [%d Entities]', [R.RingName, R.EntitiesInRing]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 36, Format('Send Frequency: %.1f Hz | Quantized Packet Stride: %d B',
      [R.UpdateRateHz, R.BytesPerEntityUpdate]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 58, Format('Ring Outbound Bandwidth: %.2f KB/s', [R.RingBandwidthKbSec]));

    BarW := Round(EnsureRange(R.UpdateRateHz / 12.0, 0.14, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if FLastReport.PerClientBandwidthKbSec > 500.0 then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 86, 26 + BarW, RowTop + 100);
    C.Pen.Style := psSolid;
  end;
end;

procedure TMassReplicationBubbleForm.BtnQuantizedBubbleClick(Sender: TObject);
begin
  FRep.Mode := mrbQuantizedClientBubbleLod;
  RebuildMassNetScene;
  RefreshView;
end;

procedure TMassReplicationBubbleForm.BtnFullFloatBubbleClick(Sender: TObject);
begin
  FRep.Mode := mrbUnquantizedFullFloatBubble;
  RebuildMassNetScene;
  RefreshView;
end;

procedure TMassReplicationBubbleForm.BtnNaiveActorChannelsClick(Sender: TObject);
begin
  FRep.Mode := mrbNaivePerPawnAActorChannels;
  RebuildMassNetScene;
  RefreshView;
end;

procedure TMassReplicationBubbleForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

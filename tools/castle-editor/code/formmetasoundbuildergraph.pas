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

{ Unreal Engine 5.5 `MetaSound Builder` (`UMetaSoundBuilderSubsystem`)
  Runtime Procedural Audio Graph Mutation & Page Preset Studio
  (@link(TMetaSoundBuilderGraphForm) — Phase 494, 214 UE Studios). }
unit FormMetaSoundBuilderGraph;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMetaSoundBuilderGraph;

type
  TMetaSoundBuilderGraphModifiedCallback = procedure(const UndoComment: String) of object;

  TMetaSoundBuilderGraphForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMetaSoundBuilderGraphModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEvaluator: TMetaSoundBuilderGraphEvaluator;
    FLastReport: TMetaSoundBuilderGraphReport;

    FLblSummary: TLabel;
    FPaintDsp: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildDspScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintDspGraphNodes(Sender: TObject);

    procedure BtnDesktopPageClick(Sender: TObject);
    procedure BtnMobilePageClick(Sender: TObject);
    procedure BtnLegacyPopClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMetaSoundBuilderGraphModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMetaSoundBuilderGraphForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMetaSoundBuilderGraphModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEvaluator := TMetaSoundBuilderGraphEvaluator.Create;

  Caption := 'UE 5.5 MetaSound Builder (UMetaSoundBuilderSubsystem) Dynamic Graph & Pages Studio (Phase 494 — 214 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildDspScene;
  RefreshView;
end;

destructor TMetaSoundBuilderGraphForm.Destroy;
begin
  FreeAndNil(FEvaluator);
  inherited Destroy;
end;

procedure TMetaSoundBuilderGraphForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMetaSoundBuilderGraphForm.BuildUi;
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

  AddBtn('Desktop Page + Transactor (-96 dB)', @BtnDesktopPageClick);
  AddBtn('Mobile Scaled Page (14 Nodes, 4.2% CPU)', @BtnMobilePageClick);
  AddBtn('Legacy Component Rebuild (-3.4 dB Pop!)', @BtnLegacyPopClick);
  AddBtn('Copy MetaSound Builder Report', @BtnCopyReportClick);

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
    'UE 5.5 MetaSound Builder (UMetaSoundBuilderSubsystem) — Lock-Free Runtime Graph Mutation & Target Pages';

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

  FPaintDsp := TPaintBox.Create(Self);
  FPaintDsp.Parent := PnlCenter;
  FPaintDsp.Align := alClient;
  FPaintDsp.OnPaint := @PaintDspGraphNodes;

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

procedure TMetaSoundBuilderGraphForm.RebuildDspScene;
begin
  FLastReport := FEvaluator.EvaluateBuilderGraph;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEvaluator.SpawnMetaSoundPatchRackInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.35, 0.85, 5.05),
      Vector3(-0.07, -0.18, -0.98).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEvaluator.SpawnMetaSoundPatchRackInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Mutate MetaSound Builder Graph');
  end;
end;

procedure TMetaSoundBuilderGraphForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Nodes: %d | Transactor: %.0f us | Audio Render Load: %.1f%% | Click Peak: %.1f dBFS | Swap: %s',
    [FLastReport.GraphNodeCount,
     FLastReport.LiveTopologyTransactionUs,
     FLastReport.TotalAudioRenderLoadPct,
     FLastReport.DiscontinuityClickPeakDb,
     BoolToStr(FLastReport.ClickFreeHotSwap, 'CLICK-FREE', 'AUDIBLE POP!')]);

  FMemoReport.Lines.Text := TMetaSoundBuilderGraphEvaluator.BuildMarkdownReport(FLastReport, FEvaluator);
  FPaintDsp.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMetaSoundBuilderGraphForm.PaintDspGraphNodes(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  N: TMetaSoundDynamicNodeMetric;
begin
  C := FPaintDsp.Canvas;
  W := FPaintDsp.Width;
  H := FPaintDsp.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'UMetaSoundSourceBuilder 5 Live DSP Operator Nodes:');

  for I := 0 to 4 do
  begin
    N := FEvaluator.GetNodeMetric(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not N.ZeroClickCrossfaded then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Voices]', [N.NodeClassName, N.ActiveVoiceInstances]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('FDynamicOperatorTransactor Swap: %s',
      [BoolToStr(N.ZeroClickCrossfaded, 'Zero-Click Gain Ramp', 'Abrupt Buffer Reset!')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Audio Render Block Cost: %.1f us', [N.DspBlockCostUs]));

    BarW := Round(EnsureRange(1.0 - (N.DspBlockCostUs / 160.0), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not N.ZeroClickCrossfaded then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TMetaSoundBuilderGraphForm.BtnDesktopPageClick(Sender: TObject);
begin
  FEvaluator.Mode := msbDesktopHighFidelityPage;
  RebuildDspScene;
  RefreshView;
end;

procedure TMetaSoundBuilderGraphForm.BtnMobilePageClick(Sender: TObject);
begin
  FEvaluator.Mode := msbMobileScaledPagePruned;
  RebuildDspScene;
  RefreshView;
end;

procedure TMetaSoundBuilderGraphForm.BtnLegacyPopClick(Sender: TObject);
begin
  FEvaluator.Mode := msbUnbufferedTopologyPopGlitch;
  RebuildDspScene;
  RefreshView;
end;

procedure TMetaSoundBuilderGraphForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

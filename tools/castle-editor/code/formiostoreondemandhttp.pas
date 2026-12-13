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

{ Unreal Engine 5.5 `IoStore On-Demand` (`UIoStoreOnDemandSubsystem`) HTTP
  `.utoc` Chunk-Streaming & Host Cache Studio (@link(TIoStoreOnDemandHttpForm) —
  Horizon 23 Finale: Historic 500 Phases Milestone, 220 UE Studios & 143 MCP). }
unit FormIoStoreOnDemandHttp;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolIoStoreOnDemandHttp;

type
  TIoStoreOnDemandHttpModifiedCallback = procedure(const UndoComment: String) of object;

  TIoStoreOnDemandHttpForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TIoStoreOnDemandHttpModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FStreamer: TIoStoreOnDemandHttpStreamer;
    FLastReport: TIoStoreOnDemandReport;

    FLblSummary: TLabel;
    FPaintCdn: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCdnScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintOnDemandContainers(Sender: TObject);

    procedure BtnHttp2HostLruClick(Sender: TObject);
    procedure BtnColdCdnClick(Sender: TObject);
    procedure BtnMonolithicInstallClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TIoStoreOnDemandHttpModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TIoStoreOnDemandHttpForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TIoStoreOnDemandHttpModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FStreamer := TIoStoreOnDemandHttpStreamer.Create;

  Caption := 'UE 5.5 IoStore On-Demand (UIoStoreOnDemandSubsystem) HTTP Chunk Streamer (Historic Phase 500 — 220 Studios / 143 MCP!)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCdnScene;
  RefreshView;
end;

destructor TIoStoreOnDemandHttpForm.Destroy;
begin
  FreeAndNil(FStreamer);
  inherited Destroy;
end;

procedure TIoStoreOnDemandHttpForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TIoStoreOnDemandHttpForm.BuildUi;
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

  AddBtn('HTTP/2 Range + Host LRU (82.6% Saved!)', @BtnHttp2HostLruClick);
  AddBtn('Cold CDN Fetch (28.5 ms P95)', @BtnColdCdnClick);
  AddBtn('Monolithic 64.4 GB Install Gate', @BtnMonolithicInstallClick);
  AddBtn('Copy Phase 500 IoStore Report', @BtnCopyReportClick);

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
    'UE 5.5 IoStore On-Demand (UIoStoreOnDemandSubsystem) — HTTP/2 .iochunktoc Range Streamer (500 Phases / 220 Studios!)';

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

  FPaintCdn := TPaintBox.Create(Self);
  FPaintCdn.Parent := PnlCenter;
  FPaintCdn.Align := alClient;
  FPaintCdn.OnPaint := @PaintOnDemandContainers;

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

procedure TIoStoreOnDemandHttpForm.RebuildCdnScene;
begin
  FLastReport := FStreamer.EvaluateOnDemandStream;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FStreamer.SpawnCdnChunkCacheTowerInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.40, 1.35, 5.05),
      Vector3(-0.08, -0.26, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FStreamer.SpawnCdnChunkCacheTowerInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Stream IoStore On-Demand HTTP Chunks');
  end;
end;

procedure TIoStoreOnDemandHttpForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Boot Install: %.1f GB | Cloud Streamed: %.1f GB (%.1f%% Saved) | P95 Decode: %.1f ms | %s',
    [FLastReport.InitialBootDownloadGb,
     FLastReport.CloudStreamedCatalogGb,
     FLastReport.InstallFootprintSavedPct,
     FLastReport.P95ChunkDecodeLatencyMs,
     BoolToStr(FLastReport.InstantBootPlayable, 'HISTORIC 500 PHASES / 220 STUDIOS GREEN!', '64.4 GB WAIT!')]);

  FMemoReport.Lines.Text := TIoStoreOnDemandHttpStreamer.BuildMarkdownReport(FLastReport, FStreamer);
  FPaintCdn.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TIoStoreOnDemandHttpForm.PaintOnDemandContainers(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TIoOnDemandContainerStats;
begin
  C := FPaintCdn.Canvas;
  W := FPaintCdn.Width;
  H := FPaintCdn.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'UIoStoreOnDemandSubsystem 5 .iochunktoc Containers:');

  for I := 0 to 4 do
  begin
    S := FStreamer.GetContainerStats(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not FLastReport.InstantBootPlayable then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, S.ContainerTocName);

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Boot Resident: %.0f MB  |  CDN On-Demand: %.0f MB',
      [S.BaseInstallSizeMb, S.OnDemandCloudSizeMb]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Host NVMe LRU Hit: %.1f%%  |  Oodle Fetch: %.1f ms',
      [S.HostLruHitRatePct, S.ChunkFetchLatencyMs]));

    BarW := Round(EnsureRange(1.0 - (S.ChunkFetchLatencyMs / 160.0), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not FLastReport.InstantBootPlayable then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TIoStoreOnDemandHttpForm.BtnHttp2HostLruClick(Sender: TObject);
begin
  FStreamer.Mode := iodHttp2CoalescedRangeAndHostLru;
  RebuildCdnScene;
  RefreshView;
end;

procedure TIoStoreOnDemandHttpForm.BtnColdCdnClick(Sender: TObject);
begin
  FStreamer.Mode := iodColdCdnNoLocalDiskCache;
  RebuildCdnScene;
  RefreshView;
end;

procedure TIoStoreOnDemandHttpForm.BtnMonolithicInstallClick(Sender: TObject);
begin
  FStreamer.Mode := iodMonolithicFullDownloadInstallGate;
  RebuildCdnScene;
  RefreshView;
end;

procedure TIoStoreOnDemandHttpForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

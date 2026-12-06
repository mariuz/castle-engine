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

{ Unreal Engine 5.5 `Zen` Cook-On-The-Fly Live Target-Device Shader/Texture
  Network Streamer Studio (@link(TZenCookOnTheFlyForm) — Horizon 17 Finale:
  `160` UE Studios & `83` MCP Tools, Phase 440). }
unit FormZenCookOnTheFly;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolZenCookOnTheFly;

type
  TZenCookOnTheFlyModifiedCallback = procedure(const UndoComment: String) of object;

  TZenCookOnTheFlyForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TZenCookOnTheFlyModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FStreamer: TZenCookOnTheFlyStreamer;
    FLastReport: TZenCookOnTheFlyReport;

    FLblSummary: TLabel;
    FPaintCotf: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCotfScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintTargetDevkitsAndSpeedup(Sender: TObject);

    procedure BtnAll4TargetsClick(Sender: TObject);
    procedure BtnAndroidAstcClick(Sender: TObject);
    procedure BtnLinuxVulkanClick(Sender: TObject);
    procedure BtnToggleHotReloadClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TZenCookOnTheFlyModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TZenCookOnTheFlyForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TZenCookOnTheFlyModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FStreamer := TZenCookOnTheFlyStreamer.Create;

  Caption := 'UE 5.5 Zen Cook-On-The-Fly Live Target-Device Streamer Studio (Phase 440 — 160 UE Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCotfScene;
  RefreshView;
end;

destructor TZenCookOnTheFlyForm.Destroy;
begin
  FreeAndNil(FStreamer);
  inherited Destroy;
end;

procedure TZenCookOnTheFlyForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TZenCookOnTheFlyForm.BuildUi;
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

  AddBtn('All 4 Target Devkits', @BtnAll4TargetsClick);
  AddBtn('Android ASTC Focus', @BtnAndroidAstcClick);
  AddBtn('Linux Vulkan Focus', @BtnLinuxVulkanClick);
  AddBtn('Toggle Hot-Reload Push', @BtnToggleHotReloadClick);
  AddBtn('Copy COTF Report', @BtnCopyReportClick);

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
    'UE 5.5 Zen Cook-On-The-Fly Server (ICookOnTheFlyNetworkServer) — On-Demand DXIL/SPIR-V/ASTC/Metal + 160-Studio Milestone';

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

  FPaintCotf := TPaintBox.Create(Self);
  FPaintCotf.Parent := PnlCenter;
  FPaintCotf.Align := alClient;
  FPaintCotf.OnPaint := @PaintTargetDevkitsAndSpeedup;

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

procedure TZenCookOnTheFlyForm.RebuildCotfScene;
begin
  FLastReport := FStreamer.EvaluateCookOnTheFlySession;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FStreamer.SpawnCotfDeviceHubInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.85, 5.15),
      Vector3(0.0, -0.58, -0.82).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FStreamer.SpawnCotfDeviceHubInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Stream Zen Cook-On-The-Fly Packages');
  end;
end;

procedure TZenCookOnTheFlyForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Targets: %d | Boot: %.1fs vs %.0fs (%.0fx Speedup) | Streamed: %d Pkgs | Hot-Reload: %.1f ms',
    [FLastReport.ConnectedTargetCount,
     FLastReport.CotfFirstPlayableBootSec,
     FLastReport.MonolithicStageBaselineSec,
     FLastReport.IterationBootSpeedupX,
     FLastReport.OnDemandPackagesServed,
     FLastReport.HotReloadPushLatencyMs]);

  FMemoReport.Lines.Text :=
    TZenCookOnTheFlyStreamer.BuildMarkdownReport(FLastReport, FStreamer);
  FPaintCotf.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TZenCookOnTheFlyForm.PaintTargetDevkitsAndSpeedup(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  Dv: TCotfClientDeviceCard;
begin
  C := FPaintCotf.Canvas;
  W := FPaintCotf.Width;
  H := FPaintCotf.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'Connected Cook-On-The-Fly Target Devkits (TCP / WebSocket):');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    Dv := FStreamer.GetDeviceCard(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 44);
    C.Pen.Color := RGBToColor(64, 168, 246);
    C.Rectangle(18, YCursor, W - 18, YCursor + 92);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  |  %d On-Demand Packages',
      [Dv.DeviceHostname, Dv.PackagesStreamed]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(108, 228, 166);
    C.TextOut(28, YCursor + 28, Format('Shader: %s  |  Tex: %s',
      [Dv.ShaderPlatformFormat, Dv.TextureCompressionFormat]));

    C.Font.Color := RGBToColor(198, 212, 234);
    C.TextOut(28, YCursor + 48, Format('Mean Delta Push: %.1f ms  |  Throughput: %.0f Mbps',
      [Dv.MeanPushLatencyMs, Dv.BandwidthMbps]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 70, W - 32, YCursor + 82);
    BarW := Round((Dv.BandwidthMbps / 1000.0) * (W - 60));
    C.Brush.Color := RGBToColor(58, 214, 148);
    C.FillRect(28, YCursor + 70, 28 + BarW, YCursor + 82);

    Inc(YCursor, 104);
  end;

  Inc(YCursor, 8);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(252, 208, 72);
  C.TextOut(18, YCursor, 'Time-To-First-Playable Boot Comparison:');
  Inc(YCursor, 26);

  C.Font.Style := [];
  C.Font.Color := RGBToColor(248, 118, 118);
  C.TextOut(18, YCursor, Format('Monolithic Stage + Pak Deploy: %.0f.0 s (41.0 min)',
    [FLastReport.MonolithicStageBaselineSec]));
  Inc(YCursor, 24);
  C.Font.Color := RGBToColor(98, 236, 158);
  C.TextOut(18, YCursor, Format('Zen Cook-On-The-Fly Streaming:    %.1f s (%.0fx Faster!)',
    [FLastReport.CotfFirstPlayableBootSec, FLastReport.IterationBootSpeedupX]));
end;

procedure TZenCookOnTheFlyForm.BtnAll4TargetsClick(Sender: TObject);
begin
  FStreamer.ActivePreset := ctppMultiDevice4TargetsSimultaneous;
  RebuildCotfScene;
  RefreshView;
end;

procedure TZenCookOnTheFlyForm.BtnAndroidAstcClick(Sender: TObject);
begin
  FStreamer.ActivePreset := ctppAndroidAstcMobileFocus;
  RebuildCotfScene;
  RefreshView;
end;

procedure TZenCookOnTheFlyForm.BtnLinuxVulkanClick(Sender: TObject);
begin
  FStreamer.ActivePreset := ctppLinuxVulkanDeckFocus;
  RebuildCotfScene;
  RefreshView;
end;

procedure TZenCookOnTheFlyForm.BtnToggleHotReloadClick(Sender: TObject);
begin
  FStreamer.HotReloadEnabled := not FStreamer.HotReloadEnabled;
  RebuildCotfScene;
  RefreshView;
end;

procedure TZenCookOnTheFlyForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 Pixel Streaming 2 WebRTC ABR & Browser Input Back-Projection
  Studio (@link(TPixelStreaming2Form) — `UPixelStreaming2Plugin` Parity,
  Phase 419). }
unit FormPixelStreaming2;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPixelStreaming2;

type
  TPixelStreaming2ModifiedCallback = procedure(const UndoComment: String) of object;

  TPixelStreaming2Form = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPixelStreaming2ModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSession: TPixelStreaming2Session;
    FLastReport: TPixelStreaming2Report;

    FLblSummary: TLabel;
    FPaintStream: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildStreamStage;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWebRtcAbrAndBrowserCanvas(Sender: TObject);
    procedure PaintStreamMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);

    procedure BtnLanFiberClick(Sender: TObject);
    procedure BtnWifi5GClick(Sender: TObject);
    procedure BtnCongested4GClick(Sender: TObject);
    procedure BtnFreezeFrameClick(Sender: TObject);
    procedure BtnToggleCodecClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPixelStreaming2ModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPixelStreaming2Form.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPixelStreaming2ModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSession := TPixelStreaming2Session.Create;

  Caption := 'UE 5.5 Pixel Streaming 2 WebRTC ABR & Browser Input Back-Projection Studio (Phase 419)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildStreamStage;
  RefreshView;
end;

destructor TPixelStreaming2Form.Destroy;
begin
  FreeAndNil(FSession);
  inherited Destroy;
end;

procedure TPixelStreaming2Form.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPixelStreaming2Form.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 170;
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

  AddBtn('LAN Fiber (1080p60)', @BtnLanFiberClick);
  AddBtn('5G Wi-Fi (16 Mbps)', @BtnWifi5GClick);
  AddBtn('Congested 4G ABR', @BtnCongested4GClick);
  AddBtn('FreezeFrame Poster', @BtnFreezeFrameClick);
  AddBtn('Toggle AV1 / H.264', @BtnToggleCodecClick);
  AddBtn('Copy WebRTC Report', @BtnCopyReportClick);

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
    'UE 5.5 Pixel Streaming 2 (UPixelStreaming2Plugin) — AV1/H.264 WebRTC ABR, Multi-Peer SFU + Normalized Browser Touch Back-Projection';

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

  FPaintStream := TPaintBox.Create(Self);
  FPaintStream.Parent := PnlCenter;
  FPaintStream.Align := alClient;
  FPaintStream.OnPaint := @PaintWebRtcAbrAndBrowserCanvas;
  FPaintStream.OnMouseDown := @PaintStreamMouseDown;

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

procedure TPixelStreaming2Form.RebuildStreamStage;
begin
  FLastReport := FSession.EvaluateWebRtcStream;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSession.SpawnPixelStreamStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(4.2, 3.5, 4.8),
      Vector3(-0.56, -0.42, -0.71).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSession.SpawnPixelStreamStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Update Pixel Streaming 2 Session');
  end;
end;

procedure TPixelStreaming2Form.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%dx%d @ %dfps | %.2f Mbps (QP %d) | Glass-to-Glass %.1fms | Loss %.2f%% | UV(%.2f,%.2f) -> Hit(%.2f,%.2f)',
    [FLastReport.StreamWidthPx, FLastReport.StreamHeightPx, FLastReport.TargetFps,
     FLastReport.TargetBitrateMbps, FLastReport.QuantizationParameterQp,
     FLastReport.GlassToGlassLatencyMs, FLastReport.PacketLossPercent,
     FLastReport.NormalizedCursorUV.X, FLastReport.NormalizedCursorUV.Y,
     FLastReport.BackProjectedWorldHit.X, FLastReport.BackProjectedWorldHit.Z]);

  FMemoReport.Lines.Text :=
    TPixelStreaming2Session.BuildMarkdownReport(FLastReport, FSession);
  FPaintStream.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPixelStreaming2Form.PaintStreamMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  CanvL, CanvT, CanvW, CanvH: Integer;
begin
  CanvL := 22;
  CanvT := 38;
  CanvW := FPaintStream.Width - 44;
  CanvH := 230;
  if (X >= CanvL) and (X <= CanvL + CanvW) and (Y >= CanvT) and (Y <= CanvT + CanvH) then
  begin
    FSession.NormalizedCursorUV := Vector2((X - CanvL) / CanvW, (Y - CanvT) / CanvH);
    RebuildStreamStage;
    RefreshView;
  end;
end;

procedure TPixelStreaming2Form.PaintWebRtcAbrAndBrowserCanvas(Sender: TObject);
var
  C: TCanvas;
  W, H, CanvL, CanvT, CanvW, CanvH, CurX, CurY, I, YCursor, BarW: Integer;
  P: TWebRtcPeerSession;
begin
  C := FPaintStream.Canvas;
  W := FPaintStream.Width;
  H := FPaintStream.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  CanvL := 22;
  CanvT := 38;
  CanvW := Max(120, W - 44);
  CanvH := 230;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(CanvL, 12, 'Simulated HTML5 WebRTC Player Surface (Click to Back-Project UV):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 30, 40);
  C.Pen.Color := RGBToColor(68, 188, 248);
  C.Rectangle(CanvL, CanvT, CanvL + CanvW, CanvT + CanvH);

  { Grid + Normalized Touch/Cursor Reticle }
  C.Pen.Color := RGBToColor(42, 52, 68);
  for I := 1 to 3 do
  begin
    C.MoveTo(CanvL + (CanvW * I) div 4, CanvT);
    C.LineTo(CanvL + (CanvW * I) div 4, CanvT + CanvH);
    C.MoveTo(CanvL, CanvT + (CanvH * I) div 4);
    C.LineTo(CanvL + CanvW, CanvT + (CanvH * I) div 4);
  end;

  CurX := CanvL + Round(FLastReport.NormalizedCursorUV.X * CanvW);
  CurY := CanvT + Round(FLastReport.NormalizedCursorUV.Y * CanvH);
  C.Pen.Color := RGBToColor(252, 208, 56);
  C.Brush.Style := bsClear;
  C.Ellipse(CurX - 14, CurY - 14, CurX + 14, CurY + 14);
  C.MoveTo(CurX - 20, CurY);
  C.LineTo(CurX + 20, CurY);
  C.MoveTo(CurX, CurY - 20);
  C.LineTo(CurX, CurY + 20);

  C.Font.Style := [fsBold];
  if FLastReport.FreezeFrameActive then
  begin
    C.Font.Color := RGBToColor(250, 120, 74);
    C.TextOut(CanvL + 14, CanvT + 12, '[FREEZE-FRAME SNAPSHOT OVERLAY ACTIVE]');
  end else
  begin
    C.Font.Color := RGBToColor(92, 234, 152);
    C.TextOut(CanvL + 14, CanvT + 12, Format('LIVE %dx%d @ %dfps — %s',
      [FLastReport.StreamWidthPx, FLastReport.StreamHeightPx, FLastReport.TargetFps,
       TPixelStreaming2Session.CodecTitle(FLastReport.ActiveCodec)]));
  end;

  C.Font.Style := [];
  C.Font.Color := RGBToColor(220, 228, 240);
  C.TextOut(CanvL + 14, CanvT + CanvH - 26, Format(
    'DataChannel UV (%.3f, %.3f) -> 3D Floor World Hit (%.2f, %.2f, %.2f)',
    [FLastReport.NormalizedCursorUV.X, FLastReport.NormalizedCursorUV.Y,
     FLastReport.BackProjectedWorldHit.X, FLastReport.BackProjectedWorldHit.Y,
     FLastReport.BackProjectedWorldHit.Z]));

  { SFU Connected Peers & ABR Telemetry }
  YCursor := CanvT + CanvH + 22;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 224, 248);
  C.TextOut(CanvL, YCursor, 'SFU Multi-Peer WebRTC Streams & GCC Congestion Control:');
  Inc(YCursor, 26);

  for I := 0 to 2 do
  begin
    P := FSession.GetPeer(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 32, 40);
    C.Pen.Color := RGBToColor(58, 68, 84);
    C.Rectangle(CanvL, YCursor, W - 22, YCursor + 66);

    BarW := Round(EnsureRange(P.NegotiatedBitrateMbps / 42.0, 0.04, 1.0) * (W - 64));
    C.Brush.Color := RGBToColor(52, 196, 134);
    C.FillRect(CanvL + 6, YCursor + 44, CanvL + 6 + BarW, YCursor + 58);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 248);
    C.TextOut(CanvL + 10, YCursor + 6, Format('%s — %s', [P.PeerId, P.RoleLabel]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 204, 228);
    C.TextOut(CanvL + 10, YCursor + 25, Format(
      'Bitrate: %.2f Mbps | RTT: %.1f ms | Jitter: %.1f ms | DataChannel Input: %s',
      [P.NegotiatedBitrateMbps, P.RttMs, P.JitterMs,
       BoolToStr(P.HasInputControl, 'CONTROLLING', 'SPECTATOR')]));
    Inc(YCursor, 76);
  end;
end;

procedure TPixelStreaming2Form.BtnLanFiberClick(Sender: TObject);
begin
  FSession.NetworkProfile := psnpLanFiber50Mbps;
  RebuildStreamStage;
  RefreshView;
end;

procedure TPixelStreaming2Form.BtnWifi5GClick(Sender: TObject);
begin
  FSession.NetworkProfile := psnpWifi5G18Mbps;
  RebuildStreamStage;
  RefreshView;
end;

procedure TPixelStreaming2Form.BtnCongested4GClick(Sender: TObject);
begin
  FSession.NetworkProfile := psnpCongested4GLossy;
  RebuildStreamStage;
  RefreshView;
end;

procedure TPixelStreaming2Form.BtnFreezeFrameClick(Sender: TObject);
begin
  FSession.NetworkProfile := psnpFreezeFrameSnapshot;
  RebuildStreamStage;
  RefreshView;
end;

procedure TPixelStreaming2Form.BtnToggleCodecClick(Sender: TObject);
begin
  if FSession.ActiveCodec = psckAv1HardwareNvenc then
    FSession.ActiveCodec := psckH264LowLatency
  else
    FSession.ActiveCodec := psckAv1HardwareNvenc;
  RebuildStreamStage;
  RefreshView;
end;

procedure TPixelStreaming2Form.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

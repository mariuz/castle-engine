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

{ Unreal Engine 5.5 `Live Link Hub` (`FLiveLinkHubModule`) Multi-Source
  Timecode Virtual Subject Router & Mocap Buffer Studio
  (@link(TLiveLinkHubRouterForm) — Phase 492, 212 UE Studios). }
unit FormLiveLinkHubRouter;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolLiveLinkHubRouter;

type
  TLiveLinkHubRouterModifiedCallback = procedure(const UndoComment: String) of object;

  TLiveLinkHubRouterForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TLiveLinkHubRouterModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FRouter: TLiveLinkHubTimecodeRouter;
    FLastReport: TLiveLinkHubRouterReport;

    FLblSummary: TLabel;
    FPaintHub: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildHubScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSubjectStreams(Sender: TObject);

    procedure BtnGenlockTimecodeClick(Sender: TObject);
    procedure BtnLatestFrameClick(Sender: TObject);
    procedure BtnUnsyncedDriftClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TLiveLinkHubRouterModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TLiveLinkHubRouterForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TLiveLinkHubRouterModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FRouter := TLiveLinkHubTimecodeRouter.Create;

  Caption := 'UE 5.5 Live Link Hub (FLiveLinkHubModule) Timecode Virtual Subject Router Studio (Phase 492 — 212 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildHubScene;
  RefreshView;
end;

destructor TLiveLinkHubRouterForm.Destroy;
begin
  FreeAndNil(FRouter);
  inherited Destroy;
end;

procedure TLiveLinkHubRouterForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TLiveLinkHubRouterForm.BuildUi;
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

  AddBtn('SMPTE Genlock Buffer (0.12 ms Skew)', @BtnGenlockTimecodeClick);
  AddBtn('Latest-Frame Low-Latency (1.45 ms)', @BtnLatestFrameClick);
  AddBtn('Unclocked Wall-Time (38.6 ms Desync!)', @BtnUnsyncedDriftClick);
  AddBtn('Copy Live Link Hub Report', @BtnCopyReportClick);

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
    'UE 5.5 Live Link Hub (FLiveLinkHubModule) — Multi-Rate 120/60Hz SMPTE Timecode Router & Virtual Subjects';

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

  FPaintHub := TPaintBox.Create(Self);
  FPaintHub.Parent := PnlCenter;
  FPaintHub.Align := alClient;
  FPaintHub.OnPaint := @PaintSubjectStreams;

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

procedure TLiveLinkHubRouterForm.RebuildHubScene;
begin
  FLastReport := FRouter.EvaluateHubRouting;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FRouter.SpawnMocapStageHubInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.55, 4.65),
      Vector3(0.0, -0.48, -0.88).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FRouter.SpawnMocapStageHubInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Route Live Link Hub Timecode Subjects');
  end;
end;

procedure TLiveLinkHubRouterForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Subjects: %d -> %d UE Clients | Lip/Body Skew: %.2f ms | UDP Fan-Out: %.1f Mbps | Clock: %s',
    [FLastReport.ActiveSubjectStreams,
     FLastReport.ConnectedEditorClients,
     FLastReport.MaxInterStreamSkewMs,
     FLastReport.TotalUdpFanoutMbps,
     BoolToStr(FLastReport.AllStreamsTimecodeLocked, 'SMPTE GENLOCKED', 'WALL-CLOCK DRIFT!')]);

  FMemoReport.Lines.Text := TLiveLinkHubTimecodeRouter.BuildMarkdownReport(FLastReport, FRouter);
  FPaintHub.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TLiveLinkHubRouterForm.PaintSubjectStreams(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TLiveLinkHubSubjectStream;
begin
  C := FPaintHub.Canvas;
  W := FPaintHub.Width;
  H := FPaintHub.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'FLiveLinkHubModule 5 Timecode Subject Streams:');

  for I := 0 to 4 do
  begin
    S := FRouter.GetSubjectStream(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not S.StreamLocked then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [%d Hz]', [S.SubjectName, S.SourceRateHz]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Buffer Offset: %d Frames  |  SMPTE Status: %s',
      [S.TimecodeOffsetFrames, BoolToStr(S.StreamLocked, 'GENLOCKED', 'DESYNCED!')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('Sub-Frame Phase Jitter: %.2f ms', [S.SubFrameJitterMs]));

    BarW := Round(EnsureRange(1.0 - (S.SubFrameJitterMs / 42.0), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not S.StreamLocked then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TLiveLinkHubRouterForm.BtnGenlockTimecodeClick(Sender: TObject);
begin
  FRouter.Mode := llhGenlockedTimecodeBufferAligned;
  RebuildHubScene;
  RefreshView;
end;

procedure TLiveLinkHubRouterForm.BtnLatestFrameClick(Sender: TObject);
begin
  FRouter.Mode := llhLatestFrameLowLatencyBypass;
  RebuildHubScene;
  RefreshView;
end;

procedure TLiveLinkHubRouterForm.BtnUnsyncedDriftClick(Sender: TObject);
begin
  FRouter.Mode := llhUnsyncedWallClockDriftDesync;
  RebuildHubScene;
  RefreshView;
end;

procedure TLiveLinkHubRouterForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

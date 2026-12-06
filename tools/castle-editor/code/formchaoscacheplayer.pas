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

{ Unreal Engine 5.5 `Chaos Caching` (`AChaosCacheManager` &
  `UChaosCacheCollection`) Deterministic Destruction Scrub & Kinematic Playback
  Studio (@link(TChaosCachePlayerForm) — Phase 452). }
unit FormChaosCachePlayer;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolChaosCachePlayer;

type
  TChaosCacheModifiedCallback = procedure(const UndoComment: String) of object;

  TChaosCachePlayerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TChaosCacheModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPlayer: TChaosCacheCollectionPlayer;
    FLastReport: TChaosCachePlayerReport;

    FLblSummary: TLabel;
    FPaintCache: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCacheScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCacheTimelineAndTracks(Sender: TObject);

    procedure BtnMidCollapsePlayClick(Sender: TObject);
    procedure BtnReverseRewindClick(Sender: TObject);
    procedure BtnSettledRecordClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TChaosCacheModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TChaosCachePlayerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TChaosCacheModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPlayer := TChaosCacheCollectionPlayer.Create;

  Caption := 'UE 5.5 Chaos Caching (AChaosCacheManager & UChaosCacheCollection) Studio (Phase 452)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCacheScene;
  RefreshView;
end;

destructor TChaosCachePlayerForm.Destroy;
begin
  FreeAndNil(FPlayer);
  inherited Destroy;
end;

procedure TChaosCachePlayerForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TChaosCachePlayerForm.BuildUi;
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

  AddBtn('Play Mid-Collapse (1.40s)', @BtnMidCollapsePlayClick);
  AddBtn('Reverse Rewind Scrub (0.65s)', @BtnReverseRewindClick);
  AddBtn('Record Settled Rubble (3.60s)', @BtnSettledRecordClick);
  AddBtn('Copy ChaosCache Report', @BtnCopyReportClick);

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
    'UE 5.5 Chaos Caching (AChaosCacheManager) — Hermite Bone Transform Tracks + FBreakingEventData Scrub';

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

  FPaintCache := TPaintBox.Create(Self);
  FPaintCache.Parent := PnlCenter;
  FPaintCache.Align := alClient;
  FPaintCache.OnPaint := @PaintCacheTimelineAndTracks;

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

procedure TChaosCachePlayerForm.RebuildCacheScene;
begin
  FLastReport := FPlayer.ScrubChaosCache;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPlayer.SpawnCachedDestructionInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(3.15, 2.85, 4.45),
      Vector3(-0.52, -0.38, -0.76).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FPlayer.SpawnCachedDestructionInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Scrub Chaos Cache Collection');
  end;
end;

procedure TChaosCachePlayerForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Playhead: %.2fs / %.2fs | Broken: %d/16 | Break Events: %d | CPU Saved: %.1f%% (0.09 ms)',
    [FLastReport.ScrubTimeSec,
     FLastReport.ClipDurationSec,
     FLastReport.BrokenReleasedCount,
     FLastReport.TriggeredBreakEvents,
     FLastReport.PhysicsCpuSavedPct]);

  FMemoReport.Lines.Text :=
    TChaosCacheCollectionPlayer.BuildMarkdownReport(FLastReport, FPlayer);
  FPaintCache.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TChaosCachePlayerForm.PaintCacheTimelineAndTracks(Sender: TObject);
const
  EventTimes: array[0..2] of Single = (0.42, 1.15, 2.08);
var
  C: TCanvas;
  W, H, I, BoxL, BoxW, PlayX, EvX, RelX, YRow, YCursor: Integer;
  Tr: TChaosCachedBoneTrack;
begin
  C := FPaintCache.Canvas;
  W := FPaintCache.Width;
  H := FPaintCache.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  BoxL := 20;
  BoxW := W - 40;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(BoxL, 10, 'UChaosCacheCollection Timeline (0.00s .. 4.00s @ 60Hz):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(54, 64, 80);
  C.Rectangle(BoxL, 36, BoxL + BoxW, 344);

  C.ClipRect := Rect(BoxL + 1, 37, BoxL + BoxW - 1, 343);
  C.Clipping := True;

  for I := 0 to 11 do
  begin
    Tr := FPlayer.GetBoneTrack(I);
    YRow := 48 + I * 24;
    RelX := BoxL + Round((Tr.BreakReleaseSec / 4.0) * BoxW);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(36, 76, 118);
    C.FillRect(BoxL + 4, YRow, RelX, YRow + 16);

    C.Brush.Color := RGBToColor(198, 108, 42);
    C.FillRect(RelX, YRow, BoxL + BoxW - 4, YRow + 16);

    C.Brush.Style := bsClear;
    C.Font.Size := 7;
    C.Font.Style := [];
    C.Font.Color := RGBToColor(238, 244, 252);
    C.TextOut(BoxL + 10, YRow + 1, Format('%s (Break %.2fs)', [Tr.BoneChunkName, Tr.BreakReleaseSec]));
  end;

  for I := 0 to 2 do
  begin
    EvX := BoxL + Round((EventTimes[I] / 4.0) * BoxW);
    C.Pen.Color := RGBToColor(250, 214, 62);
    C.Line(EvX, 38, EvX, 342);
  end;

  PlayX := BoxL + Round((FLastReport.ScrubTimeSec / 4.0) * BoxW);
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(72, 246, 158);
  C.Line(PlayX, 38, PlayX, 342);
  C.Pen.Width := 1;
  C.Clipping := False;

  YCursor := 362;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(BoxL, YCursor, 'Cached Observed Bone Channels (ECacheMode::Play):');
  Inc(YCursor, 26);

  for I := 0 to 4 do
  begin
    Tr := FPlayer.GetBoneTrack(I * 3);
    C.Brush.Style := bsSolid;
    if Tr.IsBrokenFree then
    begin
      C.Brush.Color := RGBToColor(46, 32, 22);
      C.Pen.Color := RGBToColor(242, 148, 56);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 168, 238);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 54);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  [%s]',
      [Tr.BoneChunkName, BoolToStr(Tr.IsBrokenFree, 'DYNAMIC_CACHED', 'SLEEPING_INTACT')]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(192, 212, 234);
    C.TextOut(28, YCursor + 28, Format('Pos: (%.2f, %.2f, %.2f) m  |  Hermite Keys: %d',
      [Tr.CachedPosition.X, Tr.CachedPosition.Y, Tr.CachedPosition.Z, Tr.KeyframesCompressed]));

    Inc(YCursor, 62);
  end;
end;

procedure TChaosCachePlayerForm.BtnMidCollapsePlayClick(Sender: TObject);
begin
  FPlayer.ModePreset := ccmpPlayMidCollapse1400ms;
  RebuildCacheScene;
  RefreshView;
end;

procedure TChaosCachePlayerForm.BtnReverseRewindClick(Sender: TObject);
begin
  FPlayer.ModePreset := ccmpReverseRewind0650ms;
  RebuildCacheScene;
  RefreshView;
end;

procedure TChaosCachePlayerForm.BtnSettledRecordClick(Sender: TObject);
begin
  FPlayer.ModePreset := ccmpLiveRecordSettled3600ms;
  RebuildCacheScene;
  RefreshView;
end;

procedure TChaosCachePlayerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

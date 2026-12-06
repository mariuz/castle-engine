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

{ Unreal Engine 5.5 `Asset Audit` (`UAssetManager`), `UPrimaryAssetLabel`
  `pakchunk0..5` Progressive Install Partitioner & Hard-Reference Leak Studio
  (@link(TAssetAuditPakchunkForm) — Phase 460, **180 UE Studios Milestone**). }
unit FormAssetAuditPakchunk;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolAssetAuditPakchunk;

type
  TAssetAuditPakchunkModifiedCallback = procedure(const UndoComment: String) of object;

  TAssetAuditPakchunkForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TAssetAuditPakchunkModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPart: TAssetAuditPakchunkPartitioner;
    FLastReport: TAssetAuditPakchunkReport;

    FLblSummary: TLabel;
    FPaintPak: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPakScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPakchunkBuckets(Sender: TObject);

    procedure BtnHardRefLeakAuditClick(Sender: TObject);
    procedure BtnCleanSoftPtrFixClick(Sender: TObject);
    procedure BtnCdnDeltaManifestClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TAssetAuditPakchunkModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAssetAuditPakchunkForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TAssetAuditPakchunkModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPart := TAssetAuditPakchunkPartitioner.Create;

  Caption := 'UE 5.5 Asset Audit & UPrimaryAssetLabel Pakchunk Studio — 180 UE Studios (Phase 460)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPakScene;
  RefreshView;
end;

destructor TAssetAuditPakchunkForm.Destroy;
begin
  FreeAndNil(FPart);
  inherited Destroy;
end;

procedure TAssetAuditPakchunkForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TAssetAuditPakchunkForm.BuildUi;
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

  AddBtn('Audit Hard-Ref Leak (pakchunk0!)', @BtnHardRefLeakAuditClick);
  AddBtn('Convert to TSoftObjectPtr (Clean)', @BtnCleanSoftPtrFixClick);
  AddBtn('ChunkDownloader HTTP Delta', @BtnCdnDeltaManifestClick);
  AddBtn('Copy AssetAudit Report', @BtnCopyReportClick);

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
    'UE 5.5 Asset Audit + UPrimaryAssetLabel — pakchunk0..5 PlayGo Partitioner + 180-Studio Milestone';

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

  FPaintPak := TPaintBox.Create(Self);
  FPaintPak.Parent := PnlCenter;
  FPaintPak.Align := alClient;
  FPaintPak.OnPaint := @PaintPakchunkBuckets;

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

procedure TAssetAuditPakchunkForm.RebuildPakScene;
begin
  FLastReport := FPart.AuditPakchunkPartition;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPart.SpawnPakchunkContainersInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.75, 2.35, 4.95),
      Vector3(-0.14, -0.28, -0.95).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FPart.SpawnPakchunkContainersInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit Asset Pakchunk Partition');
  end;
end;

procedure TAssetAuditPakchunkForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'PlayGo Bootstrap: %.0f MB | Total: %.0f MB | Hard-Ref Leaks: %d (%.0f MB) | 180 UE Studios',
    [FLastReport.InitialPlayGoChunk0MB,
     FLastReport.TotalShippingInstallMB,
     FLastReport.CrossChunkLeakCount,
     FLastReport.LeakedIntoChunk0MB]);

  FMemoReport.Lines.Text :=
    TAssetAuditPakchunkPartitioner.BuildMarkdownReport(FLastReport, FPart);
  FPaintPak.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TAssetAuditPakchunkForm.PaintPakchunkBuckets(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  B: TPakchunkBucketEntry;
begin
  C := FPaintPak.Canvas;
  W := FPaintPak.Width;
  H := FPaintPak.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'UPrimaryAssetLabel pakchunk0..5 Dependency & Leak Audit:');
  Inc(YCursor, 28);

  for I := 0 to 5 do
  begin
    B := FPart.GetChunkBucket(I);
    C.Brush.Style := bsSolid;
    if B.HardRefLeakedMB > 0.1 then
    begin
      C.Brush.Color := RGBToColor(56, 24, 28);
      C.Pen.Color := RGBToColor(248, 82, 86);
    end else
    if I <= 1 then
    begin
      C.Brush.Color := RGBToColor(22, 40, 32);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 174, 242);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 90);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 8, Format('%s  [Prio %d]', [B.ChunkLabelName, B.PriorityRule]));

    C.Font.Style := [];
    if B.HardRefLeakedMB > 0.1 then
      C.Font.Color := RGBToColor(252, 134, 134)
    else
      C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, Format('%s  |  Packages: %d',
      [B.InstallStageDesc, B.AssetPackageCount]));
    C.TextOut(28, YCursor + 46, Format('Size: %.0f MB  |  Hard-Ref Leak Pulled: %.0f MB',
      [B.CompressedSizeMB, B.HardRefLeakedMB]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 68, W - 32, YCursor + 80);
    BarW := Round(EnsureRange(B.CompressedSizeMB / 3200.0, 0.03, 1.0) * (W - 60));
    if B.HardRefLeakedMB > 0.1 then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else if I <= 1 then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 68, 28 + BarW, YCursor + 80);

    Inc(YCursor, 100);
  end;
end;

procedure TAssetAuditPakchunkForm.BtnHardRefLeakAuditClick(Sender: TObject);
begin
  FPart.Mode := pamHardRefLeakIntoChunk0;
  RebuildPakScene;
  RefreshView;
end;

procedure TAssetAuditPakchunkForm.BtnCleanSoftPtrFixClick(Sender: TObject);
begin
  FPart.Mode := pamSoftObjectPtrCleanSplit;
  RebuildPakScene;
  RefreshView;
end;

procedure TAssetAuditPakchunkForm.BtnCdnDeltaManifestClick(Sender: TObject);
begin
  FPart.Mode := pamChunkDownloaderHttpDelta;
  RebuildPakScene;
  RefreshView;
end;

procedure TAssetAuditPakchunkForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

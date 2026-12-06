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

{ Unreal Engine 5.5 Automated `PSO Precaching` (`FPSOPrecacheManager`) &
  Bundled `.upipelinecache` First-Draw Shader Hitch Eliminator Studio
  (@link(TPsoPrecacheBundlingForm) — Phase 454). }
unit FormPsoPrecacheBundling;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPsoPrecacheBundling;

type
  TPsoPrecacheModifiedCallback = procedure(const UndoComment: String) of object;

  TPsoPrecacheBundlingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPsoPrecacheModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAuditor: TPsoPrecacheBundleAuditor;
    FLastReport: TPsoPrecacheBundleReport;

    FLblSummary: TLabel;
    FPaintPso: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPsoScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPsoBucketsAndHitches(Sender: TObject);

    procedure BtnHybridZeroHitchClick(Sender: TObject);
    procedure BtnAsyncProxyOnlyClick(Sender: TObject);
    procedure BtnColdStutterClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPsoPrecacheModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPsoPrecacheBundlingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPsoPrecacheModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAuditor := TPsoPrecacheBundleAuditor.Create;

  Caption := 'UE 5.5 Automated PSO Precaching & .upipelinecache Studio (Phase 454)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPsoScene;
  RefreshView;
end;

destructor TPsoPrecacheBundlingForm.Destroy;
begin
  FreeAndNil(FAuditor);
  inherited Destroy;
end;

procedure TPsoPrecacheBundlingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPsoPrecacheBundlingForm.BuildUi;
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

  AddBtn('Hybrid .upipelinecache + Async', @BtnHybridZeroHitchClick);
  AddBtn('Runtime Async + Proxy Skip', @BtnAsyncProxyOnlyClick);
  AddBtn('Cold Driver Stutter (PSO Off)', @BtnColdStutterClick);
  AddBtn('Copy PSO Report', @BtnCopyReportClick);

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
    'UE 5.5 Automated PSO Precaching (FPSOPrecacheManager) — VertexFactory x ShaderMap + .upipelinecache';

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

  FPaintPso := TPaintBox.Create(Self);
  FPaintPso.Parent := PnlCenter;
  FPaintPso.Align := alClient;
  FPaintPso.OnPaint := @PaintPsoBucketsAndHitches;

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

procedure TPsoPrecacheBundlingForm.RebuildPsoScene;
begin
  FLastReport := FAuditor.AuditPsoPrecaching;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAuditor.SpawnPsoFrameTimelineInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.65, 2.15, 4.85),
      Vector3(-0.12, -0.24, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAuditor.SpawnPsoFrameTimelineInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit PSO Precache Coverage');
  end;
end;

procedure TPsoPrecacheBundlingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Precached: %d/%d (%.1f%%) | Sync Misses: %d | Worst Hitch: %.2f ms | Bundle: %.1f MB',
    [FLastReport.PrecachedBeforeDrawCount,
     FLastReport.TotalPsoPermutations,
     FLastReport.PrecacheCoveragePct,
     FLastReport.ColdDriverMissCount,
     FLastReport.WorstFrameHitchMs,
     FLastReport.BundledCacheDiskMB]);

  FMemoReport.Lines.Text :=
    TPsoPrecacheBundleAuditor.BuildMarkdownReport(FLastReport, FAuditor);
  FPaintPso.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPsoPrecacheBundlingForm.PaintPsoBucketsAndHitches(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  B: TPsoVertexFactoryBucket;
begin
  C := FPaintPso.Canvas;
  W := FPaintPso.Width;
  H := FPaintPso.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'FPSOPrecacheManager VertexFactory x ShaderMap Families:');
  Inc(YCursor, 26);

  for I := 0 to 7 do
  begin
    B := FAuditor.GetBucket(I);
    C.Brush.Style := bsSolid;
    if B.ColdSyncMissCount > 0 then
    begin
      C.Brush.Color := RGBToColor(54, 24, 28);
      C.Pen.Color := RGBToColor(248, 82, 86);
    end else
    if B.UsesDefaultMaterialProxy then
    begin
      C.Brush.Color := RGBToColor(48, 38, 20);
      C.Pen.Color := RGBToColor(242, 182, 54);
    end else
    begin
      C.Brush.Color := RGBToColor(22, 38, 32);
      C.Pen.Color := RGBToColor(62, 214, 142);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 68);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, B.BucketName);

    C.Font.Style := [];
    if B.ColdSyncMissCount > 0 then
      C.Font.Color := RGBToColor(252, 134, 134)
    else
      C.Font.Color := RGBToColor(186, 224, 202);
    C.TextOut(28, YCursor + 25, Format('Ready: %d / %d PSOs  |  Sync Misses: %d  |  Hitch: %.2f ms',
      [B.PrecachedReadyCount, B.PermutationCount, B.ColdSyncMissCount, B.PeakFirstDrawHitchMs]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 58);
    BarW := Round(EnsureRange(B.PrecachedReadyCount / Max(1, B.PermutationCount), 0.04, 1.0) * (W - 60));
    if B.ColdSyncMissCount > 0 then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else if B.UsesDefaultMaterialProxy then
      C.Brush.Color := RGBToColor(242, 178, 52)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 58);

    Inc(YCursor, 76);
  end;
end;

procedure TPsoPrecacheBundlingForm.BtnHybridZeroHitchClick(Sender: TObject);
begin
  FAuditor.Strategy := ppsHybridBundledPlusAsyncPrecache;
  RebuildPsoScene;
  RefreshView;
end;

procedure TPsoPrecacheBundlingForm.BtnAsyncProxyOnlyClick(Sender: TObject);
begin
  FAuditor.Strategy := ppsRuntimeAsyncProxyFallbackOnly;
  RebuildPsoScene;
  RefreshView;
end;

procedure TPsoPrecacheBundlingForm.BtnColdStutterClick(Sender: TObject);
begin
  FAuditor.Strategy := ppsDisabledColdFirstDrawStalls;
  RebuildPsoScene;
  RefreshView;
end;

procedure TPsoPrecacheBundlingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

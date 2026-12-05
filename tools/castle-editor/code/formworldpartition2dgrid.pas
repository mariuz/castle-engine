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

{ Unreal Engine 5.5 World Partition 2D Editor Map, Region Loader & Multi-Grid
  Previewer Studio (@link(TWorldPartition2dGridForm) —
  `SWorldPartitionEditorGrid2D` Parity, Phase 429). }
unit FormWorldPartition2dGrid;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolWorldPartition2dGrid;

type
  TWorldPartition2dGridModifiedCallback = procedure(const UndoComment: String) of object;

  TWorldPartition2dGridForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TWorldPartition2dGridModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAuditor: TWorldPartition2dGridAuditor;
    FLastReport: TWp2dGridAuditReport;

    FLblSummary: TLabel;
    FPaintGrid2D: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGridScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintWorldPartition2dMap(Sender: TObject);

    procedure BtnCombinedGridClick(Sender: TObject);
    procedure BtnMainGridOnlyClick(Sender: TObject);
    procedure BtnToggleMarqueePinClick(Sender: TObject);
    procedure BtnAdvanceStreamingSourceClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TWorldPartition2dGridModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TWorldPartition2dGridForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TWorldPartition2dGridModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAuditor := TWorldPartition2dGridAuditor.Create;

  Caption := 'UE 5.5 World Partition 2D Editor Map, Region Loader & Multi-Grid Previewer Studio (Phase 429)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGridScene;
  RefreshView;
end;

destructor TWorldPartition2dGridForm.Destroy;
begin
  FreeAndNil(FAuditor);
  inherited Destroy;
end;

procedure TWorldPartition2dGridForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TWorldPartition2dGridForm.BuildUi;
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

  AddBtn('Multi-Grid (128m+512m)', @BtnCombinedGridClick);
  AddBtn('MainGrid 128m Only', @BtnMainGridOnlyClick);
  AddBtn('Toggle Load Region Box', @BtnToggleMarqueePinClick);
  AddBtn('Move Streaming Source', @BtnAdvanceStreamingSourceClick);
  AddBtn('Copy WP Report', @BtnCopyReportClick);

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
    'UE 5.5 World Partition 2D Editor Grid (SWorldPartitionEditorGrid2D) — Marquee Load Region, 128m/512m Multi-Grid + Velocity Capsule';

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

  FPaintGrid2D := TPaintBox.Create(Self);
  FPaintGrid2D.Parent := PnlCenter;
  FPaintGrid2D.Align := alClient;
  FPaintGrid2D.OnPaint := @PaintWorldPartition2dMap;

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

procedure TWorldPartition2dGridForm.RebuildGridScene;
begin
  FLastReport := FAuditor.EvaluateWorldPartitionGrid;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAuditor.SpawnWorldPartitionGridInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 4.85, 5.35),
      Vector3(0.0, -0.68, -0.73).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAuditor.SpawnWorldPartitionGridInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Audit World Partition 2D Grid');
  end;
end;

procedure TWorldPartition2dGridForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Stream: %d | Pinned: %d | HLOD1: %d | Culled: %d | RAM: %.0f / %.0f MB (%.1f%% Saved)',
    [TWorldPartition2dGridAuditor.GridLayerTitle(FLastReport.ActiveGridLayer),
     FLastReport.StreamingActiveCellCount,
     FLastReport.EditorPinnedCellCount,
     FLastReport.HlodVistaCellCount,
     FLastReport.UnloadedCulledCellCount,
     FLastReport.ResidentMemoryMB,
     FLastReport.UnstreamedFullWorldMB,
     FLastReport.MemorySavedPercent]);

  FMemoReport.Lines.Text :=
    TWorldPartition2dGridAuditor.BuildMarkdownReport(FLastReport, FAuditor);
  FPaintGrid2D.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TWorldPartition2dGridForm.PaintWorldPartition2dMap(Sender: TObject);
var
  C: TCanvas;
  W, H, LeftX, TopY, CellPx, CX, CZ, X0, Y0, SX, SY, LX, LY, Rpx, YCursor: Integer;
  Cell: TWpGridCellInfo;

  function WorldToPxX(const WX: Single): Integer;
  begin
    Result := LeftX + Round(((WX + 512.0) / 1024.0) * (8 * CellPx));
  end;

  function WorldToPxY(const WZ: Single): Integer;
  begin
    Result := TopY + Round(((WZ + 512.0) / 1024.0) * (8 * CellPx));
  end;

begin
  C := FPaintGrid2D.Canvas;
  W := FPaintGrid2D.Width;
  H := FPaintGrid2D.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  LeftX := 32;
  TopY := 38;
  CellPx := 52;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(LeftX, 10, 'SWorldPartitionEditorGrid2D (8x8 = 1024m x 1024m Spatial Hash):');

  for CZ := 0 to 7 do
    for CX := 0 to 7 do
    begin
      Cell := FAuditor.GetCell(CX, CZ);
      X0 := LeftX + CX * CellPx;
      Y0 := TopY + CZ * CellPx;

      C.Brush.Style := bsSolid;
      case Cell.Residency of
        wcrsStreamingSourceActive: C.Brush.Color := RGBToColor(46, 178, 106);
        wcrsEditorRegionPinned:    C.Brush.Color := RGBToColor(42, 134, 212);
        wcrsHlodVistaProxy:        C.Brush.Color := RGBToColor(58, 76, 138);
      else
        C.Brush.Color := RGBToColor(28, 32, 38);
      end;
      C.Pen.Color := RGBToColor(16, 18, 22);
      C.Rectangle(X0, Y0, X0 + CellPx - 1, Y0 + CellPx - 1);

      C.Brush.Style := bsClear;
      C.Font.Style := [];
      C.Font.Size := 8;
      C.Font.Color := RGBToColor(228, 234, 244);
      C.TextOut(X0 + 5, Y0 + 6, Format('%d,%d', [CX - 4, CZ - 4]));
      C.TextOut(X0 + 5, Y0 + 24, Format('%dA', [Cell.SpatiallyLoadedActors]));
    end;

  { Marquee Load Region Selection Box }
  if FAuditor.MarqueePinEnabled then
  begin
    C.Brush.Style := bsClear;
    C.Pen.Width := 2;
    C.Pen.Color := RGBToColor(96, 218, 255);
    C.Rectangle(
      LeftX + FAuditor.PinMinX * CellPx - 1,
      TopY + FAuditor.PinMinZ * CellPx - 1,
      LeftX + (FAuditor.PinMaxX + 1) * CellPx,
      TopY + (FAuditor.PinMaxZ + 1) * CellPx);
    C.Pen.Width := 1;
  end;

  { Streaming Source + Velocity Look-Ahead Capsule Overlay }
  SX := WorldToPxX(FAuditor.SourcePosXZ.X);
  SY := WorldToPxY(FAuditor.SourcePosXZ.Y);
  LX := WorldToPxX(FLastReport.LookAheadTargetPos.X);
  LY := WorldToPxY(FLastReport.LookAheadTargetPos.Z);
  Rpx := Round((FAuditor.LoadingRangeM / 1024.0) * (8 * CellPx));

  C.Brush.Style := bsClear;
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(250, 206, 62);
  C.Ellipse(SX - Rpx, SY - Rpx, SX + Rpx, SY + Rpx);
  C.Pen.Color := RGBToColor(252, 142, 48);
  C.Ellipse(LX - Rpx, LY - Rpx, LX + Rpx, LY + Rpx);
  C.Line(SX, SY, LX, LY);
  C.Pen.Width := 1;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(255, 220, 74);
  C.Ellipse(SX - 6, SY - 6, SX + 6, SY + 6);

  { Legend & Audit Telemetry Footer }
  YCursor := TopY + 8 * CellPx + 18;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(LeftX, YCursor, 'Legend: [Emerald = Stream Active] [Cyan = Editor Load Region] [Blue = HLOD1]');
  Inc(YCursor, 24);
  C.Font.Style := [];
  C.Font.Color := RGBToColor(220, 228, 240);
  C.TextOut(LeftX, YCursor, Format(
    'Resident Memory: %.1f MB / %.1f MB (%.1f%% Culled) | SpatiallyLoaded Actors: %d',
    [FLastReport.ResidentMemoryMB, FLastReport.UnstreamedFullWorldMB,
     FLastReport.MemorySavedPercent, FLastReport.SpatiallyLoadedActorCount]));
end;

procedure TWorldPartition2dGridForm.BtnCombinedGridClick(Sender: TObject);
begin
  FAuditor.ActiveGridLayer := wglpCombinedMultiGrid;
  RebuildGridScene;
  RefreshView;
end;

procedure TWorldPartition2dGridForm.BtnMainGridOnlyClick(Sender: TObject);
begin
  FAuditor.ActiveGridLayer := wglpMainGrid128m;
  RebuildGridScene;
  RefreshView;
end;

procedure TWorldPartition2dGridForm.BtnToggleMarqueePinClick(Sender: TObject);
begin
  FAuditor.MarqueePinEnabled := not FAuditor.MarqueePinEnabled;
  RebuildGridScene;
  RefreshView;
end;

procedure TWorldPartition2dGridForm.BtnAdvanceStreamingSourceClick(Sender: TObject);
begin
  FAuditor.SourcePosXZ := Vector2(
    -180.0 + Frac((FAuditor.SourcePosXZ.X + 290.0) / 520.0) * 420.0,
    -160.0 + Frac((FAuditor.SourcePosXZ.Y + 260.0) / 480.0) * 380.0);
  RebuildGridScene;
  RefreshView;
end;

procedure TWorldPartition2dGridForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

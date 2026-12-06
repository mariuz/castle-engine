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

{ Unreal Engine 5.5 `Lumen` OBB Mesh Card Generator, `Surface Cache` Atlas &
  Pink Missing-Card Coverage Studio (@link(TLumenCardAtlasForm) — Phase 449). }
unit FormLumenCardAtlas;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolLumenCardAtlas;

type
  TLumenCardAtlasModifiedCallback = procedure(const UndoComment: String) of object;

  TLumenCardAtlasForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TLumenCardAtlasModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FInsp: TLumenCardAtlasInspector;
    FLastReport: TLumenCardAtlasReport;

    FLblSummary: TLabel;
    FPaintCards: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildLumenScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSurfaceCacheAtlasAndCoverage(Sender: TObject);

    procedure BtnModularCleanClick(Sender: TObject);
    procedure BtnKitbashPinkClick(Sender: TObject);
    procedure BtnHero12CardsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TLumenCardAtlasModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TLumenCardAtlasForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TLumenCardAtlasModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FInsp := TLumenCardAtlasInspector.Create;

  Caption := 'UE 5.5 Lumen OBB Mesh Cards & Surface Cache Coverage Studio (Phase 449)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildLumenScene;
  RefreshView;
end;

destructor TLumenCardAtlasForm.Destroy;
begin
  FreeAndNil(FInsp);
  inherited Destroy;
end;

procedure TLumenCardAtlasForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TLumenCardAtlasForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 195;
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

  AddBtn('Modular Clean (6 Cards)', @BtnModularCleanClick);
  AddBtn('Merged Kitbash (Pink Gaps!)', @BtnKitbashPinkClick);
  AddBtn('Hero OBB Statue (12 Cards)', @BtnHero12CardsClick);
  AddBtn('Copy Lumen Card Report', @BtnCopyReportClick);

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
    'UE 5.5 Lumen Surface Cache & Mesh Cards (FLumenCardBuildData) — 4096x4096 Card Atlas + Pink Missing-Card Audit';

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

  FPaintCards := TPaintBox.Create(Self);
  FPaintCards.Parent := PnlCenter;
  FPaintCards.Align := alClient;
  FPaintCards.OnPaint := @PaintSurfaceCacheAtlasAndCoverage;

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

procedure TLumenCardAtlasForm.RebuildLumenScene;
begin
  FLastReport := FInsp.InspectLumenSurfaceCards;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FInsp.SpawnLumenCardBoxesInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.95, 2.85, 3.85),
      Vector3(-0.56, -0.38, -0.74).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FInsp.SpawnLumenCardBoxesInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Inspect Lumen Surface Cards');
  end;
end;

procedure TLumenCardAtlasForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Cards: %d/%d | Covered: %.1f%% | Pink Uncovered: %.1f%% | Atlas Packed: %.1f%%',
    [FLastReport.GeneratedCardCount,
     FLastReport.MaxLumenMeshCards,
     FLastReport.CoveredSurfaceAreaPct,
     FLastReport.PinkUncoveredAreaPct,
     FLastReport.AtlasOccupancyPct]);

  FMemoReport.Lines.Text :=
    TLumenCardAtlasInspector.BuildMarkdownReport(FLastReport, FInsp);
  FPaintCards.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TLumenCardAtlasForm.PaintSurfaceCacheAtlasAndCoverage(Sender: TObject);
var
  C: TCanvas;
  W, H, I, AtlL, AtlT, AtlW, AtlH, X0, Y0, X1, Y1, CovW, YCursor: Integer;
  Cd: TLumenSurfaceCardRect;
begin
  C := FPaintCards.Canvas;
  W := FPaintCards.Width;
  H := FPaintCards.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  AtlL := 20;
  AtlT := 36;
  AtlW := W - 40;
  AtlH := 306;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(AtlL, 10, '4096x4096 Lumen Surface Cache Atlas (Albedo + Radiosity):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(58, 68, 84);
  C.Rectangle(AtlL, AtlT, AtlL + AtlW, AtlT + AtlH);

  for I := 0 to FLastReport.GeneratedCardCount - 1 do
  begin
    Cd := FInsp.GetCardRect(I);
    X0 := AtlL + Round((Cd.AtlasX / 4096.0) * AtlW);
    Y0 := AtlT + Round((Cd.AtlasY / 3072.0) * AtlH);
    X1 := AtlL + Round(((Cd.AtlasX + Cd.AtlasW) / 4096.0) * AtlW);
    Y1 := AtlT + Round(((Cd.AtlasY + Cd.AtlasH) / 3072.0) * AtlH);

    C.Brush.Style := bsSolid;
    if I < 6 then
    begin
      C.Brush.Color := RGBToColor(32, 78, 126);
      C.Pen.Color := RGBToColor(84, 186, 252);
    end else
    begin
      C.Brush.Color := RGBToColor(78, 62, 24);
      C.Pen.Color := RGBToColor(248, 202, 68);
    end;
    C.Rectangle(X0, Y0, X1, Y1);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(X0 + 5, Y0 + 6, Copy(Cd.AxisLabel, 1, 14));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 224, 248);
    C.TextOut(X0 + 5, Y0 + 24, Format('%.0f%% | %.0f lx',
      [Cd.ValidTexelCoveragePct, Cd.DirectRadiosityLux]));
  end;

  YCursor := AtlT + AtlH + 22;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(AtlL, YCursor, 'Show -> Visualize -> Lumen -> Surface Cache Coverage:');
  Inc(YCursor, 28);

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(238, 42, 184); { Magenta/Pink uncovered bar background }
  C.FillRect(AtlL, YCursor, AtlL + AtlW, YCursor + 28);

  CovW := Round((FLastReport.CoveredSurfaceAreaPct / 100.0) * AtlW);
  C.Brush.Color := RGBToColor(52, 206, 132);
  C.FillRect(AtlL, YCursor, AtlL + CovW, YCursor + 28);

  Inc(YCursor, 40);
  C.Brush.Style := bsClear;
  C.Font.Style := [];
  C.Font.Color := RGBToColor(230, 236, 246);
  C.TextOut(AtlL, YCursor, Format(
    'Valid Cache (Green): %.1f%% | Pink Uncovered: %.1f%% (%d Warn)',
    [FLastReport.CoveredSurfaceAreaPct,
     FLastReport.PinkUncoveredAreaPct,
     FLastReport.PinkKitbashWarningCount]));
end;

procedure TLumenCardAtlasForm.BtnModularCleanClick(Sender: TObject);
begin
  FInsp.ActivePreset := lmkpModularSeparatedWallsClean;
  FInsp.MaxLumenMeshCards := 12;
  RebuildLumenScene;
  RefreshView;
end;

procedure TLumenCardAtlasForm.BtnKitbashPinkClick(Sender: TObject);
begin
  FInsp.ActivePreset := lmkpKitbashMergedInteriorPinkGaps;
  RebuildLumenScene;
  RefreshView;
end;

procedure TLumenCardAtlasForm.BtnHero12CardsClick(Sender: TObject);
begin
  FInsp.ActivePreset := lmkpTwelveCardHighDetailHero;
  FInsp.MaxLumenMeshCards := 12;
  RebuildLumenScene;
  RefreshView;
end;

procedure TLumenCardAtlasForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

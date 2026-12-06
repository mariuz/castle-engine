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

{ Unreal Engine 5.5 `ULandscapeGrassType` Async Weightmap Sub-Tiles & Nanite
  `WPO` Distance Auto-Disable Studio (@link(TLandscapeGrassWpoForm) —
  Phase 442). }
unit FormLandscapeGrassWpo;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolLandscapeGrassWpo;

type
  TLandscapeGrassWpoModifiedCallback = procedure(const UndoComment: String) of object;

  TLandscapeGrassWpoForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TLandscapeGrassWpoModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FBuilder: TLandscapeGrassWpoBuilder;
    FLastReport: TLandscapeGrassWpoReport;

    FLblSummary: TLabel;
    FPaintGrass: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGrassScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintGrassSubTileGridAndVarieties(Sender: TObject);

    procedure BtnCyclePresetClick(Sender: TObject);
    procedure BtnCycleWpoDistClick(Sender: TObject);
    procedure BtnToggleWpoGuardClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TLandscapeGrassWpoModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TLandscapeGrassWpoForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TLandscapeGrassWpoModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FBuilder := TLandscapeGrassWpoBuilder.Create;

  Caption := 'UE 5.5 ULandscapeGrassType Sub-Tiles & Nanite WPO Distance Cutoff Studio (Phase 442)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGrassScene;
  RefreshView;
end;

destructor TLandscapeGrassWpoForm.Destroy;
begin
  FreeAndNil(FBuilder);
  inherited Destroy;
end;

procedure TLandscapeGrassWpoForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TLandscapeGrassWpoForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 185;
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

  AddBtn('Cycle GrassType Asset', @BtnCyclePresetClick);
  AddBtn('Cycle WPO Cutoff (22/32/54m)', @BtnCycleWpoDistClick);
  AddBtn('Toggle Nanite WPO Guard', @BtnToggleWpoGuardClick);
  AddBtn('Copy Grass Report', @BtnCopyReportClick);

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
    'UE 5.5 ULandscapeGrassType + Nanite Foliage WPO Cutoff — Async 8x8 Sub-Tiles + VSM Cache Guard';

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

  FPaintGrass := TPaintBox.Create(Self);
  FPaintGrass.Parent := PnlCenter;
  FPaintGrass.Align := alClient;
  FPaintGrass.OnPaint := @PaintGrassSubTileGridAndVarieties;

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

procedure TLandscapeGrassWpoForm.RebuildGrassScene;
begin
  FLastReport := FBuilder.EvaluateGrassSubTiles;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FBuilder.SpawnLandscapeGrassInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.85, 5.10),
      Vector3(0.0, -0.60, -0.80).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FBuilder.SpawnLandscapeGrassInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate LandscapeGrass Nanite WPO');
  end;
end;

procedure TLandscapeGrassWpoForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | WPO Disable: %.0fm | Instances: %d | VSM Saved: %.1f%%',
    [TLandscapeGrassWpoBuilder.PresetTitle(FLastReport.ActivePreset),
     FLastReport.WpoDisableRadiusM,
     FLastReport.TotalGrassInstances,
     FLastReport.VsmPageInvalidationsSavedPct]);

  FMemoReport.Lines.Text :=
    TLandscapeGrassWpoBuilder.BuildMarkdownReport(FLastReport, FBuilder);
  FPaintGrass.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TLandscapeGrassWpoForm.PaintGrassSubTileGridAndVarieties(Sender: TObject);
var
  C: TCanvas;
  W, H, X, Z, GridL, GridT, CellS, I, BarW, YCursor: Integer;
  St: TGrassSubTileStatus;
  V: TGrassVarietySpec;
begin
  C := FPaintGrass.Canvas;
  W := FPaintGrass.Width;
  H := FPaintGrass.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '8x8 Grass Sub-Tiles (Green=WPO Wind, Blue=Static VSM, Gold=Fade):');

  GridL := 46;
  GridT := 38;
  CellS := 42;

  for Z := 0 to 7 do
    for X := 0 to 7 do
    begin
      St := FBuilder.GetSubTileStatus(X, Z);
      C.Brush.Style := bsSolid;
      case St of
        gstsActiveWpoAnimated:       C.Brush.Color := RGBToColor(42, 184, 98);
        gstsStaticNaniteWpoDisabled: C.Brush.Color := RGBToColor(46, 134, 218);
        gstsDitherFadeCullRing:      C.Brush.Color := RGBToColor(214, 158, 44);
        gstsCulledBeyondEndDist:     C.Brush.Color := RGBToColor(40, 44, 52);
      end;
      C.Pen.Color := RGBToColor(24, 28, 34);
      C.Rectangle(
        GridL + X * CellS,
        GridT + Z * CellS,
        GridL + (X + 1) * CellS - 2,
        GridT + (Z + 1) * CellS - 2);
    end;

  YCursor := GridT + 8 * CellS + 20;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'ULandscapeGrassType FGrassVariety Instance Telemetry:');
  Inc(YCursor, 26);

  for I := 0 to 2 do
  begin
    V := FBuilder.GetVariety(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 42);
    C.Pen.Color := RGBToColor(58, 146, 224);
    C.Rectangle(18, YCursor, W - 18, YCursor + 66);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(240, 245, 252);
    C.TextOut(28, YCursor + 6, Format('%s  |  %d Instances',
      [V.VarietyName, V.SpawnedInstances]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(194, 210, 232);
    C.TextOut(28, YCursor + 24, Format('Density: %.0f/10m2  |  WPO Cutoff: %.0fm  |  Cull: %.0f..%.0fm',
      [V.DensityPer10Sqm, V.WpoDisableDistM, V.StartCullDistM, V.EndCullDistM]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 56);
    BarW := Round(EnsureRange(V.SpawnedInstances / 26000.0, 0.04, 1.0) * (W - 60));
    C.Brush.Color := RGBToColor(62, 214, 136);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 56);

    Inc(YCursor, 76);
  end;
end;

procedure TLandscapeGrassWpoForm.BtnCyclePresetClick(Sender: TObject);
begin
  case FBuilder.ActivePreset of
    lgpMeadowWildflowers3Variety: FBuilder.ActivePreset := lgpAlpineHeatherScree;
    lgpAlpineHeatherScree:        FBuilder.ActivePreset := lgpDenseSavannaTallGrass;
    lgpDenseSavannaTallGrass:     FBuilder.ActivePreset := lgpMeadowWildflowers3Variety;
  end;
  RebuildGrassScene;
  RefreshView;
end;

procedure TLandscapeGrassWpoForm.BtnCycleWpoDistClick(Sender: TObject);
begin
  if FBuilder.WpoDisableRadiusM < 26.0 then
    FBuilder.WpoDisableRadiusM := 32.0
  else if FBuilder.WpoDisableRadiusM < 44.0 then
    FBuilder.WpoDisableRadiusM := 54.0
  else
    FBuilder.WpoDisableRadiusM := 22.0;
  RebuildGrassScene;
  RefreshView;
end;

procedure TLandscapeGrassWpoForm.BtnToggleWpoGuardClick(Sender: TObject);
begin
  FBuilder.WpoDistanceCutoffEnabled := not FBuilder.WpoDistanceCutoffEnabled;
  RebuildGrassScene;
  RefreshView;
end;

procedure TLandscapeGrassWpoForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

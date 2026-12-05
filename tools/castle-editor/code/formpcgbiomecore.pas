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

{ Unreal Engine 5.5 PCG Biome Core & Hierarchical Ecotone Grid Studio
  (@link(TPcgBiomeCoreForm) — `UPCGBiomeCore` & `Unbounded -> 64m -> 16m -> 4m`
  Parity, Phase 413). }
unit FormPcgBiomeCore;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPcgBiomeCore;

type
  TPcgBiomeCoreModifiedCallback = procedure(const UndoComment: String) of object;

  TPcgBiomeCoreForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPcgBiomeCoreModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FGen: TPcgBiomeCoreGenerator;
    FLastReport: TPcgBiomeCoreReport;

    FLblSummary: TLabel;
    FPaintBiome: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildBiomeWorld;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBiomeEcotoneMapAndHierarchy(Sender: TObject);

    procedure BtnNextSeedClick(Sender: TObject);
    procedure BtnWideEcotoneClick(Sender: TObject);
    procedure BtnSharpEcotoneClick(Sender: TObject);
    procedure BtnToggle4mDetailClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPcgBiomeCoreModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPcgBiomeCoreForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPcgBiomeCoreModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FGen := TPcgBiomeCoreGenerator.Create;

  Caption := 'UE 5.5 PCG Biome Core & Hierarchical Ecotone Grid Studio (UPCGBiomeCore — Phase 413)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildBiomeWorld;
  RefreshView;
end;

destructor TPcgBiomeCoreForm.Destroy;
begin
  FreeAndNil(FGen);
  inherited Destroy;
end;

procedure TPcgBiomeCoreForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPcgBiomeCoreForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 180;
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

  AddBtn('Reseed 4-Biome World', @BtnNextSeedClick);
  AddBtn('Wide Ecotones (1.75x)', @BtnWideEcotoneClick);
  AddBtn('Crisp Ecotones (0.50x)', @BtnSharpEcotoneClick);
  AddBtn('Toggle 4m Groundcover Tier', @BtnToggle4mDetailClick);
  AddBtn('Copy Biome Report', @BtnCopyReportClick);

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
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 PCG Biome Core — Priority Biome Blending (Redwood / Alpine / PeatBog / Volcanic) & Unbounded -> 64m -> 16m -> 4m Grids';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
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

  FPaintBiome := TPaintBox.Create(Self);
  FPaintBiome.Parent := PnlCenter;
  FPaintBiome.Align := alClient;
  FPaintBiome.OnPaint := @PaintBiomeEcotoneMapAndHierarchy;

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

procedure TPcgBiomeCoreForm.RebuildBiomeWorld;
begin
  FLastReport := FGen.ExecuteHierarchicalBiomeGraph;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FGen.SpawnBiomeShowcaseInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(4.8, 4.4, 5.6),
      Vector3(-0.55, -0.50, -0.66).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FGen.SpawnBiomeShowcaseInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Generate PCG Biome Core');
  end;
end;

procedure TPcgBiomeCoreForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Seed %d | Ecotone Blend %.1f%% (Scale %.2fx) | Total Spawns: %d (64m:%d | 16m:%d | 4m:%d) | Parent-Pruned: %d',
    [FLastReport.BiomeSeed,
     FLastReport.EcotoneSampleRatioPercent,
     FLastReport.EcotoneWidthScale,
     FLastReport.TotalPointsSpawned,
     FLastReport.Grid64mCanopyCount,
     FLastReport.Grid16mUnderstoryCount,
     FLastReport.Grid4mGroundcoverCount,
     FLastReport.ParentTierPrunedCount]);

  FMemoReport.Lines.Text :=
    TPcgBiomeCoreGenerator.BuildMarkdownReport(FLastReport);
  FPaintBiome.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPcgBiomeCoreForm.BtnNextSeedClick(Sender: TObject);
begin
  FGen.BiomeSeed := FGen.BiomeSeed + 17;
  RebuildBiomeWorld;
  RefreshView;
end;

procedure TPcgBiomeCoreForm.BtnWideEcotoneClick(Sender: TObject);
begin
  FGen.EcotoneWidthScale := 1.75;
  RebuildBiomeWorld;
  RefreshView;
end;

procedure TPcgBiomeCoreForm.BtnSharpEcotoneClick(Sender: TObject);
begin
  FGen.EcotoneWidthScale := 0.50;
  RebuildBiomeWorld;
  RefreshView;
end;

procedure TPcgBiomeCoreForm.BtnToggle4mDetailClick(Sender: TObject);
begin
  FGen.Enable4mGroundcover := not FGen.Enable4mGroundcover;
  RebuildBiomeWorld;
  RefreshView;
end;

procedure TPcgBiomeCoreForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TPcgBiomeCoreForm.PaintBiomeEcotoneMapAndHierarchy(Sender: TObject);
const
  TierNames: array[0..3] of String = (
    'Unbounded Mask',
    '64m Canopy Grid',
    '16m Understory',
    '4m Groundcover'
  );
var
  C: TCanvas;
  W, H, GX, GZ, CellSz, MapSz, MapLeft, MapTop, I, PX, PY, TierTop, TW, TX: Integer;
  Samp: TPcgBiomeWeightSample;
  Pts: TPcgBiomeSpawnPointArray;
  SpanM: Single;
  B: TPcgBiomeKind;
  BCol: TVector3;
begin
  C := FPaintBiome.Canvas;
  W := FPaintBiome.Width;
  H := FPaintBiome.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Section 1: 32x32 Priority-Blended BiomeTexture & Hierarchical Points }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, '2D BiomeTexture & Smooth Ecotones + 64m / 16m / 4m Spawns');

  MapLeft := 14;
  MapTop := 34;
  CellSz := Min(320, W - 165) div TPcgBiomeCoreGenerator.MapGridDim;
  MapSz := CellSz * TPcgBiomeCoreGenerator.MapGridDim;

  C.Brush.Style := bsSolid;
  for GZ := 0 to TPcgBiomeCoreGenerator.MapGridDim - 1 do
    for GX := 0 to TPcgBiomeCoreGenerator.MapGridDim - 1 do
    begin
      Samp := FGen.GetMapSample(GX, GZ);
      C.Brush.Color := RGBToColor(
        Byte(EnsureRange(Round(Samp.BlendedColorRgb.X * 155), 0, 255)),
        Byte(EnsureRange(Round(Samp.BlendedColorRgb.Y * 155), 0, 255)),
        Byte(EnsureRange(Round(Samp.BlendedColorRgb.Z * 155), 0, 255)));
      C.FillRect(
        MapLeft + GX * CellSz,
        MapTop + GZ * CellSz,
        MapLeft + (GX + 1) * CellSz,
        MapTop + (GZ + 1) * CellSz);
    end;

  { Overlay hierarchical points }
  Pts := FGen.Points;
  SpanM := Max(1.0, FGen.WorldHalfExtentM * 2.0);
  for I := 0 to High(Pts) do
  begin
    PX := MapLeft + Round(((Pts[I].Position.X + FGen.WorldHalfExtentM) / SpanM) * MapSz);
    PY := MapTop + Round(((Pts[I].Position.Z + FGen.WorldHalfExtentM) / SpanM) * MapSz);
    C.Brush.Color := RGBToColor(
      Byte(EnsureRange(Round(Min(1.0, Pts[I].ColorRgb.X * 1.25) * 255), 0, 255)),
      Byte(EnsureRange(Round(Min(1.0, Pts[I].ColorRgb.Y * 1.25) * 255), 0, 255)),
      Byte(EnsureRange(Round(Min(1.0, Pts[I].ColorRgb.Z * 1.25) * 255), 0, 255)));
    case Pts[I].GridTier of
      phgtGrid64mCanopy:
        begin
          C.Pen.Color := clWhite;
          C.Ellipse(PX - 4, PY - 4, PX + 5, PY + 5);
        end;
      phgtGrid16mUnderstory:
        begin
          C.Pen.Color := RGBToColor(25, 28, 34);
          C.Rectangle(PX - 2, PY - 2, PX + 3, PY + 3);
        end;
    else
      C.FillRect(PX - 1, PY - 1, PX + 2, PY + 2);
    end;
  end;

  C.Brush.Style := bsClear;
  C.Pen.Color := RGBToColor(86, 148, 224);
  C.Rectangle(MapLeft - 1, MapTop - 1, MapLeft + MapSz + 1, MapTop + MapSz + 1);

  { Biome Priority Legend to right of map }
  PX := MapLeft + MapSz + 12;
  for B := Low(TPcgBiomeKind) to High(TPcgBiomeKind) do
  begin
    PY := MapTop + Ord(B) * 68;
    BCol := TPcgBiomeCoreGenerator.BiomeAccentColor(B);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(Round(BCol.X * 220), Round(BCol.Y * 220), Round(BCol.Z * 220));
    C.Pen.Color := clWhite;
    C.RoundRect(PX, PY + 4, PX + 16, PY + 20, 4, 4);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    case B of
      pbkRedwoodCanopyGrove:       C.TextOut(PX + 22, PY + 4, 'Redwood (P10)');
      pbkAlpineGraniteRidge:       C.TextOut(PX + 22, PY + 4, 'Alpine (P20)');
      pbkPeatBogWetland:           C.TextOut(PX + 22, PY + 4, 'PeatBog (P30)');
      pbkVolcanicObsidianClearing: C.TextOut(PX + 22, PY + 4, 'Volcanic (P40)');
    end;
    C.Font.Style := [];
    C.Font.Color := RGBToColor(178, 192, 208);
    C.TextOut(PX + 22, PY + 24, Format('%d instances', [FLastReport.BiomePointCounts[B]]));
  end;

  { Section 2: 4-Tier Hierarchical PCG Pipeline }
  TierTop := MapTop + MapSz + 22;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(135, 204, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, TierTop, 'UE 5.5 Hierarchical PCG Generation Pipeline (Parent Bounds Prune Children)');

  TW := (W - 40) div 4;
  for I := 0 to 3 do
  begin
    TX := 14 + I * (TW + 4);
    if I < 3 then
    begin
      C.Pen.Color := RGBToColor(92, 198, 255);
      C.Pen.Width := 2;
      C.Line(TX + TW, TierTop + 56, TX + TW + 6, TierTop + 56);
      C.Pen.Width := 1;
    end;

    C.Brush.Style := bsSolid;
    case I of
      0: begin C.Brush.Color := RGBToColor(36, 46, 68); C.Pen.Color := RGBToColor(96, 168, 248); end;
      1: begin C.Brush.Color := RGBToColor(28, 58, 42); C.Pen.Color := RGBToColor(84, 216, 134); end;
      2: begin C.Brush.Color := RGBToColor(58, 48, 26); C.Pen.Color := RGBToColor(242, 188, 72); end;
      3: begin C.Brush.Color := RGBToColor(58, 34, 68); C.Pen.Color := RGBToColor(204, 118, 248); end;
    end;
    C.RoundRect(TX, TierTop + 26, TX + TW, TierTop + 88, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(TX + 6, TierTop + 32, Copy(TierNames[I], 1, 15));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(192, 204, 218);
    case I of
      0: C.TextOut(TX + 6, TierTop + 56, Format('%.1f%% Ecotone', [FLastReport.EcotoneSampleRatioPercent]));
      1: C.TextOut(TX + 6, TierTop + 56, Format('%d Giants', [FLastReport.Grid64mCanopyCount]));
      2: C.TextOut(TX + 6, TierTop + 56, Format('%d Shrubs', [FLastReport.Grid16mUnderstoryCount]));
      3: C.TextOut(TX + 6, TierTop + 56, Format('%d Detail', [FLastReport.Grid4mGroundcoverCount]));
    end;
  end;
end;

end.

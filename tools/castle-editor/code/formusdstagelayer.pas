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

{ Unreal Engine 5.5 OpenUSD `USD Stage` `LIVRPS` Sublayer Composer,
  `VariantSets` & Payload Gate Studio (@link(TUsdStageLayerForm) —
  `AUsdStageActor` & `SUsdStage` Parity, Phase 431). }
unit FormUsdStageLayer;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolUsdStageLayer;

type
  TUsdStageLayerModifiedCallback = procedure(const UndoComment: String) of object;

  TUsdStageLayerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TUsdStageLayerModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FComposer: TUsdStageLayerComposer;
    FLastReport: TUsdStageComposeReport;

    FLblSummary: TLabel;
    FPaintStage: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildUsdScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintSublayersAndPrimTree(Sender: TObject);

    procedure BtnCycleVariantClick(Sender: TObject);
    procedure BtnTogglePayloadsClick(Sender: TObject);
    procedure BtnToggleMuteShotClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TUsdStageLayerModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TUsdStageLayerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TUsdStageLayerModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FComposer := TUsdStageLayerComposer.Create;

  Caption := 'UE 5.5 OpenUSD Stage LIVRPS Sublayer Composer, VariantSets & Payload Studio (Phase 431)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildUsdScene;
  RefreshView;
end;

destructor TUsdStageLayerForm.Destroy;
begin
  FreeAndNil(FComposer);
  inherited Destroy;
end;

procedure TUsdStageLayerForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TUsdStageLayerForm.BuildUi;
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

  AddBtn('Cycle LookVariant Set', @BtnCycleVariantClick);
  AddBtn('Load / Unload Payloads', @BtnTogglePayloadsClick);
  AddBtn('Mute / Unmute Shot010.usda', @BtnToggleMuteShotClick);
  AddBtn('Copy USD Report', @BtnCopyReportClick);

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
    'UE 5.5 OpenUSD Stage Editor (AUsdStageActor / SUsdStage) — LIVRPS Sublayer Stack, VariantSets + Deferred Payload Gate';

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

  FPaintStage := TPaintBox.Create(Self);
  FPaintStage.Parent := PnlCenter;
  FPaintStage.Align := alClient;
  FPaintStage.OnPaint := @PaintSublayersAndPrimTree;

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

procedure TUsdStageLayerForm.RebuildUsdScene;
begin
  FLastReport := FComposer.ComposeUsdStage;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FComposer.SpawnUsdStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.25, 5.15),
      Vector3(0.0, -0.44, -0.90).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FComposer.SpawnUsdStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Compose OpenUSD Stage Layers');
  end;
end;

procedure TUsdStageLayerForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Sublayers: %d/%d | Payloads: %d Loaded / %d Deferred | Stage RAM: %.0f / %.0f MB',
    [TUsdStageLayerComposer.VariantTitle(FLastReport.ActiveVariant),
     FLastReport.ActiveSublayerCount,
     FLastReport.SublayerCount,
     FLastReport.LoadedPayloadPrimCount,
     FLastReport.UnloadedPayloadPrimCount,
     FLastReport.ResidentStageRamMB,
     FLastReport.FullUncompressedStageRamMB]);

  FMemoReport.Lines.Text :=
    TUsdStageLayerComposer.BuildMarkdownReport(FLastReport, FComposer);
  FPaintStage.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TUsdStageLayerForm.PaintSublayersAndPrimTree(Sender: TObject);
var
  C: TCanvas;
  W, H, I, YCursor: Integer;
  Sub: TUsdSublayerRecord;
  Pr: TUsdComposedPrimInfo;
begin
  C := FPaintStage.Canvas;
  W := FPaintStage.Width;
  H := FPaintStage.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(16, YCursor, 'OpenUSD Sublayer Stack (LIVRPS Strongest -> Weakest):');
  Inc(YCursor, 26);

  for I := 0 to 3 do
  begin
    Sub := FComposer.GetSublayer(I);
    C.Brush.Style := bsSolid;
    if Sub.IsMuted then
    begin
      C.Brush.Color := RGBToColor(38, 28, 30);
      C.Pen.Color := RGBToColor(148, 72, 72);
    end else
    if Sub.IsEditTarget then
    begin
      C.Brush.Color := RGBToColor(26, 48, 42);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    begin
      C.Brush.Color := RGBToColor(26, 34, 48);
      C.Pen.Color := RGBToColor(68, 152, 236);
    end;
    C.Rectangle(16, YCursor, W - 16, YCursor + 48);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(238, 242, 248);
    C.TextOut(26, YCursor + 6, Format('[Strength %d] %s',
      [Sub.StrengthOrder, Sub.IdentifierUsda]));

    C.Font.Style := [];
    if Sub.IsMuted then
      C.Font.Color := RGBToColor(244, 118, 118)
    else
      C.Font.Color := RGBToColor(106, 224, 162);
    C.TextOut(26, YCursor + 25, Format('EditTarget: %s | Muted: %s | Authored Opinions: %d',
      [BoolToStr(Sub.IsEditTarget, 'ACTIVE', 'No'),
       BoolToStr(Sub.IsMuted, 'MUTED', 'Live'),
       Sub.AuthoredOpinionCount]));
    Inc(YCursor, 56);
  end;

  Inc(YCursor, 10);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(250, 204, 72);
  C.TextOut(16, YCursor, 'Composed USD Prim Hierarchy + LIVRPS Winning Arcs:');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 7 do
  begin
    if YCursor > H - 30 then Break;
    Pr := FComposer.GetPrim(I);
    C.Brush.Style := bsSolid;
    if Pr.PayloadLoaded then
      C.Brush.Color := RGBToColor(26, 30, 38)
    else
      C.Brush.Color := RGBToColor(38, 26, 28);
    C.Pen.Color := RGBToColor(46, 54, 68);
    C.Rectangle(16, YCursor, W - 16, YCursor + 36);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(232, 238, 248);
    C.TextOut(24, YCursor + 4, Format('%s  (%s)', [Pr.PrimPath, Pr.PrimTypeName]));
    if Pr.PayloadLoaded then
      C.Font.Color := RGBToColor(98, 218, 248)
    else
      C.Font.Color := RGBToColor(246, 148, 92);
    C.TextOut(24, YCursor + 19, Format('%s -> %s | %.0f MB [%s]',
      [TUsdStageLayerComposer.ArcTitle(Pr.WinningArc),
       Pr.WinningLayerUsda, Pr.EstimatedRamMB,
       BoolToStr(Pr.PayloadLoaded, 'LOADED', 'UNLOADED PAYLOAD')]));
    Inc(YCursor, 42);
  end;
end;

procedure TUsdStageLayerForm.BtnCycleVariantClick(Sender: TObject);
begin
  case FComposer.ActiveVariant of
    ulvpPristineArchitectural: FComposer.ActiveVariant := ulvpWeatheredSandstorm;
    ulvpWeatheredSandstorm:    FComposer.ActiveVariant := ulvpCyberpunkNeonOvercast;
    ulvpCyberpunkNeonOvercast: FComposer.ActiveVariant := ulvpPristineArchitectural;
  end;
  RebuildUsdScene;
  RefreshView;
end;

procedure TUsdStageLayerForm.BtnTogglePayloadsClick(Sender: TObject);
begin
  FComposer.LoadPayloads := not FComposer.LoadPayloads;
  RebuildUsdScene;
  RefreshView;
end;

procedure TUsdStageLayerForm.BtnToggleMuteShotClick(Sender: TObject);
begin
  FComposer.MuteShotLightingLayer := not FComposer.MuteShotLightingLayer;
  RebuildUsdScene;
  RefreshView;
end;

procedure TUsdStageLayerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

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

{ Unreal Engine 5.5 `Pixel Inspector` (`FPixelInspectorModule`) GBuffer Decoder
  & `Render Resource Viewer` (`SRenderResourceViewer`) Transient `RDG` Studio
  (@link(TPixelInspectorRdgForm) — Phase 467, 187 UE Studios). }
unit FormPixelInspectorRdg;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPixelInspectorRdg;

type
  TPixelInspectorRdgModifiedCallback = procedure(const UndoComment: String) of object;

  TPixelInspectorRdgForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPixelInspectorRdgModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FInsp: TPixelInspectorGbufferRdg;
    FLastReport: TPixelInspectorRdgReport;

    FLblSummary: TLabel;
    FPaintGbuf: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGbufScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintGbufferSlots(Sender: TObject);

    procedure BtnDefaultLitSteelClick(Sender: TObject);
    procedure BtnSubsurfaceProfileClick(Sender: TObject);
    procedure BtnClearCoatLacquerClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPixelInspectorRdgModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPixelInspectorRdgForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPixelInspectorRdgModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FInsp := TPixelInspectorGbufferRdg.Create;

  Caption := 'UE 5.5 Pixel Inspector & Render Resource Viewer RDG Studio (FPixelInspectorModule — Phase 467)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGbufScene;
  RefreshView;
end;

destructor TPixelInspectorRdgForm.Destroy;
begin
  FreeAndNil(FInsp);
  inherited Destroy;
end;

procedure TPixelInspectorRdgForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPixelInspectorRdgForm.BuildUi;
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

  AddBtn('Probe MSM_DefaultLit Steel', @BtnDefaultLitSteelClick);
  AddBtn('Probe MSM_SubsurfaceProfile', @BtnSubsurfaceProfileClick);
  AddBtn('Probe MSM_ClearCoat Lacquer', @BtnClearCoatLacquerClick);
  AddBtn('Copy PixelInspector Report', @BtnCopyReportClick);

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
    'UE 5.5 Pixel Inspector + Render Resource Viewer — GBufferA..E Decoder + FRDGBuilder Transient Heap';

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

  FPaintGbuf := TPaintBox.Create(Self);
  FPaintGbuf.Parent := PnlCenter;
  FPaintGbuf.Align := alClient;
  FPaintGbuf.OnPaint := @PaintGbufferSlots;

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

procedure TPixelInspectorRdgForm.RebuildGbufScene;
begin
  FLastReport := FInsp.InspectPixelAndRdg;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FInsp.SpawnGbufferProbesInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.75, 2.30, 4.95),
      Vector3(-0.14, -0.24, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FInsp.SpawnGbufferProbesInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Inspect Pixel GBuffer & RDG Transient Heap');
  end;
end;

procedure TPixelInspectorRdgForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Model: %s | HDR: %.1f nits | RDG Heap: %.0f / %.0f MB (%.1f%% Saved)',
    [FLastReport.ShadingModelName,
     FLastReport.SceneColorHdrLuminanceNit,
     FLastReport.PhysicalTransientHeapMB,
     FLastReport.LogicalRdgTotalMB,
     FLastReport.RdgAliasingSavedPct]);

  FMemoReport.Lines.Text :=
    TPixelInspectorGbufferRdg.BuildMarkdownReport(FLastReport, FInsp);
  FPaintGbuf.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPixelInspectorRdgForm.PaintGbufferSlots(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  G: TGbufferChannelReadout;
begin
  C := FPaintGbuf.Canvas;
  W := FPaintGbuf.Width;
  H := FPaintGbuf.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 14;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'SPixelInspector GBufferA..E & RDG Transient Heap:');
  Inc(YCursor, 28);

  for I := 0 to 5 do
  begin
    G := FInsp.GetChannelReadout(I);
    C.Brush.Style := bsSolid;
    if I = 0 then
    begin
      C.Brush.Color := RGBToColor(22, 42, 34);
      C.Pen.Color := RGBToColor(64, 220, 148);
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
    C.TextOut(28, YCursor + 8, Format('%s  [%s]', [G.BufferSlotName, G.PixelFormatDesc]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, G.DecodedValuesDesc);
    C.TextOut(28, YCursor + 46, Format('Logical Size: %.0f MB  |  TransientRDGHeap: Aliased',
      [G.LogicalTargetMB]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 68, W - 32, YCursor + 80);
    BarW := Round(EnsureRange(G.LogicalTargetMB / 400.0, 0.15, 1.0) * (W - 60));
    if I = 0 then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 68, 28 + BarW, YCursor + 80);

    Inc(YCursor, 100);
  end;
end;

procedure TPixelInspectorRdgForm.BtnDefaultLitSteelClick(Sender: TObject);
begin
  FInsp.Probe := pipDefaultLitBrushedMetal;
  RebuildGbufScene;
  RefreshView;
end;

procedure TPixelInspectorRdgForm.BtnSubsurfaceProfileClick(Sender: TObject);
begin
  FInsp.Probe := pipSubsurfaceJadeSkin;
  RebuildGbufScene;
  RefreshView;
end;

procedure TPixelInspectorRdgForm.BtnClearCoatLacquerClick(Sender: TObject);
begin
  FInsp.Probe := pipClearCoatCarPaint;
  RebuildGbufScene;
  RefreshView;
end;

procedure TPixelInspectorRdgForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

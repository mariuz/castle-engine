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

{ Unreal Engine 5.5 `Slate PostBuffer` (`USlateFXSubsystem` /
  `FSlatePostProcessor`) Backbuffer Kawase Blur & Stencil UI Mask Studio
  (@link(TSlatePostBufferBlurForm) — Phase 498, 218 UE Studios). }
unit FormSlatePostBufferBlur;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSlatePostBufferBlur;

type
  TSlatePostBufferBlurModifiedCallback = procedure(const UndoComment: String) of object;

  TSlatePostBufferBlurForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSlatePostBufferBlurModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FCompositor: TSlatePostBufferCompositor;
    FLastReport: TSlatePostBufferReport;

    FLblSummary: TLabel;
    FPaintSlots: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildBlurScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintPostBufferSlots(Sender: TObject);

    procedure BtnDualKawaseClick(Sender: TObject);
    procedure BtnQuarterResClick(Sender: TObject);
    procedure BtnLegacyGaussianClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSlatePostBufferBlurModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSlatePostBufferBlurForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSlatePostBufferBlurModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FCompositor := TSlatePostBufferCompositor.Create;

  Caption := 'UE 5.5 Slate PostBuffer (USlateFXSubsystem) Kawase Frosted-Glass & UI Mask Studio (Phase 498 — 218 Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildBlurScene;
  RefreshView;
end;

destructor TSlatePostBufferBlurForm.Destroy;
begin
  FreeAndNil(FCompositor);
  inherited Destroy;
end;

procedure TSlatePostBufferBlurForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSlatePostBufferBlurForm.BuildUi;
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

  AddBtn('Dual-Kawase + Stencil (0.24 ms)', @BtnDualKawaseClick);
  AddBtn('1/4-Res Fast HUD Frost (0.14 ms)', @BtnQuarterResClick);
  AddBtn('Legacy Full-Res Gaussian (3.85 ms!)', @BtnLegacyGaussianClick);
  AddBtn('Copy Slate PostBuffer Report', @BtnCopyReportClick);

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
    'UE 5.5 Slate PostBuffer (USlateFXSubsystem) — ESlatePostRT_0..4 Dual-Kawase Frosted HUD & Stencil Masks';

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

  FPaintSlots := TPaintBox.Create(Self);
  FPaintSlots.Parent := PnlCenter;
  FPaintSlots.Align := alClient;
  FPaintSlots.OnPaint := @PaintPostBufferSlots;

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

procedure TSlatePostBufferBlurForm.RebuildBlurScene;
begin
  FLastReport := FCompositor.EvaluatePostBuffer;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FCompositor.SpawnFrostedHudLayersInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 0.55, 5.05),
      Vector3(-0.09, -0.11, -0.99).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FCompositor.SpawnFrostedHudLayersInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Composite Slate PostBuffer Blur');
  end;
end;

procedure TSlatePostBufferBlurForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'PostBuffers: %d | RDG Scratch: %.1f MB | Composite GPU: %.2f ms | HDR UI: %.0f nits | Barrier: %s',
    [FLastReport.ActivePostBuffers,
     FLastReport.TotalScratchVramMb,
     FLastReport.TotalCompositeGpuMs,
     FLastReport.HdrPaperWhiteNits,
     BoolToStr(FLastReport.ZeroBackbufferReadHazard, 'HAZARD-FREE RDG', 'FULL-RES COPY STALL!')]);

  FMemoReport.Lines.Text := TSlatePostBufferCompositor.BuildMarkdownReport(FLastReport, FCompositor);
  FPaintSlots.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSlatePostBufferBlurForm.PaintPostBufferSlots(Sender: TObject);
var
  C: TCanvas;
  W, H, RowTop, BarW, I: Integer;
  S: TSlatePostBufferSlotMetric;
begin
  C := FPaintSlots.Canvas;
  W := FPaintSlots.Width;
  H := FPaintSlots.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(238, 242, 250);
  C.Font.Style := [fsBold];
  C.TextOut(16, 16, 'USlateFXSubsystem 5 ESlatePostRT_0..4 Slots:');

  for I := 0 to 4 do
  begin
    S := FCompositor.GetSlotMetric(I);
    RowTop := 48 + I * 116;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 36);
    if not S.HdrUiClampedClean then
      C.Pen.Color := RGBToColor(218, 78, 78)
    else
      C.Pen.Color := RGBToColor(78, 198, 146);
    C.Rectangle(16, RowTop, W - 16, RowTop + 102);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 245, 250);
    C.TextOut(26, RowTop + 10, Format('%s  [1/%dx Res]', [S.BufferSlotName, S.DownsampleDivisor]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(152, 214, 255);
    C.TextOut(26, RowTop + 32, Format('Kawase Blur Radius: %.0f px  |  HDR PaperWhite: %s',
      [S.BlurStrengthPx, BoolToStr(S.HdrUiClampedClean, 'Clamped Clean', 'Specular Clip!')]));

    C.Font.Color := RGBToColor(168, 232, 188);
    C.TextOut(26, RowTop + 52, Format('RDG Pass Execution Cost: %.3f ms', [S.GpuPassCostMs]));

    BarW := Round(EnsureRange(1.0 - (S.GpuPassCostMs / 0.95), 0.16, 1.0) * (W - 60));
    C.Brush.Style := bsSolid;
    if not S.HdrUiClampedClean then
      C.Brush.Color := RGBToColor(218, 78, 78)
    else
      C.Brush.Color := RGBToColor(84, 204, 152);
    C.Pen.Style := psClear;
    C.Rectangle(26, RowTop + 76, 26 + BarW, RowTop + 88);
    C.Pen.Style := psSolid;
  end;
end;

procedure TSlatePostBufferBlurForm.BtnDualKawaseClick(Sender: TObject);
begin
  FCompositor.Mode := spbDualKawasePyramidStencilMasked;
  RebuildBlurScene;
  RefreshView;
end;

procedure TSlatePostBufferBlurForm.BtnQuarterResClick(Sender: TObject);
begin
  FCompositor.Mode := spbQuarterResFastHudFrost;
  RebuildBlurScene;
  RefreshView;
end;

procedure TSlatePostBufferBlurForm.BtnLegacyGaussianClick(Sender: TObject);
begin
  FCompositor.Mode := spbLegacyFullResGaussianBoxStall;
  RebuildBlurScene;
  RefreshView;
end;

procedure TSlatePostBufferBlurForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

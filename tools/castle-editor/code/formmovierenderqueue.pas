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

{ Unreal Engine 5.5 Movie Render Queue & Multi-Pass AOV Render Graph Studio
  (@link(TMovieRenderQueueForm) — `UMoviePipelineQueue` & `UMovieGraphConfig`
  Parity, Phase 411). }
unit FormMovieRenderQueue;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors, CastleImages,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMovieRenderQueue;

type
  TMovieRenderQueueModifiedCallback = procedure(const UndoComment: String) of object;

  TMovieRenderQueueForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMovieRenderQueueModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FQueue: TMovieRenderQueueManager;
    FLastReport: TMrqExecutionReport;
    FActiveJobIdx: Integer;
    FFrameNum: Integer;

    FLblSummary: TLabel;
    FPaintAovs: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure EvaluateCurrentJob;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintMrqGraphAndQuadAovs(Sender: TObject);

    procedure BtnJob4KClick(Sender: TObject);
    procedure BtnJob8KClick(Sender: TObject);
    procedure BtnJob1080pClick(Sender: TObject);
    procedure BtnAdvanceFrameClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMovieRenderQueueModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMovieRenderQueueForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMovieRenderQueueModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FQueue := TMovieRenderQueueManager.Create;
  FActiveJobIdx := 0;
  FFrameNum := 48;

  Caption := 'UE 5.5 Movie Render Queue & Multi-Pass AOV Render Graph Studio (UMovieGraphConfig — Phase 411)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  EvaluateCurrentJob;
  RefreshView;
end;

destructor TMovieRenderQueueForm.Destroy;
begin
  FreeAndNil(FQueue);
  inherited Destroy;
end;

procedure TMovieRenderQueueForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMovieRenderQueueForm.BuildUi;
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

  AddBtn('Render 4K ArchViz (2x2 Tiles)', @BtnJob4KClick);
  AddBtn('Render 8K Film Master (4x4 Tiles)', @BtnJob8KClick);
  AddBtn('Render 1080p Dailies', @BtnJob1080pClick);
  AddBtn('Step Frame + Render 5 AOVs', @BtnAdvanceFrameClick);
  AddBtn('Copy MRQ Report', @BtnCopyReportClick);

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
    'UE 5.5 UMoviePipelineQueue & UMovieGraphConfig — Halton(2,3) Spatial/Temporal AA, Feathered High-Res Tiles & 5-Pass AOVs';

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

  FPaintAovs := TPaintBox.Create(Self);
  FPaintAovs.Parent := PnlCenter;
  FPaintAovs.Align := alClient;
  FPaintAovs.OnPaint := @PaintMrqGraphAndQuadAovs;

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

procedure TMovieRenderQueueForm.EvaluateCurrentJob;
begin
  FLastReport := FQueue.ExecuteRenderGraphPreviewFrame(FActiveJobIdx, FFrameNum, 108, 64);

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FQueue.SpawnMrqCinematicStageInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.2, 4.9),
      Vector3(0.0, -0.22, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FQueue.SpawnMrqCinematicStageInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Execute Movie Render Queue Frame');
  end;
end;

procedure TMovieRenderQueueForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | SMPTE %s (#%d) | %dx%d (%dx%d Tiles) | %d Samples/px | Shutter %.2f (%.1fpx Blur) | %d AOVs',
    [FLastReport.ShotName,
     FLastReport.SmpteTimecode,
     FLastReport.EvaluatedFrameNumber,
     FLastReport.EffectiveOutputWidth,
     FLastReport.EffectiveOutputHeight,
     FLastReport.TileGridDim,
     FLastReport.TileGridDim,
     FLastReport.TotalRaysOrSamplesPerPixel,
     FLastReport.ShutterExposureFraction,
     FLastReport.MaxMotionBlurPixels,
     FLastReport.ActiveAovPassCount]);

  FMemoReport.Lines.Text :=
    TMovieRenderQueueManager.BuildMarkdownReport(FLastReport, FQueue);
  FPaintAovs.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMovieRenderQueueForm.BtnJob4KClick(Sender: TObject);
begin
  FActiveJobIdx := 0;
  EvaluateCurrentJob;
  RefreshView;
end;

procedure TMovieRenderQueueForm.BtnJob8KClick(Sender: TObject);
begin
  FActiveJobIdx := 1;
  EvaluateCurrentJob;
  RefreshView;
end;

procedure TMovieRenderQueueForm.BtnJob1080pClick(Sender: TObject);
begin
  FActiveJobIdx := 2;
  EvaluateCurrentJob;
  RefreshView;
end;

procedure TMovieRenderQueueForm.BtnAdvanceFrameClick(Sender: TObject);
begin
  Inc(FFrameNum, 5);
  EvaluateCurrentJob;
  RefreshView;
end;

procedure TMovieRenderQueueForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TMovieRenderQueueForm.PaintMrqGraphAndQuadAovs(Sender: TObject);
const
  GraphNodes: array[0..3] of String = (
    'WarmUp Engine',
    'Halton AA + Blur',
    'Cosine Tile Stitch',
    '5-Pass EXR AOVs'
  );
  QuadPasses: array[0..3] of TMrqRenderPassKind = (
    mrpBeautyLit,
    mrpWorldDepthLinear,
    mrpWorldNormalRgb,
    mrpObjectIdCryptomatte
  );
  QuadLabels: array[0..3] of String = (
    'AOV 1: Beauty HDR + Burn-In',
    'AOV 2: Linear SceneDepth Z',
    'AOV 3: WorldNormal RGB',
    'AOV 4: Cryptomatte ObjectID'
  );
var
  C: TCanvas;
  W, H, I, NodeW, NX, QCol, QRow, QX, QY, QW, QH, IX, IY, ImgW, ImgH: Integer;
  Img: TRGBAlphaImage;
  Px: PVector4Byte;
begin
  C := FPaintAovs.Canvas;
  W := FPaintAovs.Width;
  H := FPaintAovs.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  { Section 1: UMovieGraphConfig Node Pipeline }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, 'UE 5.5 UMovieGraphConfig — Cinematic Sub-Frame & Tile Pipeline');

  NodeW := (W - 40) div 4;
  for I := 0 to 3 do
  begin
    NX := 14 + I * (NodeW + 4);
    if I < 3 then
    begin
      C.Pen.Color := RGBToColor(92, 196, 255);
      C.Pen.Width := 2;
      C.Line(NX + NodeW, 62, NX + NodeW + 6, 62);
      C.Pen.Width := 1;
    end;

    C.Brush.Style := bsSolid;
    case I of
      0: begin C.Brush.Color := RGBToColor(58, 42, 26); C.Pen.Color := RGBToColor(238, 168, 64); end;
      1: begin C.Brush.Color := RGBToColor(28, 46, 72); C.Pen.Color := RGBToColor(84, 164, 248); end;
      2: begin C.Brush.Color := RGBToColor(56, 34, 72); C.Pen.Color := RGBToColor(192, 118, 248); end;
      3: begin C.Brush.Color := RGBToColor(24, 54, 40); C.Pen.Color := RGBToColor(78, 214, 138); end;
    end;
    C.RoundRect(NX, 34, NX + NodeW, 90, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(NX + 6, 40, Copy(GraphNodes[I], 1, 15));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 198, 214);
    case I of
      0: C.TextOut(NX + 6, 62, Format('%d Frames', [FLastReport.WarmUpFramesSimulated]));
      1: C.TextOut(NX + 6, 62, Format('%d Smp/Px', [FLastReport.TotalRaysOrSamplesPerPixel]));
      2: C.TextOut(NX + 6, 62, Format('%dx%d Padded', [FLastReport.TileGridDim, FLastReport.TileGridDim]));
      3: C.TextOut(NX + 6, 62, Format('%dx%d Out', [FLastReport.EffectiveOutputWidth, FLastReport.EffectiveOutputHeight]));
    end;
  end;

  { Section 2: Live 2x2 Multi-Pass AOV Quad-View }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(135, 204, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, 104, 'Multi-Pass Render Graph AOV Quad-View (Beauty / Depth / Normal / Cryptomatte)');

  QW := (W - 36) div 2;
  QH := Min(160, Max(108, (H - 150) div 2 - 24));

  for I := 0 to 3 do
  begin
    QCol := I mod 2;
    QRow := I div 2;
    QX := 14 + QCol * (QW + 8);
    QY := 130 + QRow * (QH + 32);

    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(218, 226, 238);
    C.Brush.Style := bsClear;
    C.TextOut(QX, QY, QuadLabels[I]);

    Img := FQueue.GetAovImage(QuadPasses[I]);
    if (Img <> nil) and (Img.Width > 0) and (Img.Height > 0) then
    begin
      ImgW := Img.Width;
      ImgH := Img.Height;
      C.Brush.Style := bsSolid;
      IY := 0;
      while IY < QH do
      begin
        IX := 0;
        while IX < QW do
        begin
          Px := Img.PixelPtr((IX * ImgW) div QW, ((QH - 1 - IY) * ImgH) div QH);
          C.Brush.Color := RGBToColor(Px^.X, Px^.Y, Px^.Z);
          C.FillRect(QX + IX, QY + 18 + IY,
            QX + Min(QW, IX + 2), QY + 18 + Min(QH, IY + 2));
          Inc(IX, 2);
        end;
        Inc(IY, 2);
      end;

      { Stamp live SMPTE Burn-In text on Beauty pass }
      if I = 0 then
      begin
        C.Font.Style := [fsBold];
        C.Font.Color := RGBToColor(255, 224, 118);
        C.Brush.Style := bsClear;
        C.TextOut(QX + 6, QY + 20, FLastReport.SmpteTimecode + '  ' + Copy(FLastReport.ShotName, 1, 14));
      end;

      C.Brush.Style := bsClear;
      C.Pen.Color := RGBToColor(72, 128, 208);
      C.Rectangle(QX - 1, QY + 17, QX + QW + 1, QY + 19 + QH);
    end;
  end;
end;

end.

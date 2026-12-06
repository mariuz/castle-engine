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

{ Unreal Engine 5.5 `Widget Reflector` Hit-Test Picker, `SInvalidationPanel`
  Cache & `Slate Insights` Paint Profiler Studio
  (@link(TWidgetReflectorSlateForm) — `SWidgetReflector` Parity, Phase 439). }
unit FormWidgetReflectorSlate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolWidgetReflectorSlate;

type
  TWidgetReflectorSlateModifiedCallback = procedure(const UndoComment: String) of object;

  TWidgetReflectorSlateForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TWidgetReflectorSlateModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FProf: TWidgetReflectorSlateProfiler;
    FLastReport: TSlateReflectorReport;

    FLblSummary: TLabel;
    FPaintReflect: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildReflectorScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintInvalidationDebugOverlay(Sender: TObject);

    procedure BtnToggleCacheClick(Sender: TObject);
    procedure BtnCycleHitPickClick(Sender: TObject);
    procedure BtnCycleDpiClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TWidgetReflectorSlateModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TWidgetReflectorSlateForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TWidgetReflectorSlateModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FProf := TWidgetReflectorSlateProfiler.Create;

  Caption := 'UE 5.5 Widget Reflector Hit-Test Picker & Slate Insights Paint Profiler Studio (Phase 439)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildReflectorScene;
  RefreshView;
end;

destructor TWidgetReflectorSlateForm.Destroy;
begin
  FreeAndNil(FProf);
  inherited Destroy;
end;

procedure TWidgetReflectorSlateForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TWidgetReflectorSlateForm.BuildUi;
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

  AddBtn('Toggle Invalidation Cache', @BtnToggleCacheClick);
  AddBtn('Cycle Hit-Test Cursor Pick', @BtnCycleHitPickClick);
  AddBtn('Cycle DPI (1.0x / 1.33x / 2.0x)', @BtnCycleDpiClick);
  AddBtn('Copy Slate Report', @BtnCopyReportClick);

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
    'UE 5.5 Widget Reflector + Slate Insights (SWidgetReflector) — Hit-Test Picker, SInvalidationPanel Cache + DPI Scale';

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

  FPaintReflect := TPaintBox.Create(Self);
  FPaintReflect.Parent := PnlCenter;
  FPaintReflect.Align := alClient;
  FPaintReflect.OnPaint := @PaintInvalidationDebugOverlay;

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

procedure TWidgetReflectorSlateForm.RebuildReflectorScene;
begin
  FLastReport := FProf.ProfileSlateHierarchy;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FProf.SpawnHud3dExplodedLayersInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.65, 2.25, 4.15),
      Vector3(-0.52, -0.22, -0.82).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FProf.SpawnHud3dExplodedLayersInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Profile Slate Widget Reflector');
  end;
end;

procedure TWidgetReflectorSlateForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Picked: %s | Elements: %d/%d (%.1f%% Cached) | Paint: %.2f ms | DPI %.2fx',
    [FLastReport.HitPickedWidgetName,
     FLastReport.FrameRepaintedElements,
     FLastReport.TotalDrawElements,
     FLastReport.PaintSavingsPercent,
     FLastReport.SlatePrepassAndPaintMs,
     FLastReport.DpiScaleFactor]);

  FMemoReport.Lines.Text :=
    TWidgetReflectorSlateProfiler.BuildMarkdownReport(FLastReport, FProf);
  FPaintReflect.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TWidgetReflectorSlateForm.PaintInvalidationDebugOverlay(Sender: TObject);
var
  C: TCanvas;
  W, H, BoxL, BoxT, BoxW, BoxH, I, X0, Y0, X1, Y1, PickX, PickY, YCursor: Integer;
  Nd: TSlateReflectorNode;
begin
  C := FPaintReflect.Canvas;
  W := FPaintReflect.Width;
  H := FPaintReflect.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  BoxL := 20;
  BoxT := 36;
  BoxW := W - 40;
  BoxH := 268;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(BoxL, 10, 'Slate.InvalidationDebugging Overlay (Green=Cached, Red=Volatile):');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(24, 28, 36);
  C.Pen.Color := RGBToColor(58, 68, 84);
  C.Rectangle(BoxL, BoxT, BoxL + BoxW, BoxT + BoxH);

  for I := 1 to 6 do
  begin
    Nd := FProf.GetNode(I);
    X0 := BoxL + Round(Nd.NormRectMin.X * BoxW);
    Y0 := BoxT + Round(Nd.NormRectMin.Y * BoxH);
    X1 := BoxL + Round(Nd.NormRectMax.X * BoxW);
    Y1 := BoxT + Round(Nd.NormRectMax.Y * BoxH);

    C.Brush.Style := bsSolid;
    if Nd.CachedInInvalidationBox then
    begin
      C.Brush.Color := RGBToColor(26, 72, 48);
      C.Pen.Color := RGBToColor(68, 224, 142);
    end else
    begin
      C.Brush.Color := RGBToColor(82, 32, 34);
      C.Pen.Color := RGBToColor(248, 88, 84);
    end;
    C.Rectangle(X0, Y0, X1, Y1);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := RGBToColor(236, 242, 250);
    C.TextOut(X0 + 4, Y0 + 4, Copy(Nd.WidgetName, 1, 18));
  end;

  { Hit-Test Picker Crosshair }
  PickX := BoxL + Round(FProf.CursorNormUV.X * BoxW);
  PickY := BoxT + Round(FProf.CursorNormUV.Y * BoxH);
  C.Pen.Width := 2;
  C.Pen.Color := RGBToColor(255, 220, 62);
  C.Line(PickX - 12, PickY, PickX + 12, PickY);
  C.Line(PickX, PickY - 12, PickX, PickY + 12);
  C.Pen.Width := 1;

  YCursor := BoxT + BoxH + 20;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(BoxL, YCursor, 'SWidgetReflector Hierarchy + Visibility Hit-Test Rules:');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  for I := 0 to 7 do
  begin
    if YCursor > H - 20 then Break;
    Nd := FProf.GetNode(I);
    if Nd.CachedInInvalidationBox then
      C.Font.Color := RGBToColor(112, 232, 166)
    else
      C.Font.Color := RGBToColor(250, 134, 128);
    C.TextOut(BoxL, YCursor, Format('%-27s | %-21s | %3d el',
      [Nd.WidgetName,
       TWidgetReflectorSlateProfiler.VisibilityTitle(Nd.VisibilityMode),
       Nd.DrawElementCount]));
    Inc(YCursor, 22);
  end;
end;

procedure TWidgetReflectorSlateForm.BtnToggleCacheClick(Sender: TObject);
begin
  FProf.InvalidationCacheEnabled := not FProf.InvalidationCacheEnabled;
  RebuildReflectorScene;
  RefreshView;
end;

procedure TWidgetReflectorSlateForm.BtnCycleHitPickClick(Sender: TObject);
begin
  if FProf.CursorNormUV.X > 0.70 then
    FProf.CursorNormUV := Vector2(0.14, 0.18) // Retainer_RadarMinimap
  else if FProf.CursorNormUV.X < 0.25 then
    FProf.CursorNormUV := Vector2(0.50, 0.50) // Pass-through SelfHitTestInvisible / Crosshair
  else
    FProf.CursorNormUV := Vector2(0.82, 0.84);
  RebuildReflectorScene;
  RefreshView;
end;

procedure TWidgetReflectorSlateForm.BtnCycleDpiClick(Sender: TObject);
begin
  case FProf.DpiProfile of
    sdp1080pScale100: FProf.DpiProfile := sdp1440pScale133;
    sdp1440pScale133: FProf.DpiProfile := sdp4kUhdScale200;
    sdp4kUhdScale200: FProf.DpiProfile := sdp1080pScale100;
  end;
  RebuildReflectorScene;
  RefreshView;
end;

procedure TWidgetReflectorSlateForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

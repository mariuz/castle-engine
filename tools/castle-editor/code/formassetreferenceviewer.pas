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

{ Unreal Engine 5.5 Content Browser Custom Asset Thumbnails, Double-Click Tab
  Router & Visual Reference Viewer Studio (@link(TAssetReferenceViewerForm) —
  `FAssetRegistryModule`, `SAssetThumbnail` & `EdGraph_ReferenceViewer` Parity,
  Phase 409). }
unit FormAssetReferenceViewer;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd, Types,
  CastleImages, CastleVectors,
  ToolDockableWorkspace, ToolAssetReferenceViewer;

type
  TAssetStudioRouteCallback = function(const AStudioId: String): Boolean of object;

  TAssetReferenceViewerForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FProjectDataDir: String;
    FOnLaunchStudio: TAssetStudioRouteCallback;

    FRegistry: TAssetReferenceRegistry;
    FSnapshot: TReferenceViewerSnapshot;
    FLastRoute: TAssetDoubleClickRouteResult;
    FFocusAssetId: String;
    FDepthLimit: Integer;
    FThumbBitmaps: array[TCgeCustomAssetKind] of TBitmap;

    FLblSummary: TLabel;
    FPaintTiles: TPaintBox;
    FPaintGraph: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildThumbnailsCache;
    procedure FreeThumbnailsCache;
    procedure BuildUi;
    procedure RecomputeSnapshot;
    procedure RefreshView;

    procedure PaintContentTiles(Sender: TObject);
    procedure PaintReferenceGraph(Sender: TObject);
    procedure TilesMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure TilesDblClick(Sender: TObject);
    procedure GraphMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);

    procedure BtnFocusHeroBpClick(Sender: TObject);
    procedure BtnFocusSharedMpcClick(Sender: TObject);
    procedure BtnFocusSkelMeshClick(Sender: TObject);
    procedure BtnCycleDepthClick(Sender: TObject);
    procedure BtnRouteDoubleClick(Sender: TObject);
    procedure BtnScanProjectDiskClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AProjectDataDir: String = '';
      const AOnLaunchStudio: TAssetStudioRouteCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TAssetReferenceViewerForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AProjectDataDir: String;
  const AOnLaunchStudio: TAssetStudioRouteCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FProjectDataDir := AProjectDataDir;
  FOnLaunchStudio := AOnLaunchStudio;

  FRegistry := TAssetReferenceRegistry.Create;
  FRegistry.PopulateShowcaseProject;
  FFocusAssetId := 'Blueprints/BP_HeroKnight.castle-bp';
  FDepthLimit := 2;

  Caption := 'UE 5.5 Content Browser Custom Thumbnails, Tab Router & Reference Viewer (EdGraph_ReferenceViewer — Phase 409)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildThumbnailsCache;
  BuildUi;
  RecomputeSnapshot;
  RefreshView;
end;

destructor TAssetReferenceViewerForm.Destroy;
begin
  FreeThumbnailsCache;
  FreeAndNil(FRegistry);
  inherited Destroy;
end;

procedure TAssetReferenceViewerForm.BuildThumbnailsCache;
var
  K: TCgeCustomAssetKind;
  Img: TRGBAlphaImage;
  Bmp: TBitmap;
  X, Y: Integer;
  Px: PVector4Byte;
begin
  for K := Low(TCgeCustomAssetKind) to High(TCgeCustomAssetKind) do
  begin
    Img := TAssetReferenceRegistry.RenderProceduralAssetThumbnail(K, 56, 56);
    Bmp := TBitmap.Create;
    try
      Bmp.SetSize(56, 56);
      Bmp.Canvas.Brush.Color := RGBToColor(22, 24, 28);
      Bmp.Canvas.FillRect(0, 0, 56, 56);
      for Y := 0 to 55 do
        for X := 0 to 55 do
        begin
          { CastleImages Y=0 is bottom; LCL Canvas Y=0 is top }
          Px := Img.PixelPtr(X, 55 - Y);
          Bmp.Canvas.Pixels[X, Y] := RGBToColor(Px^.X, Px^.Y, Px^.Z);
        end;
      FThumbBitmaps[K] := Bmp;
    finally
      FreeAndNil(Img);
    end;
  end;
end;

procedure TAssetReferenceViewerForm.FreeThumbnailsCache;
var
  K: TCgeCustomAssetKind;
begin
  for K := Low(TCgeCustomAssetKind) to High(TCgeCustomAssetKind) do
    FreeAndNil(FThumbBitmaps[K]);
end;

procedure TAssetReferenceViewerForm.BuildUi;
var
  PnlToolbar, PnlHeader, PnlBody, PnlLeft, PnlCenter: TPanel;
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

  AddBtn('Focus BP_HeroKnight', @BtnFocusHeroBpClick);
  AddBtn('Focus MPC_Weather', @BtnFocusSharedMpcClick);
  AddBtn('Focus SK_KnightRig', @BtnFocusSkelMeshClick);
  AddBtn('Cycle Depth (1..3)', @BtnCycleDepthClick);
  AddBtn('Route -> Studio Tab', @BtnRouteDoubleClick);
  AddBtn('Scan data/', @BtnScanProjectDiskClick);
  AddBtn('Copy Report', @BtnCopyReportClick);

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
    'UE 5.5 Content Browser Procedural Asset Thumbnails, Double-Click Non-Modal Tab Router & Reference Viewer';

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

  PnlLeft := TPanel.Create(Self);
  PnlLeft.Parent := PnlBody;
  PnlLeft.Left := 0;
  PnlLeft.Align := alLeft;
  PnlLeft.Width := 424;
  PnlLeft.BevelOuter := bvNone;
  PnlLeft.Color := RGBToColor(20, 22, 26);

  FPaintTiles := TPaintBox.Create(Self);
  FPaintTiles.Parent := PnlLeft;
  FPaintTiles.Align := alClient;
  FPaintTiles.OnPaint := @PaintContentTiles;
  FPaintTiles.OnMouseDown := @TilesMouseDown;
  FPaintTiles.OnDblClick := @TilesDblClick;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 450;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 560;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(15, 17, 20);

  FPaintGraph := TPaintBox.Create(Self);
  FPaintGraph.Parent := PnlCenter;
  FPaintGraph.Align := alClient;
  FPaintGraph.OnPaint := @PaintReferenceGraph;
  FPaintGraph.OnMouseDown := @GraphMouseDown;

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

procedure TAssetReferenceViewerForm.RecomputeSnapshot;
var
  CW, CH: Integer;
begin
  CW := 560;
  CH := 660;
  if FPaintGraph <> nil then
  begin
    if FPaintGraph.Width > 200 then CW := FPaintGraph.Width;
    if FPaintGraph.Height > 200 then CH := FPaintGraph.Height;
  end;
  FSnapshot := FRegistry.BuildReferenceViewerSnapshot(FFocusAssetId, FDepthLimit, CW, CH);
end;

procedure TAssetReferenceViewerForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Center: %s -> %s | Referencers: %d Direct / %d Total | Dependencies: %d Direct / %d Total | Inclusive Size: %.1f KB | %s',
    [FSnapshot.FocusDisplayName,
     FSnapshot.FocusStudioId,
     FSnapshot.DirectReferencerCount,
     FSnapshot.TransitiveReferencerCount,
     FSnapshot.DirectDependencyCount,
     FSnapshot.TransitiveDependencyCount,
     FSnapshot.FocusInclusiveBytes / 1024.0,
     StrUtils.IfThen(FSnapshot.SafeToDelete,
       'SAFE TO DELETE', 'REFERENCED (DELETE GUARDED)')]);

  FMemoReport.Lines.Text :=
    TAssetReferenceRegistry.BuildMarkdownReport(FSnapshot, FRegistry, FLastRoute);
  FPaintTiles.Invalidate;
  FPaintGraph.Invalidate;
end;

procedure TAssetReferenceViewerForm.BtnFocusHeroBpClick(Sender: TObject);
begin
  FFocusAssetId := 'Blueprints/BP_HeroKnight.castle-bp';
  RecomputeSnapshot;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnFocusSharedMpcClick(Sender: TObject);
begin
  FFocusAssetId := 'Materials/MPC_WeatherGlobal.castle-mpc';
  RecomputeSnapshot;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnFocusSkelMeshClick(Sender: TObject);
begin
  FFocusAssetId := 'Meshes/SK_KnightRig.gltf';
  RecomputeSnapshot;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnCycleDepthClick(Sender: TObject);
begin
  FDepthLimit := (FDepthLimit mod 3) + 1;
  RecomputeSnapshot;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnRouteDoubleClick(Sender: TObject);
begin
  if TAssetReferenceRegistry.RouteAssetDoubleClick(FFocusAssetId,
       TDockableWorkspaceManager.SharedWorkspace, FLastRoute) then
  begin
    if Assigned(FOnLaunchStudio) then
      FOnLaunchStudio(FLastRoute.TargetStudioId);
  end;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnScanProjectDiskClick(Sender: TObject);
begin
  if (FProjectDataDir <> '') and DirectoryExists(FProjectDataDir) then
  begin
    FRegistry.ScanDirectoryOnDisk(FProjectDataDir);
    if Length(FRegistry.Items) = 0 then
      FRegistry.PopulateShowcaseProject;
  end else
    FRegistry.PopulateShowcaseProject;

  if Length(FRegistry.Items) > 0 then
    FFocusAssetId := FRegistry.Items[0].AssetId;
  RecomputeSnapshot;
  RefreshView;
end;

procedure TAssetReferenceViewerForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TAssetReferenceViewerForm.TilesMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Col, Row, Idx: Integer;
begin
  if (Y < 34) or (Length(FRegistry.Items) = 0) then Exit;
  Col := EnsureRange((X - 10) div 136, 0, 2);
  Row := (Y - 34) div 156;
  Idx := Row * 3 + Col;
  if (Idx >= 0) and (Idx <= High(FRegistry.Items)) then
  begin
    FFocusAssetId := FRegistry.Items[Idx].AssetId;
    RecomputeSnapshot;
    RefreshView;
  end;
end;

procedure TAssetReferenceViewerForm.TilesDblClick(Sender: TObject);
begin
  BtnRouteDoubleClick(Sender);
end;

procedure TAssetReferenceViewerForm.GraphMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
  N: TReferenceViewerNodeView;
begin
  for I := 0 to High(FSnapshot.Nodes) do
  begin
    N := FSnapshot.Nodes[I];
    if (X >= N.BoxLeft) and (X <= N.BoxLeft + N.BoxWidth) and
       (Y >= N.BoxTop) and (Y <= N.BoxTop + N.BoxHeight) then
    begin
      FFocusAssetId := N.AssetId;
      RecomputeSnapshot;
      RefreshView;
      Exit;
    end;
  end;
end;

procedure TAssetReferenceViewerForm.PaintContentTiles(Sender: TObject);
var
  C: TCanvas;
  W, H, I, Col, Row, TX, TY: Integer;
  It: TAssetRegistryItem;
  Desc: TCgeAssetTypeDescriptor;
  IsSel: Boolean;
begin
  C := FPaintTiles.Canvas;
  W := FPaintTiles.Width;
  H := FPaintTiles.Height;

  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 198, 92);
  C.Brush.Style := bsClear;
  C.TextOut(12, 10, 'Content Drawer — 12 Native UE5/CGE Asset Thumbnails');

  for I := 0 to Min(11, High(FRegistry.Items)) do
  begin
    It := FRegistry.Items[I];
    Desc := TAssetReferenceRegistry.GetDescriptor(It.Kind);
    Col := I mod 3;
    Row := I div 3;
    TX := 10 + Col * 136;
    TY := 36 + Row * 156;
    IsSel := SameText(It.AssetId, FFocusAssetId);

    C.Brush.Style := bsSolid;
    if IsSel then
    begin
      C.Brush.Color := RGBToColor(26, 46, 78);
      C.Pen.Color := RGBToColor(14, 112, 224);
      C.Pen.Width := 2;
    end else
    begin
      C.Brush.Color := RGBToColor(25, 27, 32);
      C.Pen.Color := RGBToColor(52, 56, 66);
      C.Pen.Width := 1;
    end;
    C.RoundRect(TX, TY, TX + 128, TY + 146, 8, 8);
    C.Pen.Width := 1;

    if FThumbBitmaps[It.Kind] <> nil then
      C.Draw(TX + 36, TY + 10, FThumbBitmaps[It.Kind]);

    { UE5 Class Color Strip across card middle }
    C.Brush.Color := RGBToColor(Desc.AccentRgb.X, Desc.AccentRgb.Y, Desc.AccentRgb.Z);
    C.Pen.Color := C.Brush.Color;
    C.Rectangle(TX + 4, TY + 72, TX + 124, TY + 76);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(TX + 6, TY + 82, Copy(It.DisplayName, 1, 15));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(172, 182, 198);
    C.TextOut(TX + 6, TY + 101, Copy(Desc.ClassDisplayName, 1, 17));

    C.Font.Color := RGBToColor(118, 218, 158);
    C.TextOut(TX + 6, TY + 120, Format('%.0f KB -> %s',
      [It.InclusiveDependencyBytes / 1024.0, Desc.ShortBadge]));
  end;
end;

procedure TAssetReferenceViewerForm.PaintReferenceGraph(Sender: TObject);
var
  C: TCanvas;
  W, H, GX, GY, I, X0, Y0, X1, Y1, CtrlSpan: Integer;
  E: TReferenceViewerEdgeView;
  N, SrcN, DstN: TReferenceViewerNodeView;
  Desc: TCgeAssetTypeDescriptor;
  Bez: array[0..3] of TPoint;
begin
  C := FPaintGraph.Canvas;
  W := FPaintGraph.Width;
  H := FPaintGraph.Height;

  { Re-layout cleanly if PaintBox geometry updated }
  RecomputeSnapshot;

  C.Brush.Color := RGBToColor(15, 17, 20);
  C.FillRect(0, 0, W, H);

  { Subtle Slate blueprint graph grid }
  C.Pen.Color := RGBToColor(24, 27, 32);
  GX := 0;
  while GX < W do
  begin
    C.Line(GX, 0, GX, H);
    Inc(GX, 24);
  end;
  GY := 0;
  while GY < H do
  begin
    C.Line(0, GY, W, GY);
    Inc(GY, 24);
  end;

  { Top Reference Viewer Header + Delete Safety Badge }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(22, 25, 30);
  C.Pen.Color := RGBToColor(48, 54, 64);
  C.Rectangle(0, 0, W, 50);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(135, 204, 255);
  C.TextOut(12, 8, Format('EdGraph_ReferenceViewer — Depth %d Hops | Hard (Cyan) vs. Soft (Pink) Edges',
    [FDepthLimit]));

  if FSnapshot.SafeToDelete then
  begin
    C.Font.Color := RGBToColor(98, 232, 148);
    C.TextOut(12, 27, 'Delete Guard: SAFE TO DELETE (0 Referencers)');
  end else
  begin
    C.Font.Color := RGBToColor(255, 136, 92);
    C.TextOut(12, 27, Format('Delete Guard: REFERENCED BY %d DIRECT / %d TOTAL UPSTREAM ASSETS',
      [FSnapshot.DirectReferencerCount, FSnapshot.TransitiveReferencerCount]));
  end;

  { Draw Cubic Bezier Reference Wires }
  for I := 0 to High(FSnapshot.Edges) do
  begin
    E := FSnapshot.Edges[I];
    SrcN := FSnapshot.Nodes[E.FromNodeIndex];
    DstN := FSnapshot.Nodes[E.ToNodeIndex];
    X0 := SrcN.BoxLeft + SrcN.BoxWidth;
    Y0 := SrcN.BoxTop + (SrcN.BoxHeight div 2);
    X1 := DstN.BoxLeft;
    Y1 := DstN.BoxTop + (DstN.BoxHeight div 2);
    CtrlSpan := Max(28, Abs(X1 - X0) div 2);

    Bez[0] := Point(X0, Y0);
    Bez[1] := Point(X0 + CtrlSpan, Y0);
    Bez[2] := Point(X1 - CtrlSpan, Y1);
    Bez[3] := Point(X1, Y1);

    if E.Strength = arsHardReference then
    begin
      C.Pen.Color := RGBToColor(96, 206, 255);
      C.Pen.Style := psSolid;
      C.Pen.Width := 2;
    end else
    begin
      C.Pen.Color := RGBToColor(232, 118, 224);
      C.Pen.Style := psDash;
      C.Pen.Width := 2;
    end;
    C.PolyBezier(Bez, False, False);
    C.Pen.Style := psSolid;
    C.Pen.Width := 1;
  end;

  { Draw Reference Viewer Asset Cards }
  for I := 0 to High(FSnapshot.Nodes) do
  begin
    N := FSnapshot.Nodes[I];
    Desc := TAssetReferenceRegistry.GetDescriptor(N.Kind);

    C.Brush.Style := bsSolid;
    if N.HopOffset = 0 then
    begin
      C.Brush.Color := RGBToColor(28, 48, 82);
      C.Pen.Color := RGBToColor(255, 168, 46);
      C.Pen.Width := 2;
    end else
    begin
      C.Brush.Color := RGBToColor(26, 29, 36);
      C.Pen.Color := RGBToColor(Desc.AccentRgb.X, Desc.AccentRgb.Y, Desc.AccentRgb.Z);
      C.Pen.Width := 1;
    end;
    C.RoundRect(N.BoxLeft, N.BoxTop, N.BoxLeft + N.BoxWidth, N.BoxTop + N.BoxHeight, 7, 7);
    C.Pen.Width := 1;

    { Left UE5 Class Color Ribbon }
    C.Brush.Color := RGBToColor(Desc.AccentRgb.X, Desc.AccentRgb.Y, Desc.AccentRgb.Z);
    C.Pen.Color := C.Brush.Color;
    C.Rectangle(N.BoxLeft + 2, N.BoxTop + 4, N.BoxLeft + 7, N.BoxTop + N.BoxHeight - 4);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(N.BoxLeft + 11, N.BoxTop + 6, Copy(N.DisplayName, 1, 17));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(178, 192, 212);
    C.TextOut(N.BoxLeft + 11, N.BoxTop + 26, Format('[%s] %s %.0fKB',
      [StrUtils.IfThen(N.HopOffset > 0, '+' + IntToStr(N.HopOffset), IntToStr(N.HopOffset)),
       Desc.ShortBadge, N.InclusiveBytes / 1024.0]));
  end;
end;

end.

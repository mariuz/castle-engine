{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Unreal Engine 5.5 Modeling Mode / FMeshDescription Live X3D Buffer Binding
  Studio (@link(TX3DMeshBufferBindingForm)), featuring an embedded hardware-
  accelerated OpenGL/Vulkan @link(TSubEditor3DViewportHostPanel) rendering live
  @link(TIndexedTriangleSetNode) & @link(TIndexedFaceSetNode) geometry with
  @link(TColorRGBANode) vertex paint, @code(UV0 + UV2_LIGHTMAP) multi-UVs,
  @link(TTangentNode) MikkTSpace tangents, concave V-HACD hulls, and baked
  Lightmass @link(TPixelTextureNode) atlases (Phase 404 — 124 Studios / 47 MCP). }
unit FormX3DMeshBufferBinding;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene,
  CastleVectors, CastleUtils,
  CastleUvEditor, CastleVertexPaint, CastleMeshEditor, CastleLightmassBaker,
  ToolSubEditorViewport, FormSubEditorViewport, ToolX3DMeshBufferBinding;

type
  TX3DMeshBufferModifiedCallback = procedure(const UndoComment: String) of object;

  TX3DMeshBufferBindingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TX3DMeshBufferModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPreviewArchScene: TCastleScene;
    FPreviewLightmass: TCastleLightmassBaker;
    FLastReport: TX3DMeshBufferReport;
    FLastBind: TX3DMeshBufferBindSummary;

    FLblSummary: TLabel;
    FPaintBuffers: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure EnsurePreviewArchSceneInHost;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBuffersAndUv2Atlas(Sender: TObject);

    procedure BtnSpawnAndBindClick(Sender: TObject);
    procedure BtnPaintMossStrokeClick(Sender: TObject);
    procedure BtnRepackDualUvsClick(Sender: TObject);
    procedure BtnRebakeLightmassClick(Sender: TObject);
    procedure BtnToggleWireframeClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TX3DMeshBufferModifiedCallback = nil);
  end;

implementation

constructor TX3DMeshBufferBindingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TX3DMeshBufferModifiedCallback);
var
  ExistingSc: TCastleScene;
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;

  Caption := 'X3D IndexedFaceSet / IndexedTriangleSet Vertex Color, Collision & UV1/UV2 Buffer Studio (Phase 404)';
  Width := 1360;
  Height := 780;
  Position := poScreenCenter;
  Color := RGBToColor(20, 22, 28);

  FPreviewLightmass := TCastleLightmassBaker.Create(Self);
  FPreviewLightmass.Preset := lbpArchwaySunbeamCloister;
  FPreviewLightmass.BakeStaticLightmaps;

  BuildUi;
  EnsurePreviewArchSceneInHost;

  ExistingSc := TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(FDesignRoot);
  if ExistingSc <> nil then
    TX3DMeshBufferBinder.BindSceneMeshBuffersAcrossAllStudios(
      ExistingSc, FDesignRoot, FDesignOwner, FLastReport, FLastBind)
  else if FPreviewArchScene <> nil then
    TX3DMeshBufferBinder.BindSceneMeshBuffersAcrossAllStudios(
      FPreviewArchScene, FDesignRoot, FDesignOwner, FLastReport, FLastBind);

  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BuildUi;
var
  PnlHeader, PnlToolbar, PnlBody, PnlLeft: TPanel;
  LblTitle: TLabel;

  procedure AddBtn(const ACaption: String; const AHandler: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := PnlToolbar;
    B.Align := alLeft;
    B.AutoSize := True;
    B.BorderSpacing.Around := 4;
    B.Caption := ACaption;
    B.OnClick := AHandler;
  end;

begin
  PnlHeader := TPanel.Create(Self);
  PnlHeader.Parent := Self;
  PnlHeader.Align := alTop;
  PnlHeader.Height := 52;
  PnlHeader.BevelOuter := bvNone;
  PnlHeader.Color := RGBToColor(26, 30, 40);

  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := PnlHeader;
  LblTitle.Align := alTop;
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(235, 240, 250);
  LblTitle.Caption :=
    'UE 5.5 Modeling Mode / FMeshDescription Live X3D Buffer Binder — TCoordinateNode, UV0/UV2_LIGHTMAP, ColorRGBA, Tangents & V-HACD';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(135, 225, 190);
  FLblSummary.Caption := 'Ready.';

  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 36, 46);

  AddBtn('+ Spawn & Bind X3D Archway + Plaza', @BtnSpawnAndBindClick);
  AddBtn('Paint Moss/Snow ColorRGBA', @BtnPaintMossStrokeClick);
  AddBtn('Re-Unwrap UV0 + UV2_LIGHTMAP', @BtnRepackDualUvsClick);
  AddBtn('Bake Lightmass PixelTexture', @BtnRebakeLightmassClick);
  AddBtn('Toggle Lit+Wireframe', @BtnToggleWireframeClick);
  AddBtn('Copy Report', @BtnCopyReportClick);

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(18, 20, 26);

  { Left: FMeshDescription Buffer Cards, Shape Stream Table & UV2 Lightmap Atlas }
  PnlLeft := TPanel.Create(Self);
  PnlLeft.Parent := PnlBody;
  PnlLeft.Align := alLeft;
  PnlLeft.Width := 465;
  PnlLeft.BevelOuter := bvNone;
  PnlLeft.Color := RGBToColor(22, 25, 34);

  FPaintBuffers := TPaintBox.Create(Self);
  FPaintBuffers.Parent := PnlLeft;
  FPaintBuffers.Align := alClient;
  FPaintBuffers.OnPaint := @PaintBuffersAndUv2Atlas;

  { Center: Hardware-Accelerated 3D OpenGL TCastleControl Viewport (Phase 402) }
  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 515;
  FViewportHost.Rig.SetViewMode(sevmLitWireframe);
  FViewportHost.Rig.OrbitCamera(32.0, 12.0);
  FViewportHost.Rig.DollyCamera(1.55);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  { Right: Live Markdown Diagnostic Report }
  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBody;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssAutoBoth;
  FMemoReport.Font.Name := 'Monospace';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(16, 18, 24);
  FMemoReport.Font.Color := RGBToColor(218, 226, 240);
end;

procedure TX3DMeshBufferBindingForm.EnsurePreviewArchSceneInHost;
var
  DummyRep: TX3DMeshBufferReport;
  DummyBind: TX3DMeshBufferBindSummary;
  MeshEd: TCastleMeshEditorAsset;
begin
  if (FViewportHost = nil) or (FViewportHost.Viewport = nil) then
    Exit;
  if FPreviewArchScene = nil then
  begin
    FPreviewArchScene := TX3DMeshBufferBinder.BuildProceduralX3DArchwayPlazaScene(
      Self, 'SM_PersonaArchwayX3D');
    FViewportHost.Viewport.Items.Add(FPreviewArchScene);
    TX3DMeshBufferBinder.BindSceneMeshBuffersAcrossAllStudios(
      FPreviewArchScene, FViewportHost.Viewport, Self, DummyRep, DummyBind);

    MeshEd := FindComponent('SM_X3DLiveHulls') as TCastleMeshEditorAsset;
    if MeshEd <> nil then
      FViewportHost.Rig.BindMeshEditorAsset(MeshEd);
  end;
end;

procedure TX3DMeshBufferBindingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TX3DMeshBufferBindingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Scene: %s | Shapes: %d (ITS=%d, IFS=%d) | Verts: %d / Tris: %d | UV0/UV2: %d/%d (%d ovlp) | ColorRGBA: %d | Tangents: %d | V-HACD: %d Hulls (Doorway=%s) | Lightmass: %dx%d',
    [FLastReport.SceneName,
     FLastReport.ShapeCount,
     FLastReport.IndexedTriangleSetCount,
     FLastReport.IndexedFaceSetCount,
     FLastReport.TotalVertexCount,
     FLastReport.TotalTriangleCount,
     FLastBind.Uv0VerticesWritten,
     FLastBind.Uv2LightmapVerticesWritten,
     FLastBind.Uv2OverlapPairCount,
     FLastBind.ColorRgbaVerticesWritten,
     FLastBind.MikkTangentsWritten,
     FLastBind.ConvexHullsGenerated,
     BoolToStr(FLastBind.DoorwayWalkableClear, True),
     FLastBind.LightmassAtlasResolution,
     FLastBind.LightmassAtlasResolution]);

  FMemoReport.Lines.Text := TX3DMeshBufferBinder.BuildMarkdownReport(FLastReport, FLastBind);
  FPaintBuffers.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TX3DMeshBufferBindingForm.BtnSpawnAndBindClick(Sender: TObject);
begin
  TX3DMeshBufferBinder.SpawnFullBoundX3DMeshPipelineInDesign(
    FDesignRoot, FDesignOwner, FLastReport, FLastBind);
  NotifyModified('Spawn & Bind X3D Mesh Buffers');
  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BtnPaintMossStrokeClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  if FPreviewArchScene <> nil then
    TX3DMeshBufferBinder.WriteVertexPaintColorRGBAToScene(
      FPreviewArchScene, nil, Vector3(1.15, 0.85, 0.20), 2.10,
      FLastBind.ColorRgbaVerticesWritten, FLastBind.PaintedNonDefaultVertices);
  Sc := TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(FDesignRoot);
  if Sc <> nil then
  begin
    TX3DMeshBufferBinder.WriteVertexPaintColorRGBAToScene(
      Sc, nil, Vector3(1.15, 0.85, 0.20), 2.10,
      FLastBind.ColorRgbaVerticesWritten, FLastBind.PaintedNonDefaultVertices);
    TX3DMeshBufferBinder.InspectSceneMeshBuffers(Sc, FLastReport);
  end;
  NotifyModified('Paint ColorRGBA Moss/Snow Stroke on X3D Mesh');
  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BtnRepackDualUvsClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  if FPreviewArchScene <> nil then
    TX3DMeshBufferBinder.WriteDualUvChannelsToScene(
      FPreviewArchScene, nil,
      FLastBind.Uv0VerticesWritten, FLastBind.Uv2LightmapVerticesWritten,
      FLastBind.Uv2OverlapPairCount);
  Sc := TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(FDesignRoot);
  if Sc <> nil then
  begin
    TX3DMeshBufferBinder.WriteDualUvChannelsToScene(
      Sc, nil,
      FLastBind.Uv0VerticesWritten, FLastBind.Uv2LightmapVerticesWritten,
      FLastBind.Uv2OverlapPairCount);
    TX3DMeshBufferBinder.InspectSceneMeshBuffers(Sc, FLastReport);
  end;
  NotifyModified('Re-Unwrap X3D MultiTextureCoordinate UV0 + UV2_LIGHTMAP');
  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BtnRebakeLightmassClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  if FPreviewArchScene <> nil then
    TX3DMeshBufferBinder.WriteBakedLightmassPixelTextureToScene(
      FPreviewArchScene, FPreviewLightmass,
      FLastBind.LightmassAtlasResolution, FLastBind.LightmassValidTexels,
      FLastBind.LightmassUndilatedGutters);
  Sc := TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(FDesignRoot);
  if Sc <> nil then
  begin
    TX3DMeshBufferBinder.WriteBakedLightmassPixelTextureToScene(
      Sc, FPreviewLightmass,
      FLastBind.LightmassAtlasResolution, FLastBind.LightmassValidTexels,
      FLastBind.LightmassUndilatedGutters);
    TX3DMeshBufferBinder.InspectSceneMeshBuffers(Sc, FLastReport);
  end;
  NotifyModified('Bake Lightmass PixelTexture onto X3D PhysicalMaterial');
  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BtnToggleWireframeClick(Sender: TObject);
begin
  if FViewportHost = nil then
    Exit;
  if FViewportHost.Rig.ViewMode = sevmLitWireframe then
    FViewportHost.Rig.SetViewMode(sevmLitPbr)
  else
    FViewportHost.Rig.SetViewMode(sevmLitWireframe);
  RefreshView;
end;

procedure TX3DMeshBufferBindingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TX3DMeshBufferBindingForm.PaintBuffersAndUv2Atlas(Sender: TObject);
var
  C: TCanvas;
  W, H, CardW, I, Y, AX, AY, Res, CellPx, AtlasLeft, AtlasTop: Integer;
  ColRGB: TVector3;
  ShInfo: TX3DShapeBufferInfo;

  procedure DrawCard(const X, TopY, CW, CH: Integer;
    const ATitle, AMetric: String; const AAccent: TColor);
  begin
    C.Brush.Color := RGBToColor(30, 35, 48);
    C.Pen.Color := AAccent;
    C.RoundRect(X, TopY, X + CW, TopY + CH, 6, 6);
    C.Font.Style := [fsBold];
    C.Font.Color := AAccent;
    C.TextOut(X + 8, TopY + 5, ATitle);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(225, 232, 245);
    C.TextOut(X + 8, TopY + 24, AMetric);
  end;

begin
  C := FPaintBuffers.Canvas;
  W := FPaintBuffers.Width;
  H := FPaintBuffers.Height;

  C.Brush.Color := RGBToColor(20, 23, 32);
  C.FillRect(0, 0, W, H);

  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(245, 205, 110);
  C.TextOut(12, 8, 'FMeshDescription 4-Studio X3D Buffer Streams');

  CardW := Max(90, (W - 32) div 2);
  DrawCard(12, 28, CardW, 46, 'MultiTexCoord UV0 + UV2',
    Format('%d UV0 | %d UV2 (%d ovlp)',
      [FLastBind.Uv0VerticesWritten, FLastBind.Uv2LightmapVerticesWritten, FLastBind.Uv2OverlapPairCount]),
    RGBToColor(95, 205, 255));
  DrawCard(20 + CardW, 28, CardW, 46, 'TColorRGBANode Paint',
    Format('%d RGBA (%d Painted)',
      [FLastBind.ColorRgbaVerticesWritten, FLastBind.PaintedNonDefaultVertices]),
    RGBToColor(115, 240, 165));
  DrawCard(12, 80, CardW, 46, 'TTangentNode & V-HACD',
    Format('%d Tang | %d Hulls (Clear=%s)',
      [FLastBind.MikkTangentsWritten, FLastBind.ConvexHullsGenerated, BoolToStr(FLastBind.DoorwayWalkableClear, True)]),
    RGBToColor(255, 180, 95));
  DrawCard(20 + CardW, 80, CardW, 46, 'TPixelTexture Lightmass',
    Format('%dx%d (%d Gutter Leaks)',
      [FLastBind.LightmassAtlasResolution, FLastBind.LightmassAtlasResolution, FLastBind.LightmassUndilatedGutters]),
    RGBToColor(215, 145, 255));

  { Section 2: Per-Shape X3D Node Stream Table }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(150, 220, 255);
  C.TextOut(12, 136, Format('Live X3D Polygonal Shapes (%d Shapes — %d Verts, %d Tris)',
    [FLastReport.ShapeCount, FLastReport.TotalVertexCount, FLastReport.TotalTriangleCount]));

  Y := 158;
  for I := 0 to High(FLastReport.Shapes) do
  begin
    ShInfo := FLastReport.Shapes[I];
    C.Brush.Color := RGBToColor(28, 33, 46);
    C.Pen.Color := RGBToColor(60, 72, 98);
    C.RoundRect(12, Y, W - 12, Y + 44, 5, 5);
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(235, 240, 250);
    C.TextOut(20, Y + 4, Format('%s  [%s]', [ShInfo.ShapeName, ShInfo.GeometryClass]));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(145, 230, 180);
    C.TextOut(20, Y + 23, Format('%dv / %dt  |  UV0=%s  UV2=%s  ColorRGBA=%s  Tangents=%s',
      [ShInfo.VertexCount, ShInfo.TriangleCount,
       BoolToStr(ShInfo.HasUv0, True),
       BoolToStr(ShInfo.HasUv2Lightmap, True),
       BoolToStr(ShInfo.HasColorRGBA, True),
       BoolToStr(ShInfo.HasTangents, True)]));
    C.Brush.Style := bsSolid;
    Inc(Y, 50);
  end;

  { Section 3: Live Baked UV2_LIGHTMAP TPixelTextureNode + Shelf Cell Grid }
  Inc(Y, 6);
  if (FPreviewLightmass <> nil) and (Y + 120 < H) then
  begin
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(255, 210, 120);
    C.TextOut(12, Y, 'Bound TPixelTextureNode (UV2_LIGHTMAP Irradiance + 2px Gutter Dilate)');
    Inc(Y, 22);

    Res := Max(8, FPreviewLightmass.AtlasResolution);
    CellPx := Max(4, Min((H - Y - 20) div Res, (W - 40) div Res));
    AtlasLeft := 16;
    AtlasTop := Y;

    for AY := 0 to Res - 1 do
      for AX := 0 to Res - 1 do
      begin
        ColRGB := FPreviewLightmass.EvaluateAtlasDisplayRGB(AX, AY);
        C.Brush.Color := RGBToColor(
          Round(EnsureRange(ColRGB.X, 0.0, 1.0) * 255.0),
          Round(EnsureRange(ColRGB.Y, 0.0, 1.0) * 255.0),
          Round(EnsureRange(ColRGB.Z, 0.0, 1.0) * 255.0));
        C.Pen.Style := psClear;
        C.Rectangle(
          AtlasLeft + AX * CellPx,
          AtlasTop + (Res - 1 - AY) * CellPx,
          AtlasLeft + (AX + 1) * CellPx + 1,
          AtlasTop + (Res - AY) * CellPx + 1);
      end;
    C.Pen.Style := psSolid;
    C.Brush.Style := bsClear;
    C.Pen.Color := RGBToColor(110, 215, 255);
    C.Rectangle(AtlasLeft, AtlasTop, AtlasLeft + Res * CellPx, AtlasTop + Res * CellPx);
    C.Brush.Style := bsSolid;
  end;
end;

end.

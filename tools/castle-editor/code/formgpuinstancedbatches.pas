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

{ Unreal Engine 5.5 Hardware-Instanced GPU Transform-Matrix Batch Studio
  (@link(TGpuInstancedBatchesForm) — `ISM` / `HISM` & `FInstanceSceneData`
  Parity, Phase 407). }
unit FormGpuInstancedBatches;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors, CastleUtils,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGpuInstancedBatches;

type
  TGpuInstancedBatchesModifiedCallback = procedure(const UndoComment: String) of object;

  TGpuInstancedBatchesForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGpuInstancedBatchesModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPreviewBatchScene: TCastleScene;
    FBatchHandle: TGpuInstancedBatchHandle;
    FLastReport: TGpuBatchTelemetryReport;
    FSimTimeSec: Single;
    FCamYawDeg: Single;

    FLblSummary: TLabel;
    FPaintHism: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildPreviewDomain(const ADomain: TGpuBatchSourceDomain);
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintHismClusterMapAndLayout(Sender: TObject);

    procedure BtnBatchPcgForestClick(Sender: TObject);
    procedure BtnBatchPackedColumnsClick(Sender: TObject);
    procedure BtnBatchMassCrowdClick(Sender: TObject);
    procedure BtnStepDynamicVboClick(Sender: TObject);
    procedure BtnSweepFrustumCullClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGpuInstancedBatchesModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TGpuInstancedBatchesForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGpuInstancedBatchesModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FBatchHandle := TGpuInstancedBatchHandle.Create;
  FSimTimeSec := 0.35;
  FCamYawDeg := 208.0;

  Caption := 'UE 5.5 Hardware-Instanced GPU Transform-Matrix Batch Studio (ISM / HISM & FInstanceSceneData — Phase 407)';
  Width := 1380;
  Height := 800;
  Position := poScreenCenter;
  Color := RGBToColor(22, 22, 24);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildPreviewDomain(gbsdFoliageBiome);
  RefreshView;
end;

destructor TGpuInstancedBatchesForm.Destroy;
begin
  if (FPreviewBatchScene <> nil) and (FPreviewBatchScene.RootNode <> nil) then
    FPreviewBatchScene.SetEffects([]);
  FreeAndNil(FBatchHandle);
  inherited Destroy;
end;

procedure TGpuInstancedBatchesForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGpuInstancedBatchesForm.BuildUi;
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

  AddBtn('Batch Foliage Pines (196 -> 1 Draw)', @BtnBatchPcgForestClick);
  AddBtn('Batch Packed Colonnade (144 -> 1 Draw)', @BtnBatchPackedColumnsClick);
  AddBtn('Batch MassEntity Crowd (200 -> 1 Draw)', @BtnBatchMassCrowdClick);
  AddBtn('Step Dynamic VBO + Wind (0 Recompiles)', @BtnStepDynamicVboClick);
  AddBtn('Sweep HISM Frustum Cone', @BtnSweepFrustumCullClick);
  AddBtn('Copy HISM Report', @BtnCopyReportClick);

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
    'UE 5.5 UInstancedStaticMeshComponent (ISM) & UHierarchicalInstancedStaticMeshComponent (HISM) — 64B FInstanceSceneData GPU VBO';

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
  PnlBody.Color := RGBToColor(17, 17, 19);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 520;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;
  if FViewportHost.Viewport <> nil then
    FViewportHost.Viewport.Camera.SetView(
      Vector3(18.0, 14.5, 22.0),
      Vector3(-0.56, -0.42, -0.71).Normalize,
      Vector3(0.0, 1.0, 0.0));

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 600;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 455;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(20, 22, 26);

  FPaintHism := TPaintBox.Create(Self);
  FPaintHism.Parent := PnlCenter;
  FPaintHism.Align := alClient;
  FPaintHism.OnPaint := @PaintHismClusterMapAndLayout;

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

procedure TGpuInstancedBatchesForm.RebuildPreviewDomain(
  const ADomain: TGpuBatchSourceDomain);
var
  DummyRep: TGpuBatchTelemetryReport;
  DesignHandle: TGpuInstancedBatchHandle;
begin
  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPreviewBatchScene := TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
      FViewportHost.Viewport, Self, ADomain, FBatchHandle, FLastReport);
    { Scale preview cluster comfortably inside sub-editor orbit camera }
    if FPreviewBatchScene <> nil then
      FPreviewBatchScene.Scale := Vector3(0.22, 0.22, 0.22);
    if FViewportHost.Viewport <> nil then
      FViewportHost.Viewport.Camera.SetView(
        Vector3(4.2, 3.6, 5.2),
        Vector3(-0.58, -0.45, -0.68).Normalize,
        Vector3(0.0, 1.0, 0.0));
  end;

  { Also sync into open editor design if present }
  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    DesignHandle := TGpuInstancedBatchHandle.Create;
    try
      TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
        FDesignRoot, FDesignOwner, ADomain, DesignHandle, DummyRep);
    finally
      FreeAndNil(DesignHandle);
    end;
    NotifyModified('Spawn GPU Instanced Batch');
  end;
end;

procedure TGpuInstancedBatchesForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | %d -> %d Draw Call (-%.1f%%) | Clusters: %d/%d Visible (LOD0:%d LOD1:%d LOD2:%d Culled:%d) | VBO: %.1f KB | Fast Updates: %d',
    [TGpuInstancedBatchBuilder.DomainTitle(FLastReport.SourceDomain),
     FLastReport.NaiveDrawCalls,
     FLastReport.GpuBatchedDrawCalls,
     FLastReport.DrawCallReductionPercent,
     FLastReport.VisibleHismClusters,
     FLastReport.TotalHismClusters,
     FLastReport.Lod0Clusters,
     FLastReport.Lod1Clusters,
     FLastReport.Lod2Clusters,
     FLastReport.CulledHismClusters,
     FLastReport.InstanceBufferBytes / 1024.0,
     FLastReport.DynamicTransformUpdates]);

  FMemoReport.Lines.Text :=
    TGpuInstancedBatchBuilder.BuildMarkdownReport(FLastReport, FBatchHandle);
  FPaintHism.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGpuInstancedBatchesForm.BtnBatchPcgForestClick(Sender: TObject);
begin
  RebuildPreviewDomain(gbsdFoliageBiome);
  RefreshView;
end;

procedure TGpuInstancedBatchesForm.BtnBatchPackedColumnsClick(Sender: TObject);
begin
  RebuildPreviewDomain(gbsdPackedLevelActor);
  RefreshView;
end;

procedure TGpuInstancedBatchesForm.BtnBatchMassCrowdClick(Sender: TObject);
begin
  RebuildPreviewDomain(gbsdMassEntityCrowd);
  RefreshView;
end;

procedure TGpuInstancedBatchesForm.BtnStepDynamicVboClick(Sender: TObject);
var
  UpdatedInsts: TGpuInstanceRecordArray;
  I: Integer;
  S, C: Single;
begin
  FSimTimeSec := FSimTimeSec + 0.35;
  UpdatedInsts := Copy(FBatchHandle.Instances, 0, Length(FBatchHandle.Instances));
  for I := 0 to High(UpdatedInsts) do
  begin
    UpdatedInsts[I].YawRadians := UpdatedInsts[I].YawRadians + 0.18;
    if FBatchHandle.SourceDomain = gbsdMassEntityCrowd then
    begin
      SinCos(UpdatedInsts[I].YawRadians, S, C);
      UpdatedInsts[I].Position := UpdatedInsts[I].Position + Vector3(S * 0.22, 0.0, C * 0.22);
    end;
  end;
  TGpuInstancedBatchBuilder.UpdateInstanceTransformsOnGpu(
    FBatchHandle, UpdatedInsts, FSimTimeSec, 1.15);
  TGpuInstancedBatchBuilder.EvaluateHismCullingAndLod(
    FBatchHandle, Vector3(0, 10, 22),
    Vector3(Sin(DegToRad(FCamYawDeg)), -0.30, Cos(DegToRad(FCamYawDeg))).Normalize,
    52.0, 48.0, FLastReport);
  RefreshView;
end;

procedure TGpuInstancedBatchesForm.BtnSweepFrustumCullClick(Sender: TObject);
var
  Dir: TVector3;
begin
  FCamYawDeg := FCamYawDeg + 38.0;
  Dir := Vector3(Sin(DegToRad(FCamYawDeg)), -0.25, Cos(DegToRad(FCamYawDeg))).Normalize;
  TGpuInstancedBatchBuilder.EvaluateHismCullingAndLod(
    FBatchHandle, Vector3(0, 8, 20), Dir, 42.0, 36.0, FLastReport);
  RefreshView;
end;

procedure TGpuInstancedBatchesForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TGpuInstancedBatchesForm.PaintHismClusterMapAndLayout(Sender: TObject);
var
  C: TCanvas;
  W, H, MapSize, MapLeft, MapTop, CellW, I, CX, CY, ByteX, ByteW: Integer;
  Cl: THismClusterNode;
  FillCol, BdrCol: TColor;
begin
  C := FPaintHism.Canvas;
  W := FPaintHism.ClientWidth;
  H := FPaintHism.ClientHeight;
  if (W < 60) or (H < 60) then Exit;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(20, 20, 22);
  C.FillRect(Rect(0, 0, W, H));

  { Section 1: KPI Cards }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(245, 186, 72);
  C.Brush.Style := bsClear;
  C.TextOut(14, 10, 'UE 5.5 HISM Spatial Cluster Tree & Frustum-Cone LOD Map');

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(26, 36, 48);
  C.Pen.Color := RGBToColor(58, 136, 224);
  C.RoundRect(14, 34, W div 2 - 6, 86, 8, 8);

  C.Brush.Color := RGBToColor(24, 42, 32);
  C.Pen.Color := RGBToColor(62, 186, 112);
  C.RoundRect(W div 2 + 6, 34, W - 14, 86, 8, 8);

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(115, 196, 255);
  C.TextOut(24, 41, 'Draw-Call Consolidation');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(24, 61, Format('%d Transforms -> 1 GPU VBO (-%.1f%%)',
    [FLastReport.NaiveDrawCalls, FLastReport.DrawCallReductionPercent]));

  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 224, 146);
  C.TextOut(W div 2 + 16, 41, 'Zero-Recompile GPU Stream');
  C.Font.Style := [];
  C.Font.Color := clWhite;
  C.TextOut(W div 2 + 16, 61, Format('%d Compiles | %d Fast VBO Sends',
    [FLastReport.ShaderCompileCount, FLastReport.DynamicTransformUpdates]));

  { Section 2: 4x4 HISM Cluster Grid }
  MapLeft := 24;
  MapTop := 104;
  MapSize := Min(W - 48, Max(180, H - 255));
  CellW := MapSize div TGpuInstancedBatchBuilder.HismGridDim;

  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(15, 16, 18);
  C.Pen.Color := RGBToColor(54, 58, 66);
  C.Rectangle(MapLeft - 4, MapTop - 4,
    MapLeft + CellW * TGpuInstancedBatchBuilder.HismGridDim + 4,
    MapTop + CellW * TGpuInstancedBatchBuilder.HismGridDim + 4);

  for I := 0 to High(FBatchHandle.Clusters) do
  begin
    Cl := FBatchHandle.Clusters[I];
    CX := MapLeft + Cl.GridX * CellW;
    CY := MapTop + Cl.GridZ * CellW;

    if Cl.IsCulled then
    begin
      FillCol := RGBToColor(46, 24, 24);
      BdrCol := RGBToColor(148, 56, 56);
    end else
    case Cl.ActiveLodTier of
      0: begin FillCol := RGBToColor(26, 86, 54); BdrCol := RGBToColor(78, 220, 134); end;
      1: begin FillCol := RGBToColor(32, 68, 108); BdrCol := RGBToColor(96, 178, 255); end;
    else
      begin FillCol := RGBToColor(86, 66, 24); BdrCol := RGBToColor(238, 184, 68); end;
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := FillCol;
    C.Pen.Color := BdrCol;
    C.RoundRect(CX + 3, CY + 3, CX + CellW - 3, CY + CellW - 3, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(CX + 9, CY + 8, Format('C#%02d (%d)',
      [Cl.ClusterIndex, Length(Cl.InstanceIndices)]));
    C.Font.Style := [];
    C.Font.Color := BdrCol;
    if Cl.IsCulled then
      C.TextOut(CX + 9, CY + 27, 'CULLED')
    else
      C.TextOut(CX + 9, CY + 27, Format('LOD%d Active', [Cl.ActiveLodTier]));
  end;

  { Section 3: 64-Byte UE5 FInstanceSceneData Cache-Line Stride Diagram }
  MapTop := MapTop + CellW * TGpuInstancedBatchBuilder.HismGridDim + 20;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(125, 200, 255);
  C.Brush.Style := bsClear;
  C.TextOut(14, MapTop,
    'UE 5.5 FInstanceSceneData 64-Byte GPU VBO Stride (4x TFloatVertexAttributeNode)');

  ByteW := (W - 28) div 4;
  for I := 0 to 3 do
  begin
    ByteX := 14 + I * ByteW;
    C.Brush.Style := bsSolid;
    if I < 3 then
    begin
      C.Brush.Color := RGBToColor(28, 46, 72);
      C.Pen.Color := RGBToColor(78, 152, 236);
    end else
    begin
      C.Brush.Color := RGBToColor(62, 34, 76);
      C.Pen.Color := RGBToColor(186, 118, 242);
    end;
    C.RoundRect(ByteX + 2, MapTop + 24, ByteX + ByteW - 2, MapTop + 76, 6, 6);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    if I < 3 then
      C.TextOut(ByteX + 8, MapTop + 30, Format('a_ism_row%d (16B)', [I]))
    else
      C.TextOut(ByteX + 8, MapTop + 30, 'a_ism_custom (16B)');

    C.Font.Style := [];
    C.Font.Color := RGBToColor(186, 198, 214);
    case I of
      0: C.TextOut(ByteX + 8, MapTop + 50, '[M00 M10 M20 Tx]');
      1: C.TextOut(ByteX + 8, MapTop + 50, '[M01 M11 M21 Ty]');
      2: C.TextOut(ByteX + 8, MapTop + 50, '[M02 M12 M22 Tz]');
      3: C.TextOut(ByteX + 8, MapTop + 50, '[TintRGB PhaseW]');
    end;
  end;
end;

end.

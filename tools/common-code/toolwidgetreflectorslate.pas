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
  Retainer Cache & `Slate Insights` Paint Profiler
  (@link(TWidgetReflectorSlateProfiler) — `SWidgetReflector` Parity,
  Phase 439). }
unit ToolWidgetReflectorSlate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TSlateVisibilityHitMode = (
    svhmVisibleBlocking,
    svhmSelfHitTestInvisible,
    svhmHitTestInvisiblePassThrough
  );

  TSlateDpiProfile = (
    sdp1080pScale100,
    sdp1440pScale133,
    sdp4kUhdScale200
  );

  TSlateReflectorNode = record
    WidgetIndex: Integer;
    WidgetName: String;
    WidgetClass: String;
    VisibilityMode: TSlateVisibilityHitMode;
    IsVolatileUncached: Boolean;
    CachedInInvalidationBox: Boolean;
    DrawElementCount: Integer;
    NormRectMin: TVector2;
    NormRectMax: TVector2;
  end;

  TSlateReflectorReport = record
    DpiProfile: TSlateDpiProfile;
    DpiScaleFactor: Single;
    InvalidationCacheEnabled: Boolean;
    TotalWidgetNodes: Integer;
    CachedStaticWidgetCount: Integer;
    VolatileRepaintWidgetCount: Integer;
    TotalDrawElements: Integer;
    FrameRepaintedElements: Integer;
    SlatePrepassAndPaintMs: Single;
    PaintSavingsPercent: Single;
    HitPickedWidgetName: String;
  end;

  { Evaluates UE 5.5 `SWidgetReflector` hit-test ray picking (`Visible` vs
    `SelfHitTestInvisible`), `SInvalidationPanel` static widget caching vs
    volatile widget repaints, and DPI layout scaling. }
  TWidgetReflectorSlateProfiler = class
  private
    FDpiProfile: TSlateDpiProfile;
    FInvalidationCacheEnabled: Boolean;
    FCursorNormUV: TVector2;
    FNodes: array[0..7] of TSlateReflectorNode;
    FLastReport: TSlateReflectorReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function ProfileSlateHierarchy: TSlateReflectorReport;
    function GetNode(const AIndex: Integer): TSlateReflectorNode;
    function SpawnHud3dExplodedLayersInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function DpiTitle(const ADpi: TSlateDpiProfile): String;
    class function VisibilityTitle(const AVis: TSlateVisibilityHitMode): String;
    class function BuildMarkdownReport(const AReport: TSlateReflectorReport;
      const AProf: TWidgetReflectorSlateProfiler): String;

    property DpiProfile: TSlateDpiProfile read FDpiProfile write FDpiProfile;
    property InvalidationCacheEnabled: Boolean read FInvalidationCacheEnabled write FInvalidationCacheEnabled;
    property CursorNormUV: TVector2 read FCursorNormUV write FCursorNormUV;
    property LastReport: TSlateReflectorReport read FLastReport;
  end;

implementation

constructor TWidgetReflectorSlateProfiler.Create;
begin
  inherited Create;
  FDpiProfile := sdp1440pScale133;
  FInvalidationCacheEnabled := True;
  FCursorNormUV := Vector2(0.82, 0.84);
  ProfileSlateHierarchy;
end;

function TWidgetReflectorSlateProfiler.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TWidgetReflectorSlateProfiler.DpiTitle(
  const ADpi: TSlateDpiProfile): String;
begin
  case ADpi of
    sdp1080pScale100: Result := '1920x1080 FHD (DPI Scale 1.00x)';
    sdp1440pScale133: Result := '2560x1440 QHD (DPI Scale 1.33x)';
    sdp4kUhdScale200: Result := '3840x2160 4K UHD (DPI Scale 2.00x)';
  end;
end;

class function TWidgetReflectorSlateProfiler.VisibilityTitle(
  const AVis: TSlateVisibilityHitMode): String;
begin
  case AVis of
    svhmVisibleBlocking:             Result := 'Visible (Hit-Testable)';
    svhmSelfHitTestInvisible:        Result := 'SelfHitTestInvisible';
    svhmHitTestInvisiblePassThrough: Result := 'HitTestInvisible';
  end;
end;

function TWidgetReflectorSlateProfiler.ProfileSlateHierarchy: TSlateReflectorReport;
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.DpiProfile := FDpiProfile;
  Result.InvalidationCacheEnabled := FInvalidationCacheEnabled;
  Result.TotalWidgetNodes := 8;

  case FDpiProfile of
    sdp1080pScale100: Result.DpiScaleFactor := 1.00;
    sdp1440pScale133: Result.DpiScaleFactor := 1.33;
    sdp4kUhdScale200: Result.DpiScaleFactor := 2.00;
  end;

  FNodes[0].WidgetName := 'WBP_HUD_RootCanvas';
  FNodes[0].WidgetClass := 'UCanvasPanel';
  FNodes[0].VisibilityMode := svhmSelfHitTestInvisible;
  FNodes[0].IsVolatileUncached := False;
  FNodes[0].DrawElementCount := 8;
  FNodes[0].NormRectMin := Vector2(0.02, 0.02);
  FNodes[0].NormRectMax := Vector2(0.98, 0.98);

  FNodes[1].WidgetName := 'InvBox_TopCompassRibbon';
  FNodes[1].WidgetClass := 'UInvalidationBox';
  FNodes[1].VisibilityMode := svhmHitTestInvisiblePassThrough;
  FNodes[1].IsVolatileUncached := False;
  FNodes[1].DrawElementCount := 64;
  FNodes[1].NormRectMin := Vector2(0.26, 0.05);
  FNodes[1].NormRectMax := Vector2(0.74, 0.14);

  FNodes[2].WidgetName := 'Retainer_RadarMinimap';
  FNodes[2].WidgetClass := 'URetainerBox (Phase 3Hz)';
  FNodes[2].VisibilityMode := svhmVisibleBlocking;
  FNodes[2].IsVolatileUncached := False;
  FNodes[2].DrawElementCount := 92;
  FNodes[2].NormRectMin := Vector2(0.05, 0.06);
  FNodes[2].NormRectMax := Vector2(0.22, 0.30);

  FNodes[3].WidgetName := 'InvBox_QuestTrackerLog';
  FNodes[3].WidgetClass := 'UInvalidationBox';
  FNodes[3].VisibilityMode := svhmHitTestInvisiblePassThrough;
  FNodes[3].IsVolatileUncached := False;
  FNodes[3].DrawElementCount := 76;
  FNodes[3].NormRectMin := Vector2(0.74, 0.16);
  FNodes[3].NormRectMax := Vector2(0.96, 0.44);

  FNodes[4].WidgetName := 'InvBox_AbilityHotbar8Slot';
  FNodes[4].WidgetClass := 'UInvalidationBox';
  FNodes[4].VisibilityMode := svhmVisibleBlocking;
  FNodes[4].IsVolatileUncached := False;
  FNodes[4].DrawElementCount := 96;
  FNodes[4].NormRectMin := Vector2(0.28, 0.82);
  FNodes[4].NormRectMax := Vector2(0.70, 0.95);

  FNodes[5].WidgetName := 'Volatile_CrosshairSpread';
  FNodes[5].WidgetClass := 'UImage [bIsVolatile]';
  FNodes[5].VisibilityMode := svhmHitTestInvisiblePassThrough;
  FNodes[5].IsVolatileUncached := True;
  FNodes[5].DrawElementCount := 16;
  FNodes[5].NormRectMin := Vector2(0.46, 0.44);
  FNodes[5].NormRectMax := Vector2(0.54, 0.56);

  FNodes[6].WidgetName := 'Volatile_AmmoAndHeatReadout';
  FNodes[6].WidgetClass := 'UTextBlock [bIsVolatile]';
  FNodes[6].VisibilityMode := svhmVisibleBlocking;
  FNodes[6].IsVolatileUncached := True;
  FNodes[6].DrawElementCount := 28;
  FNodes[6].NormRectMin := Vector2(0.74, 0.78);
  FNodes[6].NormRectMax := Vector2(0.95, 0.94);

  FNodes[7].WidgetName := 'FullScreen_VignetteOverlay';
  FNodes[7].WidgetClass := 'UBorder';
  FNodes[7].VisibilityMode := svhmHitTestInvisiblePassThrough;
  FNodes[7].IsVolatileUncached := False;
  FNodes[7].DrawElementCount := 12;
  FNodes[7].NormRectMin := Vector2(0.00, 0.00);
  FNodes[7].NormRectMax := Vector2(1.00, 1.00);

  Result.HitPickedWidgetName := 'None (Pass-Through to 3D Viewport)';
  for I := 0 to 7 do
  begin
    FNodes[I].WidgetIndex := I;
    FNodes[I].CachedInInvalidationBox :=
      FInvalidationCacheEnabled and (not FNodes[I].IsVolatileUncached);
    Inc(Result.TotalDrawElements, FNodes[I].DrawElementCount);

    if FNodes[I].CachedInInvalidationBox then
      Inc(Result.CachedStaticWidgetCount)
    else
    begin
      Inc(Result.VolatileRepaintWidgetCount);
      Inc(Result.FrameRepaintedElements, FNodes[I].DrawElementCount);
    end;

    { Deepest VisibleBlocking widget containing CursorNormUV wins Hit-Test }
    if (FNodes[I].VisibilityMode = svhmVisibleBlocking) and
       (FCursorNormUV.X >= FNodes[I].NormRectMin.X) and
       (FCursorNormUV.X <= FNodes[I].NormRectMax.X) and
       (FCursorNormUV.Y >= FNodes[I].NormRectMin.Y) and
       (FCursorNormUV.Y <= FNodes[I].NormRectMax.Y) then
      Result.HitPickedWidgetName := FNodes[I].WidgetName;
  end;

  Result.PaintSavingsPercent := EnsureRange(
    100.0 * (1.0 - Result.FrameRepaintedElements / Max(1, Result.TotalDrawElements)), 0.0, 99.0);
  Result.SlatePrepassAndPaintMs :=
    0.08 + (Result.FrameRepaintedElements * 0.0044) * Sqrt(Result.DpiScaleFactor);

  FLastReport := Result;
end;

function TWidgetReflectorSlateProfiler.GetNode(
  const AIndex: Integer): TSlateReflectorNode;
begin
  Result := FNodes[EnsureRange(AIndex, 0, 7)];
end;

function TWidgetReflectorSlateProfiler.SpawnHud3dExplodedLayersInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;
var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  Scene: TCastleScene;
  Root: TX3DRootNode;
  Shape: TShapeNode;
  App: TAppearanceNode;
  Mat: TPhysicalMaterialNode;
  Its: TIndexedTriangleSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  PosList, ColList: TVector3List;
  IdxList: TInt32List;
  I: Integer;
  CX, CY, SX, SY: Single;
  CardCol: TVector3;

  procedure EmitBox(const ACenter, AHalf, ACol: TVector3);
  var
    BV: Integer;
    P: array[0..7] of TVector3;
  begin
    BV := PosList.Count;
    P[0] := ACenter + Vector3(-AHalf.X, -AHalf.Y,  AHalf.Z);
    P[1] := ACenter + Vector3( AHalf.X, -AHalf.Y,  AHalf.Z);
    P[2] := ACenter + Vector3( AHalf.X,  AHalf.Y,  AHalf.Z);
    P[3] := ACenter + Vector3(-AHalf.X,  AHalf.Y,  AHalf.Z);
    P[4] := ACenter + Vector3(-AHalf.X, -AHalf.Y, -AHalf.Z);
    P[5] := ACenter + Vector3( AHalf.X, -AHalf.Y, -AHalf.Z);
    P[6] := ACenter + Vector3( AHalf.X,  AHalf.Y, -AHalf.Z);
    P[7] := ACenter + Vector3(-AHalf.X,  AHalf.Y, -AHalf.Z);
    PosList.AddRange([P[0], P[1], P[2], P[3], P[4], P[5], P[6], P[7]]);
    ColList.AddRange([ACol, ACol, ACol*1.15, ACol*1.15, ACol*0.74, ACol*0.74, ACol*0.95, ACol*0.95]);
    IdxList.AddRange([
      BV+0, BV+1, BV+2, BV+0, BV+2, BV+3,
      BV+5, BV+4, BV+7, BV+5, BV+7, BV+6,
      BV+4, BV+0, BV+3, BV+4, BV+3, BV+7,
      BV+1, BV+5, BV+6, BV+1, BV+6, BV+2,
      BV+3, BV+2, BV+6, BV+3, BV+6, BV+7,
      BV+4, BV+5, BV+1, BV+4, BV+1, BV+0]);
  end;

begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then Exit;

  ProfileSlateHierarchy;

  Existing := AOwner.FindComponent('Slate_ExplodedHudStackScene');
  if Existing is TCastleScene then
    FreeAndNil(Existing);

  Scene := TCastleScene.Create(AOwner);
  Scene.Name := 'Slate_ExplodedHudStackScene';
  Root := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  App := TAppearanceNode.Create;
  Mat := TPhysicalMaterialNode.Create;
  Mat.BaseColor := Vector3(1, 1, 1);
  Mat.Roughness := 0.34;
  App.Material := Mat;
  Shape.Appearance := App;

  Its := TIndexedTriangleSetNode.Create;
  Its.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  PosList := Coord.FdPoint.Items;
  ColList := ColNode.FdColor.Items;
  IdxList := Its.FdIndex.Items;

  { Exploded Z-Order 3D Slate Layer Inspector (Cached Green vs Volatile Red) }
  for I := 0 to 6 do
  begin
    CX := ((FNodes[I].NormRectMin.X + FNodes[I].NormRectMax.X) * 0.5 - 0.5) * 3.4;
    CY := (0.5 - (FNodes[I].NormRectMin.Y + FNodes[I].NormRectMax.Y) * 0.5) * 2.2 + 1.25;
    SX := (FNodes[I].NormRectMax.X - FNodes[I].NormRectMin.X) * 1.7;
    SY := (FNodes[I].NormRectMax.Y - FNodes[I].NormRectMin.Y) * 1.1;

    if FNodes[I].CachedInInvalidationBox then
      CardCol := Vector3(0.20, 0.82, 0.52)
    else
      CardCol := Vector3(0.96, 0.36, 0.32);

    EmitBox(Vector3(CX, CY, -0.9 + I * 0.32), Vector3(SX, SY, 0.03), CardCol);
  end;

  Its.Coord := Coord;
  Its.Color := ColNode;
  Shape.Geometry := Its;
  Root.AddChildren(Shape);
  Scene.Load(Root, True);
  WorldRoot.Add(Scene);
  Result := Scene;
end;

class function TWidgetReflectorSlateProfiler.BuildMarkdownReport(
  const AReport: TSlateReflectorReport;
  const AProf: TWidgetReflectorSlateProfiler): String;
var
  SL: TStringList;
  I: Integer;
  Nd: TSlateReflectorNode;
begin
  SL := TStringList.Create;
  try
    SL.Add('# UE 5.5 `Widget Reflector` & `Slate Insights` Paint Profiler (`SWidgetReflector`)');
    SL.Add('');
    SL.Add(Format('- **Viewport DPI Profile**: **%s**', [DpiTitle(AReport.DpiProfile)]));
    SL.Add(Format('- **Hit-Test Ray Pick (`UV %.2f, %.2f`)**: **`%s`**',
      [AProf.CursorNormUV.X, AProf.CursorNormUV.Y, AReport.HitPickedWidgetName]));
    SL.Add(Format('- **`SInvalidationPanel` Cache**: `%d / %d` static cached | `%d / %d` elements repainted (**`%.1f%%` saved**)',
      [AReport.CachedStaticWidgetCount, AReport.TotalWidgetNodes,
       AReport.FrameRepaintedElements, AReport.TotalDrawElements,
       AReport.PaintSavingsPercent]));
    SL.Add(Format('- **`Slate` Prepass + Paint Cost**: **`%.2f ms`**', [AReport.SlatePrepassAndPaintMs]));
    SL.Add('');
    SL.Add('## Widget Tree Hit-Test & Volatility Audit');
    for I := 0 to 7 do
    begin
      Nd := AProf.GetNode(I);
      SL.Add(Format('- **`%s`** (`%s`): `%s` | `%d` elems | State=`%s`',
        [Nd.WidgetName, Nd.WidgetClass, VisibilityTitle(Nd.VisibilityMode),
         Nd.DrawElementCount,
         BoolToStr(Nd.CachedInInvalidationBox, 'CACHED GREEN', 'VOLATILE REPAINT')]));
    end;
    Result := SL.Text;
  finally
    FreeAndNil(SL);
  end;
end;

end.

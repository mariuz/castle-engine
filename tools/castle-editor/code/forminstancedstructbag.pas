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

{ Unreal Engine 5.5 `CoreUObject` `FInstancedStruct` & `FInstancedPropertyBag`
  Inline Polymorphic Memory Buffer & GUID Schema Coercion Studio
  (@link(TInstancedStructBagForm) — Phase 455). }
unit FormInstancedStructBag;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolInstancedStructBag;

type
  TInstancedStructModifiedCallback = procedure(const UndoComment: String) of object;

  TInstancedStructBagForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TInstancedStructModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPacker: TInstancedStructPropertyBagPacker;
    FLastReport: TInstancedStructBagReport;

    FLblSummary: TLabel;
    FPaintBag: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildBagScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintCacheLineRibbonAndStructSlots(Sender: TObject);

    procedure BtnContiguousInlineClick(Sender: TObject);
    procedure BtnGuidSchemaMigrateClick(Sender: TObject);
    procedure BtnLegacyUObjectScatterClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TInstancedStructModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TInstancedStructBagForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TInstancedStructModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPacker := TInstancedStructPropertyBagPacker.Create;

  Caption := 'UE 5.5 CoreUObject FInstancedStruct & FInstancedPropertyBag Studio (Phase 455)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildBagScene;
  RefreshView;
end;

destructor TInstancedStructBagForm.Destroy;
begin
  FreeAndNil(FPacker);
  inherited Destroy;
end;

procedure TInstancedStructBagForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TInstancedStructBagForm.BuildUi;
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

  AddBtn('Contiguous FInstancedStruct', @BtnContiguousInlineClick);
  AddBtn('GUID Schema V1->V2 Coerce', @BtnGuidSchemaMigrateClick);
  AddBtn('Legacy UObject* Heap Scatter', @BtnLegacyUObjectScatterClick);
  AddBtn('Copy PropertyBag Report', @BtnCopyReportClick);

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
    'UE 5.5 CoreUObject FInstancedStruct + FInstancedPropertyBag — 16B Inline Polymorphism + GUID Coercion';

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

  FPaintBag := TPaintBox.Create(Self);
  FPaintBag.Parent := PnlCenter;
  FPaintBag.Align := alClient;
  FPaintBag.OnPaint := @PaintCacheLineRibbonAndStructSlots;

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

procedure TInstancedStructBagForm.RebuildBagScene;
begin
  FLastReport := FPacker.PackInstancedStructBag;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPacker.SpawnContiguousStructBlocksInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.85, 2.35, 4.95),
      Vector3(-0.16, -0.32, -0.93).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FPacker.SpawnContiguousStructBlocksInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Pack FInstancedStruct & UPropertyBag');
  end;
end;

procedure TInstancedStructBagForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Inline: %d B (%d Cache Lines) | GC UObjects: %d | GUID Coerced: %d (0 Lost) | %.2fx Faster',
    [FLastReport.ContiguousBufferBytes,
     FLastReport.CpuCacheLinesTouched,
     FLastReport.GcTrackedUObjectCount,
     FLastReport.CoercedSchemaFields,
     FLastReport.EvalThroughputSpeedupX]);

  FMemoReport.Lines.Text :=
    TInstancedStructPropertyBagPacker.BuildMarkdownReport(FLastReport, FPacker);
  FPaintBag.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TInstancedStructBagForm.PaintCacheLineRibbonAndStructSlots(Sender: TObject);
var
  C: TCanvas;
  W, H, I, RibL, RibW, X0, X1, YCursor: Integer;
  S: TInstancedStructSlot;
begin
  C := FPaintBag.Canvas;
  W := FPaintBag.Width;
  H := FPaintBag.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  RibL := 18;
  RibW := W - 36;

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(RibL, 10, '384-Byte Contiguous FInstancedStruct Ribbon (6x 64B CL):');

  for I := 0 to 7 do
  begin
    S := FPacker.GetSlot(I);
    X0 := RibL + Round((S.ByteOffset / 384.0) * RibW);
    X1 := RibL + Round(((S.ByteOffset + S.AlignedSizeBytes) / 384.0) * RibW);

    C.Brush.Style := bsSolid;
    if FLastReport.ActiveMode = ismLegacyHeapUObjectComparison then
      C.Brush.Color := RGBToColor(168, 52, 54)
    else if (S.CacheLineIndex mod 2) = 0 then
      C.Brush.Color := RGBToColor(42, 186, 128)
    else
      C.Brush.Color := RGBToColor(52, 146, 224);
    C.Pen.Color := RGBToColor(20, 24, 30);
    C.Rectangle(X0, 36, X1 - 2, 82);
  end;

  YCursor := 98;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(RibL, YCursor, 'Polymorphic UScriptStruct + FInstancedPropertyBag Slots:');
  Inc(YCursor, 24);

  for I := 0 to 7 do
  begin
    S := FPacker.GetSlot(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(24, 32, 44);
    C.Pen.Color := RGBToColor(58, 158, 232);
    C.Rectangle(18, YCursor, W - 18, YCursor + 60);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('[+%0.3dB]  %s', [S.ByteOffset, S.ScriptStructName]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 28, Format('Aligned: %d B  |  CacheLine #%d  |  UPropertyBag Props: %d (GUID OK)',
      [S.AlignedSizeBytes, S.CacheLineIndex, S.PropertyBagFieldCount]));

    Inc(YCursor, 68);
  end;
end;

procedure TInstancedStructBagForm.BtnContiguousInlineClick(Sender: TObject);
begin
  FPacker.Mode := ismContiguousInlineStructStream;
  RebuildBagScene;
  RefreshView;
end;

procedure TInstancedStructBagForm.BtnGuidSchemaMigrateClick(Sender: TObject);
begin
  FPacker.Mode := ismPropertyBagGuidSchemaMigrate;
  RebuildBagScene;
  RefreshView;
end;

procedure TInstancedStructBagForm.BtnLegacyUObjectScatterClick(Sender: TObject);
begin
  FPacker.Mode := ismLegacyHeapUObjectComparison;
  RebuildBagScene;
  RefreshView;
end;

procedure TInstancedStructBagForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

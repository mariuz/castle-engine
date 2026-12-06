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

{ Unreal Engine 5.5 `PCG Subdivision Grammar` (`UPCGSubdivisionSubmodule`)
  Shape-Grammar Facade & Viaduct Studio (@link(TPcgSubdivisionGrammarForm) —
  Phase 447). }
unit FormPcgSubdivisionGrammar;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolPcgSubdivisionGrammar;

type
  TPcgSubdivisionGrammarModifiedCallback = procedure(const UndoComment: String) of object;

  TPcgSubdivisionGrammarForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TPcgSubdivisionGrammarModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAsm: TPcgSubdivisionGrammarAssembler;
    FLastReport: TPcgGrammarSubdivisionReport;

    FLblSummary: TLabel;
    FPaintGrammar: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGrammarScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintGrammarRibbonAndTokens(Sender: TObject);

    procedure BtnCycleArchetypeClick(Sender: TObject);
    procedure BtnCycleSpanLengthClick(Sender: TObject);
    procedure BtnCycleFloorsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TPcgSubdivisionGrammarModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TPcgSubdivisionGrammarForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TPcgSubdivisionGrammarModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAsm := TPcgSubdivisionGrammarAssembler.Create;

  Caption := 'UE 5.5 PCG Subdivision Grammar Shape-Grammar Facade & Viaduct Studio (Phase 447)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGrammarScene;
  RefreshView;
end;

destructor TPcgSubdivisionGrammarForm.Destroy;
begin
  FreeAndNil(FAsm);
  inherited Destroy;
end;

procedure TPcgSubdivisionGrammarForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TPcgSubdivisionGrammarForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 190;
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

  AddBtn('Cycle Grammar Archetype', @BtnCycleArchetypeClick);
  AddBtn('Cycle Lot Span (18/26/38m)', @BtnCycleSpanLengthClick);
  AddBtn('Cycle Story Count (3/4/6)', @BtnCycleFloorsClick);
  AddBtn('Copy Grammar Report', @BtnCopyReportClick);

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
    'UE 5.5 PCG Subdivision Grammar (UPCGSubdivisionSubmodule) — Shape-Grammar Expressions + Elastic Bay Fit';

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

  FPaintGrammar := TPaintBox.Create(Self);
  FPaintGrammar.Parent := PnlCenter;
  FPaintGrammar.Align := alClient;
  FPaintGrammar.OnPaint := @PaintGrammarRibbonAndTokens;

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

procedure TPcgSubdivisionGrammarForm.RebuildGrammarScene;
begin
  FLastReport := FAsm.EvaluateGrammarSubdivision;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAsm.SpawnGrammarArchitectureInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 1.55, 5.45),
      Vector3(0.0, -0.10, -0.99).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAsm.SpawnGrammarArchitectureInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Subdivide PCG Grammar Facade');
  end;
end;

procedure TPcgSubdivisionGrammarForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Span: %.1fm (%d Stories) | %d Meshes | Seam Gap: %.2f mm | Bay Stretch: %.3fx',
    [FLastReport.TargetSpanLengthM,
     FLastReport.FloorStoryCount,
     FLastReport.TotalAssembledMeshCount,
     FLastReport.MaxSeamGapErrorMm,
     FLastReport.MeanStretchFactor]);

  FMemoReport.Lines.Text :=
    TPcgSubdivisionGrammarAssembler.BuildMarkdownReport(FLastReport, FAsm);
  FPaintGrammar.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TPcgSubdivisionGrammarForm.PaintGrammarRibbonAndTokens(Sender: TObject);
var
  C: TCanvas;
  W, H, I, F, RibL, RibW, X0, X1, FloorH, YTop, YCursor: Integer;
  Seg: TGrammarPlacedSegment;
  Tk: TGrammarModuleToken;
begin
  C := FPaintGrammar.Canvas;
  W := FPaintGrammar.Width;
  H := FPaintGrammar.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, 10, '2D Shape-Grammar Grid (Gold=Fixed, Green=Gate, Blue=Bay*):');

  RibL := 20;
  RibW := W - 40;
  FloorH := 230 div Max(2, FLastReport.FloorStoryCount);

  for F := 0 to FLastReport.FloorStoryCount - 1 do
  begin
    YTop := 40 + (FLastReport.FloorStoryCount - 1 - F) * FloorH;
    for I := 0 to FAsm.SegmentCount - 1 do
    begin
      Seg := FAsm.GetSegment(I);
      X0 := RibL + Round((Seg.StartXM / FLastReport.TargetSpanLengthM) * RibW);
      X1 := RibL + Round(((Seg.StartXM + Seg.WidthM) / FLastReport.TargetSpanLengthM) * RibW);

      C.Brush.Style := bsSolid;
      if (I = 0) or (I = FAsm.SegmentCount - 1) then
        C.Brush.Color := RGBToColor(198, 146, 46)
      else if Seg.ScaleStretchRatio = 1.0 then
        C.Brush.Color := RGBToColor(42, 174, 128)
      else
        C.Brush.Color := RGBToColor(52, 122, 204);
      C.Pen.Color := RGBToColor(22, 26, 32);
      C.Rectangle(X0, YTop, X1 - 1, YTop + FloorH - 2);
    end;
  end;

  YCursor := 292;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(18, YCursor, 'Grammar Expression & Module Descriptor Table:');
  Inc(YCursor, 24);

  C.Font.Style := [];
  C.Font.Size := 8;
  C.Font.Color := RGBToColor(250, 214, 96);
  C.TextOut(18, YCursor, Copy(FLastReport.HorizontalGrammarExpr, 1, 66));
  Inc(YCursor, 24);

  for I := 0 to 3 do
  begin
    Tk := FAsm.GetModuleToken(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 32, 42);
    C.Pen.Color := RGBToColor(58, 138, 214);
    C.Rectangle(18, YCursor, W - 18, YCursor + 60);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(240, 246, 252);
    C.TextOut(28, YCursor + 6, Format('[%s]  ->  %s', [Tk.SymbolId, Tk.MeshAssetName]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(190, 208, 230);
    C.TextOut(28, YCursor + 28, Format('Nominal: %.1fm  |  bIsScalable: %s  |  Instances: %d',
      [Tk.NominalWidthM, BoolToStr(Tk.IsScalable, 'TRUE', 'FALSE'), Tk.SpawnedCount]));

    Inc(YCursor, 68);
  end;
end;

procedure TPcgSubdivisionGrammarForm.BtnCycleArchetypeClick(Sender: TObject);
begin
  case FAsm.Archetype of
    pgaHaussmannBoulevardFacade: FAsm.Archetype := pgaRomanAqueductViaduct;
    pgaRomanAqueductViaduct:     FAsm.Archetype := pgaIndustrialSciFiHangarBay;
    pgaIndustrialSciFiHangarBay: FAsm.Archetype := pgaHaussmannBoulevardFacade;
  end;
  RebuildGrammarScene;
  RefreshView;
end;

procedure TPcgSubdivisionGrammarForm.BtnCycleSpanLengthClick(Sender: TObject);
begin
  if FAsm.TargetSpanLengthM < 22.0 then
    FAsm.TargetSpanLengthM := 26.0
  else if FAsm.TargetSpanLengthM < 32.0 then
    FAsm.TargetSpanLengthM := 38.0
  else
    FAsm.TargetSpanLengthM := 18.0;
  RebuildGrammarScene;
  RefreshView;
end;

procedure TPcgSubdivisionGrammarForm.BtnCycleFloorsClick(Sender: TObject);
begin
  if FAsm.FloorStoryCount <= 3 then
    FAsm.FloorStoryCount := 4
  else if FAsm.FloorStoryCount <= 4 then
    FAsm.FloorStoryCount := 6
  else
    FAsm.FloorStoryCount := 3;
  RebuildGrammarScene;
  RefreshView;
end;

procedure TPcgSubdivisionGrammarForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

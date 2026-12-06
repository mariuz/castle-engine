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

{ Unreal Engine 5.5 `Memory Insights` `A..B` Leak Callstack Diff & `LLM`
  (`FLowLevelMemTracker`) Tag Budget Studio (@link(TMemoryInsightsLlmForm) —
  Horizon 18 Finale: `170` UE Studios & `93` MCP Tools, Phase 450). }
unit FormMemoryInsightsLlm;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolMemoryInsightsLlm;

type
  TMemoryInsightsLlmModifiedCallback = procedure(const UndoComment: String) of object;

  TMemoryInsightsLlmForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TMemoryInsightsLlmModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FTracker: TMemoryInsightsLlmTracker;
    FLastReport: TMemoryInsightsLlmReport;

    FLblSummary: TLabel;
    FPaintMem: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildMemoryScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintLlmTagBarsAndLeakMarkers(Sender: TObject);

    procedure BtnLeakHunterQueryClick(Sender: TObject);
    procedure BtnPeakSpikeClick(Sender: TObject);
    procedure BtnCleanUnloadClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TMemoryInsightsLlmModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TMemoryInsightsLlmForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TMemoryInsightsLlmModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FTracker := TMemoryInsightsLlmTracker.Create;

  Caption := 'UE 5.5 Memory Insights A..B Leak Hunter & LLM Tag Budget Studio (Phase 450 — 170 UE Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildMemoryScene;
  RefreshView;
end;

destructor TMemoryInsightsLlmForm.Destroy;
begin
  FreeAndNil(FTracker);
  inherited Destroy;
end;

procedure TMemoryInsightsLlmForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TMemoryInsightsLlmForm.BuildUi;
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

  AddBtn('A..B Leak Hunter Query', @BtnLeakHunterQueryClick);
  AddBtn('Peak Combat High-Water', @BtnPeakSpikeClick);
  AddBtn('Post-Unload Clean GC', @BtnCleanUnloadClick);
  AddBtn('Copy Memory Report', @BtnCopyReportClick);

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
    'UE 5.5 Memory Insights + FLowLevelMemTracker (LLM) — A..B Unfreed Callstack Diff + 170-Studio Milestone';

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

  FPaintMem := TPaintBox.Create(Self);
  FPaintMem.Parent := PnlCenter;
  FPaintMem.Align := alClient;
  FPaintMem.OnPaint := @PaintLlmTagBarsAndLeakMarkers;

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

procedure TMemoryInsightsLlmForm.RebuildMemoryScene;
begin
  FLastReport := FTracker.EvaluateMemoryInsightsQuery;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FTracker.SpawnLlmMemoryTowersInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.45, 5.15),
      Vector3(0.0, -0.26, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FTracker.SpawnLlmMemoryTowersInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Query Memory Insights & LLM');
  end;
end;

procedure TMemoryInsightsLlmForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'LLM Total: %.1f / %.0f MB | Leaks: %.1f MB (%d Stacks) | Over-Budget Tags: %d',
    [FLastReport.TotalTrackedRamMB,
     FLastReport.TotalBudgetCapMB,
     FLastReport.UnfreedLeakTotalMB,
     FLastReport.LeakCallstackCount,
     FLastReport.OverBudgetTagCount]);

  FMemoReport.Lines.Text :=
    TMemoryInsightsLlmTracker.BuildMarkdownReport(FLastReport, FTracker);
  FPaintMem.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TMemoryInsightsLlmForm.PaintLlmTagBarsAndLeakMarkers(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  Tg: TLlmSubsystemTagEntry;
begin
  C := FPaintMem.Canvas;
  W := FPaintMem.Width;
  H := FPaintMem.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'FLowLevelMemTracker (ELLMTag) Budgets + Leak Callstacks:');
  Inc(YCursor, 26);

  for I := 0 to 7 do
  begin
    Tg := FTracker.GetLlmTag(I);
    C.Brush.Style := bsSolid;
    if Tg.LeakedUnfreedKB > 0.1 then
    begin
      C.Brush.Color := RGBToColor(56, 24, 28);
      C.Pen.Color := RGBToColor(248, 82, 86);
    end else
    if Tg.OverBudget then
    begin
      C.Brush.Color := RGBToColor(50, 38, 20);
      C.Pen.Color := RGBToColor(242, 182, 54);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 32, 44);
      C.Pen.Color := RGBToColor(58, 156, 234);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 68);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  |  %.1f / %.0f MB',
      [Tg.TagName, Tg.AllocatedMB, Tg.BudgetCapMB]));

    C.Font.Style := [];
    if Tg.LeakedUnfreedKB > 0.1 then
      C.Font.Color := RGBToColor(252, 126, 128)
    else
      C.Font.Color := RGBToColor(188, 208, 232);
    C.TextOut(28, YCursor + 25, Format('%s  (Leak: %.0f KB)',
      [Tg.TopCallstackSymbol, Tg.LeakedUnfreedKB]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 58);
    BarW := Round(EnsureRange(Tg.AllocatedMB / Tg.BudgetCapMB, 0.04, 1.0) * (W - 60));
    if Tg.LeakedUnfreedKB > 0.1 then
      C.Brush.Color := RGBToColor(246, 78, 84)
    else if Tg.OverBudget then
      C.Brush.Color := RGBToColor(242, 178, 52)
    else
      C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 58);

    Inc(YCursor, 76);
  end;
end;

procedure TMemoryInsightsLlmForm.BtnLeakHunterQueryClick(Sender: TObject);
begin
  FTracker.QueryMode := miqmLeakHunterAllocAtoBNotFreedByC;
  RebuildMemoryScene;
  RefreshView;
end;

procedure TMemoryInsightsLlmForm.BtnPeakSpikeClick(Sender: TObject);
begin
  FTracker.QueryMode := miqmPeakCombatSpikeSnapshot;
  RebuildMemoryScene;
  RefreshView;
end;

procedure TMemoryInsightsLlmForm.BtnCleanUnloadClick(Sender: TObject);
begin
  FTracker.QueryMode := miqmPostLevelUnloadCleanBaseline;
  RebuildMemoryScene;
  RefreshView;
end;

procedure TMemoryInsightsLlmForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

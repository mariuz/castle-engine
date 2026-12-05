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

{ Unreal Engine 5.5 `Horde` BuildGraph DAG & `Unreal Build Accelerator` (`UBA`)
  Distributed Farm Studio (@link(TUnrealHordeUbaForm) — `BuildGraph.xml` &
  `UbaVisualizer` Parity, Phase 430 — Horizon 16 Finale). }
unit FormUnrealHordeUba;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolUnrealHordeUba;

type
  TUnrealHordeUbaModifiedCallback = procedure(const UndoComment: String) of object;

  TUnrealHordeUbaForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TUnrealHordeUbaModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FOrch: TUnrealHordeUbaOrchestrator;
    FLastReport: THordeUbaOrchestrationReport;

    FLblSummary: TLabel;
    FPaintUba: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildHordeCluster;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBuildGraphAndUbaLanes(Sender: TObject);

    procedure BtnStudio128Click(Sender: TObject);
    procedure BtnCloud256Click(Sender: TObject);
    procedure BtnLocal16Click(Sender: TObject);
    procedure BtnToggleCasCacheClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TUnrealHordeUbaModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TUnrealHordeUbaForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TUnrealHordeUbaModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOrch := TUnrealHordeUbaOrchestrator.Create;

  Caption := 'UE 5.5 Horde BuildGraph DAG & Unreal Build Accelerator (UBA) Studio (Phase 430 — 150 UE Studios)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildHordeCluster;
  RefreshView;
end;

destructor TUnrealHordeUbaForm.Destroy;
begin
  FreeAndNil(FOrch);
  inherited Destroy;
end;

procedure TUnrealHordeUbaForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TUnrealHordeUbaForm.BuildUi;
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

  AddBtn('Studio Farm (128 Cores)', @BtnStudio128Click);
  AddBtn('Cloud Burst (256 Cores)', @BtnCloud256Click);
  AddBtn('Local Only (16 Cores)', @BtnLocal16Click);
  AddBtn('Toggle VFS CAS Cache', @BtnToggleCasCacheClick);
  AddBtn('Copy UBA Report', @BtnCopyReportClick);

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
    'UE 5.5 Horde CI + Unreal Build Accelerator (UbaVisualizer) — BuildGraph DAG, TCP Process Detours + 150-Studio Milestone';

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

  FPaintUba := TPaintBox.Create(Self);
  FPaintUba.Parent := PnlCenter;
  FPaintUba.Align := alClient;
  FPaintUba.OnPaint := @PaintBuildGraphAndUbaLanes;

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

procedure TUnrealHordeUbaForm.RebuildHordeCluster;
begin
  FLastReport := FOrch.OrchestrateBuildGraphAndUba;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FOrch.SpawnHordeUbaClusterInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 3.85, 5.25),
      Vector3(0.0, -0.56, -0.83).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FOrch.SpawnHordeUbaClusterInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Orchestrate Horde BuildGraph & UBA Farm');
  end;
end;

procedure TUnrealHordeUbaForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Wall: %.1fs vs %.0fs (%.2fx Speedup) | C++: %d + Shaders: %d | CAS Hit: %.1f%%',
    [TUnrealHordeUbaOrchestrator.FarmPresetTitle(FLastReport.FarmPreset),
     FLastReport.DistributedWallSec,
     FLastReport.LocalBaselineWallSec,
     FLastReport.SpeedupFactorX,
     FLastReport.CppActionsCompiled,
     FLastReport.ShaderBatchesCompiled,
     FLastReport.VfsCasHitRatePercent]);

  FMemoReport.Lines.Text :=
    TUnrealHordeUbaOrchestrator.BuildMarkdownReport(FLastReport, FOrch);
  FPaintUba.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TUnrealHordeUbaForm.PaintBuildGraphAndUbaLanes(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BX, BY, BW, BH, BarX0, BarX1, TrackLeft, TrackW, YCursor: Integer;
  Nd: THordeBuildGraphNode;
  Lane: TUbaWorkerLaneSpan;
begin
  C := FPaintUba.Canvas;
  W := FPaintUba.Width;
  H := FPaintUba.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(16, 10, 'Horde BuildGraph.xml Topological CI Pipeline (0 Cycles):');

  { 6 BuildGraph Nodes in 2 Rows of 3 }
  BW := 146;
  BH := 44;
  for I := 0 to 5 do
  begin
    Nd := FOrch.GetBuildGraphNode(I);
    BX := 16 + (I mod 3) * (BW + 12);
    BY := 34 + (I div 3) * (BH + 10);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 38, 54);
    C.Pen.Color := RGBToColor(72, 168, 246);
    C.Rectangle(BX, BY, BX + BW, BY + BH);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(236, 242, 250);
    C.TextOut(BX + 6, BY + 6, Copy(Nd.NodeName, 1, 20));
    C.Font.Style := [];
    C.Font.Color := RGBToColor(102, 228, 160);
    C.TextOut(BX + 6, BY + 24, Format('%s | %.1fs', [Nd.AgentPool, Nd.DurationSec]));
  end;

  { 16 UbaVisualizer Remote CPU Worker Swimlanes }
  YCursor := 156;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(250, 204, 72);
  C.TextOut(16, YCursor, 'UbaVisualizer Remote Worker CPU Swimlanes (TCP Detoured Actions):');
  Inc(YCursor, 24);

  TrackLeft := 148;
  TrackW := W - TrackLeft - 20;
  C.Font.Style := [];
  C.Font.Size := 8;

  for I := 0 to 15 do
  begin
    if YCursor > H - 26 then Break;
    Lane := FOrch.GetWorkerLane(I);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(208, 216, 230);
    C.TextOut(16, YCursor + 2, Lane.WorkerHost);

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(26, 30, 38);
    C.Pen.Color := RGBToColor(42, 48, 58);
    C.Rectangle(TrackLeft, YCursor, TrackLeft + TrackW, YCursor + 18);

    if Lane.EndNorm01 > Lane.StartNorm01 then
    begin
      BarX0 := TrackLeft + Round(Lane.StartNorm01 * TrackW);
      BarX1 := TrackLeft + Round(Lane.EndNorm01 * TrackW);
      case Lane.ActionKind of
        udakCppPchHeader:        C.Brush.Color := RGBToColor(238, 168, 48);
        udakCppTranslationUnit:  C.Brush.Color := RGBToColor(54, 198, 122);
        udakShaderCompileWorker: C.Brush.Color := RGBToColor(58, 158, 244);
        udakModuleLinkIoStore:   C.Brush.Color := RGBToColor(186, 104, 242);
      end;
      C.FillRect(BarX0, YCursor + 2, BarX1, YCursor + 16);

      C.Brush.Style := bsClear;
      C.Font.Color := RGBToColor(16, 18, 22);
      C.TextOut(BarX0 + 6, YCursor + 2,
        TUnrealHordeUbaOrchestrator.ActionKindTitle(Lane.ActionKind));
    end;

    Inc(YCursor, 26);
  end;
end;

procedure TUnrealHordeUbaForm.BtnStudio128Click(Sender: TObject);
begin
  FOrch.FarmPreset := uftpStudioCluster128Core8Nodes;
  RebuildHordeCluster;
  RefreshView;
end;

procedure TUnrealHordeUbaForm.BtnCloud256Click(Sender: TObject);
begin
  FOrch.FarmPreset := uftpCloudBurst256Core16Nodes;
  RebuildHordeCluster;
  RefreshView;
end;

procedure TUnrealHordeUbaForm.BtnLocal16Click(Sender: TObject);
begin
  FOrch.FarmPreset := uftpLocal16CoreOnly;
  RebuildHordeCluster;
  RefreshView;
end;

procedure TUnrealHordeUbaForm.BtnToggleCasCacheClick(Sender: TObject);
begin
  FOrch.WarmVfsCache := not FOrch.WarmVfsCache;
  RebuildHordeCluster;
  RefreshView;
end;

procedure TUnrealHordeUbaForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

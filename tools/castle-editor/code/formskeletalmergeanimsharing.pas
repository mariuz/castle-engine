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

{ Unreal Engine 5.5 `Skeletal Merging` (`FSkeletalMeshMerge`) &
  `Animation Sharing` (`UAnimationSharingManager`) Crowd Consolidator Studio
  (@link(TSkeletalMergeAnimSharingForm) — Phase 472, 192 UE Studios). }
unit FormSkeletalMergeAnimSharing;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolSkeletalMergeAnimSharing;

type
  TSkeletalMergeAnimSharingModifiedCallback = procedure(const UndoComment: String) of object;

  TSkeletalMergeAnimSharingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TSkeletalMergeAnimSharingModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FCons: TSkeletalMergeAnimSharingConsolidator;
    FLastReport: TSkeletalMergeSharingReport;

    FLblSummary: TLabel;
    FPaintBuckets: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildCrowdScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintAnimSharingBuckets(Sender: TObject);

    procedure BtnMergedAnimSharingClick(Sender: TObject);
    procedure BtnLeaderPoseOnlyClick(Sender: TObject);
    procedure BtnUnmergedNaiveClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TSkeletalMergeAnimSharingModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TSkeletalMergeAnimSharingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TSkeletalMergeAnimSharingModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FCons := TSkeletalMergeAnimSharingConsolidator.Create;

  Caption := 'UE 5.5 Skeletal Merging & Animation Sharing Crowd Studio (UAnimationSharingManager — Phase 472)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildCrowdScene;
  RefreshView;
end;

destructor TSkeletalMergeAnimSharingForm.Destroy;
begin
  FreeAndNil(FCons);
  inherited Destroy;
end;

procedure TSkeletalMergeAnimSharingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TSkeletalMergeAnimSharingForm.BuildUi;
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

  AddBtn('SkeletalMerge + AnimSharing (0.35 ms)', @BtnMergedAnimSharingClick);
  AddBtn('SetLeaderPose Only (1920 Draws)', @BtnLeaderPoseOnlyClick);
  AddBtn('Naive 240x AnimBP (8.90 ms!)', @BtnUnmergedNaiveClick);
  AddBtn('Copy AnimSharing Report', @BtnCopyReportClick);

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
    'UE 5.5 Skeletal Merging + Animation Sharing — 8->1 UV-Atlas Mesh Merge + 12 Master-Pose Crowd Buckets';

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

  FPaintBuckets := TPaintBox.Create(Self);
  FPaintBuckets.Parent := PnlCenter;
  FPaintBuckets.Align := alClient;
  FPaintBuckets.OnPaint := @PaintAnimSharingBuckets;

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

procedure TSkeletalMergeAnimSharingForm.RebuildCrowdScene;
begin
  FLastReport := FCons.ConsolidateCrowd;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FCons.SpawnMergedCrowdInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.85, 2.85, 5.10),
      Vector3(-0.16, -0.40, -0.90).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FCons.SpawnMergedCrowdInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Consolidate Skeletal Merge & AnimSharing');
  end;
end;

procedure TSkeletalMergeAnimSharingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Draws: %d (%.1f%% Saved) | Master Rigs: %d / %d Pawns | Skeletal CPU: %.2f ms',
    [FLastReport.SkinnedDrawCallsPerFrame,
     FLastReport.DrawCallSavingsPct,
     FLastReport.EvaluatedAnimInstances,
     FLastReport.TotalCrowdPawns,
     FLastReport.TotalSkeletalCpuMs]);

  FMemoReport.Lines.Text :=
    TSkeletalMergeAnimSharingConsolidator.BuildMarkdownReport(FLastReport, FCons);
  FPaintBuckets.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TSkeletalMergeAnimSharingForm.PaintAnimSharingBuckets(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  B: TAnimSharingStateBucket;
begin
  C := FPaintBuckets.Canvas;
  W := FPaintBuckets.Width;
  H := FPaintBuckets.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 16;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'UAnimationSharingManager 5-State Master-Pose Buckets:');
  Inc(YCursor, 30);

  for I := 0 to 4 do
  begin
    B := FCons.GetStateBucket(I);
    C.Brush.Style := bsSolid;
    if B.MasterInstancesEvaluated > 20 then
    begin
      C.Brush.Color := RGBToColor(58, 24, 28);
      C.Pen.Color := RGBToColor(248, 84, 88);
    end else
    if B.MasterInstancesEvaluated <= 3 then
    begin
      C.Brush.Color := RGBToColor(22, 40, 32);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 46);
      C.Pen.Color := RGBToColor(62, 174, 242);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 104);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 10, Format('%s  [%d Followers -> %d Master Rig(s)]',
      [B.BucketStateName, B.AssignedCrowdPawns, B.MasterInstancesEvaluated]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 32, Format('Evaluated CPU Time: %.2f ms  |  Additive Hit-React Instances: %d',
      [B.CpuEvalTimeMs, B.AdditiveHitOverlays]));
    C.TextOut(28, YCursor + 52, Format('FSkeletalMeshMerge UV Atlas: %s',
      [BoolToStr(FCons.Mode = scmMergedMeshPlusAnimSharing, '8 Parts Baked -> 1 Section', '8 Unmerged Sections')]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 78, W - 32, YCursor + 90);
    BarW := Round(EnsureRange(1.0 - (B.MasterInstancesEvaluated / Max(1, B.AssignedCrowdPawns)), 0.12, 1.0) * (W - 60));
    if B.MasterInstancesEvaluated <= 3 then
      C.Brush.Color := RGBToColor(62, 214, 148)
    else
      C.Brush.Color := RGBToColor(246, 78, 84);
    C.FillRect(28, YCursor + 78, 28 + BarW, YCursor + 90);

    Inc(YCursor, 116);
  end;
end;

procedure TSkeletalMergeAnimSharingForm.BtnMergedAnimSharingClick(Sender: TObject);
begin
  FCons.Mode := scmMergedMeshPlusAnimSharing;
  RebuildCrowdScene;
  RefreshView;
end;

procedure TSkeletalMergeAnimSharingForm.BtnLeaderPoseOnlyClick(Sender: TObject);
begin
  FCons.Mode := scmLeaderPoseModularParts;
  RebuildCrowdScene;
  RefreshView;
end;

procedure TSkeletalMergeAnimSharingForm.BtnUnmergedNaiveClick(Sender: TObject);
begin
  FCons.Mode := scmUnmergedPerPawnAnimBp;
  RebuildCrowdScene;
  RefreshView;
end;

procedure TSkeletalMergeAnimSharingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

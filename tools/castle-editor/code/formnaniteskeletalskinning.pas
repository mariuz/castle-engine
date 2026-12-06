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

{ Unreal Engine 5.5 `Nanite Skeletal Mesh` (`FNaniteSkinningSceneExtension` &
  `FSkeletalMeshNaniteSettings`) GPU Bone-Cluster Culler & Unlimited-Weight
  Micro-Skinning Studio (@link(TNaniteSkeletalSkinningForm) — Phase 453). }
unit FormNaniteSkeletalSkinning;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolNaniteSkeletalSkinning;

type
  TNaniteSkelModifiedCallback = procedure(const UndoComment: String) of object;

  TNaniteSkeletalSkinningForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TNaniteSkelModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FEval: TNaniteSkeletalSkinningEvaluator;
    FLastReport: TNaniteSkeletalSkinningReport;

    FLblSummary: TLabel;
    FPaintSkel: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildNaniteSkelScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBoneClusterCards(Sender: TObject);

    procedure BtnHeroWyvernClick(Sender: TObject);
    procedure BtnAnimBankCrowdClick(Sender: TObject);
    procedure BtnRigidMechaClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TNaniteSkelModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TNaniteSkeletalSkinningForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TNaniteSkelModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FEval := TNaniteSkeletalSkinningEvaluator.Create;

  Caption := 'UE 5.5 Nanite Skeletal Mesh (FNaniteSkinningSceneExtension) Studio (Phase 453)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildNaniteSkelScene;
  RefreshView;
end;

destructor TNaniteSkeletalSkinningForm.Destroy;
begin
  FreeAndNil(FEval);
  inherited Destroy;
end;

procedure TNaniteSkeletalSkinningForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TNaniteSkeletalSkinningForm.BuildUi;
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

  AddBtn('12-Weight Wyvern Hero', @BtnHeroWyvernClick);
  AddBtn('64x AnimBank Crowd', @BtnAnimBankCrowdClick);
  AddBtn('1-Bone Rigid Mecha FastPath', @BtnRigidMechaClick);
  AddBtn('Copy NaniteSkel Report', @BtnCopyReportClick);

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
    'UE 5.5 Nanite Skeletal Meshes (r.Nanite.AllowSkeletalMeshes) — Bone-Cluster Culling + 12-Weight Micro-Skinning';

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

  FPaintSkel := TPaintBox.Create(Self);
  FPaintSkel.Parent := PnlCenter;
  FPaintSkel.Align := alClient;
  FPaintSkel.OnPaint := @PaintBoneClusterCards;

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

procedure TNaniteSkeletalSkinningForm.RebuildNaniteSkelScene;
begin
  FLastReport := FEval.EvaluateNaniteSkinning;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FEval.SpawnNaniteSkeletalRigInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.45, 2.45, 4.95),
      Vector3(-0.08, -0.22, -0.97).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FEval.SpawnNaniteSkeletalRigInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Evaluate Nanite Skeletal Skinning');
  end;
end;

procedure TNaniteSkeletalSkinningForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Clusters: %d/%d (%.1f%% Culled) | 1-Bone Rigid: %d | Instances: %dx | GPU: %.2f ms',
    [FLastReport.VisibleRasterizedClusters,
     FLastReport.TotalInputMicroClusters,
     FLastReport.CulledBoneHierarchyPct,
     FLastReport.RigidFastPathClusters,
     FLastReport.AnimBankInstanceCount,
     FLastReport.GpuSkinDispatchMs]);

  FMemoReport.Lines.Text :=
    TNaniteSkeletalSkinningEvaluator.BuildMarkdownReport(FLastReport, FEval);
  FPaintSkel.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TNaniteSkeletalSkinningForm.PaintBoneClusterCards(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  G: TNaniteBoneClusterGroup;
begin
  C := FPaintSkel.Canvas;
  W := FPaintSkel.Width;
  H := FPaintSkel.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'FNaniteSkinningSceneExtension Bone-Space Cluster DAG:');
  Inc(YCursor, 26);

  for I := 0 to 7 do
  begin
    G := FEval.GetBoneGroup(I);
    C.Brush.Style := bsSolid;
    if G.RigidSingleBoneFastPath then
    begin
      C.Brush.Color := RGBToColor(22, 42, 34);
      C.Pen.Color := RGBToColor(64, 218, 146);
    end else
    if G.MaxInfluencesPerVertex >= 8 then
    begin
      C.Brush.Color := RGBToColor(44, 26, 48);
      C.Pen.Color := RGBToColor(226, 108, 238);
    end else
    begin
      C.Brush.Color := RGBToColor(24, 34, 48);
      C.Pen.Color := RGBToColor(64, 172, 244);
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 68);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  |  MaxWeights: %d',
      [G.BoneRegionName, G.MaxInfluencesPerVertex]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(190, 210, 234);
    C.TextOut(28, YCursor + 25, Format('Visible: %d / %d Micro-Clusters  |  %s',
      [G.SurvivingVisibleClusters, G.TotalMicroClusters,
       BoolToStr(G.RigidSingleBoneFastPath, '1-Bone Rigid FastPath', 'Variable-Weight Skin')]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 46, W - 32, YCursor + 58);
    BarW := Round(EnsureRange(G.SurvivingVisibleClusters / Max(1, G.TotalMicroClusters), 0.05, 1.0) * (W - 60));
    if G.RigidSingleBoneFastPath then
      C.Brush.Color := RGBToColor(62, 218, 148)
    else if G.MaxInfluencesPerVertex >= 8 then
      C.Brush.Color := RGBToColor(218, 104, 232)
    else
      C.Brush.Color := RGBToColor(68, 182, 248);
    C.FillRect(28, YCursor + 46, 28 + BarW, YCursor + 58);

    Inc(YCursor, 76);
  end;
end;

procedure TNaniteSkeletalSkinningForm.BtnHeroWyvernClick(Sender: TObject);
begin
  FEval.Preset := nsspHeroWyvernUnlimited12Weights;
  RebuildNaniteSkelScene;
  RefreshView;
end;

procedure TNaniteSkeletalSkinningForm.BtnAnimBankCrowdClick(Sender: TObject);
begin
  FEval.Preset := nsspAnimBankCrowd64Instanced;
  RebuildNaniteSkelScene;
  RefreshView;
end;

procedure TNaniteSkeletalSkinningForm.BtnRigidMechaClick(Sender: TObject);
begin
  FEval.Preset := nsspRigidArmorZeroSkinFastPath;
  RebuildNaniteSkelScene;
  RefreshView;
end;

procedure TNaniteSkeletalSkinningForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

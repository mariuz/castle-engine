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

{ Unreal Engine 5.5 Persona / USkeleton Live glTF & X3D @link(TSkinNode)
  Binding Studio (@link(TGltfSkinBindingForm)), featuring an embedded
  hardware-accelerated OpenGL/Vulkan @link(TSubEditor3DViewportHostPanel)
  rendering the live skinned @link(TCastleScene), a 7-chain UIKRigDefinition
  bone-tree & @link(TTimeSensorNode) clip inspector, and 1-click synchronization
  into AnimBlueprint, IKRetargeter, PhAT, and Skeletal Mesh Sockets
  (Phase 403 — 123 UE Studios / 46 MCP Tools). }
unit FormGltfSkinBinding;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleSceneCore,
  CastleVectors, CastleColors, CastleUtils,
  CastleAnimBlueprint, CastleIkRetargeter, CastlePhysicsAsset, CastleMeshEditor,
  ToolSubEditorViewport, FormSubEditorViewport, ToolGltfSkinBinding;

type
  TGltfSkinBindingModifiedCallback = procedure(const UndoComment: String) of object;

  TGltfSkinBindingForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TGltfSkinBindingModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPreviewSkinnedScene: TCastleScene;
    FLastReport: TGltfSkinInspectionReport;
    FLastBind: TGltfSkinBindSummary;
    FActiveClipName: String;

    FLblSummary: TLabel;
    FPaintBoneTree: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure EnsurePreviewSkinnedSceneInHost;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintBoneTreeAndBindings(Sender: TObject);

    procedure BtnSpawnAndBindClick(Sender: TObject);
    procedure BtnPlayWalkClipClick(Sender: TObject);
    procedure BtnPlaySlashClipClick(Sender: TObject);
    procedure BtnDriveAnimBpPoseClick(Sender: TObject);
    procedure BtnResyncPhAtSocketsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TGltfSkinBindingModifiedCallback = nil);
  end;

implementation

constructor TGltfSkinBindingForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TGltfSkinBindingModifiedCallback);
var
  ExistingScene: TCastleScene;
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FActiveClipName := 'Anim_Walk_Stride';

  Caption := 'glTF / X3D TSkinNode & USkeleton Live Scene Binding Studio (UE 5.5 Persona Parity — Phase 403)';
  Width := 1340;
  Height := 780;
  Position := poScreenCenter;
  Color := RGBToColor(20, 22, 28);

  BuildUi;
  EnsurePreviewSkinnedSceneInHost;

  ExistingScene := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(FDesignRoot);
  if ExistingScene <> nil then
    TGltfSkinSceneBinder.BindSceneSkinAcrossAllStudios(
      ExistingScene, FDesignRoot, FDesignOwner, FLastReport, FLastBind)
  else if FPreviewSkinnedScene <> nil then
    TGltfSkinSceneBinder.BindSceneSkinAcrossAllStudios(
      FPreviewSkinnedScene, FDesignRoot, FDesignOwner, FLastReport, FLastBind);

  RefreshView;
end;

procedure TGltfSkinBindingForm.BuildUi;
var
  PnlHeader, PnlToolbar, PnlBody, PnlCenter: TPanel;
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
    'UE 5.5 Persona / USkeleton Direct glTF & X3D TSkinNode Binder — Live Bone Hierarchy, SkinWeights0 Audit & 4-Studio Sync';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(130, 215, 255);
  FLblSummary.Caption := 'Ready.';

  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 36, 46);

  AddBtn('+ Spawn & Bind glTF Skin Rig', @BtnSpawnAndBindClick);
  AddBtn('Play Clip: Walk Stride', @BtnPlayWalkClipClick);
  AddBtn('Play Clip: Halberd Slash', @BtnPlaySlashClipClick);
  AddBtn('Drive Pose via AnimBP', @BtnDriveAnimBpPoseClick);
  AddBtn('Re-Sync PhAT & Sockets', @BtnResyncPhAtSocketsClick);
  AddBtn('Copy Report', @BtnCopyReportClick);

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(18, 20, 26);

  { Left: Hardware-Accelerated Embedded 3D TCastleControl Viewport (Phase 402) }
  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 510;
  FViewportHost.Rig.SetPreviewShape(sepmMannequinRig);
  FViewportHost.Rig.SetViewMode(sevmLitWireframe);
  FViewportHost.Rig.OrbitCamera(-28.0, 4.0);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  { Center: USkeleton Bone Tree, SkinWeights0 & 4-Studio Binding Inspector }
  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 460;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(22, 25, 34);

  FPaintBoneTree := TPaintBox.Create(Self);
  FPaintBoneTree.Parent := PnlCenter;
  FPaintBoneTree.Align := alClient;
  FPaintBoneTree.OnPaint := @PaintBoneTreeAndBindings;

  { Right: Live Markdown & JSON Diagnostic Inspector }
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

procedure TGltfSkinBindingForm.EnsurePreviewSkinnedSceneInHost;
begin
  if (FViewportHost = nil) or (FViewportHost.Viewport = nil) then
    Exit;
  if FPreviewSkinnedScene = nil then
  begin
    FPreviewSkinnedScene := TGltfSkinSceneBinder.BuildProceduralGltfSkinnedHumanoidScene(
      Self, 'SK_PersonaPreviewSkin', 1.0);
    FPreviewSkinnedScene.Translation := Vector3(0.0, 0.0, 0.0);
    FViewportHost.Viewport.Items.Add(FPreviewSkinnedScene);
    FPreviewSkinnedScene.PlayAnimation('Anim_Walk_Stride', True);
  end;
end;

procedure TGltfSkinBindingForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TGltfSkinBindingForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Skin: %s | Joints: %d (%d/7 Chains) | Skinned Verts: %d/%d Valid | InvBind Drift: %.3f mm | Synced -> AnimBP(%d) IK(%d) PhAT(%d bodies/%d cones) Sockets(%d) | Active Clip: %s',
    [FLastReport.SkinNodeName,
     Length(FLastReport.Joints),
     FLastReport.MappedChainCount,
     FLastReport.ValidWeightPartitionVertices,
     FLastReport.SkinnedVertexCount,
     FLastReport.MaxInverseBindDriftMm,
     FLastBind.AnimBpLiveJointsDriven,
     FLastBind.IkRetargetMappedChains,
     FLastBind.PhAtGeneratedBodies,
     FLastBind.PhAtGeneratedConstraints,
     FLastBind.MeshGeneratedSockets,
     FActiveClipName]);

  FMemoReport.Lines.Text := TGltfSkinSceneBinder.BuildMarkdownReport(FLastReport, FLastBind);
  FPaintBoneTree.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TGltfSkinBindingForm.BtnSpawnAndBindClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  Sc := TGltfSkinSceneBinder.SpawnFullBoundCharacterPipelineInDesign(
    FDesignRoot, FDesignOwner, FLastReport, FLastBind, 1.0);
  if Sc <> nil then
    Sc.PlayAnimation('Anim_Walk_Stride', True);
  if FPreviewSkinnedScene <> nil then
    FPreviewSkinnedScene.PlayAnimation('Anim_Walk_Stride', True);
  FActiveClipName := 'Anim_Walk_Stride';
  NotifyModified('Spawn & Bind glTF TSkinNode Character Pipeline');
  RefreshView;
end;

procedure TGltfSkinBindingForm.BtnPlayWalkClipClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  FActiveClipName := 'Anim_Walk_Stride';
  if FPreviewSkinnedScene <> nil then
    FPreviewSkinnedScene.PlayAnimation(FActiveClipName, True);
  Sc := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(FDesignRoot);
  if Sc <> nil then
    Sc.PlayAnimation(FActiveClipName, True);
  RefreshView;
end;

procedure TGltfSkinBindingForm.BtnPlaySlashClipClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  FActiveClipName := 'Anim_Halberd_Slash';
  if FPreviewSkinnedScene <> nil then
    FPreviewSkinnedScene.PlayAnimation(FActiveClipName, True);
  Sc := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(FDesignRoot);
  if Sc <> nil then
    Sc.PlayAnimation(FActiveClipName, True);
  RefreshView;
end;

procedure TGltfSkinBindingForm.BtnDriveAnimBpPoseClick(Sender: TObject);
var
  TempAbp: TCastleAnimBlueprint;
  Sc: TCastleScene;
begin
  TempAbp := TCastleAnimBlueprint.Create(nil);
  try
    TempAbp.SpeedMps := 4.8;
    TempAbp.UpperBodyAimWeight := 0.85;
    TempAbp.StepAnimBlueprint(0.28);
    if FPreviewSkinnedScene <> nil then
    begin
      FPreviewSkinnedScene.StopAnimation;
      FLastBind.AnimBpLiveJointsDriven :=
        TGltfSkinSceneBinder.ApplyAnimBlueprintPoseToSceneSkin(FPreviewSkinnedScene, TempAbp);
    end;
    Sc := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(FDesignRoot);
    if Sc <> nil then
      TGltfSkinSceneBinder.ApplyAnimBlueprintPoseToSceneSkin(Sc, TempAbp);
    FActiveClipName := 'AnimBP Live Pose (' + TempAbp.ActiveLocomotionState + ')';
  finally
    FreeAndNil(TempAbp);
  end;
  RefreshView;
end;

procedure TGltfSkinBindingForm.BtnResyncPhAtSocketsClick(Sender: TObject);
var
  Sc: TCastleScene;
begin
  Sc := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(FDesignRoot);
  if Sc = nil then
    Sc := FPreviewSkinnedScene;
  if Sc <> nil then
    TGltfSkinSceneBinder.BindSceneSkinAcrossAllStudios(
      Sc, FDesignRoot, FDesignOwner, FLastReport, FLastBind);
  NotifyModified('Re-Sync PhAT Ragdoll & Mesh Sockets from TSkinNode');
  RefreshView;
end;

procedure TGltfSkinBindingForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

procedure TGltfSkinBindingForm.PaintBoneTreeAndBindings(Sender: TObject);
var
  C: TCanvas;
  W, H, I, Y, IndentX, CardW: Integer;
  JInfo: TGltfExtractedJointInfo;
  BadgeCol: TColor;

  procedure DrawSyncCard(const AX, AY, AW, AH: Integer;
    const ATitle, AMetric: String; const AAccent: TColor);
  begin
    C.Brush.Color := RGBToColor(30, 35, 48);
    C.Pen.Color := AAccent;
    C.RoundRect(AX, AY, AX + AW, AY + AH, 6, 6);
    C.Font.Style := [fsBold];
    C.Font.Color := AAccent;
    C.TextOut(AX + 8, AY + 5, ATitle);
    C.Font.Style := [];
    C.Font.Color := RGBToColor(225, 232, 245);
    C.TextOut(AX + 8, AY + 24, AMetric);
  end;

begin
  C := FPaintBoneTree.Canvas;
  W := FPaintBoneTree.Width;
  H := FPaintBoneTree.Height;

  C.Brush.Color := RGBToColor(20, 23, 32);
  C.FillRect(0, 0, W, H);

  { Section 1: 4-Studio Live USkeleton Binding Cards }
  C.Font.Style := [fsBold];
  C.Font.Size := 9;
  C.Font.Color := RGBToColor(240, 205, 110);
  C.TextOut(12, 8, 'USkeleton 4-Studio Live Binding Bus');

  CardW := Max(90, (W - 32) div 2);
  DrawSyncCard(12, 28, CardW, 46, 'UAnimBlueprint',
    Format('%d Clips | %d Joints Driven', [FLastBind.AnimBpSyncedClips, FLastBind.AnimBpLiveJointsDriven]),
    RGBToColor(95, 195, 255));
  DrawSyncCard(20 + CardW, 28, CardW, 46, 'UIKRetargeter',
    Format('%d/7 Chains | %.2fx Stride', [FLastBind.IkRetargetMappedChains, FLastBind.IkRetargetStrideScale]),
    RGBToColor(120, 235, 165));
  DrawSyncCard(12, 80, CardW, 46, 'UPhysicsAsset (PhAT)',
    Format('%d Capsules | %d Cones', [FLastBind.PhAtGeneratedBodies, FLastBind.PhAtGeneratedConstraints]),
    RGBToColor(255, 175, 95));
  DrawSyncCard(20 + CardW, 80, CardW, 46, 'USkeletalMeshSocket',
    Format('%d Bone Sockets Bound', [FLastBind.MeshGeneratedSockets]),
    RGBToColor(215, 145, 255));

  { Section 2: Extracted TSkinNode Joint Hierarchy }
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(150, 220, 255);
  C.TextOut(12, 136, Format('TSkinNode Hierarchy (%s — %d Joints, InvBind Drift %.3f mm)',
    [FLastReport.SkinNodeName, Length(FLastReport.Joints), FLastReport.MaxInverseBindDriftMm]));

  Y := 158;
  for I := 0 to Min(High(FLastReport.Joints), 15) do
  begin
    JInfo := FLastReport.Joints[I];
    IndentX := 16 + JInfo.Depth * 16;

    case JInfo.ChainKind of
      ghcPelvisRoot: BadgeCol := RGBToColor(250, 205, 85);
      ghcSpine:      BadgeCol := RGBToColor(235, 180, 95);
      ghcHead:       BadgeCol := RGBToColor(210, 150, 255);
      ghcLeftArm,
      ghcLeftLeg:    BadgeCol := RGBToColor(90, 210, 255);
      ghcRightArm,
      ghcRightLeg:   BadgeCol := RGBToColor(255, 140, 110);
    else
      BadgeCol := RGBToColor(150, 160, 175);
    end;

    C.Brush.Color := RGBToColor(28, 32, 44);
    C.Pen.Color := RGBToColor(46, 52, 70);
    C.Rectangle(12, Y, W - 12, Y + 22);

    { Hierarchy connector & colored bone joint dot }
    C.Pen.Color := BadgeCol;
    C.Brush.Color := BadgeCol;
    C.Ellipse(IndentX, Y + 6, IndentX + 9, Y + 15);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(232, 238, 248);
    C.TextOut(IndentX + 14, Y + 3, Format('[%d] %s', [JInfo.JointIndex, JInfo.JointName]));

    C.Font.Style := [];
    C.Font.Color := BadgeCol;
    C.TextOut(W - 195, Y + 3, TGltfSkinSceneBinder.ChainKindTitle(JInfo.ChainKind));

    C.Font.Color := RGBToColor(155, 225, 175);
    C.TextOut(W - 102, Y + 3, Format('Y=%.2fm', [JInfo.WorldRestPos.Y]));
    C.Brush.Style := bsSolid;

    Inc(Y, 24);
  end;

  { Section 3: Playable TTimeSensorNode Skeletal Clips }
  Inc(Y, 6);
  if Y + 70 < H then
  begin
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(255, 210, 120);
    C.TextOut(12, Y, Format('Extracted TTimeSensorNode Clips (%d) & SkinWeights0 (%d/%d = 1.0)',
      [Length(FLastReport.Clips),
       FLastReport.ValidWeightPartitionVertices,
       FLastReport.SkinnedVertexCount]));
    Inc(Y, 20);
    for I := 0 to High(FLastReport.Clips) do
    begin
      if Y + 22 > H then
        Break;
      if SameText(FLastReport.Clips[I].ClipName, FActiveClipName) then
      begin
        C.Brush.Color := RGBToColor(34, 68, 56);
        C.Pen.Color := RGBToColor(110, 240, 175);
      end else
      begin
        C.Brush.Color := RGBToColor(28, 33, 45);
        C.Pen.Color := RGBToColor(58, 66, 88);
      end;
      C.RoundRect(12, Y, W - 12, Y + 20, 4, 4);
      C.Brush.Style := bsClear;
      C.Font.Style := [];
      C.Font.Color := RGBToColor(230, 238, 250);
      C.TextOut(20, Y + 2, Format('%s   (%.2fs | %d X3D Routes)',
        [FLastReport.Clips[I].ClipName,
         FLastReport.Clips[I].DurationSec,
         FLastReport.Clips[I].InterpolatorRouteCount]));
      C.Brush.Style := bsSolid;
      Inc(Y, 23);
    end;
  end;
end;

end.

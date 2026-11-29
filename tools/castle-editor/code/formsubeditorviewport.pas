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

{ Unreal Engine 5.5-style Embedded Hardware-Accelerated 3D TCastleControl
  Sub-Editor Viewport Host & Studio (SEditorViewport / FAdvancedPreviewScene)
  providing reusable TSubEditor3DViewportHostPanel (mountable inside Material
  Instance, Mesh Editor, AnimBP, IK Retargeter, PhAT & Blueprint SCS studios)
  plus the unified Sub-Editor 3D Viewport Studio (Phase 402 — 122 UE Studios / 45 MCP). }
unit FormSubEditorViewport;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleUIControls, CastleKeysMouse,
  CastleVectors, CastleColors, CastleUtils,
  CastleMaterialInstance, CastleMeshEditor,
  ToolMaterialInstance, ToolMeshEditor, ToolSubEditorViewport;

type
  { Reusable hardware-accelerated OpenGL/Vulkan 3D viewport panel embeddable
    inside any LCL Asset Studio window (SEditorViewport + FAdvancedPreviewScene). }
  TSubEditor3DViewportHostPanel = class(TPanel)
  private
    FPnlViewportBar: TPanel;
    FCastleControl: TCastleControl;
    FViewport: TCastleViewport;
    FRig: TSubEditorPreviewSceneRig;
    FOwnsRig: Boolean;
    FDraggingOrbit: Boolean;
    FDraggingEnvLight: Boolean;
    FOnStateChanged: TNotifyEvent;

    procedure BuildEmbeddedControls;
    procedure ViewportPress(const Sender: TCastleUserInterface;
      const Event: TInputPressRelease; var Handled: Boolean);
    procedure ViewportRelease(const Sender: TCastleUserInterface;
      const Event: TInputPressRelease; var Handled: Boolean);
    procedure ViewportMotion(const Sender: TCastleUserInterface;
      const Event: TInputMotion; var Handled: Boolean);
    procedure ViewportUpdate(const Sender: TCastleUserInterface;
      const SecondsPassed: Single; var HandleInput: Boolean);

    procedure BtnLitClick(Sender: TObject);
    procedure BtnUnlitClick(Sender: TObject);
    procedure BtnWireClick(Sender: TObject);
    procedure BtnSphereClick(Sender: TObject);
    procedure BtnCubeClick(Sender: TObject);
    procedure BtnMannequinClick(Sender: TObject);
    procedure BtnGridClick(Sender: TObject);
    procedure BtnRotEnvClick(Sender: TObject);
    procedure BtnFocusClick(Sender: TObject);
    procedure NotifyHostChanged;
  public
    constructor CreateHost(AOwner: TComponent;
      const AExternalRig: TSubEditorPreviewSceneRig = nil);
    destructor Destroy; override;

    property CastleControl: TCastleControl read FCastleControl;
    property Viewport: TCastleViewport read FViewport;
    property Rig: TSubEditorPreviewSceneRig read FRig;
    property OnStateChanged: TNotifyEvent read FOnStateChanged write FOnStateChanged;
  end;

  { Standalone Studio & Diagnostics Workbench for Embedded 3D Sub-Editor Viewports. }
  TSubEditorViewportForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FViewportHost: TSubEditor3DViewportHostPanel;

    FLblStatus: TLabel;
    FPaintInspector: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RefreshFromRig(Sender: TObject);
    procedure PaintAdvancedPreviewSceneInspector(Sender: TObject);

    procedure BtnBindMatInstClick(Sender: TObject);
    procedure BtnBindMeshHullsClick(Sender: TObject);
    procedure BtnPersonaRigClick(Sender: TObject);
    procedure BtnLitWireClick(Sender: TObject);
    procedure BtnClayClick(Sender: TObject);
    procedure BtnTurntableClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent);
  end;

implementation

{ TSubEditor3DViewportHostPanel }

constructor TSubEditor3DViewportHostPanel.CreateHost(AOwner: TComponent;
  const AExternalRig: TSubEditorPreviewSceneRig);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  Color := RGBToColor(16, 18, 24);

  if AExternalRig <> nil then
  begin
    FRig := AExternalRig;
    FOwnsRig := False;
  end else
  begin
    FRig := TSubEditorPreviewSceneRig.Create;
    FOwnsRig := True;
  end;

  BuildEmbeddedControls;
end;

destructor TSubEditor3DViewportHostPanel.Destroy;
begin
  if FRig <> nil then
    FRig.DetachViewport;
  if FOwnsRig then
    FreeAndNil(FRig);
  inherited Destroy;
end;

procedure TSubEditor3DViewportHostPanel.BuildEmbeddedControls;
var
  XPos: Integer;

  procedure AddMiniBtn(const ACaption: String; const AWidth: Integer;
    const AClick: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := FPnlViewportBar;
    B.Left := XPos;
    B.Top := 3;
    B.Width := AWidth;
    B.Height := 24;
    B.Caption := ACaption;
    B.OnClick := AClick;
    Inc(XPos, AWidth + 4);
  end;

begin
  FPnlViewportBar := TPanel.Create(Self);
  FPnlViewportBar.Parent := Self;
  FPnlViewportBar.Align := alTop;
  FPnlViewportBar.Height := 30;
  FPnlViewportBar.BevelOuter := bvNone;
  FPnlViewportBar.Color := RGBToColor(25, 29, 38);

  XPos := 6;
  AddMiniBtn('Lit PBR', 68, @BtnLitClick);
  AddMiniBtn('Unlit', 56, @BtnUnlitClick);
  AddMiniBtn('Wire', 54, @BtnWireClick);
  AddMiniBtn('Sphere', 64, @BtnSphereClick);
  AddMiniBtn('Cube', 54, @BtnCubeClick);
  AddMiniBtn('Mannequin', 84, @BtnMannequinClick);
  AddMiniBtn('Grid', 50, @BtnGridClick);
  AddMiniBtn('L+Env +45', 84, @BtnRotEnvClick);
  AddMiniBtn('F Focus', 68, @BtnFocusClick);

  FCastleControl := TCastleControl.Create(Self);
  FCastleControl.Parent := Self;
  FCastleControl.Align := alClient;

  FViewport := TCastleViewport.Create(Self);
  FViewport.FullSize := True;
  FViewport.OnPress := {$ifdef FPC}@{$endif}ViewportPress;
  FViewport.OnRelease := {$ifdef FPC}@{$endif}ViewportRelease;
  FViewport.OnMotion := {$ifdef FPC}@{$endif}ViewportMotion;
  FViewport.OnUpdate := {$ifdef FPC}@{$endif}ViewportUpdate;
  FCastleControl.Controls.InsertFront(FViewport);

  FRig.AttachToViewport(FViewport, Self);
end;

procedure TSubEditor3DViewportHostPanel.NotifyHostChanged;
begin
  if FCastleControl <> nil then
    FCastleControl.Invalidate;
  if Assigned(FOnStateChanged) then
    FOnStateChanged(Self);
end;

procedure TSubEditor3DViewportHostPanel.ViewportPress(
  const Sender: TCastleUserInterface; const Event: TInputPressRelease;
  var Handled: Boolean);
begin
  if Event.IsKey(keyF) then
  begin
    FRig.FocusCameraOnPreviewBounds;
    NotifyHostChanged;
    Handled := True;
  end else
  if Event.IsMouseButton(buttonLeft) or Event.IsMouseButton(buttonRight) then
  begin
    if FCastleControl.Container.Pressed[keyL] then
      FDraggingEnvLight := True
    else
      FDraggingOrbit := True;
    Handled := True;
  end else
  if Event.EventType = itMouseWheel then
  begin
    if Event.MouseWheelScroll > 0 then
      FRig.DollyCamera(0.88)
    else if Event.MouseWheelScroll < 0 then
      FRig.DollyCamera(1.14);
    NotifyHostChanged;
    Handled := True;
  end;
end;

procedure TSubEditor3DViewportHostPanel.ViewportRelease(
  const Sender: TCastleUserInterface; const Event: TInputPressRelease;
  var Handled: Boolean);
begin
  if Event.EventType = itMouseButton then
  begin
    FDraggingOrbit := False;
    FDraggingEnvLight := False;
    Handled := True;
  end;
end;

procedure TSubEditor3DViewportHostPanel.ViewportMotion(
  const Sender: TCastleUserInterface; const Event: TInputMotion;
  var Handled: Boolean);
var
  DX, DY: Single;
begin
  DX := Event.Position.X - Event.OldPosition.X;
  DY := Event.Position.Y - Event.OldPosition.Y;
  if FDraggingEnvLight then
  begin
    FRig.RotateEnvironmentRig(DX * 0.65);
    NotifyHostChanged;
    Handled := True;
  end else
  if FDraggingOrbit then
  begin
    FRig.OrbitCamera(-DX * 0.45, -DY * 0.35);
    NotifyHostChanged;
    Handled := True;
  end;
end;

procedure TSubEditor3DViewportHostPanel.ViewportUpdate(
  const Sender: TCastleUserInterface; const SecondsPassed: Single;
  var HandleInput: Boolean);
begin
  if FRig.TurntableEnabled then
  begin
    FRig.StepTurntable(SecondsPassed);
    if FCastleControl <> nil then
      FCastleControl.Invalidate;
  end;
end;

procedure TSubEditor3DViewportHostPanel.BtnLitClick(Sender: TObject);
begin
  FRig.SetViewMode(sevmLitPbr);
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnUnlitClick(Sender: TObject);
begin
  FRig.SetViewMode(sevmUnlitBaseColor);
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnWireClick(Sender: TObject);
begin
  FRig.SetViewMode(sevmWireframeOnly);
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnSphereClick(Sender: TObject);
begin
  FRig.SetPreviewShape(sepmShaderSphere);
  FRig.FocusCameraOnPreviewBounds;
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnCubeClick(Sender: TObject);
begin
  FRig.SetPreviewShape(sepmChamferCube);
  FRig.FocusCameraOnPreviewBounds;
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnMannequinClick(Sender: TObject);
begin
  FRig.SetPreviewShape(sepmMannequinRig);
  FRig.FocusCameraOnPreviewBounds;
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnGridClick(Sender: TObject);
begin
  FRig.SetShowFloorGrid(not FRig.ShowFloorGrid);
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnRotEnvClick(Sender: TObject);
begin
  FRig.RotateEnvironmentRig(45.0);
  NotifyHostChanged;
end;

procedure TSubEditor3DViewportHostPanel.BtnFocusClick(Sender: TObject);
begin
  FRig.FocusCameraOnPreviewBounds;
  NotifyHostChanged;
end;

{ TSubEditorViewportForm }

constructor TSubEditorViewportForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;

  Caption := 'Embedded 3D TCastleControl Sub-Editor Viewport Studio (SEditorViewport / FAdvancedPreviewScene — 122 UE Studios / 45 MCP)';
  Position := poScreenCenter;
  Width := 1340;
  Height := 760;

  BuildUi;
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BuildUi;
var
  PnlTop, PnlToolbar, PnlBottom, PnlRight: TPanel;
  BtnMat, BtnMesh, BtnAnim, BtnLitWire, BtnClay, BtnTurn, BtnCopy, BtnClose: TButton;
  XPos: Integer;

  function MakeToolbarBtn(const ACaption: String; const AWidth: Integer;
    const AClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := PnlToolbar;
    Result.Left := XPos;
    Result.Top := 6;
    Result.Width := AWidth;
    Result.Height := 30;
    Result.Caption := ACaption;
    Result.OnClick := AClick;
    Inc(XPos, AWidth + 5);
  end;

begin
  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 42;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(34, 37, 45);

  PnlTop := TPanel.Create(Self);
  PnlTop.Parent := Self;
  PnlTop.Align := alTop;
  PnlTop.Top := 0;
  PnlTop.Height := 32;
  PnlTop.BevelOuter := bvNone;
  PnlTop.Color := RGBToColor(26, 28, 34);
  PnlToolbar.Top := 32;

  FLblStatus := TLabel.Create(Self);
  FLblStatus.Parent := PnlTop;
  FLblStatus.Left := 12;
  FLblStatus.Top := 8;
  FLblStatus.Font.Color := RGBToColor(225, 232, 245);
  FLblStatus.Font.Style := [fsBold];
  FLblStatus.Caption := 'Hardware-Accelerated 3D TCastleControl Sub-Editor Viewport Ready.';

  XPos := 8;
  BtnMat := MakeToolbarBtn('Bind Material Instance', 164, @BtnBindMatInstClick);
  BtnMesh := MakeToolbarBtn('Bind Mesh + V-HACD Hulls', 184, @BtnBindMeshHullsClick);
  BtnAnim := MakeToolbarBtn('Persona Mannequin Rig', 168, @BtnPersonaRigClick);
  BtnLitWire := MakeToolbarBtn('Lit + Wireframe', 124, @BtnLitWireClick);
  BtnClay := MakeToolbarBtn('Clay Matcap', 108, @BtnClayClick);
  BtnTurn := MakeToolbarBtn('Toggle Turntable', 132, @BtnTurntableClick);
  BtnCopy := MakeToolbarBtn('Copy Report', 104, @BtnCopyReportClick);
  BtnClose := MakeToolbarBtn('Close', 68, nil);
  BtnClose.ModalResult := mrOk;
  if (BtnMat <> nil) and (BtnMesh <> nil) and (BtnAnim <> nil) and
     (BtnLitWire <> nil) and (BtnClay <> nil) and (BtnTurn <> nil) and
     (BtnCopy <> nil) then ;

  PnlBottom := TPanel.Create(Self);
  PnlBottom.Parent := Self;
  PnlBottom.Align := alBottom;
  PnlBottom.Height := 126;
  PnlBottom.BevelOuter := bvNone;

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBottom;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssVertical;
  FMemoReport.Font.Name := 'Consolas';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(18, 20, 26);
  FMemoReport.Font.Color := RGBToColor(208, 218, 232);

  PnlRight := TPanel.Create(Self);
  PnlRight.Parent := Self;
  PnlRight.Align := alRight;
  PnlRight.Width := 560;
  PnlRight.BevelOuter := bvNone;

  FPaintInspector := TPaintBox.Create(Self);
  FPaintInspector.Parent := PnlRight;
  FPaintInspector.Align := alClient;
  FPaintInspector.OnPaint := @PaintAdvancedPreviewSceneInspector;

  { Real OpenGL/Vulkan TCastleControl + TCastleViewport on the left! }
  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(
    Self, TSubEditorPreviewSceneRig.SharedRig);
  FViewportHost.Parent := Self;
  FViewportHost.Align := alClient;
  FViewportHost.OnStateChanged := @RefreshFromRig;
end;

procedure TSubEditorViewportForm.RefreshFromRig(Sender: TObject);
var
  R: TSubEditorPreviewSceneRig;
begin
  R := FViewportHost.Rig;
  FLblStatus.Caption := Format(
    'Live OpenGL TCastleControl  |  %s  |  %s  |  Tris: %d  |  Env Rig: %.0f deg  |  Cam Dist: %.2f m',
    [PreviewShapeDisplayName(R.PreviewShape),
     SubEditorViewModeDisplayName(R.ViewMode),
     R.LastTriangleCount,
     R.EnvironmentYawDeg,
     R.OrbitDistanceMeters]);

  FMemoReport.Lines.Text := R.GenerateMarkdownReport;
  FPaintInspector.Invalidate;
end;

procedure TSubEditorViewportForm.PaintAdvancedPreviewSceneInspector(Sender: TObject);
var
  C: TCanvas;
  R: TSubEditorPreviewSceneRig;
  W, H, RowY: Integer;
  S: TSubEditorPreviewMeshShape;
  M: TSubEditorViewMode;

  procedure DrawMetricRow(const YPos: Integer; const AKey, AVal: String;
    const AHighlight: TColor);
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 32, 42);
    C.FillRect(12, YPos, W - 12, YPos + 30);
    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(172, 190, 216);
    C.TextOut(20, YPos + 7, AKey);
    C.Font.Style := [fsBold];
    C.Font.Color := AHighlight;
    C.TextOut(252, YPos + 7, AVal);
    C.Font.Style := [];
  end;

begin
  C := FPaintInspector.Canvas;
  R := FViewportHost.Rig;
  W := Max(360, FPaintInspector.Width);
  H := Max(320, FPaintInspector.Height);

  C.Brush.Color := RGBToColor(22, 25, 32);
  C.FillRect(0, 0, W, H);

  C.Brush.Color := RGBToColor(32, 37, 48);
  C.FillRect(0, 0, W, 30);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(126, 214, 255);
  C.TextOut(12, 7, 'FAdvancedPreviewScene Lighting, Camera & Asset Binding');
  C.Font.Style := [];

  DrawMetricRow(40, 'Bound Studio Asset:', Copy(R.BoundAssetSummary, 1, 34), RGBToColor(122, 242, 174));
  DrawMetricRow(74, '3D Geometry Buffer:', Format('%d Verts / %d Triangles (X3D GPU VBO)',
    [R.LastVertexCount, R.LastTriangleCount]), RGBToColor(228, 238, 255));
  DrawMetricRow(108, 'L+Drag Environment Rig:', Format('Yaw %.1f deg | Key %.2f | Sky %.2f',
    [R.EnvironmentYawDeg, R.KeyLightIntensity, R.SkyFillIntensity]), RGBToColor(255, 214, 102));
  DrawMetricRow(142, 'Spherical Orbit Camera:', Format('Az %.0f deg, El %.0f deg, Dist %.2f m',
    [R.OrbitAzimuthDeg, R.OrbitElevationDeg, R.OrbitDistanceMeters]), RGBToColor(138, 216, 255));
  DrawMetricRow(176, '3D Collision & Sockets:', Format('%d V-HACD Hulls | %d Gold Socket Axes',
    [R.LastOverlayHullCount, R.LastOverlaySocketCount]), RGBToColor(224, 168, 255));

  { Preview Shapes Selector Readout }
  RowY := 220;
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(30, 35, 46);
  C.FillRect(12, RowY, W - 12, RowY + 24);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 214, 112);
  C.TextOut(20, RowY + 4, 'SEditorViewport Preview Shapes & Shading Modes');
  C.Font.Style := [];

  for S := Low(TSubEditorPreviewMeshShape) to High(TSubEditorPreviewMeshShape) do
  begin
    RowY := 250 + Ord(S) * 28;
    C.Brush.Style := bsSolid;
    if S = R.PreviewShape then
      C.Brush.Color := RGBToColor(36, 56, 82)
    else
      C.Brush.Color := RGBToColor(26, 29, 37);
    C.FillRect(12, RowY, (W div 2) - 4, RowY + 25);
    C.Brush.Style := bsClear;
    if S = R.PreviewShape then
      C.Font.Color := RGBToColor(126, 228, 255)
    else
      C.Font.Color := RGBToColor(178, 194, 218);
    C.TextOut(18, RowY + 5, Copy(PreviewShapeDisplayName(S), 1, 28));
  end;

  for M := Low(TSubEditorViewMode) to High(TSubEditorViewMode) do
  begin
    RowY := 250 + Ord(M) * 28;
    C.Brush.Style := bsSolid;
    if M = R.ViewMode then
      C.Brush.Color := RGBToColor(36, 66, 54)
    else
      C.Brush.Color := RGBToColor(26, 29, 37);
    C.FillRect((W div 2) + 4, RowY, W - 12, RowY + 25);
    C.Brush.Style := bsClear;
    if M = R.ViewMode then
      C.Font.Color := RGBToColor(126, 246, 178)
    else
      C.Font.Color := RGBToColor(178, 194, 218);
    C.TextOut((W div 2) + 12, RowY + 5, Copy(SubEditorViewModeDisplayName(M), 1, 28));
  end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(168, 188, 216);
  C.TextOut(16, H - 46, 'Controls: Left/Right-Drag = Orbit  |  Wheel = Dolly  |  F = Focus Bounds');
  C.TextOut(16, H - 24, 'Hold L + Mouse-Drag = Rotate HDR Key/Rim Lighting Rig (UE5 Parity)');
  C.Brush.Style := bsSolid;
end;

procedure TSubEditorViewportForm.BtnBindMatInstClick(Sender: TObject);
var
  ParentMi, Mi: TCastleMaterialInstance;
  Mpc: TCastleMaterialParameterCollection;
begin
  Mpc := TMaterialInstanceHelper.FindFirstMpc(FDesignRoot);
  Mi := TMaterialInstanceHelper.FindFirstMaterialInstance(FDesignRoot);
  if (Mi = nil) and (FDesignRoot <> nil) and (FDesignOwner <> nil) then
    TMaterialInstanceHelper.SpawnParentChildMpcShowcaseInDesign(
      FDesignRoot, FDesignOwner, Mpc, ParentMi, Mi);
  FViewportHost.Rig.SetPreviewShape(sepmShaderSphere);
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if Mi <> nil then
    FViewportHost.Rig.BindMaterialInstance(Mi, Mpc)
  else
    FViewportHost.Rig.SetSurfacePbr(Vector3(0.92, 0.72, 0.18), 0.92, 0.14, Vector3(0, 0, 0));
  FViewportHost.Rig.FocusCameraOnPreviewBounds;
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnBindMeshHullsClick(Sender: TObject);
var
  MeshComp: TCastleMeshEditorAsset;
begin
  MeshComp := TMeshEditorHelper.FindFirstMeshEditorAsset(FDesignRoot);
  if (MeshComp = nil) and (FDesignRoot <> nil) and (FDesignOwner <> nil) then
    MeshComp := TMeshEditorHelper.SpawnMeshEditorPresetInDesign(
      FDesignRoot, FDesignOwner, mepGothicArchwayConcave3Hulls, TVector3.Zero);
  FViewportHost.Rig.SetPreviewShape(sepmChamferCube);
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if MeshComp <> nil then
    FViewportHost.Rig.BindMeshEditorAsset(MeshComp);
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnPersonaRigClick(Sender: TObject);
begin
  FViewportHost.Rig.ApplyHostProfile(sehpPersonaAnimRig);
  FViewportHost.Rig.SetSurfacePbr(Vector3(0.84, 0.86, 0.90), 0.35, 0.28, Vector3(0.02, 0.08, 0.14));
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnLitWireClick(Sender: TObject);
begin
  FViewportHost.Rig.SetViewMode(sevmLitWireframe);
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnClayClick(Sender: TObject);
begin
  FViewportHost.Rig.SetViewMode(sevmClayMatcap);
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnTurntableClick(Sender: TObject);
begin
  FViewportHost.Rig.TurntableEnabled := not FViewportHost.Rig.TurntableEnabled;
  if FViewportHost.Rig.TurntableEnabled then
    FViewportHost.Rig.StepTurntable(0.5);
  RefreshFromRig(nil);
end;

procedure TSubEditorViewportForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
  FLblStatus.Caption := 'Copied 3D Sub-Editor Viewport Report to Clipboard.';
end;

end.

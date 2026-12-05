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

{ Unreal Engine 5.5 Modular Control Rig Socket Connector & Multi-Limb Rig
  Studio (@link(TModularControlRigForm) — `UModularRig` Parity, Phase 416). }
unit FormModularControlRig;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolModularControlRig;

type
  TModularControlRigModifiedCallback = procedure(const UndoComment: String) of object;

  TModularControlRigForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TModularControlRigModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FAssembler: TModularControlRigAssembler;
    FLastReport: TModularControlRigReport;

    FLblSummary: TLabel;
    FPaintGraph: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildRigAssembly;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintModuleHierarchyAndSockets(Sender: TObject);

    procedure BtnHumanoidClick(Sender: TObject);
    procedure BtnQuadrupedClick(Sender: TObject);
    procedure BtnStepIkReachClick(Sender: TObject);
    procedure BtnCycleFootRollClick(Sender: TObject);
    procedure BtnToggleDigitsClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TModularControlRigModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TModularControlRigForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TModularControlRigModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FAssembler := TModularControlRigAssembler.Create;

  Caption := 'UE 5.5 Modular Control Rig Socket Connector & Multi-Limb Rig Studio (UModularRig — Phase 416)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildRigAssembly;
  RefreshView;
end;

destructor TModularControlRigForm.Destroy;
begin
  FreeAndNil(FAssembler);
  inherited Destroy;
end;

procedure TModularControlRigForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TModularControlRigForm.BuildUi;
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
    B.Left := 10000 + PnlToolbar.ControlCount * 170;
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

  AddBtn('Humanoid Biped Rig', @BtnHumanoidClick);
  AddBtn('Quadruped + Tail Rig', @BtnQuadrupedClick);
  AddBtn('Step 2-Bone IK Reach', @BtnStepIkReachClick);
  AddBtn('Cycle Foot Roll', @BtnCycleFootRollClick);
  AddBtn('Toggle Hand Digits', @BtnToggleDigitsClick);
  AddBtn('Copy Rig Report', @BtnCopyReportClick);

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
    'UE 5.5 Modular Control Rig (UModularRig) — FRigModuleConnector Socket Graph, 2-Bone Analytic IK & Reverse-Foot Pivots';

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
  PnlBody.Color := RGBToColor(16, 16, 18);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 480;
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

  FPaintGraph := TPaintBox.Create(Self);
  FPaintGraph.Parent := PnlCenter;
  FPaintGraph.Align := alClient;
  FPaintGraph.OnPaint := @PaintModuleHierarchyAndSockets;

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

procedure TModularControlRigForm.RebuildRigAssembly;
begin
  FLastReport := FAssembler.AssembleModularRig;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FAssembler.SpawnModularRigInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(2.15, 1.65, 2.85),
      Vector3(-0.56, -0.22, -0.80).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FAssembler.SpawnModularRigInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Assemble Modular Control Rig');
  end;
end;

procedure TModularControlRigForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Modules: %d | Sockets Resolved: %d/%d | Rig Controls: %d | Solved Joints: %d | FootRoll: %.0f deg',
    [TModularControlRigAssembler.ArchetypeTitle(FLastReport.Archetype),
     FLastReport.ModuleCount,
     FLastReport.ResolvedConnectorCount,
     FLastReport.ModuleCount,
     FLastReport.TotalRigControlCount,
     FLastReport.TotalSolvedBoneCount,
     FLastReport.ReverseFootRollDeg]);

  FMemoReport.Lines.Text :=
    TModularControlRigAssembler.BuildMarkdownReport(FLastReport, FAssembler);
  FPaintGraph.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TModularControlRigForm.PaintModuleHierarchyAndSockets(Sender: TObject);
var
  C: TCanvas;
  W, H, I, NodeX, NodeY, ParY: Integer;
  M: TRigModuleInstance;
  AccentCol: TColor;
begin
  C := FPaintGraph.Canvas;
  W := FPaintGraph.Width;
  H := FPaintGraph.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(18, 10, 'UModularRig Module Hierarchy & FRigModuleConnector Socket DAG:');

  for I := 0 to FAssembler.ModuleCount - 1 do
  begin
    M := FAssembler.GetModule(I);
    if M.ParentModuleIndex <= 0 then
      NodeX := 24 + (M.ParentModuleIndex + 1) * 28
    else
      NodeX := 84 + Ord(M.ModuleKind = rmckHandFiveDigits) * 44;
    NodeY := 42 + I * 68;
    if NodeY + 54 > H - 12 then Break;

    { Connector wire from parent module }
    if M.ParentModuleIndex >= 0 then
    begin
      ParY := 42 + M.ParentModuleIndex * 68 + 26;
      C.Pen.Color := RGBToColor(68, 224, 136);
      C.Pen.Width := 2;
      C.MoveTo(NodeX - 18, ParY);
      C.LineTo(NodeX - 18, NodeY + 24);
      C.LineTo(NodeX, NodeY + 24);
      C.Pen.Width := 1;
    end;

    case M.ModuleKind of
      rmckSpineTorso:              AccentCol := RGBToColor(238, 186, 48);
      rmckBipedArmIk:              AccentCol := RGBToColor(58, 188, 246);
      rmckHandFiveDigits:          AccentCol := RGBToColor(168, 112, 246);
      rmckReverseFootLegIk,
      rmckQuadrupedDigitigradeLeg: AccentCol := RGBToColor(64, 224, 142);
      rmckSplineTailChain:         AccentCol := RGBToColor(246, 128, 62);
    else
      AccentCol := RGBToColor(170, 180, 198);
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(28, 32, 40);
    C.Pen.Color := AccentCol;
    C.Rectangle(NodeX, NodeY, W - 20, NodeY + 54);
    C.Brush.Color := AccentCol;
    C.FillRect(NodeX, NodeY, NodeX + 7, NodeY + 54);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(240, 244, 250);
    C.TextOut(NodeX + 14, NodeY + 6, Format('%s  [%s]',
      [M.NamespacePath, TModularControlRigAssembler.ModuleClassTitle(M.ModuleKind)]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(126, 232, 164);
    C.TextOut(NodeX + 14, NodeY + 28, Format(
      'Socket: %-18s (%s) | Controls: %d | Exports: %d',
      [IfThen(M.PrimaryConnectorSocket = '', '<RootOrigin>', M.PrimaryConnectorSocket),
       BoolToStr(M.ConnectorResolved, 'RESOLVED', 'UNBOUND'),
       M.SpawnedControlCount,
       Length(M.ExportedSockets)]));
  end;
end;

procedure TModularControlRigForm.BtnHumanoidClick(Sender: TObject);
begin
  FAssembler.Archetype := mcraHumanoidBiped;
  RebuildRigAssembly;
  RefreshView;
end;

procedure TModularControlRigForm.BtnQuadrupedClick(Sender: TObject);
begin
  FAssembler.Archetype := mcraQuadrupedCreature;
  RebuildRigAssembly;
  RefreshView;
end;

procedure TModularControlRigForm.BtnStepIkReachClick(Sender: TObject);
begin
  FAssembler.IkReachCyclePhase := FAssembler.IkReachCyclePhase + 0.18;
  RebuildRigAssembly;
  RefreshView;
end;

procedure TModularControlRigForm.BtnCycleFootRollClick(Sender: TObject);
begin
  if FAssembler.ReverseFootRollDeg >= 32.0 then
    FAssembler.ReverseFootRollDeg := 0.0
  else
    FAssembler.ReverseFootRollDeg := FAssembler.ReverseFootRollDeg + 14.0;
  RebuildRigAssembly;
  RefreshView;
end;

procedure TModularControlRigForm.BtnToggleDigitsClick(Sender: TObject);
begin
  FAssembler.IncludeHandDigitModules := not FAssembler.IncludeHandDigitModules;
  RebuildRigAssembly;
  RefreshView;
end;

procedure TModularControlRigForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

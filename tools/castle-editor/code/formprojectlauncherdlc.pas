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

{ Unreal Engine 5.5 `Project Launcher` (`SProjectLauncher` / `UnrealFrontend`)
  Custom Launch Profiles, `Release Version` DLC/Patch Delta & Deploy Matrix
  Studio (@link(TProjectLauncherDlcForm) — Phase 470, **190 UE Studios**). }
unit FormProjectLauncherDlc;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolProjectLauncherDlc;

type
  TProjectLauncherDlcModifiedCallback = procedure(const UndoComment: String) of object;

  TProjectLauncherDlcForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TProjectLauncherDlcModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FMatrix: TProjectLauncherDlcMatrix;
    FLastReport: TProjectLauncherDlcReport;

    FLblSummary: TLabel;
    FPaintTargets: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildDeployScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintDeployMatrix(Sender: TObject);

    procedure BtnPatchV101DeltaClick(Sender: TObject);
    procedure BtnDlcExpansionPakClick(Sender: TObject);
    procedure BtnReleaseBaseV10Click(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TProjectLauncherDlcModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TProjectLauncherDlcForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TProjectLauncherDlcModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FMatrix := TProjectLauncherDlcMatrix.Create;

  Caption := 'UE 5.5 Project Launcher & DLC Release Matrix Studio — 190 UE Studios (Phase 470)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildDeployScene;
  RefreshView;
end;

destructor TProjectLauncherDlcForm.Destroy;
begin
  FreeAndNil(FMatrix);
  inherited Destroy;
end;

procedure TProjectLauncherDlcForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TProjectLauncherDlcForm.BuildUi;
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

  AddBtn('Patch v1.0.1 Delta (94.4% Smaller)', @BtnPatchV101DeltaClick);
  AddBtn('DLC1 Plugin Expansion Pak', @BtnDlcExpansionPakClick);
  AddBtn('Full Release Base v1.0 Cook', @BtnReleaseBaseV10Click);
  AddBtn('Copy ProjectLauncher Report', @BtnCopyReportClick);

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
    'UE 5.5 Project Launcher (SProjectLauncher) — AssetRegistry Base Subtraction + 190-Studio Milestone';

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

  FPaintTargets := TPaintBox.Create(Self);
  FPaintTargets.Parent := PnlCenter;
  FPaintTargets.Align := alClient;
  FPaintTargets.OnPaint := @PaintDeployMatrix;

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

procedure TProjectLauncherDlcForm.RebuildDeployScene;
begin
  FLastReport := FMatrix.ExecuteLaunchProfile;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FMatrix.SpawnDeployFarmInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.75, 2.35, 5.05),
      Vector3(-0.14, -0.26, -0.95).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FMatrix.SpawnDeployFarmInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Launch Project DLC & Patch Profile');
  end;
end;

procedure TProjectLauncherDlcForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'Archive Total: %.1f MB (%.1f%% Saved) | Skipped Base Pkgs: %d | 190 UE Studios',
    [FLastReport.TotalOutputArchiveMB,
     FLastReport.PatchSizeReductionPct,
     FLastReport.ExcludedUnchangedPkgs]);

  FMemoReport.Lines.Text :=
    TProjectLauncherDlcMatrix.BuildMarkdownReport(FLastReport, FMatrix);
  FPaintTargets.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TProjectLauncherDlcForm.PaintDeployMatrix(Sender: TObject);
var
  C: TCanvas;
  W, H, I, BarW, YCursor: Integer;
  T: TProjectTargetDeployRow;
begin
  C := FPaintTargets.Canvas;
  W := FPaintTargets.Width;
  H := FPaintTargets.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 16;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'SProjectLauncher 4-Platform Cook -> Stage -> Deploy:');
  Inc(YCursor, 32);

  for I := 0 to 3 do
  begin
    T := FMatrix.GetTargetRow(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(22, 40, 32);
    C.Pen.Color := RGBToColor(64, 218, 146);
    C.Rectangle(18, YCursor, W - 18, YCursor + 124);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 12, Format('%s  [%s]', [T.PlatformTargetName, T.ShaderTextureRhi]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 212, 236);
    C.TextOut(28, YCursor + 36, Format('Staged .utoc/.ucas Size: %.1f MB  |  Pipeline Time: %.1f s',
      [T.OutputIoStoreMB, T.CookDeploySec]));
    C.TextOut(28, YCursor + 58, Format('Device Manager Status: %s', [T.DeviceStatusDesc]));

    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(34, 42, 54);
    C.FillRect(28, YCursor + 88, W - 32, YCursor + 104);
    BarW := Round(EnsureRange(1.0 - (T.OutputIoStoreMB / 4500.0), 0.18, 1.0) * (W - 60));
    C.Brush.Color := RGBToColor(62, 214, 148);
    C.FillRect(28, YCursor + 88, 28 + BarW, YCursor + 104);

    Inc(YCursor, 138);
  end;
end;

procedure TProjectLauncherDlcForm.BtnPatchV101DeltaClick(Sender: TObject);
begin
  FMatrix.Profile := plpPatchV101AssetRegistryDelta;
  RebuildDeployScene;
  RefreshView;
end;

procedure TProjectLauncherDlcForm.BtnDlcExpansionPakClick(Sender: TObject);
begin
  FMatrix.Profile := plpDlcExpansionMountPak;
  RebuildDeployScene;
  RefreshView;
end;

procedure TProjectLauncherDlcForm.BtnReleaseBaseV10Click(Sender: TObject);
begin
  FMatrix.Profile := plpReleaseBaseV10FullCook;
  RebuildDeployScene;
  RefreshView;
end;

procedure TProjectLauncherDlcForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

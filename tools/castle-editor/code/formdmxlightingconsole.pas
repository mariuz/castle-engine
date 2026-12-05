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

{ Unreal Engine 5.5 `DMX` (`sACN` / `Art-Net`) Universe Patcher, Pixel Mapper
  & Stage Truss Studio (@link(TDmxLightingConsoleForm) — `UDMXLibrary` Parity,
  Phase 427). }
unit FormDmxLightingConsole;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolDmxLightingConsole;

type
  TDmxLightingConsoleModifiedCallback = procedure(const UndoComment: String) of object;

  TDmxLightingConsoleForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TDmxLightingConsoleModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FPatcher: TDmxLightingConsolePatcher;
    FLastReport: TDmxUniversePatchReport;

    FLblSummary: TLabel;
    FPaintDmx: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildDmxTruss;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintUniverse512GridAndFixtures(Sender: TObject);

    procedure BtnNeonCueClick(Sender: TObject);
    procedure BtnGoldCueClick(Sender: TObject);
    procedure BtnEmeraldCueClick(Sender: TObject);
    procedure BtnToggleProtocolClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TDmxLightingConsoleModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TDmxLightingConsoleForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TDmxLightingConsoleModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FPatcher := TDmxLightingConsolePatcher.Create;

  Caption := 'UE 5.5 DMX (sACN / Art-Net) Universe Patcher, Pixel Mapper & Stage Truss Studio (Phase 427)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildDmxTruss;
  RefreshView;
end;

destructor TDmxLightingConsoleForm.Destroy;
begin
  FreeAndNil(FPatcher);
  inherited Destroy;
end;

procedure TDmxLightingConsoleForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TDmxLightingConsoleForm.BuildUi;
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

  AddBtn('Cue 1: Cyberpunk Fan', @BtnNeonCueClick);
  AddBtn('Cue 2: Golden Cross', @BtnGoldCueClick);
  AddBtn('Cue 3: Emerald Matrix', @BtnEmeraldCueClick);
  AddBtn('Toggle sACN / Art-Net', @BtnToggleProtocolClick);
  AddBtn('Copy DMX Report', @BtnCopyReportClick);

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
    'UE 5.5 DMX Console + Pixel Mapper (UDMXLibrary) — 512-Ch Universe 1 Patch, 16-bit Pan/Tilt Moving-Heads + sACN E1.31 44Hz';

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

  FPaintDmx := TPaintBox.Create(Self);
  FPaintDmx.Parent := PnlCenter;
  FPaintDmx.Align := alClient;
  FPaintDmx.OnPaint := @PaintUniverse512GridAndFixtures;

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

procedure TDmxLightingConsoleForm.RebuildDmxTruss;
begin
  FLastReport := FPatcher.EvaluateDmxUniverse;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FPatcher.SpawnDmxStageTrussInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.35, 4.85),
      Vector3(0.0, -0.26, -0.96).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FPatcher.SpawnDmxStageTrussInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Update DMX Lighting Universe');
  end;
end;

procedure TDmxLightingConsoleForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | %s | Patched: %d/512 Ch (%d Conflicts) | 8x 16ch Moving-Heads + %d Pixel-Map Cells',
    [TDmxLightingConsolePatcher.CueTitle(FLastReport.ActiveCue),
     TDmxLightingConsolePatcher.ProtocolTitle(FLastReport.Protocol),
     FLastReport.OccupiedDmxChannels,
     FLastReport.AddressConflictCount,
     FLastReport.PixelMappedCellCount]);

  FMemoReport.Lines.Text :=
    TDmxLightingConsolePatcher.BuildMarkdownReport(FLastReport, FPatcher);
  FPaintDmx.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TDmxLightingConsoleForm.PaintUniverse512GridAndFixtures(Sender: TObject);
var
  C: TCanvas;
  W, H, Ch, GX, GY, CellW, CellH, LeftX, TopY, I, YCursor: Integer;
  ValB: Byte;
  Fx: TDmxPatchedFixture;
begin
  C := FPaintDmx.Canvas;
  W := FPaintDmx.Width;
  H := FPaintDmx.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  LeftX := 20;
  TopY := 36;
  CellW := 14;
  CellH := 15;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(LeftX, 10, 'DMX512 Universe #1 Live Channel Monitor (32x16 = 512 Channels):');

  for Ch := 1 to 512 do
  begin
    GX := (Ch - 1) mod 32;
    GY := (Ch - 1) div 32;
    ValB := FPatcher.GetDmxChannelByte(Ch);
    C.Brush.Style := bsSolid;
    if Ch <= 128 then
      C.Brush.Color := RGBToColor(32 + ValB div 2, 72 + ValB div 2, 140 + ValB div 3)
    else
      C.Brush.Color := RGBToColor(48 + ValB div 2, 34 + ValB div 3, 98 + ValB div 2);
    C.FillRect(LeftX + GX * CellW, TopY + GY * CellH,
               LeftX + (GX + 1) * CellW - 1, TopY + (GY + 1) * CellH - 1);
  end;

  YCursor := TopY + 16 * CellH + 22;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(LeftX, YCursor, 'Patched 16-Channel Moving-Head Spot Fixtures (U1.001..128):');
  Inc(YCursor, 24);

  C.Font.Style := [];
  for I := 0 to 7 do
  begin
    if YCursor > H - 22 then Break;
    Fx := FPatcher.GetFixture(I);
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBToColor(
      Round(Fx.ColorRgb.X * 245),
      Round(Fx.ColorRgb.Y * 245),
      Round(Fx.ColorRgb.Z * 245));
    C.FillRect(LeftX, YCursor + 3, LeftX + 22, YCursor + 17);

    C.Brush.Style := bsClear;
    C.Font.Color := RGBToColor(220, 228, 240);
    C.TextOut(LeftX + 30, YCursor, Format(
      '%s [U1.%03d..%03d] | Pan %5.1f deg | Tilt %.0f deg | Dim %3d',
      [Fx.FixtureLabel, Fx.StartChannel1Based,
       Fx.StartChannel1Based + Fx.ChannelFootprint - 1,
       Fx.PanDeg, Fx.TiltDeg, Fx.DimmerByte]));
    Inc(YCursor, 24);
  end;
end;

procedure TDmxLightingConsoleForm.BtnNeonCueClick(Sender: TObject);
begin
  FPatcher.ActiveCue := dscpCyberpunkNeonFan;
  RebuildDmxTruss;
  RefreshView;
end;

procedure TDmxLightingConsoleForm.BtnGoldCueClick(Sender: TObject);
begin
  FPatcher.ActiveCue := dscpGoldenEncoreCrossBeam;
  RebuildDmxTruss;
  RefreshView;
end;

procedure TDmxLightingConsoleForm.BtnEmeraldCueClick(Sender: TObject);
begin
  FPatcher.ActiveCue := dscpEmeraldLaserMatrix;
  RebuildDmxTruss;
  RefreshView;
end;

procedure TDmxLightingConsoleForm.BtnToggleProtocolClick(Sender: TObject);
begin
  if FPatcher.Protocol = dpkSacnE131Multicast then
    FPatcher.Protocol := dpkArtNet4Broadcast
  else
    FPatcher.Protocol := dpkSacnE131Multicast;
  RebuildDmxTruss;
  RefreshView;
end;

procedure TDmxLightingConsoleForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

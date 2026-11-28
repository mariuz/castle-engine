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

{ Unreal Engine 5.5-style Remote Control Web Preset Studio featuring an
  interactive Virtual Production Tablet Fader & RGB Color-Wheel Deck
  (click/drag sliders directly!) and an Exposed RTTI Property & HTTP REST
  Endpoint Inspector (Phase 400 — 120 UE Studios / 43 MCP — Horizon 13 Finale). }
unit FormRemoteControl;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleUtils, CastleVectors, CastleTransform,
  CastleRemoteControl, ToolRemoteControl;

type
  TRemoteControlModifiedCallback = procedure(const UndoComment: String) of object;
  TRemoteControlRefreshCallback = procedure of object;

  TRemoteControlForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TRemoteControlModifiedCallback;
    FOnRefresh: TRemoteControlRefreshCallback;

    FActivePreset: TCastleRemoteControlPreset;
    FLastRestPreviewJson: String;

    FLblStatus: TLabel;
    FPaintWebDeck: TPaintBox;
    FPaintRestInspector: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RefreshFromScene;
    procedure NotifyChanged(const AComment: String);

    procedure PaintVirtualProductionWebDeck(Sender: TObject);
    procedure PaintExposedRestInspector(Sender: TObject);
    procedure WebDeckMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);

    procedure BtnSpawnIcvfxClick(Sender: TObject);
    procedure BtnSpawnArchVizClick(Sender: TObject);
    procedure BtnBoostSunClampedClick(Sender: TObject);
    procedure BtnToggleLockFirstClick(Sender: TObject);
    procedure BtnResetDefaultsClick(Sender: TObject);
    procedure BtnSimulatePutRestClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TRemoteControlModifiedCallback;
      const AOnRefresh: TRemoteControlRefreshCallback);
  end;

implementation

constructor TRemoteControlForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TRemoteControlModifiedCallback;
  const AOnRefresh: TRemoteControlRefreshCallback);
begin
  inherited CreateNew(AOwner);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FOnRefresh := AOnRefresh;
  FLastRestPreviewJson := '{"status":"Ready on :30010"}';

  Caption := 'Remote Control Web Preset Studio (URemoteControlPreset — 120 UE Studios / 43 MCP)';
  Position := poScreenCenter;
  Width := 1340;
  Height := 760;

  BuildUi;
  FActivePreset := TRemoteControlHelper.FindFirstRemoteControlPreset(FDesignRoot);
  RefreshFromScene;
end;

procedure TRemoteControlForm.BuildUi;
var
  PnlTop, PnlToolbar, PnlBottom, PnlRight: TPanel;
  BtnIcvfx, BtnArch, BtnBoost, BtnLock, BtnReset, BtnRest, BtnCopy, BtnClose: TButton;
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
    Inc(XPos, AWidth + 6);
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
  FLblStatus.Caption := 'Remote Control Web Preset Studio Ready.';

  XPos := 8;
  BtnIcvfx := MakeToolbarBtn('+ ICVFX LED Stage', 152, @BtnSpawnIcvfxClick);
  BtnArch := MakeToolbarBtn('+ ArchViz LookDev', 148, @BtnSpawnArchVizClick);
  BtnBoost := MakeToolbarBtn('Push Sun=999 (Clamp!)', 178, @BtnBoostSunClampedClick);
  BtnLock := MakeToolbarBtn('Toggle Padlock #1', 148, @BtnToggleLockFirstClick);
  BtnReset := MakeToolbarBtn('Reset All Defaults', 148, @BtnResetDefaultsClick);
  BtnRest := MakeToolbarBtn('Test PUT /remote', 144, @BtnSimulatePutRestClick);
  BtnCopy := MakeToolbarBtn('Copy Report', 104, @BtnCopyReportClick);
  BtnClose := MakeToolbarBtn('Close', 68, nil);
  BtnClose.ModalResult := mrOk;
  if (BtnIcvfx <> nil) and (BtnArch <> nil) and (BtnBoost <> nil) and
     (BtnLock <> nil) and (BtnReset <> nil) and (BtnRest <> nil) and
     (BtnCopy <> nil) then ;

  PnlBottom := TPanel.Create(Self);
  PnlBottom.Parent := Self;
  PnlBottom.Align := alBottom;
  PnlBottom.Height := 128;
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
  PnlRight.Width := 608;
  PnlRight.BevelOuter := bvNone;

  FPaintRestInspector := TPaintBox.Create(Self);
  FPaintRestInspector.Parent := PnlRight;
  FPaintRestInspector.Align := alClient;
  FPaintRestInspector.OnPaint := @PaintExposedRestInspector;

  FPaintWebDeck := TPaintBox.Create(Self);
  FPaintWebDeck.Parent := Self;
  FPaintWebDeck.Align := alClient;
  FPaintWebDeck.OnPaint := @PaintVirtualProductionWebDeck;
  FPaintWebDeck.OnMouseDown := @WebDeckMouseDown;
end;

procedure TRemoteControlForm.NotifyChanged(const AComment: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AComment);
  if Assigned(FOnRefresh) then
    FOnRefresh;
  RefreshFromScene;
end;

procedure TRemoteControlForm.RefreshFromScene;
begin
  if FActivePreset = nil then
    FActivePreset := TRemoteControlHelper.FindFirstRemoteControlPreset(FDesignRoot);

  if FActivePreset <> nil then
    FLblStatus.Caption := Format(
      'Web Control Surface: http://127.0.0.1:%d/remote/preset/%s  |  Exposed: %d  |  Groups: %d  |  Modified: %d  |  Locked: %d',
      [FActivePreset.WebAppPort,
       FActivePreset.PresetSlug,
       FActivePreset.ExposedFieldCount,
       FActivePreset.DistinctGroupCount,
       FActivePreset.ModifiedFieldCount,
       FActivePreset.LockedFieldCount])
  else
    FLblStatus.Caption := 'No TCastleRemoteControlPreset in scene — click "+ ICVFX LED Stage" to build a virtual-production control deck.';

  FMemoReport.Lines.Text := TRemoteControlHelper.GenerateMarkdownReport(
    FDesignRoot, FActivePreset);

  FPaintWebDeck.Invalidate;
  FPaintRestInspector.Invalidate;
end;

procedure TRemoteControlForm.WebDeckMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  RowIdx, BarX1, BarX2: Integer;
  T, NewVal: Single;
  F: TRemoteControlExposedField;
begin
  if (FActivePreset = nil) or (Button <> mbLeft) then Exit;
  RowIdx := (Y - 46) div 76;
  if (RowIdx < 0) or (RowIdx >= FActivePreset.ExposedFieldCount) then Exit;

  F := FActivePreset.Fields[RowIdx];
  if F.WidgetKind = rcwFloatSlider then
  begin
    BarX1 := 26;
    BarX2 := Max(180, FPaintWebDeck.Width - 170);
    if (X >= BarX1) and (X <= BarX2) then
    begin
      T := EnsureRange((X - BarX1) / Max(1, BarX2 - BarX1), 0.0, 1.0);
      NewVal := F.MinScalar + (F.MaxScalar - F.MinScalar) * T;
      if FActivePreset.SetRemoteScalarValue(F.ExposedId, NewVal, FDesignRoot) then
        NotifyChanged('Adjust Remote Control Fader ' + F.ExposedId);
    end;
  end else
  if F.WidgetKind = rcwBooleanToggle then
  begin
    if FActivePreset.SetRemoteBoolValue(F.ExposedId, not F.CurrentBool, FDesignRoot) then
      NotifyChanged('Toggle Remote Control Switch ' + F.ExposedId);
  end;
end;

procedure TRemoteControlForm.PaintVirtualProductionWebDeck(Sender: TObject);
var
  C: TCanvas;
  W, H, I, CardY, BarX1, BarX2, FillW, KnobX: Integer;
  F: TRemoteControlExposedField;
  Frac01: Single;
begin
  C := FPaintWebDeck.Canvas;
  W := Max(360, FPaintWebDeck.Width);
  H := Max(320, FPaintWebDeck.Height);

  C.Brush.Color := RGBToColor(17, 20, 27);
  C.FillRect(0, 0, W, H);

  C.Brush.Color := RGBToColor(28, 34, 46);
  C.FillRect(0, 0, W, 30);
  C.Brush.Color := RGBToColor(68, 226, 126);
  C.Ellipse(12, 9, 24, 21);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(132, 216, 255);
  if FActivePreset <> nil then
    C.TextOut(30, 7, Format('LIVE WEB TABLET DECK (:30010/%s)  —  Click Any Fader to Scrub',
      [FActivePreset.PresetSlug]))
  else
    C.TextOut(30, 7, 'Virtual Production Web Control Surface');
  C.Font.Style := [];

  if FActivePreset = nil then Exit;

  BarX1 := 26;
  BarX2 := W - 168;

  for I := 0 to FActivePreset.ExposedFieldCount - 1 do
  begin
    F := FActivePreset.Fields[I];
    CardY := 42 + I * 76;
    if CardY + 70 > H - 28 then Break;

    { Fader Card }
    C.Brush.Style := bsSolid;
    if F.IsReadOnlyLocked then
      C.Brush.Color := RGBToColor(38, 30, 34)
    else
      C.Brush.Color := RGBToColor(25, 30, 40);
    C.Pen.Color := RGBToColor(44, 54, 72);
    C.RoundRect(14, CardY, W - 14, CardY + 68, 8, 8);

    { Group Pill + Label + Lock Badge }
    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(118, 204, 255);
    C.TextOut(26, CardY + 8, '[' + F.GroupName + ']  ' + F.DisplayLabel);
    C.Font.Style := [];

    if F.IsReadOnlyLocked then
    begin
      C.Font.Style := [fsBold];
      C.Font.Color := RGBToColor(255, 118, 124);
      C.TextOut(W - 158, CardY + 8, 'LOCKED (Read-Only)');
      C.Font.Style := [];
    end;

    case F.WidgetKind of
      rcwFloatSlider:
        begin
          Frac01 := EnsureRange((F.CurrentScalar - F.MinScalar) /
            Max(0.0001, F.MaxScalar - F.MinScalar), 0.0, 1.0);
          C.Brush.Style := bsSolid;
          C.Brush.Color := RGBToColor(14, 17, 23);
          C.RoundRect(BarX1, CardY + 34, BarX2, CardY + 52, 6, 6);

          FillW := Round(Frac01 * (BarX2 - BarX1));
          if FillW > 4 then
          begin
            if F.IsReadOnlyLocked then
              C.Brush.Color := RGBToColor(156, 78, 86)
            else
              C.Brush.Color := RGBToColor(52, 168, 246);
            C.RoundRect(BarX1, CardY + 34, BarX1 + FillW, CardY + 52, 6, 6);
          end;

          KnobX := BarX1 + FillW;
          C.Brush.Color := RGBToColor(242, 248, 255);
          C.Ellipse(KnobX - 7, CardY + 31, KnobX + 7, CardY + 55);

          C.Brush.Style := bsClear;
          C.Font.Style := [fsBold];
          C.Font.Color := RGBToColor(255, 224, 112);
          C.TextOut(BarX2 + 14, CardY + 34, Format('%.2f', [F.CurrentScalar]));
          C.Font.Style := [];
          C.Font.Color := RGBToColor(142, 162, 192);
          C.TextOut(BarX2 + 66, CardY + 34, Format('[%.0f..%.0f]', [F.MinScalar, F.MaxScalar]));
        end;

      rcwColorWheelRGB:
        begin
          C.Brush.Style := bsSolid;
          C.Brush.Color := RGBToColor(
            EnsureRange(Round(F.CurrentColorRGB.X * 255), 0, 255),
            EnsureRange(Round(F.CurrentColorRGB.Y * 255), 0, 255),
            EnsureRange(Round(F.CurrentColorRGB.Z * 255), 0, 255));
          C.Pen.Color := RGBToColor(220, 230, 245);
          C.RoundRect(BarX1, CardY + 32, BarX1 + 140, CardY + 56, 6, 6);

          C.Brush.Style := bsClear;
          C.Font.Color := RGBToColor(214, 226, 245);
          C.TextOut(BarX1 + 154, CardY + 36, Format('Linear RGB = (%.2f, %.2f, %.2f)',
            [F.CurrentColorRGB.X, F.CurrentColorRGB.Y, F.CurrentColorRGB.Z]));
        end;

      rcwBooleanToggle:
        begin
          C.Brush.Style := bsSolid;
          if F.CurrentBool then
            C.Brush.Color := RGBToColor(46, 178, 102)
          else
            C.Brush.Color := RGBToColor(68, 74, 88);
          C.RoundRect(BarX1, CardY + 32, BarX1 + 88, CardY + 56, 12, 12);
          C.Brush.Style := bsClear;
          C.Font.Style := [fsBold];
          C.Font.Color := RGBToColor(245, 250, 255);
          C.TextOut(BarX1 + 22, CardY + 36, IfThen(F.CurrentBool, 'ON', 'OFF'));
          C.Font.Style := [];
        end;
    end;
  end;

  C.Brush.Style := bsClear;
  C.Font.Color := RGBToColor(184, 202, 228);
  C.TextOut(14, H - 22,
    'Safety Rails clamp out-of-range Web/iPad inputs to [Min..Max] before writing live TypInfo RTTI.');
  C.Brush.Style := bsSolid;
end;

procedure TRemoteControlForm.PaintExposedRestInspector(Sender: TObject);
var
  C: TCanvas;
  W, H, I, RowY: Integer;
  F: TRemoteControlExposedField;
  TargetDesc: String;
begin
  C := FPaintRestInspector.Canvas;
  W := Max(360, FPaintRestInspector.Width);
  H := Max(320, FPaintRestInspector.Height);

  C.Brush.Color := RGBToColor(24, 26, 33);
  C.FillRect(0, 0, W, H);

  C.Brush.Color := RGBToColor(34, 38, 48);
  C.FillRect(0, 0, W, 30);
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(255, 214, 112);
  C.TextOut(12, 7, 'Exposed RTTI Property Bindings & HTTP REST Endpoint Matrix');
  C.Font.Style := [];

  if FActivePreset = nil then Exit;

  C.Brush.Color := RGBToColor(29, 33, 43);
  C.FillRect(10, 36, W - 10, 60);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(172, 188, 214);
  C.TextOut(18, 41, 'Exposed ID');
  C.TextOut(224, 41, 'RTTI Target Binding');
  C.TextOut(430, 41, 'Default -> Live');
  C.Font.Style := [];

  for I := 0 to FActivePreset.ExposedFieldCount - 1 do
  begin
    F := FActivePreset.Fields[I];
    RowY := 64 + I * 54;
    if RowY + 50 > H - 94 then Break;

    C.Brush.Style := bsSolid;
    if I mod 2 = 0 then
      C.Brush.Color := RGBToColor(28, 31, 41)
    else
      C.Brush.Color := RGBToColor(24, 27, 36);
    C.FillRect(10, RowY, W - 10, RowY + 50);

    C.Brush.Style := bsClear;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(126, 238, 174);
    C.TextOut(18, RowY + 6, F.ExposedId);
    C.Font.Style := [];

    if F.TargetComponentName <> '' then
      TargetDesc := F.TargetComponentName + '.' + F.TargetPropertyName
    else
      TargetDesc := 'Preset Deck Uniform';
    C.Font.Color := RGBToColor(196, 210, 232);
    C.TextOut(224, RowY + 6, TargetDesc);

    C.Font.Color := RGBToColor(255, 216, 108);
    case F.WidgetKind of
      rcwFloatSlider:
        C.TextOut(430, RowY + 6, Format('%.2f -> %.2f', [F.DefaultScalar, F.CurrentScalar]));
      rcwColorWheelRGB:
        C.TextOut(430, RowY + 6, Format('(%.1f, %.1f, %.1f)',
          [F.CurrentColorRGB.X, F.CurrentColorRGB.Y, F.CurrentColorRGB.Z]));
      rcwBooleanToggle:
        C.TextOut(430, RowY + 6, Format('%s -> %s',
          [IfThen(F.DefaultBool, 'ON', 'OFF'), IfThen(F.CurrentBool, 'ON', 'OFF')]));
    end;

    C.Font.Color := RGBToColor(138, 162, 196);
    C.TextOut(18, RowY + 27, Format('PUT /remote/preset/%s/property/%s',
      [FActivePreset.PresetSlug, F.ExposedId]));
  end;

  { Last HTTP REST Response Card }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(19, 23, 31);
  C.Pen.Color := RGBToColor(68, 128, 188);
  C.RoundRect(10, H - 84, W - 10, H - 10, 8, 8);
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(118, 206, 255);
  C.TextOut(20, H - 76, 'Latest HTTP /remote REST Payload:');
  C.Font.Style := [];
  C.Font.Color := RGBToColor(198, 224, 206);
  C.TextOut(20, H - 52, Copy(FLastRestPreviewJson, 1, 78));
  if Length(FLastRestPreviewJson) > 78 then
    C.TextOut(20, H - 32, Copy(FLastRestPreviewJson, 79, 78));
  C.Brush.Style := bsSolid;
end;

procedure TRemoteControlForm.BtnSpawnIcvfxClick(Sender: TObject);
begin
  FActivePreset := TRemoteControlHelper.SpawnRemoteControlPresetInDesign(
    FDesignRoot, FDesignOwner, rcpVirtualProductionLedStage, Vector3(0, 0, 0));
  NotifyChanged('Spawn ICVFX LED Stage Remote Control Preset');
end;

procedure TRemoteControlForm.BtnSpawnArchVizClick(Sender: TObject);
begin
  FActivePreset := TRemoteControlHelper.SpawnRemoteControlPresetInDesign(
    FDesignRoot, FDesignOwner, rcpArchVizLookDevLighting, Vector3(3, 0, 0));
  NotifyChanged('Spawn ArchViz Look-Dev Remote Control Preset');
end;

procedure TRemoteControlForm.BtnBoostSunClampedClick(Sender: TObject);
begin
  if FActivePreset = nil then Exit;
  { Attempt to set 999.0 lux -> clamped to safety ceiling 10.0! }
  if FActivePreset.SetRemoteScalarValue('KeySun_Intensity', 999.0, FDesignRoot) then
    NotifyChanged('Remote Control Clamp KeySun_Intensity (999 -> 10.0)');
end;

procedure TRemoteControlForm.BtnToggleLockFirstClick(Sender: TObject);
begin
  if (FActivePreset = nil) or (FActivePreset.ExposedFieldCount = 0) then Exit;
  FActivePreset.SetFieldLocked(FActivePreset.Fields[0].ExposedId,
    not FActivePreset.Fields[0].IsReadOnlyLocked);
  NotifyChanged('Toggle Remote Control Padlock');
end;

procedure TRemoteControlForm.BtnResetDefaultsClick(Sender: TObject);
begin
  if FActivePreset = nil then Exit;
  FActivePreset.ResetAllToDefaults(FDesignRoot);
  NotifyChanged('Reset All Remote Control Faders to Defaults');
end;

procedure TRemoteControlForm.BtnSimulatePutRestClick(Sender: TObject);
begin
  if FActivePreset = nil then Exit;
  FLastRestPreviewJson := FActivePreset.HandleRemoteHttpJson(
    'PUT',
    '/remote/preset/' + FActivePreset.PresetSlug + '/property/CineCam_FocalLengthMm',
    '{"PropertyValue": 85.0}',
    FDesignRoot);
  NotifyChanged('Execute PUT /remote/preset/.../CineCam_FocalLengthMm = 85mm');
end;

procedure TRemoteControlForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
  FLblStatus.Caption := 'Copied Remote Control Web Preset Report to Clipboard.';
end;

end.

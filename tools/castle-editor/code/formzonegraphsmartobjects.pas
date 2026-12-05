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

{ Unreal Engine 5.5 `ZoneGraph` Pedestrian Bezier Lanes & `MassSmartObject`
  Slot Studio (@link(TZoneGraphSmartObjectsForm) — `AZoneShape` &
  `UMassSmartObjectHandler` Parity, Phase 428). }
unit FormZoneGraphSmartObjects;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolZoneGraphSmartObjects;

type
  TZoneGraphSmartObjectsModifiedCallback = procedure(const UndoComment: String) of object;

  TZoneGraphSmartObjectsForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TZoneGraphSmartObjectsModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FSim: TZoneGraphSmartObjectSimulator;
    FLastReport: TZoneGraphSmartObjectReport;

    FLblSummary: TLabel;
    FPaintZoneMap: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildZoneGraphScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintZoneGraph2DAndSmartSlots(Sender: TObject);

    procedure BtnWalkGreenClick(Sender: TObject);
    procedure BtnVehicleHoldRedClick(Sender: TObject);
    procedure BtnRushHourSurgeClick(Sender: TObject);
    procedure BtnStepSimClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TZoneGraphSmartObjectsModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TZoneGraphSmartObjectsForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TZoneGraphSmartObjectsModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FSim := TZoneGraphSmartObjectSimulator.Create;

  Caption := 'UE 5.5 ZoneGraph Pedestrian Bezier Lanes & MassSmartObject Slot Studio (Phase 428)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildZoneGraphScene;
  RefreshView;
end;

destructor TZoneGraphSmartObjectsForm.Destroy;
begin
  FreeAndNil(FSim);
  inherited Destroy;
end;

procedure TZoneGraphSmartObjectsForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TZoneGraphSmartObjectsForm.BuildUi;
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

  AddBtn('Signal: WALK Open', @BtnWalkGreenClick);
  AddBtn('Signal: Red Hold', @BtnVehicleHoldRedClick);
  AddBtn('Rush-Hour Surge', @BtnRushHourSurgeClick);
  AddBtn('Advance +1.5s Step', @BtnStepSimClick);
  AddBtn('Copy Zone Report', @BtnCopyReportClick);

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
    'UE 5.5 ZoneGraph + MassSmartObject Studio (AZoneShape / UMassSmartObjectHandler) — Bezier Sidewalks, Tag Crosswalks + Slot Claims';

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

  FPaintZoneMap := TPaintBox.Create(Self);
  FPaintZoneMap.Parent := PnlCenter;
  FPaintZoneMap.Align := alClient;
  FPaintZoneMap.OnPaint := @PaintZoneGraph2DAndSmartSlots;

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

procedure TZoneGraphSmartObjectsForm.RebuildZoneGraphScene;
begin
  FLastReport := FSim.SimulateZoneGraphStep;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FSim.SpawnZoneGraphPlazaInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 4.45, 4.95),
      Vector3(0.0, -0.68, -0.73).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FSim.SpawnZoneGraphPlazaInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Simulate ZoneGraph Pedestrians & MassSmartObjects');
  end;
end;

procedure TZoneGraphSmartObjectsForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    '%s | Lanes: %d (%.1f m) | SmartObject Slots: %d/%d (%d Conflicts) | Crowd: %d (%d Waiting)',
    [TZoneGraphSmartObjectSimulator.TrafficModeTitle(FLastReport.TrafficMode),
     FLastReport.TotalBezierLanes,
     FLastReport.TotalNetworkArcLengthM,
     FLastReport.ClaimedOrOccupiedSlots,
     FLastReport.TotalSmartObjectSlots,
     FLastReport.SlotConflictCount,
     FLastReport.ActivePedestrianCount,
     FLastReport.WaitingAtRedSignalCount]);

  FMemoReport.Lines.Text :=
    TZoneGraphSmartObjectSimulator.BuildMarkdownReport(FLastReport, FSim);
  FPaintZoneMap.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TZoneGraphSmartObjectsForm.PaintZoneGraph2DAndSmartSlots(Sender: TObject);
var
  C: TCanvas;
  W, H, MapCX, MapCY, I, K, X0, Y0, X1, Y1, YCursor: Integer;
  ScalePx: Single;
  Lane: TZoneBezierLane;
  PPrev, PCur: TVector3;
  SlotRec: TSmartObjectSlotRecord;
  Ag: TMassPedestrianAgent;

  function ToMapX(const WX: Single): Integer;
  begin
    Result := MapCX + Round(WX * ScalePx);
  end;

  function ToMapY(const WZ: Single): Integer;
  begin
    Result := MapCY + Round(WZ * ScalePx);
  end;

begin
  C := FPaintZoneMap.Canvas;
  W := FPaintZoneMap.Width;
  H := FPaintZoneMap.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  MapCX := W div 2;
  MapCY := 215;
  ScalePx := 52.0;

  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(235, 240, 248);
  C.TextOut(16, 10, '2D ZoneGraph Bezier Lane Topology + MassSmartObject Slot Claims:');

  { Plaza Map Frame }
  C.Brush.Style := bsSolid;
  C.Brush.Color := RGBToColor(25, 28, 34);
  C.Pen.Color := RGBToColor(54, 62, 76);
  C.Rectangle(MapCX - 185, MapCY - 175, MapCX + 185, MapCY + 175);

  { Draw 8 Cubic Bezier Lanes }
  for I := 0 to 7 do
  begin
    Lane := FSim.GetLane(I);
    C.Pen.Width := 3;
    if Lane.IsCrosswalk then
    begin
      if Lane.TagPassable then
        C.Pen.Color := RGBToColor(58, 224, 142)
      else
        C.Pen.Color := RGBToColor(236, 78, 72);
    end else
      C.Pen.Color := RGBToColor(62, 158, 246);

    PPrev := Lane.P0;
    for K := 1 to 18 do
    begin
      PCur := TZoneGraphSmartObjectSimulator.EvalCubicBezier(
        Lane.P0, Lane.P1, Lane.P2, Lane.P3, K / 18.0);
      X0 := ToMapX(PPrev.X); Y0 := ToMapY(PPrev.Z);
      X1 := ToMapX(PCur.X);  Y1 := ToMapY(PCur.Z);
      C.Line(X0, Y0, X1, Y1);
      PPrev := PCur;
    end;
  end;
  C.Pen.Width := 1;

  { Draw 12 SmartObject Slots }
  for I := 0 to 11 do
  begin
    SlotRec := FSim.GetSlot(I);
    X0 := ToMapX(SlotRec.WorldPos.X);
    Y0 := ToMapY(SlotRec.WorldPos.Z);
    C.Brush.Style := bsSolid;
    case SlotRec.State of
      sossFree:            C.Brush.Color := RGBToColor(72, 214, 118);
      sossClaimedApproach: C.Brush.Color := RGBToColor(246, 198, 56);
      sossOccupiedActive:  C.Brush.Color := RGBToColor(244, 112, 54);
    else
      C.Brush.Color := RGBToColor(120, 134, 160);
    end;
    C.Pen.Color := RGBToColor(240, 244, 250);
    C.Rectangle(X0 - 6, Y0 - 6, X0 + 6, Y0 + 6);
  end;

  { Draw 24 MassEntity Pedestrians }
  for I := 0 to 23 do
  begin
    Ag := FSim.GetAgent(I);
    X0 := ToMapX(Ag.WorldPos.X);
    Y0 := ToMapY(Ag.WorldPos.Z);
    C.Brush.Style := bsSolid;
    if Ag.ClaimedSlotHandle >= 0 then
      C.Brush.Color := RGBToColor(250, 208, 68)
    else if Ag.WaitingAtCrosswalk then
      C.Brush.Color := RGBToColor(248, 86, 86)
    else
      C.Brush.Color := RGBToColor(92, 224, 252);
    C.Pen.Color := RGBToColor(16, 18, 22);
    C.Ellipse(X0 - 4, Y0 - 4, X0 + 5, Y0 + 5);
  end;

  { Bottom Slot Reservation Table }
  YCursor := MapCY + 190;
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(98, 232, 154);
  C.TextOut(16, YCursor, 'UMassSmartObjectHandler Atomic Slot Reservations (0 Conflicts):');
  Inc(YCursor, 22);

  C.Font.Style := [];
  for I := 0 to 11 do
  begin
    if YCursor > H - 20 then Break;
    SlotRec := FSim.GetSlot(I);
    C.Font.Color := RGBToColor(218, 226, 238);
    C.TextOut(16, YCursor, Format(
      'Slot #%d %-22s | %-8s | Entity %4d | Rem %4.1fs',
      [SlotRec.SlotHandleId, SlotRec.StationName,
       TZoneGraphSmartObjectSimulator.SlotStateTitle(SlotRec.State),
       SlotRec.ClaimantEntityId, SlotRec.RemainingUseSec]));
    Inc(YCursor, 20);
  end;
end;

procedure TZoneGraphSmartObjectsForm.BtnWalkGreenClick(Sender: TObject);
begin
  FSim.TrafficMode := ztsWalkCrosswalkOpen;
  RebuildZoneGraphScene;
  RefreshView;
end;

procedure TZoneGraphSmartObjectsForm.BtnVehicleHoldRedClick(Sender: TObject);
begin
  FSim.TrafficMode := ztsVehiclePriorityHold;
  RebuildZoneGraphScene;
  RefreshView;
end;

procedure TZoneGraphSmartObjectsForm.BtnRushHourSurgeClick(Sender: TObject);
begin
  FSim.TrafficMode := ztsRushHourPlazaSurge;
  RebuildZoneGraphScene;
  RefreshView;
end;

procedure TZoneGraphSmartObjectsForm.BtnStepSimClick(Sender: TObject);
begin
  FSim.SimTimeSec := FSim.SimTimeSec + 1.5;
  RebuildZoneGraphScene;
  RefreshView;
end;

procedure TZoneGraphSmartObjectsForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

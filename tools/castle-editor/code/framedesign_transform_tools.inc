{%MainUnit framedesign.pas}
{
  Copyright 2018-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ 3D Transform Alignment, Parametric Curves/Surfaces & Spatial Deformers. }
procedure TDesignFrame.ViewportSnapToGrid;
var
  SavedSnap: Single;
begin
  if TransformManipulate = nil then Exit;
  SavedSnap := TransformManipulate.TranslateSnap;
  if SavedSnap <= 0 then
    TransformManipulate.TranslateSnap := 1.0;
  try
    TransformManipulate.SnapSelectedToGrid;
    TransformManipulate.SnapSelectedRotationAndScaleToGrid;
  finally
    TransformManipulate.TranslateSnap := SavedSnap;
  end;
end;

procedure TDesignFrame.ButtonSnapToGridClick(Sender: TObject);
begin
  ViewportSnapToGrid;
end;

procedure TDesignFrame.ViewportProjectAlongView(const AlignToNormal: Boolean);
var
  V: TCastleViewport;
  CamPos, CamDir, CamUp: TVector3;
begin
  V := CurrentViewport;
  if (V = nil) or (V.InternalCamera = nil) or (TransformManipulate = nil) then Exit;
  V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
  TransformManipulate.ProjectSelectedAlongDirection(CamDir, AlignToNormal);
end;

procedure TDesignFrame.ButtonProjectAlongViewClick(Sender: TObject);
begin
  ViewportProjectAlongView(
    (ssShift in GetKeyShiftState) or (ssAlt in GetKeyShiftState));
end;

procedure TDesignFrame.ViewportAlignTransformToView;
var
  V: TCastleViewport;
  T: TCastleTransform;
  CamPos, CamDir, CamUp: TVector3;
begin
  V := CurrentViewport;
  T := CurrentTransform;
  if (V = nil) or (V.InternalCamera = nil) or (T = nil) then Exit;

  V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
  T.SetWorldView(CamPos, CamDir, CamUp);
  ModifiedOutsideObjectInspector('Move Transform To View: ' + T.Name, ucHigh);
end;

procedure TDesignFrame.ButtonMoveTransformToViewClick(Sender: TObject);
begin
  ViewportAlignTransformToView;
end;

procedure TDesignFrame.AlignSelectionToAxis(const Axis: T3DAxis);
begin
  if TransformManipulate <> nil then
    TransformManipulate.AlignSelected(Axis, atPrimary);
end;

procedure TDesignFrame.DistributeSelectionAlongAxis(const Axis: T3DAxis);
begin
  if TransformManipulate <> nil then
    TransformManipulate.DistributeSelected(Axis);
end;

procedure TDesignFrame.DistributeSelectionGapsAlongAxis(const Axis: T3DAxis);
begin
  if TransformManipulate <> nil then
    TransformManipulate.DistributeSelectedGaps(Axis);
end;

procedure TDesignFrame.ButtonAlignAxisClick(Sender: TObject);
var
  Axis: T3DAxis;
  ShiftState: TShiftState;
begin
  if (Sender is TComponent) and (TransformManipulate <> nil) then
  begin
    Axis := TComponent(Sender).Tag;
    ShiftState := GetKeyShiftState;
    if ssCtrl in ShiftState then
      TransformManipulate.AlignSelectedBounds(Axis, false)
    else if ssAlt in ShiftState then
      TransformManipulate.AlignSelectedBounds(Axis, true)
    else if ssShift in ShiftState then
      TransformManipulate.AlignSelected(Axis, atCenter)
    else
      AlignSelectionToAxis(Axis);
  end;
end;

procedure TDesignFrame.ButtonDistributeAxisClick(Sender: TObject);
begin
  if Sender is TComponent then
  begin
    if ssShift in GetKeyShiftState then
      DistributeSelectionGapsAlongAxis(TComponent(Sender).Tag)
    else
      DistributeSelectionAlongAxis(TComponent(Sender).Tag);
  end;
end;

procedure TDesignFrame.StackSelectionAlongAxis(const Axis: T3DAxis);
begin
  if TransformManipulate <> nil then
    TransformManipulate.StackSelected(Axis, 0);
end;

procedure TDesignFrame.ButtonStackAxisClick(Sender: TObject);
begin
  if Sender is TComponent then
    StackSelectionAlongAxis(TComponent(Sender).Tag);
end;

procedure TDesignFrame.MirrorSelectionAlongAxis(const Axis: T3DAxis);
begin
  if TransformManipulate <> nil then
    TransformManipulate.MirrorSelected(Axis);
end;

procedure TDesignFrame.ButtonMirrorAxisClick(Sender: TObject);
begin
  if Sender is TComponent then
    MirrorSelectionAlongAxis(TComponent(Sender).Tag);
end;

procedure TDesignFrame.RotateSelection90Y;
begin
  if TransformManipulate <> nil then
    TransformManipulate.RotateSelected90(1, true);
end;

procedure TDesignFrame.ButtonRotate90YClick(Sender: TObject);
begin
  RotateSelection90Y;
end;

procedure TDesignFrame.RandomizeSelectionTransform;
begin
  if TransformManipulate <> nil then
    TransformManipulate.RandomizeSelected(Pi, 0.85, 1.15, 0);
end;

procedure TDesignFrame.ButtonRandomizeTransformClick(Sender: TObject);
begin
  RandomizeSelectionTransform;
end;

procedure TDesignFrame.SwapSelectedTransforms;
begin
  if TransformManipulate <> nil then
    TransformManipulate.SwapSelectedPositions;
end;

procedure TDesignFrame.ButtonSwapPositionsClick(Sender: TObject);
begin
  SwapSelectedTransforms;
end;

procedure TDesignFrame.MatchSelectedTransformSize(const Axis: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.MatchSelectedSize(Axis);
end;

procedure TDesignFrame.ButtonMatchSizeClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    MatchSelectedTransformSize(1) // Match Y height only when Shift-clicked
  else
    MatchSelectedTransformSize(-1); // Match all X, Y, Z dimensions
end;

procedure TDesignFrame.MatchSelectedTransformRotation(
  const IncludePosition, IncludeScale: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.MatchSelectedTransform(IncludePosition, true, IncludeScale);
end;

procedure TDesignFrame.ButtonMatchRotationClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    MatchSelectedTransformRotation(true, true)
  else if ssShift in ShiftState then
    MatchSelectedTransformRotation(true, false)
  else
    MatchSelectedTransformRotation(false, false);
end;

procedure TDesignFrame.ArrangeSelectionInCircle(const Radius, TotalAngleDeg: Single;
  const OrientToCenter: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCircle(Radius, TotalAngleDeg, OrientToCenter);
end;

procedure TDesignFrame.ShowArrangeInCircleDialog;
var
  Dialog: TForm;
  LblRadius, LblAngle: TLabel;
  SpinRadius, SpinAngle: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos, CurPos: TVector3;
  DefaultRadius, SumDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a circle (Alt+Shift+C).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  SumDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
  begin
    CurPos := TransformManipulate.Selected[I].WorldTranslation;
    SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
  end;
  DefaultRadius := SumDist / Count;
  if DefaultRadius < 0.05 then
    DefaultRadius := 5.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in Circle (Alt+Shift+C)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 370;
    Dialog.Height := 185;
    Dialog.BorderStyle := bsDialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Circle Radius (0 = auto):';
    LblRadius.Left := 16;
    LblRadius.Top := 18;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := 0.0;
    SpinRadius.MaxValue := 100000;
    SpinRadius.Value := DefaultRadius;
    SpinRadius.Left := 200;
    SpinRadius.Top := 14;
    SpinRadius.Width := 140;
    SpinRadius.Parent := Dialog;

    LblAngle := TLabel.Create(Dialog);
    LblAngle.Caption := 'Total Arc Angle (deg):';
    LblAngle.Left := 16;
    LblAngle.Top := 54;
    LblAngle.Parent := Dialog;

    SpinAngle := TFloatSpinEdit.Create(Dialog);
    SpinAngle.DecimalPlaces := 1;
    SpinAngle.Increment := 15.0;
    SpinAngle.MinValue := -360.0;
    SpinAngle.MaxValue := 360.0;
    SpinAngle.Value := 360.0;
    SpinAngle.Left := 200;
    SpinAngle.Top := 50;
    SpinAngle.Width := 140;
    SpinAngle.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms toward circle center';
    CheckOrient.Checked := true;
    CheckOrient.Left := 16;
    CheckOrient.Top := 90;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Circle';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInCircle(
        SpinRadius.Value,
        SpinAngle.Value,
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeCircleClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ShowArrangeInCircleDialog
  else
    ArrangeSelectionInCircle(0, 360.0, true);
end;

procedure TDesignFrame.ArrangeSelectionInGrid(const ColumnsX, RowsZ: Integer;
  const Spacing: TVector3; const CenterGrid: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInGrid(ColumnsX, RowsZ, Spacing, CenterGrid);
end;

procedure TDesignFrame.ShowArrangeInGridDialog;
var
  Dialog: TForm;
  LblColsX, LblRowsZ, LblSpacingX, LblSpacingY, LblSpacingZ: TLabel;
  SpinColsX, SpinRowsZ: TSpinEdit;
  SpinSpacingX, SpinSpacingY, SpinSpacingZ: TFloatSpinEdit;
  CheckCenter: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  I, A, Count, DefCols: Integer;
  BBox: TBox3D;
  MaxExtent, DefSpacing: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a grid (Alt+Shift+G).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  DefCols := Max(1, Ceil(Sqrt(Count)));
  MaxExtent := TVector3.Zero;
  for I := 0 to Count - 1 do
  begin
    BBox := TransformManipulate.Selected[I].WorldBoundingBox;
    if not BBox.IsEmpty then
      for A := 0 to 2 do
        if BBox.Size[A] > MaxExtent[A] then
          MaxExtent.Data[A] := BBox.Size[A];
  end;
  for A := 0 to 2 do
    if MaxExtent[A] > 1e-4 then
      DefSpacing.Data[A] := MaxExtent[A] * 1.25
    else
      DefSpacing.Data[A] := 2.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 2D / 3D Grid (Alt+Shift+G)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 380;
    Dialog.Height := 285;
    Dialog.BorderStyle := bsDialog;

    LblColsX := TLabel.Create(Dialog);
    LblColsX.Caption := 'Columns X (0 = auto):';
    LblColsX.Left := 16;
    LblColsX.Top := 18;
    LblColsX.Parent := Dialog;

    SpinColsX := TSpinEdit.Create(Dialog);
    SpinColsX.MinValue := 0;
    SpinColsX.MaxValue := 1000;
    SpinColsX.Value := DefCols;
    SpinColsX.Left := 210;
    SpinColsX.Top := 14;
    SpinColsX.Width := 140;
    SpinColsX.Parent := Dialog;

    LblRowsZ := TLabel.Create(Dialog);
    LblRowsZ.Caption := 'Rows Z per Layer (0 = auto):';
    LblRowsZ.Left := 16;
    LblRowsZ.Top := 54;
    LblRowsZ.Parent := Dialog;

    SpinRowsZ := TSpinEdit.Create(Dialog);
    SpinRowsZ.MinValue := 0;
    SpinRowsZ.MaxValue := 1000;
    SpinRowsZ.Value := 0;
    SpinRowsZ.Left := 210;
    SpinRowsZ.Top := 50;
    SpinRowsZ.Width := 140;
    SpinRowsZ.Parent := Dialog;

    LblSpacingX := TLabel.Create(Dialog);
    LblSpacingX.Caption := 'Spacing X (0 = auto):';
    LblSpacingX.Left := 16;
    LblSpacingX.Top := 90;
    LblSpacingX.Parent := Dialog;

    SpinSpacingX := TFloatSpinEdit.Create(Dialog);
    SpinSpacingX.DecimalPlaces := 2;
    SpinSpacingX.Increment := 0.5;
    SpinSpacingX.MinValue := 0.0;
    SpinSpacingX.MaxValue := 100000;
    SpinSpacingX.Value := DefSpacing.X;
    SpinSpacingX.Left := 210;
    SpinSpacingX.Top := 86;
    SpinSpacingX.Width := 140;
    SpinSpacingX.Parent := Dialog;

    LblSpacingY := TLabel.Create(Dialog);
    LblSpacingY.Caption := 'Layer Spacing Y (0 = auto):';
    LblSpacingY.Left := 16;
    LblSpacingY.Top := 126;
    LblSpacingY.Parent := Dialog;

    SpinSpacingY := TFloatSpinEdit.Create(Dialog);
    SpinSpacingY.DecimalPlaces := 2;
    SpinSpacingY.Increment := 0.5;
    SpinSpacingY.MinValue := 0.0;
    SpinSpacingY.MaxValue := 100000;
    SpinSpacingY.Value := DefSpacing.Y;
    SpinSpacingY.Left := 210;
    SpinSpacingY.Top := 122;
    SpinSpacingY.Width := 140;
    SpinSpacingY.Parent := Dialog;

    LblSpacingZ := TLabel.Create(Dialog);
    LblSpacingZ.Caption := 'Spacing Z (0 = auto):';
    LblSpacingZ.Left := 16;
    LblSpacingZ.Top := 162;
    LblSpacingZ.Parent := Dialog;

    SpinSpacingZ := TFloatSpinEdit.Create(Dialog);
    SpinSpacingZ.DecimalPlaces := 2;
    SpinSpacingZ.Increment := 0.5;
    SpinSpacingZ.MinValue := 0.0;
    SpinSpacingZ.MaxValue := 100000;
    SpinSpacingZ.Value := DefSpacing.Z;
    SpinSpacingZ.Left := 210;
    SpinSpacingZ.Top := 158;
    SpinSpacingZ.Width := 140;
    SpinSpacingZ.Parent := Dialog;

    CheckCenter := TCheckBox.Create(Dialog);
    CheckCenter.Caption := 'Center grid around selection center';
    CheckCenter.Checked := true;
    CheckCenter.Left := 16;
    CheckCenter.Top := 196;
    CheckCenter.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Grid';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInGrid(
        SpinColsX.Value,
        SpinRowsZ.Value,
        Vector3(SpinSpacingX.Value, SpinSpacingY.Value, SpinSpacingZ.Value),
        CheckCenter.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeGridClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ShowArrangeInGridDialog
  else
    ArrangeSelectionInGrid(0, 0, TVector3.Zero, true);
end;

procedure TDesignFrame.ScaleSelectionPositionsFromPivot(const Factor: TVector3);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ScaleSelectedPositionsFromPivot(Factor);
end;

procedure TDesignFrame.ButtonExpandPositionsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ScaleSelectionPositionsFromPivot(Vector3(1.25, 1.0, 1.25))
  else
    ScaleSelectionPositionsFromPivot(Vector3(1.25, 1.25, 1.25));
end;

procedure TDesignFrame.ButtonContractPositionsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ScaleSelectionPositionsFromPivot(Vector3(0.8, 1.0, 0.8))
  else
    ScaleSelectionPositionsFromPivot(Vector3(0.8, 0.8, 0.8));
end;

procedure TDesignFrame.ResetSelectionTransformAttributes(
  const ResetTrans, ResetRot, ResetScale: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, ResetUICount: Integer;
  UI: TCastleUserInterface;
begin
  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
  begin
    TransformManipulate.ResetSelectedTransform(ResetTrans, ResetRot, ResetScale);
    Exit;
  end;

  if ResetTrans then
  begin
    GetSelected(Selected, SelectedCount, false);
    try
      ResetUICount := 0;
      if Selected <> nil then
        for I := 0 to SelectedCount - 1 do
          if (Selected[I] is TCastleUserInterface) and
             (Selected[I] <> DesignRoot) and
             (not IsComponentLocked(Selected[I])) then
          begin
            UI := TCastleUserInterface(Selected[I]);
            if not TVector2.Equals(UI.Translation, TVector2.Zero) then
            begin
              UI.Translation := TVector2.Zero;
              Inc(ResetUICount);
            end;
          end;
      if ResetUICount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Reset translation on %d UI control(s)', [ResetUICount]), ucHigh);
    finally
      FreeAndNil(Selected);
    end;
  end;
end;

procedure TDesignFrame.ButtonResetTransformClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    ResetSelectionTransformAttributes(false, true, false)
  else if ssShift in ShiftState then
    ResetSelectionTransformAttributes(false, true, true)
  else
    ResetSelectionTransformAttributes(true, true, true);
end;

procedure TDesignFrame.ArrangeSelectionBetweenEndpoints(const OrientAlongLine: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedBetweenEndpoints(OrientAlongLine);
end;

procedure TDesignFrame.ShowArrangeAlongLineDialog;
var
  Dialog: TForm;
  LblStart, LblEnd: TLabel;
  SpinStartX, SpinStartY, SpinStartZ, SpinEndX, SpinEndY, SpinEndZ: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Count: Integer;
  StartPos, EndPos: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange along a line (Alt+Shift+L).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  StartPos := TransformManipulate.Selected[0].WorldTranslation;
  EndPos := TransformManipulate.Selected[Count - 1].WorldTranslation;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection Along 3D Line (Alt+Shift+L)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 420;
    Dialog.Height := 190;
    Dialog.BorderStyle := bsDialog;

    LblStart := TLabel.Create(Dialog);
    LblStart.Caption := 'Start World Pos (X, Y, Z):';
    LblStart.Left := 16;
    LblStart.Top := 18;
    LblStart.Parent := Dialog;

    SpinStartX := TFloatSpinEdit.Create(Dialog);
    SpinStartX.DecimalPlaces := 2;
    SpinStartX.Increment := 1.0;
    SpinStartX.MinValue := -100000;
    SpinStartX.MaxValue := 100000;
    SpinStartX.Value := StartPos.X;
    SpinStartX.Left := 175;
    SpinStartX.Top := 14;
    SpinStartX.Width := 72;
    SpinStartX.Parent := Dialog;

    SpinStartY := TFloatSpinEdit.Create(Dialog);
    SpinStartY.DecimalPlaces := 2;
    SpinStartY.Increment := 1.0;
    SpinStartY.MinValue := -100000;
    SpinStartY.MaxValue := 100000;
    SpinStartY.Value := StartPos.Y;
    SpinStartY.Left := 252;
    SpinStartY.Top := 14;
    SpinStartY.Width := 72;
    SpinStartY.Parent := Dialog;

    SpinStartZ := TFloatSpinEdit.Create(Dialog);
    SpinStartZ.DecimalPlaces := 2;
    SpinStartZ.Increment := 1.0;
    SpinStartZ.MinValue := -100000;
    SpinStartZ.MaxValue := 100000;
    SpinStartZ.Value := StartPos.Z;
    SpinStartZ.Left := 329;
    SpinStartZ.Top := 14;
    SpinStartZ.Width := 72;
    SpinStartZ.Parent := Dialog;

    LblEnd := TLabel.Create(Dialog);
    LblEnd.Caption := 'End World Pos (X, Y, Z):';
    LblEnd.Left := 16;
    LblEnd.Top := 54;
    LblEnd.Parent := Dialog;

    SpinEndX := TFloatSpinEdit.Create(Dialog);
    SpinEndX.DecimalPlaces := 2;
    SpinEndX.Increment := 1.0;
    SpinEndX.MinValue := -100000;
    SpinEndX.MaxValue := 100000;
    SpinEndX.Value := EndPos.X;
    SpinEndX.Left := 175;
    SpinEndX.Top := 50;
    SpinEndX.Width := 72;
    SpinEndX.Parent := Dialog;

    SpinEndY := TFloatSpinEdit.Create(Dialog);
    SpinEndY.DecimalPlaces := 2;
    SpinEndY.Increment := 1.0;
    SpinEndY.MinValue := -100000;
    SpinEndY.MaxValue := 100000;
    SpinEndY.Value := EndPos.Y;
    SpinEndY.Left := 252;
    SpinEndY.Top := 50;
    SpinEndY.Width := 72;
    SpinEndY.Parent := Dialog;

    SpinEndZ := TFloatSpinEdit.Create(Dialog);
    SpinEndZ.DecimalPlaces := 2;
    SpinEndZ.Increment := 1.0;
    SpinEndZ.MinValue := -100000;
    SpinEndZ.MaxValue := 100000;
    SpinEndZ.Value := EndPos.Z;
    SpinEndZ.Left := 329;
    SpinEndZ.Top := 50;
    SpinEndZ.Width := 72;
    SpinEndZ.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms forward along line direction';
    CheckOrient.Checked := false;
    CheckOrient.Left := 16;
    CheckOrient.Top := 90;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Line';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      TransformManipulate.ArrangeSelectedAlongLine(
        Vector3(SpinStartX.Value, SpinStartY.Value, SpinStartZ.Value),
        Vector3(SpinEndX.Value, SpinEndY.Value, SpinEndZ.Value),
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeLineClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeAlongLineDialog
  else
    ArrangeSelectionBetweenEndpoints(ssCtrl in ShiftState);
end;

procedure TDesignFrame.SeparateOverlappingSelection(
  const MinPadding: Single; const HorizontalOnly: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SeparateOverlappingSelected(MinPadding, HorizontalOnly, 16);
end;

procedure TDesignFrame.ShowSeparateOverlappingDialog;
var
  Dialog: TForm;
  LblPad: TLabel;
  SpinPad: TFloatSpinEdit;
  CheckHoriz: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to separate overlaps (Alt+Shift+X).');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Depenetrate / Separate Overlapping Transforms (Alt+Shift+X)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 390;
    Dialog.Height := 160;
    Dialog.BorderStyle := bsDialog;

    LblPad := TLabel.Create(Dialog);
    LblPad.Caption := 'Minimum Clearance Padding:';
    LblPad.Left := 16;
    LblPad.Top := 20;
    LblPad.Parent := Dialog;

    SpinPad := TFloatSpinEdit.Create(Dialog);
    SpinPad.DecimalPlaces := 2;
    SpinPad.Increment := 0.25;
    SpinPad.MinValue := 0.0;
    SpinPad.MaxValue := 10000;
    SpinPad.Value := 0.25;
    SpinPad.Left := 215;
    SpinPad.Top := 16;
    SpinPad.Width := 140;
    SpinPad.Parent := Dialog;

    CheckHoriz := TCheckBox.Create(Dialog);
    CheckHoriz.Caption := 'Separate horizontally only (preserve Y elevation)';
    CheckHoriz.Checked := true;
    CheckHoriz.Left := 16;
    CheckHoriz.Top := 58;
    CheckHoriz.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Separate Overlaps';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SeparateOverlappingSelection(SpinPad.Value, CheckHoriz.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonSeparateOverlapsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ShowSeparateOverlappingDialog
  else
    SeparateOverlappingSelection(0.0, true);
end;

procedure TDesignFrame.ApplyProgressiveTransformToSelection(
  const StartScale, EndScale: TVector3; const ApplyScaleGradient: Boolean;
  const Axis: T3DAxis; const StepAngleDeg: Single);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ApplyProgressiveTransformSelected(
      StartScale, EndScale, ApplyScaleGradient, Axis, DegToRad(StepAngleDeg));
end;

procedure TDesignFrame.ShowProgressiveTransformDialog;
var
  Dialog: TForm;
  CheckScale: TCheckBox;
  LblStartScale, LblEndScale, LblStepYaw: TLabel;
  SpinStartScale, SpinEndScale, SpinStepYaw: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  FirstScale, LastScale: Single;
  Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to apply Progressive Scale / Rotation (Alt+Shift+T).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  FirstScale := TransformManipulate.Selected[0].Scale.X;
  LastScale := TransformManipulate.Selected[Count - 1].Scale.X;
  if SameValue(FirstScale, LastScale, 1e-3) then
    LastScale := FirstScale * 2.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Progressive Scale Taper & Rotation Step (Alt+Shift+T)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 390;
    Dialog.Height := 220;
    Dialog.BorderStyle := bsDialog;

    CheckScale := TCheckBox.Create(Dialog);
    CheckScale.Caption := 'Apply uniform Scale gradient from First to Last';
    CheckScale.Checked := true;
    CheckScale.Left := 16;
    CheckScale.Top := 16;
    CheckScale.Parent := Dialog;

    LblStartScale := TLabel.Create(Dialog);
    LblStartScale.Caption := 'Start Uniform Scale (First):';
    LblStartScale.Left := 16;
    LblStartScale.Top := 50;
    LblStartScale.Parent := Dialog;

    SpinStartScale := TFloatSpinEdit.Create(Dialog);
    SpinStartScale.DecimalPlaces := 2;
    SpinStartScale.Increment := 0.25;
    SpinStartScale.MinValue := 0.01;
    SpinStartScale.MaxValue := 10000;
    SpinStartScale.Value := FirstScale;
    SpinStartScale.Left := 220;
    SpinStartScale.Top := 46;
    SpinStartScale.Width := 140;
    SpinStartScale.Parent := Dialog;

    LblEndScale := TLabel.Create(Dialog);
    LblEndScale.Caption := 'End Uniform Scale (Last):';
    LblEndScale.Left := 16;
    LblEndScale.Top := 86;
    LblEndScale.Parent := Dialog;

    SpinEndScale := TFloatSpinEdit.Create(Dialog);
    SpinEndScale.DecimalPlaces := 2;
    SpinEndScale.Increment := 0.25;
    SpinEndScale.MinValue := 0.01;
    SpinEndScale.MaxValue := 10000;
    SpinEndScale.Value := LastScale;
    SpinEndScale.Left := 220;
    SpinEndScale.Top := 82;
    SpinEndScale.Width := 140;
    SpinEndScale.Parent := Dialog;

    LblStepYaw := TLabel.Create(Dialog);
    LblStepYaw.Caption := 'Cumulative Yaw Step (deg/item):';
    LblStepYaw.Left := 16;
    LblStepYaw.Top := 122;
    LblStepYaw.Parent := Dialog;

    SpinStepYaw := TFloatSpinEdit.Create(Dialog);
    SpinStepYaw.DecimalPlaces := 1;
    SpinStepYaw.Increment := 15.0;
    SpinStepYaw.MinValue := -360.0;
    SpinStepYaw.MaxValue := 360.0;
    SpinStepYaw.Value := 0.0;
    SpinStepYaw.Left := 220;
    SpinStepYaw.Top := 118;
    SpinStepYaw.Width := 140;
    SpinStepYaw.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Apply Progressive';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyProgressiveTransformToSelection(
        Vector3(SpinStartScale.Value, SpinStartScale.Value, SpinStartScale.Value),
        Vector3(SpinEndScale.Value, SpinEndScale.Value, SpinEndScale.Value),
        CheckScale.Checked,
        1,
        SpinStepYaw.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonProgressiveXformClick(Sender: TObject);
begin
  ShowProgressiveTransformDialog;
end;

procedure TDesignFrame.ArrangeSelectionAlongThreePointPath(
  const OrientAlongPath: Boolean);
var
  Count, MidIdx: Integer;
  WStart, WMid, WEnd: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then Exit;
  Count := TransformManipulate.SelectedCount;
  if Count = 2 then
  begin
    TransformManipulate.ArrangeSelectedBetweenEndpoints(OrientAlongPath);
    Exit;
  end;
  MidIdx := Count div 2;
  WStart := TransformManipulate.Selected[0].WorldTranslation;
  WMid := TransformManipulate.Selected[MidIdx].WorldTranslation;
  WEnd := TransformManipulate.Selected[Count - 1].WorldTranslation;
  TransformManipulate.ArrangeSelectedAlongWaypoints([WStart, WMid, WEnd], OrientAlongPath);
end;

procedure TDesignFrame.ShowArrangeAlongPathDialog;
var
  Dialog: TForm;
  LblStart, LblMid, LblEnd: TLabel;
  SpinStartX, SpinStartY, SpinStartZ: TFloatSpinEdit;
  SpinMidX, SpinMidY, SpinMidZ: TFloatSpinEdit;
  SpinEndX, SpinEndY, SpinEndZ: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Count, MidIdx: Integer;
  StartPos, MidPos, EndPos: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange along a 3D waypoint path (Alt+Shift+P).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  MidIdx := Count div 2;
  StartPos := TransformManipulate.Selected[0].WorldTranslation;
  MidPos := TransformManipulate.Selected[MidIdx].WorldTranslation;
  EndPos := TransformManipulate.Selected[Count - 1].WorldTranslation;
  if (Count = 2) or TVector3.Equals(MidPos, StartPos, 1e-3) or TVector3.Equals(MidPos, EndPos, 1e-3) then
    MidPos := Lerp(0.5, StartPos, EndPos);

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection Along 3-Waypoint Path (Alt+Shift+P)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 430;
    Dialog.Height := 230;
    Dialog.BorderStyle := bsDialog;

    LblStart := TLabel.Create(Dialog);
    LblStart.Caption := 'Waypoint 1 Start (X, Y, Z):';
    LblStart.Left := 16;
    LblStart.Top := 18;
    LblStart.Parent := Dialog;

    SpinStartX := TFloatSpinEdit.Create(Dialog);
    SpinStartX.DecimalPlaces := 2;
    SpinStartX.Increment := 1.0;
    SpinStartX.MinValue := -100000;
    SpinStartX.MaxValue := 100000;
    SpinStartX.Value := StartPos.X;
    SpinStartX.Left := 185;
    SpinStartX.Top := 14;
    SpinStartX.Width := 72;
    SpinStartX.Parent := Dialog;

    SpinStartY := TFloatSpinEdit.Create(Dialog);
    SpinStartY.DecimalPlaces := 2;
    SpinStartY.Increment := 1.0;
    SpinStartY.MinValue := -100000;
    SpinStartY.MaxValue := 100000;
    SpinStartY.Value := StartPos.Y;
    SpinStartY.Left := 262;
    SpinStartY.Top := 14;
    SpinStartY.Width := 72;
    SpinStartY.Parent := Dialog;

    SpinStartZ := TFloatSpinEdit.Create(Dialog);
    SpinStartZ.DecimalPlaces := 2;
    SpinStartZ.Increment := 1.0;
    SpinStartZ.MinValue := -100000;
    SpinStartZ.MaxValue := 100000;
    SpinStartZ.Value := StartPos.Z;
    SpinStartZ.Left := 339;
    SpinStartZ.Top := 14;
    SpinStartZ.Width := 72;
    SpinStartZ.Parent := Dialog;

    LblMid := TLabel.Create(Dialog);
    LblMid.Caption := 'Waypoint 2 Corner (X, Y, Z):';
    LblMid.Left := 16;
    LblMid.Top := 54;
    LblMid.Parent := Dialog;

    SpinMidX := TFloatSpinEdit.Create(Dialog);
    SpinMidX.DecimalPlaces := 2;
    SpinMidX.Increment := 1.0;
    SpinMidX.MinValue := -100000;
    SpinMidX.MaxValue := 100000;
    SpinMidX.Value := MidPos.X;
    SpinMidX.Left := 185;
    SpinMidX.Top := 50;
    SpinMidX.Width := 72;
    SpinMidX.Parent := Dialog;

    SpinMidY := TFloatSpinEdit.Create(Dialog);
    SpinMidY.DecimalPlaces := 2;
    SpinMidY.Increment := 1.0;
    SpinMidY.MinValue := -100000;
    SpinMidY.MaxValue := 100000;
    SpinMidY.Value := MidPos.Y;
    SpinMidY.Left := 262;
    SpinMidY.Top := 50;
    SpinMidY.Width := 72;
    SpinMidY.Parent := Dialog;

    SpinMidZ := TFloatSpinEdit.Create(Dialog);
    SpinMidZ.DecimalPlaces := 2;
    SpinMidZ.Increment := 1.0;
    SpinMidZ.MinValue := -100000;
    SpinMidZ.MaxValue := 100000;
    SpinMidZ.Value := MidPos.Z;
    SpinMidZ.Left := 339;
    SpinMidZ.Top := 50;
    SpinMidZ.Width := 72;
    SpinMidZ.Parent := Dialog;

    LblEnd := TLabel.Create(Dialog);
    LblEnd.Caption := 'Waypoint 3 End (X, Y, Z):';
    LblEnd.Left := 16;
    LblEnd.Top := 90;
    LblEnd.Parent := Dialog;

    SpinEndX := TFloatSpinEdit.Create(Dialog);
    SpinEndX.DecimalPlaces := 2;
    SpinEndX.Increment := 1.0;
    SpinEndX.MinValue := -100000;
    SpinEndX.MaxValue := 100000;
    SpinEndX.Value := EndPos.X;
    SpinEndX.Left := 185;
    SpinEndX.Top := 86;
    SpinEndX.Width := 72;
    SpinEndX.Parent := Dialog;

    SpinEndY := TFloatSpinEdit.Create(Dialog);
    SpinEndY.DecimalPlaces := 2;
    SpinEndY.Increment := 1.0;
    SpinEndY.MinValue := -100000;
    SpinEndY.MaxValue := 100000;
    SpinEndY.Value := EndPos.Y;
    SpinEndY.Left := 262;
    SpinEndY.Top := 86;
    SpinEndY.Width := 72;
    SpinEndY.Parent := Dialog;

    SpinEndZ := TFloatSpinEdit.Create(Dialog);
    SpinEndZ.DecimalPlaces := 2;
    SpinEndZ.Increment := 1.0;
    SpinEndZ.MinValue := -100000;
    SpinEndZ.MaxValue := 100000;
    SpinEndZ.Value := EndPos.Z;
    SpinEndZ.Left := 339;
    SpinEndZ.Top := 86;
    SpinEndZ.Width := 72;
    SpinEndZ.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms forward along path segments';
    CheckOrient.Checked := false;
    CheckOrient.Left := 16;
    CheckOrient.Top := 126;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Path';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      TransformManipulate.ArrangeSelectedAlongWaypoints([
        Vector3(SpinStartX.Value, SpinStartY.Value, SpinStartZ.Value),
        Vector3(SpinMidX.Value, SpinMidY.Value, SpinMidZ.Value),
        Vector3(SpinEndX.Value, SpinEndY.Value, SpinEndZ.Value)],
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangePathClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeAlongPathDialog
  else
    ArrangeSelectionAlongThreePointPath(ssCtrl in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectionInHelix(
  const StartRadius, EndRadius, HeightSpan: Single; const Turns: Single;
  const OrientToCenter: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInHelix(
      StartRadius, EndRadius, HeightSpan, Turns, OrientToCenter);
end;

procedure TDesignFrame.ShowArrangeInHelixDialog;
var
  Dialog: TForm;
  LblStartR, LblEndR, LblHeight, LblTurns: TLabel;
  SpinStartR, SpinEndR, SpinHeight, SpinTurns: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos, CurPos: TVector3;
  DefaultRadius, SumDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a 3D helix / spiral (Alt+Shift+H).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  SumDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
  begin
    CurPos := TransformManipulate.Selected[I].WorldTranslation;
    SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
  end;
  DefaultRadius := SumDist / Count;
  if DefaultRadius < 0.05 then
    DefaultRadius := 5.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Helix / Spiral (Alt+Shift+H)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 390;
    Dialog.Height := 255;
    Dialog.BorderStyle := bsDialog;

    LblStartR := TLabel.Create(Dialog);
    LblStartR.Caption := 'Start Radius XZ (0 = auto):';
    LblStartR.Left := 16;
    LblStartR.Top := 18;
    LblStartR.Parent := Dialog;

    SpinStartR := TFloatSpinEdit.Create(Dialog);
    SpinStartR.DecimalPlaces := 2;
    SpinStartR.Increment := 1.0;
    SpinStartR.MinValue := 0.0;
    SpinStartR.MaxValue := 100000;
    SpinStartR.Value := DefaultRadius;
    SpinStartR.Left := 215;
    SpinStartR.Top := 14;
    SpinStartR.Width := 145;
    SpinStartR.Parent := Dialog;

    LblEndR := TLabel.Create(Dialog);
    LblEndR.Caption := 'End Radius XZ (-1 = same):';
    LblEndR.Left := 16;
    LblEndR.Top := 54;
    LblEndR.Parent := Dialog;

    SpinEndR := TFloatSpinEdit.Create(Dialog);
    SpinEndR.DecimalPlaces := 2;
    SpinEndR.Increment := 1.0;
    SpinEndR.MinValue := -1.0;
    SpinEndR.MaxValue := 100000;
    SpinEndR.Value := DefaultRadius;
    SpinEndR.Left := 215;
    SpinEndR.Top := 50;
    SpinEndR.Width := 145;
    SpinEndR.Parent := Dialog;

    LblHeight := TLabel.Create(Dialog);
    LblHeight.Caption := 'Total Height Span (Y):';
    LblHeight.Left := 16;
    LblHeight.Top := 90;
    LblHeight.Parent := Dialog;

    SpinHeight := TFloatSpinEdit.Create(Dialog);
    SpinHeight.DecimalPlaces := 2;
    SpinHeight.Increment := 1.0;
    SpinHeight.MinValue := -100000;
    SpinHeight.MaxValue := 100000;
    SpinHeight.Value := 10.0;
    SpinHeight.Left := 215;
    SpinHeight.Top := 86;
    SpinHeight.Width := 145;
    SpinHeight.Parent := Dialog;

    LblTurns := TLabel.Create(Dialog);
    LblTurns.Caption := 'Revolutions / Turns (360°):';
    LblTurns.Left := 16;
    LblTurns.Top := 126;
    LblTurns.Parent := Dialog;

    SpinTurns := TFloatSpinEdit.Create(Dialog);
    SpinTurns.DecimalPlaces := 2;
    SpinTurns.Increment := 0.25;
    SpinTurns.MinValue := -100.0;
    SpinTurns.MaxValue := 100.0;
    SpinTurns.Value := 1.0;
    SpinTurns.Left := 215;
    SpinTurns.Top := 122;
    SpinTurns.Width := 145;
    SpinTurns.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms toward central helix axis';
    CheckOrient.Checked := true;
    CheckOrient.Left := 16;
    CheckOrient.Top := 162;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Helix';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInHelix(
        SpinStartR.Value,
        SpinEndR.Value,
        SpinHeight.Value,
        SpinTurns.Value,
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeHelixClick(Sender: TObject);
begin
  ShowArrangeInHelixDialog;
end;

procedure TDesignFrame.CenterSelectionOriginOnChildren(
  const UseBottomCenter: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.CenterSelectedOriginOnChildren(UseBottomCenter);
end;

procedure TDesignFrame.ButtonCenterPivotOnChildrenClick(Sender: TObject);
begin
  CenterSelectionOriginOnChildren(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.ArrangeSelectionInArch(
  const ApexHeightOffset: Single; const OrientAlongCurve: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInParabolicArchBetweenEndpoints(
      ApexHeightOffset, OrientAlongCurve);
end;

procedure TDesignFrame.ShowArrangeInArchDialog;
var
  Dialog: TForm;
  LblStart, LblEnd, LblApex: TLabel;
  SpinStartX, SpinStartY, SpinStartZ: TFloatSpinEdit;
  SpinEndX, SpinEndY, SpinEndZ: TFloatSpinEdit;
  SpinApex: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Count: Integer;
  StartPos, EndPos, MidPos, ControlPos: TVector3;
  DefaultApex: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange along a 3D parabolic / Bezier arch (Alt+Shift+A).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  StartPos := TransformManipulate.Selected[0].WorldTranslation;
  EndPos := TransformManipulate.Selected[Count - 1].WorldTranslation;
  DefaultApex := Max(2.0, PointsDistance(StartPos, EndPos) * 0.35);

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Parabolic / Bezier Arch (Alt+Shift+A)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 430;
    Dialog.Height := 230;
    Dialog.BorderStyle := bsDialog;

    LblStart := TLabel.Create(Dialog);
    LblStart.Caption := 'Arch Start Pos (X, Y, Z):';
    LblStart.Left := 16;
    LblStart.Top := 18;
    LblStart.Parent := Dialog;

    SpinStartX := TFloatSpinEdit.Create(Dialog);
    SpinStartX.DecimalPlaces := 2;
    SpinStartX.Increment := 1.0;
    SpinStartX.MinValue := -100000;
    SpinStartX.MaxValue := 100000;
    SpinStartX.Value := StartPos.X;
    SpinStartX.Left := 185;
    SpinStartX.Top := 14;
    SpinStartX.Width := 72;
    SpinStartX.Parent := Dialog;

    SpinStartY := TFloatSpinEdit.Create(Dialog);
    SpinStartY.DecimalPlaces := 2;
    SpinStartY.Increment := 1.0;
    SpinStartY.MinValue := -100000;
    SpinStartY.MaxValue := 100000;
    SpinStartY.Value := StartPos.Y;
    SpinStartY.Left := 262;
    SpinStartY.Top := 14;
    SpinStartY.Width := 72;
    SpinStartY.Parent := Dialog;

    SpinStartZ := TFloatSpinEdit.Create(Dialog);
    SpinStartZ.DecimalPlaces := 2;
    SpinStartZ.Increment := 1.0;
    SpinStartZ.MinValue := -100000;
    SpinStartZ.MaxValue := 100000;
    SpinStartZ.Value := StartPos.Z;
    SpinStartZ.Left := 339;
    SpinStartZ.Top := 14;
    SpinStartZ.Width := 72;
    SpinStartZ.Parent := Dialog;

    LblEnd := TLabel.Create(Dialog);
    LblEnd.Caption := 'Arch End Pos (X, Y, Z):';
    LblEnd.Left := 16;
    LblEnd.Top := 54;
    LblEnd.Parent := Dialog;

    SpinEndX := TFloatSpinEdit.Create(Dialog);
    SpinEndX.DecimalPlaces := 2;
    SpinEndX.Increment := 1.0;
    SpinEndX.MinValue := -100000;
    SpinEndX.MaxValue := 100000;
    SpinEndX.Value := EndPos.X;
    SpinEndX.Left := 185;
    SpinEndX.Top := 50;
    SpinEndX.Width := 72;
    SpinEndX.Parent := Dialog;

    SpinEndY := TFloatSpinEdit.Create(Dialog);
    SpinEndY.DecimalPlaces := 2;
    SpinEndY.Increment := 1.0;
    SpinEndY.MinValue := -100000;
    SpinEndY.MaxValue := 100000;
    SpinEndY.Value := EndPos.Y;
    SpinEndY.Left := 262;
    SpinEndY.Top := 50;
    SpinEndY.Width := 72;
    SpinEndY.Parent := Dialog;

    SpinEndZ := TFloatSpinEdit.Create(Dialog);
    SpinEndZ.DecimalPlaces := 2;
    SpinEndZ.Increment := 1.0;
    SpinEndZ.MinValue := -100000;
    SpinEndZ.MaxValue := 100000;
    SpinEndZ.Value := EndPos.Z;
    SpinEndZ.Left := 339;
    SpinEndZ.Top := 50;
    SpinEndZ.Width := 72;
    SpinEndZ.Parent := Dialog;

    LblApex := TLabel.Create(Dialog);
    LblApex.Caption := 'Apex Height Offset (Y):';
    LblApex.Left := 16;
    LblApex.Top := 90;
    LblApex.Parent := Dialog;

    SpinApex := TFloatSpinEdit.Create(Dialog);
    SpinApex.DecimalPlaces := 2;
    SpinApex.Increment := 1.0;
    SpinApex.MinValue := -100000;
    SpinApex.MaxValue := 100000;
    SpinApex.Value := DefaultApex;
    SpinApex.Left := 185;
    SpinApex.Top := 86;
    SpinApex.Width := 145;
    SpinApex.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms forward along arch curve tangent';
    CheckOrient.Checked := false;
    CheckOrient.Left := 16;
    CheckOrient.Top := 126;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Arch';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
    begin
      StartPos := Vector3(SpinStartX.Value, SpinStartY.Value, SpinStartZ.Value);
      EndPos := Vector3(SpinEndX.Value, SpinEndY.Value, SpinEndZ.Value);
      MidPos := Lerp(0.5, StartPos, EndPos);
      ControlPos := MidPos + Vector3(0, 2.0 * SpinApex.Value, 0);
      TransformManipulate.ArrangeSelectedInBezierArch(
        StartPos, ControlPos, EndPos, CheckOrient.Checked);
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeArchClick(Sender: TObject);
var
  ShiftState: TShiftState;
  SpanDist, DefaultApex: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInArchDialog
  else
  begin
    DefaultApex := 5.0;
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount >= 2) then
    begin
      SpanDist := PointsDistance(
        TransformManipulate.Selected[0].WorldTranslation,
        TransformManipulate.Selected[TransformManipulate.SelectedCount - 1].WorldTranslation);
      if SpanDist > 0.1 then
        DefaultApex := Max(2.0, SpanDist * 0.35);
    end;
    ArrangeSelectionInArch(DefaultApex, ssCtrl in ShiftState);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnSphere(
  const Radius, MinElevationDeg, MaxElevationDeg: Single;
  const OrientOutward: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnSphere(
      Radius, MinElevationDeg, MaxElevationDeg, OrientOutward);
end;

procedure TDesignFrame.ShowArrangeOnSphereDialog;
var
  Dialog: TForm;
  LblRadius, LblMinElev, LblMaxElev: TLabel;
  SpinRadius, SpinMinElev, SpinMaxElev: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos: TVector3;
  DefaultRadius, SumDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a 3D sphere or dome (Alt+Shift+S).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  SumDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
    SumDist := SumDist + PointsDistance(TransformManipulate.Selected[I].WorldTranslation, CenterPos);
  DefaultRadius := SumDist / Count;
  if DefaultRadius < 0.05 then
    DefaultRadius := 5.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection on 3D Sphere / Dome (Alt+Shift+S)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 400;
    Dialog.Height := 220;
    Dialog.BorderStyle := bsDialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Sphere / Dome Radius (0 = auto):';
    LblRadius.Left := 16;
    LblRadius.Top := 18;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := 0.0;
    SpinRadius.MaxValue := 100000;
    SpinRadius.Value := DefaultRadius;
    SpinRadius.Left := 225;
    SpinRadius.Top := 14;
    SpinRadius.Width := 145;
    SpinRadius.Parent := Dialog;

    LblMinElev := TLabel.Create(Dialog);
    LblMinElev.Caption := 'Min Elevation (0°=Dome, -90°=Sphere):';
    LblMinElev.Left := 16;
    LblMinElev.Top := 54;
    LblMinElev.Parent := Dialog;

    SpinMinElev := TFloatSpinEdit.Create(Dialog);
    SpinMinElev.DecimalPlaces := 1;
    SpinMinElev.Increment := 15.0;
    SpinMinElev.MinValue := -90.0;
    SpinMinElev.MaxValue := 90.0;
    SpinMinElev.Value := 0.0;
    SpinMinElev.Left := 225;
    SpinMinElev.Top := 50;
    SpinMinElev.Width := 145;
    SpinMinElev.Parent := Dialog;

    LblMaxElev := TLabel.Create(Dialog);
    LblMaxElev.Caption := 'Max Elevation (deg, 90°=Top Pole):';
    LblMaxElev.Left := 16;
    LblMaxElev.Top := 90;
    LblMaxElev.Parent := Dialog;

    SpinMaxElev := TFloatSpinEdit.Create(Dialog);
    SpinMaxElev.DecimalPlaces := 1;
    SpinMaxElev.Increment := 15.0;
    SpinMaxElev.MinValue := -90.0;
    SpinMaxElev.MaxValue := 90.0;
    SpinMaxElev.Value := 90.0;
    SpinMaxElev.Left := 225;
    SpinMaxElev.Top := 86;
    SpinMaxElev.Width := 145;
    SpinMaxElev.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms radially outward from sphere center';
    CheckOrient.Checked := true;
    CheckOrient.Left := 16;
    CheckOrient.Top := 126;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Sphere';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionOnSphere(
        SpinRadius.Value,
        SpinMinElev.Value,
        SpinMaxElev.Value,
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeSphereClick(Sender: TObject);
begin
  ShowArrangeOnSphereDialog;
end;

procedure TDesignFrame.ScaleSelectionGroupAroundPivot(const Factor: TVector3);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ScaleSelectedGroupAroundPivot(Factor, true);
end;

procedure TDesignFrame.ButtonScaleGroupUpClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ScaleSelectionGroupAroundPivot(Vector3(1.25, 1.0, 1.25))
  else
    ScaleSelectionGroupAroundPivot(Vector3(1.25, 1.25, 1.25));
end;

procedure TDesignFrame.ButtonScaleGroupDownClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ScaleSelectionGroupAroundPivot(Vector3(0.8, 1.0, 0.8))
  else
    ScaleSelectionGroupAroundPivot(Vector3(0.8, 0.8, 0.8));
end;

procedure TDesignFrame.ArrangeSelectionInWave(
  const Amplitude, Cycles: Single; const WaveAxis: T3DAxis;
  const OrientAlongWave: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInSineWaveBetweenEndpoints(
      Amplitude, Cycles, WaveAxis, OrientAlongWave);
end;

procedure TDesignFrame.ShowArrangeInWaveDialog;
var
  Dialog: TForm;
  LblAmp, LblCycles, LblAxis: TLabel;
  SpinAmp, SpinCycles: TFloatSpinEdit;
  ComboAxis: TComboBox;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  SpanDist, DefaultAmp: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange along a 3D sine wave (Alt+Shift+W).');
    Exit;
  end;

  SpanDist := PointsDistance(
    TransformManipulate.Selected[0].WorldTranslation,
    TransformManipulate.Selected[TransformManipulate.SelectedCount - 1].WorldTranslation);
  DefaultAmp := Max(1.5, SpanDist * 0.2);

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Sine Wave (Alt+Shift+W)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 395;
    Dialog.Height := 225;
    Dialog.BorderStyle := bsDialog;

    LblAmp := TLabel.Create(Dialog);
    LblAmp.Caption := 'Wave Amplitude:';
    LblAmp.Left := 16;
    LblAmp.Top := 18;
    LblAmp.Parent := Dialog;

    SpinAmp := TFloatSpinEdit.Create(Dialog);
    SpinAmp.DecimalPlaces := 2;
    SpinAmp.Increment := 0.5;
    SpinAmp.MinValue := -100000;
    SpinAmp.MaxValue := 100000;
    SpinAmp.Value := DefaultAmp;
    SpinAmp.Left := 210;
    SpinAmp.Top := 14;
    SpinAmp.Width := 155;
    SpinAmp.Parent := Dialog;

    LblCycles := TLabel.Create(Dialog);
    LblCycles.Caption := 'Wave Cycles (360° periods):';
    LblCycles.Left := 16;
    LblCycles.Top := 54;
    LblCycles.Parent := Dialog;

    SpinCycles := TFloatSpinEdit.Create(Dialog);
    SpinCycles.DecimalPlaces := 2;
    SpinCycles.Increment := 0.5;
    SpinCycles.MinValue := 0.1;
    SpinCycles.MaxValue := 100.0;
    SpinCycles.Value := 1.0;
    SpinCycles.Left := 210;
    SpinCycles.Top := 50;
    SpinCycles.Width := 155;
    SpinCycles.Parent := Dialog;

    LblAxis := TLabel.Create(Dialog);
    LblAxis.Caption := 'Displacement Axis:';
    LblAxis.Left := 16;
    LblAxis.Top := 90;
    LblAxis.Parent := Dialog;

    ComboAxis := TComboBox.Create(Dialog);
    ComboAxis.Style := csDropDownList;
    ComboAxis.Items.Add('X Axis (Horizontal Side)');
    ComboAxis.Items.Add('Y Axis (Vertical Undulation)');
    ComboAxis.Items.Add('Z Axis (Horizontal Depth)');
    ComboAxis.ItemIndex := 1;
    ComboAxis.Left := 210;
    ComboAxis.Top := 86;
    ComboAxis.Width := 155;
    ComboAxis.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient transforms forward along wave tangent';
    CheckOrient.Checked := false;
    CheckOrient.Left := 16;
    CheckOrient.Top := 126;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Wave';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInWave(
        SpinAmp.Value,
        SpinCycles.Value,
        Clamped(ComboAxis.ItemIndex, 0, 2),
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeWaveClick(Sender: TObject);
var
  ShiftState: TShiftState;
  SpanDist, DefaultAmp: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInWaveDialog
  else
  begin
    DefaultAmp := 2.0;
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount >= 2) then
    begin
      SpanDist := PointsDistance(
        TransformManipulate.Selected[0].WorldTranslation,
        TransformManipulate.Selected[TransformManipulate.SelectedCount - 1].WorldTranslation);
      if SpanDist > 0.1 then
        DefaultAmp := Max(1.5, SpanDist * 0.2);
    end;
    ArrangeSelectionInWave(DefaultAmp, 1.0, 1, ssCtrl in ShiftState);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInEllipse(
  const RadiusX, RadiusZ: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInEllipse(RadiusX, RadiusZ, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInEllipseDialog;
var
  Dialog: TForm;
  LblRadX, LblRadZ, LblOrient: TLabel;
  SpinRadX, SpinRadZ: TFloatSpinEdit;
  ComboOrient: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos, CurPos: TVector3;
  DefaultRadX, DefaultRadZ, SumDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a 3D ellipse (Alt+Shift+E).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  SumDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
  begin
    CurPos := TransformManipulate.Selected[I].WorldTranslation;
    SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
  end;
  DefaultRadX := SumDist / Count;
  if DefaultRadX < 0.05 then
    DefaultRadX := 8.0;
  DefaultRadZ := DefaultRadX * 0.6;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Ellipse (Alt+Shift+E)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 400;
    Dialog.Height := 195;
    Dialog.BorderStyle := bsDialog;

    LblRadX := TLabel.Create(Dialog);
    LblRadX.Caption := 'Semi-Axis Radius X (0 = auto):';
    LblRadX.Left := 16;
    LblRadX.Top := 18;
    LblRadX.Parent := Dialog;

    SpinRadX := TFloatSpinEdit.Create(Dialog);
    SpinRadX.DecimalPlaces := 2;
    SpinRadX.Increment := 1.0;
    SpinRadX.MinValue := 0.0;
    SpinRadX.MaxValue := 100000;
    SpinRadX.Value := DefaultRadX;
    SpinRadX.Left := 215;
    SpinRadX.Top := 14;
    SpinRadX.Width := 155;
    SpinRadX.Parent := Dialog;

    LblRadZ := TLabel.Create(Dialog);
    LblRadZ.Caption := 'Semi-Axis Radius Z (0 = auto):';
    LblRadZ.Left := 16;
    LblRadZ.Top := 54;
    LblRadZ.Parent := Dialog;

    SpinRadZ := TFloatSpinEdit.Create(Dialog);
    SpinRadZ.DecimalPlaces := 2;
    SpinRadZ.Increment := 1.0;
    SpinRadZ.MinValue := 0.0;
    SpinRadZ.MaxValue := 100000;
    SpinRadZ.Value := DefaultRadZ;
    SpinRadZ.Left := 215;
    SpinRadZ.Top := 50;
    SpinRadZ.Width := 155;
    SpinRadZ.Parent := Dialog;

    LblOrient := TLabel.Create(Dialog);
    LblOrient.Caption := 'Transform Orientation:';
    LblOrient.Left := 16;
    LblOrient.Top := 90;
    LblOrient.Parent := Dialog;

    ComboOrient := TComboBox.Create(Dialog);
    ComboOrient.Style := csDropDownList;
    ComboOrient.Items.Add('Keep Current Rotation');
    ComboOrient.Items.Add('Orient Inward to Center');
    ComboOrient.Items.Add('Orient Along Ellipse Tangent');
    ComboOrient.ItemIndex := 1;
    ComboOrient.Left := 215;
    ComboOrient.Top := 86;
    ComboOrient.Width := 155;
    ComboOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Ellipse';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInEllipse(
        SpinRadX.Value,
        SpinRadZ.Value,
        Clamped(ComboOrient.ItemIndex, 0, 2));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeEllipseClick(Sender: TObject);
begin
  ShowArrangeInEllipseDialog;
end;

procedure TDesignFrame.ReverseSelectionOrder(
  const ReverseRotations, ReverseScales: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ReverseSelectedPositions(ReverseRotations, ReverseScales);
end;

procedure TDesignFrame.ButtonReversePositionsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    ReverseSelectionOrder(true, true)
  else if ssShift in ShiftState then
    ReverseSelectionOrder(true, false)
  else
    ReverseSelectionOrder(false, false);
end;

procedure TDesignFrame.ArrangeSelectionInDisk(
  const OuterRadius: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInPhyllotaxisDisk(OuterRadius, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInDiskDialog;
var
  Dialog: TForm;
  LblRadius, LblOrient: TLabel;
  SpinRadius: TFloatSpinEdit;
  ComboOrient: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos, CurPos: TVector3;
  DefaultRadius, MaxDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a 3D phyllotaxis disk (Alt+Shift+D).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  MaxDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
  begin
    CurPos := TransformManipulate.Selected[I].WorldTranslation;
    MaxDist := Max(MaxDist, Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z));
  end;
  DefaultRadius := MaxDist;
  if DefaultRadius < 0.05 then
    DefaultRadius := 8.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in Phyllotaxis Disk (Alt+Shift+D)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 405;
    Dialog.Height := 165;
    Dialog.BorderStyle := bsDialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Outer Disk Radius XZ (0 = auto):';
    LblRadius.Left := 16;
    LblRadius.Top := 18;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := 0.0;
    SpinRadius.MaxValue := 100000;
    SpinRadius.Value := DefaultRadius;
    SpinRadius.Left := 220;
    SpinRadius.Top := 14;
    SpinRadius.Width := 155;
    SpinRadius.Parent := Dialog;

    LblOrient := TLabel.Create(Dialog);
    LblOrient.Caption := 'Transform Orientation:';
    LblOrient.Left := 16;
    LblOrient.Top := 54;
    LblOrient.Parent := Dialog;

    ComboOrient := TComboBox.Create(Dialog);
    ComboOrient.Style := csDropDownList;
    ComboOrient.Items.Add('Keep Current Rotation');
    ComboOrient.Items.Add('Orient Inward to Center');
    ComboOrient.Items.Add('Orient Outward From Center');
    ComboOrient.ItemIndex := 0;
    ComboOrient.Left := 220;
    ComboOrient.Top := 50;
    ComboOrient.Width := 155;
    ComboOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Disk';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionInDisk(
        SpinRadius.Value,
        Clamped(ComboOrient.ItemIndex, 0, 2));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeDiskClick(Sender: TObject);
begin
  ShowArrangeInDiskDialog;
end;

procedure TDesignFrame.ArrangeSelectionInStairs(
  const CurveExponent: Single; const OrientHorizontallyAlongRun: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInStaircaseBetweenEndpoints(
      CurveExponent, OrientHorizontallyAlongRun);
end;

procedure TDesignFrame.ShowArrangeInStairsDialog;
var
  Dialog: TForm;
  LblStart, LblEnd, LblExp: TLabel;
  SpinStartX, SpinStartY, SpinStartZ: TFloatSpinEdit;
  SpinEndX, SpinEndY, SpinEndZ: TFloatSpinEdit;
  SpinExp: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Count: Integer;
  StartPos, EndPos: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange as a 3D staircase / stepped ramp (Alt+Shift+Y).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  StartPos := TransformManipulate.Selected[0].WorldTranslation;
  EndPos := TransformManipulate.Selected[Count - 1].WorldTranslation;
  if SameValue(StartPos.Y, EndPos.Y, 1e-3) then
    EndPos.Y := StartPos.Y + Single(Count - 1) * 1.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Staircase / Stepped Ramp (Alt+Shift+Y)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 430;
    Dialog.Height := 230;
    Dialog.BorderStyle := bsDialog;

    LblStart := TLabel.Create(Dialog);
    LblStart.Caption := 'Bottom Step Pos (X, Y, Z):';
    LblStart.Left := 16;
    LblStart.Top := 18;
    LblStart.Parent := Dialog;

    SpinStartX := TFloatSpinEdit.Create(Dialog);
    SpinStartX.DecimalPlaces := 2;
    SpinStartX.Increment := 1.0;
    SpinStartX.MinValue := -100000;
    SpinStartX.MaxValue := 100000;
    SpinStartX.Value := StartPos.X;
    SpinStartX.Left := 185;
    SpinStartX.Top := 14;
    SpinStartX.Width := 72;
    SpinStartX.Parent := Dialog;

    SpinStartY := TFloatSpinEdit.Create(Dialog);
    SpinStartY.DecimalPlaces := 2;
    SpinStartY.Increment := 1.0;
    SpinStartY.MinValue := -100000;
    SpinStartY.MaxValue := 100000;
    SpinStartY.Value := StartPos.Y;
    SpinStartY.Left := 262;
    SpinStartY.Top := 14;
    SpinStartY.Width := 72;
    SpinStartY.Parent := Dialog;

    SpinStartZ := TFloatSpinEdit.Create(Dialog);
    SpinStartZ.DecimalPlaces := 2;
    SpinStartZ.Increment := 1.0;
    SpinStartZ.MinValue := -100000;
    SpinStartZ.MaxValue := 100000;
    SpinStartZ.Value := StartPos.Z;
    SpinStartZ.Left := 339;
    SpinStartZ.Top := 14;
    SpinStartZ.Width := 72;
    SpinStartZ.Parent := Dialog;

    LblEnd := TLabel.Create(Dialog);
    LblEnd.Caption := 'Top Step Pos (X, Y, Z):';
    LblEnd.Left := 16;
    LblEnd.Top := 54;
    LblEnd.Parent := Dialog;

    SpinEndX := TFloatSpinEdit.Create(Dialog);
    SpinEndX.DecimalPlaces := 2;
    SpinEndX.Increment := 1.0;
    SpinEndX.MinValue := -100000;
    SpinEndX.MaxValue := 100000;
    SpinEndX.Value := EndPos.X;
    SpinEndX.Left := 185;
    SpinEndX.Top := 50;
    SpinEndX.Width := 72;
    SpinEndX.Parent := Dialog;

    SpinEndY := TFloatSpinEdit.Create(Dialog);
    SpinEndY.DecimalPlaces := 2;
    SpinEndY.Increment := 1.0;
    SpinEndY.MinValue := -100000;
    SpinEndY.MaxValue := 100000;
    SpinEndY.Value := EndPos.Y;
    SpinEndY.Left := 262;
    SpinEndY.Top := 50;
    SpinEndY.Width := 72;
    SpinEndY.Parent := Dialog;

    SpinEndZ := TFloatSpinEdit.Create(Dialog);
    SpinEndZ.DecimalPlaces := 2;
    SpinEndZ.Increment := 1.0;
    SpinEndZ.MinValue := -100000;
    SpinEndZ.MaxValue := 100000;
    SpinEndZ.Value := EndPos.Z;
    SpinEndZ.Left := 339;
    SpinEndZ.Top := 50;
    SpinEndZ.Width := 72;
    SpinEndZ.Parent := Dialog;

    LblExp := TLabel.Create(Dialog);
    LblExp.Caption := 'Slope Curve Exponent (1 = Linear):';
    LblExp.Left := 16;
    LblExp.Top := 90;
    LblExp.Parent := Dialog;

    SpinExp := TFloatSpinEdit.Create(Dialog);
    SpinExp.DecimalPlaces := 2;
    SpinExp.Increment := 0.25;
    SpinExp.MinValue := 0.1;
    SpinExp.MaxValue := 10.0;
    SpinExp.Value := 1.0;
    SpinExp.Left := 220;
    SpinExp.Top := 86;
    SpinExp.Width := 145;
    SpinExp.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Orient steps horizontally (yaw only) along staircase run';
    CheckOrient.Checked := true;
    CheckOrient.Left := 16;
    CheckOrient.Top := 126;
    CheckOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Stairs';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      TransformManipulate.ArrangeSelectedInStaircase(
        Vector3(SpinStartX.Value, SpinStartY.Value, SpinStartZ.Value),
        Vector3(SpinEndX.Value, SpinEndY.Value, SpinEndZ.Value),
        SpinExp.Value,
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeStairsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInStairsDialog
  else
    ArrangeSelectionInStairs(1.0, ssCtrl in ShiftState);
end;

procedure TDesignFrame.ScaleSelectionRadialDistanceXZ(const RadialFactor: Single);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ScaleSelectedRadialDistanceXZ(RadialFactor);
end;

procedure TDesignFrame.ButtonRadialExpandClick(Sender: TObject);
begin
  ScaleSelectionRadialDistanceXZ(1.25);
end;

procedure TDesignFrame.ButtonRadialContractClick(Sender: TObject);
begin
  ScaleSelectionRadialDistanceXZ(0.8);
end;

procedure TDesignFrame.ArrangeSelectionOnTorus(
  const MajorRadius, MinorRadius: Single;
  const MinorTurns: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnTorus(
      MajorRadius, MinorRadius, MinorTurns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnTorusDialog;
var
  Dialog: TForm;
  LblMajor, LblMinor, LblTurns, LblOrient: TLabel;
  SpinMajor, SpinMinor, SpinTurns: TFloatSpinEdit;
  ComboOrient: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  CenterPos, CurPos: TVector3;
  DefaultMajor, SumDist: Single;
  I, Count: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange around a 3D torus / coil (Alt+Shift+U).');
    Exit;
  end;

  CenterPos := TransformManipulate.SelectionWorkingCenter;
  SumDist := 0;
  Count := TransformManipulate.SelectedCount;
  for I := 0 to Count - 1 do
  begin
    CurPos := TransformManipulate.Selected[I].WorldTranslation;
    SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
  end;
  DefaultMajor := SumDist / Count;
  if DefaultMajor < 0.05 then
    DefaultMajor := 10.0;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection on 3D Torus / Coil (Alt+Shift+U)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 420;
    Dialog.Height := 235;
    Dialog.BorderStyle := bsDialog;

    LblMajor := TLabel.Create(Dialog);
    LblMajor.Caption := 'Major Ring Radius XZ (0 = auto):';
    LblMajor.Left := 16;
    LblMajor.Top := 18;
    LblMajor.Parent := Dialog;

    SpinMajor := TFloatSpinEdit.Create(Dialog);
    SpinMajor.DecimalPlaces := 2;
    SpinMajor.Increment := 1.0;
    SpinMajor.MinValue := 0.0;
    SpinMajor.MaxValue := 100000;
    SpinMajor.Value := DefaultMajor;
    SpinMajor.Left := 235;
    SpinMajor.Top := 14;
    SpinMajor.Width := 155;
    SpinMajor.Parent := Dialog;

    LblMinor := TLabel.Create(Dialog);
    LblMinor.Caption := 'Minor Tube Radius:';
    LblMinor.Left := 16;
    LblMinor.Top := 54;
    LblMinor.Parent := Dialog;

    SpinMinor := TFloatSpinEdit.Create(Dialog);
    SpinMinor.DecimalPlaces := 2;
    SpinMinor.Increment := 0.5;
    SpinMinor.MinValue := 0.0;
    SpinMinor.MaxValue := 100000;
    SpinMinor.Value := Max(0.5, DefaultMajor * 0.25);
    SpinMinor.Left := 235;
    SpinMinor.Top := 50;
    SpinMinor.Width := 155;
    SpinMinor.Parent := Dialog;

    LblTurns := TLabel.Create(Dialog);
    LblTurns.Caption := 'Tube Winding Turns:';
    LblTurns.Left := 16;
    LblTurns.Top := 90;
    LblTurns.Parent := Dialog;

    SpinTurns := TFloatSpinEdit.Create(Dialog);
    SpinTurns.DecimalPlaces := 2;
    SpinTurns.Increment := 1.0;
    SpinTurns.MinValue := -1000;
    SpinTurns.MaxValue := 1000;
    SpinTurns.Value := 2.0;
    SpinTurns.Left := 235;
    SpinTurns.Top := 86;
    SpinTurns.Width := 155;
    SpinTurns.Parent := Dialog;

    LblOrient := TLabel.Create(Dialog);
    LblOrient.Caption := 'Transform Orientation:';
    LblOrient.Left := 16;
    LblOrient.Top := 126;
    LblOrient.Parent := Dialog;

    ComboOrient := TComboBox.Create(Dialog);
    ComboOrient.Style := csDropDownList;
    ComboOrient.Items.Add('Keep Current Rotation');
    ComboOrient.Items.Add('Orient Outward From Tube Normal');
    ComboOrient.Items.Add('Orient Along Helical Torus Tangent');
    ComboOrient.ItemIndex := 1;
    ComboOrient.Left := 235;
    ComboOrient.Top := 122;
    ComboOrient.Width := 155;
    ComboOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Torus';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrangeSelectionOnTorus(
        SpinMajor.Value,
        SpinMinor.Value,
        SpinTurns.Value,
        Clamped(ComboOrient.ItemIndex, 0, 2));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeTorusClick(Sender: TObject);
begin
  ShowArrangeOnTorusDialog;
end;

procedure TDesignFrame.ArrangeSelectionInZigzag(
  const LateralOffset: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInZigzagBetweenEndpoints(
      LateralOffset, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInZigzagDialog;
var
  Dialog: TForm;
  LblStart, LblEnd, LblOffset, LblOrient: TLabel;
  SpinStartX, SpinStartY, SpinStartZ: TFloatSpinEdit;
  SpinEndX, SpinEndY, SpinEndZ: TFloatSpinEdit;
  SpinOffset: TFloatSpinEdit;
  ComboOrient: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Count: Integer;
  StartPos, EndPos: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in an alternating 3D zigzag (Alt+Shift+Z).');
    Exit;
  end;

  Count := TransformManipulate.SelectedCount;
  StartPos := TransformManipulate.Selected[0].WorldTranslation;
  EndPos := TransformManipulate.Selected[Count - 1].WorldTranslation;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Arrange Selection in 3D Zigzag Corridor (Alt+Shift+Z)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 430;
    Dialog.Height := 235;
    Dialog.BorderStyle := bsDialog;

    LblStart := TLabel.Create(Dialog);
    LblStart.Caption := 'Start World Pos (X, Y, Z):';
    LblStart.Left := 16;
    LblStart.Top := 18;
    LblStart.Parent := Dialog;

    SpinStartX := TFloatSpinEdit.Create(Dialog);
    SpinStartX.DecimalPlaces := 2;
    SpinStartX.Increment := 1.0;
    SpinStartX.MinValue := -100000;
    SpinStartX.MaxValue := 100000;
    SpinStartX.Value := StartPos.X;
    SpinStartX.Left := 185;
    SpinStartX.Top := 14;
    SpinStartX.Width := 72;
    SpinStartX.Parent := Dialog;

    SpinStartY := TFloatSpinEdit.Create(Dialog);
    SpinStartY.DecimalPlaces := 2;
    SpinStartY.Increment := 1.0;
    SpinStartY.MinValue := -100000;
    SpinStartY.MaxValue := 100000;
    SpinStartY.Value := StartPos.Y;
    SpinStartY.Left := 262;
    SpinStartY.Top := 14;
    SpinStartY.Width := 72;
    SpinStartY.Parent := Dialog;

    SpinStartZ := TFloatSpinEdit.Create(Dialog);
    SpinStartZ.DecimalPlaces := 2;
    SpinStartZ.Increment := 1.0;
    SpinStartZ.MinValue := -100000;
    SpinStartZ.MaxValue := 100000;
    SpinStartZ.Value := StartPos.Z;
    SpinStartZ.Left := 339;
    SpinStartZ.Top := 14;
    SpinStartZ.Width := 72;
    SpinStartZ.Parent := Dialog;

    LblEnd := TLabel.Create(Dialog);
    LblEnd.Caption := 'End World Pos (X, Y, Z):';
    LblEnd.Left := 16;
    LblEnd.Top := 54;
    LblEnd.Parent := Dialog;

    SpinEndX := TFloatSpinEdit.Create(Dialog);
    SpinEndX.DecimalPlaces := 2;
    SpinEndX.Increment := 1.0;
    SpinEndX.MinValue := -100000;
    SpinEndX.MaxValue := 100000;
    SpinEndX.Value := EndPos.X;
    SpinEndX.Left := 185;
    SpinEndX.Top := 50;
    SpinEndX.Width := 72;
    SpinEndX.Parent := Dialog;

    SpinEndY := TFloatSpinEdit.Create(Dialog);
    SpinEndY.DecimalPlaces := 2;
    SpinEndY.Increment := 1.0;
    SpinEndY.MinValue := -100000;
    SpinEndY.MaxValue := 100000;
    SpinEndY.Value := EndPos.Y;
    SpinEndY.Left := 262;
    SpinEndY.Top := 50;
    SpinEndY.Width := 72;
    SpinEndY.Parent := Dialog;

    SpinEndZ := TFloatSpinEdit.Create(Dialog);
    SpinEndZ.DecimalPlaces := 2;
    SpinEndZ.Increment := 1.0;
    SpinEndZ.MinValue := -100000;
    SpinEndZ.MaxValue := 100000;
    SpinEndZ.Value := EndPos.Z;
    SpinEndZ.Left := 339;
    SpinEndZ.Top := 50;
    SpinEndZ.Width := 72;
    SpinEndZ.Parent := Dialog;

    LblOffset := TLabel.Create(Dialog);
    LblOffset.Caption := 'Lateral Offset (+/- Side):';
    LblOffset.Left := 16;
    LblOffset.Top := 90;
    LblOffset.Parent := Dialog;

    SpinOffset := TFloatSpinEdit.Create(Dialog);
    SpinOffset.DecimalPlaces := 2;
    SpinOffset.Increment := 0.5;
    SpinOffset.MinValue := -100000;
    SpinOffset.MaxValue := 100000;
    SpinOffset.Value := 2.0;
    SpinOffset.Left := 220;
    SpinOffset.Top := 86;
    SpinOffset.Width := 190;
    SpinOffset.Parent := Dialog;

    LblOrient := TLabel.Create(Dialog);
    LblOrient.Caption := 'Transform Orientation:';
    LblOrient.Left := 16;
    LblOrient.Top := 126;
    LblOrient.Parent := Dialog;

    ComboOrient := TComboBox.Create(Dialog);
    ComboOrient.Style := csDropDownList;
    ComboOrient.Items.Add('Keep Current Rotation');
    ComboOrient.Items.Add('Orient Along Corridor Line');
    ComboOrient.Items.Add('Orient Inward Toward Corridor');
    ComboOrient.ItemIndex := 2;
    ComboOrient.Left := 220;
    ComboOrient.Top := 122;
    ComboOrient.Width := 190;
    ComboOrient.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Arrange Zigzag';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      TransformManipulate.ArrangeSelectedInZigzag(
        Vector3(SpinStartX.Value, SpinStartY.Value, SpinStartZ.Value),
        Vector3(SpinEndX.Value, SpinEndY.Value, SpinEndZ.Value),
        SpinOffset.Value,
        Clamped(ComboOrient.ItemIndex, 0, 2));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrangeZigzagClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInZigzagDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionInZigzag(0.0, OrientMode);
  end;
end;

procedure TDesignFrame.NormalizeSelectionSizes(const PreserveAspectRatio: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.NormalizeSelectedSizes(PreserveAspectRatio);
end;

procedure TDesignFrame.ButtonNormalizeSizeClick(Sender: TObject);
begin
  NormalizeSelectionSizes(not (ssShift in GetKeyShiftState));
end;

procedure TDesignFrame.ArrangeSelectionInLissajous(const RadiusX, RadiusZ: Single;
  const FreqX: Single; const FreqZ: Single;
  const VerticalAmplitude: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInLissajous(
      RadiusX, RadiusZ, FreqX, FreqZ, VerticalAmplitude, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInLissajousDialog;
var
  Prompts: array[0..5] of string;
  Values: array[0..5] of string;
  Rx, Rz, Wx, Wz, AmpY: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'X Amplitude / Radius (<= 0 = auto from selection):';
  Prompts[1] := 'Z Amplitude / Radius (<= 0 = half of X radius):';
  Prompts[2] := 'X Frequency (1 = standard figure-8 loop):';
  Prompts[3] := 'Z Frequency (2 = figure-8 / lemniscate, 3 = trefoil):';
  Prompts[4] := 'Vertical Y Wave Amplitude (0 = flat horizontal loop):';
  Prompts[5] := 'Orientation Mode (0=keep, 1=inward to center, 2=curve tangent):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';
  Values[3] := '2';
  Values[4] := '0';
  Values[5] := '0';

  if InputQuery('Arrange Selected in 3D Figure-8 / Lissajous Curve', Prompts, Values) then
  begin
    Rx := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Rz := StrToFloatDefDot(Trim(Values[1]), 0.0);
    Wx := StrToFloatDefDot(Trim(Values[2]), 1.0);
    Wz := StrToFloatDefDot(Trim(Values[3]), 2.0);
    AmpY := StrToFloatDefDot(Trim(Values[4]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[5]), 0), 0, 2);
    ArrangeSelectionInLissajous(Rx, Rz, Wx, Wz, AmpY, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeLissajousClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInLissajousDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionInLissajous(0.0, 0.0, 1.0, 2.0, 0.0, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInCatenary(const SagDepth: Single;
  const OrientAlongCurve: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCatenaryBetweenEndpoints(SagDepth, OrientAlongCurve);
end;

procedure TDesignFrame.ShowArrangeInCatenaryDialog;
var
  Prompts: array[0..1] of string;
  Values: array[0..1] of string;
  SagDepth: Single;
  OrientVal: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Midpoint Sag Depth (0 = auto 25% of span, <0 = upward arch):';
  Prompts[1] := 'Orient Along Catenary Tangent (0 = keep rotation, 1 = orient):';

  Values[0] := '0';
  Values[1] := '0';

  if InputQuery('Arrange Selected in 3D Catenary / Hanging Cable Curve', Prompts, Values) then
  begin
    SagDepth := StrToFloatDefDot(Trim(Values[0]), 0.0);
    OrientVal := StrToIntDef(Trim(Values[1]), 0);
    ArrangeSelectionInCatenary(SagDepth, OrientVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonArrangeCatenaryClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInCatenaryDialog
  else
    ArrangeSelectionInCatenary(0.0, ssCtrl in ShiftState);
end;

procedure TDesignFrame.ProjectSelectionOntoLine(const ClampToSegment: Boolean;
  const OrientAlongLine: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ProjectSelectedOntoLineBetweenEndpoints(
      ClampToSegment, OrientAlongLine);
end;

procedure TDesignFrame.ButtonProjectOntoLineClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  ProjectSelectionOntoLine(ssShift in ShiftState, ssCtrl in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectionInPolygon(const Sides: Integer;
  const OuterRadius, InnerRadius: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInPolygon(
      Sides, OuterRadius, InnerRadius, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInPolygonDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  Sides, OrientMode: Integer;
  OuterR, InnerR: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Polygon Sides / Star Points (>= 3):';
  Prompts[1] := 'Outer Circumradius (0 = auto from selection):';
  Prompts[2] := 'Inner Star Radius (0 = regular polygon, >0 = star):';
  Prompts[3] := 'Orientation (0 = keep, 1 = outward, 2 = edge tangent):';

  Values[0] := '5';
  Values[1] := '0';
  Values[2] := '0';
  Values[3] := '0';

  if InputQuery('Arrange Selected in 3D Polygon / Star Perimeter', Prompts, Values) then
  begin
    Sides := Max(3, StrToIntDef(Trim(Values[0]), 5));
    OuterR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    InnerR := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 0), 0, 2);
    ArrangeSelectionInPolygon(Sides, OuterR, InnerR, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangePolygonClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInPolygonDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionInPolygon(5, 0.0, 0.0, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInSpiralVortex(const StartRadius,
  EndRadius, Turns, HeightSpan: Single; const Logarithmic: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInSpiralVortex(
      StartRadius, EndRadius, Turns, HeightSpan, Logarithmic, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInSpiralVortexDialog;
var
  Prompts: array[0..5] of string;
  Values: array[0..5] of string;
  StartR, EndR, Turns, HeightSpan: Single;
  LogMode, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Start Inner Radius (0 = auto 25% of outer radius):';
  Prompts[1] := 'End Outer Radius (0 = auto from selection):';
  Prompts[2] := 'Number of Full Spiral Turns:';
  Prompts[3] := 'Vertical Height Span (Y):';
  Prompts[4] := 'Spiral Curve Type (0 = Archimedean, 1 = Logarithmic):';
  Prompts[5] := 'Orientation (0 = keep, 1 = radial outward, 2 = spiral tangent):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '2';
  Values[3] := '0';
  Values[4] := '0';
  Values[5] := '0';

  if InputQuery('Arrange Selected in 3D Spiral Vortex', Prompts, Values) then
  begin
    StartR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    EndR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    Turns := StrToFloatDefDot(Trim(Values[2]), 2.0);
    HeightSpan := StrToFloatDefDot(Trim(Values[3]), 0.0);
    LogMode := StrToIntDef(Trim(Values[4]), 0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[5]), 0), 0, 2);
    ArrangeSelectionInSpiralVortex(StartR, EndR, Turns, HeightSpan, LogMode <> 0, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeSpiralVortexClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInSpiralVortexDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionInSpiralVortex(0.0, 0.0, 2.0, 0.0, false, OrientMode);
  end;
end;

procedure TDesignFrame.ProjectSelectionOntoPlane(const UseThreePointsPlane: Boolean;
  const AlignUpToNormal: Boolean);
var
  Pivot: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;
  if UseThreePointsPlane and (TransformManipulate.SelectedCount >= 3) then
    TransformManipulate.ProjectSelectedOntoPlaneThreePoints(AlignUpToNormal)
  else
  begin
    Pivot := TransformManipulate.SelectionWorkingCenter;
    TransformManipulate.ProjectSelectedOntoPlane(Pivot, Vector3(0, 1, 0), AlignUpToNormal);
  end;
end;

procedure TDesignFrame.ButtonProjectOntoPlaneClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  ProjectSelectionOntoPlane(ssShift in ShiftState, ssCtrl in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectionInTorusKnot(const MajorRadius, TubeRadius: Single;
  const KnotP: Integer; const KnotQ: Integer;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInTorusKnot(
      MajorRadius, TubeRadius, KnotP, KnotQ, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInTorusKnotDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  MajorR, TubeR: Single;
  KnotP, KnotQ, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Major Ring Radius (0 = auto from selection):';
  Prompts[1] := 'Tube Minor Radius (0 = auto 35% of major radius):';
  Prompts[2] := 'Longitudinal Winding p (>= 1, e.g. 2 for trefoil):';
  Prompts[3] := 'Meridional Winding q (>= 1, e.g. 3 for trefoil):';
  Prompts[4] := 'Orientation (0 = keep, 1 = tube normal, 2 = knot tangent):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '2';
  Values[3] := '3';
  Values[4] := '0';

  if InputQuery('Arrange Selected in 3D (p, q) Torus Knot', Prompts, Values) then
  begin
    MajorR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TubeR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    KnotP := Max(1, StrToIntDef(Trim(Values[2]), 2));
    KnotQ := Max(1, StrToIntDef(Trim(Values[3]), 3));
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 0), 0, 2);
    ArrangeSelectionInTorusKnot(MajorR, TubeR, KnotP, KnotQ, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeTorusKnotClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInTorusKnotDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionInTorusKnot(0.0, 0.0, 2, 3, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInConcentricRings(
  const FirstRingRadius, RingSpacing, RingRiseY: Single;
  const BaseRingCount: Integer;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInConcentricRings(
      FirstRingRadius, RingSpacing, RingRiseY, BaseRingCount, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInConcentricRingsDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  R0, StepR, RiseY: Single;
  BaseCount, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Inner Ring Radius (0 = auto from selection):';
  Prompts[1] := 'Radial Spacing Between Rings (0 = auto):';
  Prompts[2] := 'Vertical Elevation Step Per Ring (Y):';
  Prompts[3] := 'Base Count in Inner Ring (ring k holds Base * (k+1)):';
  Prompts[4] := 'Orientation (0 = keep, 1 = inward, 2 = outward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';
  Values[3] := '6';
  Values[4] := '1';

  if InputQuery('Arrange Selected in Concentric Amphitheater Rings', Prompts, Values) then
  begin
    R0 := StrToFloatDefDot(Trim(Values[0]), 0.0);
    StepR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    RiseY := StrToFloatDefDot(Trim(Values[2]), 1.0);
    BaseCount := Max(1, StrToIntDef(Trim(Values[3]), 6));
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionInConcentricRings(R0, StepR, RiseY, BaseCount, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeConcentricRingsClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInConcentricRingsDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 1
    else
      OrientMode := 0;
    ArrangeSelectionInConcentricRings(0.0, 0.0, 0.0, 6, OrientMode);
  end;
end;

procedure TDesignFrame.ProjectSelectionOntoSphereOrCylinder(
  const CylinderMode: Boolean;
  const OrientOutward: Boolean);
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;
  if CylinderMode then
    TransformManipulate.ProjectSelectedOntoCylinder(0.0, OrientOutward)
  else
    TransformManipulate.ProjectSelectedOntoSphere(0.0, OrientOutward);
end;

procedure TDesignFrame.ButtonProjectOntoSphereClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  ProjectSelectionOntoSphereOrCylinder(ssShift in ShiftState, ssCtrl in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectionOnCylinder(
  const Radius: Single;
  const HeightSpan: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnCylinder(Radius, HeightSpan, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnCylinderDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, HSpan: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Cylinder Radius (0 = auto from selection):';
  Prompts[1] := 'Vertical Height Span (Y):';
  Prompts[2] := 'Orientation (0 = keep, 1 = inward, 2 = outward):';

  Values[0] := '0';
  Values[1] := '10';
  Values[2] := '2';

  if InputQuery('Arrange Selected on 3D Fibonacci Cylinder Wall', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    HSpan := StrToFloatDefDot(Trim(Values[1]), 10.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 2), 0, 2);
    ArrangeSelectionOnCylinder(R, HSpan, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeCylinderClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeOnCylinderDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 2
    else
      OrientMode := 0;
    ArrangeSelectionOnCylinder(0.0, 10.0, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInPyramid(
  const BaseSpacingXZ: Single;
  const LayerRiseY: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInPyramid(BaseSpacingXZ, LayerRiseY, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInPyramidDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  SpacingXZ, RiseY: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Grid Cell Spacing XZ (0 = auto from bounding boxes):';
  Prompts[1] := 'Vertical Step Rise Y Per Tier (0 = match XZ spacing):';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '0';

  if InputQuery('Arrange Selected in 3D Stepped Pyramid / Ziggurat', Prompts, Values) then
  begin
    SpacingXZ := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RiseY := StrToFloatDefDot(Trim(Values[1]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 0), 0, 2);
    ArrangeSelectionInPyramid(SpacingXZ, RiseY, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangePyramidClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInPyramidDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 1
    else
      OrientMode := 0;
    ArrangeSelectionInPyramid(0.0, 0.0, OrientMode);
  end;
end;

procedure TDesignFrame.ClampSelectionToPrimaryBounds(
  const UseObjectBounds: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ClampSelectedToPrimaryBounds(UseObjectBounds);
end;

procedure TDesignFrame.ButtonClampToPrimaryBoundsClick(Sender: TObject);
begin
  ClampSelectionToPrimaryBounds(not (ssShift in GetKeyShiftState));
end;

procedure TDesignFrame.ArrangeSelectionOnCone(
  const BaseRadius, TopRadius, HeightSpan: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnCone(BaseRadius, TopRadius, HeightSpan, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnConeDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  BaseR, TopR, HSpan: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Base Radius XZ at Bottom (0 = auto from selection):';
  Prompts[1] := 'Top Radius XZ at Apex (0 = pointed cone, >0 = frustum):';
  Prompts[2] := 'Vertical Height Span Y:';
  Prompts[3] := 'Orientation (0 = keep, 1 = outward, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '10';
  Values[3] := '0';

  if InputQuery('Arrange Selected on 3D Cone / Funnel Shell', Prompts, Values) then
  begin
    BaseR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TopR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    HSpan := StrToFloatDefDot(Trim(Values[2]), 10.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 0), 0, 2);
    ArrangeSelectionOnCone(BaseR, TopR, HSpan, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeConeClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeOnConeDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 1
    else
      OrientMode := 0;
    ArrangeSelectionOnCone(0.0, 0.0, 10.0, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInHexGrid(
  const Columns: Integer;
  const CellRadius: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInHexGrid(Columns, CellRadius, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInHexGridDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  Cols, OrientMode: Integer;
  CellRad: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Hex Grid Columns (0 = auto from selection count):';
  Prompts[1] := 'Hex Cell Circumradius (0 = auto from bounding boxes):';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '0';

  if InputQuery('Arrange Selected in 3D Hexagonal / Honeycomb Lattice Grid', Prompts, Values) then
  begin
    Cols := StrToIntDef(Trim(Values[0]), 0);
    CellRad := StrToFloatDefDot(Trim(Values[1]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 0), 0, 2);
    ArrangeSelectionInHexGrid(Cols, CellRad, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeHexGridClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInHexGridDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 1
    else
      OrientMode := 0;
    ArrangeSelectionInHexGrid(0, 0.0, OrientMode);
  end;
end;

procedure TDesignFrame.PushSelectionOutsidePrimaryBounds(
  const UseObjectBounds: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.PushSelectedOutsidePrimaryBounds(UseObjectBounds);
end;

procedure TDesignFrame.ButtonPushOutsidePrimaryBoundsClick(Sender: TObject);
begin
  PushSelectionOutsidePrimaryBounds(not (ssShift in GetKeyShiftState));
end;

procedure TDesignFrame.ArrangeSelectionOnCubeFrame(
  const HalfExtents: TVector3;
  const ShellMode: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnCubeFrame(HalfExtents, ShellMode, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnCubeFrameDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  ExtX, ExtY, ExtZ: Single;
  ShellMode: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Box Half-Extent X (0 = auto from selection):';
  Prompts[1] := 'Box Half-Extent Y (0 = auto from selection):';
  Prompts[2] := 'Box Half-Extent Z (0 = auto from selection):';
  Prompts[3] := 'Mode (0 = 12 wireframe edges, 1 = 6 hollow shell faces):';
  Prompts[4] := 'Orientation (0 = keep, 1 = outward, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '0';
  Values[3] := '0';
  Values[4] := '0';

  if InputQuery('Arrange Selected on 3D Cube Frame / Hollow Shell', Prompts, Values) then
  begin
    ExtX := StrToFloatDefDot(Trim(Values[0]), 0.0);
    ExtY := StrToFloatDefDot(Trim(Values[1]), 0.0);
    ExtZ := StrToFloatDefDot(Trim(Values[2]), 0.0);
    ShellMode := StrToIntDef(Trim(Values[3]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 0), 0, 2);
    ArrangeSelectionOnCubeFrame(Vector3(ExtX, ExtY, ExtZ), ShellMode, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeCubeFrameClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeOnCubeFrameDialog
  else
    ArrangeSelectionOnCubeFrame(TVector3.Zero, ssCtrl in ShiftState, 0);
end;

procedure TDesignFrame.ArrangeSelectionInParaboloidBowl(
  const RimRadius: Single;
  const DepthY: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInParaboloidBowl(RimRadius, DepthY, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInParaboloidBowlDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  RimR, Depth: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Rim Radius XZ (0 = auto from selection):';
  Prompts[1] := 'Vertical Depth / Height Y (>0 = concave dish, <0 = dome):';
  Prompts[2] := 'Orientation (0 = keep, 1 = surface normal, 2 = inward XZ):';

  Values[0] := '0';
  Values[1] := '5';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Paraboloid Dish / Bowl', Prompts, Values) then
  begin
    RimR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Depth := StrToFloatDefDot(Trim(Values[1]), 5.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInParaboloidBowl(RimR, Depth, OrientMode);
  end;
end;

procedure TDesignFrame.ButtonArrangeBowlClick(Sender: TObject);
var
  ShiftState: TShiftState;
  OrientMode: Integer;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowArrangeInParaboloidBowlDialog
  else
  begin
    if ssCtrl in ShiftState then
      OrientMode := 1
    else
      OrientMode := 0;
    ArrangeSelectionInParaboloidBowl(0.0, 5.0, OrientMode);
  end;
end;

procedure TDesignFrame.SnapSelectionToPrimaryBoundsSurface(
  const FlushOutside: Boolean;
  const OrientOutward: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SnapSelectedToPrimaryBoundsSurface(FlushOutside, OrientOutward);
end;

procedure TDesignFrame.ButtonSnapToPrimarySurfaceClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  SnapSelectionToPrimaryBoundsSurface(not (ssShift in ShiftState), ssCtrl in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectionInRoseCurve(
  const OuterRadius: Single;
  const PetalsK: Single;
  const VerticalWaveY: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInRoseCurve(
      OuterRadius, PetalsK, VerticalWaveY, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInRoseCurveDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  OuterR, PetalsK, WaveY: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Petal Radius XZ (0 = auto from selection):';
  Prompts[1] := 'Petal Frequency k (e.g. 2 = 4 petals, 3 = 3 petals, 5 = 5 petals):';
  Prompts[2] := 'Vertical Wave Amplitude Y (0 = flat XZ rose):';
  Prompts[3] := 'Orientation (0 = keep, 1 = inward XZ, 2 = 3D petal tangent):';

  Values[0] := '0';
  Values[1] := '2';
  Values[2] := '0';
  Values[3] := '2';

  if InputQuery('Arrange Selected in 3D Rose / Rhodonea Petal Curve', Prompts, Values) then
  begin
    OuterR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    PetalsK := StrToFloatDefDot(Trim(Values[1]), 2.0);
    WaveY := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 2), 0, 2);
    ArrangeSelectionInRoseCurve(OuterR, PetalsK, WaveY, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnEllipsoid(
  const Radii: TVector3;
  const UpperHemisphereOnly: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnEllipsoid(
      Radii, UpperHemisphereOnly, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnEllipsoidDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  RX, RY, RZ: Single;
  UpperOnly: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Ellipsoid Semi-Axis Radius X (0 = auto):';
  Prompts[1] := 'Ellipsoid Semi-Axis Radius Y (0 = auto):';
  Prompts[2] := 'Ellipsoid Semi-Axis Radius Z (0 = auto):';
  Prompts[3] := 'Shape (0 = Full Ellipsoid, 1 = Upper Hemisphere Dome):';
  Prompts[4] := 'Orientation (0 = keep, 1 = outward ellipsoid normal, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '0';
  Values[3] := '0';
  Values[4] := '1';

  if InputQuery('Arrange Selected on 3D Triaxial Ellipsoid / Dome', Prompts, Values) then
  begin
    RX := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RY := StrToFloatDefDot(Trim(Values[1]), 0.0);
    RZ := StrToFloatDefDot(Trim(Values[2]), 0.0);
    UpperOnly := StrToIntDef(Trim(Values[3]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionOnEllipsoid(Vector3(RX, RY, RZ), UpperOnly, OrientMode);
  end;
end;

procedure TDesignFrame.ShearSelection(
  const ShearAxis, ReferenceAxis: T3DAxis;
  const ShearFactor: Single;
  const TiltOrientation: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ShearSelected(
      ShearAxis, ReferenceAxis, ShearFactor, TiltOrientation);
end;

procedure TDesignFrame.ShowShearSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  SAxis, RAxis: T3DAxis;
  Factor: Single;
  TiltRot: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Shear Target Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Reference Coordinate Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[2] := 'Shear Factor (delta ShearAxis per unit ReferenceAxis):';
  Prompts[3] := 'Tilt Transform Orientation by ArcTan(ShearFactor) (0 = no, 1 = yes):';

  Values[0] := '0';
  Values[1] := '1';
  Values[2] := '0.35';
  Values[3] := '0';

  if InputQuery('3D Shear / Skew Selected Transforms', Prompts, Values) then
  begin
    SAxis := Clamped(StrToIntDef(Trim(Values[0]), 0), 0, 2);
    RAxis := Clamped(StrToIntDef(Trim(Values[1]), 1), 0, 2);
    Factor := StrToFloatDefDot(Trim(Values[2]), 0.35);
    TiltRot := StrToIntDef(Trim(Values[3]), 0) <> 0;
    ShearSelection(SAxis, RAxis, Factor, TiltRot);
  end;
end;

procedure TDesignFrame.ButtonShearSelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowShearSelectionDialog
  else
    ShearSelection(0, 1, 0.35, ssCtrl in ShiftState);
end;

procedure TDesignFrame.TwistOrTaperSelection(
  const Axis: T3DAxis;
  const TotalTwistDeg: Single;
  const TopTaperFactor: Single;
  const AffectObjects: Boolean);
begin
  if TransformManipulate = nil then Exit;
  if Abs(TotalTwistDeg) > 1e-4 then
    TransformManipulate.TwistSelected(Axis, DegToRad(TotalTwistDeg), AffectObjects);
  if Abs(TopTaperFactor - 1.0) > 1e-4 then
    TransformManipulate.TaperSelected(Axis, TopTaperFactor, AffectObjects);
end;

procedure TDesignFrame.ShowTwistTaperSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  Axis: T3DAxis;
  TwistDeg, TaperFactor: Single;
  AffectObj: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Deformation Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Total Helical Twist Angle in Degrees (0 = no twist):';
  Prompts[2] := 'Top Taper Scale Factor (1.0 = no taper, <1 = pinch, >1 = flare):';
  Prompts[3] := 'Also Rotate / Scale Individual Objects (0 = positions only, 1 = yes):';

  Values[0] := '1';
  Values[1] := '90';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('3D Helical Twist & Linear Taper Deformation', Prompts, Values) then
  begin
    Axis := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    TwistDeg := StrToFloatDefDot(Trim(Values[1]), 90.0);
    TaperFactor := StrToFloatDefDot(Trim(Values[2]), 1.0);
    AffectObj := StrToIntDef(Trim(Values[3]), 1) <> 0;
    TwistOrTaperSelection(Axis, TwistDeg, TaperFactor, AffectObj);
  end;
end;

procedure TDesignFrame.ButtonTwistTaperClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowTwistTaperSelectionDialog
  else if ssCtrl in ShiftState then
    TwistOrTaperSelection(1, 0.0, 0.5, false)
  else
    TwistOrTaperSelection(1, 90.0, 1.0, true);
end;

procedure TDesignFrame.ArrangeSelectionInSphericalSpiral(
  const Radius: Single;
  const Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInSphericalSpiral(Radius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInSphericalSpiralDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, Turns: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Sphere Radius (0 = auto from selection):';
  Prompts[1] := 'Full Spiral Revolutions from Bottom Pole to Top Pole:';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward sphere normal, 2 = 3D spiral tangent):';

  Values[0] := '0';
  Values[1] := '2';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Spherical Spiral / Loxodrome', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Turns := StrToFloatDefDot(Trim(Values[1]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInSphericalSpiral(R, Turns, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInSuperellipse(
  const RadiusX: Single;
  const RadiusZ: Single;
  const ExponentN: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInSuperellipse(
      RadiusX, RadiusZ, ExponentN, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInSuperellipseDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  RX, RZ, ExpN: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Superellipse Semi-Axis Radius X (0 = auto):';
  Prompts[1] := 'Superellipse Semi-Axis Radius Z (0 = auto):';
  Prompts[2] := 'Lamé Exponent n (0.67 = Astroid star, 1 = diamond, 2 = ellipse, 4 = squircle):';
  Prompts[3] := 'Orientation (0 = keep, 1 = inward XZ, 2 = outward XZ):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '4';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Superellipse / Squircle / Astroid Star', Prompts, Values) then
  begin
    RX := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RZ := StrToFloatDefDot(Trim(Values[1]), 0.0);
    ExpN := StrToFloatDefDot(Trim(Values[2]), 4.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInSuperellipse(RX, RZ, ExpN, OrientMode);
  end;
end;

procedure TDesignFrame.BendSelection(
  const SpineAxis: T3DAxis;
  const BendDirAxis: T3DAxis;
  const TotalAngleDeg: Single;
  const RotateOrientations: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.BendSelected(
      SpineAxis, BendDirAxis, DegToRad(TotalAngleDeg), RotateOrientations);
end;

procedure TDesignFrame.ShowBendSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  SpineAxisIdx, BendDirAxisIdx: Integer;
  SpineAxis, BendDirAxis: T3DAxis;
  AngleDeg: Single;
  RotOrient: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Spine Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Bend Direction Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[2] := 'Total Bend Arc Angle (degrees, e.g. 90 or 180):';
  Prompts[3] := 'Rotate 3D Orientations Along Arc? (1 = yes, 0 = no):';

  Values[0] := '1';
  Values[1] := '0';
  Values[2] := '90';
  Values[3] := '1';

  if InputQuery('Bend / Curve Selected 3D Transforms Along Arc', Prompts, Values) then
  begin
    SpineAxisIdx := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    BendDirAxisIdx := Clamped(StrToIntDef(Trim(Values[1]), 0), 0, 2);
    SpineAxis := T3DAxis(SpineAxisIdx);
    BendDirAxis := T3DAxis(BendDirAxisIdx);
    AngleDeg := StrToFloatDefDot(Trim(Values[2]), 90.0);
    RotOrient := StrToIntDef(Trim(Values[3]), 1) <> 0;
    BendSelection(SpineAxis, BendDirAxis, AngleDeg, RotOrient);
  end;
end;

procedure TDesignFrame.ButtonBendSelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowBendSelectionDialog
  else if ssCtrl in ShiftState then
    BendSelection(0, 1, 180.0, true) // 180 deg X-to-Y bridge arch
  else
    BendSelection(1, 0, 90.0, true); // 90 deg Y-to-X vertical bend
end;

procedure TDesignFrame.ArrangeSelectionInVivianiCurve(
  const Radius: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInVivianiCurve(Radius, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInVivianiCurveDialog;
var
  Prompts: array[0..1] of string;
  Values: array[0..1] of string;
  R: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Viviani Sphere Radius (0 = auto from selection):';
  Prompts[1] := 'Orientation (0 = keep, 1 = outward normal, 2 = curve tangent):';

  Values[0] := '0';
  Values[1] := '1';

  if InputQuery('Arrange Selected in 3D Viviani Curve (Spherical Figure-8)', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[1]), 1), 0, 2);
    ArrangeSelectionInVivianiCurve(R, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInSpirograph(
  const FixedRadiusR: Single;
  const RollingRadiusSmallR: Single;
  const PenOffsetD: Single;
  const Epitrochoid: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInSpirograph(
      FixedRadiusR, RollingRadiusSmallR, PenOffsetD, Epitrochoid, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInSpirographDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  CapR, SmallR, PenD: Single;
  IsEpi: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Fixed Stator Radius R (0 = auto from selection):';
  Prompts[1] := 'Rolling Gear Radius r (0 = R/5 for 5 lobes/points):';
  Prompts[2] := 'Pen Offset d (0 = auto):';
  Prompts[3] := 'Curve Type (0 = Hypotrochoid star, 1 = Epitrochoid gear):';
  Prompts[4] := 'Orientation (0 = keep, 1 = inward XZ, 2 = outward XZ):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '0';
  Values[3] := '0';
  Values[4] := '1';

  if InputQuery('Arrange Selected in 3D Spirograph (Hypotrochoid / Epitrochoid)', Prompts, Values) then
  begin
    CapR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    SmallR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    PenD := StrToFloatDefDot(Trim(Values[2]), 0.0);
    IsEpi := StrToIntDef(Trim(Values[3]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionInSpirograph(CapR, SmallR, PenD, IsEpi, OrientMode);
  end;
end;

procedure TDesignFrame.SpherifySelection(
  const TargetRadius: Single;
  const StrengthFactor: Single;
  const OrientRadially: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SpherifySelected(
      TargetRadius, StrengthFactor, OrientRadially);
end;

procedure TDesignFrame.ShowSpherifySelectionDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, Strength: Single;
  OrientRad: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Target Sphere Radius (0 = auto average distance):';
  Prompts[1] := 'Spherify Strength Factor (1.0 = full sphere, 0.5 = 50% bulge, -0.5 = pinch):';
  Prompts[2] := 'Orient +Y Up Radially Outward? (1 = yes, 0 = keep):';

  Values[0] := '0';
  Values[1] := '1.0';
  Values[2] := '1';

  if InputQuery('Spherify / Bulge / Pinch Selected 3D Transforms', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Strength := StrToFloatDefDot(Trim(Values[1]), 1.0);
    OrientRad := StrToIntDef(Trim(Values[2]), 1) <> 0;
    SpherifySelection(R, Strength, OrientRad);
  end;
end;

procedure TDesignFrame.ButtonSpherifySelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowSpherifySelectionDialog
  else if ssCtrl in ShiftState then
    SpherifySelection(0.0, 0.5, false) // 50% spherical bulge
  else
    SpherifySelection(0.0, 1.0, true); // 100% spherify + radial orient
end;

procedure TDesignFrame.ArrangeSelectionInMobiusStrip(
  const MajorRadius: Single;
  const StripHalfWidth: Single;
  const HalfTwists: Integer;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInMobiusStrip(
      MajorRadius, StripHalfWidth, HalfTwists, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInMobiusStripDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  MajR, HalfW: Single;
  Twists, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Mobius Major Radius R (0 = auto from selection):';
  Prompts[1] := 'Ribbon Half-Width W (0 = auto R * 0.35):';
  Prompts[2] := 'Half-Twists (1 = classic Mobius strip, 3 = triple-twisted):';
  Prompts[3] := 'Orientation (0 = keep, 1 = twisting surface normal + tangent, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Mobius Strip / Twisted Ribbon', Prompts, Values) then
  begin
    MajR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    HalfW := StrToFloatDefDot(Trim(Values[1]), 0.0);
    Twists := StrToIntDef(Trim(Values[2]), 1);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInMobiusStrip(MajR, HalfW, Twists, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInCardioidOrHeart(
  const SizeScale: Single;
  const HeartShape: Boolean;
  const VerticalWave: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCardioidOrHeart(
      SizeScale, HeartShape, VerticalWave, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCardioidOrHeartDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleVal, VWave: Single;
  IsHeart: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Overall Curve Half-Span Radius (0 = auto from selection):';
  Prompts[1] := 'Curve Type (1 = Algebraic Heart Curve, 0 = Classical Cardioid):';
  Prompts[2] := 'Vertical Y Wave Amplitude (0 = flat on XZ plane):';
  Prompts[3] := 'Orientation (0 = keep, 1 = inward XZ, 2 = outward XZ):';

  Values[0] := '0';
  Values[1] := '1';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Parametric Heart or Cardioid Curve', Prompts, Values) then
  begin
    ScaleVal := StrToFloatDefDot(Trim(Values[0]), 0.0);
    IsHeart := StrToIntDef(Trim(Values[1]), 1) <> 0;
    VWave := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInCardioidOrHeart(ScaleVal, IsHeart, VWave, OrientMode);
  end;
end;

procedure TDesignFrame.RippleSelection(
  const Amplitude: Single;
  const Wavelength: Single;
  const PhaseDeg: Single;
  const DecayRate: Single;
  const TiltNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.RippleSelected(
      Amplitude, Wavelength, DegToRad(PhaseDeg), DecayRate, TiltNormals);
end;

procedure TDesignFrame.ShowRippleSelectionDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  Amp, WaveLen, PhaseDeg, DecayVal: Single;
  TiltNorm: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Ripple Wave Amplitude Y:';
  Prompts[1] := 'Concentric Wavelength (distance between crests):';
  Prompts[2] := 'Phase Angle Offset (degrees):';
  Prompts[3] := 'Radial Damping / Decay Rate (0 = undamped, 0.15 = damped):';
  Prompts[4] := 'Tilt +Y Up to Ripple Surface Normal? (1 = yes, 0 = no):';

  Values[0] := '2.0';
  Values[1] := '8.0';
  Values[2] := '0.0';
  Values[3] := '0.0';
  Values[4] := '1';

  if InputQuery('Concentric 3D Radial Ripple / Water-Drop Wave Deformation', Prompts, Values) then
  begin
    Amp := StrToFloatDefDot(Trim(Values[0]), 2.0);
    WaveLen := StrToFloatDefDot(Trim(Values[1]), 8.0);
    PhaseDeg := StrToFloatDefDot(Trim(Values[2]), 0.0);
    DecayVal := StrToFloatDefDot(Trim(Values[3]), 0.0);
    TiltNorm := StrToIntDef(Trim(Values[4]), 1) <> 0;
    RippleSelection(Amp, WaveLen, PhaseDeg, DecayVal, TiltNorm);
  end;
end;

procedure TDesignFrame.ButtonRippleSelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
  DecayVal: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowRippleSelectionDialog
  else
  begin
    if ssCtrl in ShiftState then
      DecayVal := 0.15
    else
      DecayVal := 0.0;
    RippleSelection(2.0, 8.0, 0.0, DecayVal, true);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInLemniscate(
  const HalfWidthA: Single;
  const VerticalBridgeLift: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInLemniscate(
      HalfWidthA, VerticalBridgeLift, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInLemniscateDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  LobeA, BridgeLift: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Infinity Lobe Half-Width a (0 = auto from selection):';
  Prompts[1] := 'Vertical Overpass Bridge Lift Y (0 = flat on XZ plane):';
  Prompts[2] := 'Orientation (0 = keep, 1 = curve tangent, 2 = inward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Lemniscate of Bernoulli (Infinity Loop)', Prompts, Values) then
  begin
    LobeA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    BridgeLift := StrToFloatDefDot(Trim(Values[1]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInLemniscate(LobeA, BridgeLift, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInTorusHelix(
  const MajorRadius: Single;
  const MinorRadius: Single;
  const CoilWindings: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInTorusHelix(
      MajorRadius, MinorRadius, CoilWindings, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInTorusHelixDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  MajR, MinR, Windings: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Torus Major Radius R (0 = auto from selection):';
  Prompts[1] := 'Tube Minor Radius r (0 = auto R * 0.3):';
  Prompts[2] := 'Number of Helical Coil Windings Around Torus:';
  Prompts[3] := 'Orientation (0 = keep, 1 = coil tangent + tube normal, 2 = outward tube normal):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '6';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Toroidal Solenoid / Helical Coil', Prompts, Values) then
  begin
    MajR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    MinR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    Windings := StrToFloatDefDot(Trim(Values[2]), 6.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInTorusHelix(MajR, MinR, Windings, OrientMode);
  end;
end;

procedure TDesignFrame.VolumeSquashStretchSelection(
  const Axis: T3DAxis;
  const StretchFactor: Single;
  const AnchorAtBase: Boolean;
  const ScaleObjects: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.VolumeSquashStretchSelected(
      Axis, StretchFactor, AnchorAtBase, ScaleObjects);
end;

procedure TDesignFrame.ShowSquashStretchSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  AxisVal: T3DAxis;
  StretchVal: Single;
  AnchorBase, AffectScales: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 1) then
    Exit;

  Prompts[0] := 'Longitudinal Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Stretch / Squash Factor (< 1 = squash, > 1 = stretch):';
  Prompts[2] := 'Anchor at Minimum Base Along Axis (1 = yes, 0 = pivot center):';
  Prompts[3] := 'Also Scale Individual Transform Scales (1 = yes, 0 = positions only):';

  Values[0] := '1';
  Values[1] := '0.65';
  Values[2] := '1';
  Values[3] := '1';

  if InputQuery('Volume-Preserving 3D Squash & Stretch Deformation', Prompts, Values) then
  begin
    AxisVal := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    StretchVal := Max(0.05, StrToFloatDefDot(Trim(Values[1]), 0.65));
    AnchorBase := StrToIntDef(Trim(Values[2]), 1) <> 0;
    AffectScales := StrToIntDef(Trim(Values[3]), 1) <> 0;
    VolumeSquashStretchSelection(AxisVal, StretchVal, AnchorBase, AffectScales);
  end;
end;

procedure TDesignFrame.ButtonSquashStretchClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowSquashStretchSelectionDialog
  else if ssCtrl in ShiftState then
    VolumeSquashStretchSelection(1, 1.5, true, true)
  else
    VolumeSquashStretchSelection(1, 0.65, true, true);
end;

procedure TDesignFrame.ArrangeSelectionInButterflyCurve(
  const SizeScale: Single;
  const WingFlapHeight: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInButterflyCurve(
      SizeScale, WingFlapHeight, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInButterflyCurveDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  S, FlapY: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Butterfly Wing Scale S (0 = auto from selection):';
  Prompts[1] := 'Dihedral Wing Flap Lift Y (0 = flat on XZ plane):';
  Prompts[2] := 'Orientation (0 = keep, 1 = inward, 2 = outward):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Parametric Butterfly Curve', Prompts, Values) then
  begin
    S := StrToFloatDefDot(Trim(Values[0]), 0.0);
    FlapY := StrToFloatDefDot(Trim(Values[1]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInButterflyCurve(S, FlapY, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInClelieCurve(
  const Radius: Single;
  const PetalRatioM: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInClelieCurve(
      Radius, PetalRatioM, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInClelieCurveDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, RatioM: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Sphere Radius R (0 = auto from selection):';
  Prompts[1] := 'Petal / Orbit Ratio m (latitude = m * longitude):';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward sphere normal, 2 = curve tangent):';

  Values[0] := '0';
  Values[1] := '2';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Clelie Spherical Rosette Orbit', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RatioM := StrToFloatDefDot(Trim(Values[1]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInClelieCurve(R, RatioM, OrientMode);
  end;
end;

procedure TDesignFrame.SwirlSelection(
  const Axis: T3DAxis;
  const MaxCenterAngleDeg: Single;
  const FalloffRadius: Single;
  const RotateOrientations: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SwirlSelected(
      Axis, DegToRad(MaxCenterAngleDeg), FalloffRadius, RotateOrientations);
end;

procedure TDesignFrame.ShowSwirlSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  AxisVal: T3DAxis;
  AngleDeg, FalloffR: Single;
  RotOrient: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Swirl Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Max Center Swirl Angle (deg):';
  Prompts[2] := 'Falloff Radius (0 = auto 1.25x max radius):';
  Prompts[3] := 'Rotate Object Orientations (1 = yes, 0 = no):';

  Values[0] := '1';
  Values[1] := '180';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('3D Radial Vortex / Swirl Deformation', Prompts, Values) then
  begin
    AxisVal := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    AngleDeg := StrToFloatDefDot(Trim(Values[1]), 180.0);
    FalloffR := StrToFloatDefDot(Trim(Values[2]), 0.0);
    RotOrient := StrToIntDef(Trim(Values[3]), 1) <> 0;
    SwirlSelection(AxisVal, AngleDeg, FalloffR, RotOrient);
  end;
end;

procedure TDesignFrame.ButtonSwirlSelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowSwirlSelectionDialog
  else if ssCtrl in ShiftState then
    SwirlSelection(1, -180.0, 0.0, true)
  else
    SwirlSelection(1, 180.0, 0.0, true);
end;

procedure TDesignFrame.ArrangeSelectionInKnotCurve(
  const Radius: Single;
  const FigureEightKnot: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInKnotCurve(
      Radius, FigureEightKnot, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInKnotCurveDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R: Single;
  FigEight: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Knot Radius R (0 = auto from selection):';
  Prompts[1] := 'Knot Type (0 = Trefoil 3_1 Knot, 1 = Figure-Eight 4_1 Knot):';
  Prompts[2] := 'Orientation (0 = keep, 1 = curve tangent, 2 = outward XZ):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Trefoil / Figure-Eight Knot', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    FigEight := StrToIntDef(Trim(Values[1]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInKnotCurve(R, FigEight, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInGeodesicDome(
  const Radius: Single;
  const RingsCount: Integer;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInGeodesicDome(
      Radius, RingsCount, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInGeodesicDomeDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R: Single;
  Rings, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Dome Hemisphere Radius R (0 = auto from selection):';
  Prompts[1] := 'Latitude Rings Count (0 = auto from item count):';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward dome normal, 2 = inward toward center):';

  Values[0] := '0';
  Values[1] := '0';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Geodesic / Hemisphere Dome', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Rings := Max(0, StrToIntDef(Trim(Values[1]), 0));
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInGeodesicDome(R, Rings, OrientMode);
  end;
end;

procedure TDesignFrame.RadialFalloffSelection(
  const Strength: Single;
  const FalloffRadius: Single;
  const ScaleWithDisplacement: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.RadialFalloffSelected(
      Strength, FalloffRadius, ScaleWithDisplacement);
end;

procedure TDesignFrame.ShowRadialFalloffSelectionDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  StrVal, FalloffR: Single;
  ScaleObjs: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Radial Strength (+ = explode outward, - = implode inward):';
  Prompts[1] := 'Gaussian Falloff Radius (0 = auto average distance):';
  Prompts[2] := 'Modulate Object Scale by Falloff (1 = yes, 0 = no):';

  Values[0] := '3.0';
  Values[1] := '0';
  Values[2] := '0';

  if InputQuery('3D Radial Implode / Explode / Gravity Well Falloff', Prompts, Values) then
  begin
    StrVal := StrToFloatDefDot(Trim(Values[0]), 3.0);
    FalloffR := StrToFloatDefDot(Trim(Values[1]), 0.0);
    ScaleObjs := StrToIntDef(Trim(Values[2]), 0) <> 0;
    RadialFalloffSelection(StrVal, FalloffR, ScaleObjs);
  end;
end;

procedure TDesignFrame.ButtonRadialFalloffClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowRadialFalloffSelectionDialog
  else if ssCtrl in ShiftState then
    RadialFalloffSelection(-3.0, 0.0, false)
  else
    RadialFalloffSelection(3.0, 0.0, false);
end;

procedure TDesignFrame.ArrangeSelectionInCycloid(
  const Radius: Single;
  const Cusps: Integer;
  const Epicycloid: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCycloid(
      Radius, Cusps, Epicycloid, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCycloidDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  R: Single;
  CuspsVal, OrientMode: Integer;
  EpiMode: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Cycloid Radius R (0 = auto from selection):';
  Prompts[1] := 'Number of Cusps / Lobes k (>= 2, e.g. 3=Deltoid, 4=Astroid):';
  Prompts[2] := 'Curve Type (0 = Hypocycloid inside, 1 = Epicycloid outside):';
  Prompts[3] := 'Orientation (0 = keep, 1 = curve tangent, 2 = outward XZ):';

  Values[0] := '0';
  Values[1] := '4';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Hypocycloid / Epicycloid Star', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    CuspsVal := Max(2, StrToIntDef(Trim(Values[1]), 4));
    EpiMode := StrToIntDef(Trim(Values[2]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInCycloid(R, CuspsVal, EpiMode, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnHyperboloid(
  const WaistRadius: Single;
  const HeightSpan: Single;
  const FlareFactor: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnHyperboloid(
      WaistRadius, HeightSpan, FlareFactor, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnHyperboloidDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  RWaist, HSpan, Flare: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Waist Radius R_waist (0 = auto from selection):';
  Prompts[1] := 'Vertical Height Span H (0 = auto 2 * R_waist):';
  Prompts[2] := 'Rim Flare Factor (>= 0, 1.0 = sqrt(2)x waist at rim):';
  Prompts[3] := 'Orientation (0 = keep, 1 = outward normal, 2 = straight ruling):';

  Values[0] := '0';
  Values[1] := '10';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Hyperboloid / Cooling-Tower Shell', Prompts, Values) then
  begin
    RWaist := StrToFloatDefDot(Trim(Values[0]), 0.0);
    HSpan := StrToFloatDefDot(Trim(Values[1]), 10.0);
    Flare := Max(0.0, StrToFloatDefDot(Trim(Values[2]), 1.0));
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnHyperboloid(RWaist, HSpan, Flare, OrientMode);
  end;
end;

procedure TDesignFrame.CylindrifySelection(
  const TargetRadius: Single;
  const StrengthFactor: Single;
  const CapsuleHemispheres: Boolean;
  const OrientRadially: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.CylindrifySelected(
      TargetRadius, StrengthFactor, CapsuleHemispheres, OrientRadially);
end;

procedure TDesignFrame.ShowCylindrifySelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  RTarget, Strength: Single;
  CapsuleVal, OrientVal: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Target Cylinder / Capsule Radius R (0 = auto average XZ radius):';
  Prompts[1] := 'Strength / Blend Factor (0.0 to 1.0, 1.0 = full projection):';
  Prompts[2] := 'Shape Mode (0 = Vertical Cylinder, 1 = 3D Capsule / Pill with Hemispheres):';
  Prompts[3] := 'Orient Outward Along Surface Normal (0 = keep rotation, 1 = outward normal):';

  Values[0] := '0';
  Values[1] := '1.0';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('Cylindrify / Capsule Shell Deformation', Prompts, Values) then
  begin
    RTarget := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Strength := Clamped(StrToFloatDefDot(Trim(Values[1]), 1.0), 0.0, 1.0);
    CapsuleVal := StrToIntDef(Trim(Values[2]), 0);
    OrientVal := StrToIntDef(Trim(Values[3]), 1);
    CylindrifySelection(RTarget, Strength, CapsuleVal <> 0, OrientVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonCylindrifySelectionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowCylindrifySelectionDialog
  else if ssCtrl in ShiftState then
    CylindrifySelection(0.0, 1.0, true, true)
  else
    CylindrifySelection(0.0, 1.0, false, true);
end;

procedure TDesignFrame.ArrangeSelectionInCassiniOval(
  const FocusHalfDistA: Single;
  const ShapeRatioBOverA: Single;
  const VerticalRimWave: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCassiniOval(
      FocusHalfDistA, ShapeRatioBOverA, VerticalRimWave, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCassiniOvalDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ADist, RatioC, RimWave: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Focus Half-Distance a (0 = auto from selection):';
  Prompts[1] := 'Shape Ratio c = b/a (> 1.0, 1.05..1.41 = pinched peanut, >= 1.42 = stadium):';
  Prompts[2] := 'Vertical Biconcave Rim Wave Amplitude (0 = flat XZ):';
  Prompts[3] := 'Orientation (0 = keep, 1 = curve tangent, 2 = inward toward center):';

  Values[0] := '0';
  Values[1] := '1.12';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Cassini Oval / Pinched Peanut Loop', Prompts, Values) then
  begin
    ADist := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RatioC := Max(1.0001, StrToFloatDefDot(Trim(Values[1]), 1.12));
    RimWave := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInCassiniOval(ADist, RatioC, RimWave, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnCatenoid(
  const WaistRadius: Single;
  const HeightSpan: Single;
  const NeckCurvature: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnCatenoid(
      WaistRadius, HeightSpan, NeckCurvature, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnCatenoidDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  RWaist, HSpan, Kappa: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Waist Radius R_waist (0 = auto from selection):';
  Prompts[1] := 'Vertical Height Span H (0 = auto 2 * R_waist):';
  Prompts[2] := 'Neck Curvature Kappa (> 0, 1.0 = cosh(1) ~ 1.54x waist at rim):';
  Prompts[3] := 'Orientation (0 = keep, 1 = outward normal, 2 = catenary meridian tangent):';

  Values[0] := '0';
  Values[1] := '8';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Catenoid Minimal Surface / Soap-Film Shell', Prompts, Values) then
  begin
    RWaist := StrToFloatDefDot(Trim(Values[0]), 0.0);
    HSpan := StrToFloatDefDot(Trim(Values[1]), 8.0);
    Kappa := Max(0.01, StrToFloatDefDot(Trim(Values[2]), 1.0));
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnCatenoid(RWaist, HSpan, Kappa, OrientMode);
  end;
end;

procedure TDesignFrame.BarrelPincushionSelection(
  const Axis: Integer; const BulgeFactor: Single;
  const ScaleObjects: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.BarrelPincushionSelected(
      Axis, BulgeFactor, ScaleObjects);
end;

procedure TDesignFrame.ShowBarrelPincushionSelectionDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  AxisVal, ScaleVal: Integer;
  BulgeVal: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Longitudinal Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Bulge / Pinch Factor (>0 = Barrel Bulge, <0 = Pincushion / Hourglass Waist):';
  Prompts[2] := 'Scale Objects Transversely (0 = Positions only, 1 = Scale transverse axes too):';

  Values[0] := '1';
  Values[1] := '0.5';
  Values[2] := '1';

  if InputQuery('Barrel / Pincushion / Hourglass Waist Deformation', Prompts, Values) then
  begin
    AxisVal := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    BulgeVal := StrToFloatDefDot(Trim(Values[1]), 0.5);
    ScaleVal := StrToIntDef(Trim(Values[2]), 1);
    BarrelPincushionSelection(AxisVal, BulgeVal, ScaleVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonBarrelPincushionClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowBarrelPincushionSelectionDialog
  else if ssCtrl in ShiftState then
    BarrelPincushionSelection(1, -0.45, true)
  else
    BarrelPincushionSelection(1, 0.5, true);
end;

procedure TDesignFrame.ArrangeSelectionInHippopede(
  const Radius, PinchLambda: Single; const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInHippopede(
      Radius, PinchLambda, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInHippopedeDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, Lambda: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Sphere Radius R (0 = auto from selection):';
  Prompts[1] := 'Pinch Parameter Lambda (0.01..0.99; 0.5 = Viviani figure-8, 0.64 = Tennis-ball seam):';
  Prompts[2] := 'Orientation (0 = keep, 1 = outward sphere normal, 2 = curve tangent):';

  Values[0] := '0';
  Values[1] := '0.64';
  Values[2] := '1';

  if InputQuery('Arrange Selected in 3D Hippopede / Spherical Tennis-Ball Seam Curve', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Lambda := Clamped(StrToFloatDefDot(Trim(Values[1]), 0.64), 0.01, 0.99);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionInHippopede(R, Lambda, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnHelicoid(
  const OuterRadius, HeightSpan, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnHelicoid(
      OuterRadius, HeightSpan, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnHelicoidDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ROuter, HSpan, TurnsVal: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Rim Radius XZ (0 = auto from selection):';
  Prompts[1] := 'Vertical Height Span Y:';
  Prompts[2] := 'Helical Revolutions / Turns:';
  Prompts[3] := 'Orientation (0 = keep, 1 = helicoid surface normal, 2 = helical tangent):';

  Values[0] := '0';
  Values[1] := '10';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Helicoid Minimal Surface / Archimedes Screw Ramp', Prompts, Values) then
  begin
    ROuter := StrToFloatDefDot(Trim(Values[0]), 0.0);
    HSpan := StrToFloatDefDot(Trim(Values[1]), 10.0);
    TurnsVal := StrToFloatDefDot(Trim(Values[2]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnHelicoid(ROuter, HSpan, TurnsVal, OrientMode);
  end;
end;

procedure TDesignFrame.WaveDeformSelection(
  const WaveAxis, DisplaceAxis: Integer;
  const Amplitude, Wavelength, PhaseRad: Single;
  const OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.WaveDeformSelected(
      WaveAxis, DisplaceAxis, Amplitude, Wavelength, PhaseRad, OrientNormals);
end;

procedure TDesignFrame.ShowWaveDeformSelectionDialog;
var
  Prompts: array[0..5] of string;
  Values: array[0..5] of string;
  WAxis, DAxis, OrientVal: Integer;
  Amp, WLen, PhaseDeg: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Wave Propagation Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Displacement Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[2] := 'Wave Amplitude:';
  Prompts[3] := 'Wavelength (> 0, 0 = auto span):';
  Prompts[4] := 'Phase Angle (degrees):';
  Prompts[5] := 'Tilt Normals Along Wave Slope (0 = keep rotation, 1 = tilt normals):';

  Values[0] := '0';
  Values[1] := '1';
  Values[2] := '2.0';
  Values[3] := '10.0';
  Values[4] := '0.0';
  Values[5] := '1';

  if InputQuery('3D Directional Sinusoidal Wave / Flag / Snake Deformation', Prompts, Values) then
  begin
    WAxis := Clamped(StrToIntDef(Trim(Values[0]), 0), 0, 2);
    DAxis := Clamped(StrToIntDef(Trim(Values[1]), 1), 0, 2);
    Amp := StrToFloatDefDot(Trim(Values[2]), 2.0);
    WLen := StrToFloatDefDot(Trim(Values[3]), 10.0);
    PhaseDeg := StrToFloatDefDot(Trim(Values[4]), 0.0);
    OrientVal := StrToIntDef(Trim(Values[5]), 1);
    WaveDeformSelection(WAxis, DAxis, Amp, WLen, DegToRad(PhaseDeg), OrientVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonWaveDeformClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowWaveDeformSelectionDialog
  else if ssCtrl in ShiftState then
    WaveDeformSelection(2, 1, 2.0, 10.0, 0.0, true)
  else
    WaveDeformSelection(0, 1, 2.0, 10.0, 0.0, true);
end;

procedure TDesignFrame.ArrangeSelectionOnEnneperSurface(
  const ScaleRadius, MaxR: Single;
  const OrderK, OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnEnneperSurface(
      ScaleRadius, MaxR, OrderK, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnEnneperSurfaceDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  SRad, MaxRVal: Single;
  KOrder, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Scale Radius R_scale (0 = auto from selection):';
  Prompts[1] := 'Max Polar Radius R_max (0.2..2.5; 1.15 = classic saddle):';
  Prompts[2] := 'Symmetry Order k (1..4; 1 = classic 4-fold, 2 = 6-fold monkey saddle):';
  Prompts[3] := 'Orientation (0 = keep, 1 = Enneper Gauss-map normal, 2 = outward radial):';

  Values[0] := '0';
  Values[1] := '1.15';
  Values[2] := '1';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Enneper Minimal Surface Saddle Shell', Prompts, Values) then
  begin
    SRad := StrToFloatDefDot(Trim(Values[0]), 0.0);
    MaxRVal := Clamped(StrToFloatDefDot(Trim(Values[1]), 1.15), 0.2, 2.5);
    KOrder := Clamped(StrToIntDef(Trim(Values[2]), 1), 1, 4);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnEnneperSurface(SRad, MaxRVal, KOrder, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInGearWheel(
  const PitchRadius, ToothDepth: Single;
  const TeethCount: Integer;
  const SharpSawtooth: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInGearWheel(
      PitchRadius, ToothDepth, TeethCount, SharpSawtooth, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInGearWheelDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  PRad, TDepth: Single;
  TCount, SawVal, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Pitch Radius XZ (0 = auto from selection):';
  Prompts[1] := 'Tooth Depth / Crest Amplitude:';
  Prompts[2] := 'Number of Gear Teeth / Battlements (>= 2):';
  Prompts[3] := 'Tooth Profile (0 = Smooth Sinusoidal Gear, 1 = Sharp Sawtooth Starburst):';
  Prompts[4] := 'Orientation (0 = keep, 1 = outward radial, 2 = gear tangent):';

  Values[0] := '0';
  Values[1] := '2.0';
  Values[2] := '6';
  Values[3] := '0';
  Values[4] := '1';

  if InputQuery('Arrange Selected in 3D Gear-Tooth / Castle Battlement / Sawtooth Wheel', Prompts, Values) then
  begin
    PRad := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TDepth := StrToFloatDefDot(Trim(Values[1]), 2.0);
    TCount := Max(2, StrToIntDef(Trim(Values[2]), 6));
    SawVal := StrToIntDef(Trim(Values[3]), 0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionInGearWheel(PRad, TDepth, TCount, SawVal <> 0, OrientMode);
  end;
end;

procedure TDesignFrame.SaddleDomeDeformSelection(
  const DisplaceAxis: Integer;
  const CurvatureU, CurvatureV: Single;
  const OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.SaddleDomeDeformSelected(
      DisplaceAxis, CurvatureU, CurvatureV, OrientNormals);
end;

procedure TDesignFrame.ShowSaddleDomeDeformSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  DAxis, OrientVal: Integer;
  CurvU, CurvV: Single;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Displacement Axis (0 = X, 1 = Y, 2 = Z):';
  Prompts[1] := 'Curvature K_u along first span axis U (opposite sign to K_v = Pringle Saddle):';
  Prompts[2] := 'Curvature K_v along second span axis V (both < 0 = Dome, both > 0 = Dish):';
  Prompts[3] := 'Orient Normals Along Paraboloid Slope (0 = keep rotation, 1 = tilt normals):';

  Values[0] := '1';
  Values[1] := '3.0';
  Values[2] := '-3.0';
  Values[3] := '1';

  if InputQuery('3D Hyperbolic Paraboloid (Pringle Saddle) / Parabolic Dome Deformation', Prompts, Values) then
  begin
    DAxis := Clamped(StrToIntDef(Trim(Values[0]), 1), 0, 2);
    CurvU := StrToFloatDefDot(Trim(Values[1]), 3.0);
    CurvV := StrToFloatDefDot(Trim(Values[2]), -3.0);
    OrientVal := StrToIntDef(Trim(Values[3]), 1);
    SaddleDomeDeformSelection(DAxis, CurvU, CurvV, OrientVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonSaddleDomeDeformClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowSaddleDomeDeformSelectionDialog
  else if ssCtrl in ShiftState then
    SaddleDomeDeformSelection(1, -3.0, -3.0, true)
  else
    SaddleDomeDeformSelection(1, 3.0, -3.0, true);
end;

procedure TDesignFrame.ArrangeSelectionOnKleinBottle(
  const MajorRadius, LobeRadius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnKleinBottle(
      MajorRadius, LobeRadius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnKleinBottleDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  MajR, LobeR, TurnsVal: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Major Radius R (0 = auto from selection):';
  Prompts[1] := 'Figure-8 Lobe Amplitude A (> 0):';
  Prompts[2] := 'Immersion Twist Turns W:';
  Prompts[3] := 'Orientation (0 = keep, 1 = immersion curve tangent, 2 = outward radial):';

  Values[0] := '0';
  Values[1] := '2.5';
  Values[2] := '2.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Figure-8 Klein Bottle Immersion Shell', Prompts, Values) then
  begin
    MajR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    LobeR := Max(0.05, StrToFloatDefDot(Trim(Values[1]), 2.5));
    TurnsVal := StrToFloatDefDot(Trim(Values[2]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnKleinBottle(MajR, LobeR, TurnsVal, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInFermatSpiral(
  const OuterRadius, Turns, VerticalRise: Single;
  const DualArmPinwheel: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInFermatSpiral(
      OuterRadius, Turns, VerticalRise, DualArmPinwheel, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInFermatSpiralDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  ORad, TurnsVal, VRise: Single;
  DualVal, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Outer Radius R_max (0 = auto from selection):';
  Prompts[1] := 'Spiral Turns W:';
  Prompts[2] := 'Vertical Rise Y across spiral:';
  Prompts[3] := 'Dual-Arm Barred Galaxy Pinwheel (0 = Single Fermat Spiral, 1 = Dual-Arm Galaxy):';
  Prompts[4] := 'Orientation (0 = keep, 1 = spiral tangent, 2 = outward radial):';

  Values[0] := '0';
  Values[1] := '2.0';
  Values[2] := '0.0';
  Values[3] := '0';
  Values[4] := '1';

  if InputQuery('Arrange Selected in 3D Parabolic Fermat Spiral / Galaxy Pinwheel', Prompts, Values) then
  begin
    ORad := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsVal := StrToFloatDefDot(Trim(Values[1]), 2.0);
    VRise := StrToFloatDefDot(Trim(Values[2]), 0.0);
    DualVal := StrToIntDef(Trim(Values[3]), 0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionInFermatSpiral(ORad, TurnsVal, VRise, DualVal <> 0, OrientMode);
  end;
end;

procedure TDesignFrame.OctahedralDeformSelection(
  const Radius, ExponentP, Strength: Single;
  const OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.OctahedralDeformSelected(
      Radius, ExponentP, Strength, OrientNormals);
end;

procedure TDesignFrame.ShowOctahedralDeformSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  Rad, ExpP, StrVal: Single;
  OrientVal: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Shell Radius R (0 = auto from selection):';
  Prompts[1] := 'Superquadric l_p Exponent p (1.0 = Octahedron, 0.65 = Star Astroid, 4.0 = Rounded Box):';
  Prompts[2] := 'Blend Strength (0..1, 1.0 = full projection):';
  Prompts[3] := 'Orient to l_p Surface Normal (0 = keep rotation, 1 = align LookDir):';

  Values[0] := '0';
  Values[1] := '1.0';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Deform Selected onto 3D Octahedral / Superquadric l_p Shell', Prompts, Values) then
  begin
    Rad := StrToFloatDefDot(Trim(Values[0]), 0.0);
    ExpP := Clamped(StrToFloatDefDot(Trim(Values[1]), 1.0), 0.25, 16.0);
    StrVal := Clamped(StrToFloatDefDot(Trim(Values[2]), 1.0), 0.0, 1.0);
    OrientVal := StrToIntDef(Trim(Values[3]), 1);
    OctahedralDeformSelection(Rad, ExpP, StrVal, OrientVal <> 0);
  end;
end;

procedure TDesignFrame.ButtonOctahedralDeformClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ShowOctahedralDeformSelectionDialog
  else if ssCtrl in ShiftState then
    OctahedralDeformSelection(0.0, 0.65, 1.0, true)
  else
    OctahedralDeformSelection(0.0, 1.0, 1.0, true);
end;

procedure TDesignFrame.ArrangeSelectionOnDiniSurface(
  const RadiusA, PitchB, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnDiniSurface(
      RadiusA, PitchB, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnDiniSurfaceDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  RadA, PitchVal, TurnsVal: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Dini Equatorial Radius a (0 = auto from selection):';
  Prompts[1] := 'Helical Pitch b per radian:';
  Prompts[2] := 'Pseudospherical Turns W:';
  Prompts[3] := 'Orientation (0 = keep, 1 = spiral tangent, 2 = outward from Y axis):';

  Values[0] := '0';
  Values[1] := '0.25';
  Values[2] := '2.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected on 3D Ulisse Dini Pseudospherical Twisted Horn', Prompts, Values) then
  begin
    RadA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    PitchVal := StrToFloatDefDot(Trim(Values[1]), 0.25);
    TurnsVal := StrToFloatDefDot(Trim(Values[2]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnDiniSurface(RadA, PitchVal, TurnsVal, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInCornuSpiral(
  const ScaleLength, MaxParamT, HeightSpan: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCornuSpiral(
      ScaleLength, MaxParamT, HeightSpan, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCornuSpiralDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleL, MaxT, HSpan: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Clothoid Scale Length A (0 = auto from selection):';
  Prompts[1] := 'Max Fresnel Parameter T_max (0.5..3.5):';
  Prompts[2] := 'Vertical Height Span H across clothoid:';
  Prompts[3] := 'Orientation (0 = keep, 1 = clothoid tangent, 2 = outward from centroid):';

  Values[0] := '0';
  Values[1] := '2.2';
  Values[2] := '0.0';
  Values[3] := '1';

  if InputQuery('Arrange Selected in 3D Euler / Cornu Clothoid S-Curve Spiral', Prompts, Values) then
  begin
    ScaleL := StrToFloatDefDot(Trim(Values[0]), 0.0);
    MaxT := Clamped(StrToFloatDefDot(Trim(Values[1]), 2.2), 0.25, 4.0);
    HSpan := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInCornuSpiral(ScaleL, MaxT, HSpan, OrientMode);
  end;
end;

procedure TDesignFrame.GyroidDeformSelection(
  const Wavelength, Amplitude: Single;
  const SchwarzPMode, OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.GyroidDeformSelected(
      Wavelength, Amplitude, SchwarzPMode, OrientNormals);
end;

procedure TDesignFrame.ShowGyroidDeformSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  WaveLen, AmpVal: Single;
  SchwarzP, OrientNorm: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'TPMS Spatial Wavelength lambda (0 = auto from selection):';
  Prompts[1] := 'Displacement Amplitude along TPMS gradient:';
  Prompts[2] := 'Surface Type (0 = Schoen Gyroid, 1 = Schwarz P Lattice):';
  Prompts[3] := 'Orient Along TPMS Iso-Surface Gradient Normal (1 = yes, 0 = no):';

  Values[0] := '0';
  Values[1] := '1.0';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('3D Triply Periodic Minimal Surface (Schoen Gyroid / Schwarz P) Deformation', Prompts, Values) then
  begin
    WaveLen := StrToFloatDefDot(Trim(Values[0]), 0.0);
    AmpVal := StrToFloatDefDot(Trim(Values[1]), 1.0);
    SchwarzP := StrToIntDef(Trim(Values[2]), 0) <> 0;
    OrientNorm := StrToIntDef(Trim(Values[3]), 1) <> 0;
    GyroidDeformSelection(WaveLen, AmpVal, SchwarzP, OrientNorm);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnRomanSurface(
  const Radius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnRomanSurface(
      Radius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnRomanSurfaceDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  RadVal, TurnsVal: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Roman Surface Radius R (0 = auto from selection):';
  Prompts[1] := 'Meridional Winding Turns W:';
  Prompts[2] := 'Orientation (0 = keep, 1 = surface tangent, 2 = outward radial):';

  Values[0] := '0';
  Values[1] := '2.0';
  Values[2] := '1';

  if InputQuery('Arrange Selected on 3D Jakob Steiner Roman Projective Surface', Prompts, Values) then
  begin
    RadVal := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsVal := StrToFloatDefDot(Trim(Values[1]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionOnRomanSurface(RadVal, TurnsVal, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInCochleoid(
  const ScaleRadius, MaxAngleTurns, HeightSpan: Single;
  const SymmetricDualLobe: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCochleoid(
      ScaleRadius, MaxAngleTurns, HeightSpan, SymmetricDualLobe, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCochleoidDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  ScaleR, MaxTurns, HSpan: Single;
  DualLobe: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
    Exit;

  Prompts[0] := 'Cochleoid Outer Scale Radius A (0 = auto from selection):';
  Prompts[1] := 'Max Angle Turns in half-turns pi (e.g. 2.0 = 2*pi):';
  Prompts[2] := 'Vertical Height Span H across cochleoid:';
  Prompts[3] := 'Symmetric Dual-Lobe Mode (1 = [-Theta..+Theta], 0 = [0..+Theta]):';
  Prompts[4] := 'Orientation (0 = keep, 1 = spiral tangent, 2 = outward from centroid):';

  Values[0] := '0';
  Values[1] := '2.0';
  Values[2] := '0.0';
  Values[3] := '0';
  Values[4] := '1';

  if InputQuery('Arrange Selected in 3D Cochleoid Snail-Shell Spiral Curve', Prompts, Values) then
  begin
    ScaleR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    MaxTurns := Max(0.25, StrToFloatDefDot(Trim(Values[1]), 2.0));
    HSpan := StrToFloatDefDot(Trim(Values[2]), 0.0);
    DualLobe := StrToIntDef(Trim(Values[3]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionInCochleoid(ScaleR, MaxTurns, HSpan, DualLobe, OrientMode);
  end;
end;

procedure TDesignFrame.ScherkDeformSelection(
  const Wavelength, Amplitude: Single;
  const SaddleTowerMode, OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ScherkDeformSelected(
      Wavelength, Amplitude, SaddleTowerMode, OrientNormals);
end;

procedure TDesignFrame.ShowScherkDeformSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  WaveLen, Amp: Single;
  SaddleTower, OrientNorm: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to deform along a Scherk minimal surface.');
    Exit;
  end;

  Prompts[0] := 'Wavelength across X and Z (0 = auto from selection XZ span):';
  Prompts[1] := 'Vertical saddle amplitude A:';
  Prompts[2] := 'Surface mode (0 = Scherk First Surface, 1 = Scherk Saddle Tower):';
  Prompts[3] := 'Orient +Y Up to analytical Scherk surface normal (1 = yes, 0 = no):';
  Values[0] := '0.0';
  Values[1] := '2.0';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('3D Scherk Minimal Surface / Saddle Tower Deform (Ctrl+Alt+Shift+J)', Prompts, Values) then
  begin
    WaveLen := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Amp := StrToFloatDefDot(Trim(Values[1]), 2.0);
    SaddleTower := StrToIntDef(Trim(Values[2]), 0) <> 0;
    OrientNorm := StrToIntDef(Trim(Values[3]), 1) <> 0;
    ScherkDeformSelection(WaveLen, Amp, SaddleTower, OrientNorm);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnBoysSurface(
  const Radius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnBoysSurface(
      Radius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnBoysSurfaceDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  R, W: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Boy''s projective surface.');
    Exit;
  end;

  Prompts[0] := 'Boy''s surface radius R (0 = auto from selection):';
  Prompts[1] := 'Azimuthal winding turns across disk:';
  Prompts[2] := 'Orientation (0 = keep, 1 = surface tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '2.0';
  Values[2] := '1';

  if InputQuery('Arrange on 3D Werner Boy Projective Surface (Ctrl+Alt+Shift+X)', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    W := StrToFloatDefDot(Trim(Values[1]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionOnBoysSurface(R, W, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInBicornCurve(
  const ScaleRadius, CrestHeight: Single;
  const PiriformTeardrop: Boolean;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInBicornCurve(
      ScaleRadius, CrestHeight, PiriformTeardrop, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInBicornCurveDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleR, CrestH: Single;
  Piriform: Boolean;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange along a Bicorn or Piriform curve.');
    Exit;
  end;

  Prompts[0] := 'Scale radius A (0 = auto from selection):';
  Prompts[1] := 'Vertical 3D crest / arch height H:';
  Prompts[2] := 'Curve mode (0 = Bicorn Cocked-Hat, 1 = Piriform Teardrop):';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical curve tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.0';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('Arrange in 3D Bicorn / Piriform Teardrop Curve (Ctrl+Alt+Shift+Y)', Prompts, Values) then
  begin
    ScaleR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    CrestH := StrToFloatDefDot(Trim(Values[1]), 0.0);
    Piriform := StrToIntDef(Trim(Values[2]), 0) <> 0;
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInBicornCurve(ScaleR, CrestH, Piriform, OrientMode);
  end;
end;

procedure TDesignFrame.StereographicDeformSelection(
  const Radius, Strength: Single;
  const NorthPoleProjection, OrientNormals: Boolean);
begin
  if TransformManipulate <> nil then
    TransformManipulate.StereographicDeformSelected(
      Radius, Strength, NorthPoleProjection, OrientNormals);
end;

procedure TDesignFrame.ShowStereographicDeformSelectionDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  R, Alpha: Single;
  NorthPole, OrientNorm: Boolean;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to apply stereographic conformal sphere deformation.');
    Exit;
  end;

  Prompts[0] := 'Conformal sphere radius R (0 = auto from selection XZ span):';
  Prompts[1] := 'Conformal projection strength alpha (0.0 to 1.0):';
  Prompts[2] := 'Pole mode (0 = South-Pole tangent sphere, 1 = North-Pole conformal dome):';
  Prompts[3] := 'Orient forward to spherical outward normal (1 = yes, 0 = no):';
  Values[0] := '0.0';
  Values[1] := '1.0';
  Values[2] := '0';
  Values[3] := '1';

  if InputQuery('3D Inverse Stereographic Conformal Sphere Deform (Ctrl+Alt+Shift+'')', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    Alpha := Clamped(StrToFloatDefDot(Trim(Values[1]), 1.0), 0.0, 1.0);
    NorthPole := StrToIntDef(Trim(Values[2]), 0) <> 0;
    OrientNorm := StrToIntDef(Trim(Values[3]), 1) <> 0;
    StereographicDeformSelection(R, Alpha, NorthPole, OrientNorm);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnCatalanSurface(
  const ScaleRadius, TurnsU, WidthV: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnCatalanSurface(
      ScaleRadius, TurnsU, WidthV, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnCatalanSurfaceDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleA, TurnsU, WidthV: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Catalan minimal surface.');
    Exit;
  end;

  Prompts[0] := 'Catalan scale radius A (0 = auto from selection):';
  Prompts[1] := 'Longitudinal cycloid turns W:';
  Prompts[2] := 'Transverse hyperbolic width V_max:';
  Prompts[3] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = Catalan surface normal):';
  Values[0] := '0.0';
  Values[1] := '1.0';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Arrange on 3D Catalan Minimal Surface (Ctrl+Alt+Shift+[)', Prompts, Values) then
  begin
    ScaleA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsU := StrToFloatDefDot(Trim(Values[1]), 1.0);
    WidthV := StrToFloatDefDot(Trim(Values[2]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnCatalanSurface(ScaleA, TurnsU, WidthV, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInCylindricalHarmonic(
  const BaseRadius, RadialAmp, VerticalAmp: Single;
  const RadialFreqM, VerticalFreqN, OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInCylindricalHarmonic(
      BaseRadius, RadialAmp, VerticalAmp, RadialFreqM, VerticalFreqN, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInCylindricalHarmonicDialog;
var
  Prompts: array[0..5] of string;
  Values: array[0..5] of string;
  BaseR, RadAmp, VertAmp: Single;
  FreqM, FreqN, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a cylindrical harmonic crown wave ring.');
    Exit;
  end;

  Prompts[0] := 'Base ring radius R (0 = auto from selection):';
  Prompts[1] := 'Radial petal wave amplitude A_r:';
  Prompts[2] := 'Vertical crown wave amplitude A_y:';
  Prompts[3] := 'Radial petal frequency m:';
  Prompts[4] := 'Vertical crown frequency n:';
  Prompts[5] := 'Orientation (0 = keep, 1 = analytical wave tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.0';
  Values[2] := '2.0';
  Values[3] := '3';
  Values[4] := '3';
  Values[5] := '1';

  if InputQuery('Arrange in 3D Cylindrical Harmonic / Crown Wave Ring (Ctrl+Alt+Shift+])', Prompts, Values) then
  begin
    BaseR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    RadAmp := StrToFloatDefDot(Trim(Values[1]), 0.0);
    VertAmp := StrToFloatDefDot(Trim(Values[2]), 2.0);
    FreqM := Max(0, StrToIntDef(Trim(Values[3]), 3));
    FreqN := Max(0, StrToIntDef(Trim(Values[4]), 3));
    OrientMode := Clamped(StrToIntDef(Trim(Values[5]), 1), 0, 2);
    ArrangeSelectionInCylindricalHarmonic(BaseR, RadAmp, VertAmp, FreqM, FreqN, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnDupinCyclide(
  const MajorRadiusA, MinorRadiusB, TubeRadiusD, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnDupinCyclide(
      MajorRadiusA, MinorRadiusB, TubeRadiusD, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnDupinCyclideDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  MajA, MinB, TubeD, TurnsW: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Dupin cyclide.');
    Exit;
  end;

  Prompts[0] := 'Major cyclide radius A (0 = auto from selection):';
  Prompts[1] := 'Minor cyclide radius B (0 = auto 0.85*A):';
  Prompts[2] := 'Tube thickness parameter D (0 = auto 0.45*A):';
  Prompts[3] := 'Poloidal winding turns W:';
  Prompts[4] := 'Orientation (0 = keep, 1 = cyclide tangent, 2 = cyclide surface normal):';
  Values[0] := '0.0';
  Values[1] := '0.0';
  Values[2] := '0.0';
  Values[3] := '2.0';
  Values[4] := '1';

  if InputQuery('Arrange on 3D Dupin Cyclide / Horn Torus (Ctrl+Alt+Shift+,)', Prompts, Values) then
  begin
    MajA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    MinB := StrToFloatDefDot(Trim(Values[1]), 0.0);
    TubeD := StrToFloatDefDot(Trim(Values[2]), 0.0);
    TurnsW := StrToFloatDefDot(Trim(Values[3]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionOnDupinCyclide(MajA, MinB, TubeD, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnBourSurface(
  const ScaleRadius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnBourSurface(
      ScaleRadius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnBourSurfaceDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  ScaleS, TurnsW: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on an Edmond Bour minimal surface.');
    Exit;
  end;

  Prompts[0] := 'Bour minimal surface scale radius S (0 = auto from selection):';
  Prompts[1] := 'Angular turns W across polar surface:';
  Prompts[2] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = Weierstrass-Enneper normal):';
  Values[0] := '0.0';
  Values[1] := '2.0';
  Values[2] := '1';

  if InputQuery('Arrange on 3D Edmond Bour Minimal Surface (Ctrl+Alt+Shift+.)', Prompts, Values) then
  begin
    ScaleS := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsW := StrToFloatDefDot(Trim(Values[1]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionOnBourSurface(ScaleS, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInLimaconCurve(
  const LoopRadiusA, OffsetB, CrestHeight: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInLimaconCurve(
      LoopRadiusA, OffsetB, CrestHeight, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInLimaconCurveDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  LoopA, OffB, CrestH: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a Pascal Limacon curve.');
    Exit;
  end;

  Prompts[0] := 'Limacon loop cosine amplitude A (0 = auto from selection):';
  Prompts[1] := 'Radial offset B (0 = auto 0.5*A Trisectrix inner loop):';
  Prompts[2] := 'Vertical 3D crest / wave height H:';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical limacon tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.0';
  Values[2] := '0.0';
  Values[3] := '1';

  if InputQuery('Arrange in 3D Pascal Limacon / Trisectrix Loop Curve (Ctrl+Alt+Shift+/)', Prompts, Values) then
  begin
    LoopA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    OffB := StrToFloatDefDot(Trim(Values[1]), 0.0);
    CrestH := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInLimaconCurve(LoopA, OffB, CrestH, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnHennebergSurface(
  const ScaleRadius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnHennebergSurface(
      ScaleRadius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnHennebergSurfaceDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  ScaleS, TurnsW: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Henneberg minimal surface.');
    Exit;
  end;

  Prompts[0] := 'Henneberg minimal surface scale S (0 = auto from selection):';
  Prompts[1] := 'Azimuthal turns W across surface:';
  Prompts[2] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = Henneberg surface normal):';
  Values[0] := '0.0';
  Values[1] := '1.0';
  Values[2] := '1';

  if InputQuery('Arrange on 3D Henneberg Minimal Surface (Ctrl+Alt+Shift+=)', Prompts, Values) then
  begin
    ScaleS := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsW := StrToFloatDefDot(Trim(Values[1]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionOnHennebergSurface(ScaleS, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnSphericalEpicycloid(
  const Radius: Single;
  const CuspsK: Integer;
  const ConeAngleDeg: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnSphericalEpicycloid(
      Radius, CuspsK, ConeAngleDeg, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnSphericalEpicycloidDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  R, ConeDeg: Single;
  CuspsK, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a spherical epicycloid seam curve.');
    Exit;
  end;

  Prompts[0] := 'Sphere radius R (0 = auto from selection):';
  Prompts[1] := 'Number of epicycloid lobes / cusps k:';
  Prompts[2] := 'Max latitude cone angle omega (degrees):';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical seam tangent, 2 = outward sphere normal):';
  Values[0] := '0.0';
  Values[1] := '2';
  Values[2] := '45.0';
  Values[3] := '1';

  if InputQuery('Arrange on 3D Spherical Epicycloid Seam Curve (Ctrl+Alt+Shift+~)', Prompts, Values) then
  begin
    R := StrToFloatDefDot(Trim(Values[0]), 0.0);
    CuspsK := Max(1, StrToIntDef(Trim(Values[1]), 2));
    ConeDeg := StrToFloatDefDot(Trim(Values[2]), 45.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnSphericalEpicycloid(R, CuspsK, ConeDeg, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInTalbotCurve(
  const MajorRadiusA, EccentricityF, CrestHeight: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInTalbotCurve(
      MajorRadiusA, EccentricityF, CrestHeight, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInTalbotCurveDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  MajA, EccF, CrestH: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a Talbot negative-pedal curve.');
    Exit;
  end;

  Prompts[0] := 'Talbot curve scale radius A (0 = auto from selection):';
  Prompts[1] := 'Eccentricity parameter F (e.g. 0.5 smooth, 0.75 cusped):';
  Prompts[2] := 'Vertical 3D crest / wave height H:';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical Talbot tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.5';
  Values[2] := '0.0';
  Values[3] := '1';

  if InputQuery('Arrange in 3D Talbot Negative-Pedal Curve (Ctrl+Alt+Shift+1)', Prompts, Values) then
  begin
    MajA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    EccF := StrToFloatDefDot(Trim(Values[1]), 0.5);
    CrestH := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInTalbotCurve(MajA, EccF, CrestH, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnKuenSurface(
  const ScaleRadius, Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnKuenSurface(
      ScaleRadius, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnKuenSurfaceDialog;
var
  Prompts: array[0..2] of string;
  Values: array[0..2] of string;
  ScaleS, TurnsW: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Kuen pseudospherical surface.');
    Exit;
  end;

  Prompts[0] := 'Kuen pseudospherical surface scale S (0 = auto from selection):';
  Prompts[1] := 'Loop winding turns W:';
  Prompts[2] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = Kuen surface normal):';
  Values[0] := '0.0';
  Values[1] := '1.0';
  Values[2] := '1';

  if InputQuery('Arrange on 3D Theodor Kuen Pseudospherical Surface (Ctrl+Alt+Shift+2)', Prompts, Values) then
  begin
    ScaleS := StrToFloatDefDot(Trim(Values[0]), 0.0);
    TurnsW := StrToFloatDefDot(Trim(Values[1]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[2]), 1), 0, 2);
    ArrangeSelectionOnKuenSurface(ScaleS, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnRichmondSurface(
  const ScaleRadius: Single;
  const OrderM: Integer;
  const Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnRichmondSurface(
      ScaleRadius, OrderM, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnRichmondSurfaceDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleS, TurnsW: Single;
  OrderM, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Richmond minimal surface.');
    Exit;
  end;

  Prompts[0] := 'Richmond minimal surface scale S (0 = auto from selection):';
  Prompts[1] := 'Planar-end symmetry order m (1..8):';
  Prompts[2] := 'Angular turns W across surface:';
  Prompts[3] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = Weierstrass-Enneper normal):';
  Values[0] := '0.0';
  Values[1] := '2';
  Values[2] := '1.0';
  Values[3] := '1';

  if InputQuery('Arrange on 3D Herbert Richmond Minimal Surface (Ctrl+Alt+Shift+3)', Prompts, Values) then
  begin
    ScaleS := StrToFloatDefDot(Trim(Values[0]), 0.0);
    OrderM := Clamped(StrToIntDef(Trim(Values[1]), 2), 1, 8);
    TurnsW := StrToFloatDefDot(Trim(Values[2]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionOnRichmondSurface(ScaleS, OrderM, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInDevilsCurve(
  const ScaleRadius, LobeRatioK, CrestHeight: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInDevilsCurve(
      ScaleRadius, LobeRatioK, CrestHeight, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInDevilsCurveDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  ScaleA, LobeK, CrestH: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a Devil''s Curve / Maltese Cross.');
    Exit;
  end;

  Prompts[0] := 'Devil''s curve scale radius A (0 = auto from selection):';
  Prompts[1] := '4-lobe Maltese cross modulation K (0.0 to 0.98):';
  Prompts[2] := 'Vertical 3D crest / wave height H:';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical curve tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.8';
  Values[2] := '0.0';
  Values[3] := '1';

  if InputQuery('Arrange in 3D Devil''s Curve / Maltese Cross (Ctrl+Alt+Shift+4)', Prompts, Values) then
  begin
    ScaleA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    LobeK := Clamped(StrToFloatDefDot(Trim(Values[1]), 0.8), -0.98, 0.98);
    CrestH := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInDevilsCurve(ScaleA, LobeK, CrestH, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnPluckerConoid(
  const ScaleRadius: Single;
  const FoldsN: Integer;
  const FoldHeight: Single;
  const Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnPluckerConoid(
      ScaleRadius, FoldsN, FoldHeight, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnPluckerConoidDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  ScaleR, FoldH, TurnsW: Single;
  FoldsN, OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a Plucker Conoid surface.');
    Exit;
  end;

  Prompts[0] := 'Plucker conoid scale radius R (0 = auto from selection):';
  Prompts[1] := 'Fold symmetry order n (1..8, 2 = classic Plucker conoid):';
  Prompts[2] := 'Vertical fold amplitude height H:';
  Prompts[3] := 'Azimuthal spiral turns W:';
  Prompts[4] := 'Orientation (0 = keep, 1 = trajectory tangent, 2 = exact ruled surface normal):';
  Values[0] := '0.0';
  Values[1] := '2';
  Values[2] := '3.0';
  Values[3] := '1.0';
  Values[4] := '1';

  if InputQuery('Arrange on 3D Plucker Ruled Conoid Surface (Ctrl+Alt+Shift+6)', Prompts, Values) then
  begin
    ScaleR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    FoldsN := Clamped(StrToIntDef(Trim(Values[1]), 2), 1, 8);
    FoldH := StrToFloatDefDot(Trim(Values[2]), 3.0);
    TurnsW := StrToFloatDefDot(Trim(Values[3]), 1.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionOnPluckerConoid(ScaleR, FoldsN, FoldH, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionOnSuperellipsoid(
  const Radii: TVector3;
  const EastWestExp: Single;
  const NorthSouthExp: Single;
  const Turns: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedOnSuperellipsoid(
      Radii, EastWestExp, NorthSouthExp, Turns, OrientMode);
end;

procedure TDesignFrame.ShowArrangeOnSuperellipsoidDialog;
var
  Prompts: array[0..4] of string;
  Values: array[0..4] of string;
  RadR, E1, E2, TurnsW: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange on a 3D Superellipsoid.');
    Exit;
  end;

  Prompts[0] := 'Superellipsoid uniform radius R (0 = auto from selection):';
  Prompts[1] := 'East-West exponent e1 (0.1..5.0; 0.5 = squircle, 1 = sphere, 2 = octahedron):';
  Prompts[2] := 'North-South exponent e2 (0.1..5.0; 0.5 = pillow, 1 = sphere, 2 = pinch):';
  Prompts[3] := 'Azimuthal spiral turns W:';
  Prompts[4] := 'Orientation (0 = keep, 1 = exact Barr dual surface normal, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.5';
  Values[2] := '0.5';
  Values[3] := '2.0';
  Values[4] := '1';

  if InputQuery('Arrange on 3D Alan Barr Superellipsoid (Ctrl+Alt+Shift+7)', Prompts, Values) then
  begin
    RadR := StrToFloatDefDot(Trim(Values[0]), 0.0);
    E1 := Clamped(StrToFloatDefDot(Trim(Values[1]), 0.5), 0.1, 5.0);
    E2 := Clamped(StrToFloatDefDot(Trim(Values[2]), 0.5), 0.1, 5.0);
    TurnsW := StrToFloatDefDot(Trim(Values[3]), 2.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[4]), 1), 0, 2);
    ArrangeSelectionOnSuperellipsoid(Vector3(RadR, RadR, RadR), E1, E2, TurnsW, OrientMode);
  end;
end;

procedure TDesignFrame.ArrangeSelectionInGeronoLemniscate(
  const LobeRadiusA: Single;
  const LobeWidthB: Single;
  const SaddleHeight: Single;
  const OrientMode: Integer);
begin
  if TransformManipulate <> nil then
    TransformManipulate.ArrangeSelectedInGeronoLemniscate(
      LobeRadiusA, LobeWidthB, SaddleHeight, OrientMode);
end;

procedure TDesignFrame.ShowArrangeInGeronoLemniscateDialog;
var
  Prompts: array[0..3] of string;
  Values: array[0..3] of string;
  LobeA, LobeB, SaddleH: Single;
  OrientMode: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 TCastleTransform components to arrange in a Gerono Lemniscate / Besace Curve.');
    Exit;
  end;

  Prompts[0] := 'Gerono lemniscate lobe radius A (0 = auto from selection):';
  Prompts[1] := 'Figure-eight transverse width B (0 = match A):';
  Prompts[2] := 'Vertical 3D Besace parabolic saddle height H:';
  Prompts[3] := 'Orientation (0 = keep, 1 = analytical Gerono tangent, 2 = outward radial):';
  Values[0] := '0.0';
  Values[1] := '0.0';
  Values[2] := '0.0';
  Values[3] := '1';

  if InputQuery('Arrange in 3D Gerono Lemniscate / Besace Curve (Ctrl+Alt+Shift+8)', Prompts, Values) then
  begin
    LobeA := StrToFloatDefDot(Trim(Values[0]), 0.0);
    LobeB := StrToFloatDefDot(Trim(Values[1]), 0.0);
    SaddleH := StrToFloatDefDot(Trim(Values[2]), 0.0);
    OrientMode := Clamped(StrToIntDef(Trim(Values[3]), 1), 0, 2);
    ArrangeSelectionInGeronoLemniscate(LobeA, LobeB, SaddleH, OrientMode);
  end;
end;

procedure TDesignFrame.StopPilotTransform;
var
  SavedName: String;
  WasModified: Boolean;
begin
  if FPilotTransform = nil then Exit;

  SavedName := FPilotTransform.Name;
  WasModified := FPilotModified;
  FPilotTransform := nil;
  FPilotModified := false;

  if ButtonPilotTransform <> nil then
    ButtonPilotTransform.Caption := 'Pilot Transform';

  if WasModified then
    ModifiedOutsideObjectInspector('Pilot Transform: ' + SavedName, ucHigh);
end;

procedure TDesignFrame.TogglePilotTransform;
var
  V: TCastleViewport;
  T: TCastleTransform;
  TPos, TDir, TUp: TVector3;
begin
  if FPilotTransform <> nil then
  begin
    StopPilotTransform;
    Exit;
  end;

  V := CurrentViewport;
  T := CurrentTransform;
  if (V = nil) or (V.InternalCamera = nil) or (T = nil) then Exit;

  FPilotTransform := T;
  FPilotModified := false;
  T.GetWorldView(TPos, TDir, TUp);
  V.InternalCamera.SetWorldView(TPos, TDir, TUp);

  if ButtonPilotTransform <> nil then
    ButtonPilotTransform.Caption := 'Stop Pilot (' + T.Name + ')';

  FShowStatisticsToolbar := true;
  if ButtonShowStats <> nil then
    ButtonShowStats.Down := true;
end;

procedure TDesignFrame.ButtonPilotTransformClick(Sender: TObject);
begin
  TogglePilotTransform;
end;

procedure TDesignFrame.AimSelectionAtPrimaryOrCursor;
var
  V: TCastleViewport;
  RayOrigin, RayDirection, HitPoint, WorldDelta: TVector3;
begin
  if TransformManipulate = nil then Exit;

  if TransformManipulate.SelectedCount >= 2 then
  begin
    TransformManipulate.AimSelectedAtPrimary;
    Exit;
  end;

  if TransformManipulate.SelectedCount = 1 then
  begin
    V := CurrentViewport;
    if (V <> nil) and (CastleControl <> nil) and (CastleControl.Container <> nil) then
    begin
      V.PositionToRay(CastleControl.Container.MousePosition, true, RayOrigin, RayDirection);
      if TransformManipulate.MeasureRayDistanceFromSelected(
           RayOrigin, RayDirection, HitPoint, WorldDelta) >= 0 then
        TransformManipulate.LookAtWorldPoint(HitPoint);
    end;
  end;
end;

procedure TDesignFrame.ButtonAimAtTargetClick(Sender: TObject);
begin
  AimSelectionAtPrimaryOrCursor;
end;


{%MainUnit castletransformmanipulate.pas}
{
  Copyright 2020-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Parametric 3D Curves, Minimal Surfaces & Non-Linear Spatial Deformers
  on TCastleTransformManipulate. }

function TCastleTransformManipulate.ArrangeSelectedInCircle(
  const Radius: Single; const TotalAngleDeg: Single;
  const OrientToCenter: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, NewPos, CurDir, CurUp, NewDir, NewUp, GravityUp, Side: TVector3;
  EffRadius, SumDist, AngleStepRad, Angle, SinA, CosA: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmPrimarySelected then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    EffRadius := Radius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffRadius := SumDist / Count;
    if EffRadius < 1e-4 then
      EffRadius := 5.0;
  end;

  if SameValue(Abs(TotalAngleDeg), 360.0, 1e-3) or (Abs(TotalAngleDeg) >= 360.0) then
    AngleStepRad := DegToRad(TotalAngleDeg) / Count
  else
    AngleStepRad := DegToRad(TotalAngleDeg) / (Count - 1);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Angle := I * AngleStepRad;
    SinCos(Angle, SinA, CosA);

    CurPos := GetTransformWorkingPos(T);
    NewPos := Vector3(
      CenterPos.X + SinA * EffRadius,
      CurPos.Y,
      CenterPos.Z + CosA * EffRadius);

    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientToCenter then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurPos, CurDir, CurUp)
      else
      begin
        CurPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      NewDir := Vector3(CenterPos.X - CurPos.X, 0, CenterPos.Z - CurPos.Z);
      if not NewDir.IsZero(1e-5) then
      begin
        NewDir := NewDir.Normalize;
        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(NewDir, GravityUp);
        if Side.IsZero(1e-4) then
          Side := TVector3.CrossProduct(NewDir, CurUp);
        if Side.IsZero(1e-4) then
          Side := Vector3(1, 0, 0);
        NewUp := TVector3.CrossProduct(Side, NewDir).Normalize;

        if (not TVector3.Equals(NewDir, CurDir)) or
           (not TVector3.Equals(NewUp, CurUp)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurPos, NewDir, NewUp)
          else
            T.SetView(CurPos, NewDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInGrid(
  const ColumnsX, RowsZ: Integer; const Spacing: TVector3;
  const CenterGrid: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, A, Count, ColsX, EffRowsZ, LayerSize, LayersY, UsedCols, UsedRows: Integer;
  LayerIdx, Rem, RowZ, ColX: Integer;
  T: TCastleTransform;
  BBox: TBox3D;
  MaxExtent, EffSpacing, GridSpan, OriginPos, CurPos, NewPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if ColumnsX > 0 then
    ColsX := ColumnsX
  else
    ColsX := Max(1, Ceil(Sqrt(Count)));

  if RowsZ > 0 then
    EffRowsZ := RowsZ
  else
    EffRowsZ := Max(1, Ceil(Count / ColsX));

  LayerSize := Max(1, ColsX * EffRowsZ);
  LayersY := Max(1, Ceil(Count / LayerSize));

  MaxExtent := TVector3.Zero;
  for I := 0 to Count - 1 do
  begin
    if Items[I].HasWorldTransform then
      BBox := Items[I].WorldBoundingBox
    else
      BBox := Items[I].BoundingBox;
    if not BBox.IsEmpty then
      for A := 0 to 2 do
        if BBox.Size[A] > MaxExtent[A] then
          MaxExtent.Data[A] := BBox.Size[A];
  end;

  for A := 0 to 2 do
  begin
    if Spacing[A] > 0 then
      EffSpacing.Data[A] := Spacing[A]
    else if MaxExtent[A] > 1e-4 then
      EffSpacing.Data[A] := MaxExtent[A] * 1.25
    else
      EffSpacing.Data[A] := 2.0;
  end;

  UsedCols := Min(Count, ColsX);
  UsedRows := Min(EffRowsZ, Max(1, Ceil(Count / ColsX)));
  GridSpan := Vector3(
    (UsedCols - 1) * EffSpacing.X,
    (LayersY - 1) * EffSpacing.Y,
    (UsedRows - 1) * EffSpacing.Z);

  if CenterGrid then
    OriginPos := SelectionWorkingCenter - GridSpan * 0.5
  else
    OriginPos := GetTransformWorkingPos(Items[0]);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    LayerIdx := I div LayerSize;
    Rem := I mod LayerSize;
    RowZ := Rem div ColsX;
    ColX := Rem mod ColsX;

    NewPos := OriginPos + Vector3(
      ColX * EffSpacing.X,
      LayerIdx * EffSpacing.Y,
      RowZ * EffSpacing.Z);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ScaleSelectedPositionsFromPivot(
  const Factor: TVector3): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  PivotPos, CurPos, NewPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmPrimarySelected then
    PivotPos := GetTransformWorkingPos(Items[0])
  else
    PivotPos := SelectionWorkingCenter;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    NewPos := PivotPos + (CurPos - PivotPos) * Factor;
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ResetSelectedTransform(
  const ResetTrans, ResetRot, ResetScale: Boolean): Boolean;
var
  I: Integer;
  T: TCastleTransform;
begin
  Result := false;
  if (not ResetTrans) and (not ResetRot) and (not ResetScale) then Exit;
  if SelectedCount = 0 then Exit;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if T = nil then Continue;

    if ResetTrans and (not TVector3.Equals(T.Translation, TVector3.Zero)) then
    begin
      T.Translation := TVector3.Zero;
      Result := true;
    end;

    if ResetRot and (not SameValue(T.Rotation.W, 0.0, 1e-5)) then
    begin
      T.Rotation := Vector4(0, 1, 0, 0);
      Result := true;
    end;

    if ResetScale and (not TVector3.Equals(T.Scale, Vector3(1, 1, 1))) then
    begin
      T.Scale := Vector3(1, 1, 1);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedAlongLine(
  const StartWorldPos, EndWorldPos: TVector3;
  const OrientAlongLine: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  Factor: Single;
  CurPos, NewPos, LineDir, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
  HasLineDir: Boolean;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  LineDir := EndWorldPos - StartWorldPos;
  HasLineDir := not LineDir.IsZero(1e-5);
  if HasLineDir then
    LineDir := LineDir.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    NewPos := Lerp(Factor, StartWorldPos, EndWorldPos);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientAlongLine and HasLineDir then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      if T.World <> nil then
        GravityUp := T.World.GravityUp
      else
        GravityUp := Vector3(0, 1, 0);

      Side := TVector3.CrossProduct(LineDir, GravityUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(LineDir, CurUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(LineDir, Vector3(0, 0, 1));
      if Side.IsZero(1e-4) then
        Side := Vector3(1, 0, 0);
      NewUp := TVector3.CrossProduct(Side, LineDir).Normalize;

      if (not TVector3.Equals(LineDir, CurDir)) or
         (not TVector3.Equals(NewUp, CurUp)) then
      begin
        if T.HasWorldTransform then
          T.SetWorldView(CurWorldPos, LineDir, NewUp)
        else
          T.SetView(CurWorldPos, LineDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedBetweenEndpoints(
  const OrientAlongLine: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  StartPos, EndPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  StartPos := GetTransformWorkingPos(Items[0]);
  EndPos := GetTransformWorkingPos(Items[Count - 1]);
  Result := ArrangeSelectedAlongLine(StartPos, EndPos, OrientAlongLine);
end;

function TCastleTransformManipulate.SeparateOverlappingSelected(
  const MinPadding: Single; const HorizontalOnly: Boolean;
  const MaxIterations: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, J, Iter, Count, ActualMaxIter, BestAxis: Integer;
  T: TCastleTransform;
  BoxA, BoxB: TBox3D;
  CenterA, CenterB, PushVec, PosA, PosB: TVector3;
  OverlapX, OverlapY, OverlapZ, BestOverlap, SignDir, HalfPush, Pad: Single;
  AnyMovedInPass: Boolean;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  Pad := Max(0.0, MinPadding);
  ActualMaxIter := Max(1, MaxIterations);

  for Iter := 1 to ActualMaxIter do
  begin
    AnyMovedInPass := false;
    for I := 0 to Count - 2 do
      for J := I + 1 to Count - 1 do
      begin
        if Items[I].HasWorldTransform then
          BoxA := Items[I].WorldBoundingBox
        else
          BoxA := Items[I].BoundingBox;

        if Items[J].HasWorldTransform then
          BoxB := Items[J].WorldBoundingBox
        else
          BoxB := Items[J].BoundingBox;

        if BoxA.IsEmpty or BoxB.IsEmpty then Continue;

        OverlapX := Min(BoxA.Data[1].X, BoxB.Data[1].X) - Max(BoxA.Data[0].X, BoxB.Data[0].X) + Pad;
        if OverlapX <= 1e-4 then Continue;

        OverlapZ := Min(BoxA.Data[1].Z, BoxB.Data[1].Z) - Max(BoxA.Data[0].Z, BoxB.Data[0].Z) + Pad;
        if OverlapZ <= 1e-4 then Continue;

        OverlapY := Min(BoxA.Data[1].Y, BoxB.Data[1].Y) - Max(BoxA.Data[0].Y, BoxB.Data[0].Y) + Pad;
        if OverlapY <= 1e-4 then Continue;

        CenterA := BoxA.Center;
        CenterB := BoxB.Center;

        if HorizontalOnly then
        begin
          if OverlapX <= OverlapZ then
          begin
            BestAxis := 0;
            BestOverlap := OverlapX;
          end else
          begin
            BestAxis := 2;
            BestOverlap := OverlapZ;
          end;
        end else
        begin
          BestAxis := 0;
          BestOverlap := OverlapX;
          if OverlapY < BestOverlap then
          begin
            BestAxis := 1;
            BestOverlap := OverlapY;
          end;
          if OverlapZ < BestOverlap then
          begin
            BestAxis := 2;
            BestOverlap := OverlapZ;
          end;
        end;

        if CenterB[BestAxis] > CenterA[BestAxis] + 1e-4 then
          SignDir := 1.0
        else if CenterB[BestAxis] < CenterA[BestAxis] - 1e-4 then
          SignDir := -1.0
        else if J > I then
          SignDir := 1.0
        else
          SignDir := -1.0;

        HalfPush := 0.5 * BestOverlap * SignDir;
        PushVec := TVector3.Zero;
        PushVec.Data[BestAxis] := HalfPush;

        PosA := GetTransformWorkingPos(Items[I]);
        PosB := GetTransformWorkingPos(Items[J]);
        SetTransformWorkingPos(Items[I], PosA - PushVec);
        SetTransformWorkingPos(Items[J], PosB + PushVec);

        AnyMovedInPass := true;
        Result := true;
      end;

    if not AnyMovedInPass then
      Break;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ApplyProgressiveTransformSelected(
  const StartScale, EndScale: TVector3; const ApplyScaleGradient: Boolean;
  const Axis: T3DAxis; const StepAngleRad: Single): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  Factor, AngleRad: Single;
  NewScale, AxisVec: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;
  if (not ApplyScaleGradient) and SameValue(StepAngleRad, 0.0, 1e-6) then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  AxisVec := TVector3.One[Axis];

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);

    if ApplyScaleGradient then
    begin
      NewScale := Lerp(Factor, StartScale, EndScale);
      if (Abs(NewScale.X) >= 1e-4) and
         (Abs(NewScale.Y) >= 1e-4) and
         (Abs(NewScale.Z) >= 1e-4) and
         (not TVector3.Equals(NewScale, T.Scale)) then
      begin
        T.Scale := NewScale;
        Result := true;
      end;
    end;

    if (I > 0) and (not SameValue(StepAngleRad, 0.0, 1e-6)) then
    begin
      AngleRad := Single(I) * StepAngleRad;
      if FCoordSpace = csWorld then
        T.Rotation := (
          QuatFromAxisAngle(AxisVec, AngleRad, true) *
          QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle
      else
        T.Rotation := (
          QuatFromAxisAngle(T.Rotation, true) *
          QuatFromAxisAngle(AxisVec, AngleRad, true)).ToAxisAngle;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedAlongWaypoints(
  const Waypoints: array of TVector3; const OrientAlongPath: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  CumDist: array of Single;
  I, SegIdx, Count, WCount: Integer;
  T: TCastleTransform;
  TotalLen, TargetDist, SegLen, SegT: Single;
  CurPos, NewPos, SegDir, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
  HasSegDir: Boolean;
begin
  Result := false;
  WCount := Length(Waypoints);
  if (SelectedCount < 2) or (WCount < 2) then Exit;

  if WCount = 2 then
    Exit(ArrangeSelectedAlongLine(Waypoints[0], Waypoints[1], OrientAlongPath));

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  SetLength(CumDist, WCount);
  CumDist[0] := 0.0;
  for I := 1 to WCount - 1 do
    CumDist[I] := CumDist[I - 1] + PointsDistance(Waypoints[I - 1], Waypoints[I]);
  TotalLen := CumDist[WCount - 1];

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    if TotalLen <= 1e-6 then
    begin
      NewPos := Waypoints[0];
      HasSegDir := false;
      SegDir := Vector3(0, 0, -1);
    end else
    begin
      TargetDist := (Single(I) / Single(Count - 1)) * TotalLen;
      SegIdx := 0;
      while (SegIdx < WCount - 2) and (CumDist[SegIdx + 1] < TargetDist) do
        Inc(SegIdx);

      SegLen := CumDist[SegIdx + 1] - CumDist[SegIdx];
      if SegLen > 1e-6 then
        SegT := Clamped((TargetDist - CumDist[SegIdx]) / SegLen, 0.0, 1.0)
      else
        SegT := 0.0;

      NewPos := Lerp(SegT, Waypoints[SegIdx], Waypoints[SegIdx + 1]);
      SegDir := Waypoints[SegIdx + 1] - Waypoints[SegIdx];
      HasSegDir := not SegDir.IsZero(1e-5);
      if HasSegDir then
        SegDir := SegDir.Normalize;
    end;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientAlongPath and HasSegDir then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      if T.World <> nil then
        GravityUp := T.World.GravityUp
      else
        GravityUp := Vector3(0, 1, 0);

      Side := TVector3.CrossProduct(SegDir, GravityUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(SegDir, CurUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(SegDir, Vector3(0, 0, 1));
      if Side.IsZero(1e-4) then
        Side := Vector3(1, 0, 0);
      NewUp := TVector3.CrossProduct(Side, SegDir).Normalize;

      if (not TVector3.Equals(SegDir, CurDir)) or
         (not TVector3.Equals(NewUp, CurUp)) then
      begin
        if T.HasWorldTransform then
          T.SetWorldView(CurWorldPos, SegDir, NewUp)
        else
          T.SetView(CurWorldPos, SegDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInHelix(
  const StartRadius, EndRadius, HeightSpan: Single; const Turns: Single;
  const OrientToCenter: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, NewPos, CurDir, CurUp, NewDir, NewUp, GravityUp, Side: TVector3;
  EffStartR, EffEndR, EffTurns, Factor, CurRadius, BaseY, Angle, SinA, CosA, SumDist: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmPrimarySelected then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if StartRadius > 0 then
    EffStartR := StartRadius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffStartR := SumDist / Count;
    if EffStartR < 1e-4 then
      EffStartR := 5.0;
  end;

  if EndRadius >= 0 then
    EffEndR := EndRadius
  else
    EffEndR := EffStartR;

  if SameValue(Turns, 0.0, 1e-5) then
    EffTurns := 1.0
  else
    EffTurns := Turns;

  if FPivotMode = pmPrimarySelected then
    BaseY := CenterPos.Y
  else
    BaseY := CenterPos.Y - 0.5 * HeightSpan;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    CurRadius := Lerp(Factor, EffStartR, EffEndR);
    Angle := Factor * EffTurns * 2.0 * Pi;
    SinCos(Angle, SinA, CosA);

    CurPos := GetTransformWorkingPos(T);
    NewPos := Vector3(
      CenterPos.X + SinA * CurRadius,
      BaseY + Factor * HeightSpan,
      CenterPos.Z + CosA * CurRadius);

    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientToCenter then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurPos, CurDir, CurUp)
      else
      begin
        CurPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      NewDir := Vector3(CenterPos.X - CurPos.X, 0, CenterPos.Z - CurPos.Z);
      if not NewDir.IsZero(1e-5) then
      begin
        NewDir := NewDir.Normalize;
        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(NewDir, GravityUp);
        if Side.IsZero(1e-4) then
          Side := TVector3.CrossProduct(NewDir, CurUp);
        if Side.IsZero(1e-4) then
          Side := Vector3(1, 0, 0);
        NewUp := TVector3.CrossProduct(Side, NewDir).Normalize;

        if (not TVector3.Equals(NewDir, CurDir)) or
           (not TVector3.Equals(NewUp, CurUp)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurPos, NewDir, NewUp)
          else
            T.SetView(CurPos, NewDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.CenterSelectedOriginOnChildren(
  const UseBottomCenter: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  DirectChildren: array of TCastleTransform;
  ChildOrigWorldPos: array of TVector3;
  I, J, Count, DirectChildCount: Integer;
  ParentT, ChildT: TCastleTransform;
  ChildrenWorldBox, ChildBox: TBox3D;
  TargetWorldOrigin, CurParentWorldPos: TVector3;
begin
  Result := false;
  if SelectedCount = 0 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    ParentT := Boxes[I].Parent;
    if (ParentT <> nil) and (not IsDescendantOfAnySelected(ParentT)) then
    begin
      Items[Count] := ParentT;
      Inc(Count);
    end;
  end;

  for I := 0 to Count - 1 do
  begin
    ParentT := Items[I];
    SetLength(DirectChildren, ParentT.Count);
    SetLength(ChildOrigWorldPos, ParentT.Count);
    DirectChildCount := 0;
    ChildrenWorldBox := TBox3D.Empty;
    for J := 0 to ParentT.Count - 1 do
    begin
      ChildT := ParentT[J];
      if (ChildT = nil) or (csTransient in ChildT.ComponentStyle) then Continue;
      DirectChildren[DirectChildCount] := ChildT;
      ChildOrigWorldPos[DirectChildCount] := GetTransformWorkingPos(ChildT);
      ChildBox := ChildT.WorldBoundingBox;
      if not ChildBox.IsEmpty then
        ChildrenWorldBox.Include(ChildBox)
      else
        ChildrenWorldBox.Include(ChildOrigWorldPos[DirectChildCount]);
      Inc(DirectChildCount);
    end;

    if (DirectChildCount = 0) or ChildrenWorldBox.IsEmpty then Continue;

    TargetWorldOrigin := ChildrenWorldBox.Center;
    if UseBottomCenter then
      TargetWorldOrigin.Y := ChildrenWorldBox.Data[0].Y;

    CurParentWorldPos := GetTransformWorkingPos(ParentT);
    if not TVector3.Equals(TargetWorldOrigin, CurParentWorldPos, 1e-5) then
    begin
      SetTransformWorkingPos(ParentT, TargetWorldOrigin);
      for J := 0 to DirectChildCount - 1 do
        SetTransformWorkingPos(DirectChildren[J], ChildOrigWorldPos[J]);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInBezierArch(
  const StartWorldPos, ControlWorldPos, EndWorldPos: TVector3;
  const OrientAlongCurve: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  Factor, OneMinusT: Single;
  CurPos, NewPos, Tangent, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    OneMinusT := 1.0 - Factor;

    NewPos :=
      (StartWorldPos * (OneMinusT * OneMinusT)) +
      (ControlWorldPos * (2.0 * OneMinusT * Factor)) +
      (EndWorldPos * (Factor * Factor));

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientAlongCurve then
    begin
      Tangent :=
        ((ControlWorldPos - StartWorldPos) * (2.0 * OneMinusT)) +
        ((EndWorldPos - ControlWorldPos) * (2.0 * Factor));
      if Tangent.IsZero(1e-5) then
        Tangent := EndWorldPos - StartWorldPos;

      if not Tangent.IsZero(1e-5) then
      begin
        Tangent := Tangent.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(Tangent, GravityUp);
        if Side.IsZero(1e-4) then
          Side := TVector3.CrossProduct(Tangent, CurUp);
        if Side.IsZero(1e-4) then
          Side := TVector3.CrossProduct(Tangent, Vector3(0, 0, 1));
        if Side.IsZero(1e-4) then
          Side := Vector3(1, 0, 0);
        NewUp := TVector3.CrossProduct(Side, Tangent).Normalize;

        if (not TVector3.Equals(Tangent, CurDir)) or
           (not TVector3.Equals(NewUp, CurUp)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, Tangent, NewUp)
          else
            T.SetView(CurWorldPos, Tangent, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInParabolicArchBetweenEndpoints(
  const ApexHeightOffset: Single; const OrientAlongCurve: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  StartPos, EndPos, MidPos, ControlPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  StartPos := GetTransformWorkingPos(Items[0]);
  EndPos := GetTransformWorkingPos(Items[Count - 1]);
  MidPos := Lerp(0.5, StartPos, EndPos);
  { For quadratic Bezier B(0.5) = 0.25*P0 + 0.5*P1 + 0.25*P2 = MidPos + 0.5*(P1 - MidPos),
    so setting P1 = MidPos + (0, 2 * ApexHeightOffset, 0) makes the curve pass through
    MidPos + (0, ApexHeightOffset, 0) at t = 0.5. }
  ControlPos := MidPos + Vector3(0, 2.0 * ApexHeightOffset, 0);
  Result := ArrangeSelectedInBezierArch(StartPos, ControlPos, EndPos, OrientAlongCurve);
end;

function TCastleTransformManipulate.ArrangeSelectedOnSphere(
  const Radius, MinElevationDeg, MaxElevationDeg: Single;
  const OrientOutward: Boolean): Boolean;
const
  GoldenAngleRad = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, NewPos, DirVec, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
  EffRadius, SumDist, MinSinY, MaxSinY, ActualMinSin, ActualMaxSin, Factor, SinY, CosY, Theta, SinT, CosT: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmPrimarySelected then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    EffRadius := Radius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
    EffRadius := SumDist / Count;
    if EffRadius < 1e-4 then
      EffRadius := 5.0;
  end;

  MinSinY := Sin(DegToRad(Clamped(MinElevationDeg, -90.0, 90.0)));
  MaxSinY := Sin(DegToRad(Clamped(MaxElevationDeg, -90.0, 90.0)));
  ActualMinSin := Min(MinSinY, MaxSinY);
  ActualMaxSin := Max(MinSinY, MaxSinY);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    SinY := Clamped(Lerp(Factor, ActualMinSin, ActualMaxSin), -1.0, 1.0);
    CosY := Sqrt(Max(0.0, 1.0 - Sqr(SinY)));
    Theta := Single(I) * GoldenAngleRad;
    SinCos(Theta, SinT, CosT);

    DirVec := Vector3(CosT * CosY, SinY, SinT * CosY);
    NewPos := CenterPos + DirVec * EffRadius;
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientOutward and (not DirVec.IsZero(1e-5)) then
    begin
      DirVec := DirVec.Normalize;
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      if T.World <> nil then
        GravityUp := T.World.GravityUp
      else
        GravityUp := Vector3(0, 1, 0);

      Side := TVector3.CrossProduct(DirVec, GravityUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(DirVec, CurUp);
      if Side.IsZero(1e-4) then
        Side := TVector3.CrossProduct(DirVec, Vector3(0, 0, 1));
      if Side.IsZero(1e-4) then
        Side := Vector3(1, 0, 0);
      NewUp := TVector3.CrossProduct(Side, DirVec).Normalize;

      if (not TVector3.Equals(DirVec, CurDir)) or
         (not TVector3.Equals(NewUp, CurUp)) then
      begin
        if T.HasWorldTransform then
          T.SetWorldView(CurWorldPos, DirVec, NewUp)
        else
          T.SetView(CurWorldPos, DirVec, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ScaleSelectedGroupAroundPivot(
  const Factor: TVector3; const ScaleSizes: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  PivotPos, CurPos, NewPos, NewScale: TVector3;
begin
  Result := false;
  if SelectedCount = 0 then Exit;
  if (Abs(Factor.X) < 1e-4) or (Abs(Factor.Y) < 1e-4) or (Abs(Factor.Z) < 1e-4) then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count = 0 then Exit;

  if (Count >= 2) and (FPivotMode = pmSelectionCenter) then
    PivotPos := SelectionWorkingCenter
  else
    PivotPos := GetTransformWorkingPos(Items[0]);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    if Count >= 2 then
    begin
      CurPos := GetTransformWorkingPos(T);
      NewPos := PivotPos + (CurPos - PivotPos) * Factor;
      if not TVector3.Equals(NewPos, CurPos) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;
    end;

    if ScaleSizes then
    begin
      NewScale := T.Scale * Factor;
      if not TVector3.Equals(NewScale, T.Scale) then
      begin
        T.Scale := NewScale;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSineWave(
  const StartWorldPos, EndWorldPos: TVector3;
  const Amplitude: Single; const Cycles: Single;
  const WaveAxis: T3DAxis;
  const OrientAlongWave: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  Factor, Phase: Single;
  BasePos, WaveOffset, NewPos, CurPos: TVector3;
  Tangent, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    Phase := 2.0 * Pi * Cycles * Factor;
    BasePos := Lerp(Factor, StartWorldPos, EndWorldPos);
    WaveOffset := TVector3.Zero;
    WaveOffset.Data[WaveAxis] := Amplitude * Sin(Phase);
    NewPos := BasePos + WaveOffset;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientAlongWave then
    begin
      Tangent := EndWorldPos - StartWorldPos;
      Tangent.Data[WaveAxis] := Tangent.Data[WaveAxis] +
        Amplitude * 2.0 * Pi * Cycles * Cos(Phase);
      if not Tangent.IsZero(1e-5) then
      begin
        Tangent := Tangent.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;
        GravityUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(Tangent, GravityUp)) > 0.99 then
          GravityUp := Vector3(0, 0, 1);
        Side := TVector3.CrossProduct(Tangent, GravityUp);
        if not Side.IsZero(1e-5) then
        begin
          Side := Side.Normalize;
          NewUp := TVector3.CrossProduct(Side, Tangent).Normalize;
          if (not TVector3.Equals(CurDir, Tangent, 1e-4)) or
             (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
          begin
            if T.HasWorldTransform then
              T.SetWorldView(CurWorldPos, Tangent, NewUp)
            else
              T.SetView(CurWorldPos, Tangent, NewUp);
            Result := true;
          end;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSineWaveBetweenEndpoints(
  const Amplitude: Single; const Cycles: Single;
  const WaveAxis: T3DAxis;
  const OrientAlongWave: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  StartPos, EndPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  StartPos := GetTransformWorkingPos(Items[0]);
  EndPos := GetTransformWorkingPos(Items[Count - 1]);
  Result := ArrangeSelectedInSineWave(StartPos, EndPos, Amplitude, Cycles,
    WaveAxis, OrientAlongWave);
end;

function TCastleTransformManipulate.ArrangeSelectedInEllipse(
  const RadiusX, RadiusZ: Single; const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, NewPos, TargetDir, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
  EffRadiusX, EffRadiusZ, SumDist, Angle: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  SumDist := 0;
  for I := 0 to Count - 1 do
  begin
    CurPos := GetTransformWorkingPos(Items[I]);
    SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
  end;
  SumDist := SumDist / Count;
  if SumDist < 1e-4 then
    SumDist := 2.0;

  EffRadiusX := RadiusX;
  if EffRadiusX <= 0 then
    EffRadiusX := SumDist;
  EffRadiusZ := RadiusZ;
  if EffRadiusZ <= 0 then
    EffRadiusZ := SumDist;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Angle := (2.0 * Pi * Single(I)) / Single(Count);
    NewPos := Vector3(
      CenterPos.X + Cos(Angle) * EffRadiusX,
      CurPos.Y,
      CenterPos.Z + Sin(Angle) * EffRadiusZ
    );

    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      if OrientMode = 1 then
        TargetDir := Vector3(CenterPos.X - NewPos.X, 0, CenterPos.Z - NewPos.Z)
      else
        TargetDir := Vector3(-Sin(Angle) * EffRadiusX, 0, Cos(Angle) * EffRadiusZ);

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;
        GravityUp := Vector3(0, 1, 0);
        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if not Side.IsZero(1e-5) then
        begin
          Side := Side.Normalize;
          NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;
          if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
             (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
          begin
            if T.HasWorldTransform then
              T.SetWorldView(CurWorldPos, TargetDir, NewUp)
            else
              T.SetView(CurWorldPos, TargetDir, NewUp);
            Result := true;
          end;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ReverseSelectedPositions(
  const ReverseRotations: Boolean; const ReverseScales: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  OrigWorldPos: array of TVector3;
  OrigRot: array of TVector4;
  OrigWorldDir, OrigWorldUp: array of TVector3;
  OrigScale: array of TVector3;
  I, MirrorIdx, Count: Integer;
  T: TCastleTransform;
  DummyPos, CurWorldPos, CurDir, CurUp: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  SetLength(OrigWorldPos, Count);
  SetLength(OrigRot, Count);
  SetLength(OrigWorldDir, Count);
  SetLength(OrigWorldUp, Count);
  SetLength(OrigScale, Count);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    OrigWorldPos[I] := GetTransformWorkingPos(T);
    OrigRot[I] := T.Rotation;
    if T.HasWorldTransform then
      T.GetWorldView(DummyPos, OrigWorldDir[I], OrigWorldUp[I])
    else
    begin
      OrigWorldDir[I] := T.Direction;
      OrigWorldUp[I] := T.Up;
    end;
    OrigScale[I] := T.Scale;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    MirrorIdx := Count - 1 - I;
    if I = MirrorIdx then Continue;

    if not TVector3.Equals(OrigWorldPos[MirrorIdx], OrigWorldPos[I]) then
    begin
      SetTransformWorkingPos(T, OrigWorldPos[MirrorIdx]);
      Result := true;
    end;

    if ReverseRotations then
    begin
      if T.Parent = Items[MirrorIdx].Parent then
      begin
        if not TVector4.Equals(OrigRot[MirrorIdx], T.Rotation) then
        begin
          T.Rotation := OrigRot[MirrorIdx];
          Result := true;
        end;
      end else
      begin
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;
        if (not TVector3.Equals(CurDir, OrigWorldDir[MirrorIdx], 1e-4)) or
           (not TVector3.Equals(CurUp, OrigWorldUp[MirrorIdx], 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, OrigWorldDir[MirrorIdx], OrigWorldUp[MirrorIdx])
          else
            T.SetView(CurWorldPos, OrigWorldDir[MirrorIdx], OrigWorldUp[MirrorIdx]);
          Result := true;
        end;
      end;
    end;

    if ReverseScales then
    begin
      if not TVector3.Equals(OrigScale[MirrorIdx], T.Scale) then
      begin
        T.Scale := OrigScale[MirrorIdx];
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInPhyllotaxisDisk(
  const OuterRadius: Single; const OrientMode: Integer): Boolean;
const
  GoldenAngleRad = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, NewPos, TargetDir, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
  EffRadius, SumDist, Dist, Angle, SinA, CosA: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  if OuterRadius > 0 then
    EffRadius := OuterRadius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := Max(SumDist, Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z));
    end;
    EffRadius := SumDist;
    if EffRadius < 1e-4 then
      EffRadius := 6.0;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Dist := EffRadius * Sqrt(Single(I) / Single(Count - 1));
    Angle := Single(I) * GoldenAngleRad;
    SinCos(Angle, SinA, CosA);
    NewPos := Vector3(
      CenterPos.X + CosA * Dist,
      CurPos.Y,
      CenterPos.Z + SinA * Dist
    );

    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      if I = 0 then
        TargetDir := Vector3(Cos(GoldenAngleRad), 0, Sin(GoldenAngleRad))
      else
        TargetDir := Vector3(NewPos.X - CenterPos.X, 0, NewPos.Z - CenterPos.Z);
      if OrientMode = 1 then
        TargetDir := -TargetDir;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;
        GravityUp := Vector3(0, 1, 0);
        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if not Side.IsZero(1e-5) then
        begin
          Side := Side.Normalize;
          NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;
          if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
             (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
          begin
            if T.HasWorldTransform then
              T.SetWorldView(CurWorldPos, TargetDir, NewUp)
            else
              T.SetView(CurWorldPos, TargetDir, NewUp);
            Result := true;
          end;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInStaircase(
  const StartWorldPos, EndWorldPos: TVector3;
  const CurveExponent: Single;
  const OrientHorizontallyAlongRun: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  EffExp, Factor, HeightFactor: Single;
  CurPos, NewPos, HorizDir, CurWorldPos, CurDir, CurUp, GravityUp, Side, NewUp: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  EffExp := Max(0.05, CurveExponent);
  HorizDir := Vector3(EndWorldPos.X - StartWorldPos.X, 0, EndWorldPos.Z - StartWorldPos.Z);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    if Factor <= 0.0 then
      HeightFactor := 0.0
    else if Factor >= 1.0 then
      HeightFactor := 1.0
    else
      HeightFactor := Power(Factor, EffExp);

    NewPos := Vector3(
      Lerp(Factor, StartWorldPos.X, EndWorldPos.X),
      Lerp(HeightFactor, StartWorldPos.Y, EndWorldPos.Y),
      Lerp(Factor, StartWorldPos.Z, EndWorldPos.Z)
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientHorizontallyAlongRun and (not HorizDir.IsZero(1e-5)) then
    begin
      HorizDir := HorizDir.Normalize;
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;
      GravityUp := Vector3(0, 1, 0);
      Side := TVector3.CrossProduct(HorizDir, GravityUp);
      if not Side.IsZero(1e-5) then
      begin
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, HorizDir).Normalize;
        if (not TVector3.Equals(CurDir, HorizDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, HorizDir, NewUp)
          else
            T.SetView(CurWorldPos, HorizDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInStaircaseBetweenEndpoints(
  const CurveExponent: Single;
  const OrientHorizontallyAlongRun: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  StartPos, EndPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  StartPos := GetTransformWorkingPos(Items[0]);
  EndPos := GetTransformWorkingPos(Items[Count - 1]);
  Result := ArrangeSelectedInStaircase(StartPos, EndPos, CurveExponent,
    OrientHorizontallyAlongRun);
end;

function TCastleTransformManipulate.ScaleSelectedRadialDistanceXZ(
  const RadialFactor: Single): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  PivotPos, CurPos, NewPos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmSelectionCenter then
    PivotPos := SelectionWorkingCenter
  else
    PivotPos := GetTransformWorkingPos(Items[0]);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    NewPos := Vector3(
      PivotPos.X + (CurPos.X - PivotPos.X) * RadialFactor,
      CurPos.Y,
      PivotPos.Z + (CurPos.Z - PivotPos.Z) * RadialFactor
    );
    if not TVector3.Equals(NewPos, CurPos) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnTorus(
  const MajorRadius, MinorRadius: Single;
  const MinorTurns: Single; const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TubeCenter, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ActualMajor, ActualMinor, SumDist, Theta, Phi, RingR: Single;
  SinTheta, CosTheta, SinPhi, CosPhi, DTheta, DPhi: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  ActualMajor := MajorRadius;
  if ActualMajor <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    ActualMajor := SumDist / Count;
    if ActualMajor < 1e-3 then
      ActualMajor := 10.0;
  end;

  ActualMinor := MinorRadius;
  if ActualMinor < 0 then
    ActualMinor := 0.25 * ActualMajor;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    Phi := (2.0 * Pi * MinorTurns * I) / Count;
    SinCos(Theta, SinTheta, CosTheta);
    SinCos(Phi, SinPhi, CosPhi);

    RingR := ActualMajor + ActualMinor * CosPhi;
    TargetPos := Vector3(
      CenterPos.X + RingR * CosTheta,
      CenterPos.Y + ActualMinor * SinPhi,
      CenterPos.Z + RingR * SinTheta
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientMode in [1, 2] then
    begin
      TargetDir := TVector3.Zero;
      if OrientMode = 1 then
      begin
        TubeCenter := Vector3(
          CenterPos.X + ActualMajor * CosTheta,
          CenterPos.Y,
          CenterPos.Z + ActualMajor * SinTheta
        );
        TargetDir := TargetPos - TubeCenter;
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(CosPhi * CosTheta, SinPhi, CosPhi * SinTheta);
      end else
      begin
        DTheta := 2.0 * Pi;
        DPhi := 2.0 * Pi * MinorTurns;
        TargetDir := Vector3(
          -ActualMinor * SinPhi * DPhi * CosTheta - RingR * SinTheta * DTheta,
          ActualMinor * CosPhi * DPhi,
          -ActualMinor * SinPhi * DPhi * SinTheta + RingR * CosTheta * DTheta
        );
      end;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInZigzag(
  const StartWorldPos, EndWorldPos: TVector3;
  const LateralOffset: Single; const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  LineDelta, LineDir, GravityUp, SideVec, BasePos, TargetPos, CurPos: TVector3;
  TargetDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  Factor, SignVal: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  LineDelta := EndWorldPos - StartWorldPos;
  if Items[0].World <> nil then
    GravityUp := Items[0].World.GravityUp
  else
    GravityUp := Vector3(0, 1, 0);

  if not LineDelta.IsZero(1e-5) then
  begin
    LineDir := LineDelta.Normalize;
    SideVec := TVector3.CrossProduct(LineDir, GravityUp);
    if SideVec.IsZero(1e-5) then
      SideVec := TVector3.CrossProduct(LineDir, Vector3(0, 0, 1));
    if SideVec.IsZero(1e-5) then
      SideVec := Vector3(1, 0, 0)
    else
      SideVec := SideVec.Normalize;
  end else
  begin
    LineDir := Vector3(0, 0, -1);
    SideVec := Vector3(1, 0, 0);
  end;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Factor := Single(I) / Single(Count - 1);
    if Odd(I) then
      SignVal := -1.0
    else
      SignVal := 1.0;

    BasePos := Lerp(Factor, StartWorldPos, EndWorldPos);
    TargetPos := BasePos + (SideVec * (SignVal * LateralOffset));
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientMode in [1, 2] then
    begin
      if OrientMode = 1 then
        TargetDir := LineDir
      else
        TargetDir := -SideVec * SignVal;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInZigzagBetweenEndpoints(
  const LateralOffset: Single; const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, Count, NonEmptyCount: Integer;
  T: TCastleTransform;
  StartPos, EndPos: TVector3;
  ActualOffset, SumDiag: Single;
  Box: TBox3D;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  StartPos := GetTransformWorkingPos(Items[0]);
  EndPos := GetTransformWorkingPos(Items[Count - 1]);
  ActualOffset := LateralOffset;
  if ActualOffset <= 0 then
  begin
    SumDiag := 0;
    NonEmptyCount := 0;
    for I := 0 to Count - 1 do
    begin
      if Items[I].HasWorldTransform then
        Box := Items[I].WorldBoundingBox
      else
        Box := Items[I].BoundingBox;
      if not Box.IsEmpty then
      begin
        SumDiag := SumDiag + Box.AverageSize(false, 0);
        Inc(NonEmptyCount);
      end;
    end;
    if NonEmptyCount > 0 then
      ActualOffset := Max(0.5, SumDiag / NonEmptyCount)
    else
      ActualOffset := 2.0;
  end;

  Result := ArrangeSelectedInZigzag(StartPos, EndPos, ActualOffset, OrientMode);
end;

function TCastleTransformManipulate.NormalizeSelectedSizes(
  const PreserveAspectRatio: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Sizes: array of TVector3;
  Diags: array of Single;
  I, Count, ValidCount: Integer;
  T: TCastleTransform;
  Box: TBox3D;
  BoxSize, AvgSize, NewScale, RatioVec: TVector3;
  Diag, AvgDiag, Ratio: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  SetLength(Sizes, FMaxSelectedCount);
  SetLength(Diags, FMaxSelectedCount);
  Count := 0;
  ValidCount := 0;
  AvgSize := TVector3.Zero;
  AvgDiag := 0;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if T.HasWorldTransform then
        Box := T.WorldBoundingBox
      else
        Box := T.BoundingBox;
      if not Box.IsEmpty then
      begin
        BoxSize := Box.Size;
        Diag := BoxSize.Length;
        if Diag > 1e-5 then
        begin
          Items[ValidCount] := T;
          Sizes[ValidCount] := BoxSize;
          Diags[ValidCount] := Diag;
          AvgSize := AvgSize + BoxSize;
          AvgDiag := AvgDiag + Diag;
          Inc(ValidCount);
        end;
      end;
      Inc(Count);
    end;
  end;

  if (Count < 2) or (ValidCount < 2) then Exit;

  AvgSize := AvgSize / Single(ValidCount);
  AvgDiag := AvgDiag / Single(ValidCount);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    if PreserveAspectRatio then
    begin
      Ratio := AvgDiag / Diags[I];
      NewScale := T.Scale * Ratio;
    end else
    begin
      RatioVec := Vector3(1.0, 1.0, 1.0);
      if Sizes[I].X > 1e-5 then RatioVec.X := AvgSize.X / Sizes[I].X;
      if Sizes[I].Y > 1e-5 then RatioVec.Y := AvgSize.Y / Sizes[I].Y;
      if Sizes[I].Z > 1e-5 then RatioVec.Z := AvgSize.Z / Sizes[I].Z;
      NewScale := T.Scale * RatioVec;
    end;

    if not TVector3.Equals(NewScale, T.Scale) then
    begin
      T.Scale := NewScale;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInLissajous(
  const RadiusX, RadiusZ: Single;
  const FreqX: Single; const FreqZ: Single;
  const VerticalAmplitude: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffRx, EffRz, EffWx, EffWz, Theta, AvgExtent: Single;
  BBox: TBox3D;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  AvgExtent := 0.0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
      BBox := T.WorldBoundingBox;
      if not BBox.IsEmpty then
        AvgExtent := AvgExtent + BBox.AverageSize(false, 1.0);
    end;
  end;

  if ValidCount < 2 then
    Exit;

  if AvgExtent > 1e-4 then
    AvgExtent := (AvgExtent / ValidCount) * 1.5
  else
    AvgExtent := 3.0;

  EffRx := RadiusX;
  if EffRx <= 1e-4 then
    EffRx := Max(2.0, AvgExtent * ValidCount / (2.0 * Pi));

  EffRz := RadiusZ;
  if EffRz <= 1e-4 then
    EffRz := EffRx * 0.5;

  EffWx := FreqX;
  if Abs(EffWx) <= 1e-4 then
    EffWx := 1.0;

  EffWz := FreqZ;
  if Abs(EffWz) <= 1e-4 then
    EffWz := 2.0;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / ValidCount;

    TargetPos := CenterPos + Vector3(
      EffRx * Sin(EffWx * Theta),
      VerticalAmplitude * Cos(EffWx * Theta),
      EffRz * Sin(EffWz * Theta)
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientMode in [1, 2] then
    begin
      if OrientMode = 1 then
      begin
        TargetDir := CenterPos - TargetPos;
        TargetDir.Y := 0.0;
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(0.0, 0.0, -1.0);
      end else
      begin
        TargetDir := Vector3(
          EffRx * EffWx * Cos(EffWx * Theta),
          -VerticalAmplitude * EffWx * Sin(EffWx * Theta),
          EffRz * EffWz * Cos(EffWz * Theta)
        );
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(0.0, 0.0, -1.0);
      end;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCatenary(
  const StartWorldPos, EndWorldPos: TVector3;
  const SagDepth: Single;
  const OrientAlongCurve: Boolean): Boolean;
const
  CatenaryK = 1.5;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  ChordVec, TargetPos, CurPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ParamT, ParamU, CoshK, Denom, SagFactor, dSdt: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;

  if ValidCount < 2 then
    Exit;

  ChordVec := EndWorldPos - StartWorldPos;
  CoshK := Cosh(CatenaryK);
  Denom := CoshK - 1.0;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    ParamT := Single(I) / Single(ValidCount - 1);
    ParamU := 2.0 * ParamT - 1.0;
    if Denom > 1e-6 then
      SagFactor := (CoshK - Cosh(CatenaryK * ParamU)) / Denom
    else
      SagFactor := 1.0 - Sqr(ParamU);

    TargetPos := StartWorldPos + (ChordVec * ParamT) - Vector3(0.0, SagDepth * SagFactor, 0.0);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientAlongCurve then
    begin
      if Denom > 1e-6 then
        dSdt := (-2.0 * CatenaryK * Sinh(CatenaryK * ParamU)) / Denom
      else
        dSdt := -4.0 * ParamU;

      TargetDir := ChordVec - Vector3(0.0, SagDepth * dSdt, 0.0);
      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCatenaryBetweenEndpoints(
  const SagDepth: Single;
  const OrientAlongCurve: Boolean): Boolean;
var
  FirstT, LastT, T: TCastleTransform;
  I, ValidCount: Integer;
  StartWorld, EndWorld: TVector3;
  EffSag, ChordLen: Single;
begin
  Result := false;
  FirstT := nil;
  LastT := nil;
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if FirstT = nil then
        FirstT := T;
      LastT := T;
      Inc(ValidCount);
    end;
  end;

  if (ValidCount < 2) or (FirstT = nil) or (LastT = nil) then
    Exit;

  StartWorld := GetTransformWorkingPos(FirstT);
  EndWorld := GetTransformWorkingPos(LastT);

  EffSag := SagDepth;
  if Abs(EffSag) <= 1e-5 then
  begin
    ChordLen := PointsDistance(StartWorld, EndWorld);
    if ChordLen > 1e-4 then
      EffSag := ChordLen * 0.25
    else
      EffSag := 2.0;
  end;

  Result := ArrangeSelectedInCatenary(StartWorld, EndWorld, EffSag, OrientAlongCurve);
end;

function TCastleTransformManipulate.ProjectSelectedOntoLine(
  const LineStartWorldPos, LineEndWorldPos: TVector3;
  const ClampToSegment: Boolean;
  const OrientAlongLine: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  LineVec, CurPos, TargetPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  LineLenSqr, ParamT: Single;
begin
  Result := false;
  if SelectedCount < 1 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;

  if ValidCount < 1 then
    Exit;

  LineVec := LineEndWorldPos - LineStartWorldPos;
  LineLenSqr := LineVec.LengthSqr;
  if LineLenSqr <= 1e-10 then
    Exit;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    ParamT := TVector3.DotProduct(CurPos - LineStartWorldPos, LineVec) / LineLenSqr;
    if ClampToSegment then
      ParamT := Clamped(ParamT, 0.0, 1.0);

    TargetPos := LineStartWorldPos + (LineVec * ParamT);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientAlongLine then
    begin
      TargetDir := LineVec.Normalize;
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      if T.World <> nil then
        GravityUp := T.World.GravityUp
      else
        GravityUp := Vector3(0, 1, 0);

      Side := TVector3.CrossProduct(TargetDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
      if Side.IsZero(1e-5) then
        Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

      if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        if T.HasWorldTransform then
          T.SetWorldView(CurWorldPos, TargetDir, NewUp)
        else
          T.SetView(CurWorldPos, TargetDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ProjectSelectedOntoLineBetweenEndpoints(
  const ClampToSegment: Boolean;
  const OrientAlongLine: Boolean): Boolean;
var
  FirstT, LastT, T: TCastleTransform;
  I, ValidCount: Integer;
  StartWorld, EndWorld: TVector3;
begin
  Result := false;
  FirstT := nil;
  LastT := nil;
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if FirstT = nil then
        FirstT := T;
      LastT := T;
      Inc(ValidCount);
    end;
  end;

  if (ValidCount < 2) or (FirstT = nil) or (LastT = nil) then
    Exit;

  StartWorld := GetTransformWorkingPos(FirstT);
  EndWorld := GetTransformWorkingPos(LastT);
  Result := ProjectSelectedOntoLine(StartWorld, EndWorld, ClampToSegment, OrientAlongLine);
end;

function TCastleTransformManipulate.ArrangeSelectedInPolygon(
  const Sides: Integer;
  const OuterRadius: Single;
  const InnerRadius: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Vertices: array of TVector3;
  ValidCount, I, NumSides, NumVertices, EdgeIdx, NextEdgeIdx: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffOuter, EffInner, AvgExtent, Angle, R, EdgePos, EdgeFrac: Single;
  BBox: TBox3D;
  StarMode: Boolean;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  AvgExtent := 0.0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
      BBox := T.WorldBoundingBox;
      if not BBox.IsEmpty then
        AvgExtent := AvgExtent + BBox.AverageSize(false, 1.0);
    end;
  end;

  if ValidCount < 2 then
    Exit;

  NumSides := Max(3, Sides);
  if AvgExtent > 1e-4 then
    AvgExtent := (AvgExtent / ValidCount) * 1.5
  else
    AvgExtent := 3.0;

  EffOuter := OuterRadius;
  if EffOuter <= 1e-4 then
    EffOuter := Max(2.0, AvgExtent * ValidCount / (2.0 * Pi));

  StarMode := InnerRadius > 1e-4;
  EffInner := InnerRadius;
  if StarMode then
    NumVertices := NumSides * 2
  else
    NumVertices := NumSides;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  SetLength(Vertices, NumVertices);
  for I := 0 to NumVertices - 1 do
  begin
    Angle := (2.0 * Pi * I) / NumVertices;
    if StarMode and Odd(I) then
      R := EffInner
    else
      R := EffOuter;
    Vertices[I] := CenterPos + Vector3(R * Cos(Angle), 0.0, R * Sin(Angle));
  end;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    EdgePos := (Single(I) * NumVertices) / Single(ValidCount);
    EdgeIdx := Floor(EdgePos) mod NumVertices;
    if EdgeIdx < 0 then
      Inc(EdgeIdx, NumVertices);
    EdgeFrac := EdgePos - Floor(EdgePos);
    NextEdgeIdx := (EdgeIdx + 1) mod NumVertices;

    TargetPos := Lerp(EdgeFrac, Vertices[EdgeIdx], Vertices[NextEdgeIdx]);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientMode in [1, 2] then
    begin
      if OrientMode = 1 then
      begin
        TargetDir := CenterPos - TargetPos;
        TargetDir.Y := 0.0;
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(0.0, 0.0, -1.0);
      end else
      begin
        TargetDir := Vertices[NextEdgeIdx] - Vertices[EdgeIdx];
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(0.0, 0.0, -1.0);
      end;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSpiralVortex(
  const StartRadius, EndRadius: Single;
  const Turns: Single;
  const HeightSpan: Single;
  const Logarithmic: Boolean;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffStartR, EffEndR, EffTurns, ParamT, Theta, CurR, dRdt, dThetadt, SinTheta, CosTheta: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;

  if ValidCount < 2 then
    Exit;

  EffStartR := StartRadius;
  if EffStartR <= 1e-4 then
    EffStartR := 2.0;

  EffEndR := EndRadius;
  if EffEndR <= 1e-4 then
    EffEndR := EffStartR * 4.0;

  EffTurns := Turns;
  if Abs(EffTurns) <= 1e-4 then
    EffTurns := 2.0;

  if FPivotMode = pmSelectionCenter then
    CenterPos := SelectionWorkingCenter
  else
    CenterPos := GetTransformWorkingPos(Items[0]);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    ParamT := Single(I) / Single(ValidCount - 1);
    Theta := 2.0 * Pi * EffTurns * ParamT;
    SinCos(Theta, SinTheta, CosTheta);

    if Logarithmic and (EffStartR > 1e-4) and (EffEndR > 1e-4) then
    begin
      CurR := EffStartR * Power(EffEndR / EffStartR, ParamT);
      dRdt := CurR * Ln(EffEndR / EffStartR);
    end else
    begin
      CurR := Lerp(ParamT, EffStartR, EffEndR);
      dRdt := EffEndR - EffStartR;
    end;

    TargetPos := CenterPos + Vector3(
      CurR * CosTheta,
      HeightSpan * ParamT,
      CurR * SinTheta
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientMode in [1, 2] then
    begin
      if OrientMode = 1 then
      begin
        TargetDir := Vector3(CenterPos.X - TargetPos.X, 0.0, CenterPos.Z - TargetPos.Z);
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(-CosTheta, 0.0, -SinTheta);
      end else
      begin
        dThetadt := 2.0 * Pi * EffTurns;
        TargetDir := Vector3(
          dRdt * CosTheta - CurR * dThetadt * SinTheta,
          HeightSpan,
          dRdt * SinTheta + CurR * dThetadt * CosTheta
        );
        if TargetDir.IsZero(1e-5) then
          TargetDir := Vector3(-SinTheta, 0.0, CosTheta);
      end;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        if T.HasWorldTransform then
          T.GetWorldView(CurWorldPos, CurDir, CurUp)
        else
        begin
          CurWorldPos := T.Translation;
          CurDir := T.Direction;
          CurUp := T.Up;
        end;

        if T.World <> nil then
          GravityUp := T.World.GravityUp
        else
          GravityUp := Vector3(0, 1, 0);

        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(CurWorldPos, TargetDir, NewUp)
          else
            T.SetView(CurWorldPos, TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ProjectSelectedOntoPlane(
  const PlanePoint, PlaneNormal: TVector3;
  const AlignUpToNormal: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  UnitNormal, CurPos, TargetPos, CurWorldPos, CurDir, CurUp, Side, NewDir: TVector3;
  SignedDist: Single;
begin
  Result := false;
  if SelectedCount < 1 then Exit;
  if PlaneNormal.IsZero(1e-6) then Exit;

  UnitNormal := PlaneNormal.Normalize;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;

  if ValidCount < 1 then
    Exit;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    SignedDist := TVector3.DotProduct(CurPos - PlanePoint, UnitNormal);
    TargetPos := CurPos - (UnitNormal * SignedDist);

    if not TVector3.Equals(TargetPos, CurPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if AlignUpToNormal then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurWorldPos, CurDir, CurUp)
      else
      begin
        CurWorldPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      Side := TVector3.CrossProduct(CurDir, UnitNormal);
      if Side.IsZero(1e-5) then
        Side := TVector3.CrossProduct(Vector3(0, 0, -1), UnitNormal);
      if Side.IsZero(1e-5) then
        Side := TVector3.CrossProduct(Vector3(1, 0, 0), UnitNormal);
      Side := Side.Normalize;
      NewDir := TVector3.CrossProduct(UnitNormal, Side).Normalize;

      if (not TVector3.Equals(CurDir, NewDir, 1e-4)) or
         (not TVector3.Equals(CurUp, UnitNormal, 1e-4)) then
      begin
        if T.HasWorldTransform then
          T.SetWorldView(CurWorldPos, NewDir, UnitNormal)
        else
          T.SetView(CurWorldPos, NewDir, UnitNormal);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ProjectSelectedOntoPlaneThreePoints(
  const AlignUpToNormal: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  P0, PMid, PLast, PlaneNormal: TVector3;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;

  if ValidCount < 2 then
    Exit;

  P0 := GetTransformWorkingPos(Items[0]);
  if ValidCount >= 3 then
  begin
    PMid := GetTransformWorkingPos(Items[ValidCount div 2]);
    PLast := GetTransformWorkingPos(Items[ValidCount - 1]);
    PlaneNormal := TVector3.CrossProduct(PMid - P0, PLast - P0);
    if PlaneNormal.IsZero(1e-5) then
      PlaneNormal := Vector3(0, 1, 0)
    else
      PlaneNormal := PlaneNormal.Normalize;
  end else
    PlaneNormal := Vector3(0, 1, 0);

  Result := ProjectSelectedOntoPlane(P0, PlaneNormal, AlignUpToNormal);
end;

function TCastleTransformManipulate.ArrangeSelectedInTorusKnot(
  const MajorRadius, TubeRadius: Single;
  const KnotP: Integer; const KnotQ: Integer;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, EffP, EffQ: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CorePos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffMajorR, EffTubeR, Theta, RTheta, DRTheta, AvgDistXZ, DistXZ: Single;
  SinP, CosP, SinQ, CosQ: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;
  if ValidCount < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffMajorR := MajorRadius;
  if EffMajorR <= 0 then
  begin
    AvgDistXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      DistXZ := Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
      AvgDistXZ := AvgDistXZ + DistXZ;
    end;
    EffMajorR := AvgDistXZ / Single(ValidCount);
    if EffMajorR < 1e-4 then
      EffMajorR := 6.0;
  end;

  EffTubeR := TubeRadius;
  if EffTubeR <= 0 then
    EffTubeR := EffMajorR * 0.35;

  EffP := Max(1, Abs(KnotP));
  EffQ := Max(1, Abs(KnotQ));

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * Single(I)) / Single(ValidCount);
    SinCos(Single(EffP) * Theta, SinP, CosP);
    SinCos(Single(EffQ) * Theta, SinQ, CosQ);

    RTheta := EffMajorR + EffTubeR * CosQ;
    TargetPos := Vector3(
      CenterPos.X + RTheta * CosP,
      CenterPos.Y + EffTubeR * SinQ,
      CenterPos.Z + RTheta * SinP);

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        CorePos := Vector3(
          CenterPos.X + EffMajorR * CosP,
          CenterPos.Y,
          CenterPos.Z + EffMajorR * SinP);
        TargetDir := TargetPos - CorePos;
      end else
      begin
        DRTheta := -Single(EffQ) * EffTubeR * SinQ;
        TargetDir := Vector3(
          DRTheta * CosP - Single(EffP) * RTheta * SinP,
          Single(EffQ) * EffTubeR * CosQ,
          DRTheta * SinP + Single(EffP) * RTheta * CosP);
      end;

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
        begin
          Side := TVector3.CrossProduct(TargetDir, Vector3(0, 0, 1));
          if Side.IsZero(1e-5) then
            Side := TVector3.CrossProduct(TargetDir, Vector3(1, 0, 0));
        end;
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInConcentricRings(
  const FirstRingRadius, RingSpacing, RingRiseY: Single;
  const BaseRingCount: Integer;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, RingIdx, InRingIdx, RingCap, RemainingAfterPrev, ItemsInThisRing: Integer;
  EffBaseCount: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TargetDir, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffR0, EffStepR, RingR, RingY, Theta, AvgDistXZ: Single;
  SinT, CosT: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;
  if ValidCount < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffR0 := FirstRingRadius;
  if EffR0 <= 0 then
  begin
    AvgDistXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      AvgDistXZ := AvgDistXZ + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffR0 := (AvgDistXZ / Single(ValidCount)) * 0.6;
    if EffR0 < 1e-4 then
      EffR0 := 4.0;
  end;

  EffStepR := RingSpacing;
  if EffStepR <= 0 then
    EffStepR := Max(2.0, EffR0 * 0.75);

  EffBaseCount := Max(1, BaseRingCount);

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  RingIdx := 0;
  InRingIdx := 0;
  RemainingAfterPrev := ValidCount;
  RingCap := EffBaseCount;
  ItemsInThisRing := Min(RemainingAfterPrev, RingCap);

  for I := 0 to ValidCount - 1 do
  begin
    if InRingIdx >= ItemsInThisRing then
    begin
      Dec(RemainingAfterPrev, ItemsInThisRing);
      Inc(RingIdx);
      InRingIdx := 0;
      RingCap := EffBaseCount * (RingIdx + 1);
      ItemsInThisRing := Min(RemainingAfterPrev, RingCap);
    end;

    T := Items[I];
    RingR := EffR0 + Single(RingIdx) * EffStepR;
    RingY := CenterPos.Y + Single(RingIdx) * RingRiseY;
    Theta := (2.0 * Pi * Single(InRingIdx)) / Single(Max(1, ItemsInThisRing));
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + RingR * CosT,
      RingY,
      CenterPos.Z + RingR * SinT);

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        TargetDir := Vector3(-CosT, 0.0, -SinT)
      else
        TargetDir := Vector3(CosT, 0.0, SinT);

      if not TargetDir.IsZero(1e-5) then
      begin
        TargetDir := TargetDir.Normalize;
        Side := TVector3.CrossProduct(TargetDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := Vector3(0, 0, 1);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, TargetDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, TargetDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), TargetDir, NewUp);
          Result := true;
        end;
      end;
    end;

    Inc(InRingIdx);
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ProjectSelectedOntoSphere(
  const Radius: Single;
  const OrientOutward: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, Offset, UnitDir, TargetPos, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffRadius, AvgDist: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;
  if ValidCount < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffRadius := Radius;
  if EffRadius <= 0 then
  begin
    AvgDist := 0.0;
    for I := 0 to ValidCount - 1 do
      AvgDist := AvgDist + (GetTransformWorkingPos(Items[I]) - CenterPos).Length;
    EffRadius := AvgDist / Single(ValidCount);
    if EffRadius < 1e-4 then
      EffRadius := 5.0;
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Offset := CurPos - CenterPos;
    if Offset.IsZero(1e-5) then
      UnitDir := Vector3(0, 1, 0)
    else
      UnitDir := Offset.Normalize;

    TargetPos := CenterPos + UnitDir * EffRadius;
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientOutward and T.HasWorldTransform then
    begin
      Side := TVector3.CrossProduct(UnitDir, GravityUp);
      if Side.IsZero(1e-5) then
      begin
        Side := TVector3.CrossProduct(UnitDir, Vector3(0, 0, 1));
        if Side.IsZero(1e-5) then
          Side := TVector3.CrossProduct(UnitDir, Vector3(1, 0, 0));
      end;
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, UnitDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, UnitDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), UnitDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ProjectSelectedOntoCylinder(
  const Radius: Single;
  const OrientOutward: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, UnitDirXZ, TargetPos, GravityUp, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  EffRadius, AvgDistXZ, DistXZ, DX, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  ValidCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[ValidCount] := T;
      Inc(ValidCount);
    end;
  end;
  if ValidCount < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffRadius := Radius;
  if EffRadius <= 0 then
  begin
    AvgDistXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      AvgDistXZ := AvgDistXZ + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffRadius := AvgDistXZ / Single(ValidCount);
    if EffRadius < 1e-4 then
      EffRadius := 5.0;
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    DX := CurPos.X - CenterPos.X;
    DZ := CurPos.Z - CenterPos.Z;
    DistXZ := Hypot(DX, DZ);
    if DistXZ < 1e-5 then
      UnitDirXZ := Vector3(1, 0, 0)
    else
      UnitDirXZ := Vector3(DX / DistXZ, 0.0, DZ / DistXZ);

    TargetPos := Vector3(
      CenterPos.X + UnitDirXZ.X * EffRadius,
      CurPos.Y,
      CenterPos.Z + UnitDirXZ.Z * EffRadius);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientOutward and T.HasWorldTransform then
    begin
      Side := TVector3.CrossProduct(UnitDirXZ, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, UnitDirXZ).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, UnitDirXZ, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), UnitDirXZ, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnCylinder(
  const Radius: Single;
  const HeightSpan: Single;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp,
    CurWorldPos, CurDir, CurUp: TVector3;
  EffRadius, AvgDistXZ, Theta, FracY, SinT, CosT: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffRadius := Abs(Radius);
  if EffRadius < 1e-4 then
  begin
    AvgDistXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      AvgDistXZ := AvgDistXZ + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffRadius := AvgDistXZ / Single(ValidCount);
    if EffRadius < 1e-4 then
      EffRadius := 5.0;
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Theta := Single(I) * GoldenAngle;
    SinCos(Theta, SinT, CosT);
    FracY := (Single(I) / Single(ValidCount - 1)) - 0.5;

    TargetPos := Vector3(
      CenterPos.X + EffRadius * CosT,
      CenterPos.Y + FracY * HeightSpan,
      CenterPos.Z + EffRadius * SinT);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := Vector3(-CosT, 0.0, -SinT)
      else
        LookDir := Vector3(CosT, 0.0, SinT);

      if not LookDir.IsZero(1e-5) then
      begin
        LookDir := LookDir.Normalize;
        Side := TVector3.CrossProduct(LookDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := Vector3(0, 0, 1);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInPyramid(
  const BaseSpacingXZ, LayerRiseY: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, TotalLayers, CapacitySum, LayerIdx, SlotInLayer,
    GridDim, Row, Col: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp,
    CurWorldPos, CurDir, CurUp: TVector3;
  EffSpacing, AvgSizeXZ, EffRiseY, OffsetX, OffsetZ, DistXZ: Single;
  BBox: TBox3D;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffSpacing := Abs(BaseSpacingXZ);
  if EffSpacing < 1e-4 then
  begin
    AvgSizeXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      BBox := Items[I].WorldBoundingBox;
      if not BBox.IsEmpty then
        AvgSizeXZ := AvgSizeXZ + Max(BBox.SizeX, BBox.SizeZ);
    end;
    EffSpacing := AvgSizeXZ / Single(ValidCount);
    if EffSpacing < 1e-4 then
      EffSpacing := 2.0;
  end;

  EffRiseY := LayerRiseY;
  if Abs(EffRiseY) < 1e-4 then
    EffRiseY := EffSpacing;

  // Determine number of pyramid tiers TotalLayers so sum_{L=0..TotalLayers-1} (L+1)^2 >= ValidCount
  TotalLayers := 1;
  CapacitySum := 1;
  while CapacitySum < ValidCount do
  begin
    Inc(TotalLayers);
    CapacitySum := CapacitySum + Sqr(TotalLayers);
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  LayerIdx := 0;
  SlotInLayer := 0;
  for I := 0 to ValidCount - 1 do
  begin
    GridDim := LayerIdx + 1;
    if SlotInLayer >= Sqr(GridDim) then
    begin
      Inc(LayerIdx);
      SlotInLayer := 0;
      GridDim := LayerIdx + 1;
    end;

    Row := SlotInLayer div GridDim;
    Col := SlotInLayer mod GridDim;
    Inc(SlotInLayer);

    OffsetX := (Single(Col) - 0.5 * Single(GridDim - 1)) * EffSpacing;
    OffsetZ := (Single(Row) - 0.5 * Single(GridDim - 1)) * EffSpacing;

    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    TargetPos := Vector3(
      CenterPos.X + OffsetX,
      CenterPos.Y + Single(TotalLayers - 1 - LayerIdx) * EffRiseY,
      CenterPos.Z + OffsetZ);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      DistXZ := Hypot(OffsetX, OffsetZ);
      if DistXZ < 1e-5 then
        LookDir := Vector3(0, 0, -1)
      else if OrientMode = 1 then
        LookDir := Vector3(OffsetX / DistXZ, 0.0, OffsetZ / DistXZ)
      else
        LookDir := Vector3(-OffsetX / DistXZ, 0.0, -OffsetZ / DistXZ);

      LookDir := LookDir.Normalize;
      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ClampSelectedToBox(
  const BoxMin, BoxMax: TVector3;
  const UseObjectBounds: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, Axis: Integer;
  T: TCastleTransform;
  ActualMin, ActualMax, CurPos, TargetPos, DeltaWorld: TVector3;
  ObjBox: TBox3D;
  ObjMin, ObjMax, AllowedSpan, ObjSpan: Single;
begin
  Result := false;
  if SelectedCount < 1 then Exit;

  for Axis := 0 to 2 do
  begin
    ActualMin.Data[Axis] := Min(BoxMin.Data[Axis], BoxMax.Data[Axis]);
    ActualMax.Data[Axis] := Max(BoxMin.Data[Axis], BoxMax.Data[Axis]);
  end;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 1 then Exit;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    TargetPos := CurPos;

    if UseObjectBounds then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
      begin
        DeltaWorld := TVector3.Zero;
        for Axis := 0 to 2 do
        begin
          ObjMin := ObjBox.Data[0].Data[Axis];
          ObjMax := ObjBox.Data[1].Data[Axis];
          ObjSpan := ObjMax - ObjMin;
          AllowedSpan := ActualMax.Data[Axis] - ActualMin.Data[Axis];
          if ObjSpan >= AllowedSpan then
            DeltaWorld.Data[Axis] :=
              0.5 * (ActualMin.Data[Axis] + ActualMax.Data[Axis]) -
              0.5 * (ObjMin + ObjMax)
          else if ObjMin < ActualMin.Data[Axis] then
            DeltaWorld.Data[Axis] := ActualMin.Data[Axis] - ObjMin
          else if ObjMax > ActualMax.Data[Axis] then
            DeltaWorld.Data[Axis] := ActualMax.Data[Axis] - ObjMax;
        end;
        TargetPos := CurPos + DeltaWorld;
      end else
      begin
        for Axis := 0 to 2 do
          TargetPos.Data[Axis] := EnsureRange(
            CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);
      end;
    end else
    begin
      for Axis := 0 to 2 do
        TargetPos.Data[Axis] := EnsureRange(
          CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);
    end;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ClampSelectedToPrimaryBounds(
  const UseObjectBounds: Boolean): Boolean;
var
  PrimaryT, T: TCastleTransform;
  PrimaryBox, ObjBox: TBox3D;
  ActualMin, ActualMax, CurPos, TargetPos, DeltaWorld: TVector3;
  I, Axis: Integer;
  ObjMin, ObjMax, ObjSpan, AllowedSpan: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  PrimaryT := FMainSelected;
  if PrimaryT = nil then
    PrimaryT := Selected[0];
  if PrimaryT = nil then Exit;

  PrimaryBox := PrimaryT.WorldBoundingBox;
  if PrimaryBox.IsEmpty then Exit;

  ActualMin := PrimaryBox.Data[0];
  ActualMax := PrimaryBox.Data[1];

  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or (T = PrimaryT) or IsDescendantOfAnySelected(T) then Continue;

    CurPos := GetTransformWorkingPos(T);
    TargetPos := CurPos;

    if UseObjectBounds then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
      begin
        DeltaWorld := TVector3.Zero;
        for Axis := 0 to 2 do
        begin
          ObjMin := ObjBox.Data[0].Data[Axis];
          ObjMax := ObjBox.Data[1].Data[Axis];
          ObjSpan := ObjMax - ObjMin;
          AllowedSpan := ActualMax.Data[Axis] - ActualMin.Data[Axis];
          if ObjSpan >= AllowedSpan then
            DeltaWorld.Data[Axis] :=
              0.5 * (ActualMin.Data[Axis] + ActualMax.Data[Axis]) -
              0.5 * (ObjMin + ObjMax)
          else if ObjMin < ActualMin.Data[Axis] then
            DeltaWorld.Data[Axis] := ActualMin.Data[Axis] - ObjMin
          else if ObjMax > ActualMax.Data[Axis] then
            DeltaWorld.Data[Axis] := ActualMax.Data[Axis] - ObjMax;
        end;
        TargetPos := CurPos + DeltaWorld;
      end else
      begin
        for Axis := 0 to 2 do
          TargetPos.Data[Axis] := EnsureRange(
            CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);
      end;
    end else
    begin
      for Axis := 0 to 2 do
        TargetPos.Data[Axis] := EnsureRange(
          CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);
    end;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnCone(
  const BaseRadius: Single;
  const TopRadius: Single;
  const HeightSpan: Single;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp,
    CurWorldPos, CurDir, CurUp: TVector3;
  EffBaseR, EffTopR, EffHeight, AvgDistXZ, Theta, SinT, CosT,
    FracT, CurR: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  EffBaseR := BaseRadius;
  if EffBaseR <= 1e-4 then
  begin
    AvgDistXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      AvgDistXZ := AvgDistXZ + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    EffBaseR := (AvgDistXZ / Single(ValidCount)) * 1.25;
    if EffBaseR < 1e-4 then
      EffBaseR := 5.0;
  end;

  EffTopR := Max(0.0, TopRadius);
  EffHeight := HeightSpan;
  if Abs(EffHeight) < 1e-4 then
    EffHeight := Max(4.0, EffBaseR * 1.5);

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    FracT := Single(I) / Single(ValidCount - 1);
    CurR := EffBaseR + (EffTopR - EffBaseR) * FracT;
    Theta := Single(I) * GoldenAngle;
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + CurR * CosT,
      CenterPos.Y + (FracT - 0.5) * EffHeight,
      CenterPos.Z + CurR * SinT);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := Vector3(-CosT, 0.0, -SinT)
      else
        LookDir := Vector3(
          Abs(EffHeight) * CosT,
          EffBaseR - EffTopR,
          Abs(EffHeight) * SinT);

      if not LookDir.IsZero(1e-5) then
      begin
        LookDir := LookDir.Normalize;
        Side := TVector3.CrossProduct(LookDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := Vector3(0, 0, 1);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInHexGrid(
  const Columns: Integer;
  const CellRadius: Single;
  const OrientMode: Integer): Boolean;
const
  Sqrt3 = 1.7320508075688772;
var
  Items: array of TCastleTransform;
  RawX, RawZ: array of Single;
  ValidCount, I, EffCols, Row, Col: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp,
    CurWorldPos, CurDir, CurUp: TVector3;
  EffRadius, AvgSizeXZ, StepX, StepZ, MinX, MaxX, MinZ, MaxZ,
    MidX, MidZ, OffsetX, OffsetZ, DistXZ, AngleRad, SinA, CosA: Single;
  BBox: TBox3D;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  if Columns > 0 then
    EffCols := Columns
  else
    EffCols := Max(1, Ceil(Sqrt(Single(ValidCount))));

  EffRadius := Abs(CellRadius);
  if EffRadius < 1e-4 then
  begin
    AvgSizeXZ := 0.0;
    for I := 0 to ValidCount - 1 do
    begin
      BBox := Items[I].WorldBoundingBox;
      if not BBox.IsEmpty then
        AvgSizeXZ := AvgSizeXZ + Max(BBox.SizeX, BBox.SizeZ);
    end;
    EffRadius := (AvgSizeXZ / Single(ValidCount)) / Sqrt3;
    if EffRadius < 1e-4 then
      EffRadius := 2.0;
  end;

  StepX := Sqrt3 * EffRadius;
  StepZ := 1.5 * EffRadius;

  SetLength(RawX, ValidCount);
  SetLength(RawZ, ValidCount);
  MinX := 0.0;
  MaxX := 0.0;
  MinZ := 0.0;
  MaxZ := 0.0;

  for I := 0 to ValidCount - 1 do
  begin
    Row := I div EffCols;
    Col := I mod EffCols;
    RawX[I] := (Single(Col) + 0.5 * Single(Row mod 2)) * StepX;
    RawZ[I] := Single(Row) * StepZ;
    if I = 0 then
    begin
      MinX := RawX[I];
      MaxX := RawX[I];
      MinZ := RawZ[I];
      MaxZ := RawZ[I];
    end else
    begin
      MinX := Min(MinX, RawX[I]);
      MaxX := Max(MaxX, RawX[I]);
      MinZ := Min(MinZ, RawZ[I]);
      MaxZ := Max(MaxZ, RawZ[I]);
    end;
  end;

  MidX := 0.5 * (MinX + MaxX);
  MidZ := 0.5 * (MinZ + MaxZ);

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    OffsetX := RawX[I] - MidX;
    OffsetZ := RawZ[I] - MidZ;
    TargetPos := Vector3(
      CenterPos.X + OffsetX,
      CenterPos.Y,
      CenterPos.Z + OffsetZ);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        AngleRad := Single(I mod 6) * (Pi / 3.0);
        SinCos(AngleRad, SinA, CosA);
        LookDir := Vector3(SinA, 0.0, -CosA);
      end else
      begin
        DistXZ := Hypot(OffsetX, OffsetZ);
        if DistXZ < 1e-5 then
          LookDir := Vector3(0, 0, -1)
        else
          LookDir := Vector3(OffsetX / DistXZ, 0.0, OffsetZ / DistXZ);
      end;

      LookDir := LookDir.Normalize;
      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.PushSelectedOutsideBox(
  const BoxMin, BoxMax: TVector3;
  const UseObjectBounds: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, Axis, BestAxis: Integer;
  T: TCastleTransform;
  ActualMin, ActualMax, CurPos, TargetPos: TVector3;
  ObjBox: TBox3D;
  Overlaps: Boolean;
  DeltaNeg, DeltaPos, BestDelta: Single;
begin
  Result := false;
  if SelectedCount < 1 then Exit;

  for Axis := 0 to 2 do
  begin
    ActualMin.Data[Axis] := Min(BoxMin.Data[Axis], BoxMax.Data[Axis]);
    ActualMax.Data[Axis] := Max(BoxMin.Data[Axis], BoxMax.Data[Axis]);
  end;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 1 then Exit;

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    TargetPos := CurPos;

    if UseObjectBounds then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
      begin
        Overlaps :=
          (ObjBox.Data[1].X > ActualMin.X + 1e-5) and (ObjBox.Data[0].X < ActualMax.X - 1e-5) and
          (ObjBox.Data[1].Y > ActualMin.Y + 1e-5) and (ObjBox.Data[0].Y < ActualMax.Y - 1e-5) and
          (ObjBox.Data[1].Z > ActualMin.Z + 1e-5) and (ObjBox.Data[0].Z < ActualMax.Z - 1e-5);
        if Overlaps then
        begin
          BestAxis := 0;
          BestDelta := 1e30;
          for Axis := 0 to 2 do
          begin
            DeltaNeg := ActualMin.Data[Axis] - ObjBox.Data[1].Data[Axis];
            DeltaPos := ActualMax.Data[Axis] - ObjBox.Data[0].Data[Axis];
            if Abs(DeltaNeg) < Abs(BestDelta) then
            begin
              BestDelta := DeltaNeg;
              BestAxis := Axis;
            end;
            if Abs(DeltaPos) < Abs(BestDelta) then
            begin
              BestDelta := DeltaPos;
              BestAxis := Axis;
            end;
          end;
          TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
        end;
      end else
      begin
        Overlaps :=
          (CurPos.X > ActualMin.X + 1e-5) and (CurPos.X < ActualMax.X - 1e-5) and
          (CurPos.Y > ActualMin.Y + 1e-5) and (CurPos.Y < ActualMax.Y - 1e-5) and
          (CurPos.Z > ActualMin.Z + 1e-5) and (CurPos.Z < ActualMax.Z - 1e-5);
        if Overlaps then
        begin
          BestAxis := 0;
          BestDelta := 1e30;
          for Axis := 0 to 2 do
          begin
            DeltaNeg := ActualMin.Data[Axis] - CurPos.Data[Axis];
            DeltaPos := ActualMax.Data[Axis] - CurPos.Data[Axis];
            if Abs(DeltaNeg) < Abs(BestDelta) then
            begin
              BestDelta := DeltaNeg;
              BestAxis := Axis;
            end;
            if Abs(DeltaPos) < Abs(BestDelta) then
            begin
              BestDelta := DeltaPos;
              BestAxis := Axis;
            end;
          end;
          TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
        end;
      end;
    end else
    begin
      Overlaps :=
        (CurPos.X > ActualMin.X + 1e-5) and (CurPos.X < ActualMax.X - 1e-5) and
        (CurPos.Y > ActualMin.Y + 1e-5) and (CurPos.Y < ActualMax.Y - 1e-5) and
        (CurPos.Z > ActualMin.Z + 1e-5) and (CurPos.Z < ActualMax.Z - 1e-5);
      if Overlaps then
      begin
        BestAxis := 0;
        BestDelta := 1e30;
        for Axis := 0 to 2 do
        begin
          DeltaNeg := ActualMin.Data[Axis] - CurPos.Data[Axis];
          DeltaPos := ActualMax.Data[Axis] - CurPos.Data[Axis];
          if Abs(DeltaNeg) < Abs(BestDelta) then
          begin
            BestDelta := DeltaNeg;
            BestAxis := Axis;
          end;
          if Abs(DeltaPos) < Abs(BestDelta) then
          begin
            BestDelta := DeltaPos;
            BestAxis := Axis;
          end;
        end;
        TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
      end;
    end;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.PushSelectedOutsidePrimaryBounds(
  const UseObjectBounds: Boolean): Boolean;
var
  PrimaryT, T: TCastleTransform;
  PrimaryBox, ObjBox: TBox3D;
  ActualMin, ActualMax, CurPos, TargetPos: TVector3;
  I, Axis, BestAxis: Integer;
  Overlaps: Boolean;
  DeltaNeg, DeltaPos, BestDelta: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  PrimaryT := FMainSelected;
  if PrimaryT = nil then
    PrimaryT := Selected[0];
  if PrimaryT = nil then Exit;

  PrimaryBox := PrimaryT.WorldBoundingBox;
  if PrimaryBox.IsEmpty then Exit;

  ActualMin := PrimaryBox.Data[0];
  ActualMax := PrimaryBox.Data[1];

  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or (T = PrimaryT) or IsDescendantOfAnySelected(T) then Continue;

    CurPos := GetTransformWorkingPos(T);
    TargetPos := CurPos;

    if UseObjectBounds then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
      begin
        Overlaps :=
          (ObjBox.Data[1].X > ActualMin.X + 1e-5) and (ObjBox.Data[0].X < ActualMax.X - 1e-5) and
          (ObjBox.Data[1].Y > ActualMin.Y + 1e-5) and (ObjBox.Data[0].Y < ActualMax.Y - 1e-5) and
          (ObjBox.Data[1].Z > ActualMin.Z + 1e-5) and (ObjBox.Data[0].Z < ActualMax.Z - 1e-5);
        if Overlaps then
        begin
          BestAxis := 0;
          BestDelta := 1e30;
          for Axis := 0 to 2 do
          begin
            DeltaNeg := ActualMin.Data[Axis] - ObjBox.Data[1].Data[Axis];
            DeltaPos := ActualMax.Data[Axis] - ObjBox.Data[0].Data[Axis];
            if Abs(DeltaNeg) < Abs(BestDelta) then
            begin
              BestDelta := DeltaNeg;
              BestAxis := Axis;
            end;
            if Abs(DeltaPos) < Abs(BestDelta) then
            begin
              BestDelta := DeltaPos;
              BestAxis := Axis;
            end;
          end;
          TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
        end;
      end else
      begin
        Overlaps :=
          (CurPos.X > ActualMin.X + 1e-5) and (CurPos.X < ActualMax.X - 1e-5) and
          (CurPos.Y > ActualMin.Y + 1e-5) and (CurPos.Y < ActualMax.Y - 1e-5) and
          (CurPos.Z > ActualMin.Z + 1e-5) and (CurPos.Z < ActualMax.Z - 1e-5);
        if Overlaps then
        begin
          BestAxis := 0;
          BestDelta := 1e30;
          for Axis := 0 to 2 do
          begin
            DeltaNeg := ActualMin.Data[Axis] - CurPos.Data[Axis];
            DeltaPos := ActualMax.Data[Axis] - CurPos.Data[Axis];
            if Abs(DeltaNeg) < Abs(BestDelta) then
            begin
              BestDelta := DeltaNeg;
              BestAxis := Axis;
            end;
            if Abs(DeltaPos) < Abs(BestDelta) then
            begin
              BestDelta := DeltaPos;
              BestAxis := Axis;
            end;
          end;
          TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
        end;
      end;
    end else
    begin
      Overlaps :=
        (CurPos.X > ActualMin.X + 1e-5) and (CurPos.X < ActualMax.X - 1e-5) and
        (CurPos.Y > ActualMin.Y + 1e-5) and (CurPos.Y < ActualMax.Y - 1e-5) and
        (CurPos.Z > ActualMin.Z + 1e-5) and (CurPos.Z < ActualMax.Z - 1e-5);
      if Overlaps then
      begin
        BestAxis := 0;
        BestDelta := 1e30;
        for Axis := 0 to 2 do
        begin
          DeltaNeg := ActualMin.Data[Axis] - CurPos.Data[Axis];
          DeltaPos := ActualMax.Data[Axis] - CurPos.Data[Axis];
          if Abs(DeltaNeg) < Abs(BestDelta) then
          begin
            BestDelta := DeltaNeg;
            BestAxis := Axis;
          end;
          if Abs(DeltaPos) < Abs(BestDelta) then
          begin
            BestDelta := DeltaPos;
            BestAxis := Axis;
          end;
        end;
        TargetPos.Data[BestAxis] := CurPos.Data[BestAxis] + BestDelta;
      end;
    end;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnCubeFrame(
  const HalfExtents: TVector3;
  const ShellMode: Boolean;
  const OrientMode: Integer): Boolean;
const
  EdgeStarts: array [0..11] of TVector3 = (
    (X: -1; Y: -1; Z: -1), (X:  1; Y: -1; Z: -1), (X:  1; Y: -1; Z:  1), (X: -1; Y: -1; Z:  1),
    (X: -1; Y:  1; Z: -1), (X:  1; Y:  1; Z: -1), (X:  1; Y:  1; Z:  1), (X: -1; Y:  1; Z:  1),
    (X: -1; Y: -1; Z: -1), (X:  1; Y: -1; Z: -1), (X:  1; Y: -1; Z:  1), (X: -1; Y: -1; Z:  1)
  );
  EdgeEnds: array [0..11] of TVector3 = (
    (X:  1; Y: -1; Z: -1), (X:  1; Y: -1; Z:  1), (X: -1; Y: -1; Z:  1), (X: -1; Y: -1; Z: -1),
    (X:  1; Y:  1; Z: -1), (X:  1; Y:  1; Z:  1), (X: -1; Y:  1; Z:  1), (X: -1; Y:  1; Z: -1),
    (X: -1; Y:  1; Z: -1), (X:  1; Y:  1; Z: -1), (X:  1; Y:  1; Z:  1), (X: -1; Y:  1; Z:  1)
  );
var
  Items: array of TCastleTransform;
  ValidCount, I, EdgeIdx, K, IX, IY, IZ, CapCount: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, Ext, P0, P1, EdgeVec, NormPos,
    GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  EdgeLens: array [0..11] of Single;
  TotalPerim, DistAlong, SegLen, Frac: Single;
  ShellPts: array of TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  Ext := Vector3(Abs(HalfExtents.X), Abs(HalfExtents.Y), Abs(HalfExtents.Z));
  if (Ext.X <= 1e-4) and (Ext.Y <= 1e-4) and (Ext.Z <= 1e-4) then
  begin
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]) - CenterPos;
      Ext.X := Max(Ext.X, Abs(CurPos.X));
      Ext.Y := Max(Ext.Y, Abs(CurPos.Y));
      Ext.Z := Max(Ext.Z, Abs(CurPos.Z));
    end;
    if Ext.X <= 1e-4 then Ext.X := 5.0;
    if Ext.Y <= 1e-4 then Ext.Y := 5.0;
    if Ext.Z <= 1e-4 then Ext.Z := 5.0;
  end else
  begin
    if Ext.X <= 1e-4 then Ext.X := Max(Ext.Y, Ext.Z);
    if Ext.Y <= 1e-4 then Ext.Y := Max(Ext.X, Ext.Z);
    if Ext.Z <= 1e-4 then Ext.Z := Max(Ext.X, Ext.Y);
  end;

  if ShellMode then
  begin
    K := 2;
    while (6 * K * K - 12 * K + 8) < ValidCount do
      Inc(K);
    CapCount := 6 * K * K - 12 * K + 8;
    SetLength(ShellPts, CapCount);
    EdgeIdx := 0;
    for IY := 0 to K - 1 do
      for IZ := 0 to K - 1 do
        for IX := 0 to K - 1 do
          if (IX = 0) or (IX = K - 1) or
             (IY = 0) or (IY = K - 1) or
             (IZ = 0) or (IZ = K - 1) then
          begin
            ShellPts[EdgeIdx] := Vector3(
              -1.0 + 2.0 * Single(IX) / Single(K - 1),
              -1.0 + 2.0 * Single(IY) / Single(K - 1),
              -1.0 + 2.0 * Single(IZ) / Single(K - 1));
            Inc(EdgeIdx);
          end;
  end else
  begin
    TotalPerim := 0.0;
    for EdgeIdx := 0 to 11 do
    begin
      P0 := Vector3(EdgeStarts[EdgeIdx].X * Ext.X, EdgeStarts[EdgeIdx].Y * Ext.Y, EdgeStarts[EdgeIdx].Z * Ext.Z);
      P1 := Vector3(EdgeEnds[EdgeIdx].X * Ext.X, EdgeEnds[EdgeIdx].Y * Ext.Y, EdgeEnds[EdgeIdx].Z * Ext.Z);
      EdgeLens[EdgeIdx] := PointsDistance(P0, P1);
      TotalPerim := TotalPerim + EdgeLens[EdgeIdx];
    end;
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);

    if ShellMode then
    begin
      NormPos := ShellPts[I];
      TargetPos := CenterPos + Vector3(NormPos.X * Ext.X, NormPos.Y * Ext.Y, NormPos.Z * Ext.Z);
    end else
    begin
      DistAlong := (Single(I) / Single(ValidCount)) * TotalPerim;
      NormPos := EdgeStarts[0];
      for EdgeIdx := 0 to 11 do
      begin
        SegLen := EdgeLens[EdgeIdx];
        if (DistAlong < SegLen - 1e-5) or (EdgeIdx = 11) then
        begin
          if SegLen > 1e-5 then
            Frac := Clamped(DistAlong / SegLen, 0.0, 1.0)
          else
            Frac := 0.0;
          NormPos := Lerp(Frac, EdgeStarts[EdgeIdx], EdgeEnds[EdgeIdx]);
          Break;
        end;
        DistAlong := Max(0.0, DistAlong - SegLen);
      end;
      TargetPos := CenterPos + Vector3(NormPos.X * Ext.X, NormPos.Y * Ext.Y, NormPos.Z * Ext.Z);
    end;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      EdgeVec := TargetPos - CenterPos;
      if not EdgeVec.IsZero(1e-5) then
      begin
        if OrientMode = 1 then
          LookDir := EdgeVec.Normalize
        else
          LookDir := (-EdgeVec).Normalize;

        Side := TVector3.CrossProduct(LookDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := Vector3(0, 0, 1);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInParaboloidBowl(
  const RimRadius: Single;
  const DepthY: Single;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  ValidCount, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, NormalVec,
    GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  ActualRadius, U, R, Theta, CosT, SinT, SlopeFactor: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 2 then Exit;

  if (PivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  ActualRadius := Abs(RimRadius);
  if ActualRadius <= 1e-4 then
  begin
    for I := 0 to ValidCount - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]) - CenterPos;
      ActualRadius := Max(ActualRadius, Hypot(CurPos.X, CurPos.Z));
    end;
    if ActualRadius <= 1e-4 then
      ActualRadius := 6.0;
  end;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);

    U := (Single(I) + 0.5) / Single(ValidCount);
    R := ActualRadius * Sqrt(U);
    Theta := Single(I) * GoldenAngle;
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + R * CosT,
      CenterPos.Y + DepthY * (U - 0.5),
      CenterPos.Z + R * SinT);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        SlopeFactor := 2.0 * DepthY * R;
        NormalVec := Vector3(
          -SlopeFactor * CosT,
          ActualRadius * ActualRadius,
          -SlopeFactor * SinT);
        if NormalVec.IsZero(1e-5) then
          LookDir := Vector3(0, 1, 0)
        else
          LookDir := NormalVec.Normalize;
      end else
      begin
        NormalVec := Vector3(-CosT, 0.0, -SinT);
        if NormalVec.IsZero(1e-5) then
          LookDir := Vector3(0, 0, -1)
        else
          LookDir := NormalVec.Normalize;
      end;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapSelectedToBoxSurface(
  const BoxMin, BoxMax: TVector3;
  const FlushOutside: Boolean;
  const OrientOutward: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ValidCount, I, Axis, BestAxis, BestSign: Integer;
  T: TCastleTransform;
  ActualMin, ActualMax, CurPos, TargetPos, HalfExt,
    GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  ObjBox: TBox3D;
  DistNeg, DistPos, BestDist: Single;
begin
  Result := false;
  if SelectedCount < 1 then Exit;

  for Axis := 0 to 2 do
  begin
    ActualMin.Data[Axis] := Min(BoxMin.Data[Axis], BoxMax.Data[Axis]);
    ActualMax.Data[Axis] := Max(BoxMin.Data[Axis], BoxMax.Data[Axis]);
  end;

  SetLength(Items, SelectedCount);
  ValidCount := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or IsDescendantOfAnySelected(T) then Continue;
    Items[ValidCount] := T;
    Inc(ValidCount);
  end;

  if ValidCount < 1 then Exit;

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to ValidCount - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    HalfExt := TVector3.Zero;
    if FlushOutside then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
        HalfExt := ObjBox.Size * 0.5;
    end;

    BestAxis := 0;
    BestSign := 1;
    BestDist := 1e30;
    for Axis := 0 to 2 do
    begin
      DistNeg := Abs(CurPos.Data[Axis] - ActualMin.Data[Axis]);
      if DistNeg < BestDist then
      begin
        BestDist := DistNeg;
        BestAxis := Axis;
        BestSign := -1;
      end;
      DistPos := Abs(CurPos.Data[Axis] - ActualMax.Data[Axis]);
      if DistPos < BestDist then
      begin
        BestDist := DistPos;
        BestAxis := Axis;
        BestSign := 1;
      end;
    end;

    for Axis := 0 to 2 do
      if Axis = BestAxis then
      begin
        if BestSign < 0 then
          TargetPos.Data[Axis] := ActualMin.Data[Axis] - HalfExt.Data[Axis]
        else
          TargetPos.Data[Axis] := ActualMax.Data[Axis] + HalfExt.Data[Axis];
      end else
        TargetPos.Data[Axis] := Clamped(CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientOutward and T.HasWorldTransform then
    begin
      LookDir := TVector3.Zero;
      LookDir.Data[BestAxis] := Single(BestSign);
      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapSelectedToPrimaryBoundsSurface(
  const FlushOutside: Boolean;
  const OrientOutward: Boolean): Boolean;
var
  PrimaryT, T: TCastleTransform;
  PrimaryBox, ObjBox: TBox3D;
  ActualMin, ActualMax, CurPos, TargetPos, HalfExt,
    GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  I, Axis, BestAxis, BestSign: Integer;
  DistNeg, DistPos, BestDist: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  PrimaryT := FMainSelected;
  if PrimaryT = nil then
    PrimaryT := Selected[0];
  if PrimaryT = nil then Exit;

  PrimaryBox := PrimaryT.WorldBoundingBox;
  if PrimaryBox.IsEmpty then Exit;

  ActualMin := PrimaryBox.Data[0];
  ActualMax := PrimaryBox.Data[1];

  if (PrimaryT.World <> nil) and (not PrimaryT.World.GravityUp.IsZero) then
    GravityUp := PrimaryT.World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T = nil) or (T = PrimaryT) or IsDescendantOfAnySelected(T) then Continue;

    CurPos := GetTransformWorkingPos(T);
    HalfExt := TVector3.Zero;
    if FlushOutside then
    begin
      ObjBox := T.WorldBoundingBox;
      if not ObjBox.IsEmpty then
        HalfExt := ObjBox.Size * 0.5;
    end;

    BestAxis := 0;
    BestSign := 1;
    BestDist := 1e30;
    for Axis := 0 to 2 do
    begin
      DistNeg := Abs(CurPos.Data[Axis] - ActualMin.Data[Axis]);
      if DistNeg < BestDist then
      begin
        BestDist := DistNeg;
        BestAxis := Axis;
        BestSign := -1;
      end;
      DistPos := Abs(CurPos.Data[Axis] - ActualMax.Data[Axis]);
      if DistPos < BestDist then
      begin
        BestDist := DistPos;
        BestAxis := Axis;
        BestSign := 1;
      end;
    end;

    for Axis := 0 to 2 do
      if Axis = BestAxis then
      begin
        if BestSign < 0 then
          TargetPos.Data[Axis] := ActualMin.Data[Axis] - HalfExt.Data[Axis]
        else
          TargetPos.Data[Axis] := ActualMax.Data[Axis] + HalfExt.Data[Axis];
      end else
        TargetPos.Data[Axis] := Clamped(CurPos.Data[Axis], ActualMin.Data[Axis], ActualMax.Data[Axis]);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientOutward and T.HasWorldTransform then
    begin
      LookDir := TVector3.Zero;
      LookDir.Data[BestAxis] := Single(BestSign);
      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(0, 0, 1);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInRoseCurve(
  const OuterRadius: Single;
  const PetalsK: Single;
  const VerticalWaveY: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ActualR, ActualK, SumDist, Theta, CosT, SinT, CosKT, SinKT, RVal: Single;
  DX, DY, DZ: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  ActualR := OuterRadius;
  if ActualR <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    ActualR := SumDist / Count;
    if ActualR < 1e-3 then
      ActualR := 6.0;
  end;

  ActualK := PetalsK;
  if Abs(ActualK) < 1e-4 then
    ActualK := 2.0;

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);
    SinCos(ActualK * Theta, SinKT, CosKT);
    RVal := ActualR * CosKT;

    TargetPos := Vector3(
      CenterPos.X + RVal * CosT,
      CenterPos.Y + VerticalWaveY * SinKT,
      CenterPos.Z + RVal * SinT
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z);
        if LookDir.IsZero(1e-5) then
          LookDir := Vector3(-CosT, 0, -SinT);
        LookDir := LookDir.Normalize;
      end else
      begin
        // Tangent dP/dTheta of Rose curve:
        // r(theta) = R cos(k theta), r'(theta) = -R k sin(k theta)
        // x' = r' cos(theta) - r sin(theta)
        // y' = H_y k cos(k theta)
        // z' = r' sin(theta) + r cos(theta)
        DX := (-ActualR * ActualK * SinKT) * CosT - RVal * SinT;
        DY := VerticalWaveY * ActualK * CosKT;
        DZ := (-ActualR * ActualK * SinKT) * SinT + RVal * CosT;
        LookDir := Vector3(DX, DY, DZ);
        if LookDir.IsZero(1e-5) then
          LookDir := Vector3(-SinT, 0, CosT);
        LookDir := LookDir.Normalize;
      end;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnEllipsoid(
  const Radii: TVector3;
  const UpperHemisphereOnly: Boolean;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, ActualRadii, UnitSpherePt, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  SumDist, AvgR, U, Rho, Theta, SinT, CosT: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  SumDist := 0;
  for I := 0 to Count - 1 do
    SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
  AvgR := SumDist / Count;
  if AvgR < 1e-3 then
    AvgR := 6.0;

  ActualRadii := Radii;
  if ActualRadii.X <= 0 then ActualRadii.X := AvgR * 1.25;
  if ActualRadii.Y <= 0 then ActualRadii.Y := AvgR * 0.75;
  if ActualRadii.Z <= 0 then ActualRadii.Z := AvgR;

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    if UpperHemisphereOnly then
      U := 1.0 - ((I + 0.5) / Count) // U in (0, 1)
    else
      U := 1.0 - (2.0 * (I + 0.5) / Count); // U in (-1, 1)

    Rho := Sqrt(Max(0.0, 1.0 - Sqr(U)));
    Theta := I * GoldenAngle;
    SinCos(Theta, SinT, CosT);

    UnitSpherePt := Vector3(Rho * CosT, U, Rho * SinT);
    TargetPos := Vector3(
      CenterPos.X + ActualRadii.X * UnitSpherePt.X,
      CenterPos.Y + ActualRadii.Y * UnitSpherePt.Y,
      CenterPos.Z + ActualRadii.Z * UnitSpherePt.Z
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        // Analytic outward normal of ellipsoid (x/Rx)^2 + (y/Ry)^2 + (z/Rz)^2 = 1:
        // grad F proportional to (s_x / Rx, s_y / Ry, s_z / Rz)
        LookDir := Vector3(
          UnitSpherePt.X / ActualRadii.X,
          UnitSpherePt.Y / ActualRadii.Y,
          UnitSpherePt.Z / ActualRadii.Z
        );
      end else
        LookDir := CenterPos - TargetPos;

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 1, 0);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ShearSelected(
  const ShearAxis, ReferenceAxis: T3DAxis;
  const ShearFactor: Single;
  const TiltOrientation: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, RefUnit, ShearUnit, RotAxis: TVector3;
  DeltaRef, TiltAngle: Single;
  TiltQuat: TQuaternion;
begin
  Result := false;
  if (ShearAxis = ReferenceAxis) or (Abs(ShearFactor) < 1e-6) then Exit;

  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  RefUnit := TVector3.Zero;
  RefUnit.Data[ReferenceAxis] := 1.0;
  ShearUnit := TVector3.Zero;
  ShearUnit.Data[ShearAxis] := 1.0;
  RotAxis := TVector3.CrossProduct(RefUnit, ShearUnit).Normalize;
  TiltAngle := ArcTan(ShearFactor);
  TiltQuat := QuatFromAxisAngle(Vector4(RotAxis, TiltAngle));

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    DeltaRef := CurPos.Data[ReferenceAxis] - CenterPos.Data[ReferenceAxis];
    TargetPos := CurPos;
    TargetPos.Data[ShearAxis] := CurPos.Data[ShearAxis] + ShearFactor * DeltaRef;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if TiltOrientation and (Abs(TiltAngle) > 1e-5) then
    begin
      T.Rotation := (TiltQuat * QuatFromAxisAngle(T.Rotation)).ToAxisAngle;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.TwistSelected(
  const TwistAxis: T3DAxis;
  const TotalAngleRad: Single;
  const RotateOrientations: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, AxisUnit, Offset: TVector3;
  MinCoord, MaxCoord, Span, CoordVal, NormT, Angle: Single;
  TwistQuat: TQuaternion;
begin
  Result := false;
  if Abs(TotalAngleRad) < 1e-6 then Exit;

  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  MinCoord := GetTransformWorkingPos(Items[0]).Data[TwistAxis];
  MaxCoord := MinCoord;
  for I := 1 to Count - 1 do
  begin
    CoordVal := GetTransformWorkingPos(Items[I]).Data[TwistAxis];
    if CoordVal < MinCoord then MinCoord := CoordVal;
    if CoordVal > MaxCoord then MaxCoord := CoordVal;
  end;
  Span := MaxCoord - MinCoord;

  AxisUnit := TVector3.Zero;
  AxisUnit.Data[TwistAxis] := 1.0;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    if Span > 1e-5 then
      NormT := ((CurPos.Data[TwistAxis] - MinCoord) / Span) - 0.5
    else
      NormT := (Single(I) / Single(Count - 1)) - 0.5;

    Angle := NormT * TotalAngleRad;
    Offset := CurPos - CenterPos;
    TargetPos := CenterPos + RotatePointAroundAxisRad(Angle, Offset, AxisUnit);

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if RotateOrientations and (Abs(Angle) > 1e-5) then
    begin
      TwistQuat := QuatFromAxisAngle(Vector4(AxisUnit, Angle));
      T.Rotation := (TwistQuat * QuatFromAxisAngle(T.Rotation)).ToAxisAngle;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.TaperSelected(
  const TaperAxis: T3DAxis;
  const TopScaleFactor: Single;
  const ScaleObjects: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, NewScale: TVector3;
  MinCoord, MaxCoord, Span, CoordVal, NormT, ScaleF: Single;
  Axis1, Axis2: T3DAxis;
begin
  Result := false;
  if Abs(TopScaleFactor - 1.0) < 1e-6 then Exit;

  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  MinCoord := GetTransformWorkingPos(Items[0]).Data[TaperAxis];
  MaxCoord := MinCoord;
  for I := 1 to Count - 1 do
  begin
    CoordVal := GetTransformWorkingPos(Items[I]).Data[TaperAxis];
    if CoordVal < MinCoord then MinCoord := CoordVal;
    if CoordVal > MaxCoord then MaxCoord := CoordVal;
  end;
  Span := MaxCoord - MinCoord;

  Axis1 := T3DAxis((Ord(TaperAxis) + 1) mod 3);
  Axis2 := T3DAxis((Ord(TaperAxis) + 2) mod 3);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    if Span > 1e-5 then
      NormT := (CurPos.Data[TaperAxis] - MinCoord) / Span
    else
      NormT := Single(I) / Single(Count - 1);

    ScaleF := Lerp(NormT, 1.0, TopScaleFactor);
    TargetPos := CurPos;
    TargetPos.Data[Axis1] := CenterPos.Data[Axis1] + (CurPos.Data[Axis1] - CenterPos.Data[Axis1]) * ScaleF;
    TargetPos.Data[Axis2] := CenterPos.Data[Axis2] + (CurPos.Data[Axis2] - CenterPos.Data[Axis2]) * ScaleF;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if ScaleObjects and (Abs(ScaleF - 1.0) > 1e-5) then
    begin
      NewScale := T.Scale;
      NewScale.Data[Axis1] := Max(1e-4, NewScale.Data[Axis1] * Abs(ScaleF));
      NewScale.Data[Axis2] := Max(1e-4, NewScale.Data[Axis2] * Abs(ScaleF));
      if not TVector3.Equals(T.Scale, NewScale) then
      begin
        T.Scale := NewScale;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSphericalSpiral(
  const Radius, Turns: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ActualR, ActualTurns, SumDist, FracT, U, Rho, RhoSafe, DRhoDT, DThetaDT, Theta, SinT, CosT, DX, DY, DZ: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    ActualR := Radius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
    ActualR := SumDist / Count;
    if ActualR < 1e-3 then
      ActualR := 6.0;
  end;

  ActualTurns := Turns;
  if Abs(ActualTurns) < 1e-4 then
    ActualTurns := 2.0;

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  DThetaDT := 2.0 * Pi * ActualTurns;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    FracT := Single(I) / Single(Count - 1);
    U := 2.0 * FracT - 1.0; // U in [-1, 1] from bottom pole to top pole
    Rho := Sqrt(Max(0.0, 1.0 - Sqr(U)));
    Theta := DThetaDT * FracT;
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + ActualR * Rho * CosT,
      CenterPos.Y + ActualR * U,
      CenterPos.Z + ActualR * Rho * SinT
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        LookDir := Vector3(Rho * CosT, U, Rho * SinT);
      end else
      begin
        RhoSafe := Max(0.05, Rho);
        DRhoDT := (-2.0 * U) / RhoSafe;
        DX := DRhoDT * CosT - Rho * DThetaDT * SinT;
        DY := 2.0;
        DZ := DRhoDT * SinT + Rho * DThetaDT * CosT;
        LookDir := Vector3(DX, DY, DZ);
      end;

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 1, 0);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSuperellipse(
  const RadiusX, RadiusZ, ExponentN: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ActualRX, ActualRZ, PowerP, SumDist, AvgR, Theta, SinT, CosT, SignedCosP, SignedSinP: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  SumDist := 0;
  for I := 0 to Count - 1 do
    SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
  AvgR := SumDist / Count;
  if AvgR < 1e-3 then
    AvgR := 6.0;

  if RadiusX > 0 then ActualRX := RadiusX else ActualRX := AvgR;
  if RadiusZ > 0 then ActualRZ := RadiusZ else ActualRZ := AvgR;
  PowerP := 2.0 / Max(0.1, ExponentN);

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);

    if Abs(CosT) < 1e-6 then
      SignedCosP := 0.0
    else
      SignedCosP := Sign(CosT) * Power(Abs(CosT), PowerP);

    if Abs(SinT) < 1e-6 then
      SignedSinP := 0.0
    else
      SignedSinP := Sign(SinT) * Power(Abs(SinT), PowerP);

    TargetPos := Vector3(
      CenterPos.X + ActualRX * SignedCosP,
      CenterPos.Y,
      CenterPos.Z + ActualRZ * SignedSinP
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z)
      else
        LookDir := Vector3(TargetPos.X - CenterPos.X, 0, TargetPos.Z - CenterPos.Z);

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(CosT, 0, SinT);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.BendSelected(
  const SpineAxis, BendDirAxis: T3DAxis;
  const TotalAngleRad: Single;
  const RotateOrientations: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  OrigPos: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  ActualSpine, ActualBendDir: T3DAxis;
  CenterPos, CurPos, TargetPos, SpineUnit, BendUnit, RotAxis: TVector3;
  CurWorldPos, CurDir, CurUp, NewDir, NewUp: TVector3;
  MinS, MaxS, Span, RadiusR, RelS, RelD, Theta, SinT, CosT, EffR: Single;
  UseIndexSpan: Boolean;
begin
  Result := false;
  if Abs(TotalAngleRad) < 1e-5 then Exit;

  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  ActualSpine := SpineAxis;
  if BendDirAxis = ActualSpine then
    ActualBendDir := (ActualSpine + 1) mod 3
  else
    ActualBendDir := BendDirAxis;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  SetLength(OrigPos, Count);
  for I := 0 to Count - 1 do
    OrigPos[I] := GetTransformWorkingPos(Items[I]);

  MinS := OrigPos[0].Data[ActualSpine];
  MaxS := MinS;
  for I := 1 to Count - 1 do
  begin
    if OrigPos[I].Data[ActualSpine] < MinS then
      MinS := OrigPos[I].Data[ActualSpine];
    if OrigPos[I].Data[ActualSpine] > MaxS then
      MaxS := OrigPos[I].Data[ActualSpine];
  end;

  Span := MaxS - MinS;
  UseIndexSpan := Span < 1e-4;
  if UseIndexSpan then
    Span := 10.0;

  RadiusR := Span / TotalAngleRad;

  SpineUnit := TVector3.Zero;
  SpineUnit.Data[ActualSpine] := 1.0;
  BendUnit := TVector3.Zero;
  BendUnit.Data[ActualBendDir] := 1.0;
  RotAxis := TVector3.CrossProduct(SpineUnit, BendUnit).Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := OrigPos[I];

    if UseIndexSpan then
      RelS := ((Single(I) / Single(Count - 1)) - 0.5) * Span
    else
      RelS := CurPos.Data[ActualSpine] - CenterPos.Data[ActualSpine];

    RelD := CurPos.Data[ActualBendDir] - CenterPos.Data[ActualBendDir];
    Theta := (RelS / Span) * TotalAngleRad;
    SinCos(Theta, SinT, CosT);

    EffR := RadiusR - RelD;
    TargetPos := CurPos;
    TargetPos.Data[ActualSpine] := CenterPos.Data[ActualSpine] + EffR * SinT;
    TargetPos.Data[ActualBendDir] := CenterPos.Data[ActualBendDir] + RadiusR - EffR * CosT;

    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if RotateOrientations and (Abs(Theta) > 1e-5) and T.HasWorldTransform then
    begin
      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      NewDir := RotatePointAroundAxisRad(Theta, CurDir, RotAxis);
      NewUp := RotatePointAroundAxisRad(Theta, CurUp, RotAxis);
      if (not TVector3.Equals(CurDir, NewDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), NewDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInVivianiCurve(
  const Radius: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  ActualR, SumDist, Theta, SinT, CosT, Sin2T, Cos2T: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    ActualR := Radius
  else
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
    ActualR := SumDist / Count;
    if ActualR < 1e-3 then
      ActualR := 6.0;
  end;

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + ActualR * Sqr(CosT),
      CenterPos.Y + ActualR * SinT,
      CenterPos.Z + ActualR * SinT * CosT
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        LookDir := Vector3(Sqr(CosT), SinT, SinT * CosT);
      end else
      begin
        SinCos(2.0 * Theta, Sin2T, Cos2T);
        LookDir := Vector3(-Sin2T, CosT, Cos2T);
      end;

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 1, 0);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInSpirograph(
  const FixedRadiusR, RollingRadiusSmallR, PenOffsetD: Single;
  const Epitrochoid: Boolean;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  BigR, SmallR, PenD, SumDist, AvgR, BaseR, FreqK, Theta: Single;
  SinT, CosT, SinKT, CosKT, DX, DZ: Single;
begin
  Result := false;
  Count := 0;
  SetLength(Items, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := SelectionWorkingCenter;

  SumDist := 0;
  for I := 0 to Count - 1 do
    SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
  AvgR := SumDist / Count;
  if AvgR < 1e-3 then
    AvgR := 8.0;

  if FixedRadiusR > 0 then BigR := FixedRadiusR else BigR := AvgR;
  if RollingRadiusSmallR > 0 then SmallR := RollingRadiusSmallR else SmallR := BigR * 0.25;
  SmallR := Max(1e-3, SmallR);
  if PenOffsetD > 0 then PenD := PenOffsetD else PenD := SmallR * 0.8;

  if Epitrochoid then
    BaseR := BigR + SmallR
  else
    BaseR := BigR - SmallR;
  FreqK := BaseR / SmallR;

  if (FMainSelected <> nil) and (FMainSelected.World <> nil) then
  begin
    GravityUp := FMainSelected.World.GravityUp;
    if GravityUp.IsZero then
      GravityUp := Vector3(0, 1, 0)
    else
      GravityUp := GravityUp.Normalize;
  end else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);
    SinCos(FreqK * Theta, SinKT, CosKT);

    if Epitrochoid then
    begin
      TargetPos := Vector3(
        CenterPos.X + BaseR * CosT - PenD * CosKT,
        CenterPos.Y,
        CenterPos.Z + BaseR * SinT - PenD * SinKT
      );
    end else
    begin
      TargetPos := Vector3(
        CenterPos.X + BaseR * CosT + PenD * CosKT,
        CenterPos.Y,
        CenterPos.Z + BaseR * SinT - PenD * SinKT
      );
    end;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z);
      end else
      begin
        if Epitrochoid then
        begin
          DX := -BaseR * SinT + PenD * FreqK * SinKT;
          DZ := BaseR * CosT - PenD * FreqK * CosKT;
        end else
        begin
          DX := -BaseR * SinT - PenD * FreqK * SinKT;
          DZ := BaseR * CosT - PenD * FreqK * CosKT;
        end;
        LookDir := Vector3(DX, 0, DZ);
      end;

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(-SinT, 0, CosT);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SpherifySelected(
  const TargetRadius: Single;
  const StrengthFactor: Single;
  const OrientRadially: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  I, Count, NonZeroCount: Integer;
  T: TCastleTransform;
  CenterPos, Offset, RadialDir, TargetPos, CurPos: TVector3;
  GravityUp, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  R, Dist, NewDist, SumDist: Single;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  SetLength(Positions, Count);
  CenterPos := TVector3.Zero;
  for I := 0 to Count - 1 do
  begin
    Positions[I] := GetTransformWorkingPos(Items[I]);
    CenterPos := CenterPos + Positions[I];
  end;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := CenterPos / Single(Count);

  R := TargetRadius;
  if R <= 0 then
  begin
    SumDist := 0.0;
    NonZeroCount := 0;
    for I := 0 to Count - 1 do
    begin
      Dist := (Positions[I] - CenterPos).Length;
      if Dist > 1e-4 then
      begin
        SumDist := SumDist + Dist;
        Inc(NonZeroCount);
      end;
    end;
    if NonZeroCount > 0 then
      R := SumDist / Single(NonZeroCount)
    else
      R := 5.0;
  end;

  GravityUp := Vector3(0, 1, 0);
  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Offset := Positions[I] - CenterPos;
    Dist := Offset.Length;
    if Dist > 1e-5 then
      RadialDir := Offset / Dist
    else
      RadialDir := Vector3(Cos(2.0 * Pi * Single(I) / Single(Count)), 0,
                           Sin(2.0 * Pi * Single(I) / Single(Count)));

    NewDist := Max(0.0, Lerp(StrengthFactor, Dist, R));
    TargetPos := CenterPos + RadialDir * NewDist;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if OrientRadially and T.HasWorldTransform then
    begin
      Side := TVector3.CrossProduct(RadialDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := AnyOrthogonalVector(RadialDir);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, RadialDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, RadialDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), RadialDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInMobiusStrip(
  const MajorRadius, StripHalfWidth: Single;
  const HalfTwists: Integer;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, TargetPos, CurPos: TVector3;
  GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  RadialXZ, BinormalV: TVector3;
  R, W, U, Alpha, VCoord, RadialFactor: Single;
  SinU, CosU, SinAlpha, CosAlpha: Single;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  SetLength(Positions, Count);
  CenterPos := TVector3.Zero;
  for I := 0 to Count - 1 do
  begin
    Positions[I] := GetTransformWorkingPos(Items[I]);
    CenterPos := CenterPos + Positions[I];
  end;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := CenterPos / Single(Count);

  R := MajorRadius;
  if R <= 0 then
  begin
    R := 0.0;
    for I := 0 to Count - 1 do
      R := R + Hypot(Positions[I].X - CenterPos.X, Positions[I].Z - CenterPos.Z);
    R := R / Single(Count);
    if R < 1e-3 then
      R := 8.0;
  end;

  W := StripHalfWidth;
  if W <= 0 then
    W := R * 0.25;

  GravityUp := Vector3(0, 1, 0);
  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    U := (2.0 * Pi * Single(I)) / Single(Count);
    Alpha := Single(HalfTwists) * 0.5 * U;
    if Odd(I) then
      VCoord := -W
    else
      VCoord := W;

    SinCos(U, SinU, CosU);
    SinCos(Alpha, SinAlpha, CosAlpha);

    RadialFactor := R + VCoord * CosAlpha;
    TargetPos := Vector3(
      CenterPos.X + RadialFactor * CosU,
      CenterPos.Y + VCoord * SinAlpha,
      CenterPos.Z + RadialFactor * SinU
    );

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        // Forward along centerline tangent (-SinU, 0, CosU), Up along twisted strip normal
        LookDir := Vector3(-SinU, 0, CosU);
        RadialXZ := Vector3(CosU, 0, SinU);
        NewUp := (RadialXZ * (-SinAlpha) + Vector3(0, CosAlpha, 0)).Normalize;
      end else
      begin
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z);
        if LookDir.IsZero(1e-5) then
          LookDir := Vector3(-CosU, 0, -SinU);
        LookDir := LookDir.Normalize;
        Side := TVector3.CrossProduct(LookDir, GravityUp);
        if Side.IsZero(1e-5) then
          Side := Vector3(1, 0, 0);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;
      end;

      BinormalV := TVector3.CrossProduct(LookDir, NewUp);
      if BinormalV.IsZero(1e-5) then
        NewUp := GravityUp;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCardioidOrHeart(
  const SizeScale: Single;
  const HeartShape: Boolean;
  const VerticalWave: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  I, Count: Integer;
  T: TCastleTransform;
  CenterPos, TargetPos, CurPos: TVector3;
  GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  S, Theta, SinT, CosT, RCardioid, XOff, YOff, ZOff: Single;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  SetLength(Positions, Count);
  CenterPos := TVector3.Zero;
  for I := 0 to Count - 1 do
  begin
    Positions[I] := GetTransformWorkingPos(Items[I]);
    CenterPos := CenterPos + Positions[I];
  end;

  if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
    CenterPos := GetTransformWorkingPos(FMainSelected)
  else
    CenterPos := CenterPos / Single(Count);

  S := SizeScale;
  if S <= 0 then
  begin
    S := 0.0;
    for I := 0 to Count - 1 do
      S := S + Hypot(Positions[I].X - CenterPos.X, Positions[I].Z - CenterPos.Z);
    S := S / Single(Count);
    if S < 1e-3 then
      S := 8.0;
  end;

  GravityUp := Vector3(0, 1, 0);
  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * Single(I)) / Single(Count);
    SinCos(Theta, SinT, CosT);

    if HeartShape then
    begin
      // Normalized 16-sin^3 heart curve scaled by S
      XOff := S * (SinT * SinT * SinT);
      ZOff := -S * ((13.0 * CosT - 5.0 * Cos(2.0 * Theta) -
                     2.0 * Cos(3.0 * Theta) - Cos(4.0 * Theta)) / 16.0);
    end else
    begin
      // Cardioid curve r(t) = S * (1 - sin(t))
      RCardioid := S * (1.0 - SinT);
      XOff := RCardioid * CosT;
      ZOff := RCardioid * SinT;
    end;

    YOff := VerticalWave * Sin(2.0 * Theta);
    TargetPos := Vector3(CenterPos.X + XOff, CenterPos.Y + YOff, CenterPos.Z + ZOff);

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z)
      else
        LookDir := Vector3(TargetPos.X - CenterPos.X, 0, TargetPos.Z - CenterPos.Z);

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 0, -1);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.RippleSelected(
  const Amplitude, Wavelength: Single;
  const PhaseRad: Single;
  const DecayRate: Single;
  const TiltNormals: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CurWorldPos, CurDir, CurUp, SurfNormal, NewDir, NewUp: TVector3;
  DX, DZ, R, K, Alpha, Damping, Arg, SinArg, CosArg, DeltaY, Dydr: Single;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 2 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if Count < 2 then
    Exit;

  CenterPos := SelectionWorkingCenter;
  K := (2.0 * Pi) / Max(0.01, Abs(Wavelength));
  Alpha := Max(0.0, DecayRate);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := Positions[I];
    DX := CurPos.X - CenterPos.X;
    DZ := CurPos.Z - CenterPos.Z;
    R := Sqrt(Sqr(DX) + Sqr(DZ));

    Damping := Exp(-Alpha * R);
    Arg := K * R + PhaseRad;
    SinCos(Arg, SinArg, CosArg);
    DeltaY := Amplitude * Damping * CosArg;

    TargetPos := Vector3(CurPos.X, CurPos.Y + DeltaY, CurPos.Z);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if TiltNormals and T.HasWorldTransform and (R > 1e-4) then
    begin
      // dy/dr = -Amplitude * e^(-Alpha*r) * (Alpha*cos(k*r + phi) + k*sin(k*r + phi))
      Dydr := -Amplitude * Damping * (Alpha * CosArg + K * SinArg);
      SurfNormal := Vector3(-Dydr * (DX / R), 1.0, -Dydr * (DZ / R)).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      NewUp := SurfNormal;
      NewDir := CurDir - NewUp * TVector3.DotProduct(CurDir, NewUp);
      if NewDir.IsZero(1e-5) then
      begin
        NewDir := TVector3.CrossProduct(NewUp, Vector3(1, 0, 0));
        if NewDir.IsZero(1e-5) then
          NewDir := TVector3.CrossProduct(NewUp, Vector3(0, 0, 1));
      end;
      NewDir := NewDir.Normalize;

      if (not TVector3.Equals(CurDir, NewDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), NewDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInLemniscate(
  const HalfWidthA: Single;
  const VerticalBridgeLift: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CurWorldPos, CurDir, CurUp, LookDir, Side, NewUp, GravityUp: TVector3;
  A, SumDist, Theta, SinT, CosT, Denom, DenomSq, XOff, YOff, ZOff, DXdt, DYdt, DZdt: Single;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 2 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if Count < 2 then
    Exit;

  CenterPos := SelectionWorkingCenter;
  A := HalfWidthA;
  if A <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + Sqrt(Sqr(Positions[I].X - CenterPos.X) + Sqr(Positions[I].Z - CenterPos.Z));
    A := SumDist / Count;
    if A < 1e-4 then
      A := 6.0;
  end;

  GravityUp := Vector3(0, 1, 0);
  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);
    Denom := 1.0 + Sqr(SinT);

    XOff := (A * CosT) / Denom;
    ZOff := (A * SinT * CosT) / Denom;
    YOff := VerticalBridgeLift * SinT;

    TargetPos := Vector3(CenterPos.X + XOff, CenterPos.Y + YOff, CenterPos.Z + ZOff);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        // Analytical derivative of Lemniscate of Bernoulli:
        // x(t) = a*cos(t)/(1 + sin^2(t)) => dx/dt = -a*sin(t)*(3 - sin^2(t)) / (1 + sin^2(t))^2
        // z(t) = a*sin(t)*cos(t)/(1 + sin^2(t)) => dz/dt = a*(1 - 3*sin^2(t)) / (1 + sin^2(t))^2
        // y(t) = H*sin(t) => dy/dt = H*cos(t)
        DenomSq := Sqr(Denom);
        DXdt := (-A * SinT * (3.0 - Sqr(SinT))) / DenomSq;
        DZdt := (A * (1.0 - 3.0 * Sqr(SinT))) / DenomSq;
        DYdt := VerticalBridgeLift * CosT;
        LookDir := Vector3(DXdt, DYdt, DZdt);
      end else
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z);

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 0, -1);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInTorusHelix(
  const MajorRadius: Single;
  const MinorRadius: Single;
  const CoilWindings: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, TubeCenter, TubeNormal, CoilTangent, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  MajR, MinR, Windings, SumDist, U, V, SinU, CosU, SinV, CosV, RadialR, DXdu, DYdu, DZdu: Single;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 2 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if Count < 2 then
    Exit;

  CenterPos := SelectionWorkingCenter;
  MajR := MajorRadius;
  if MajR <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + Sqrt(Sqr(Positions[I].X - CenterPos.X) + Sqr(Positions[I].Z - CenterPos.Z));
    MajR := SumDist / Count;
    if MajR < 1e-4 then
      MajR := 6.0;
  end;

  MinR := MinorRadius;
  if MinR <= 0 then
    MinR := MajR * 0.3;

  Windings := CoilWindings;
  if Abs(Windings) < 1e-4 then
    Windings := 6.0;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    U := (2.0 * Pi * I) / Count;
    V := Windings * U;
    SinCos(U, SinU, CosU);
    SinCos(V, SinV, CosV);

    RadialR := MajR + MinR * CosV;
    TargetPos := Vector3(
      CenterPos.X + RadialR * CosU,
      CenterPos.Y + MinR * SinV,
      CenterPos.Z + RadialR * SinU);

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      TubeCenter := Vector3(CenterPos.X + MajR * CosU, CenterPos.Y, CenterPos.Z + MajR * SinU);
      TubeNormal := TargetPos - TubeCenter;
      if TubeNormal.IsZero(1e-5) then
        TubeNormal := Vector3(CosU * CosV, SinV, SinU * CosV);
      TubeNormal := TubeNormal.Normalize;

      // Analytical tangent dP/du of the toroidal helix:
      // dx/du = -MinR*Windings*sin(v)*cos(u) - (MajR + MinR*cos(v))*sin(u)
      // dy/du = MinR*Windings*cos(v)
      // dz/du = -MinR*Windings*sin(v)*sin(u) + (MajR + MinR*cos(v))*cos(u)
      DXdu := -MinR * Windings * SinV * CosU - RadialR * SinU;
      DYdu := MinR * Windings * CosV;
      DZdu := -MinR * Windings * SinV * SinU + RadialR * CosU;
      CoilTangent := Vector3(DXdu, DYdu, DZdu);
      if CoilTangent.IsZero(1e-5) then
        CoilTangent := Vector3(-SinU, 0, CosU);
      CoilTangent := CoilTangent.Normalize;

      if OrientMode = 1 then
      begin
        LookDir := CoilTangent;
        NewUp := TubeNormal - LookDir * TVector3.DotProduct(TubeNormal, LookDir);
        if NewUp.IsZero(1e-5) then
          NewUp := Vector3(0, 1, 0);
        NewUp := NewUp.Normalize;
      end else
      begin
        LookDir := TubeNormal;
        Side := TVector3.CrossProduct(LookDir, CoilTangent);
        if Side.IsZero(1e-5) then
          Side := Vector3(0, 1, 0);
        Side := Side.Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;
      end;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.VolumeSquashStretchSelected(
  const Axis: T3DAxis;
  const StretchFactor: Single;
  const AnchorAtBase: Boolean;
  const ScaleObjects: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  C1, C2: T3DAxis;
  SafeStretch, InvSqrtStretch, MinCoord: Single;
  AnchorPos, CurPos, TargetPos, ScaleMult, NewScale: TVector3;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 1 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if (Count < 1) or ((Count = 1) and (not ScaleObjects)) then
    Exit;

  SafeStretch := Max(0.05, StretchFactor);
  InvSqrtStretch := 1.0 / Sqrt(SafeStretch);
  RestOf3DCoords(Axis, C1, C2);

  AnchorPos := SelectionWorkingCenter;
  if AnchorAtBase and (Count >= 2) then
  begin
    MinCoord := Positions[0][Axis];
    for I := 1 to Count - 1 do
      if Positions[I][Axis] < MinCoord then
        MinCoord := Positions[I][Axis];
    AnchorPos.Data[Axis] := MinCoord;
  end;

  ScaleMult := Vector3(1.0, 1.0, 1.0);
  ScaleMult.Data[Axis] := SafeStretch;
  ScaleMult.Data[C1] := InvSqrtStretch;
  ScaleMult.Data[C2] := InvSqrtStretch;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    if Count >= 2 then
    begin
      CurPos := Positions[I];
      TargetPos := CurPos;
      TargetPos.Data[Axis] := AnchorPos[Axis] + (CurPos[Axis] - AnchorPos[Axis]) * SafeStretch;
      TargetPos.Data[C1] := AnchorPos[C1] + (CurPos[C1] - AnchorPos[C1]) * InvSqrtStretch;
      TargetPos.Data[C2] := AnchorPos[C2] + (CurPos[C2] - AnchorPos[C2]) * InvSqrtStretch;
      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;
    end;

    if ScaleObjects then
    begin
      NewScale := T.Scale * ScaleMult;
      if not TVector3.Equals(T.Scale, NewScale, 1e-5) then
      begin
        T.Scale := NewScale;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInButterflyCurve(
  const SizeScale: Single;
  const WingFlapHeight: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, GravityUp, LookDir, Side, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  S, SumDist, Theta, SinT, CosT, SinTerm, SinTerm5, R, XOff, YOff, ZOff: Single;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 2 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if Count < 2 then
    Exit;

  CenterPos := SelectionWorkingCenter;
  S := SizeScale;
  if S <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + Hypot(Positions[I].X - CenterPos.X, Positions[I].Z - CenterPos.Z);
    S := (SumDist / Count) / 2.5;
    if S < 1e-3 then
      S := 3.0;
  end;

  GravityUp := Vector3(0, 1, 0);
  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    SinCos(Theta, SinT, CosT);
    SinTerm := Sin((2.0 * Theta - Pi) / 24.0);
    SinTerm5 := Sqr(SinTerm) * Sqr(SinTerm) * SinTerm;
    R := Exp(SinT) - 2.0 * Cos(4.0 * Theta) + SinTerm5;

    XOff := S * R * CosT;
    ZOff := S * R * SinT;
    YOff := WingFlapHeight * Abs(CosT);

    TargetPos := Vector3(CenterPos.X + XOff, CenterPos.Y + YOff, CenterPos.Z + ZOff);
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := Vector3(CenterPos.X - TargetPos.X, 0, CenterPos.Z - TargetPos.Z)
      else
        LookDir := Vector3(TargetPos.X - CenterPos.X, 0, TargetPos.Z - CenterPos.Z);

      if LookDir.IsZero(1e-5) then
        LookDir := Vector3(0, 0, -1);
      LookDir := LookDir.Normalize;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(1, 0, 0);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInClelieCurve(
  const Radius: Single;
  const PetalRatioM: Single;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Positions: array of TVector3;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, SphereNormal, CurveTangent, LookDir, NewUp, CurWorldPos, CurDir, CurUp: TVector3;
  R, M, SumDist, Theta, Phi, SinT, CosT, SinP, CosP, DX, DY, DZ: Single;
begin
  Result := false;
  Count := SelectedCount;
  if Count < 2 then
    Exit;

  SetLength(Items, Count);
  SetLength(Positions, Count);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if not IsDescendantOfAnySelected(T) then
    begin
      Items[Count] := T;
      Positions[Count] := GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;

  if Count < 2 then
    Exit;

  CenterPos := SelectionWorkingCenter;
  R := Radius;
  if R <= 0 then
  begin
    SumDist := 0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(Positions[I], CenterPos);
    R := SumDist / Count;
    if R < 1e-4 then
      R := 8.0;
  end;

  M := PetalRatioM;
  if Abs(M) < 1e-4 then
    M := 2.0;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Theta := (2.0 * Pi * I) / Count;
    Phi := M * Theta;
    SinCos(Theta, SinT, CosT);
    SinCos(Phi, SinP, CosP);

    SphereNormal := Vector3(CosP * CosT, SinP, CosP * SinT);
    if SphereNormal.IsZero(1e-5) then
      SphereNormal := Vector3(0, 1, 0)
    else
      SphereNormal := SphereNormal.Normalize;

    TargetPos := CenterPos + SphereNormal * R;
    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      // Analytical tangent d(SphereNormal)/d(theta):
      // dx/dtheta = -m*sin(phi)*cos(theta) - cos(phi)*sin(theta)
      // dy/dtheta = m*cos(phi)
      // dz/dtheta = -m*sin(phi)*sin(theta) + cos(phi)*cos(theta)
      DX := -M * SinP * CosT - CosP * SinT;
      DY := M * CosP;
      DZ := -M * SinP * SinT + CosP * CosT;
      CurveTangent := Vector3(DX, DY, DZ);
      if CurveTangent.IsZero(1e-5) then
        CurveTangent := Vector3(-SinT, 0, CosT);
      CurveTangent := CurveTangent.Normalize;

      if OrientMode = 1 then
      begin
        LookDir := SphereNormal;
        NewUp := CurveTangent - LookDir * TVector3.DotProduct(CurveTangent, LookDir);
        if NewUp.IsZero(1e-5) then
          NewUp := Vector3(0, 1, 0);
        NewUp := NewUp.Normalize;
      end else
      begin
        LookDir := CurveTangent;
        NewUp := SphereNormal - LookDir * TVector3.DotProduct(SphereNormal, LookDir);
        if NewUp.IsZero(1e-5) then
          NewUp := Vector3(0, 1, 0);
        NewUp := NewUp.Normalize;
      end;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SwirlSelected(
  const Axis: T3DAxis;
  const MaxCenterAngleRad: Single;
  const FalloffRadius: Single;
  const RotateOrientations: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Count, I, Perp1, Perp2: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, Offset, AxisVec, TargetPos: TVector3;
  CurWorldPos, CurDir, CurUp, NewDir, NewUp: TVector3;
  RadDist, MaxRad, EffRadius, Factor, Theta: Single;
  RadialDistances: array of Single;
begin
  Result := false;
  if Abs(MaxCenterAngleRad) < 1e-6 then Exit;

  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  Perp1 := (Axis + 1) mod 3;
  Perp2 := (Axis + 2) mod 3;
  AxisVec := TVector3.Zero;
  AxisVec.Data[Axis] := 1.0;

  SetLength(RadialDistances, Count);
  MaxRad := 0.0;
  for I := 0 to Count - 1 do
  begin
    Offset := GetTransformWorkingPos(Items[I]) - CenterPos;
    RadDist := Hypot(Offset.Data[Perp1], Offset.Data[Perp2]);
    RadialDistances[I] := RadDist;
    if RadDist > MaxRad then
      MaxRad := RadDist;
  end;

  if FalloffRadius > 1e-4 then
    EffRadius := FalloffRadius
  else
  begin
    EffRadius := MaxRad * 1.25;
    if EffRadius < 1e-4 then
      EffRadius := 10.0;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Offset := CurPos - CenterPos;
    Factor := Max(0.0, 1.0 - (RadialDistances[I] / EffRadius));
    Theta := MaxCenterAngleRad * Factor;
    if Abs(Theta) < 1e-6 then
      Continue;

    TargetPos := CenterPos + RotatePointAroundAxisRad(Theta, Offset, AxisVec);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if RotateOrientations and T.HasWorldTransform then
    begin
      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      NewDir := RotatePointAroundAxisRad(Theta, CurDir, AxisVec);
      NewUp := RotatePointAroundAxisRad(Theta, CurUp, AxisVec);
      if (not TVector3.Equals(CurDir, NewDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), NewDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInKnotCurve(
  const Radius: Single;
  const FigureEightKnot: Boolean;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CurveTangent, LookDir, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  SumDist, R, S, ParamT, SinT, CosT, Sin2T, Cos2T, Sin3T, Cos3T, Sin4T, Cos4T: Single;
  DX, DY, DZ: Single;
begin
  Result := false;
  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    R := Radius
  else
  begin
    SumDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]);
      SumDist := SumDist + Hypot(CurPos.X - CenterPos.X, CurPos.Z - CenterPos.Z);
    end;
    R := (SumDist / Count) * 1.25;
    if R < 0.05 then
      R := 5.0;
  end;

  S := R / 3.0;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    ParamT := (2.0 * Pi * I) / Count;
    SinCos(ParamT, SinT, CosT);
    SinCos(2.0 * ParamT, Sin2T, Cos2T);
    SinCos(3.0 * ParamT, Sin3T, Cos3T);

    if FigureEightKnot then
    begin
      SinCos(4.0 * ParamT, Sin4T, Cos4T);
      TargetPos := Vector3(
        CenterPos.X + S * (2.0 + Cos2T) * Cos3T,
        CenterPos.Y + S * Sin4T,
        CenterPos.Z + S * (2.0 + Cos2T) * Sin3T);
      DX := -2.0 * Sin2T * Cos3T - 3.0 * (2.0 + Cos2T) * Sin3T;
      DY := 4.0 * Cos4T;
      DZ := -2.0 * Sin2T * Sin3T + 3.0 * (2.0 + Cos2T) * Cos3T;
    end else
    begin
      TargetPos := Vector3(
        CenterPos.X + S * (SinT + 2.0 * Sin2T),
        CenterPos.Y - S * Sin3T,
        CenterPos.Z + S * (CosT - 2.0 * Cos2T));
      DX := CosT + 4.0 * Cos2T;
      DY := -3.0 * Cos3T;
      DZ := -SinT + 4.0 * Sin2T;
    end;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        CurveTangent := Vector3(DX, DY, DZ);
        if CurveTangent.IsZero(1e-5) then
          CurveTangent := Vector3(1, 0, 0)
        else
          CurveTangent := CurveTangent.Normalize;
        LookDir := CurveTangent;
      end else
      begin
        LookDir := Vector3(TargetPos.X - CenterPos.X, 0, TargetPos.Z - CenterPos.Z);
        if LookDir.IsZero(1e-5) then
          LookDir := Vector3(CosT, 0, SinT)
        else
          LookDir := LookDir.Normalize;
      end;

      NewUp := Vector3(0, 1, 0) - LookDir * LookDir.Y;
      if NewUp.IsZero(1e-5) then
        NewUp := Vector3(1, 0, 0) - LookDir * LookDir.X;
      NewUp := NewUp.Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInGeodesicDome(
  const Radius: Single;
  const RingsCount: Integer;
  const OrientMode: Integer): Boolean;
var
  Items: array of TCastleTransform;
  Count, I, RIdx, J, NumRings, RemItems, Allocated, RingCap, ItemIdx: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, DomeNormal, LookDir, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  SumDist, R, Phi, Theta, SinP, CosP, SinT, CosT, WeightSum: Single;
  RingWeights: array of Single;
  RingSizes: array of Integer;
begin
  Result := false;
  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    R := Radius
  else
  begin
    SumDist := 0.0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
    R := SumDist / Count;
    if R < 0.05 then
      R := 5.0;
  end;

  if RingsCount >= 2 then
    NumRings := Min(Count, RingsCount)
  else
    NumRings := Max(2, Min(Count, Ceil(Sqrt(Count / 1.5)) + 1));

  SetLength(RingWeights, NumRings);
  SetLength(RingSizes, NumRings);
  RingSizes[0] := 1; // Item 0 at dome apex
  RemItems := Count - 1;

  WeightSum := 0.0;
  for RIdx := 1 to NumRings - 1 do
  begin
    Phi := (0.5 * Pi * RIdx) / (NumRings - 1);
    RingWeights[RIdx] := Sin(Phi);
    WeightSum := WeightSum + RingWeights[RIdx];
  end;

  Allocated := 0;
  for RIdx := 1 to NumRings - 1 do
  begin
    if RIdx = NumRings - 1 then
      RingCap := Max(0, RemItems - Allocated)
    else
    begin
      RingCap := Max(1, Round((RingWeights[RIdx] / Max(1e-5, WeightSum)) * RemItems));
      if Allocated + RingCap > RemItems - (NumRings - 1 - RIdx) then
        RingCap := Max(1, RemItems - Allocated - (NumRings - 1 - RIdx));
    end;
    RingSizes[RIdx] := RingCap;
    Allocated := Allocated + RingCap;
  end;

  ItemIdx := 0;
  for RIdx := 0 to NumRings - 1 do
  begin
    RingCap := RingSizes[RIdx];
    if RingCap <= 0 then Continue;

    if RIdx = 0 then
      Phi := 0.0
    else
      Phi := (0.5 * Pi * RIdx) / (NumRings - 1);
    SinCos(Phi, SinP, CosP);

    for J := 0 to RingCap - 1 do
    begin
      if ItemIdx >= Count then Break;
      T := Items[ItemIdx];
      Inc(ItemIdx);

      if RIdx = 0 then
      begin
        Theta := 0.0;
        DomeNormal := Vector3(0, 1, 0);
      end else
      begin
        Theta := (2.0 * Pi * (J + 0.5 * (RIdx mod 2))) / RingCap;
        SinCos(Theta, SinT, CosT);
        DomeNormal := Vector3(SinP * CosT, CosP, SinP * SinT).Normalize;
      end;

      TargetPos := CenterPos + DomeNormal * R;
      CurPos := GetTransformWorkingPos(T);
      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if (OrientMode in [1, 2]) and T.HasWorldTransform then
      begin
        if OrientMode = 1 then
        begin
          NewUp := DomeNormal;
          if RIdx = 0 then
            LookDir := Vector3(0, 0, -1)
          else
          begin
            SinCos(Theta, SinT, CosT);
            LookDir := Vector3(-SinT, 0, CosT);
          end;
          LookDir := LookDir - NewUp * TVector3.DotProduct(LookDir, NewUp);
          if LookDir.IsZero(1e-5) then
            LookDir := Vector3(1, 0, 0) - NewUp * NewUp.X;
          LookDir := LookDir.Normalize;
        end else
        begin
          LookDir := -DomeNormal;
          NewUp := Vector3(0, 1, 0) - LookDir * LookDir.Y;
          if NewUp.IsZero(1e-5) then
            NewUp := Vector3(0, 0, -1) - LookDir * LookDir.Z;
          NewUp := NewUp.Normalize;
        end;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.RadialFalloffSelected(
  const Strength: Single;
  const FalloffRadius: Single;
  const ScaleWithDisplacement: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, Offset, RadialDir, TargetPos, TargetScale: TVector3;
  SumDist, RFalloff, Dist, Weight, NewDist, ScaleFactor: Single;
begin
  Result := false;
  if SameValue(Strength, 0.0, 1e-6) then Exit;

  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if FalloffRadius > 0 then
    RFalloff := FalloffRadius
  else
  begin
    SumDist := 0.0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Items[I]), CenterPos);
    RFalloff := SumDist / Count;
    if RFalloff < 0.05 then
      RFalloff := 5.0;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    CurPos := GetTransformWorkingPos(T);
    Offset := CurPos - CenterPos;
    Dist := Offset.Length;
    Weight := Exp(-Sqr(Dist / RFalloff));

    if Dist > 1e-5 then
    begin
      RadialDir := Offset / Dist;
      NewDist := Max(0.0, Dist + Strength * Weight);
      TargetPos := CenterPos + RadialDir * NewDist;
      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;
    end;

    if ScaleWithDisplacement then
    begin
      ScaleFactor := Clamped(1.0 + 0.5 * (Strength / RFalloff) * Weight, 0.1, 10.0);
      TargetScale := T.Scale * ScaleFactor;
      if not TVector3.Equals(T.Scale, TargetScale, 1e-5) then
      begin
        T.Scale := TargetScale;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCycloid(
  const Radius: Single;
  const Cusps: Integer;
  const Epicycloid: Boolean;
  const OrientMode: Integer): Boolean;

  procedure EvalCycloidPointAndTangent(const TParam, R: Single;
    const K: Integer; const IsEpicycloid: Boolean;
    out LocalXZ, TangentDir: TVector3);
  var
    SinT, CosT, SinSub, CosSub, ScaleF, DX, DZ, SinT2, CosT2, SinSub2, CosSub2: Single;
    T2: Single;
  begin
    SinCos(TParam, SinT, CosT);
    if IsEpicycloid then
    begin
      SinCos((K + 1) * TParam, SinSub, CosSub);
      ScaleF := R / (K + 2);
      LocalXZ := Vector3(
        ScaleF * ((K + 1) * CosT - CosSub),
        0.0,
        ScaleF * ((K + 1) * SinT - SinSub));
      DX := ScaleF * (K + 1) * (-SinT + SinSub);
      DZ := ScaleF * (K + 1) * (CosT - CosSub);
      if Hypot(DX, DZ) < 1e-5 then
      begin
        T2 := TParam + 0.01;
        SinCos(T2, SinT2, CosT2);
        SinCos((K + 1) * T2, SinSub2, CosSub2);
        DX := -SinT2 + SinSub2;
        DZ := CosT2 - CosSub2;
      end;
    end else
    begin
      SinCos((K - 1) * TParam, SinSub, CosSub);
      ScaleF := R / K;
      LocalXZ := Vector3(
        ScaleF * ((K - 1) * CosT + CosSub),
        0.0,
        ScaleF * ((K - 1) * SinT - SinSub));
      DX := ScaleF * (K - 1) * (-SinT - SinSub);
      DZ := ScaleF * (K - 1) * (CosT - CosSub);
      if Hypot(DX, DZ) < 1e-5 then
      begin
        T2 := TParam + 0.01;
        SinCos(T2, SinT2, CosT2);
        SinCos((K - 1) * T2, SinSub2, CosSub2);
        DX := -SinT2 - SinSub2;
        DZ := CosT2 - CosSub2;
      end;
    end;
    TangentDir := Vector3(DX, 0.0, DZ);
    if TangentDir.IsZero(1e-6) then
      TangentDir := Vector3(0.0, 0.0, -1.0)
    else
      TangentDir := TangentDir.Normalize;
  end;

var
  Items: array of TCastleTransform;
  Count, I, KVal: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, LocalXZ, TargetPos, TangentDir, LookDir, NewUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  SumDist, R, TParam: Single;
begin
  Result := false;
  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if Radius > 0 then
    R := Radius
  else
  begin
    SumDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]) - CenterPos;
      SumDist := SumDist + Hypot(CurPos.X, CurPos.Z);
    end;
    R := SumDist / Count;
    if R < 0.05 then
      R := 5.0;
  end;

  KVal := Max(2, Cusps);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    TParam := (2.0 * Pi * I) / Count;
    EvalCycloidPointAndTangent(TParam, R, KVal, Epicycloid, LocalXZ, TangentDir);
    TargetPos := CenterPos + LocalXZ;

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
        LookDir := TangentDir
      else
      begin
        LookDir := Vector3(LocalXZ.X, 0.0, LocalXZ.Z);
        if LookDir.IsZero(1e-5) then
          LookDir := Vector3(Cos(TParam), 0.0, Sin(TParam))
        else
          LookDir := LookDir.Normalize;
      end;

      NewUp := Vector3(0.0, 1.0, 0.0);
      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnHyperboloid(
  const WaistRadius: Single;
  const HeightSpan: Single;
  const FlareFactor: Single;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Items: array of TCastleTransform;
  Count, I: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, LookDir, Side, NewUp, GravityUp: TVector3;
  CurWorldPos, CurDir, CurUp: TVector3;
  SumDist, RWaist, HSpan, HalfH, Alpha, U, RadScale, R, Theta, SinT, CosT: Single;
begin
  Result := false;
  SetLength(Items, SelectedCount);
  Count := 0;
  for I := 0 to SelectedCount - 1 do
  begin
    T := Selected[I];
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Items[0] <> nil) then
    CenterPos := GetTransformWorkingPos(Items[0])
  else
    CenterPos := SelectionWorkingCenter;

  if WaistRadius > 0 then
    RWaist := WaistRadius
  else
  begin
    SumDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(Items[I]) - CenterPos;
      SumDist := SumDist + Hypot(CurPos.X, CurPos.Z);
    end;
    RWaist := SumDist / Count;
    if RWaist < 0.05 then
      RWaist := 4.0;
  end;

  if HeightSpan > 0 then
    HSpan := HeightSpan
  else
    HSpan := 2.0 * RWaist;
  HalfH := 0.5 * HSpan;
  Alpha := Max(0.0, FlareFactor);

  if (Items[0].World <> nil) and (not Items[0].World.GravityUp.IsZero) then
    GravityUp := Items[0].World.GravityUp.Normalize
  else
    GravityUp := Vector3(0, 1, 0);

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    U := -1.0 + (2.0 * I) / (Count - 1);
    RadScale := Sqrt(1.0 + Sqr(Alpha * U));
    R := RWaist * RadScale;
    Theta := I * GoldenAngle;
    SinCos(Theta, SinT, CosT);

    TargetPos := Vector3(
      CenterPos.X + R * CosT,
      CenterPos.Y + HalfH * U,
      CenterPos.Z + R * SinT);

    CurPos := GetTransformWorkingPos(T);
    if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, TargetPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        // Outward surface normal of Hyperboloid of One Sheet
        LookDir := Vector3(
          RadScale * CosT,
          -(RWaist * Sqr(Alpha) / Max(1e-4, HalfH)) * U,
          RadScale * SinT).Normalize;
      end else
      begin
        // Straight-line generator ruling of Hyperboloid of One Sheet
        LookDir := Vector3(
          -RWaist * Alpha * SinT,
          HalfH,
          RWaist * Alpha * CosT).Normalize;
      end;

      Side := TVector3.CrossProduct(LookDir, GravityUp);
      if Side.IsZero(1e-5) then
        Side := Vector3(-SinT, 0.0, CosT);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.CylindrifySelected(
  const TargetRadius: Single;
  const StrengthFactor: Single;
  const CapsuleHemispheres: Boolean;
  const OrientRadially: Boolean): Boolean;
var
  I, Count, ValidHorizCount: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, SpinePt, OffsetVec, OutwardDir, TargetPos, NewWorldPos, WorldDelta, LocalDelta: TVector3;
  CurWorldPos, CurDir, CurUp, Side, NewUp: TVector3;
  HorizDist, SumHoriz, ActualRadius, MaxAbsDY, HalfSpineY, SpineY, Blend, Len: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;
  SumHoriz := 0.0;
  ValidHorizCount := 0;
  MaxAbsDY := 0.0;

  for I := 0 to Count - 1 do
  begin
    OldWorldPos := GetTransformWorkingPos(Targets[I]);
    HorizDist := Hypot(OldWorldPos.X - Center.X, OldWorldPos.Z - Center.Z);
    if HorizDist > 1e-4 then
    begin
      SumHoriz := SumHoriz + HorizDist;
      Inc(ValidHorizCount);
    end;
    MaxAbsDY := Max(MaxAbsDY, Abs(OldWorldPos.Y - Center.Y));
  end;

  if TargetRadius <= 1e-4 then
  begin
    if ValidHorizCount > 0 then
      ActualRadius := SumHoriz / Single(ValidHorizCount)
    else
      ActualRadius := 5.0;
  end else
    ActualRadius := TargetRadius;

  HalfSpineY := MaxAbsDY * 0.5;
  Blend := Clamped(StrengthFactor, 0.0, 1.0);

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    OldWorldPos := GetTransformWorkingPos(T);
    if CapsuleHemispheres then
      SpineY := Clamped(OldWorldPos.Y, Center.Y - HalfSpineY, Center.Y + HalfSpineY)
    else
      SpineY := OldWorldPos.Y;

    SpinePt := Vector3(Center.X, SpineY, Center.Z);
    OffsetVec := OldWorldPos - SpinePt;
    if not CapsuleHemispheres then
      OffsetVec.Y := 0.0;

    Len := OffsetVec.Length;
    if Len > 1e-5 then
      OutwardDir := OffsetVec / Len
    else if CapsuleHemispheres and (Abs(OldWorldPos.Y - SpineY) > 1e-5) then
      OutwardDir := Vector3(0.0, Sign(OldWorldPos.Y - SpineY), 0.0)
    else
      OutwardDir := Vector3(1.0, 0.0, 0.0);

    TargetPos := SpinePt + OutwardDir * ActualRadius;
    NewWorldPos := Lerp(Blend, OldWorldPos, TargetPos);
    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if OrientRadially then
    begin
      if Abs(OutwardDir.Y) > 0.99 then
        Side := TVector3.CrossProduct(OutwardDir, Vector3(0, 0, 1))
      else
        Side := TVector3.CrossProduct(OutwardDir, Vector3(0, 1, 0));
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, OutwardDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, OutwardDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), OutwardDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCassiniOval(
  const FocusHalfDistA: Single;
  const ShapeRatioBOverA: Single;
  const VerticalRimWave: Single;
  const OrientMode: Integer): Boolean;
const
  DeltaTheta = 1e-3;
var
  I, Count: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, NewWorldPos, WorldDelta, LocalDelta: TVector3;
  PosMinus, PosPlus, LookDir, CurWorldPos, CurDir, CurUp, Side, NewUp: TVector3;
  ActualA, CVal, C4, AvgDist, Theta: Single;

  function EvalCassiniPoint(const Angle: Single): TVector3;
  var
    SinT, CosT, Sin2T, Cos2T, InnerRad, Rad: Single;
  begin
    SinCos(Angle, SinT, CosT);
    SinCos(2.0 * Angle, Sin2T, Cos2T);
    InnerRad := Cos2T + Sqrt(Max(0.0, C4 - Sqr(Sin2T)));
    Rad := ActualA * Sqrt(Max(0.0, InnerRad));
    Result := Vector3(
      Center.X + Rad * CosT,
      Center.Y + VerticalRimWave * Cos2T,
      Center.Z + Rad * SinT);
  end;

begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;
  CVal := Max(1.0001, Abs(ShapeRatioBOverA));
  C4 := Sqr(Sqr(CVal));

  ActualA := FocusHalfDistA;
  if ActualA <= 1e-4 then
  begin
    AvgDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      OldWorldPos := GetTransformWorkingPos(Targets[I]);
      AvgDist := AvgDist + Hypot(OldWorldPos.X - Center.X, OldWorldPos.Z - Center.Z);
    end;
    AvgDist := AvgDist / Single(Count);
    if AvgDist > 1e-4 then
      ActualA := AvgDist / Sqrt(1.0 + Sqr(CVal))
    else
      ActualA := 5.0;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    Theta := (2.0 * Pi * Single(I)) / Single(Count);
    OldWorldPos := GetTransformWorkingPos(T);
    NewWorldPos := EvalCassiniPoint(Theta);

    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      if OrientMode = 1 then
      begin
        PosMinus := EvalCassiniPoint(Theta - DeltaTheta);
        PosPlus := EvalCassiniPoint(Theta + DeltaTheta);
        LookDir := PosPlus - PosMinus;
        if LookDir.LengthSqr <= Sqr(1e-5) then
          LookDir := Vector3(-Sin(Theta), 0.0, Cos(Theta));
      end else
      begin
        LookDir := Center - NewWorldPos;
        LookDir.Y := 0.0;
        if LookDir.LengthSqr <= Sqr(1e-5) then
          LookDir := Vector3(-Cos(Theta), 0.0, -Sin(Theta));
      end;
      LookDir := LookDir.Normalize;

      if Abs(LookDir.Y) > 0.99 then
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 0, 1))
      else
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 1, 0));
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnCatenoid(
  const WaistRadius: Single;
  const HeightSpan: Single;
  const NeckCurvature: Single;
  const OrientMode: Integer): Boolean;
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  I, Count: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, NewWorldPos, WorldDelta, LocalDelta: TVector3;
  LookDir, CurWorldPos, CurDir, CurUp, Side, NewUp: TVector3;
  ActualWaist, ActualHeight, Kappa, AvgDist, U, Theta, SinT, CosT, RadAtU, DrDy: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;
  ActualWaist := WaistRadius;
  if ActualWaist <= 1e-4 then
  begin
    AvgDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      OldWorldPos := GetTransformWorkingPos(Targets[I]);
      AvgDist := AvgDist + Hypot(OldWorldPos.X - Center.X, OldWorldPos.Z - Center.Z);
    end;
    AvgDist := AvgDist / Single(Count);
    if AvgDist > 1e-4 then
      ActualWaist := AvgDist
    else
      ActualWaist := 4.0;
  end;

  ActualHeight := HeightSpan;
  if ActualHeight <= 1e-4 then
    ActualHeight := ActualWaist * 2.0;
  Kappa := Max(0.01, Abs(NeckCurvature));

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    U := -1.0 + (2.0 * Single(I)) / Single(Count - 1);
    RadAtU := ActualWaist * Cosh(Kappa * U);
    Theta := Single(I) * GoldenAngle;
    SinCos(Theta, SinT, CosT);

    OldWorldPos := GetTransformWorkingPos(T);
    NewWorldPos := Vector3(
      Center.X + RadAtU * CosT,
      Center.Y + 0.5 * ActualHeight * U,
      Center.Z + RadAtU * SinT);

    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      DrDy := (2.0 * Kappa * ActualWaist / ActualHeight) * Sinh(Kappa * U);
      if OrientMode = 1 then
      begin
        { Outward catenoid minimal-surface normal: (cos Theta, -dr/dy, sin Theta) }
        LookDir := Vector3(CosT, -DrDy, SinT);
      end else
      begin
        { Catenary meridian tangent pointing upward along the profile }
        LookDir := Vector3(DrDy * CosT, 1.0, DrDy * SinT);
      end;
      LookDir := LookDir.Normalize;

      if Abs(LookDir.Y) > 0.99 then
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 0, 1))
      else
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 1, 0));
      if Side.LengthSqr <= Sqr(1e-5) then
        Side := Vector3(-SinT, 0.0, CosT);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.BarrelPincushionSelected(
  const Axis: Integer;
  const BulgeFactor: Single;
  const ScaleObjects: Boolean): Boolean;
var
  I, Count, SpineAxis, Perp1, Perp2: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, NewWorldPos, WorldDelta, LocalDelta, NewScale: TVector3;
  MaxAbsAlong, HalfSpan, U, ScalePerp: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  SpineAxis := Clamped(Axis, 0, 2);
  Perp1 := (SpineAxis + 1) mod 3;
  Perp2 := (SpineAxis + 2) mod 3;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  MaxAbsAlong := 0.0;
  for I := 0 to Count - 1 do
  begin
    OldWorldPos := GetTransformWorkingPos(Targets[I]);
    MaxAbsAlong := Max(MaxAbsAlong, Abs(OldWorldPos.Data[SpineAxis] - Center.Data[SpineAxis]));
  end;
  HalfSpan := Max(1e-4, MaxAbsAlong);

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    OldWorldPos := GetTransformWorkingPos(T);
    if MaxAbsAlong > 1e-4 then
      U := Clamped((OldWorldPos.Data[SpineAxis] - Center.Data[SpineAxis]) / HalfSpan, -1.0, 1.0)
    else
      U := 0.0;

    ScalePerp := Max(0.05, 1.0 + BulgeFactor * (1.0 - Sqr(U)));

    NewWorldPos := OldWorldPos;
    NewWorldPos.Data[Perp1] := Center.Data[Perp1] + (OldWorldPos.Data[Perp1] - Center.Data[Perp1]) * ScalePerp;
    NewWorldPos.Data[Perp2] := Center.Data[Perp2] + (OldWorldPos.Data[Perp2] - Center.Data[Perp2]) * ScalePerp;

    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if ScaleObjects and (Abs(ScalePerp - 1.0) > 1e-4) then
    begin
      NewScale := T.Scale;
      NewScale.Data[Perp1] := NewScale.Data[Perp1] * ScalePerp;
      NewScale.Data[Perp2] := NewScale.Data[Perp2] * ScalePerp;
      T.Scale := NewScale;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInHippopede(
  const Radius: Single;
  const PinchLambda: Single;
  const OrientMode: Integer): Boolean;
const
  DeltaTheta = 1e-3;
var
  I, Count: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, NewWorldPos, WorldDelta, LocalDelta: TVector3;
  PosMinus, PosPlus, LookDir, CurWorldPos, CurDir, CurUp, Side, NewUp: TVector3;
  ActualRadius, Lambda, SqrtLambda, AvgDist, Theta: Single;

  function EvalHippopedePoint(const Angle: Single): TVector3;
  var
    SinT, CosT, RXZ: Single;
  begin
    SinCos(Angle, SinT, CosT);
    RXZ := ActualRadius * Sqrt(Max(0.0, 1.0 - Lambda * Sqr(SinT)));
    Result := Vector3(
      Center.X + RXZ * CosT,
      Center.Y + ActualRadius * SqrtLambda * SinT,
      Center.Z + RXZ * SinT);
  end;

begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  Lambda := Clamped(PinchLambda, 0.0, 1.0);
  SqrtLambda := Sqrt(Lambda);

  ActualRadius := Radius;
  if ActualRadius <= 1e-4 then
  begin
    AvgDist := 0.0;
    for I := 0 to Count - 1 do
      AvgDist := AvgDist + PointsDistance(GetTransformWorkingPos(Targets[I]), Center);
    AvgDist := AvgDist / Single(Count);
    if AvgDist > 1e-4 then
      ActualRadius := AvgDist
    else
      ActualRadius := 6.0;
  end;

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    Theta := (2.0 * Pi * Single(I)) / Single(Count);
    OldWorldPos := GetTransformWorkingPos(T);
    NewWorldPos := EvalHippopedePoint(Theta);

    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      if OrientMode = 1 then
      begin
        LookDir := NewWorldPos - Center;
        if LookDir.LengthSqr <= Sqr(1e-5) then
          LookDir := Vector3(Cos(Theta), 0.0, Sin(Theta));
      end else
      begin
        PosMinus := EvalHippopedePoint(Theta - DeltaTheta);
        PosPlus := EvalHippopedePoint(Theta + DeltaTheta);
        LookDir := PosPlus - PosMinus;
        if LookDir.LengthSqr <= Sqr(1e-5) then
          LookDir := Vector3(-Sin(Theta), 0.0, Cos(Theta));
      end;
      LookDir := LookDir.Normalize;

      if Abs(LookDir.Y) > 0.99 then
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 0, 1))
      else
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 1, 0));
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnHelicoid(
  const OuterRadius: Single;
  const HeightSpan: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  I, Count: Integer;
  T: TCastleTransform;
  Targets: array of TCastleTransform;
  Center, OldWorldPos, NewWorldPos, WorldDelta, LocalDelta: TVector3;
  LookDir, CurWorldPos, CurDir, CurUp, Side, NewUp: TVector3;
  ActualRadius, ActualHeight, ActualTurns, PitchPerRad, AvgDist, U, Theta, SinT, CosT, SignedS: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  Count := 0;
  SetLength(Targets, SelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
    begin
      Targets[Count] := Boxes[I].Parent;
      Inc(Count);
    end;

  if Count < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  ActualRadius := OuterRadius;
  if ActualRadius <= 1e-4 then
  begin
    AvgDist := 0.0;
    for I := 0 to Count - 1 do
    begin
      OldWorldPos := GetTransformWorkingPos(Targets[I]);
      AvgDist := AvgDist + Hypot(OldWorldPos.X - Center.X, OldWorldPos.Z - Center.Z);
    end;
    AvgDist := AvgDist / Single(Count);
    if AvgDist > 1e-4 then
      ActualRadius := AvgDist
    else
      ActualRadius := 5.0;
  end;

  ActualHeight := HeightSpan;
  if ActualHeight <= 1e-4 then
    ActualHeight := ActualRadius * 2.0;

  ActualTurns := Turns;
  if Abs(ActualTurns) <= 1e-4 then
    ActualTurns := 1.0;

  PitchPerRad := ActualHeight / (2.0 * Pi * ActualTurns);

  for I := 0 to Count - 1 do
  begin
    T := Targets[I];
    if T.Parent = nil then Continue;

    U := -1.0 + (2.0 * Single(I)) / Single(Count - 1);
    Theta := Pi * ActualTurns * U;
    SinCos(Theta, SinT, CosT);
    if (I and 1) = 0 then
      SignedS := ActualRadius
    else
      SignedS := -ActualRadius;

    OldWorldPos := GetTransformWorkingPos(T);
    NewWorldPos := Vector3(
      Center.X + SignedS * CosT,
      Center.Y + 0.5 * ActualHeight * U,
      Center.Z + SignedS * SinT);

    WorldDelta := NewWorldPos - OldWorldPos;
    if WorldDelta.LengthSqr > Sqr(1e-5) then
    begin
      LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta);
      T.Translation := T.Translation + LocalDelta;
      Result := true;
    end;

    if (OrientMode = 1) or (OrientMode = 2) then
    begin
      if OrientMode = 1 then
      begin
        { Analytical Helicoid minimal-surface normal: (c*sin Theta, R, -c*cos Theta) }
        LookDir := Vector3(PitchPerRad * SinT, ActualRadius, -PitchPerRad * CosT);
      end else
      begin
        { Straight horizontal Helicoid ruling direction }
        LookDir := Vector3(CosT, 0.0, SinT);
      end;
      LookDir := LookDir.Normalize;

      if Abs(LookDir.Y) > 0.99 then
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 0, 1))
      else
        Side := TVector3.CrossProduct(LookDir, Vector3(0, 1, 0));
      if Side.LengthSqr <= Sqr(1e-5) then
        Side := Vector3(-SinT, 0.0, CosT);
      Side := Side.Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.WaveDeformSelected(
  const WaveAxis: Integer;
  const DisplaceAxis: Integer;
  const Amplitude: Single;
  const Wavelength: Single;
  const PhaseRad: Single;
  const OrientNormals: Boolean): Boolean;
var
  Targets: array of TCastleTransform;
  Positions: array of TVector3;
  N, I, WAxis, DAxis: Integer;
  T: TCastleTransform;
  Center, P, NewPos, TangentVec, NormalVec, CurWorldPos, CurDir, CurUp: TVector3;
  MinW, MaxW, ActualWavelength, KWave, U, Phi, Slope: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Targets, FMaxSelectedCount);
  N := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Targets[N] := T;
      Inc(N);
    end;
  end;
  if N < 2 then Exit;

  WAxis := Clamped(WaveAxis, 0, 2);
  DAxis := Clamped(DisplaceAxis, 0, 2);
  if DAxis = WAxis then
    DAxis := (WAxis + 1) mod 3;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  SetLength(Positions, N);
  MinW := MaxSingle;
  MaxW := -MaxSingle;
  for I := 0 to N - 1 do
  begin
    Positions[I] := GetTransformWorkingPos(Targets[I]);
    MinW := Min(MinW, Positions[I].Data[WAxis]);
    MaxW := Max(MaxW, Positions[I].Data[WAxis]);
  end;

  ActualWavelength := Wavelength;
  if ActualWavelength <= 1e-4 then
  begin
    ActualWavelength := MaxW - MinW;
    if ActualWavelength < 1e-3 then
      ActualWavelength := 10.0;
  end;
  KWave := (2.0 * Pi) / ActualWavelength;

  for I := 0 to N - 1 do
  begin
    T := Targets[I];
    P := Positions[I];
    U := P.Data[WAxis] - Center.Data[WAxis];
    Phi := KWave * U + PhaseRad;

    NewPos := P;
    NewPos.Data[DAxis] := P.Data[DAxis] + Amplitude * Sin(Phi);

    if not TVector3.Equals(P, NewPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if OrientNormals and T.HasWorldTransform then
    begin
      Slope := Amplitude * KWave * Cos(Phi);

      TangentVec := TVector3.Zero;
      TangentVec.Data[WAxis] := 1.0;
      TangentVec.Data[DAxis] := Slope;
      TangentVec := TangentVec.Normalize;

      NormalVec := TVector3.Zero;
      NormalVec.Data[DAxis] := 1.0;
      NormalVec.Data[WAxis] := -Slope;
      NormalVec := NormalVec.Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, TangentVec, 1e-4)) or
         (not TVector3.Equals(CurUp, NormalVec, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), TangentVec, NormalVec);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnEnneperSurface(
  const ScaleRadius: Single;
  const MaxR: Single;
  const OrderK: Integer;
  const OrientMode: Integer): Boolean;
var
  Targets: array of TCastleTransform;
  N, I, K, M, P: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, LookDir, NewUp, Side, CurWorldPos, CurDir, CurUp: TVector3;
  ActualScale, ActualMaxR, SumDist, U, RParam, Theta, SinT, CosT: Single;
  RK, R2K, RP, RM, InvDenom, DX, DY, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Targets, FMaxSelectedCount);
  N := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Targets[N] := T;
      Inc(N);
    end;
  end;
  if N < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  K := Max(1, OrderK);
  M := 2 * K + 1;
  P := K + 1;
  ActualMaxR := Clamped(MaxR, 0.2, 1.8);

  ActualScale := ScaleRadius;
  if ActualScale <= 1e-4 then
  begin
    SumDist := 0.0;
    for I := 0 to N - 1 do
      SumDist := SumDist + PointsDistance(GetTransformWorkingPos(Targets[I]), Center);
    ActualScale := (SumDist / N) / Max(0.5, ActualMaxR);
    if ActualScale < 1e-3 then
      ActualScale := 4.0;
  end;

  for I := 0 to N - 1 do
  begin
    T := Targets[I];
    CurPos := GetTransformWorkingPos(T);
    U := I / (N - 1);
    RParam := ActualMaxR * Sqrt(U);
    Theta := 2.0 * Pi * U;
    SinCos(Theta, SinT, CosT);

    RM := Power(RParam, M);
    RP := Power(RParam, P);
    RK := Power(RParam, K);
    R2K := Sqr(RK);

    NewPos.X := Center.X + ActualScale * (RParam * CosT - (RM / M) * Cos(M * Theta));
    NewPos.Y := Center.Y + ActualScale * ((2.0 / P) * RP * Cos(P * Theta));
    NewPos.Z := Center.Z + ActualScale * (-RParam * SinT - (RM / M) * Sin(M * Theta));

    if not TVector3.Equals(CurPos, NewPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      if OrientMode = 1 then
      begin
        // Exact Gauss-map unit normal of Enneper's minimal surface:
        InvDenom := 1.0 / (1.0 + R2K);
        LookDir := Vector3(
          2.0 * RK * Cos(K * Theta) * InvDenom,
          (1.0 - R2K) * InvDenom,
          2.0 * RK * Sin(K * Theta) * InvDenom);
      end else
      begin
        // Azimuthal derivative dPos/dTheta on Enneper surface:
        if RParam > 1e-4 then
        begin
          DX := -RParam * SinT + RM * Sin(M * Theta);
          DY := -2.0 * RP * Sin(P * Theta);
          DZ := -RParam * CosT - RM * Cos(M * Theta);
          LookDir := Vector3(DX, DY, DZ);
        end else
          LookDir := Vector3(0.0, 0.0, -1.0);
      end;

      if LookDir.LengthSqr > 1e-8 then
      begin
        LookDir := LookDir.Normalize;
        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInGearWheel(
  const PitchRadius: Single;
  const ToothDepth: Single;
  const TeethCount: Integer;
  const SharpSawtooth: Boolean;
  const OrientMode: Integer): Boolean;
var
  Targets: array of TCastleTransform;
  N, I, M: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, LookDir, NewUp, Side, CurWorldPos, CurDir, CurUp: TVector3;
  ActualPitchR, SumDist, Theta, SinT, CosT, Tau, RVal, DRDTheta, DX, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Targets, FMaxSelectedCount);
  N := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Targets[N] := T;
      Inc(N);
    end;
  end;
  if N < 2 then Exit;

  if (FPivotMode = pmPrimarySelected) and (Targets[0] <> nil) then
    Center := GetTransformWorkingPos(Targets[0])
  else
    Center := SelectionWorkingCenter;

  M := Max(1, TeethCount);
  ActualPitchR := PitchRadius;
  if ActualPitchR <= 1e-4 then
  begin
    SumDist := 0.0;
    for I := 0 to N - 1 do
    begin
      CurPos := GetTransformWorkingPos(Targets[I]);
      SumDist := SumDist + Hypot(CurPos.X - Center.X, CurPos.Z - Center.Z);
    end;
    ActualPitchR := SumDist / N;
    if ActualPitchR < 1e-3 then
      ActualPitchR := 8.0;
  end;

  for I := 0 to N - 1 do
  begin
    T := Targets[I];
    CurPos := GetTransformWorkingPos(T);
    Theta := (2.0 * Pi * I) / N;
    SinCos(Theta, SinT, CosT);

    if SharpSawtooth then
    begin
      Tau := Frac((M * I) / N);
      if Tau < 0.0 then
        Tau := Tau + 1.0;
      RVal := Max(0.05, ActualPitchR + ToothDepth * (2.0 * Tau - 1.0));
      DRDTheta := (ToothDepth * M) / Pi;
    end else
    begin
      RVal := Max(0.05, ActualPitchR + ToothDepth * Cos(M * Theta));
      DRDTheta := -ToothDepth * M * Sin(M * Theta);
    end;

    NewPos.X := Center.X + RVal * CosT;
    NewPos.Y := Center.Y;
    NewPos.Z := Center.Z + RVal * SinT;

    if not TVector3.Equals(CurPos, NewPos, 1e-5) then
    begin
      SetTransformWorkingPos(T, NewPos);
      Result := true;
    end;

    if (OrientMode in [1, 2]) and T.HasWorldTransform then
    begin
      DX := DRDTheta * CosT - RVal * SinT;
      DZ := DRDTheta * SinT + RVal * CosT;
      if OrientMode = 1 then
        LookDir := Vector3(DZ, 0.0, -DX)
      else
        LookDir := Vector3(DX, 0.0, DZ);

      if LookDir.LengthSqr < 1e-8 then
        LookDir := Vector3(CosT, 0.0, SinT);

      LookDir := LookDir.Normalize;
      NewUp := Vector3(0, 1, 0);
      Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
      NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

      T.GetWorldView(CurWorldPos, CurDir, CurUp);
      if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
         (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
      begin
        T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SaddleDomeDeformSelected(
  const DisplaceAxis: Integer;
  const CurvatureU: Single;
  const CurvatureV: Single;
  const OrientNormals: Boolean): Boolean;
var
  TopLevel: TCastleTransformList;
  I, DAxis, UAxis, VAxis: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, CurWorldPos, CurDir, CurUp, TanU, TanV, SurfNormal, LookDir, NewUp, Side: TVector3;
  HalfSpanU, HalfSpanV, UVal, VVal, DeltaD, SlopeU, SlopeV: Single;
begin
  Result := false;
  if SelectedCount < 2 then
    Exit;
  if (Abs(CurvatureU) < 1e-6) and (Abs(CurvatureV) < 1e-6) then
    Exit;

  DAxis := Clamped(DisplaceAxis, 0, 2);
  case DAxis of
    0: begin UAxis := 1; VAxis := 2; end;
    1: begin UAxis := 0; VAxis := 2; end;
  else
    begin UAxis := 0; VAxis := 1; end;
  end;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    if TopLevel.Count < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;
    HalfSpanU := 0.0;
    HalfSpanV := 0.0;
    for I := 0 to TopLevel.Count - 1 do
    begin
      CurPos := GetTransformWorkingPos(TopLevel[I]);
      HalfSpanU := Max(HalfSpanU, Abs(CurPos.Data[UAxis] - Center.Data[UAxis]));
      HalfSpanV := Max(HalfSpanV, Abs(CurPos.Data[VAxis] - Center.Data[VAxis]));
    end;
    if HalfSpanU < 1e-4 then
      HalfSpanU := 5.0;
    if HalfSpanV < 1e-4 then
      HalfSpanV := 5.0;

    for I := 0 to TopLevel.Count - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);
      UVal := Clamped((CurPos.Data[UAxis] - Center.Data[UAxis]) / HalfSpanU, -1.0, 1.0);
      VVal := Clamped((CurPos.Data[VAxis] - Center.Data[VAxis]) / HalfSpanV, -1.0, 1.0);
      DeltaD := CurvatureU * Sqr(UVal) + CurvatureV * Sqr(VVal);

      NewPos := CurPos;
      NewPos.Data[DAxis] := CurPos.Data[DAxis] + DeltaD;

      if not TVector3.Equals(CurPos, NewPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;

      if OrientNormals and T.HasWorldTransform then
      begin
        SlopeU := (2.0 * CurvatureU * UVal) / HalfSpanU;
        SlopeV := (2.0 * CurvatureV * VVal) / HalfSpanV;

        TanU := TVector3.Zero;
        TanU.Data[UAxis] := 1.0;
        TanU.Data[DAxis] := SlopeU;
        TanU := TanU.Normalize;

        TanV := TVector3.Zero;
        TanV.Data[VAxis] := 1.0;
        TanV.Data[DAxis] := SlopeV;
        TanV := TanV.Normalize;

        SurfNormal := TVector3.CrossProduct(TanV, TanU);
        if SurfNormal.Data[DAxis] < 0.0 then
          SurfNormal := -SurfNormal;
        if SurfNormal.LengthSqr < 1e-8 then
        begin
          SurfNormal := TVector3.Zero;
          SurfNormal.Data[DAxis] := 1.0;
        end else
          SurfNormal := SurfNormal.Normalize;

        LookDir := TanU;
        NewUp := SurfNormal;
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnKleinBottle(
  const MajorRadius: Single;
  const LobeRadius: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TCastleTransformList;
  I, N: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, CurWorldPos, CurDir, CurUp, LookDir, NewUp, Side: TVector3;
  AutoR, ActualR, ActualA, ActualW: Single;
  UParam, VParam, HalfU, SinHalfU, CosHalfU, SinV, CosV, Sin2V, Cos2V, Rho, DRhoDU, DX, DY, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then
    Exit;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;
    if MajorRadius > 1e-4 then
      ActualR := MajorRadius
    else
    begin
      AutoR := 0.0;
      for I := 0 to N - 1 do
      begin
        CurPos := GetTransformWorkingPos(TopLevel[I]);
        AutoR := AutoR + Hypot(CurPos.X - Center.X, CurPos.Z - Center.Z);
      end;
      AutoR := AutoR / N;
      if AutoR < 1e-4 then
        AutoR := 8.0;
      ActualR := AutoR;
    end;

    ActualA := Max(0.05, Abs(LobeRadius));
    if Abs(Turns) < 1e-4 then
      ActualW := 1.0
    else
      ActualW := Turns;

    for I := 0 to N - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);
      UParam := (2.0 * Pi * I) / N;
      VParam := (2.0 * Pi * ActualW * I) / N;
      HalfU := 0.5 * UParam;
      SinCos(HalfU, SinHalfU, CosHalfU);
      SinCos(VParam, SinV, CosV);
      SinCos(2.0 * VParam, Sin2V, Cos2V);

      Rho := ActualR + ActualA * (CosHalfU * SinV - SinHalfU * Sin2V);
      NewPos.X := Center.X + Rho * Cos(UParam);
      NewPos.Y := Center.Y + ActualA * (SinHalfU * SinV + CosHalfU * Sin2V);
      NewPos.Z := Center.Z + Rho * Sin(UParam);

      if not TVector3.Equals(CurPos, NewPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;

      if (OrientMode in [1, 2]) and T.HasWorldTransform then
      begin
        if OrientMode = 1 then
        begin
          DRhoDU := ActualA * (
            (-0.5 * SinHalfU * SinV + CosHalfU * ActualW * CosV) -
            (0.5 * CosHalfU * Sin2V + SinHalfU * 2.0 * ActualW * Cos2V));
          DX := DRhoDU * Cos(UParam) - Rho * Sin(UParam);
          DY := ActualA * (
            (0.5 * CosHalfU * SinV + SinHalfU * ActualW * CosV) +
            (-0.5 * SinHalfU * Sin2V + CosHalfU * 2.0 * ActualW * Cos2V));
          DZ := DRhoDU * Sin(UParam) + Rho * Cos(UParam);
          LookDir := Vector3(DX, DY, DZ);
        end else
        begin
          LookDir := Vector3(NewPos.X - Center.X, 0.0, NewPos.Z - Center.Z);
        end;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(Cos(UParam), 0.0, Sin(UParam));
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInFermatSpiral(
  const OuterRadius: Single;
  const Turns: Single;
  const VerticalRise: Single;
  const DualArmPinwheel: Boolean;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TCastleTransformList;
  I, N, ArmIdx, ArmCount: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, CurWorldPos, CurDir, CurUp, LookDir, NewUp, Side: TVector3;
  AutoR, ActualR, ActualW, UParam, RVal, Theta, PhiOffset, SinT, CosT, DRDU, DThetaDU, DX, DY, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then
    Exit;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;
    if OuterRadius > 1e-4 then
      ActualR := OuterRadius
    else
    begin
      AutoR := 0.0;
      for I := 0 to N - 1 do
      begin
        CurPos := GetTransformWorkingPos(TopLevel[I]);
        AutoR := Max(AutoR, Hypot(CurPos.X - Center.X, CurPos.Z - Center.Z));
      end;
      if AutoR < 1e-4 then
        AutoR := 10.0;
      ActualR := AutoR;
    end;

    if Abs(Turns) < 1e-4 then
      ActualW := 1.0
    else
      ActualW := Turns;

    for I := 0 to N - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);

      if DualArmPinwheel then
      begin
        ArmIdx := I div 2;
        ArmCount := (N + 1 - (I mod 2)) div 2;
        if ArmCount <= 1 then
          UParam := 1.0
        else
          UParam := (ArmIdx + 1) / ArmCount;
        if (I mod 2) = 1 then
          PhiOffset := Pi
        else
          PhiOffset := 0.0;
      end else
      begin
        UParam := I / (N - 1);
        PhiOffset := 0.0;
      end;

      RVal := ActualR * Sqrt(Max(0.0, UParam));
      Theta := 2.0 * Pi * ActualW * UParam + PhiOffset;
      SinCos(Theta, SinT, CosT);

      NewPos.X := Center.X + RVal * CosT;
      NewPos.Y := Center.Y + VerticalRise * (UParam - 0.5);
      NewPos.Z := Center.Z + RVal * SinT;

      if not TVector3.Equals(CurPos, NewPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;

      if (OrientMode in [1, 2]) and T.HasWorldTransform then
      begin
        if OrientMode = 1 then
        begin
          if UParam < 1e-4 then
          begin
            DX := Cos(PhiOffset);
            DY := 0.0;
            DZ := Sin(PhiOffset);
          end else
          begin
            DRDU := ActualR / (2.0 * Sqrt(UParam));
            DThetaDU := 2.0 * Pi * ActualW;
            DX := DRDU * CosT - RVal * SinT * DThetaDU;
            DY := VerticalRise;
            DZ := DRDU * SinT + RVal * CosT * DThetaDU;
          end;
          LookDir := Vector3(DX, DY, DZ);
        end else
        begin
          LookDir := Vector3(CosT, 0.0, SinT);
        end;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(CosT, 0.0, SinT);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.OctahedralDeformSelected(
  const Radius: Single;
  const ExponentP: Single;
  const Strength: Single;
  const OrientNormals: Boolean): Boolean;
var
  TopLevel: TCastleTransformList;
  I, N, ValidCount: Integer;
  T: TCastleTransform;
  Center, CurPos, Rel, TargetPos, NewPos, Grad, LookDir, NewUp, Side, CurWorldPos, CurDir, CurUp: TVector3;
  PExp, ActualStrength, ActualR, SumNorm, LpNorm: Single;

  function SignedPowPMinus1(const V: Single): Single;
  begin
    if Abs(V) < 1e-5 then
      Result := 0.0
    else if V > 0.0 then
      Result := Power(V, PExp - 1.0)
    else
      Result := -Power(-V, PExp - 1.0);
  end;

begin
  Result := false;
  if SelectedCount < 2 then
    Exit;

  PExp := Clamped(ExponentP, 0.25, 16.0);
  ActualStrength := Clamped(Strength, 0.0, 1.0);
  if (ActualStrength < 1e-6) and (not OrientNormals) then
    Exit;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;

    if Radius > 1e-4 then
      ActualR := Radius
    else
    begin
      SumNorm := 0.0;
      ValidCount := 0;
      for I := 0 to N - 1 do
      begin
        Rel := GetTransformWorkingPos(TopLevel[I]) - Center;
        LpNorm := Power(
          Power(Abs(Rel.X), PExp) +
          Power(Abs(Rel.Y), PExp) +
          Power(Abs(Rel.Z), PExp), 1.0 / PExp);
        if LpNorm > 1e-4 then
        begin
          SumNorm := SumNorm + LpNorm;
          Inc(ValidCount);
        end;
      end;
      if ValidCount > 0 then
        ActualR := SumNorm / ValidCount
      else
        ActualR := 10.0;
    end;

    for I := 0 to N - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);
      Rel := CurPos - Center;
      LpNorm := Power(
        Power(Abs(Rel.X), PExp) +
        Power(Abs(Rel.Y), PExp) +
        Power(Abs(Rel.Z), PExp), 1.0 / PExp);

      if LpNorm > 1e-5 then
      begin
        TargetPos := Center + Rel * (ActualR / LpNorm);
        NewPos := Lerp(ActualStrength, CurPos, TargetPos);
        if not TVector3.Equals(CurPos, NewPos, 1e-5) then
        begin
          SetTransformWorkingPos(T, NewPos);
          Result := true;
        end;

        if OrientNormals and T.HasWorldTransform then
        begin
          Grad := Vector3(
            SignedPowPMinus1(Rel.X),
            SignedPowPMinus1(Rel.Y),
            SignedPowPMinus1(Rel.Z));
          if Grad.LengthSqr < 1e-8 then
            LookDir := Rel.Normalize
          else
            LookDir := Grad.Normalize;

          NewUp := Vector3(0, 1, 0);
          if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
            NewUp := Vector3(1, 0, 0);
          Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
          NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

          T.GetWorldView(CurWorldPos, CurDir, CurUp);
          if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
             (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
          begin
            T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
            Result := true;
          end;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnDiniSurface(
  const RadiusA: Single;
  const PitchB: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TCastleTransformList;
  I, N: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, LookDir, NewUp, Side, CurWorldPos, CurDir, CurUp: TVector3;
  AutoA, ActualA, ActualW, TParam, UParam, VParam, SinU, CosU, SinV, CosV, TanHalfV: Single;
  DUDT, DVDT, DX, DY, DZ: Single;
begin
  Result := false;
  if SelectedCount < 2 then
    Exit;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;

    if RadiusA > 1e-4 then
      ActualA := RadiusA
    else
    begin
      AutoA := 0.0;
      for I := 0 to N - 1 do
      begin
        CurPos := GetTransformWorkingPos(TopLevel[I]);
        AutoA := Max(AutoA, Hypot(CurPos.X - Center.X, CurPos.Z - Center.Z));
      end;
      if AutoA < 1e-4 then
        AutoA := 8.0;
      ActualA := AutoA;
    end;

    if Abs(Turns) < 1e-4 then
      ActualW := 1.0
    else
      ActualW := Turns;

    DUDT := 2.0 * Pi * ActualW;
    DVDT := Pi / 3.0;

    for I := 0 to N - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);
      TParam := I / (N - 1);
      UParam := DUDT * TParam;
      VParam := (Pi / 6.0) + DVDT * TParam;
      SinCos(UParam, SinU, CosU);
      SinCos(VParam, SinV, CosV);
      TanHalfV := Max(1e-5, Tan(0.5 * VParam));

      NewPos.X := Center.X + ActualA * CosU * SinV;
      NewPos.Z := Center.Z + ActualA * SinU * SinV;
      NewPos.Y := Center.Y + ActualA * (CosV + Ln(TanHalfV)) + PitchB * UParam;

      if not TVector3.Equals(CurPos, NewPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;

      if (OrientMode in [1, 2]) and T.HasWorldTransform then
      begin
        if OrientMode = 1 then
        begin
          DX := ActualA * (-SinU * DUDT * SinV + CosU * CosV * DVDT);
          DZ := ActualA * (CosU * DUDT * SinV + SinU * CosV * DVDT);
          DY := ActualA * (-SinV + (1.0 / Max(1e-4, SinV))) * DVDT + PitchB * DUDT;
          LookDir := Vector3(DX, DY, DZ);
        end else
        begin
          LookDir := Vector3(CosU, 0.0, SinU);
        end;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(CosU, 0.0, SinU);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCornuSpiral(
  const ScaleLength: Single;
  const MaxParamT: Single;
  const HeightSpan: Single;
  const OrientMode: Integer): Boolean;

  procedure EvalFresnel(const SVal: Single; out FresnelC, FresnelS: Single);
  const
    Steps = 64;
  var
    K: Integer;
    HStep, Tau, Angle, Weight, SumC, SumS: Double;
  begin
    if Abs(SVal) < 1e-7 then
    begin
      FresnelC := 0.0;
      FresnelS := 0.0;
      Exit;
    end;
    HStep := SVal / Steps;
    SumC := 0.0;
    SumS := 0.0;
    for K := 0 to Steps do
    begin
      Tau := K * HStep;
      Angle := 0.5 * Pi * Sqr(Tau);
      if (K = 0) or (K = Steps) then
        Weight := 1.0
      else if (K mod 2) = 1 then
        Weight := 4.0
      else
        Weight := 2.0;
      SumC := SumC + Weight * Cos(Angle);
      SumS := SumS + Weight * Sin(Angle);
    end;
    FresnelC := (HStep / 3.0) * SumC;
    FresnelS := (HStep / 3.0) * SumS;
  end;

var
  TopLevel: TCastleTransformList;
  I, N: Integer;
  T: TCastleTransform;
  Center, CurPos, NewPos, LookDir, NewUp, Side, CurWorldPos, CurDir, CurUp: TVector3;
  AutoL, ActualL, ActualTMax, UParam, SVal, FC, FS, Phase, SinP, CosP: Single;
begin
  Result := false;
  if SelectedCount < 2 then
    Exit;

  TopLevel := TCastleTransformList.Create(false);
  try
    for I := 0 to SelectedCount - 1 do
    begin
      T := Selected[I];
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
        TopLevel.Add(T);
    end;

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (TopLevel[0] <> nil) then
      Center := GetTransformWorkingPos(TopLevel[0])
    else
      Center := SelectionWorkingCenter;

    ActualTMax := Clamped(Abs(MaxParamT), 0.2, 3.5);
    if ScaleLength > 1e-4 then
      ActualL := ScaleLength
    else
    begin
      AutoL := 0.0;
      for I := 0 to N - 1 do
      begin
        CurPos := GetTransformWorkingPos(TopLevel[I]);
        AutoL := Max(AutoL, Hypot(CurPos.X - Center.X, CurPos.Z - Center.Z));
      end;
      if AutoL < 1e-4 then
        AutoL := 10.0;
      ActualL := AutoL;
    end;

    for I := 0 to N - 1 do
    begin
      T := TopLevel[I];
      CurPos := GetTransformWorkingPos(T);
      UParam := I / (N - 1);
      SVal := ActualTMax * (2.0 * UParam - 1.0);
      EvalFresnel(SVal, FC, FS);

      NewPos.X := Center.X + ActualL * FC;
      NewPos.Y := Center.Y + HeightSpan * (UParam - 0.5);
      NewPos.Z := Center.Z + ActualL * FS;

      if not TVector3.Equals(CurPos, NewPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;

      if (OrientMode in [1, 2]) and T.HasWorldTransform then
      begin
        Phase := 0.5 * Pi * Sqr(SVal);
        SinCos(Phase, SinP, CosP);
        if OrientMode = 1 then
          LookDir := Vector3(ActualL * CosP, HeightSpan / (2.0 * ActualTMax), ActualL * SinP)
        else
          LookDir := Vector3(-SinP, 0.0, CosP);

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(1.0, 0.0, 0.0);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.GyroidDeformSelected(
  const Wavelength, Amplitude: Single;
  const SchwarzPMode, OrientNormals: Boolean): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, RelVec, TargetPos, GradVec, UnitGrad, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualLambda, WaveK, KX, KY, KZ, SinX, CosX, SinY, CosY, SinZ, CosZ, FieldVal, TotalSpan, Dist: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualLambda := Wavelength;
    if ActualLambda <= 0.0 then
    begin
      TotalSpan := 0.0;
      for I := 0 to N - 1 do
      begin
        Dist := (GetTransformWorkingPos(TCastleTransform(TopLevel[I])) - CenterPos).Length;
        TotalSpan := Max(TotalSpan, Dist * 2.0);
      end;
      ActualLambda := Max(4.0, TotalSpan);
    end;
    ActualLambda := Max(0.25, ActualLambda);
    WaveK := (2.0 * Pi) / ActualLambda;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      RelVec := CurPos - CenterPos;

      KX := WaveK * RelVec.X;
      KY := WaveK * RelVec.Y;
      KZ := WaveK * RelVec.Z;
      SinCos(KX, SinX, CosX);
      SinCos(KY, SinY, CosY);
      SinCos(KZ, SinZ, CosZ);

      if SchwarzPMode then
      begin
        FieldVal := CosX + CosY + CosZ;
        GradVec := Vector3(-WaveK * SinX, -WaveK * SinY, -WaveK * SinZ);
      end else
      begin
        FieldVal := SinX * CosY + SinY * CosZ + SinZ * CosX;
        GradVec := Vector3(
          WaveK * (CosX * CosY - SinZ * SinX),
          WaveK * (-SinX * SinY + CosY * CosZ),
          WaveK * (-SinY * SinZ + CosZ * CosX));
      end;

      if GradVec.LengthSqr > 1e-8 then
        UnitGrad := GradVec.Normalize
      else
        UnitGrad := Vector3(0.0, 1.0, 0.0);

      TargetPos := CurPos + UnitGrad * (Amplitude * FieldVal);
      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientNormals then
      begin
        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(UnitGrad, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(UnitGrad, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, UnitGrad).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, UnitGrad, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), UnitGrad, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnRomanSurface(
  const Radius: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, LookDir, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualR, ActualTurns, TParam, UVal, VVal, SinU, CosU, Sin2U, Cos2U, SinV, CosV, Sin2V, Cos2V: Single;
  DuDt, DvDt, DxDt, DyDt, DzDt, TotalDist, Dist: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualR := Radius;
    if ActualR <= 0.0 then
    begin
      TotalDist := 0.0;
      for I := 0 to N - 1 do
      begin
        Dist := (GetTransformWorkingPos(TCastleTransform(TopLevel[I])) - CenterPos).Length;
        TotalDist := TotalDist + Dist;
      end;
      ActualR := Max(4.0, (TotalDist / N) * 2.0);
    end;
    ActualR := Max(0.1, ActualR);

    ActualTurns := Turns;
    if Abs(ActualTurns) < 0.05 then
      ActualTurns := 2.0;

    DuDt := Pi * ActualTurns;
    DvDt := Pi * 0.5;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      TParam := I / (N - 1);
      UVal := DuDt * TParam;
      VVal := (-Pi * 0.25) + DvDt * TParam;

      SinCos(UVal, SinU, CosU);
      SinCos(2.0 * UVal, Sin2U, Cos2U);
      SinCos(VVal, SinV, CosV);
      SinCos(2.0 * VVal, Sin2V, Cos2V);

      TargetPos := Vector3(
        CenterPos.X + 0.5 * ActualR * Sin2U * Sqr(CosV),
        CenterPos.Y + 0.5 * ActualR * SinU * Sin2V,
        CenterPos.Z + 0.5 * ActualR * CosU * Sin2V);

      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          DxDt := 0.5 * ActualR * (2.0 * DuDt * Cos2U * Sqr(CosV) - DvDt * Sin2U * Sin2V);
          DyDt := 0.5 * ActualR * (DuDt * CosU * Sin2V + 2.0 * DvDt * SinU * Cos2V);
          DzDt := 0.5 * ActualR * (-DuDt * SinU * Sin2V + 2.0 * DvDt * CosU * Cos2V);
          LookDir := Vector3(DxDt, DyDt, DzDt);
        end else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(0.0, 0.0, 1.0);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCochleoid(
  const ScaleRadius, MaxAngleTurns, HeightSpan: Single;
  const SymmetricDualLobe: Boolean;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, LookDir, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualA, ActualTurns, ThetaMax, TParam, Theta, SinT, CosT, RVal, DrDTheta, DThetaDt, DxDt, DyDt, DzDt, TotalDist, Dist: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualA := ScaleRadius;
    if ActualA <= 0.0 then
    begin
      TotalDist := 0.0;
      for I := 0 to N - 1 do
      begin
        Dist := Hypot(
          GetTransformWorkingPos(TCastleTransform(TopLevel[I])).X - CenterPos.X,
          GetTransformWorkingPos(TCastleTransform(TopLevel[I])).Z - CenterPos.Z);
        TotalDist := TotalDist + Dist;
      end;
      ActualA := Max(5.0, (TotalDist / N) * 1.5);
    end;
    ActualA := Max(0.1, ActualA);

    ActualTurns := MaxAngleTurns;
    if Abs(ActualTurns) < 0.05 then
      ActualTurns := 2.0;
    ThetaMax := Pi * ActualTurns;

    if SymmetricDualLobe then
      DThetaDt := 2.0 * ThetaMax
    else
      DThetaDt := ThetaMax;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      TParam := I / (N - 1);
      if SymmetricDualLobe then
        Theta := ThetaMax * (2.0 * TParam - 1.0)
      else
        Theta := ThetaMax * TParam;

      SinCos(Theta, SinT, CosT);
      if Abs(Theta) < 1e-5 then
      begin
        RVal := ActualA;
        DrDTheta := 0.0;
      end else
      begin
        RVal := ActualA * (SinT / Theta);
        DrDTheta := ActualA * ((Theta * CosT - SinT) / Sqr(Theta));
      end;

      TargetPos := Vector3(
        CenterPos.X + RVal * CosT,
        CenterPos.Y + HeightSpan * (TParam - 0.5),
        CenterPos.Z + RVal * SinT);

      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          DxDt := (DrDTheta * CosT - RVal * SinT) * DThetaDt;
          DyDt := HeightSpan;
          DzDt := (DrDTheta * SinT + RVal * CosT) * DThetaDt;
          LookDir := Vector3(DxDt, DyDt, DzDt);
        end else
        begin
          LookDir := Vector3(TargetPos.X - CenterPos.X, 0.0, TargetPos.Z - CenterPos.Z);
          if LookDir.LengthSqr < 1e-8 then
            LookDir := Vector3(CosT, 0.0, SinT);
        end;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(0.0, 0.0, 1.0);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ScherkDeformSelected(
  const Wavelength, Amplitude: Single;
  const SaddleTowerMode, OrientNormals: Boolean): Boolean;
const
  ScherkAlpha = 0.8;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, RelVec, TargetPos, SurfNormal, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualLambda, WaveK, KX, KZ, SinX, CosX, SinZ, CosZ, EX, EZ, InvLn9, FieldVal, DyDx, DyDz, TotalSpan, Dist: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualLambda := Wavelength;
    if ActualLambda <= 0.0 then
    begin
      TotalSpan := 0.0;
      for I := 0 to N - 1 do
      begin
        Dist := (GetTransformWorkingPos(TCastleTransform(TopLevel[I])) - CenterPos).Length;
        TotalSpan := Max(TotalSpan, Dist * 2.0);
      end;
      ActualLambda := Max(4.0, TotalSpan);
    end;
    ActualLambda := Max(0.25, ActualLambda);
    WaveK := (2.0 * Pi) / ActualLambda;
    InvLn9 := 1.0 / Ln(9.0);

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      RelVec := CurPos - CenterPos;

      KX := WaveK * RelVec.X;
      KZ := WaveK * RelVec.Z;
      SinCos(KX, SinX, CosX);
      SinCos(KZ, SinZ, CosZ);

      if SaddleTowerMode then
      begin
        FieldVal := SinX * SinZ;
        DyDx := Amplitude * WaveK * CosX * SinZ;
        DyDz := Amplitude * WaveK * SinX * CosZ;
      end else
      begin
        EX := Max(0.05, 1.0 + ScherkAlpha * CosX);
        EZ := Max(0.05, 1.0 + ScherkAlpha * CosZ);
        FieldVal := InvLn9 * Ln(EZ / EX);
        DyDx := Amplitude * InvLn9 * (ScherkAlpha * WaveK * SinX / EX);
        DyDz := -Amplitude * InvLn9 * (ScherkAlpha * WaveK * SinZ / EZ);
      end;

      TargetPos := Vector3(CurPos.X, CurPos.Y + Amplitude * FieldVal, CurPos.Z);
      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientNormals then
      begin
        SurfNormal := Vector3(-DyDx, 1.0, -DyDz);
        if SurfNormal.LengthSqr > 1e-8 then
          SurfNormal := SurfNormal.Normalize
        else
          SurfNormal := Vector3(0.0, 1.0, 0.0);

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(SurfNormal, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(SurfNormal, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, SurfNormal).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, SurfNormal, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), SurfNormal, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnBoysSurface(
  const Radius, Turns: Single;
  const OrientMode: Integer): Boolean;
const
  Sqrt2 = 1.4142135623730950488;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, LookDir, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualR, ActualTurns, TParam, TotalDist: Single;

  function EvalBoysPoint(const TVal: Single): TVector3;
  var
    U, V, SinU, CosU, Sin2U, Cos2U, Sin3U, SinV, CosV, Cos2V, Sin2V, Denom, KX, KY, KZ: Single;
  begin
    U := Pi * ActualTurns * TVal;
    V := 0.5 * Pi * TVal;
    SinCos(U, SinU, CosU);
    SinCos(2.0 * U, Sin2U, Cos2U);
    Sin3U := Sin(3.0 * U);
    SinCos(V, SinV, CosV);
    Cos2V := Sqr(CosV);
    Sin2V := 2.0 * SinV * CosV;
    Denom := Max(0.1, 2.0 - Sqrt2 * Sin3U * Sin2V);

    KX := (Sqrt2 * Cos2V * Cos2U + CosU * Sin2V) / Denom;
    KZ := (Sqrt2 * Cos2V * Sin2U - SinU * Sin2V) / Denom;
    KY := (3.0 * Cos2V) / Denom - 0.75;

    Result := Vector3(
      CenterPos.X + ActualR * KX,
      CenterPos.Y + ActualR * KY,
      CenterPos.Z + ActualR * KZ);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualR := Radius;
    if ActualR <= 0.0 then
    begin
      TotalDist := 0.0;
      for I := 0 to N - 1 do
        TotalDist := TotalDist + (GetTransformWorkingPos(TCastleTransform(TopLevel[I])) - CenterPos).Length;
      ActualR := Max(2.0, TotalDist / N);
    end;
    ActualR := Max(0.1, ActualR);

    ActualTurns := Turns;
    if Abs(ActualTurns) < 0.05 then
      ActualTurns := 2.0;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      TParam := I / (N - 1);
      TargetPos := EvalBoysPoint(TParam);

      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
          LookDir := EvalBoysPoint(TParam + 0.001) - EvalBoysPoint(TParam - 0.001)
        else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(0.0, 0.0, 1.0);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInBicornCurve(
  const ScaleRadius, CrestHeight: Single;
  const PiriformTeardrop: Boolean;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, LookDir, CurWorldPos, CurDir, CurUp, NewUp, Side: TVector3;
  ActualA, Theta, TotalDist: Single;

  function EvalBicornPoint(const AngleRad: Single): TVector3;
  var
    SinT, CosT, PX, PY, PZ: Single;
  begin
    SinCos(AngleRad, SinT, CosT);
    if PiriformTeardrop then
    begin
      PX := ActualA * CosT;
      PY := CrestHeight * SinT;
      PZ := 0.5 * ActualA * SinT * (1.0 + CosT);
    end else
    begin
      PX := ActualA * SinT;
      PY := CrestHeight * Cos(2.0 * AngleRad);
      PZ := ActualA * (Sqr(CosT) * (2.0 + CosT)) / (3.0 + Sqr(SinT));
    end;
    Result := Vector3(CenterPos.X + PX, CenterPos.Y + PY, CenterPos.Z + PZ);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    ActualA := ScaleRadius;
    if ActualA <= 0.0 then
    begin
      TotalDist := 0.0;
      for I := 0 to N - 1 do
        TotalDist := TotalDist + (GetTransformWorkingPos(TCastleTransform(TopLevel[I])) - CenterPos).Length;
      ActualA := Max(2.0, TotalDist / N);
    end;
    ActualA := Max(0.1, ActualA);

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      CurPos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      TargetPos := EvalBicornPoint(Theta);

      if not TVector3.Equals(CurPos, TargetPos, 1e-5) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
          LookDir := EvalBicornPoint(Theta + 0.001) - EvalBicornPoint(Theta - 0.001)
        else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(1.0, 0.0, 0.0);
        LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1, 0, 0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.StereographicDeformSelected(
  const Radius: Single;
  const Strength: Single;
  const NorthPoleProjection: Boolean;
  const OrientNormals: Boolean): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  Positions: array of TVector3;
  CenterPos, Pos, SpherePos, TargetPos, CurWorldPos, CurDir, CurUp, SurfNormal, UpVec, Side: TVector3;
  MinCorner, MaxCorner: TVector3;
  SpanX, SpanZ, MaxSpan, ActualR, ActualStrength, U, W, RSqr, InvDenom, PoleSign: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    SetLength(Positions, N);
    MinCorner := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxCorner := MinCorner;
    for I := 0 to N - 1 do
    begin
      Positions[I] := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinCorner.X := Min(MinCorner.X, Positions[I].X);
      MinCorner.Y := Min(MinCorner.Y, Positions[I].Y);
      MinCorner.Z := Min(MinCorner.Z, Positions[I].Z);
      MaxCorner.X := Max(MaxCorner.X, Positions[I].X);
      MaxCorner.Y := Max(MaxCorner.Y, Positions[I].Y);
      MaxCorner.Z := Max(MaxCorner.Z, Positions[I].Z);
    end;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    SpanX := MaxCorner.X - MinCorner.X;
    SpanZ := MaxCorner.Z - MinCorner.Z;
    MaxSpan := Max(SpanX, SpanZ);

    if Radius > 1e-4 then
      ActualR := Radius
    else if MaxSpan > 1e-4 then
      ActualR := MaxSpan * 0.5
    else
      ActualR := 5.0;

    ActualStrength := Clamped(Strength, 0.0, 1.0);
    if NorthPoleProjection then
      PoleSign := -1.0
    else
      PoleSign := 1.0;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := Positions[I];
      U := (Pos.X - CenterPos.X) / ActualR;
      W := (Pos.Z - CenterPos.Z) / ActualR;
      RSqr := Sqr(U) + Sqr(W);
      InvDenom := 1.0 / (RSqr + 1.0);

      SpherePos := Vector3(
        CenterPos.X + ActualR * (2.0 * U * InvDenom),
        CenterPos.Y + ActualR * (PoleSign * (RSqr - 1.0) * InvDenom) + (Pos.Y - CenterPos.Y),
        CenterPos.Z + ActualR * (2.0 * W * InvDenom)
      );

      TargetPos := Lerp(ActualStrength, Pos, SpherePos);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientNormals then
      begin
        SurfNormal := Vector3(
          2.0 * U * InvDenom,
          PoleSign * (RSqr - 1.0) * InvDenom,
          2.0 * W * InvDenom
        );
        SurfNormal := Lerp(ActualStrength, Vector3(0.0, 1.0, 0.0), SurfNormal);
        if SurfNormal.LengthSqr < 1e-8 then
          SurfNormal := Vector3(0.0, 1.0, 0.0)
        else
          SurfNormal := SurfNormal.Normalize;

        UpVec := Vector3(0.0, 0.0, 1.0);
        if Abs(TVector3.DotProduct(SurfNormal, UpVec)) > 0.99 then
          UpVec := Vector3(1.0, 0.0, 0.0);
        Side := TVector3.CrossProduct(SurfNormal, UpVec).Normalize;
        UpVec := TVector3.CrossProduct(Side, SurfNormal).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, SurfNormal, 1e-4)) or
           (not TVector3.Equals(CurUp, UpVec, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), SurfNormal, UpVec);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnCatalanSurface(
  const ScaleRadius: Single;
  const TurnsU: Single;
  const WidthV: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CurWorldPos, CurDir, CurUp, LookDir, NewUp, Side, dPdU, dPdV: TVector3;
  MinCorner, MaxCorner: TVector3;
  SpanX, SpanY, SpanZ, MaxSpan, ActualA, ActualTurns, ActualWidthV: Single;

  function EvalCatalanPoint(const ParamT: Single): TVector3;
  var
    U, V: Single;
  begin
    U := 2.0 * Pi * ActualTurns * (ParamT - 0.5);
    V := ActualWidthV * Sin(2.0 * Pi * ParamT);
    Result := Vector3(
      CenterPos.X + ActualA * (U - Sin(U) * Cosh(V)),
      CenterPos.Y + 4.0 * ActualA * Sin(0.5 * U) * Sinh(0.5 * V),
      CenterPos.Z + ActualA * (1.0 - Cos(U) * Cosh(V))
    );
  end;

  function EvalCatalanNormal(const ParamT: Single): TVector3;
  var
    U, V: Single;
  begin
    U := 2.0 * Pi * ActualTurns * (ParamT - 0.5);
    V := ActualWidthV * Sin(2.0 * Pi * ParamT);
    dPdU := Vector3(
      1.0 - Cos(U) * Cosh(V),
      2.0 * Cos(0.5 * U) * Sinh(0.5 * V),
      Sin(U) * Cosh(V)
    );
    dPdV := Vector3(
      -Sin(U) * Sinh(V),
      2.0 * Sin(0.5 * U) * Cosh(0.5 * V),
      -Cos(U) * Sinh(V)
    );
    Result := TVector3.CrossProduct(dPdU, dPdV);
    if Result.LengthSqr < 1e-8 then
      Result := Vector3(0.0, 1.0, 0.0)
    else
      Result := Result.Normalize;
  end;

var
  ParamT: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    MinCorner := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxCorner := MinCorner;
    for I := 0 to N - 1 do
    begin
      CurPos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinCorner.X := Min(MinCorner.X, CurPos.X);
      MinCorner.Y := Min(MinCorner.Y, CurPos.Y);
      MinCorner.Z := Min(MinCorner.Z, CurPos.Z);
      MaxCorner.X := Max(MaxCorner.X, CurPos.X);
      MaxCorner.Y := Max(MaxCorner.Y, CurPos.Y);
      MaxCorner.Z := Max(MaxCorner.Z, CurPos.Z);
    end;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    SpanX := MaxCorner.X - MinCorner.X;
    SpanY := MaxCorner.Y - MinCorner.Y;
    SpanZ := MaxCorner.Z - MinCorner.Z;
    MaxSpan := Max(Max(SpanX, SpanY), SpanZ);

    if ScaleRadius > 1e-4 then
      ActualA := ScaleRadius
    else if MaxSpan > 1e-4 then
      ActualA := MaxSpan * 0.2
    else
      ActualA := 2.0;

    if Abs(TurnsU) > 1e-4 then
      ActualTurns := TurnsU
    else
      ActualTurns := 1.0;

    if Abs(WidthV) > 1e-4 then
      ActualWidthV := WidthV
    else
      ActualWidthV := 1.0;

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      ParamT := Single(I) / Single(N - 1);
      TargetPos := EvalCatalanPoint(ParamT);

      CurPos := GetTransformWorkingPos(T);
      if not TVector3.Equals(CurPos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
          LookDir := EvalCatalanPoint(ParamT + 0.001) - EvalCatalanPoint(ParamT - 0.001)
        else
          LookDir := EvalCatalanNormal(ParamT);

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(1.0, 0.0, 0.0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0.0, 1.0, 0.0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(0.0, 0.0, 1.0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInCylindricalHarmonic(
  const BaseRadius: Single;
  const RadialAmp: Single;
  const VerticalAmp: Single;
  const RadialFreqM: Integer;
  const VerticalFreqN: Integer;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N, FreqM, FreqN: Integer;
  T: TCastleTransform;
  CenterPos, CurPos, TargetPos, CurWorldPos, CurDir, CurUp, LookDir, NewUp, Side: TVector3;
  MinCorner, MaxCorner: TVector3;
  SpanX, SpanY, SpanZ, MaxSpan, ActualR, ActualAr, ActualAy, Theta, RTheta, dRdTheta: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);

    N := TopLevel.Count;
    if N < 2 then
      Exit;

    MinCorner := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxCorner := MinCorner;
    for I := 0 to N - 1 do
    begin
      CurPos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinCorner.X := Min(MinCorner.X, CurPos.X);
      MinCorner.Y := Min(MinCorner.Y, CurPos.Y);
      MinCorner.Z := Min(MinCorner.Z, CurPos.Z);
      MaxCorner.X := Max(MaxCorner.X, CurPos.X);
      MaxCorner.Y := Max(MaxCorner.Y, CurPos.Y);
      MaxCorner.Z := Max(MaxCorner.Z, CurPos.Z);
    end;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    SpanX := MaxCorner.X - MinCorner.X;
    SpanY := MaxCorner.Y - MinCorner.Y;
    SpanZ := MaxCorner.Z - MinCorner.Z;
    MaxSpan := Max(Max(SpanX, SpanY), SpanZ);

    if BaseRadius > 1e-4 then
      ActualR := BaseRadius
    else if MaxSpan > 1e-4 then
      ActualR := MaxSpan * 0.5
    else
      ActualR := 6.0;

    ActualAr := RadialAmp;
    ActualAy := VerticalAmp;
    FreqM := Max(0, RadialFreqM);
    FreqN := Max(0, VerticalFreqN);

    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Theta := 2.0 * Pi * Single(I) / Single(N);
      RTheta := ActualR + ActualAr * Cos(Single(FreqM) * Theta);

      TargetPos := Vector3(
        CenterPos.X + RTheta * Cos(Theta),
        CenterPos.Y + ActualAy * Sin(Single(FreqN) * Theta),
        CenterPos.Z + RTheta * Sin(Theta)
      );

      CurPos := GetTransformWorkingPos(T);
      if not TVector3.Equals(CurPos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          dRdTheta := -ActualAr * Single(FreqM) * Sin(Single(FreqM) * Theta);
          LookDir := Vector3(
            dRdTheta * Cos(Theta) - RTheta * Sin(Theta),
            ActualAy * Single(FreqN) * Cos(Single(FreqN) * Theta),
            dRdTheta * Sin(Theta) + RTheta * Cos(Theta)
          );
        end else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr < 1e-8 then
          LookDir := Vector3(-Sin(Theta), 0.0, Cos(Theta))
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0.0, 1.0, 0.0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.99 then
          NewUp := Vector3(1.0, 0.0, 0.0);
        Side := TVector3.CrossProduct(LookDir, NewUp).Normalize;
        NewUp := TVector3.CrossProduct(Side, LookDir).Normalize;

        T.GetWorldView(CurWorldPos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnDupinCyclide(
  const MajorRadiusA: Single;
  const MinorRadiusB: Single;
  const TubeRadiusD: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  Pu, Pv: TVector3;
  AutoSpan, EffA, EffB, EffC, EffD, EffTurns, ParamT, AngleU, AngleV: Single;

  function EvalCyclideSurface(const U, V: Single): TVector3;
  var
    SinU, CosU, SinV, CosV, Denom: Single;
  begin
    SinCos(U, SinU, CosU);
    SinCos(V, SinV, CosV);
    Denom := EffA - EffC * CosU * CosV;
    if Abs(Denom) < 1e-4 then
    begin
      if Denom >= 0 then
        Denom := 1e-4
      else
        Denom := -1e-4;
    end;
    Result.X := CenterPos.X + (EffD * (EffC - EffA * CosU * CosV) + Sqr(EffB) * CosU) / Denom;
    Result.Y := CenterPos.Y + (EffB * SinV * (EffC * CosU - EffD)) / Denom;
    Result.Z := CenterPos.Z + (EffB * SinU * (EffA - EffD * CosV)) / Denom;
  end;

  function EvalCyclidePoint(const TParam: Single): TVector3;
  begin
    Result := EvalCyclideSurface(2.0 * Pi * TParam, 2.0 * Pi * EffTurns * TParam);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if MajorRadiusA > 1e-4 then
      EffA := MajorRadiusA
    else
      EffA := Max(4.0, AutoSpan * 0.5);

    if MinorRadiusB > 1e-4 then
      EffB := Clamped(MinorRadiusB, 0.1, EffA * 0.999)
    else
      EffB := EffA * 0.85;

    EffC := Sqrt(Max(0.0, Sqr(EffA) - Sqr(EffB)));

    if TubeRadiusD > 1e-4 then
      EffD := TubeRadiusD
    else
      EffD := EffA * 0.45;

    if Abs(Turns) > 1e-4 then
      EffTurns := Turns
    else
      EffTurns := 2.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      ParamT := I / (N - 1);
      AngleU := 2.0 * Pi * ParamT;
      AngleV := 2.0 * Pi * EffTurns * ParamT;
      TargetPos := EvalCyclideSurface(AngleU, AngleV);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir := EvalCyclidePoint(ParamT + 0.001) - EvalCyclidePoint(ParamT - 0.001);
        end else
        begin
          Pu := EvalCyclideSurface(AngleU + 0.001, AngleV) - EvalCyclideSurface(AngleU - 0.001, AngleV);
          Pv := EvalCyclideSurface(AngleU, AngleV + 0.001) - EvalCyclideSurface(AngleU, AngleV - 0.001);
          LookDir := TVector3.CrossProduct(Pv, Pu);
          if LookDir.LengthSqr <= 1e-8 then
            LookDir := TargetPos - CenterPos;
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 0, -1)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnBourSurface(
  const ScaleRadius: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffScale, EffTurns, ParamT, RadR, Theta, SqrtR, SinHalf, CosHalf: Single;

  function EvalBourPoint(const TParam: Single): TVector3;
  var
    R, Th, SinTh, CosTh, Sin2Th, Cos2Th: Single;
  begin
    R := Max(0.05, 0.25 + 0.75 * TParam);
    Th := 2.0 * Pi * EffTurns * TParam;
    SinCos(Th, SinTh, CosTh);
    SinCos(2.0 * Th, Sin2Th, Cos2Th);
    Result.X := CenterPos.X + EffScale * (R * CosTh - 0.5 * Sqr(R) * Cos2Th);
    Result.Y := CenterPos.Y + EffScale * ((4.0 / 3.0) * R * Sqrt(R) * Cos(1.5 * Th));
    Result.Z := CenterPos.Z + EffScale * (-R * SinTh - 0.5 * Sqr(R) * Sin2Th);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if ScaleRadius > 1e-4 then
      EffScale := ScaleRadius
    else
      EffScale := Max(3.0, AutoSpan * 0.4);

    if Abs(Turns) > 1e-4 then
      EffTurns := Turns
    else
      EffTurns := 2.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      ParamT := I / (N - 1);
      RadR := 0.25 + 0.75 * ParamT;
      Theta := 2.0 * Pi * EffTurns * ParamT;
      TargetPos := EvalBourPoint(ParamT);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir := EvalBourPoint(ParamT + 0.001) - EvalBourPoint(ParamT - 0.001);
        end else
        begin
          { Exact Weierstrass-Enneper Gauss-map normal for Bour's surface (m=2):
            N = (2*sqrt(r)*cos(theta/2), r - 1, -2*sqrt(r)*sin(theta/2)) / (1 + r) }
          SqrtR := Sqrt(RadR);
          SinCos(0.5 * Theta, SinHalf, CosHalf);
          LookDir := Vector3(
            (2.0 * SqrtR * CosHalf) / (1.0 + RadR),
            (RadR - 1.0) / (1.0 + RadR),
            (-2.0 * SqrtR * SinHalf) / (1.0 + RadR));
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 1, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInLimaconCurve(
  const LoopRadiusA: Single;
  const OffsetB: Single;
  const CrestHeight: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffA, EffB, EffH, Theta, SinTh, CosTh, Sin2Th, Cos2Th, RadR: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if LoopRadiusA > 1e-4 then
      EffA := LoopRadiusA
    else
      EffA := Max(4.0, AutoSpan * 0.5);

    if OffsetB > 1e-4 then
      EffB := OffsetB
    else
      EffB := EffA * 0.5; // Trisectrix inner-loop limacon default

    EffH := CrestHeight;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      SinCos(Theta, SinTh, CosTh);
      SinCos(2.0 * Theta, Sin2Th, Cos2Th);
      RadR := EffB + EffA * CosTh;

      TargetPos.X := CenterPos.X + RadR * CosTh;
      TargetPos.Y := CenterPos.Y + EffH * Sin2Th;
      TargetPos.Z := CenterPos.Z + RadR * SinTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir.X := -EffB * SinTh - EffA * Sin2Th;
          LookDir.Y := 2.0 * EffH * Cos2Th;
          LookDir.Z := EffB * CosTh + EffA * Cos2Th;
        end else
        begin
          LookDir := TargetPos - CenterPos;
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(-SinTh, 0, CosTh)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnHennebergSurface(
  const ScaleRadius: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  Pu, Pv: TVector3;
  AutoSpan, EffScale, EffTurns, ParamT, ParamU, AngleV: Single;

  function EvalHennebergSurface(const U, V: Single): TVector3;
  var
    SinV, CosV, Sin3V, Cos3V: Single;
  begin
    SinCos(V, SinV, CosV);
    SinCos(3.0 * V, Sin3V, Cos3V);
    Result.X := CenterPos.X + EffScale * (2.0 * Sinh(U) * CosV - (2.0 / 3.0) * Sinh(3.0 * U) * Cos3V);
    Result.Y := CenterPos.Y + EffScale * (2.0 * Cosh(2.0 * U) * Cos(2.0 * V));
    Result.Z := CenterPos.Z + EffScale * (2.0 * Sinh(U) * SinV + (2.0 / 3.0) * Sinh(3.0 * U) * Sin3V);
  end;

  function EvalHennebergPoint(const TParam: Single): TVector3;
  begin
    Result := EvalHennebergSurface(0.8 * TParam, 2.0 * Pi * EffTurns * TParam);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if ScaleRadius > 1e-4 then
      EffScale := ScaleRadius
    else
      EffScale := Max(2.0, AutoSpan * 0.25);

    if Abs(Turns) > 1e-4 then
      EffTurns := Turns
    else
      EffTurns := 1.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      ParamT := I / (N - 1);
      ParamU := 0.8 * ParamT;
      AngleV := 2.0 * Pi * EffTurns * ParamT;
      TargetPos := EvalHennebergSurface(ParamU, AngleV);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir := EvalHennebergPoint(ParamT + 0.001) - EvalHennebergPoint(ParamT - 0.001);
        end else
        begin
          Pu := EvalHennebergSurface(ParamU + 0.001, AngleV) - EvalHennebergSurface(ParamU - 0.001, AngleV);
          Pv := EvalHennebergSurface(ParamU, AngleV + 0.001) - EvalHennebergSurface(ParamU, AngleV - 0.001);
          LookDir := TVector3.CrossProduct(Pv, Pu);
          if LookDir.LengthSqr <= 1e-8 then
            LookDir := Vector3(0, 1, 0);
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 1, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnSphericalEpicycloid(
  const Radius: Single;
  const CuspsK: Integer;
  const ConeAngleDeg: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N, EffK: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffRadius, OmegaRad, Theta, Phi, DPhi, SinTh, CosTh, SinPhi, CosPhi: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if Radius > 1e-4 then
      EffRadius := Radius
    else
      EffRadius := Max(4.0, AutoSpan * 0.5);

    EffK := Max(1, CuspsK);
    OmegaRad := DegToRad(Clamped(ConeAngleDeg, -89.0, 89.0));

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      Phi := OmegaRad * Cos(EffK * Theta);
      DPhi := -EffK * OmegaRad * Sin(EffK * Theta);
      SinCos(Theta, SinTh, CosTh);
      SinCos(Phi, SinPhi, CosPhi);

      TargetPos.X := CenterPos.X + EffRadius * CosPhi * CosTh;
      TargetPos.Y := CenterPos.Y + EffRadius * SinPhi;
      TargetPos.Z := CenterPos.Z + EffRadius * CosPhi * SinTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir.X := -SinPhi * DPhi * CosTh - CosPhi * SinTh;
          LookDir.Y := CosPhi * DPhi;
          LookDir.Z := -SinPhi * DPhi * SinTh + CosPhi * CosTh;
        end else
        begin
          LookDir := Vector3(CosPhi * CosTh, SinPhi, CosPhi * SinTh);
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(-SinTh, 0, CosTh)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInTalbotCurve(
  const MajorRadiusA: Single;
  const EccentricityF: Single;
  const CrestHeight: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffA, EffF, EffH, Theta, SinTh, CosTh, Sin2Th, Cos2Th: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if MajorRadiusA > 1e-4 then
      EffA := MajorRadiusA
    else
      EffA := Max(4.0, AutoSpan * 0.5);

    EffF := EccentricityF;
    EffH := CrestHeight;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      SinCos(Theta, SinTh, CosTh);
      SinCos(2.0 * Theta, Sin2Th, Cos2Th);

      TargetPos.X := CenterPos.X + EffA * (1.0 + EffF * Sqr(SinTh)) * CosTh;
      TargetPos.Y := CenterPos.Y + EffH * Sin2Th;
      TargetPos.Z := CenterPos.Z + EffA * (1.0 - EffF * Sqr(CosTh)) * SinTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir.X := EffA * (-SinTh + EffF * (2.0 * SinTh * Sqr(CosTh) - SinTh * Sqr(SinTh)));
          LookDir.Y := 2.0 * EffH * Cos2Th;
          LookDir.Z := EffA * (CosTh - EffF * (CosTh * Sqr(CosTh) - 2.0 * CosTh * Sqr(SinTh)));
        end else
        begin
          LookDir := TargetPos - CenterPos;
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(-SinTh, 0, CosTh)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnKuenSurface(
  const ScaleRadius: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  Pu, Pv: TVector3;
  AutoSpan, EffScale, EffTurns, ParamT, AngleU, ParamV: Single;

  function EvalKuenSurface(const U, V: Single): TVector3;
  var
    SinU, CosU, SinhV, CoshV, Denom: Single;
  begin
    SinCos(U, SinU, CosU);
    SinhV := Sinh(V);
    CoshV := Cosh(V);
    Denom := Sqr(CoshV) + Sqr(U) * Sqr(SinhV);
    if Denom < 1e-5 then
      Denom := 1e-5;
    Result.X := CenterPos.X + (2.0 * EffScale * CoshV * (CosU + U * SinU)) / Denom;
    Result.Y := CenterPos.Y + EffScale * (V - (2.0 * SinhV * CoshV) / Denom);
    Result.Z := CenterPos.Z + (2.0 * EffScale * CoshV * (SinU - U * CosU)) / Denom;
  end;

  function EvalKuenPoint(const TParam: Single): TVector3;
  begin
    Result := EvalKuenSurface(2.0 * Pi * EffTurns * (TParam - 0.5), -1.5 + 3.0 * TParam);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if ScaleRadius > 1e-4 then
      EffScale := ScaleRadius
    else
      EffScale := Max(3.0, AutoSpan * 0.4);

    if Abs(Turns) > 1e-4 then
      EffTurns := Turns
    else
      EffTurns := 1.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      ParamT := I / (N - 1);
      AngleU := 2.0 * Pi * EffTurns * (ParamT - 0.5);
      ParamV := -1.5 + 3.0 * ParamT;
      TargetPos := EvalKuenSurface(AngleU, ParamV);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir := EvalKuenPoint(ParamT + 0.001) - EvalKuenPoint(ParamT - 0.001);
        end else
        begin
          Pu := EvalKuenSurface(AngleU + 0.001, ParamV) - EvalKuenSurface(AngleU - 0.001, ParamV);
          Pv := EvalKuenSurface(AngleU, ParamV + 0.001) - EvalKuenSurface(AngleU, ParamV - 0.001);
          LookDir := TVector3.CrossProduct(Pv, Pu);
          if LookDir.LengthSqr <= 1e-8 then
            LookDir := TargetPos - CenterPos;
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(1, 0, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnRichmondSurface(
  const ScaleRadius: Single;
  const OrderM: Integer;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N, EffM: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffScale, EffTurns, ParamT, RadR, Theta, Rho, Alpha, SinA, CosA: Single;

  function EvalRichmondPoint(const TParam: Single): TVector3;
  var
    R, Th, PowM, Pow2M1, SinTh, CosTh, Sin2M1, Cos2M1: Single;
  begin
    R := Max(0.2, 0.6 + 0.4 * TParam);
    Th := 2.0 * Pi * EffTurns * TParam;
    PowM := Power(R, EffM);
    Pow2M1 := Power(R, 2 * EffM + 1);
    SinCos(Th, SinTh, CosTh);
    SinCos((2 * EffM + 1) * Th, Sin2M1, Cos2M1);
    Result.X := CenterPos.X + EffScale * (-CosTh / (2.0 * R) - (Pow2M1 / (4.0 * EffM + 2.0)) * Cos2M1);
    Result.Y := CenterPos.Y + EffScale * ((PowM / EffM) * Cos(EffM * Th));
    Result.Z := CenterPos.Z + EffScale * (-SinTh / (2.0 * R) + (Pow2M1 / (4.0 * EffM + 2.0)) * Sin2M1);
  end;

begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if ScaleRadius > 1e-4 then
      EffScale := ScaleRadius
    else
      EffScale := Max(3.0, AutoSpan * 0.35);

    EffM := Clamped(OrderM, 1, 8);
    if Abs(Turns) > 1e-4 then
      EffTurns := Turns
    else
      EffTurns := 1.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      ParamT := I / (N - 1);
      RadR := 0.6 + 0.4 * ParamT;
      Theta := 2.0 * Pi * EffTurns * ParamT;
      TargetPos := EvalRichmondPoint(ParamT);

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir := EvalRichmondPoint(ParamT + 0.001) - EvalRichmondPoint(ParamT - 0.001);
        end else
        begin
          { Exact Weierstrass-Enneper Gauss-map normal for Richmond's surface g(w) = w^(m+1) }
          Rho := Power(RadR, EffM + 1);
          Alpha := (EffM + 1) * Theta;
          SinCos(Alpha, SinA, CosA);
          LookDir := Vector3(
            (2.0 * Rho * CosA) / (1.0 + Sqr(Rho)),
            (Sqr(Rho) - 1.0) / (1.0 + Sqr(Rho)),
            (2.0 * Rho * SinA) / (1.0 + Sqr(Rho)));
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(1, 0, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInDevilsCurve(
  const ScaleRadius: Single;
  const LobeRatioK: Single;
  const CrestHeight: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, MinPos, MaxPos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  AutoSpan, EffA, EffK, EffH, Theta, SinTh, CosTh, Sin2Th, Cos2Th, Sin4Th, Cos4Th, RadR, DRad: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    if (FPivotMode = pmPrimarySelected) and (FMainSelected <> nil) then
      CenterPos := GetTransformWorkingPos(FMainSelected)
    else
      CenterPos := SelectionWorkingCenter;

    MinPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));
    MaxPos := MinPos;
    for I := 1 to N - 1 do
    begin
      Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
      MinPos.X := Min(MinPos.X, Pos.X);
      MinPos.Y := Min(MinPos.Y, Pos.Y);
      MinPos.Z := Min(MinPos.Z, Pos.Z);
      MaxPos.X := Max(MaxPos.X, Pos.X);
      MaxPos.Y := Max(MaxPos.Y, Pos.Y);
      MaxPos.Z := Max(MaxPos.Z, Pos.Z);
    end;
    AutoSpan := Max(Max(MaxPos.X - MinPos.X, MaxPos.Y - MinPos.Y), MaxPos.Z - MinPos.Z);

    if ScaleRadius > 1e-4 then
      EffA := ScaleRadius
    else
      EffA := Max(4.0, AutoSpan * 0.5);

    EffK := Clamped(LobeRatioK, -0.98, 0.98);
    EffH := CrestHeight;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      SinCos(Theta, SinTh, CosTh);
      SinCos(2.0 * Theta, Sin2Th, Cos2Th);
      SinCos(4.0 * Theta, Sin4Th, Cos4Th);
      RadR := EffA * Sqrt(Max(0.01, 1.0 + EffK * Cos4Th));
      DRad := -(2.0 * Sqr(EffA) * EffK * Sin4Th) / Max(1e-4, RadR);

      TargetPos.X := CenterPos.X + RadR * CosTh;
      TargetPos.Y := CenterPos.Y + EffH * Sin2Th;
      TargetPos.Z := CenterPos.Z + RadR * SinTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir.X := DRad * CosTh - RadR * SinTh;
          LookDir.Y := 2.0 * EffH * Cos2Th;
          LookDir.Z := DRad * SinTh + RadR * CosTh;
        end else
        begin
          LookDir := TargetPos - CenterPos;
        end;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(-SinTh, 0, CosTh)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnPluckerConoid(
  const ScaleRadius: Single;
  const FoldsN: Integer;
  const FoldHeight: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N, EffN: Integer;
  T: TCastleTransform;
  CenterPos, Pos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  Pr, Pth: TVector3;
  MaxDist, Dist, EffR, EffH, EffW, Frac, RadR, Theta: Single;
  SinTh, CosTh, SinNTh, CosNTh: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    CenterPos := TVector3.Zero;
    for I := 0 to N - 1 do
      CenterPos := CenterPos + GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
    CenterPos := CenterPos / N;
    if (PivotMode = pmPrimarySelected) and (TopLevel.Count > 0) then
      CenterPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));

    EffR := Abs(ScaleRadius);
    if EffR <= 1e-4 then
    begin
      MaxDist := 0;
      for I := 0 to N - 1 do
      begin
        Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
        Dist := PointsDistance(Pos, CenterPos);
        if Dist > MaxDist then
          MaxDist := Dist;
      end;
      if MaxDist <= 1e-4 then
        EffR := 8.0
      else
        EffR := MaxDist;
    end;

    EffN := Clamped(FoldsN, 1, 8);
    EffH := FoldHeight;
    if Abs(EffH) <= 1e-4 then
      EffH := EffR * 0.35;
    EffW := Turns;
    if Abs(EffW) <= 1e-4 then
      EffW := 1.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Frac := I / (N - 1);
      RadR := EffR * (0.25 + 0.75 * Frac);
      Theta := 2.0 * Pi * EffW * Frac;
      SinCos(Theta, SinTh, CosTh);
      SinCos(EffN * Theta, SinNTh, CosNTh);

      TargetPos.X := CenterPos.X + RadR * CosTh;
      TargetPos.Y := CenterPos.Y + EffH * SinNTh;
      TargetPos.Z := CenterPos.Z + RadR * SinTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        Pr := Vector3(CosTh, 0.0, SinTh);
        Pth := Vector3(-RadR * SinTh, EffN * EffH * CosNTh, RadR * CosTh);

        if OrientMode = 1 then
          LookDir := Pr * (0.75 * EffR) + Pth * (2.0 * Pi * EffW)
        else
          LookDir := TVector3.CrossProduct(Pth, Pr);

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 1, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedOnSuperellipsoid(
  const Radii: TVector3;
  const EastWestExp: Single;
  const NorthSouthExp: Single;
  const Turns: Single;
  const OrientMode: Integer): Boolean;

  function SignedPow(const Val, ExpP: Single): Single;
  begin
    if Abs(Val) <= 1e-7 then
      Result := 0.0
    else
    if Val > 0 then
      Result := Power(Val, ExpP)
    else
      Result := -Power(-Val, ExpP);
  end;

var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, TargetPos, LookDir, NewUp, CurDir, CurUp, EffR: TVector3;
  MaxDist, Dist, E1, E2, EffW, Frac, Phi, Theta: Single;
  SinPhi, CosPhi, SinTh, CosTh: Single;
  CPhi, SPhi, CTh, STh, NCPhi, NSPhi, NCTh, NSTh: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    CenterPos := TVector3.Zero;
    for I := 0 to N - 1 do
      CenterPos := CenterPos + GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
    CenterPos := CenterPos / N;
    if (PivotMode = pmPrimarySelected) and (TopLevel.Count > 0) then
      CenterPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));

    EffR := Vector3(Abs(Radii.X), Abs(Radii.Y), Abs(Radii.Z));
    if (EffR.X <= 1e-4) or (EffR.Y <= 1e-4) or (EffR.Z <= 1e-4) then
    begin
      MaxDist := 0;
      for I := 0 to N - 1 do
      begin
        Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
        Dist := PointsDistance(Pos, CenterPos);
        if Dist > MaxDist then
          MaxDist := Dist;
      end;
      if MaxDist <= 1e-4 then
        MaxDist := 8.0;
      if EffR.X <= 1e-4 then EffR.X := MaxDist;
      if EffR.Y <= 1e-4 then EffR.Y := MaxDist;
      if EffR.Z <= 1e-4 then EffR.Z := MaxDist;
    end;

    E1 := Clamped(EastWestExp, 0.1, 5.0);
    E2 := Clamped(NorthSouthExp, 0.1, 5.0);
    EffW := Turns;
    if Abs(EffW) <= 1e-4 then
      EffW := 2.0;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Frac := I / (N - 1);
      Phi := Pi * (Frac - 0.5);
      Theta := 2.0 * Pi * EffW * Frac;
      SinCos(Phi, SinPhi, CosPhi);
      SinCos(Theta, SinTh, CosTh);

      CPhi := SignedPow(CosPhi, E2);
      SPhi := SignedPow(SinPhi, E2);
      CTh := SignedPow(CosTh, E1);
      STh := SignedPow(SinTh, E1);

      TargetPos.X := CenterPos.X + EffR.X * CPhi * CTh;
      TargetPos.Y := CenterPos.Y + EffR.Y * SPhi;
      TargetPos.Z := CenterPos.Z + EffR.Z * CPhi * STh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          if Abs(CosPhi) <= 1e-5 then
          begin
            if SinPhi >= 0 then
              LookDir := Vector3(0, 1, 0)
            else
              LookDir := Vector3(0, -1, 0);
          end else
          begin
            NCPhi := SignedPow(CosPhi, 2.0 - E2);
            NSPhi := SignedPow(SinPhi, 2.0 - E2);
            NCTh := SignedPow(CosTh, 2.0 - E1);
            NSTh := SignedPow(SinTh, 2.0 - E1);
            LookDir := Vector3(
              (NCPhi * NCTh) / EffR.X,
              NSPhi / EffR.Y,
              (NCPhi * NSTh) / EffR.Z);
          end;
        end else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 1, 0)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.ArrangeSelectedInGeronoLemniscate(
  const LobeRadiusA: Single;
  const LobeWidthB: Single;
  const SaddleHeight: Single;
  const OrientMode: Integer): Boolean;
var
  TopLevel: TComponentList;
  I, N: Integer;
  T: TCastleTransform;
  CenterPos, Pos, TargetPos, LookDir, NewUp, CurDir, CurUp: TVector3;
  MaxDist, Dist, EffA, EffB, EffH, Theta, SinTh, CosTh, Sin2Th, Cos2Th: Single;
begin
  Result := false;
  TopLevel := TComponentList.Create(false);
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if (Boxes[I].Parent <> nil) and (not IsDescendantOfAnySelected(Boxes[I].Parent)) then
        TopLevel.Add(Boxes[I].Parent);
    N := TopLevel.Count;
    if N < 2 then
      Exit;

    CenterPos := TVector3.Zero;
    for I := 0 to N - 1 do
      CenterPos := CenterPos + GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
    CenterPos := CenterPos / N;
    if (PivotMode = pmPrimarySelected) and (TopLevel.Count > 0) then
      CenterPos := GetTransformWorkingPos(TCastleTransform(TopLevel[0]));

    EffA := Abs(LobeRadiusA);
    if EffA <= 1e-4 then
    begin
      MaxDist := 0;
      for I := 0 to N - 1 do
      begin
        Pos := GetTransformWorkingPos(TCastleTransform(TopLevel[I]));
        Dist := PointsDistance(Pos, CenterPos);
        if Dist > MaxDist then
          MaxDist := Dist;
      end;
      if MaxDist <= 1e-4 then
        EffA := 8.0
      else
        EffA := MaxDist;
    end;

    EffB := Abs(LobeWidthB);
    if EffB <= 1e-4 then
      EffB := EffA;
    EffH := SaddleHeight;

    GizmoHasTransformModifyBegin(Self);
    for I := 0 to N - 1 do
    begin
      T := TCastleTransform(TopLevel[I]);
      Pos := GetTransformWorkingPos(T);
      Theta := (2.0 * Pi * I) / N;
      SinCos(Theta, SinTh, CosTh);
      SinCos(2.0 * Theta, Sin2Th, Cos2Th);

      TargetPos.X := CenterPos.X + EffA * CosTh;
      TargetPos.Y := CenterPos.Y + EffH * Cos2Th;
      TargetPos.Z := CenterPos.Z + EffB * SinTh * CosTh;

      if not TVector3.Equals(Pos, TargetPos, 1e-4) then
      begin
        SetTransformWorkingPos(T, TargetPos);
        Result := true;
      end;

      if OrientMode in [1, 2] then
      begin
        if OrientMode = 1 then
        begin
          LookDir.X := -EffA * SinTh;
          LookDir.Y := -2.0 * EffH * Sin2Th;
          LookDir.Z := EffB * Cos2Th;
        end else
          LookDir := TargetPos - CenterPos;

        if LookDir.LengthSqr <= 1e-8 then
          LookDir := Vector3(0, 0, 1)
        else
          LookDir := LookDir.Normalize;

        NewUp := Vector3(0, 1, 0);
        if Abs(TVector3.DotProduct(LookDir, NewUp)) > 0.98 then
          NewUp := Vector3(0, 0, 1);
        NewUp := (NewUp - LookDir * TVector3.DotProduct(NewUp, LookDir)).Normalize;

        T.GetWorldView(Pos, CurDir, CurUp);
        if (not TVector3.Equals(CurDir, LookDir, 1e-4)) or
           (not TVector3.Equals(CurUp, NewUp, 1e-4)) then
        begin
          T.SetWorldView(GetTransformWorkingPos(T), LookDir, NewUp);
          Result := true;
        end;
      end;
    end;

    if Result then
    begin
      if Gizmo[Mode] <> nil then
        Gizmo[Mode].UpdateSize;
      GizmoHasTransformModified(Self);
      GizmoHasTransformModifyEnd(Self);
    end;
  finally
    FreeAndNil(TopLevel);
  end;
end;

function TCastleTransformManipulate.SelectedCount: Integer;
var
  I: Integer;
begin
  { Note that we cannot just return FMaxSelectedCount, because some of
    TCastleTransform instances could have been freed since the SetSelected call.
    They leave Boxes[..].Parent = nil in the middle. }

  Result := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent <> nil then
      Inc(Result);
end;

function TCastleTransformManipulate.GetSelected(Index: Integer): TCastleTransform;
var
  I: Integer;
begin
  if Index < 0 then
    raise EListError.CreateFmt('Index %d out of bounds (TCastleTransformManipulate.Selected)', [
      Index
    ]);

  { We have to iterate, not just access Boxes[Index].Parent,
    because some of TCastleTransform instances could have been
    freed since the SetSelected call. }

  for I := 0 to FMaxSelectedCount - 1 do
    if Boxes[I].Parent <> nil then
    begin
      if Index = 0 then
        Exit(Boxes[I].Parent);
      Dec(Index);
    end;

  raise EListError.CreateFmt('Index %d out of bounds (TCastleTransformManipulate.Selected)', [
    Index
  ]);
end;

{ TPCGScatterBrushSettings & PCG Scatter Brush Methods ----------------------- }

class function TPCGScatterBrushSettings.Default: TPCGScatterBrushSettings;
begin
  Result.Radius := 10.0;
  Result.MinSpacing := 2.5;
  Result.CountPerStamp := 5;
  Result.MaxSlopeDeg := 45.0;
  Result.UseAltitudeRange := false;
  Result.MinAltitudeY := -1000.0;
  Result.MaxAltitudeY := 1000.0;
  Result.AlignToNormal := true;
  Result.NormalBlend := 1.0;
  Result.RandomYawDeg := 180.0;
  Result.ScaleMin := 0.85;
  Result.ScaleMax := 1.20;
  Result.Seed := 0;
end;

class function TCastleTransformManipulate.IsScatterInstancePinned(
  const T: TCastleTransform): Boolean;
begin
  Result := (T <> nil) and
    ((T.Tag = ScatterInstancePinnedTag) or IsSuffix('_Pinned', T.Name, true));
end;

function MakeUniqueScatterCompName(const AOwner: TComponent; const BaseName: String): String;
var
  CleanBase: String;
  Idx: Integer;
begin
  CleanBase := BaseName;
  if CleanBase = '' then
    CleanBase := 'ScatterItem';
  if (AOwner = nil) or (AOwner.FindComponent(CleanBase) = nil) then
    Exit(CleanBase);
  Idx := 1;
  repeat
    Result := CleanBase + '_' + IntToStr(Idx);
    Inc(Idx);
  until AOwner.FindComponent(Result) = nil;
end;

class procedure TCastleTransformManipulate.SetScatterInstancePinned(
  const T: TCastleTransform; const APinned: Boolean;
  const UpdateNameSuffix: Boolean);
var
  BaseName: String;
begin
  if T = nil then
    Exit;
  if APinned then
  begin
    T.Tag := ScatterInstancePinnedTag;
    if UpdateNameSuffix and (T.Name <> '') and (not IsSuffix('_Pinned', T.Name, true)) then
      T.Name := MakeUniqueScatterCompName(T.Owner, T.Name + '_Pinned');
  end else
  begin
    if T.Tag = ScatterInstancePinnedTag then
      T.Tag := 0;
    if UpdateNameSuffix and IsSuffix('_Pinned', T.Name, true) then
    begin
      BaseName := Copy(T.Name, 1, Length(T.Name) - Length('_Pinned'));
      if BaseName = '' then
        BaseName := 'ScatterItem';
      T.Name := MakeUniqueScatterCompName(T.Owner, BaseName);
    end;
  end;
end;

function TCastleTransformManipulate.RayCastScatterSurface(
  const WorldRoot: TCastleAbstractRootTransform;
  const IgnoreContainer, IgnorePrototype: TCastleTransform;
  const RayOrigin, RayDirection: TVector3;
  out HitWorldPoint, HitWorldNormal: TVector3): Boolean;
var
  SavedGizmoPickable, SavedContPickable, SavedProtoPickable: Boolean;
  NormDir: TVector3;
  RayHit: TRayCollision;
begin
  HitWorldPoint := TVector3.Zero;
  HitWorldNormal := Vector3(0, 1, 0);
  Result := false;
  if (WorldRoot = nil) or RayDirection.IsZero then
    Exit;

  NormDir := RayDirection.Normalize;
  SavedGizmoPickable := Pickable;
  SavedContPickable := true;
  SavedProtoPickable := true;
  if IgnoreContainer <> nil then
  begin
    SavedContPickable := IgnoreContainer.Pickable;
    IgnoreContainer.Pickable := false;
  end;
  if IgnorePrototype <> nil then
  begin
    SavedProtoPickable := IgnorePrototype.Pickable;
    IgnorePrototype.Pickable := false;
  end;
  Pickable := false;
  try
    RayHit := WorldRoot.WorldRay(RayOrigin, NormDir);
    if RayHit <> nil then
    try
      if RayHit.Transform <> nil then
      begin
        HitWorldPoint := RayOrigin + NormDir * RayHit.Distance;
        if (RayHit.Count > 0) and (RayHit.First.Triangle <> nil) and
           (RayHit.First.Item <> nil) and RayHit.First.Item.HasWorldTransform then
          HitWorldNormal := RayHit.First.Item.LocalToWorldDirection(
            RayHit.First.Triangle^.SceneSpace.Normal)
        else
        if (RayHit.Count > 0) and (RayHit.First.Item <> nil) and
           RayHit.First.Item.HasWorldTransform then
          HitWorldNormal := RayHit.First.Item.LocalToWorldDirection(Vector3(0, 1, 0))
        else
          HitWorldNormal := Vector3(0, 1, 0);

        if HitWorldNormal.IsZero then
          HitWorldNormal := Vector3(0, 1, 0)
        else
        begin
          HitWorldNormal := HitWorldNormal.Normalize;
          if TVector3.DotProduct(HitWorldNormal, NormDir) > 0 then
            HitWorldNormal := -HitWorldNormal;
        end;
        Result := true;
      end;
    finally
      FreeAndNil(RayHit);
    end;
  finally
    Pickable := SavedGizmoPickable;
    if IgnorePrototype <> nil then
      IgnorePrototype.Pickable := SavedProtoPickable;
    if IgnoreContainer <> nil then
      IgnoreContainer.Pickable := SavedContPickable;
  end;
end;


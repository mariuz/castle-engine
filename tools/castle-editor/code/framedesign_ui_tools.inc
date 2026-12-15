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

{ 2D UI Alignment, Distribution, Grid & Screen/HUD Layout Operators. }
procedure TDesignFrame.AlignSelectedUserInterfaces(const AlignMode: Integer);
var
  Selected: TComponentList;
  SelectedCount, I, MovedCount: Integer;
  PrimaryUI, UI: TCastleUserInterface;
  PrimaryRect, CurRect: TFloatRectangle;
  DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    PrimaryUI := nil;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        PrimaryUI := TCastleUserInterface(Selected[I]);
        Break;
      end;

    if PrimaryUI = nil then Exit;
    PrimaryRect := PrimaryUI.RenderRectWithBorder;
    if PrimaryRect.IsEmpty then Exit;

    MovedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> PrimaryUI) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        CurRect := UI.RenderRectWithBorder;
        if CurRect.IsEmpty or (UI.UIScale <= 0) then Continue;

        DeltaX := 0;
        DeltaY := 0;
        case AlignMode of
          0: DeltaX := PrimaryRect.Left - CurRect.Left;
          1: DeltaX := PrimaryRect.Center.X - CurRect.Center.X;
          2: DeltaX := PrimaryRect.Right - CurRect.Right;
          3: DeltaY := PrimaryRect.Bottom - CurRect.Bottom;
          4: DeltaY := PrimaryRect.Center.Y - CurRect.Center.Y;
          5: DeltaY := PrimaryRect.Top - CurRect.Top;
        end;

        if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(MovedCount);
        end;
      end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Align %d UI control(s)', [MovedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.DistributeSelectedUserInterfaces(const Vertical: Boolean);
type
  TUIEntry = record
    Control: TCastleUserInterface;
    Rect: TFloatRectangle;
    SortKey: Single;
  end;
var
  Selected: TComponentList;
  SelectedCount, I, J, Count, MovedCount: Integer;
  Entries: array of TUIEntry;
  Temp: TUIEntry;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  SpanMin, SpanMax, TotalSize, GapSize, RunningEdge, DeltaPx: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 3) then Exit;

    SetLength(Entries, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Entries[Count].Control := UI;
        Entries[Count].Rect := R;
        if Vertical then
          Entries[Count].SortKey := R.Center.Y
        else
          Entries[Count].SortKey := R.Center.X;
        Inc(Count);
      end;

    if Count < 3 then Exit;

    for I := 0 to Count - 2 do
      for J := I + 1 to Count - 1 do
        if Entries[J].SortKey < Entries[I].SortKey then
        begin
          Temp := Entries[I];
          Entries[I] := Entries[J];
          Entries[J] := Temp;
        end;

    if Vertical then
    begin
      SpanMin := Entries[0].Rect.Bottom;
      SpanMax := Entries[Count - 1].Rect.Top;
    end else
    begin
      SpanMin := Entries[0].Rect.Left;
      SpanMax := Entries[Count - 1].Rect.Right;
    end;

    TotalSize := 0;
    for I := 0 to Count - 1 do
      if Vertical then
        TotalSize := TotalSize + Entries[I].Rect.Height
      else
        TotalSize := TotalSize + Entries[I].Rect.Width;

    GapSize := ((SpanMax - SpanMin) - TotalSize) / (Count - 1);
    if Vertical then
      RunningEdge := Entries[0].Rect.Top + GapSize
    else
      RunningEdge := Entries[0].Rect.Right + GapSize;

    MovedCount := 0;
    for I := 1 to Count - 2 do
    begin
      UI := Entries[I].Control;
      if Vertical then
      begin
        DeltaPx := RunningEdge - Entries[I].Rect.Bottom;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(0, DeltaPx / UI.UIScale);
          Inc(MovedCount);
        end;
        RunningEdge := RunningEdge + Entries[I].Rect.Height + GapSize;
      end else
      begin
        DeltaPx := RunningEdge - Entries[I].Rect.Left;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaPx / UI.UIScale, 0);
          Inc(MovedCount);
        end;
        RunningEdge := RunningEdge + Entries[I].Rect.Width + GapSize;
      end;
    end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Distribute %d UI control(s)', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MatchSelectedUserInterfaceSize(const MatchWidth, MatchHeight: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  PrimaryUI, UI: TCastleUserInterface;
  TargetW, TargetH: Single;
  ControlChanged: Boolean;
begin
  if (not MatchWidth) and (not MatchHeight) then Exit;

  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    PrimaryUI := nil;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        PrimaryUI := TCastleUserInterface(Selected[I]);
        Break;
      end;

    if PrimaryUI = nil then Exit;
    TargetW := PrimaryUI.EffectiveWidth;
    TargetH := PrimaryUI.EffectiveHeight;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> PrimaryUI) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        ControlChanged := false;
        if MatchWidth and (TargetW > 0) and (not SameValue(UI.Width, TargetW)) then
        begin
          UI.Width := TargetW;
          ControlChanged := true;
        end;
        if MatchHeight and (TargetH > 0) and (not SameValue(UI.Height, TargetH)) then
        begin
          UI.Height := TargetH;
          ControlChanged := true;
        end;
        if ControlChanged then
          Inc(ChangedCount);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Match size of %d UI control(s) to %s', [ChangedCount, PrimaryUI.Name]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIAlignClick(Sender: TObject);
begin
  if Sender is TComponent then
    AlignSelectedUserInterfaces(TComponent(Sender).Tag);
end;

procedure TDesignFrame.ButtonUIDistributeClick(Sender: TObject);
begin
  if Sender is TComponent then
    DistributeSelectedUserInterfaces(TComponent(Sender).Tag <> 0);
end;

procedure TDesignFrame.ButtonUIMatchSizeClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    MatchSelectedUserInterfaceSize(true, false)
  else if ssCtrl in ShiftState then
    MatchSelectedUserInterfaceSize(false, true)
  else
    MatchSelectedUserInterfaceSize(true, true);
end;

procedure TDesignFrame.SwapSelectedUserInterfacePositions;
var
  Selected: TComponentList;
  SelectedCount, I, Count, MovedCount: Integer;
  Items: array of TCastleUserInterface;
  Centers: array of TVector2;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Items, SelectedCount);
    SetLength(Centers, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Items[Count] := UI;
        Centers[Count] := R.Center;
        Inc(Count);
      end;

    if Count < 2 then Exit;

    MovedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Items[I];
      DeltaPx := Centers[(I + 1) mod Count] - Centers[I];
      if not DeltaPx.IsZero(1e-4) then
      begin
        UI.Translation := UI.Translation + (DeltaPx / UI.UIScale);
        Inc(MovedCount);
      end;
    end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Swap positions of %d UI control(s)', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInGrid(const GapPx: Single);
var
  Selected: TComponentList;
  SelectedCount, I, Count, Cols, RowIdx, ColIdx, MovedCount: Integer;
  Items: array of TCastleUserInterface;
  Rects: array of TFloatRectangle;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MaxW, MaxH, StartLeft, StartTop, TargetLeft, TargetTop, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Items, SelectedCount);
    SetLength(Rects, SelectedCount);
    Count := 0;
    MaxW := 0;
    MaxH := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Items[Count] := UI;
        Rects[Count] := R;
        if R.Width > MaxW then MaxW := R.Width;
        if R.Height > MaxH then MaxH := R.Height;
        Inc(Count);
      end;

    if Count < 2 then Exit;

    Cols := Max(1, Ceil(Sqrt(Count)));
    StartLeft := Rects[0].Left;
    StartTop := Rects[0].Top;

    MovedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Items[I];
      RowIdx := I div Cols;
      ColIdx := I mod Cols;
      TargetLeft := StartLeft + ColIdx * (MaxW + GapPx);
      TargetTop := StartTop - RowIdx * (MaxH + GapPx);
      DeltaX := TargetLeft - Rects[I].Left;
      DeltaY := TargetTop - Rects[I].Top;
      if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(MovedCount);
      end;
    end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in %d-column grid', [Count, Cols]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISwapPosClick(Sender: TObject);
begin
  SwapSelectedUserInterfacePositions;
end;

procedure TDesignFrame.ButtonUIGridArrangeClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ArrangeSelectedUserInterfacesInGrid(8.0)
  else
    ArrangeSelectedUserInterfacesInGrid(16.0);
end;

procedure TDesignFrame.StackSelectedUserInterfaces(
  const Vertical: Boolean; const GapPx: Single);
type
  TUIStackEntry = record
    Control: TCastleUserInterface;
    Rect: TFloatRectangle;
    SortKey: Single;
  end;
var
  Selected: TComponentList;
  SelectedCount, I, J, Count, MovedCount: Integer;
  Entries: array of TUIStackEntry;
  Temp: TUIStackEntry;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  RunningEdge, DeltaPx: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Entries, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Entries[Count].Control := UI;
        Entries[Count].Rect := R;
        if Vertical then
          Entries[Count].SortKey := -R.Top // top-to-bottom order
        else
          Entries[Count].SortKey := R.Left; // left-to-right order
        Inc(Count);
      end;

    if Count < 2 then Exit;

    for I := 0 to Count - 2 do
      for J := I + 1 to Count - 1 do
        if Entries[J].SortKey < Entries[I].SortKey then
        begin
          Temp := Entries[I];
          Entries[I] := Entries[J];
          Entries[J] := Temp;
        end;

    if Vertical then
      RunningEdge := Entries[0].Rect.Bottom - GapPx * Entries[0].Control.UIScale
    else
      RunningEdge := Entries[0].Rect.Right + GapPx * Entries[0].Control.UIScale;

    MovedCount := 0;
    for I := 1 to Count - 1 do
    begin
      UI := Entries[I].Control;
      if Vertical then
      begin
        DeltaPx := RunningEdge - Entries[I].Rect.Top;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(0, DeltaPx / UI.UIScale);
          Inc(MovedCount);
        end;
        RunningEdge := RunningEdge - Entries[I].Rect.Height - GapPx * UI.UIScale;
      end else
      begin
        DeltaPx := RunningEdge - Entries[I].Rect.Left;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaPx / UI.UIScale, 0);
          Inc(MovedCount);
        end;
        RunningEdge := RunningEdge + Entries[I].Rect.Width + GapPx * UI.UIScale;
      end;
    end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Stack %d UI control(s)', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIStackClick(Sender: TObject);
var
  Gap: Single;
begin
  if not (Sender is TComponent) then Exit;
  if ssShift in GetKeyShiftState then
    Gap := 8.0
  else
    Gap := 0.0;
  StackSelectedUserInterfaces(TComponent(Sender).Tag <> 0, Gap);
end;

procedure TDesignFrame.CenterSelectedUserInterfacesInParent(
  const Horizontally, Vertically: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, MovedCount: Integer;
  UI: TCastleUserInterface;
  CurRect, ParentRect: TFloatRectangle;
  DeltaX, DeltaY: Single;
begin
  if (not Horizontally) and (not Vertically) then Exit;

  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    MovedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        CurRect := UI.RenderRectWithBorder;
        ParentRect := ParentRenderRect(UI);
        if CurRect.IsEmpty or ParentRect.IsEmpty or (UI.UIScale <= 0) then Continue;

        DeltaX := 0;
        DeltaY := 0;
        if Horizontally then
          DeltaX := ParentRect.Center.X - CurRect.Center.X;
        if Vertically then
          DeltaY := ParentRect.Center.Y - CurRect.Center.Y;

        if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(MovedCount);
        end;
      end;

    if MovedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Center %d UI control(s) in parent', [MovedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUICenterInParentClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    CenterSelectedUserInterfacesInParent(true, false)
  else if ssCtrl in ShiftState then
    CenterSelectedUserInterfacesInParent(false, true)
  else
    CenterSelectedUserInterfacesInParent(true, true);
end;

procedure TDesignFrame.FitSelectedUserInterfacesToParent(
  const FitWidth, FitHeight: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  CurRect, ParentRect: TFloatRectangle;
  TargetW, TargetH, DeltaX, DeltaY: Single;
  ControlChanged: Boolean;
begin
  if (not FitWidth) and (not FitHeight) then Exit;

  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        ParentRect := ParentRenderRect(UI);
        if ParentRect.IsEmpty or (UI.UIScale <= 0) then Continue;

        ControlChanged := false;
        TargetW := ParentRect.Width / UI.UIScale;
        TargetH := ParentRect.Height / UI.UIScale;

        if FitWidth and (TargetW > 0) then
        begin
          if UI.FullSize and (not FitHeight) then
          begin
            UI.FullSize := false;
            UI.Height := TargetH;
          end;
          if (not UI.FullSize) and (not SameValue(UI.Width, TargetW, 1e-3)) then
          begin
            UI.Width := TargetW;
            ControlChanged := true;
          end;
        end;

        if FitHeight and (TargetH > 0) then
        begin
          if UI.FullSize and (not FitWidth) then
          begin
            UI.FullSize := false;
            UI.Width := TargetW;
          end;
          if (not UI.FullSize) and (not SameValue(UI.Height, TargetH, 1e-3)) then
          begin
            UI.Height := TargetH;
            ControlChanged := true;
          end;
        end;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaX := 0;
          DeltaY := 0;
          if FitWidth then
            DeltaX := ParentRect.Center.X - CurRect.Center.X;
          if FitHeight then
            DeltaY := ParentRect.Center.Y - CurRect.Center.Y;
          if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
          begin
            UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
            ControlChanged := true;
          end;
        end;

        if ControlChanged then
          Inc(ChangedCount);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Fit %d UI control(s) to parent container', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIFitParentClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    FitSelectedUserInterfacesToParent(true, false)
  else if ssCtrl in ShiftState then
    FitSelectedUserInterfacesToParent(false, true)
  else
    FitSelectedUserInterfacesToParent(true, true);
end;

procedure TDesignFrame.StretchSelectedUserInterfacesAcrossParent(
  const Vertical: Boolean; const GapPx: Single);
type
  TUIStretchEntry = record
    Control: TCastleUserInterface;
    Rect: TFloatRectangle;
    SortKey: Single;
  end;
var
  Selected: TComponentList;
  SelectedCount, I, J, Count, ChangedCount: Integer;
  Entries: array of TUIStretchEntry;
  Temp: TUIStretchEntry;
  UI: TCastleUserInterface;
  R, ParentRect, NewRect: TFloatRectangle;
  TotalGapScaled, EachSpanPx, TargetStartPx, DeltaPx, TargetUnscaledSize: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Entries, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Entries[Count].Control := UI;
        Entries[Count].Rect := R;
        if Vertical then
          Entries[Count].SortKey := -R.Top // top-to-bottom order
        else
          Entries[Count].SortKey := R.Left; // left-to-right order
        Inc(Count);
      end;

    if Count < 2 then Exit;

    for I := 0 to Count - 2 do
      for J := I + 1 to Count - 1 do
        if Entries[J].SortKey < Entries[I].SortKey then
        begin
          Temp := Entries[I];
          Entries[I] := Entries[J];
          Entries[J] := Temp;
        end;

    ParentRect := ParentRenderRect(Entries[0].Control);
    if ParentRect.IsEmpty then Exit;

    TotalGapScaled := Max(0.0, GapPx * Entries[0].Control.UIScale) * (Count - 1);
    if Vertical then
      EachSpanPx := Max(4.0, (ParentRect.Height - TotalGapScaled) / Count)
    else
      EachSpanPx := Max(4.0, (ParentRect.Width - TotalGapScaled) / Count);

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Entries[I].Control;
      ControlChanged := false;
      if UI.FullSize then
      begin
        UI.FullSize := false;
        if Vertical then
          UI.Width := ParentRect.Width / UI.UIScale
        else
          UI.Height := ParentRect.Height / UI.UIScale;
      end;

      TargetUnscaledSize := EachSpanPx / UI.UIScale;
      if Vertical then
      begin
        if not SameValue(UI.Height, TargetUnscaledSize, 1e-3) then
        begin
          UI.Height := TargetUnscaledSize;
          ControlChanged := true;
        end;
        NewRect := UI.RenderRectWithBorder;
        TargetStartPx := ParentRect.Top - Single(I) * (EachSpanPx + Max(0.0, GapPx * UI.UIScale));
        DeltaPx := TargetStartPx - NewRect.Top;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(0, DeltaPx / UI.UIScale);
          ControlChanged := true;
        end;
      end else
      begin
        if not SameValue(UI.Width, TargetUnscaledSize, 1e-3) then
        begin
          UI.Width := TargetUnscaledSize;
          ControlChanged := true;
        end;
        NewRect := UI.RenderRectWithBorder;
        TargetStartPx := ParentRect.Left + Single(I) * (EachSpanPx + Max(0.0, GapPx * UI.UIScale));
        DeltaPx := TargetStartPx - NewRect.Left;
        if Abs(DeltaPx) > 1e-4 then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaPx / UI.UIScale, 0);
          ControlChanged := true;
        end;
      end;

      if ControlChanged then
        Inc(ChangedCount);
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Split parent across %d UI control(s)', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIStretchRowClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    StretchSelectedUserInterfacesAcrossParent(false, 0.0)
  else
    StretchSelectedUserInterfacesAcrossParent(false, 8.0);
end;

procedure TDesignFrame.ButtonUIStretchColClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    StretchSelectedUserInterfacesAcrossParent(true, 0.0)
  else
    StretchSelectedUserInterfacesAcrossParent(true, 8.0);
end;

procedure TDesignFrame.InsetSelectedUserInterfacesInParent(const MarginPx: Single);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  CurRect, ParentRect: TFloatRectangle;
  TargetW, TargetH, DeltaX, DeltaY, ScaledMargin: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        ParentRect := ParentRenderRect(UI);
        if ParentRect.IsEmpty or (UI.UIScale <= 0) then Continue;

        ControlChanged := false;
        ScaledMargin := Max(0.0, MarginPx) * UI.UIScale;
        TargetW := Max(4.0, (ParentRect.Width - 2.0 * ScaledMargin) / UI.UIScale);
        TargetH := Max(4.0, (ParentRect.Height - 2.0 * ScaledMargin) / UI.UIScale);

        if UI.FullSize then
        begin
          UI.FullSize := false;
          ControlChanged := true;
        end;

        if not SameValue(UI.Width, TargetW, 1e-3) then
        begin
          UI.Width := TargetW;
          ControlChanged := true;
        end;
        if not SameValue(UI.Height, TargetH, 1e-3) then
        begin
          UI.Height := TargetH;
          ControlChanged := true;
        end;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaX := ParentRect.Center.X - CurRect.Center.X;
          DeltaY := ParentRect.Center.Y - CurRect.Center.Y;
          if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
          begin
            UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
            ControlChanged := true;
          end;
        end;

        if ControlChanged then
          Inc(ChangedCount);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Inset %d UI control(s) in parent (%.0fpx margin)', [ChangedCount, MarginPx]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIInsetParentClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    InsetSelectedUserInterfacesInParent(8.0)
  else if ssCtrl in ShiftState then
    InsetSelectedUserInterfacesInParent(32.0)
  else
    InsetSelectedUserInterfacesInParent(16.0);
end;

procedure TDesignFrame.MakeSelectedUserInterfacesSquare(const SizeMode: Integer);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  OldRect, NewRect: TFloatRectangle;
  OldCenter: TVector2;
  CurW, CurH, TargetSide, DeltaX, DeltaY: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;

        OldRect := UI.RenderRectWithBorder;
        CurW := UI.EffectiveWidth;
        CurH := UI.EffectiveHeight;
        if (CurW <= 0) and (CurH <= 0) then Continue;

        case SizeMode of
          1: TargetSide := Max(4.0, Min(CurW, CurH));
          2: TargetSide := Max(4.0, 0.5 * (CurW + CurH));
          else TargetSide := Max(4.0, Max(CurW, CurH));
        end;

        ControlChanged := false;
        if UI.FullSize then
        begin
          UI.FullSize := false;
          ControlChanged := true;
        end;

        if not SameValue(UI.Width, TargetSide, 1e-3) then
        begin
          UI.Width := TargetSide;
          ControlChanged := true;
        end;
        if not SameValue(UI.Height, TargetSide, 1e-3) then
        begin
          UI.Height := TargetSide;
          ControlChanged := true;
        end;

        if not OldRect.IsEmpty then
        begin
          OldCenter := OldRect.Center;
          NewRect := UI.RenderRectWithBorder;
          if not NewRect.IsEmpty then
          begin
            DeltaX := OldCenter.X - NewRect.Center.X;
            DeltaY := OldCenter.Y - NewRect.Center.Y;
            if (Abs(DeltaX) > 1e-4) or (Abs(DeltaY) > 1e-4) then
            begin
              UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
              ControlChanged := true;
            end;
          end;
        end;

        if ControlChanged then
          Inc(ChangedCount);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Make %d UI control(s) square', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISquareSizeClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    MakeSelectedUserInterfacesSquare(1)
  else if ssCtrl in ShiftState then
    MakeSelectedUserInterfacesSquare(2)
  else
    MakeSelectedUserInterfacesSquare(0);
end;

procedure TDesignFrame.ApplyGoldenRatioToSelectedUserInterfaces(
  const Landscape: Boolean; const KeepWidth: Boolean);
const
  GoldenPhi = 1.61803398875;
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  R, NewR: TFloatRectangle;
  TargetW, TargetH, DeltaX, DeltaY: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 1 then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if not UI.Exists then Continue;
        R := UI.RenderRectWithBorder;
        if (R.Width <= 0) or (R.Height <= 0) or (UI.UIScale <= 0) then Continue;

        if Landscape then
        begin
          if KeepWidth then
          begin
            TargetW := UI.EffectiveWidth;
            TargetH := TargetW / GoldenPhi;
          end else
          begin
            TargetH := UI.EffectiveHeight;
            TargetW := TargetH * GoldenPhi;
          end;
        end else
        begin
          TargetW := UI.EffectiveWidth;
          TargetH := TargetW * GoldenPhi;
        end;

        if (TargetW <= 0) or (TargetH <= 0) then Continue;

        ControlChanged := false;
        if UI.AutoSizeToChildren then
        begin
          UI.AutoSizeToChildren := false;
          ControlChanged := true;
        end;
        if UI.FullSize then
        begin
          UI.FullSize := false;
          ControlChanged := true;
        end;
        if UI.WidthFraction <> 0 then
        begin
          UI.WidthFraction := 0;
          ControlChanged := true;
        end;
        if UI.HeightFraction <> 0 then
        begin
          UI.HeightFraction := 0;
          ControlChanged := true;
        end;

        if not SameValue(UI.Width, TargetW, 0.01) then
        begin
          UI.Width := TargetW;
          ControlChanged := true;
        end;
        if not SameValue(UI.Height, TargetH, 0.01) then
        begin
          UI.Height := TargetH;
          ControlChanged := true;
        end;

        if ControlChanged then
        begin
          NewR := UI.RenderRectWithBorder;
          if (NewR.Width > 0) and (NewR.Height > 0) then
          begin
            DeltaX := R.Center.X - NewR.Center.X;
            DeltaY := R.Center.Y - NewR.Center.Y;
            if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
              UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          end;
          Inc(ChangedCount);
        end;
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Apply Golden Ratio to %d UI control(s)', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIGoldenRatioClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ApplyGoldenRatioToSelectedUserInterfaces(false, true)
  else if ssCtrl in ShiftState then
    ApplyGoldenRatioToSelectedUserInterfaces(true, true)
  else
    ApplyGoldenRatioToSelectedUserInterfaces(true, false);
end;

procedure TDesignFrame.ApplyStandardAspectToSelectedUserInterfaces(const AspectMode: Integer);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  R, NewR: TFloatRectangle;
  TargetW, TargetH, DeltaX, DeltaY, AspectRatio: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 1 then Exit;

    case AspectMode of
      1: AspectRatio := 9.0 / 16.0;
      2: AspectRatio := 4.0 / 3.0;
    else
      AspectRatio := 16.0 / 9.0;
    end;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;
        R := UI.RenderRectWithBorder;
        if (R.Width <= 0) or (R.Height <= 0) then Continue;

        if AspectMode = 1 then
        begin
          TargetW := R.Width / UI.UIScale;
          TargetH := TargetW / AspectRatio;
        end else
        begin
          TargetH := R.Height / UI.UIScale;
          TargetW := TargetH * AspectRatio;
        end;

        if (TargetW <= 0) or (TargetH <= 0) then Continue;

        ControlChanged := false;
        if UI.AutoSizeToChildren then
        begin
          UI.AutoSizeToChildren := false;
          ControlChanged := true;
        end;
        if UI.FullSize then
        begin
          UI.FullSize := false;
          ControlChanged := true;
        end;
        if UI.WidthFraction <> 0 then
        begin
          UI.WidthFraction := 0;
          ControlChanged := true;
        end;
        if UI.HeightFraction <> 0 then
        begin
          UI.HeightFraction := 0;
          ControlChanged := true;
        end;

        if not SameValue(UI.Width, TargetW, 0.01) then
        begin
          UI.Width := TargetW;
          ControlChanged := true;
        end;
        if not SameValue(UI.Height, TargetH, 0.01) then
        begin
          UI.Height := TargetH;
          ControlChanged := true;
        end;

        if ControlChanged then
        begin
          NewR := UI.RenderRectWithBorder;
          if (NewR.Width > 0) and (NewR.Height > 0) then
          begin
            DeltaX := R.Center.X - NewR.Center.X;
            DeltaY := R.Center.Y - NewR.Center.Y;
            if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
              UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          end;
          Inc(ChangedCount);
        end;
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Apply standard aspect ratio to %d UI control(s)', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIAspect16x9Click(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ApplyStandardAspectToSelectedUserInterfaces(1)
  else if ssCtrl in ShiftState then
    ApplyStandardAspectToSelectedUserInterfaces(2)
  else
    ApplyStandardAspectToSelectedUserInterfaces(0);
end;

procedure TDesignFrame.ReverseSelectedUserInterfacePositions(const SwapSizes: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count,OppIdx, ChangedCount: Integer;
  Items: array of TCastleUserInterface;
  Centers: array of TVector2;
  Widths, Heights: array of Single;
  UI: TCastleUserInterface;
  R, NewR: TFloatRectangle;
  DeltaX, DeltaY: Single;
  ItemChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Items, SelectedCount);
    SetLength(Centers, SelectedCount);
    SetLength(Widths, SelectedCount);
    SetLength(Heights, SelectedCount);
    Count := 0;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Items[Count] := UI;
        Centers[Count] := R.Center;
        Widths[Count] := R.Width / UI.UIScale;
        Heights[Count] := R.Height / UI.UIScale;
        Inc(Count);
      end;

    if Count < 2 then Exit;

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Items[I];
      OppIdx := Count - 1 - I;
      ItemChanged := false;

      if SwapSizes then
      begin
        if UI.AutoSizeToChildren then
        begin
          UI.AutoSizeToChildren := false;
          ItemChanged := true;
        end;
        if UI.FullSize then
        begin
          UI.FullSize := false;
          ItemChanged := true;
        end;
        if UI.WidthFraction <> 0 then
        begin
          UI.WidthFraction := 0;
          ItemChanged := true;
        end;
        if UI.HeightFraction <> 0 then
        begin
          UI.HeightFraction := 0;
          ItemChanged := true;
        end;
        if not SameValue(UI.Width, Widths[OppIdx], 0.01) then
        begin
          UI.Width := Widths[OppIdx];
          ItemChanged := true;
        end;
        if not SameValue(UI.Height, Heights[OppIdx], 0.01) then
        begin
          UI.Height := Heights[OppIdx];
          ItemChanged := true;
        end;
      end;

      NewR := UI.RenderRectWithBorder;
      if not NewR.IsEmpty then
      begin
        DeltaX := Centers[OppIdx].X - NewR.Center.X;
        DeltaY := Centers[OppIdx].Y - NewR.Center.Y;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          ItemChanged := true;
        end;
      end;

      if ItemChanged then
        Inc(ChangedCount);
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Reverse visual order of %d UI control(s)', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIReverseOrderClick(Sender: TObject);
begin
  ReverseSelectedUserInterfacePositions(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInCircle(
  const RadiusScale: Single;
  const HalfArc: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount: Integer;
  Items: array of TCastleUserInterface;
  Centers: array of TVector2;
  UI: TCastleUserInterface;
  R, NewR: TFloatRectangle;
  SumCenter, GroupCenter, TargetCenter: TVector2;
  SumDist, MaxSize, EffRadius, AngleRad, SinA, CosA, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Items, SelectedCount);
    SetLength(Centers, SelectedCount);
    Count := 0;
    SumCenter := TVector2.Zero;
    MaxSize := 0.0;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if R.IsEmpty or (UI.UIScale <= 0) then Continue;
        Items[Count] := UI;
        Centers[Count] := R.Center;
        SumCenter := SumCenter + R.Center;
        MaxSize := Max(MaxSize, Max(R.Width, R.Height));
        Inc(Count);
      end;

    if Count < 2 then Exit;

    GroupCenter := SumCenter / Single(Count);
    SumDist := 0.0;
    for I := 0 to Count - 1 do
      SumDist := SumDist + PointsDistance(Centers[I], GroupCenter);
    EffRadius := SumDist / Single(Count);
    if EffRadius < Max(16.0, MaxSize * 0.75) then
      EffRadius := Max(64.0, MaxSize * 1.25);
    if RadiusScale > 0 then
      EffRadius := EffRadius * RadiusScale;

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Items[I];
      if HalfArc then
        AngleRad := Pi - (Single(I) / Single(Count - 1)) * Pi
      else
        AngleRad := (Pi * 0.5) - (Single(I) / Single(Count)) * (2.0 * Pi);

      SinCos(AngleRad, SinA, CosA);
      TargetCenter := Vector2(
        GroupCenter.X + EffRadius * CosA,
        GroupCenter.Y + EffRadius * SinA);

      NewR := UI.RenderRectWithBorder;
      if not NewR.IsEmpty then
      begin
        DeltaX := TargetCenter.X - NewR.Center.X;
        DeltaY := TargetCenter.Y - NewR.Center.Y;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in circle', [Count]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUICircleArrangeClick(Sender: TObject);
var
  ShiftState: TShiftState;
  RScale: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    RScale := 1.5
  else
    RScale := 1.0;
  ArrangeSelectedUserInterfacesInCircle(RScale, ssCtrl in ShiftState);
end;

procedure TDesignFrame.FitSelectedUserInterfacesMaintainAspect(
  const CoverParent: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  CurRect, ParentRect, NewR: TFloatRectangle;
  CurW, CurH, ParW, ParH, ScaleFactor, TargetW, TargetH, DeltaX, DeltaY: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 1) then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;
        CurRect := UI.RenderRectWithBorder;
        ParentRect := ParentRenderRect(UI);
        if CurRect.IsEmpty or ParentRect.IsEmpty then Continue;

        CurW := CurRect.Width / UI.UIScale;
        CurH := CurRect.Height / UI.UIScale;
        ParW := ParentRect.Width / UI.UIScale;
        ParH := ParentRect.Height / UI.UIScale;
        if (CurW <= 0) or (CurH <= 0) or (ParW <= 0) or (ParH <= 0) then Continue;

        if CoverParent then
          ScaleFactor := Max(ParW / CurW, ParH / CurH)
        else
          ScaleFactor := Min(ParW / CurW, ParH / CurH);

        TargetW := CurW * ScaleFactor;
        TargetH := CurH * ScaleFactor;
        if (TargetW <= 0) or (TargetH <= 0) then Continue;

        ControlChanged := false;
        if UI.AutoSizeToChildren then
        begin
          UI.AutoSizeToChildren := false;
          ControlChanged := true;
        end;
        if UI.FullSize then
        begin
          UI.FullSize := false;
          ControlChanged := true;
        end;
        if UI.WidthFraction <> 0 then
        begin
          UI.WidthFraction := 0;
          ControlChanged := true;
        end;
        if UI.HeightFraction <> 0 then
        begin
          UI.HeightFraction := 0;
          ControlChanged := true;
        end;
        if not SameValue(UI.Width, TargetW, 0.01) then
        begin
          UI.Width := TargetW;
          ControlChanged := true;
        end;
        if not SameValue(UI.Height, TargetH, 0.01) then
        begin
          UI.Height := TargetH;
          ControlChanged := true;
        end;

        NewR := UI.RenderRectWithBorder;
        if not NewR.IsEmpty then
        begin
          DeltaX := ParentRect.Center.X - NewR.Center.X;
          DeltaY := ParentRect.Center.Y - NewR.Center.Y;
          if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
          begin
            UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
            ControlChanged := true;
          end;
        end;

        if ControlChanged then
          Inc(ChangedCount);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Fit %d UI control(s) inside parent maintaining aspect ratio', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIFitAspectClick(Sender: TObject);
begin
  FitSelectedUserInterfacesMaintainAspect(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SnapSelectedUserInterfacesToParentEdge(
  const SnapCorner: Boolean;
  const MarginPx: Single);
var
  Selected: TComponentList;
  SelectedCount, I, ChangedCount: Integer;
  UI: TCastleUserInterface;
  CurRect, ParentRect: TFloatRectangle;
  ScaledMargin, DistLeft, DistRight, DistBottom, DistTop, MinDist, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 1) then Exit;

    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;
        CurRect := UI.RenderRectWithBorder;
        ParentRect := ParentRenderRect(UI);
        if CurRect.IsEmpty or ParentRect.IsEmpty then Continue;

        ScaledMargin := Max(0.0, MarginPx) * UI.UIScale;
        DistLeft := Abs(CurRect.Left - (ParentRect.Left + ScaledMargin));
        DistRight := Abs((ParentRect.Right - ScaledMargin) - CurRect.Right);
        DistBottom := Abs(CurRect.Bottom - (ParentRect.Bottom + ScaledMargin));
        DistTop := Abs((ParentRect.Top - ScaledMargin) - CurRect.Top);

        DeltaX := 0.0;
        DeltaY := 0.0;
        if SnapCorner then
        begin
          if DistLeft <= DistRight then
            DeltaX := (ParentRect.Left + ScaledMargin) - CurRect.Left
          else
            DeltaX := (ParentRect.Right - ScaledMargin) - CurRect.Right;

          if DistBottom <= DistTop then
            DeltaY := (ParentRect.Bottom + ScaledMargin) - CurRect.Bottom
          else
            DeltaY := (ParentRect.Top - ScaledMargin) - CurRect.Top;
        end else
        begin
          MinDist := Min(Min(DistLeft, DistRight), Min(DistBottom, DistTop));
          if SameValue(MinDist, DistLeft, 1e-4) then
            DeltaX := (ParentRect.Left + ScaledMargin) - CurRect.Left
          else if SameValue(MinDist, DistRight, 1e-4) then
            DeltaX := (ParentRect.Right - ScaledMargin) - CurRect.Right
          else if SameValue(MinDist, DistBottom, 1e-4) then
            DeltaY := (ParentRect.Bottom + ScaledMargin) - CurRect.Bottom
          else
            DeltaY := (ParentRect.Top - ScaledMargin) - CurRect.Top;
        end;

        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Snap %d UI control(s) to parent edge/corner', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISnapParentEdgeClick(Sender: TObject);
var
  ShiftState: TShiftState;
  Margin: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    Margin := 16.0
  else
    Margin := 0.0;
  SnapSelectedUserInterfacesToParentEdge(ssShift in ShiftState, Margin);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInCascade(
  const StepX: Single;
  const StepY: Single);
var
  Selected: TComponentList;
  SelectedCount, I, ItemIdx, ChangedCount: Integer;
  PrimaryUI, UI: TCastleUserInterface;
  PrimaryRect, CurRect: TFloatRectangle;
  TargetLeft, TargetTop, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    PrimaryUI := nil;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        PrimaryUI := TCastleUserInterface(Selected[I]);
        Break;
      end;

    if PrimaryUI = nil then Exit;
    PrimaryRect := PrimaryUI.RenderRectWithBorder;
    if PrimaryRect.IsEmpty then Exit;

    ItemIdx := 0;
    ChangedCount := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;
        CurRect := UI.RenderRectWithBorder;
        if CurRect.IsEmpty then Continue;

        if ItemIdx > 0 then
        begin
          TargetLeft := PrimaryRect.Left + (ItemIdx * StepX * UI.UIScale);
          TargetTop := PrimaryRect.Top + (ItemIdx * StepY * UI.UIScale);
          DeltaX := TargetLeft - CurRect.Left;
          DeltaY := TargetTop - CurRect.Top;
          if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
          begin
            UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
            Inc(ChangedCount);
          end;
        end;
        Inc(ItemIdx);
      end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in diagonal cascade', [ItemIdx]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUICascadeClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInCascade(12.0, -12.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInCascade(24.0, 24.0)
  else
    ArrangeSelectedUserInterfacesInCascade(24.0, -24.0);
end;

procedure TDesignFrame.TileSelectedUserInterfacesInParent(
  const GapPx: Single);
var
  Selected: TComponentList;
  SelectedCount, I, Count, Cols, Rows, ColIdx, RowIdx, ChangedCount: Integer;
  Items: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  ParentRect, NewR: TFloatRectangle;
  EffGap, ScaledGap, TileW, TileH, TargetW, TargetH, TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
  ControlChanged: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(Items, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not (Selected[I] is TCastleTransformDesign)) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        if UI.UIScale <= 0 then Continue;
        Items[Count] := UI;
        Inc(Count);
      end;

    if Count < 2 then Exit;

    ParentRect := ParentRenderRect(Items[0]);
    if ParentRect.IsEmpty then Exit;

    Cols := Max(1, Ceil(Sqrt(Count)));
    Rows := Max(1, (Count + Cols - 1) div Cols);
    EffGap := Max(0.0, GapPx);

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := Items[I];
      ColIdx := I mod Cols;
      RowIdx := I div Cols;

      ScaledGap := EffGap * UI.UIScale;
      TileW := (ParentRect.Width - ScaledGap * Single(Cols + 1)) / Single(Cols);
      TileH := (ParentRect.Height - ScaledGap * Single(Rows + 1)) / Single(Rows);
      if (TileW <= 1.0) or (TileH <= 1.0) then Continue;

      TargetW := TileW / UI.UIScale;
      TargetH := TileH / UI.UIScale;

      ControlChanged := false;
      if UI.AutoSizeToChildren then
      begin
        UI.AutoSizeToChildren := false;
        ControlChanged := true;
      end;
      if UI.FullSize then
      begin
        UI.FullSize := false;
        ControlChanged := true;
      end;
      if UI.WidthFraction <> 0 then
      begin
        UI.WidthFraction := 0;
        ControlChanged := true;
      end;
      if UI.HeightFraction <> 0 then
      begin
        UI.HeightFraction := 0;
        ControlChanged := true;
      end;
      if not SameValue(UI.Width, TargetW, 0.01) then
      begin
        UI.Width := TargetW;
        ControlChanged := true;
      end;
      if not SameValue(UI.Height, TargetH, 0.01) then
      begin
        UI.Height := TargetH;
        ControlChanged := true;
      end;

      NewR := UI.RenderRectWithBorder;
      if not NewR.IsEmpty then
      begin
        TargetCenterX := ParentRect.Left + ScaledGap + (Single(ColIdx) + 0.5) * TileW + Single(ColIdx) * ScaledGap;
        TargetCenterY := ParentRect.Top - ScaledGap - (Single(RowIdx) + 0.5) * TileH - Single(RowIdx) * ScaledGap;
        DeltaX := TargetCenterX - NewR.Center.X;
        DeltaY := TargetCenterY - NewR.Center.Y;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          ControlChanged := true;
        end;
      end;

      if ControlChanged then
        Inc(ChangedCount);
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Tile %d UI control(s) in %dx%d parent mosaic', [Count, Cols, Rows]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUITileMosaicClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    TileSelectedUserInterfacesInParent(0.0)
  else if ssCtrl in ShiftState then
    TileSelectedUserInterfacesInParent(16.0)
  else
    TileSelectedUserInterfacesInParent(8.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesOnParentBorder(const MarginPx: Single);
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount: Integer;
  UIControls: array of TCastleUserInterface;
  UI, ParentUI: TCastleUserInterface;
  R, ParentRect: TFloatRectangle;
  AvgW, AvgH, ScaledMargin: Single;
  RingLeft, RingRight, RingBottom, RingTop, RingW, RingH, TotalPerim, DistAlong: Single;
  TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    ParentUI := nil;
    AvgW := 0.0;
    AvgH := 0.0;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          if (ParentUI = nil) and (UI.Parent <> nil) then
            ParentUI := UI.Parent;
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          Inc(Count);
        end;
      end;

    if (Count < 2) or (ParentUI = nil) then Exit;

    ParentRect := ParentUI.RenderRect;
    if ParentRect.IsEmpty then Exit;

    AvgW := AvgW / Single(Count);
    AvgH := AvgH / Single(Count);
    ScaledMargin := Max(0.0, MarginPx) * UIControls[0].UIScale;

    RingLeft := ParentRect.Left + ScaledMargin + AvgW * 0.5;
    RingRight := ParentRect.Right - ScaledMargin - AvgW * 0.5;
    RingBottom := ParentRect.Bottom + ScaledMargin + AvgH * 0.5;
    RingTop := ParentRect.Top - ScaledMargin - AvgH * 0.5;

    if RingRight < RingLeft then
    begin
      RingLeft := ParentRect.Center.X;
      RingRight := ParentRect.Center.X;
    end;
    if RingTop < RingBottom then
    begin
      RingBottom := ParentRect.Center.Y;
      RingTop := ParentRect.Center.Y;
    end;

    RingW := Max(1.0, RingRight - RingLeft);
    RingH := Max(1.0, RingTop - RingBottom);
    TotalPerim := 2.0 * (RingW + RingH);

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      // Clockwise around inner border starting from Top-Left corner:
      // Top edge (left->right) -> Right edge (top->bottom) -> Bottom edge (right->left) -> Left edge (bottom->top)
      DistAlong := (Single(I) / Single(Count)) * TotalPerim;
      if DistAlong <= RingW then
      begin
        TargetCenterX := RingLeft + DistAlong;
        TargetCenterY := RingTop;
      end else
      if DistAlong <= RingW + RingH then
      begin
        TargetCenterX := RingRight;
        TargetCenterY := RingTop - (DistAlong - RingW);
      end else
      if DistAlong <= 2.0 * RingW + RingH then
      begin
        TargetCenterX := RingRight - (DistAlong - (RingW + RingH));
        TargetCenterY := RingBottom;
      end else
      begin
        TargetCenterX := RingLeft;
        TargetCenterY := RingBottom + (DistAlong - (2.0 * RingW + RingH));
      end;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) around parent border ring', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIBorderRingClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesOnParentBorder(0.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesOnParentBorder(32.0)
  else
    ArrangeSelectedUserInterfacesOnParentBorder(16.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInPyramid(
  const GapPx: Single;
  const Inverted: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  AvgW, AvgH, ScaledGap, MinX, MaxX, MinY, MaxY, GroupCenterX, GroupCenterY: Single;
  TotalRows, RowIdx, ItemsInRow, ItemStartIdx, ColIdx: Integer;
  TotalStackH, RowW, RowStartX, TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    AvgW := 0.0;
    AvgH := 0.0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          MinX := Min(MinX, R.Left);
          MaxX := Max(MaxX, R.Right);
          MinY := Min(MinY, R.Bottom);
          MaxY := Max(MaxY, R.Top);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgW := AvgW / Single(Count);
    AvgH := AvgH / Single(Count);
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;
    ScaledGap := Max(0.0, GapPx) * UIControls[0].UIScale;

    // Count how many triangular rows are needed: Row 0 has 1 item, Row 1 has 2 items, ...
    TotalRows := 0;
    ItemStartIdx := 0;
    while ItemStartIdx < Count do
    begin
      Inc(TotalRows);
      ItemStartIdx := ItemStartIdx + TotalRows;
    end;

    TotalStackH := Single(TotalRows) * AvgH + Single(Max(0, TotalRows - 1)) * ScaledGap;

    ChangedCount := 0;
    ItemStartIdx := 0;
    for RowIdx := 0 to TotalRows - 1 do
    begin
      ItemsInRow := Min(RowIdx + 1, Count - ItemStartIdx);
      RowW := Single(ItemsInRow) * AvgW + Single(Max(0, ItemsInRow - 1)) * ScaledGap;
      RowStartX := GroupCenterX - RowW * 0.5 + AvgW * 0.5;

      if Inverted then
        // Row 0 at bottom (apex pointing down), expanding upward
        TargetCenterY := (GroupCenterY - TotalStackH * 0.5 + AvgH * 0.5) +
                         Single(RowIdx) * (AvgH + ScaledGap)
      else
        // Row 0 at top (apex pointing up), expanding downward
        TargetCenterY := (GroupCenterY + TotalStackH * 0.5 - AvgH * 0.5) -
                         Single(RowIdx) * (AvgH + ScaledGap);

      for ColIdx := 0 to ItemsInRow - 1 do
      begin
        UI := UIControls[ItemStartIdx + ColIdx];
        if UI.UIScale <= 0 then Continue;
        R := UI.RenderRectWithBorder;
        if R.IsEmpty then Continue;

        TargetCenterX := RowStartX + Single(ColIdx) * (AvgW + ScaledGap);
        DeltaX := TargetCenterX - R.Center.X;
        DeltaY := TargetCenterY - R.Center.Y;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

      ItemStartIdx := ItemStartIdx + ItemsInRow;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in pyramid stack', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIPyramidClick(Sender: TObject);
var
  ShiftState: TShiftState;
  GapVal: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    GapVal := 0.0
  else
    GapVal := 8.0;
  ArrangeSelectedUserInterfacesInPyramid(GapVal, ssShift in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInDiamond(
  const RadiusScale: Single;
  const EqualAspect: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount, EdgeIdx: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, AvgW, AvgH, GroupCenterX, GroupCenterY: Single;
  RX, RY,ScaleMult, T, EdgeFrac, TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    AvgW := 0.0;
    AvgH := 0.0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          MinX := Min(MinX, R.Center.X);
          MaxX := Max(MaxX, R.Center.X);
          MinY := Min(MinY, R.Center.Y);
          MaxY := Max(MaxY, R.Center.Y);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgW := AvgW / Single(Count);
    AvgH := AvgH / Single(Count);
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;

    RX := Max((MaxX - MinX) * 0.5, AvgW * Single(Count) * 0.25);
    RY := Max((MaxY - MinY) * 0.5, AvgH * Single(Count) * 0.25);
    if EqualAspect then
    begin
      RX := Max(RX, RY);
      RY := RX;
    end;

    ScaleMult := RadiusScale;
    if ScaleMult <= 0 then
      ScaleMult := 1.0;
    RX := RX * ScaleMult;
    RY := RY * ScaleMult;

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      // Clockwise around the 4 diamond edges:
      // Edge 0: Top (0, +RY) -> Right (+RX, 0)
      // Edge 1: Right (+RX, 0) -> Bottom (0, -RY)
      // Edge 2: Bottom (0, -RY) -> Left (-RX, 0)
      // Edge 3: Left (-RX, 0) -> Top (0, +RY)
      T := (Single(I) / Single(Count)) * 4.0;
      EdgeIdx := Trunc(T);
      if EdgeIdx > 3 then EdgeIdx := 3;
      EdgeFrac := T - Single(EdgeIdx);

      case EdgeIdx of
        0:
          begin
            TargetCenterX := GroupCenterX + EdgeFrac * RX;
            TargetCenterY := GroupCenterY + (1.0 - EdgeFrac) * RY;
          end;
        1:
          begin
            TargetCenterX := GroupCenterX + (1.0 - EdgeFrac) * RX;
            TargetCenterY := GroupCenterY - EdgeFrac * RY;
          end;
        2:
          begin
            TargetCenterX := GroupCenterX - EdgeFrac * RX;
            TargetCenterY := GroupCenterY - (1.0 - EdgeFrac) * RY;
          end;
      else
        begin
          TargetCenterX := GroupCenterX - (1.0 - EdgeFrac) * RX;
          TargetCenterY := GroupCenterY + EdgeFrac * RY;
        end;
      end;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in diamond ring', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIDiamondClick(Sender: TObject);
var
  ShiftState: TShiftState;
  RScale: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    RScale := 1.5
  else
    RScale := 1.0;
  ArrangeSelectedUserInterfacesInDiamond(RScale, ssShift in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInCross(
  const GapPx: Single;
  const DiagonalX: Boolean);
const
  InvSqrt2 = 0.70710678;
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount, RingIdx, ArmDir: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, AvgW, AvgH, GroupCenterX, GroupCenterY: Single;
  StepW, StepH, DirX, DirY, TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    SetLength(UIControls, SelectedCount);
    Count := 0;
    AvgW := 0;
    AvgH := 0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and
         (Selected[I] <> DesignRoot) and
         (not IsComponentLocked(Selected[I])) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if (not R.IsEmpty) and (UI.UIScale > 0) then
        begin
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          MinX := Min(MinX, R.Center.X);
          MaxX := Max(MaxX, R.Center.X);
          MinY := Min(MinY, R.Center.Y);
          MaxY := Max(MaxY, R.Center.Y);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgW := AvgW / Single(Count);
    AvgH := AvgH / Single(Count);
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;
    StepW := AvgW + GapPx * UIControls[0].UIScale;
    StepH := AvgH + GapPx * UIControls[0].UIScale;

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      if I = 0 then
      begin
        TargetCenterX := GroupCenterX;
        TargetCenterY := GroupCenterY;
      end else
      begin
        RingIdx := ((I - 1) div 4) + 1;
        ArmDir := (I - 1) mod 4;
        if not DiagonalX then
        begin
          // Orthogonal Plus (+): 0 = Right, 1 = Up, 2 = Left, 3 = Down
          case ArmDir of
            0: begin DirX := 1.0;  DirY := 0.0; end;
            1: begin DirX := 0.0;  DirY := 1.0; end;
            2: begin DirX := -1.0; DirY := 0.0; end;
          else
               begin DirX := 0.0;  DirY := -1.0; end;
          end;
        end else
        begin
          // Diagonal Saltire (X): 0 = Top-Right, 1 = Bottom-Right, 2 = Bottom-Left, 3 = Top-Left
          case ArmDir of
            0: begin DirX := InvSqrt2;  DirY := InvSqrt2; end;
            1: begin DirX := InvSqrt2;  DirY := -InvSqrt2; end;
            2: begin DirX := -InvSqrt2; DirY := -InvSqrt2; end;
          else
               begin DirX := -InvSqrt2; DirY := InvSqrt2; end;
          end;
        end;
        TargetCenterX := GroupCenterX + DirX * Single(RingIdx) * StepW;
        TargetCenterY := GroupCenterY + DirY * Single(RingIdx) * StepH;
      end;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in cross layout', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUICrossClick(Sender: TObject);
var
  ShiftState: TShiftState;
  Gap: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    Gap := 0.0
  else
    Gap := 8.0;
  ArrangeSelectedUserInterfacesInCross(Gap, ssShift in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInZigzag(
  const AmplitudePx: Single;
  const VerticalRibbon: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  AvgW, AvgH, MinX, MaxX, MinY, MaxY, GroupCenterX, GroupCenterY: Single;
  SpanW, SpanH, StepSpan, ScaledAmp, SignFactor, T: Single;
  TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    AvgW := 0.0;
    AvgH := 0.0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          MinX := Min(MinX, R.Center.X);
          MaxX := Max(MaxX, R.Center.X);
          MinY := Min(MinY, R.Center.Y);
          MaxY := Max(MaxY, R.Center.Y);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgW := AvgW / Single(Count);
    AvgH := AvgH / Single(Count);
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;
    ScaledAmp := Max(0.0, AmplitudePx) * UIControls[0].UIScale;

    StepSpan := Single(Count - 1);
    SpanW := Max(MaxX - MinX, StepSpan * (AvgW * 0.85 + 8.0 * UIControls[0].UIScale));
    SpanH := Max(MaxY - MinY, StepSpan * (AvgH * 0.85 + 8.0 * UIControls[0].UIScale));

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      T := (Single(I) / StepSpan) - 0.5; // [-0.5 .. +0.5]
      if (I mod 2) = 0 then
        SignFactor := 1.0
      else
        SignFactor := -1.0;

      if VerticalRibbon then
      begin
        // Top-to-bottom progression with alternating left/right zigzag
        TargetCenterX := GroupCenterX - SignFactor * ScaledAmp;
        TargetCenterY := GroupCenterY - T * SpanH;
      end else
      begin
        // Left-to-right progression with alternating up/down zigzag
        TargetCenterX := GroupCenterX + T * SpanW;
        TargetCenterY := GroupCenterY + SignFactor * ScaledAmp;
      end;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in zigzag ribbon', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIZigzagClick(Sender: TObject);
var
  ShiftState: TShiftState;
  Amp: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    Amp := 64.0
  else
    Amp := 32.0;
  ArrangeSelectedUserInterfacesInZigzag(Amp, ssShift in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInSpiral(
  const Turns: Single;
  const GoldenPhyllotaxis: Boolean);
const
  GoldenAngle = 2.39996322972865332; // Pi * (3 - Sqrt(5))
var
  Selected: TComponentList;
  SelectedCount, I, Count, ChangedCount: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  AvgDiag, MinX, MaxX, MinY, MaxY, GroupCenterX, GroupCenterY: Single;
  MaxRadius, U, Rad, Theta, SinT, CosT, ActualTurns: Single;
  TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    AvgDiag := 0.0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          UIControls[Count] := UI;
          AvgDiag := AvgDiag + Hypot(R.Width, R.Height);
          MinX := Min(MinX, R.Center.X);
          MaxX := Max(MaxX, R.Center.X);
          MinY := Min(MinY, R.Center.Y);
          MaxY := Max(MaxY, R.Center.Y);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgDiag := AvgDiag / Single(Count);
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;
    MaxRadius := Max(
      Hypot(MaxX - MinX, MaxY - MinY) * 0.5,
      AvgDiag * Sqrt(Single(Count)) * 0.65);
    ActualTurns := Max(0.25, Abs(Turns));

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      U := Single(I) / Single(Count - 1);
      if GoldenPhyllotaxis then
      begin
        Rad := MaxRadius * Sqrt(U);
        Theta := Single(I) * GoldenAngle;
      end else
      begin
        Rad := MaxRadius * U;
        Theta := 0.5 * Pi - 2.0 * Pi * ActualTurns * U;
      end;
      SinCos(Theta, SinT, CosT);

      TargetCenterX := GroupCenterX + Rad * CosT;
      TargetCenterY := GroupCenterY + Rad * SinT;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in spiral', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISpiralClick(Sender: TObject);
var
  ShiftState: TShiftState;
  TurnsVal: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    TurnsVal := 2.5
  else
    TurnsVal := 1.5;
  ArrangeSelectedUserInterfacesInSpiral(TurnsVal, ssShift in ShiftState);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInHexGrid(
  const GapPx: Single;
  const PointyTop: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, Count, Cols, Rows, ColIdx, RowIdx, ChangedCount: Integer;
  UIControls: array of TCastleUserInterface;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  AvgW, AvgH, MinX, MaxX, MinY, MaxY, GroupCenterX, GroupCenterY: Single;
  StepX, StepY, GridW, GridH, StartX, StartY, StaggerX, StaggerY: Single;
  TargetCenterX, TargetCenterY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount);
  try
    if SelectedCount < 2 then Exit;

    Count := 0;
    SetLength(UIControls, SelectedCount);
    AvgW := 0.0;
    AvgH := 0.0;
    MinX := MaxSingle;
    MaxX := -MaxSingle;
    MinY := MaxSingle;
    MaxY := -MaxSingle;

    for I := 0 to SelectedCount - 1 do
      if (Selected[I] is TCastleUserInterface) and (Selected[I] <> DesignRoot) then
      begin
        UI := TCastleUserInterface(Selected[I]);
        R := UI.RenderRectWithBorder;
        if not R.IsEmpty then
        begin
          UIControls[Count] := UI;
          AvgW := AvgW + R.Width;
          AvgH := AvgH + R.Height;
          MinX := Min(MinX, R.Center.X);
          MaxX := Max(MaxX, R.Center.X);
          MinY := Min(MinY, R.Center.Y);
          MaxY := Max(MaxY, R.Center.Y);
          Inc(Count);
        end;
      end;

    if Count < 2 then Exit;

    AvgW := Max(16.0, AvgW / Single(Count));
    AvgH := Max(16.0, AvgH / Single(Count));
    GroupCenterX := (MinX + MaxX) * 0.5;
    GroupCenterY := (MinY + MaxY) * 0.5;

    Cols := Max(2, Ceil(Sqrt(Single(Count))));
    Rows := (Count + Cols - 1) div Cols;

    if PointyTop then
    begin
      StepX := AvgW + GapPx;
      StepY := (AvgH + GapPx) * 0.8660254; // Sqrt(3)/2 honeycomb packing
      GridW := (Single(Cols - 1) + Iff(Rows > 1, 0.5, 0.0)) * StepX;
      GridH := Single(Rows - 1) * StepY;
    end else
    begin
      StepX := (AvgW + GapPx) * 0.8660254;
      StepY := AvgH + GapPx;
      GridW := Single(Cols - 1) * StepX;
      GridH := (Single(Rows - 1) + Iff(Cols > 1, 0.5, 0.0)) * StepY;
    end;

    StartX := GroupCenterX - GridW * 0.5;
    StartY := GroupCenterY + GridH * 0.5;

    ChangedCount := 0;
    for I := 0 to Count - 1 do
    begin
      UI := UIControls[I];
      if UI.UIScale <= 0 then Continue;
      R := UI.RenderRectWithBorder;
      if R.IsEmpty then Continue;

      ColIdx := I mod Cols;
      RowIdx := I div Cols;

      if PointyTop then
      begin
        StaggerX := Iff((RowIdx and 1) = 1, 0.5 * StepX, 0.0);
        StaggerY := 0.0;
      end else
      begin
        StaggerX := 0.0;
        StaggerY := Iff((ColIdx and 1) = 1, -0.5 * StepY, 0.0);
      end;

      TargetCenterX := StartX + Single(ColIdx) * StepX + StaggerX;
      TargetCenterY := StartY - Single(RowIdx) * StepY + StaggerY;

      DeltaX := TargetCenterX - R.Center.X;
      DeltaY := TargetCenterY - R.Center.Y;
      if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
      begin
        UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
        Inc(ChangedCount);
      end;
    end;

    if ChangedCount > 0 then
      ModifiedOutsideObjectInspector(
        Format('Arrange %d UI control(s) in hexagonal honeycomb grid', [ChangedCount]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIHexGridClick(Sender: TObject);
var
  ShiftState: TShiftState;
  Gap: Single;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    Gap := 0.0
  else
    Gap := 8.0;
  ArrangeSelectedUserInterfacesInHexGrid(Gap, not (ssShift in ShiftState));
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInWaveArch(
  const Amplitude: Single; const ParabolicArchMode: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, N, ChangedCount: Integer;
  UIList: TCastleUserInterfaceList;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, TotalW, AvgW, SpanX, CenterX, CenterY: Single;
  U, NormS, TargetX, TargetY, CurCX, CurCY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if Selected = nil then Exit;

    UIList := TCastleUserInterfaceList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (Selected[I] <> DesignRoot) and
           (not IsComponentLocked(Selected[I])) then
        begin
          UI := TCastleUserInterface(Selected[I]);
          if (UI.Parent <> nil) and (UI.UIScale > 0) and (not UI.FullSize) then
            UIList.Add(UI);
        end;

      N := UIList.Count;
      if N < 2 then Exit;

      MinX := MaxSingle;
      MaxX := -MaxSingle;
      MinY := MaxSingle;
      MaxY := -MaxSingle;
      TotalW := 0.0;

      for I := 0 to N - 1 do
      begin
        R := UIList[I].RenderRectWithBorder;
        MinX := Min(MinX, R.Center.X);
        MaxX := Max(MaxX, R.Center.X);
        MinY := Min(MinY, R.Center.Y);
        MaxY := Max(MaxY, R.Center.Y);
        TotalW := TotalW + R.Width;
      end;

      CenterX := (MinX + MaxX) * 0.5;
      CenterY := (MinY + MaxY) * 0.5;
      AvgW := TotalW / N;
      SpanX := Max(MaxX - MinX, (N - 1) * (AvgW + 8.0));

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := UIList[I];
        U := I / (N - 1);
        NormS := 2.0 * U - 1.0; // -1..+1
        TargetX := CenterX + NormS * (SpanX * 0.5);
        if ParabolicArchMode then
          TargetY := CenterY + Amplitude * (0.5 - Sqr(NormS))
        else
          TargetY := CenterY + Amplitude * Sin(2.0 * Pi * U);

        R := UI.RenderRectWithBorder;
        CurCX := R.Center.X;
        CurCY := R.Center.Y;
        DeltaX := TargetX - CurCX;
        DeltaY := TargetY - CurCY;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) in wave / parabolic arch banner', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIWaveArchClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInWaveArch(48.0, false)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInWaveArch(-48.0, true)
  else
    ArrangeSelectedUserInterfacesInWaveArch(48.0, true);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInArcFan(
  const ArcAngleDeg: Single);
var
  Selected: TComponentList;
  SelectedCount, I, N, ChangedCount: Integer;
  UIList: TCastleUserInterfaceList;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, TotalDiag, AvgDiag, CenterX, CenterY: Single;
  ArcRad, Radius, MidCos, ArcPivotY, U, Theta, SinT, CosT: Single;
  TargetX, TargetY, CurCX, CurCY, DeltaX, DeltaY: Single;
  BottomArc: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if Selected = nil then Exit;

    UIList := TCastleUserInterfaceList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (Selected[I] <> DesignRoot) and
           (not IsComponentLocked(Selected[I])) then
        begin
          UI := TCastleUserInterface(Selected[I]);
          if (UI.Parent <> nil) and (UI.UIScale > 0) and (not UI.FullSize) then
            UIList.Add(UI);
        end;

      N := UIList.Count;
      if N < 2 then Exit;

      MinX := MaxSingle;
      MaxX := -MaxSingle;
      MinY := MaxSingle;
      MaxY := -MaxSingle;
      TotalDiag := 0.0;

      for I := 0 to N - 1 do
      begin
        R := UIList[I].RenderRectWithBorder;
        MinX := Min(MinX, R.Center.X);
        MaxX := Max(MaxX, R.Center.X);
        MinY := Min(MinY, R.Center.Y);
        MaxY := Max(MaxY, R.Center.Y);
        TotalDiag := TotalDiag + Hypot(R.Width, R.Height);
      end;

      CenterX := (MinX + MaxX) * 0.5;
      CenterY := (MinY + MaxY) * 0.5;
      AvgDiag := Max(24.0, TotalDiag / N);
      BottomArc := ArcAngleDeg < 0.0;
      ArcRad := DegToRad(Clamped(Abs(ArcAngleDeg), 15.0, 330.0));
      Radius := Max((MaxX - MinX) * 0.6, ((N - 1) * AvgDiag * 0.75) / Max(0.25, ArcRad));
      MidCos := (1.0 + Cos(ArcRad * 0.5)) * 0.5;
      if BottomArc then
        ArcPivotY := CenterY + Radius * MidCos
      else
        ArcPivotY := CenterY - Radius * MidCos;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := UIList[I];
        U := I / (N - 1);
        Theta := (U - 0.5) * ArcRad;
        SinCos(Theta, SinT, CosT);
        TargetX := CenterX + Radius * SinT;
        if BottomArc then
          TargetY := ArcPivotY - Radius * CosT
        else
          TargetY := ArcPivotY + Radius * CosT;

        R := UI.RenderRectWithBorder;
        CurCX := R.Center.X;
        CurCY := R.Center.Y;
        DeltaX := TargetX - CurCX;
        DeltaY := TargetY - CurCY;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) in circular arc / card-hand fan', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIArcFanClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInArcFan(180.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInArcFan(-120.0)
  else
    ArrangeSelectedUserInterfacesInArcFan(120.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInConcentricRings(
  const RingSpacingScale: Single;
  const KeepCenterHub: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, N, StartIdx, RingIdx, RingCap, IdxInRing, ActualInRing, ChangedCount: Integer;
  UIList: TCastleUserInterfaceList;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, TotalDiag, AvgDiag, CenterX, CenterY: Single;
  BaseStep, RingRadius, Theta, SinT, CosT, TargetX, TargetY, CurCX, CurCY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if Selected = nil then Exit;

    UIList := TCastleUserInterfaceList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (Selected[I] <> DesignRoot) and
           (not IsComponentLocked(Selected[I])) then
        begin
          UI := TCastleUserInterface(Selected[I]);
          if (UI.Parent <> nil) and (UI.UIScale > 0) and (not UI.FullSize) then
            UIList.Add(UI);
        end;

      N := UIList.Count;
      if N < 2 then Exit;

      MinX := MaxSingle;
      MaxX := -MaxSingle;
      MinY := MaxSingle;
      MaxY := -MaxSingle;
      TotalDiag := 0.0;

      for I := 0 to N - 1 do
      begin
        R := UIList[I].RenderRectWithBorder;
        MinX := Min(MinX, R.Center.X);
        MaxX := Max(MaxX, R.Center.X);
        MinY := Min(MinY, R.Center.Y);
        MaxY := Max(MaxY, R.Center.Y);
        TotalDiag := TotalDiag + Hypot(R.Width, R.Height);
      end;

      CenterX := (MinX + MaxX) * 0.5;
      CenterY := (MinY + MaxY) * 0.5;
      AvgDiag := Max(24.0, TotalDiag / N);
      BaseStep := AvgDiag * 0.95 * Max(0.25, RingSpacingScale);

      ChangedCount := 0;
      if KeepCenterHub then
      begin
        UI := UIList[0];
        R := UI.RenderRectWithBorder;
        DeltaX := CenterX - R.Center.X;
        DeltaY := CenterY - R.Center.Y;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
        StartIdx := 1;
      end else
        StartIdx := 0;

      RingIdx := 1;
      RingCap := 6;
      IdxInRing := 0;
      ActualInRing := Min(RingCap, N - StartIdx);

      for I := StartIdx to N - 1 do
      begin
        UI := UIList[I];
        RingRadius := RingIdx * BaseStep;
        Theta := (Pi * 0.5) - (2.0 * Pi * IdxInRing) / Max(1, ActualInRing);
        SinCos(Theta, SinT, CosT);
        TargetX := CenterX + RingRadius * CosT;
        TargetY := CenterY + RingRadius * SinT;

        R := UI.RenderRectWithBorder;
        CurCX := R.Center.X;
        CurCY := R.Center.Y;
        DeltaX := TargetX - CurCX;
        DeltaY := TargetY - CurCY;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;

        Inc(IdxInRing);
        if (IdxInRing >= RingCap) and (I < N - 1) then
        begin
          Inc(RingIdx);
          RingCap := 6 * RingIdx;
          IdxInRing := 0;
          ActualInRing := Min(RingCap, N - 1 - I);
        end;
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) in concentric orbit rings', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIConcentricRingsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInConcentricRings(1.0, false)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInConcentricRings(1.4, true)
  else
    ArrangeSelectedUserInterfacesInConcentricRings(1.0, true);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInDiagonalRamp(
  const MarginPx: Single;
  const RampMode: Integer);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, ChangedCount: Integer;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  MinX, MaxX, MinY, MaxY, TParam, TargetX, TargetY, CurCX, CurCY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if SelectedCount < 2 then Exit;
    UIList := TComponentList.Create(false);
    try
      for I := 0 to Selected.Count - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (Selected[I] <> DesignRoot) and
           (not (Selected[I] is TCastleViewport)) and
           (not IsComponentLocked(Selected[I])) then
        begin
          UI := TCastleUserInterface(Selected[I]);
          if (UI.Parent <> nil) and (not UI.FullSize) then
            UIList.Add(UI);
        end;

      N := UIList.Count;
      if N < 2 then Exit;

      MinX := MaxSingle;
      MaxX := -MaxSingle;
      MinY := MaxSingle;
      MaxY := -MaxSingle;
      for I := 0 to N - 1 do
      begin
        R := TCastleUserInterface(UIList[I]).RenderRectWithBorder;
        MinX := Min(MinX, R.Center.X);
        MaxX := Max(MaxX, R.Center.X);
        MinY := Min(MinY, R.Center.Y);
        MaxY := Max(MaxY, R.Center.Y);
      end;

      if MaxX - MinX < 16.0 then
      begin
        MinX := MinX - (N - 1) * Max(16.0, MarginPx) * 0.5;
        MaxX := MaxX + (N - 1) * Max(16.0, MarginPx) * 0.5;
      end;
      if MaxY - MinY < 16.0 then
      begin
        MinY := MinY - (N - 1) * Max(16.0, MarginPx) * 0.5;
        MaxY := MaxY + (N - 1) * Max(16.0, MarginPx) * 0.5;
      end;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);
        TParam := I / (N - 1);
        TargetX := MinX + (MaxX - MinX) * TParam + (TParam - 0.5) * MarginPx * (N - 1) * 0.25;
        case RampMode of
          1: TargetY := MinY + (MaxY - MinY) * TParam + (TParam - 0.5) * MarginPx * (N - 1) * 0.25;
          2: TargetY := MaxY - (MaxY - MinY) * (1.0 - Abs(2.0 * TParam - 1.0));
        else
          TargetY := MaxY - (MaxY - MinY) * TParam - (TParam - 0.5) * MarginPx * (N - 1) * 0.25;
        end;

        R := UI.RenderRectWithBorder;
        CurCX := R.Center.X;
        CurCY := R.Center.Y;
        DeltaX := TargetX - CurCX;
        DeltaY := TargetY - CurCY;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) in diagonal stepped ramp', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIDiagonalRampClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInDiagonalRamp(12.0, 1)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInDiagonalRamp(12.0, 2)
  else
    ArrangeSelectedUserInterfacesInDiagonalRamp(12.0, 0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInCornerBrackets(
  const MarginPx, StepGapPx: Single);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, CornerIdx, LayerIdx, ChangedCount: Integer;
  UI: TCastleUserInterface;
  ParentR, R: TFloatRectangle;
  StepShiftX, StepShiftY, TargetX, TargetY, CurCX, CurCY, DeltaX, DeltaY: Single;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if SelectedCount < 2 then Exit;
    UIList := TComponentList.Create(false);
    try
      for I := 0 to Selected.Count - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (Selected[I] <> DesignRoot) and
           (not (Selected[I] is TCastleViewport)) and
           (not IsComponentLocked(Selected[I])) then
        begin
          UI := TCastleUserInterface(Selected[I]);
          if (UI.Parent <> nil) and (not UI.FullSize) then
            UIList.Add(UI);
        end;

      N := UIList.Count;
      if N < 2 then Exit;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);
        ParentR := UI.Parent.RenderRect;
        R := UI.RenderRectWithBorder;
        if ParentR.IsEmpty or R.IsEmpty then Continue;

        CornerIdx := I mod 4;
        LayerIdx := I div 4;
        if LayerIdx = 0 then
        begin
          StepShiftX := 0.0;
          StepShiftY := 0.0;
        end else if Odd(LayerIdx) then
        begin
          StepShiftX := ((LayerIdx + 1) div 2) * (R.Width + Max(0.0, StepGapPx));
          StepShiftY := 0.0;
        end else
        begin
          StepShiftX := 0.0;
          StepShiftY := (LayerIdx div 2) * (R.Height + Max(0.0, StepGapPx));
        end;

        case CornerIdx of
          0: { Bottom-Left corner }
            begin
              TargetX := ParentR.Left + MarginPx + R.Width * 0.5 + StepShiftX;
              TargetY := ParentR.Bottom + MarginPx + R.Height * 0.5 + StepShiftY;
            end;
          1: { Top-Left corner }
            begin
              TargetX := ParentR.Left + MarginPx + R.Width * 0.5 + StepShiftX;
              TargetY := ParentR.Top - MarginPx - R.Height * 0.5 - StepShiftY;
            end;
          2: { Top-Right corner }
            begin
              TargetX := ParentR.Right - MarginPx - R.Width * 0.5 - StepShiftX;
              TargetY := ParentR.Top - MarginPx - R.Height * 0.5 - StepShiftY;
            end;
        else { Bottom-Right corner }
          begin
            TargetX := ParentR.Right - MarginPx - R.Width * 0.5 - StepShiftX;
            TargetY := ParentR.Bottom + MarginPx + R.Height * 0.5 + StepShiftY;
          end;
        end;

        CurCX := R.Center.X;
        CurCY := R.Center.Y;
        DeltaX := TargetX - CurCX;
        DeltaY := TargetY - CurCY;
        if (Abs(DeltaX) > 0.01) or (Abs(DeltaY) > 0.01) then
        begin
          UI.Translation := UI.Translation + Vector2(DeltaX / UI.UIScale, DeltaY / UI.UIScale);
          Inc(ChangedCount);
        end;
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into 4-corner HUD brackets', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUICornerBracketsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInCornerBrackets(0.0, 4.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInCornerBrackets(32.0, 12.0)
  else
    ArrangeSelectedUserInterfacesInCornerBrackets(16.0, 8.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInFibonacciSplit(
  const MarginPx, GapPx: Single;
  const ReverseSpiral: Boolean);
const
  GoldenFrac = 0.61803398875; // 1 / phi
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, ChangedCount, SpiralDir, StartPhase: Integer;
  C: TComponent;
  UI, ParentUI: TCastleUserInterface;
  ParentRect, RemRect, ChamberRect, CurRect: TFloatRectangle;
  PrimaryScale, ScaledMargin, ScaledGap, SplitSpan, TargetW, TargetH: Single;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    UIList := TComponentList.Create(false);
    try
      for I := 0 to Selected.Count - 1 do
      begin
        C := Selected[I];
        if (C is TCastleUserInterface) and (C <> DesignRoot) and
           (not (C is TCastleViewport)) and (not IsComponentLocked(C)) then
        begin
          UI := TCastleUserInterface(C);
          if (UI.Parent <> nil) and (UI.UIScale > 0) then
            UIList.Add(UI);
        end;
      end;

      N := UIList.Count;
      if N < 2 then Exit;

      ParentUI := TCastleUserInterface(UIList[0]).Parent;
      ParentRect := ParentUI.RenderRect;
      if (ParentRect.Width <= 1.0) or (ParentRect.Height <= 1.0) then Exit;

      PrimaryScale := TCastleUserInterface(UIList[0]).UIScale;
      ScaledMargin := Max(0.0, MarginPx) * PrimaryScale;
      ScaledGap := Max(0.0, GapPx) * PrimaryScale;

      RemRect := FloatRectangle(
        ParentRect.Left + ScaledMargin,
        ParentRect.Bottom + ScaledMargin,
        Max(4.0, ParentRect.Width - 2.0 * ScaledMargin),
        Max(4.0, ParentRect.Height - 2.0 * ScaledMargin));

      if ReverseSpiral then
        StartPhase := 1
      else
        StartPhase := 0;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);
        if I = N - 1 then
          ChamberRect := RemRect
        else
        begin
          SpiralDir := (I + StartPhase) mod 4;
          case SpiralDir of
            0: // Left golden chamber
              begin
                SplitSpan := Max(2.0, (RemRect.Width - ScaledGap) * GoldenFrac);
                ChamberRect := FloatRectangle(RemRect.Left, RemRect.Bottom, SplitSpan, RemRect.Height);
                RemRect := FloatRectangle(
                  RemRect.Left + SplitSpan + ScaledGap,
                  RemRect.Bottom,
                  Max(2.0, RemRect.Width - SplitSpan - ScaledGap),
                  RemRect.Height);
              end;
            1: // Top golden chamber
              begin
                SplitSpan := Max(2.0, (RemRect.Height - ScaledGap) * GoldenFrac);
                ChamberRect := FloatRectangle(
                  RemRect.Left,
                  RemRect.Bottom + RemRect.Height - SplitSpan,
                  RemRect.Width,
                  SplitSpan);
                RemRect := FloatRectangle(
                  RemRect.Left,
                  RemRect.Bottom,
                  RemRect.Width,
                  Max(2.0, RemRect.Height - SplitSpan - ScaledGap));
              end;
            2: // Right golden chamber
              begin
                SplitSpan := Max(2.0, (RemRect.Width - ScaledGap) * GoldenFrac);
                ChamberRect := FloatRectangle(
                  RemRect.Left + RemRect.Width - SplitSpan,
                  RemRect.Bottom,
                  SplitSpan,
                  RemRect.Height);
                RemRect := FloatRectangle(
                  RemRect.Left,
                  RemRect.Bottom,
                  Max(2.0, RemRect.Width - SplitSpan - ScaledGap),
                  RemRect.Height);
              end;
            else // 3: Bottom golden chamber
              begin
                SplitSpan := Max(2.0, (RemRect.Height - ScaledGap) * GoldenFrac);
                ChamberRect := FloatRectangle(RemRect.Left, RemRect.Bottom, RemRect.Width, SplitSpan);
                RemRect := FloatRectangle(
                  RemRect.Left,
                  RemRect.Bottom + SplitSpan + ScaledGap,
                  RemRect.Width,
                  Max(2.0, RemRect.Height - SplitSpan - ScaledGap));
              end;
          end;
        end;

        TargetW := Max(1.0, ChamberRect.Width / UI.UIScale);
        TargetH := Max(1.0, ChamberRect.Height / UI.UIScale);

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := TargetW;
        UI.Height := TargetH;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := ChamberRect.Center - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / UI.UIScale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into Fibonacci golden-rectangle split', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIFibonacciSplitClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInFibonacciSplit(0.0, 0.0, false)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInFibonacciSplit(8.0, 6.0, true)
  else
    ArrangeSelectedUserInterfacesInFibonacciSplit(8.0, 6.0, false);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInHudBars(
  const BarHeightPx, MarginPx, GapPx: Single);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, TopCount, BottomCount, RowIdx, RowCount, ChangedCount: Integer;
  C: TComponent;
  UI, ParentUI: TCastleUserInterface;
  ParentRect, CurRect: TFloatRectangle;
  PrimaryScale, ScaledMargin, ScaledGap, ScaledBarH, RowAvailW, SlotW, TargetW, TargetH, TargetCX, TargetCY: Single;
  IsTopRow: Boolean;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount < 2) then Exit;

    UIList := TComponentList.Create(false);
    try
      for I := 0 to Selected.Count - 1 do
      begin
        C := Selected[I];
        if (C is TCastleUserInterface) and (C <> DesignRoot) and
           (not (C is TCastleViewport)) and (not IsComponentLocked(C)) then
        begin
          UI := TCastleUserInterface(C);
          if (UI.Parent <> nil) and (UI.UIScale > 0) then
            UIList.Add(UI);
        end;
      end;

      N := UIList.Count;
      if N < 2 then Exit;

      ParentUI := TCastleUserInterface(UIList[0]).Parent;
      ParentRect := ParentUI.RenderRect;
      if (ParentRect.Width <= 1.0) or (ParentRect.Height <= 1.0) then Exit;

      PrimaryScale := TCastleUserInterface(UIList[0]).UIScale;
      ScaledMargin := Max(0.0, MarginPx) * PrimaryScale;
      ScaledGap := Max(0.0, GapPx) * PrimaryScale;
      ScaledBarH := Max(4.0, BarHeightPx * PrimaryScale);

      TopCount := (N + 1) div 2;
      BottomCount := N - TopCount;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);
        IsTopRow := I < TopCount;
        if IsTopRow then
        begin
          RowIdx := I;
          RowCount := TopCount;
          TargetCY := ParentRect.Top - ScaledMargin - 0.5 * ScaledBarH;
        end else
        begin
          RowIdx := I - TopCount;
          RowCount := Max(1, BottomCount);
          TargetCY := ParentRect.Bottom + ScaledMargin + 0.5 * ScaledBarH;
        end;

        RowAvailW := Max(4.0, ParentRect.Width - 2.0 * ScaledMargin - Single(RowCount - 1) * ScaledGap);
        SlotW := Max(2.0, RowAvailW / Single(RowCount));
        TargetCX := ParentRect.Left + ScaledMargin + Single(RowIdx) * (SlotW + ScaledGap) + 0.5 * SlotW;

        TargetW := Max(1.0, SlotW / UI.UIScale);
        TargetH := Max(1.0, ScaledBarH / UI.UIScale);

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := TargetW;
        UI.Height := TargetH;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := Vector2(TargetCX, TargetCY) - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / UI.UIScale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into top & bottom HUD action bars', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIHudBarsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInHudBars(36.0, 0.0, 4.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInHudBars(64.0, 20.0, 12.0)
  else
    ArrangeSelectedUserInterfacesInHudBars(48.0, 12.0, 8.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInSplitScreen(
  const MarginPx: Single;
  const GapPx: Single;
  const VerticalTwoPlayer: Boolean);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, Cols, Rows, ColIdx, RowIdx, ChangedCount: Integer;
  UI: TCastleUserInterface;
  ParentRect, CurRect: TFloatRectangle;
  Scale, EffMargin, EffGap, AvailW, AvailH, CellW, CellH, TargetCX, TargetCY: Single;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount);
  try
    UIList := TComponentList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (not (Selected[I] is TCastleTransform)) and
           (TCastleUserInterface(Selected[I]).Parent <> nil) and
           (not IsComponentLocked(Selected[I])) then
          UIList.Add(Selected[I]);

      N := UIList.Count;
      if N < 2 then Exit;

      ParentRect := TCastleUserInterface(UIList[0]).Parent.RenderRect;
      if ParentRect.IsEmpty then Exit;

      Scale := TCastleUserInterface(UIList[0]).UIScale;
      if Scale <= 0 then Scale := 1.0;

      EffMargin := Max(0.0, MarginPx) * Scale;
      EffGap := Max(0.0, GapPx) * Scale;

      AvailW := Max(16.0, ParentRect.Width - 2.0 * EffMargin);
      AvailH := Max(16.0, ParentRect.Height - 2.0 * EffMargin);

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);

        if N = 2 then
        begin
          if VerticalTwoPlayer then
          begin
            { Left / Right side-by-side 2P split }
            CellW := Max(4.0, (AvailW - EffGap) * 0.5);
            CellH := AvailH;
            TargetCX := ParentRect.Left + EffMargin + I * (CellW + EffGap) + CellW * 0.5;
            TargetCY := ParentRect.Center.Y;
          end else
          begin
            { Top / Bottom horizontal 2P split }
            CellW := AvailW;
            CellH := Max(4.0, (AvailH - EffGap) * 0.5);
            TargetCX := ParentRect.Center.X;
            if I = 0 then
              TargetCY := ParentRect.Top - EffMargin - CellH * 0.5
            else
              TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
          end;
        end else
        if N = 3 then
        begin
          if VerticalTwoPlayer then
          begin
            { 1 full-height Left viewport + 2 stacked Right viewports }
            CellW := Max(4.0, (AvailW - EffGap) * 0.5);
            if I = 0 then
            begin
              CellH := AvailH;
              TargetCX := ParentRect.Left + EffMargin + CellW * 0.5;
              TargetCY := ParentRect.Center.Y;
            end else
            begin
              CellH := Max(4.0, (AvailH - EffGap) * 0.5);
              TargetCX := ParentRect.Right - EffMargin - CellW * 0.5;
              if I = 1 then
                TargetCY := ParentRect.Top - EffMargin - CellH * 0.5
              else
                TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
            end;
          end else
          begin
            { 1 full-width Top viewport + 2 Bottom half-width viewports }
            CellH := Max(4.0, (AvailH - EffGap) * 0.5);
            if I = 0 then
            begin
              CellW := AvailW;
              TargetCX := ParentRect.Center.X;
              TargetCY := ParentRect.Top - EffMargin - CellH * 0.5;
            end else
            begin
              CellW := Max(4.0, (AvailW - EffGap) * 0.5);
              TargetCX := ParentRect.Left + EffMargin + (I - 1) * (CellW + EffGap) + CellW * 0.5;
              TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
            end;
          end;
        end else
        begin
          { 4+ players: Cols x Rows split-screen grid (2x2 for 4P) }
          Cols := Max(2, Ceil(Sqrt(N)));
          Rows := Max(2, (N + Cols - 1) div Cols);
          ColIdx := I mod Cols;
          RowIdx := I div Cols;
          CellW := Max(4.0, (AvailW - (Cols - 1) * EffGap) / Cols);
          CellH := Max(4.0, (AvailH - (Rows - 1) * EffGap) / Rows);
          TargetCX := ParentRect.Left + EffMargin + ColIdx * (CellW + EffGap) + CellW * 0.5;
          TargetCY := ParentRect.Top - EffMargin - RowIdx * (CellH + EffGap) - CellH * 0.5;
        end;

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := CellW / Scale;
        UI.Height := CellH / Scale;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := Vector2(TargetCX, TargetCY) - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / Scale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into split-screen layout', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISplitScreenClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInSplitScreen(0.0, 0.0, false)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInSplitScreen(8.0, 8.0, true)
  else
    ArrangeSelectedUserInterfacesInSplitScreen(8.0, 8.0, false);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInSidebars(
  const SidebarWidthFraction: Single;
  const MarginPx: Single;
  const GapPx: Single;
  const BothSidebars: Boolean);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, CenterCount, CenterIdx, ChangedCount: Integer;
  UI: TCastleUserInterface;
  ParentRect, CurRect: TFloatRectangle;
  Scale, EffFrac, EffMargin, EffGap, AvailW, AvailH, SideW, CenterW, CenterLeft, CellW, CellH, TargetCX, TargetCY: Single;
  UseRightSidebar: Boolean;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount);
  try
    UIList := TComponentList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (not (Selected[I] is TCastleTransform)) and
           (TCastleUserInterface(Selected[I]).Parent <> nil) and
           (not IsComponentLocked(Selected[I])) then
          UIList.Add(Selected[I]);

      N := UIList.Count;
      if N < 2 then Exit;

      ParentRect := TCastleUserInterface(UIList[0]).Parent.RenderRect;
      if ParentRect.IsEmpty then Exit;

      Scale := TCastleUserInterface(UIList[0]).UIScale;
      if Scale <= 0 then Scale := 1.0;

      EffFrac := Clamped(SidebarWidthFraction, 0.10, 0.40);
      EffMargin := Max(0.0, MarginPx) * Scale;
      EffGap := Max(0.0, GapPx) * Scale;

      AvailW := Max(24.0, ParentRect.Width - 2.0 * EffMargin);
      AvailH := Max(24.0, ParentRect.Height - 2.0 * EffMargin);
      SideW := Max(8.0, AvailW * EffFrac);
      UseRightSidebar := BothSidebars and (N >= 3);

      if UseRightSidebar then
      begin
        CenterCount := N - 2;
        CenterW := Max(8.0, AvailW - 2.0 * SideW - 2.0 * EffGap);
      end else
      begin
        CenterCount := N - 1;
        CenterW := Max(8.0, AvailW - SideW - EffGap);
      end;
      CenterLeft := ParentRect.Left + EffMargin + SideW + EffGap;

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);

        if I = 0 then
        begin
          { Left Sidebar }
          CellW := SideW;
          CellH := AvailH;
          TargetCX := ParentRect.Left + EffMargin + CellW * 0.5;
          TargetCY := ParentRect.Center.Y;
        end else
        if UseRightSidebar and (I = N - 1) then
        begin
          { Right Sidebar }
          CellW := SideW;
          CellH := AvailH;
          TargetCX := ParentRect.Right - EffMargin - CellW * 0.5;
          TargetCY := ParentRect.Center.Y;
        end else
        begin
          { Center Content Column (stacked top-to-bottom if multiple center panels) }
          CenterIdx := I - 1;
          CellW := CenterW;
          CellH := Max(4.0, (AvailH - (CenterCount - 1) * EffGap) / Max(1, CenterCount));
          TargetCX := CenterLeft + CellW * 0.5;
          TargetCY := ParentRect.Top - EffMargin - CenterIdx * (CellH + EffGap) - CellH * 0.5;
        end;

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := CellW / Scale;
        UI.Height := CellH / Scale;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := Vector2(TargetCX, TargetCY) - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / Scale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into sidebar + content columns', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUISidebarsClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInSidebars(0.22, 0.0, 0.0, true)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInSidebars(0.24, 8.0, 8.0, false)
  else
    ArrangeSelectedUserInterfacesInSidebars(0.22, 8.0, 8.0, true);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInPipOverlay(
  const PipScaleFraction: Single;
  const MarginPx: Single;
  const GapPx: Single);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, PipIdx, CornerIdx, TierIdx, ChangedCount: Integer;
  UI: TCastleUserInterface;
  ParentRect, CurRect: TFloatRectangle;
  Scale, EffFrac, EffMargin, EffGap, PipW, PipH, CellW, CellH, TargetCX, TargetCY: Single;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount);
  try
    UIList := TComponentList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (not (Selected[I] is TCastleTransform)) and
           (TCastleUserInterface(Selected[I]).Parent <> nil) and
           (not IsComponentLocked(Selected[I])) then
          UIList.Add(Selected[I]);

      N := UIList.Count;
      if N < 2 then Exit;

      ParentRect := TCastleUserInterface(UIList[0]).Parent.RenderRect;
      if ParentRect.IsEmpty then Exit;

      Scale := TCastleUserInterface(UIList[0]).UIScale;
      if Scale <= 0 then Scale := 1.0;

      EffFrac := Clamped(PipScaleFraction, 0.12, 0.45);
      EffMargin := Max(0.0, MarginPx) * Scale;
      EffGap := Max(0.0, GapPx) * Scale;

      PipW := Max(16.0, ParentRect.Width * EffFrac);
      PipH := Max(16.0, ParentRect.Height * EffFrac);

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);

        if I = 0 then
        begin
          { Main background / full-container viewport or panel }
          CellW := ParentRect.Width;
          CellH := ParentRect.Height;
          TargetCX := ParentRect.Center.X;
          TargetCY := ParentRect.Center.Y;
        end else
        begin
          { Corner Picture-in-Picture (PiP) thumbnail overlays }
          PipIdx := I - 1;
          CornerIdx := PipIdx mod 4;
          TierIdx := PipIdx div 4;
          CellW := PipW;
          CellH := PipH;
          case CornerIdx of
            0: begin { Top-Right }
                 TargetCX := ParentRect.Right - EffMargin - CellW * 0.5 - TierIdx * (CellW + EffGap);
                 TargetCY := ParentRect.Top - EffMargin - CellH * 0.5;
               end;
            1: begin { Bottom-Right }
                 TargetCX := ParentRect.Right - EffMargin - CellW * 0.5 - TierIdx * (CellW + EffGap);
                 TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
               end;
            2: begin { Bottom-Left }
                 TargetCX := ParentRect.Left + EffMargin + CellW * 0.5 + TierIdx * (CellW + EffGap);
                 TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
               end;
            else begin { Top-Left }
                 TargetCX := ParentRect.Left + EffMargin + CellW * 0.5 + TierIdx * (CellW + EffGap);
                 TargetCY := ParentRect.Top - EffMargin - CellH * 0.5;
               end;
          end;
        end;

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := CellW / Scale;
        UI.Height := CellH / Scale;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := Vector2(TargetCX, TargetCY) - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / Scale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into Picture-in-Picture (PiP) overlay layout', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIPipOverlayClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInPipOverlay(0.20, 8.0, 6.0)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInPipOverlay(0.32, 24.0, 12.0)
  else
    ArrangeSelectedUserInterfacesInPipOverlay(0.26, 16.0, 10.0);
end;

procedure TDesignFrame.ArrangeSelectedUserInterfacesInBentoGrid(
  const HeroFraction: Single;
  const MarginPx: Single;
  const GapPx: Single;
  const HeroOnTop: Boolean);
var
  Selected, UIList: TComponentList;
  SelectedCount, I, N, ChangedCount, BottomCols, SubIdx: Integer;
  UI: TCastleUserInterface;
  ParentRect, CurRect: TFloatRectangle;
  EffHeroFrac, EffMargin, EffGap, AvailW, AvailH: Single;
  HeroW, HeroH, SecW, SecH, TopSubH, BotSubH, CellW, CellH, TargetCX, TargetCY, Scale: Single;
  SecLeft, SecBottom: Single;
  DeltaPx: TVector2;
begin
  GetSelected(Selected, SelectedCount);
  try
    UIList := TComponentList.Create(false);
    try
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] is TCastleUserInterface) and
           (not (Selected[I] is TCastleTransform)) and
           (TCastleUserInterface(Selected[I]).Parent <> nil) and
           (not IsComponentLocked(Selected[I])) then
          UIList.Add(Selected[I]);

      N := UIList.Count;
      if N < 2 then Exit;

      ParentRect := ParentRenderRect(TCastleUserInterface(UIList[0]));
      if ParentRect.IsEmpty then Exit;

      EffHeroFrac := Clamped(HeroFraction, 0.30, 0.75);
      EffMargin := Max(0.0, MarginPx);
      EffGap := Max(0.0, GapPx);
      AvailW := Max(32.0, ParentRect.Width - 2.0 * EffMargin);
      AvailH := Max(32.0, ParentRect.Height - 2.0 * EffMargin);

      ChangedCount := 0;
      for I := 0 to N - 1 do
      begin
        UI := TCastleUserInterface(UIList[I]);
        Scale := UI.UIScale;
        if Scale <= 0 then
          Scale := 1.0;

        if not HeroOnTop then
        begin
          HeroW := Max(16.0, (AvailW - EffGap) * EffHeroFrac);
          HeroH := AvailH;
          SecW := Max(16.0, AvailW - HeroW - EffGap);
          SecH := AvailH;
          SecLeft := ParentRect.Left + EffMargin + HeroW + EffGap;
          SecBottom := ParentRect.Bottom + EffMargin;

          if I = 0 then
          begin
            CellW := HeroW;
            CellH := HeroH;
            TargetCX := ParentRect.Left + EffMargin + CellW * 0.5;
            TargetCY := ParentRect.Bottom + EffMargin + CellH * 0.5;
          end else
          if N = 2 then
          begin
            CellW := SecW;
            CellH := SecH;
            TargetCX := SecLeft + CellW * 0.5;
            TargetCY := SecBottom + CellH * 0.5;
          end else
          if N = 3 then
          begin
            CellW := SecW;
            CellH := Max(8.0, (SecH - EffGap) * 0.5);
            TargetCX := SecLeft + CellW * 0.5;
            if I = 1 then
              TargetCY := SecBottom + SecH - CellH * 0.5
            else
              TargetCY := SecBottom + CellH * 0.5;
          end else
          begin
            TopSubH := Max(8.0, (SecH - EffGap) * 0.5);
            BotSubH := Max(8.0, SecH - TopSubH - EffGap);
            if I = 1 then
            begin
              CellW := SecW;
              CellH := TopSubH;
              TargetCX := SecLeft + CellW * 0.5;
              TargetCY := SecBottom + SecH - CellH * 0.5;
            end else
            begin
              BottomCols := N - 2;
              SubIdx := I - 2;
              CellW := Max(8.0, (SecW - (BottomCols - 1) * EffGap) / BottomCols);
              CellH := BotSubH;
              TargetCX := SecLeft + SubIdx * (CellW + EffGap) + CellW * 0.5;
              TargetCY := SecBottom + CellH * 0.5;
            end;
          end;
        end else
        begin
          HeroW := AvailW;
          HeroH := Max(16.0, (AvailH - EffGap) * EffHeroFrac);
          SecW := AvailW;
          SecH := Max(16.0, AvailH - HeroH - EffGap);
          SecLeft := ParentRect.Left + EffMargin;
          SecBottom := ParentRect.Bottom + EffMargin;

          if I = 0 then
          begin
            CellW := HeroW;
            CellH := HeroH;
            TargetCX := ParentRect.Left + EffMargin + CellW * 0.5;
            TargetCY := ParentRect.Top - EffMargin - CellH * 0.5;
          end else
          begin
            BottomCols := N - 1;
            SubIdx := I - 1;
            CellW := Max(8.0, (SecW - (BottomCols - 1) * EffGap) / BottomCols);
            CellH := SecH;
            TargetCX := SecLeft + SubIdx * (CellW + EffGap) + CellW * 0.5;
            TargetCY := SecBottom + CellH * 0.5;
          end;
        end;

        UI.FullSize := false;
        UI.AutoSizeToChildren := false;
        UI.WidthFraction := 0.0;
        UI.HeightFraction := 0.0;
        UI.Width := CellW / Scale;
        UI.Height := CellH / Scale;

        CurRect := UI.RenderRectWithBorder;
        if not CurRect.IsEmpty then
        begin
          DeltaPx := Vector2(TargetCX, TargetCY) - CurRect.Center;
          UI.Translation := UI.Translation + (DeltaPx / Scale);
        end;
        Inc(ChangedCount);
      end;

      if ChangedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Arrange %d UI control(s) into Bento dashboard grid layout', [ChangedCount]), ucHigh);
    finally
      FreeAndNil(UIList);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonUIBentoGridClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ArrangeSelectedUserInterfacesInBentoGrid(0.55, 0.0, 0.0, false)
  else if ssCtrl in ShiftState then
    ArrangeSelectedUserInterfacesInBentoGrid(0.55, 10.0, 8.0, true)
  else
    ArrangeSelectedUserInterfacesInBentoGrid(0.55, 10.0, 8.0, false);
end;


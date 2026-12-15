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

{ World Outliner Tools, Selection Audit Filters & Batch Asset/Property Utilities. }
procedure TDesignFrame.AdjustCameraSpeed(const Factor: Single);
var
  V: TCastleViewport;
  WalkNav: TCastleWalkNavigation;
begin
  V := CurrentViewport;
  if (V <> nil) and (V.InternalDesignNavigation is TCastleWalkNavigation) then
  begin
    WalkNav := TCastleWalkNavigation(V.InternalDesignNavigation);
    WalkNav.MoveSpeed := Clamped(WalkNav.MoveSpeed * Factor, 0.05, 5000.0);
  end;
end;

procedure TDesignFrame.IsolateSelected;

  function IsAncestorOfAnySelectedNode(const CandidateNode: TTreeNode): Boolean;
  var
    I: Integer;
    P: TTreeNode;
  begin
    Result := false;
    if CandidateNode = nil then Exit;
    for I := 0 to ControlsTree.SelectionCount - 1 do
    begin
      P := ControlsTree.Selections[I].Parent;
      while P <> nil do
      begin
        if P = CandidateNode then
          Exit(true);
        P := P.Parent;
      end;
    end;
  end;

var
  Selected: TComponentList;
  SelectedCount, ChangedCount: Integer;
  TreeNode: TTreeNode;
  C: TComponent;
  ShouldBeVisible: Boolean;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    ChangedCount := 0;
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         (not (C is TCastleViewport)) then
      begin
        ShouldBeVisible :=
          (Selected.IndexOf(C) <> -1) or
          IsAncestorOfAnySelectedNode(TreeNode) or
          IsComponentDescendantOfSelection(C, Selected);

        if C is TCastleTransform then
        begin
          if TCastleTransform(C).Exists <> ShouldBeVisible then
          begin
            TCastleTransform(C).Exists := ShouldBeVisible;
            Inc(ChangedCount);
          end;
        end else
        if C is TCastleUserInterface then
        begin
          if TCastleUserInterface(C).Exists <> ShouldBeVisible then
          begin
            TCastleUserInterface(C).Exists := ShouldBeVisible;
            Inc(ChangedCount);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if ChangedCount > 0 then
    begin
      ControlsTree.Invalidate;
      ModifiedOutsideObjectInspector(
        Format('Isolate %d selected component(s)', [SelectedCount]), ucHigh);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemIsolateSelectedClick(Sender: TObject);
begin
  IsolateSelected;
end;

procedure TDesignFrame.ShowAllHidden;
var
  TreeNode: TTreeNode;
  C: TComponent;
  RestoredCount: Integer;
begin
  RestoredCount := 0;
  TreeNode := ControlsTree.Items.GetFirstNode;
  while TreeNode <> nil do
  begin
    C := SelectedFromNode(TreeNode, false);
    if (C is TCastleTransform) and (not TCastleTransform(C).Exists) then
    begin
      TCastleTransform(C).Exists := true;
      Inc(RestoredCount);
    end else
    if (C is TCastleUserInterface) and (not TCastleUserInterface(C).Exists) then
    begin
      TCastleUserInterface(C).Exists := true;
      Inc(RestoredCount);
    end;
    TreeNode := TreeNode.GetNext;
  end;

  if RestoredCount > 0 then
  begin
    ControlsTree.Invalidate;
    ModifiedOutsideObjectInspector(
      Format('Show all hidden (%d component(s))', [RestoredCount]), ucHigh);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemShowAllHiddenClick(Sender: TObject);
begin
  ShowAllHidden;
end;

procedure TDesignFrame.GroupSelectedTransforms;
var
  Selected: TComponentList;
  SelectedCount, I, Count: Integer;
  Items: array of TCastleTransform;
  WorldPositions: array of TVector3;
  C: TComponent;
  T, TargetParent, NewGroup: TCastleTransform;
  GroupWorldCenter: TVector3;
begin
  if DesignOwner = nil then Exit;

  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;

    SetLength(Items, SelectedCount);
    SetLength(WorldPositions, SelectedCount);
    Count := 0;
    for I := 0 to SelectedCount - 1 do
    begin
      C := Selected[I];
      if (C is TCastleTransform) and Deletable(C) and
         (TCastleTransform(C).Parent <> nil) and
         (not IsComponentDescendantOfSelection(C, Selected)) then
      begin
        T := TCastleTransform(C);
        Items[Count] := T;
        if T.HasWorldTransform then
          WorldPositions[Count] := T.LocalToWorld(TVector3.Zero)
        else
          WorldPositions[Count] := T.Translation;
        Inc(Count);
      end;
    end;

    if Count = 0 then Exit;

    TargetParent := Items[0].Parent;
    GroupWorldCenter := TransformManipulate.SelectionWorkingCenter;

    NewGroup := TCastleTransform.Create(DesignOwner);
    NewGroup.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'Group');
    TargetParent.Add(NewGroup);

    if TargetParent.HasWorldTransform then
      NewGroup.Translation := TargetParent.WorldToLocal(GroupWorldCenter)
    else
      NewGroup.Translation := GroupWorldCenter;

    for I := 0 to Count - 1 do
    begin
      T := Items[I];
      if T.Parent <> nil then
        T.Parent.Remove(T);
      NewGroup.Add(T);
      if NewGroup.HasWorldTransform then
        T.Translation := NewGroup.WorldToLocal(WorldPositions[I])
      else
        T.Translation := WorldPositions[I] - NewGroup.Translation;
    end;

    UpdateDesign;
    SelectedComponent := NewGroup;
    ModifiedOutsideObjectInspector(
      Format('Group %d transform(s) into %s', [Count, NewGroup.Name]), ucHigh);
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemGroupSelectedClick(Sender: TObject);
begin
  GroupSelectedTransforms;
end;

procedure TDesignFrame.UngroupSelectedTransforms;
var
  Selected, UnpackedChildren: TComponentList;
  SelectedCount, I, J, UnpackedGroupCount: Integer;
  C: TComponent;
  GroupT, ParentT, ChildT: TCastleTransform;
  ChildrenToMove: array of TCastleTransform;
  ChildWorldPos, ChildWorldDir, ChildWorldUp: array of TVector3;
  ChildHasWorld: array of Boolean;
  ChildCount, InsertIdx: Integer;
begin
  if DesignOwner = nil then Exit;

  GetSelected(Selected, SelectedCount, false);
  if (Selected = nil) or (SelectedCount = 0) then
  begin
    FreeAndNil(Selected);
    Exit;
  end;

  UnpackedChildren := TComponentList.Create(false);
  try
    UnpackedGroupCount := 0;
    for I := 0 to SelectedCount - 1 do
    begin
      C := Selected[I];
      if (C is TCastleTransform) and Deletable(C) and
         (TCastleTransform(C).Parent <> nil) then
      begin
        GroupT := TCastleTransform(C);
        ParentT := GroupT.Parent;

        ChildCount := 0;
        SetLength(ChildrenToMove, GroupT.Count);
        SetLength(ChildWorldPos, GroupT.Count);
        SetLength(ChildWorldDir, GroupT.Count);
        SetLength(ChildWorldUp, GroupT.Count);
        SetLength(ChildHasWorld, GroupT.Count);

        for J := 0 to GroupT.Count - 1 do
          if Selectable(GroupT[J]) and (not (csSubComponent in GroupT[J].ComponentStyle)) and
             (not (GroupT[J] is TCastleToolTransform)) then
          begin
            ChildT := GroupT[J];
            ChildrenToMove[ChildCount] := ChildT;
            ChildHasWorld[ChildCount] := ChildT.HasWorldTransform;
            if ChildHasWorld[ChildCount] then
              ChildT.GetWorldView(ChildWorldPos[ChildCount], ChildWorldDir[ChildCount], ChildWorldUp[ChildCount])
            else
              ChildWorldPos[ChildCount] := GroupT.Translation + ChildT.Translation;
            Inc(ChildCount);
          end;

        if ChildCount = 0 then
          Continue;

        InsertIdx := ParentT.List.IndexOf(GroupT);
        for J := 0 to ChildCount - 1 do
        begin
          ChildT := ChildrenToMove[J];
          GroupT.Remove(ChildT);
          if InsertIdx >= 0 then
          begin
            ParentT.Insert(InsertIdx, ChildT);
            Inc(InsertIdx);
          end else
            ParentT.Add(ChildT);

          if ChildHasWorld[J] and ChildT.HasWorldTransform then
            ChildT.SetWorldView(ChildWorldPos[J], ChildWorldDir[J], ChildWorldUp[J])
          else
            ChildT.Translation := ChildWorldPos[J];

          UnpackedChildren.Add(ChildT);
        end;

        // If GroupT is a plain TCastleTransform container with no remaining children/behaviors, remove it
        if (GroupT.ClassType = TCastleTransform) and
           (GroupT.Count = 0) and
           (GroupT.BehaviorsCount = 0) and
           (GroupT.NonVisualComponentsCount = 0) then
          GroupT.Free;

        Inc(UnpackedGroupCount);
      end;
    end;

    if UnpackedGroupCount > 0 then
    begin
      UpdateDesign;
      SetSelected(UnpackedChildren);
      ModifiedOutsideObjectInspector(
        Format('Ungroup %d transform group(s)', [UnpackedGroupCount]), ucHigh);
    end;
  finally
    FreeAndNil(UnpackedChildren);
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemUngroupSelectedClick(Sender: TObject);
begin
  UngroupSelectedTransforms;
end;

procedure TDesignFrame.SaveCameraBookmark(const Slot: Integer);
var
  V: TCastleViewport;
begin
  if (Slot < 0) or (Slot > 9) then Exit;
  V := CurrentViewport;
  if (V = nil) or (V.InternalCamera = nil) then Exit;

  V.InternalCamera.GetWorldView(
    FCameraBookmarks[Slot].Pos,
    FCameraBookmarks[Slot].Dir,
    FCameraBookmarks[Slot].Up);
  FCameraBookmarks[Slot].Valid := true;
end;

procedure TDesignFrame.RecallCameraBookmark(const Slot: Integer);
var
  V: TCastleViewport;
begin
  if (Slot < 0) or (Slot > 9) then Exit;
  if not FCameraBookmarks[Slot].Valid then Exit;
  V := CurrentViewport;
  if (V = nil) or (V.InternalCamera = nil) then Exit;

  V.InternalCamera.AnimateTo(
    FCameraBookmarks[Slot].Pos,
    FCameraBookmarks[Slot].Dir,
    FCameraBookmarks[Slot].Up,
    CameraTransitionTime);
end;

procedure TDesignFrame.SelectAllOfSameClass;
var
  Sel, C: TComponent;
  TargetClass: TClass;
  TreeNode: TTreeNode;
  MatchingNodes: TList;
begin
  Sel := SelectedComponent;
  if Sel = nil then Exit;
  TargetClass := Sel.ClassType;

  MatchingNodes := TList.Create;
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C.ClassType = TargetClass) then
        MatchingNodes.Add(TreeNode);
      TreeNode := TreeNode.GetNext;
    end;
    if MatchingNodes.Count > 0 then
      ControlsTree.Select(MatchingNodes);
  finally
    FreeAndNil(MatchingNodes);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectSameClassClick(Sender: TObject);
begin
  SelectAllOfSameClass;
end;

procedure TDesignFrame.ExpandSelectedSubtree;
var
  I: Integer;
begin
  ControlsTree.Items.BeginUpdate;
  try
    if ControlsTree.SelectionCount > 0 then
    begin
      for I := 0 to ControlsTree.SelectionCount - 1 do
        ControlsTree.Selections[I].Expand(true);
    end else
      ControlsTree.FullExpand;
  finally
    ControlsTree.Items.EndUpdate;
  end;
end;

procedure TDesignFrame.CollapseSelectedSubtree;
var
  I: Integer;
begin
  ControlsTree.Items.BeginUpdate;
  try
    if ControlsTree.SelectionCount > 0 then
    begin
      for I := 0 to ControlsTree.SelectionCount - 1 do
        ControlsTree.Selections[I].Collapse(true);
    end else
      ControlsTree.FullCollapse;
  finally
    ControlsTree.Items.EndUpdate;
  end;
end;

procedure TDesignFrame.MenuTreeViewItemExpandAllClick(Sender: TObject);
begin
  ExpandSelectedSubtree;
end;

procedure TDesignFrame.MenuTreeViewItemCollapseAllClick(Sender: TObject);
begin
  CollapseSelectedSubtree;
end;

procedure TDesignFrame.ResetSelectedPropertyToDefault;
var
  ActiveInspector: TOIPropertyGrid;
  Row: TOIPropertyGridRow;
  DefaultVal: String;
begin
  ActiveInspector := GetInspectorForActiveTab;
  if ActiveInspector = nil then Exit;
  Row := ActiveInspector.GetActiveRow;
  if (Row = nil) or (Row.Editor = nil) then Exit;

  DefaultVal := Row.Editor.GetDefaultValue;
  if (DefaultVal <> '') and (DefaultVal <> Row.Editor.GetVisualValue) then
    Row.Editor.SetValue(DefaultVal)
  else
    Row.Editor.Revert;

  ModifiedOutsideObjectInspector('Reset property ' + Row.Name + ' to default', ucHigh);
end;

procedure TDesignFrame.ButtonResetPropertyClick(Sender: TObject);
begin
  ResetSelectedPropertyToDefault;
end;

procedure TDesignFrame.ViewportSnapToCursor(const SnapToVertex: Boolean;
  const AlignToNormal: Boolean);
var
  V: TCastleViewport;
  RayOrigin, RayDirection: TVector3;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0) then
    Exit;
  V := CurrentViewport;
  if (V = nil) or (CastleControl = nil) or (CastleControl.Container = nil) then
    Exit;

  V.PositionToRay(CastleControl.Container.MousePosition, true, RayOrigin, RayDirection);
  TransformManipulate.SnapSelectedToRay(RayOrigin, RayDirection, SnapToVertex, AlignToNormal);
end;

function TDesignFrame.IsComponentLocked(const C: TComponent): Boolean;
var
  Node: TTreeNode;
begin
  Result := false;
  if (C = nil) or (FLockedComponents = nil) or (FLockedComponents.Count = 0) then
    Exit;
  if FLockedComponents.IndexOf(C) <> -1 then
    Exit(true);
  if (TreeNodeMap <> nil) and TreeNodeMap.TryGetValue(C, Node) then
  begin
    Node := Node.Parent;
    while Node <> nil do
    begin
      if (Node.Data <> nil) and (FLockedComponents.IndexOf(TComponent(Node.Data)) <> -1) then
        Exit(true);
      Node := Node.Parent;
    end;
  end;
end;

procedure TDesignFrame.ToggleSelectedLock;
var
  I: Integer;
  C: TComponent;
  FirstFound, LockTarget: Boolean;
  ToggledCount: Integer;
begin
  if (ControlsTree.SelectionCount = 0) or (FLockedComponents = nil) then
    Exit;

  FirstFound := false;
  LockTarget := true;
  ToggledCount := 0;

  for I := 0 to ControlsTree.SelectionCount - 1 do
  begin
    C := SelectedFromNode(ControlsTree.Selections[I]);
    if (C <> nil) and (C <> DesignRoot) then
    begin
      if not FirstFound then
      begin
        LockTarget := FLockedComponents.IndexOf(C) = -1;
        FirstFound := true;
      end;
      if LockTarget then
      begin
        if FLockedComponents.IndexOf(C) = -1 then
          FLockedComponents.Add(C);
      end else
        FLockedComponents.Remove(C);
      Inc(ToggledCount);
    end;
  end;

  if ToggledCount > 0 then
  begin
    ControlsTree.Invalidate;
    UpdateSelectedControl;
  end;
end;

procedure TDesignFrame.UnlockAll;
begin
  if (FLockedComponents <> nil) and (FLockedComponents.Count > 0) then
  begin
    FLockedComponents.Clear;
    ControlsTree.Invalidate;
    UpdateSelectedControl;
  end;
end;

procedure TDesignFrame.MenuTreeViewItemToggleLockClick(Sender: TObject);
begin
  ToggleSelectedLock;
end;

procedure TDesignFrame.MenuTreeViewItemUnlockAllClick(Sender: TObject);
begin
  UnlockAll;
end;

procedure TDesignFrame.ArrayDuplicateSelected(const Count: Integer;
  const StepOffset: TVector3; const StepYawDeg: Single);
var
  SelectedList, CreatedTransforms: TComponentList;
  SelectedCount, I, StepIdx, SourceCount, InsertIdx: Integer;
  SourceItems: array of TCastleTransform;
  Sel: TComponent;
  T, ParentComp, NewT: TCastleTransform;
  CompStr: String;
  YawRad: Single;
begin
  if (Count <= 0) or (DesignOwner = nil) then Exit;

  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList = nil) or (SelectedCount = 0) then Exit;

    SetLength(SourceItems, SelectedCount);
    SourceCount := 0;
    for I := 0 to SelectedCount - 1 do
    begin
      Sel := SelectedList[I];
      if (Sel is TCastleTransform) and Deletable(Sel) and
         (TCastleTransform(Sel).Parent <> nil) and
         (not IsComponentDescendantOfSelection(Sel, SelectedList)) then
      begin
        SourceItems[SourceCount] := TCastleTransform(Sel);
        Inc(SourceCount);
      end;
    end;

    if SourceCount = 0 then Exit;

    CreatedTransforms := TComponentList.Create(false);
    try
      for StepIdx := 1 to Count do
      begin
        YawRad := DegToRad(StepYawDeg * StepIdx);
        for I := 0 to SourceCount - 1 do
        begin
          T := SourceItems[I];
          ParentComp := T.Parent;
          CompStr := ComponentToString(T);
          NewT := StringToComponent(CompStr, DesignOwner) as TCastleTransform;
          InsertIdx := ParentComp.List.IndexOf(T);
          if InsertIdx >= 0 then
            ParentComp.Insert(InsertIdx + 1, NewT)
          else
            ParentComp.Add(NewT);

          NewT.Translation := T.Translation + StepOffset * StepIdx;
          if Abs(YawRad) > 1e-6 then
            NewT.Rotation := (QuatFromAxisAngle(Vector3(0, 1, 0), YawRad, true) *
              QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle;

          CreatedTransforms.Add(NewT);
        end;
      end;

      if CreatedTransforms.Count > 0 then
      begin
        UpdateDesign;
        SetSelected(CreatedTransforms);
        ModifiedOutsideObjectInspector(
          Format('Array duplicate (%d copies)', [Count]), ucHigh);
      end;
    finally
      FreeAndNil(CreatedTransforms);
    end;
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.ShowArrayDuplicateDialog;
var
  Dialog: TForm;
  LblCount, LblOffsetX, LblOffsetY, LblOffsetZ, LblYaw: TLabel;
  SpinCount: TSpinEdit;
  SpinOffsetX, SpinOffsetY, SpinOffsetZ, SpinYaw: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  T: TCastleTransform;
  BBox: TBox3D;
  DefaultStepX: Single;
begin
  T := CurrentTransform;
  if (T = nil) and ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
    Exit;

  DefaultStepX := 2.0;
  if T <> nil then
  begin
    BBox := T.WorldBoundingBox;
    if (not BBox.IsEmpty) and (BBox.SizeX > 0.01) then
      DefaultStepX := BBox.SizeX;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Array Duplicate (Ctrl+Shift+D)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 340;
    Dialog.Height := 260;
    Dialog.BorderStyle := bsDialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Caption := 'Number of Copies:';
    LblCount.Left := 16;
    LblCount.Top := 18;
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.MinValue := 1;
    SpinCount.MaxValue := 500;
    SpinCount.Value := 5;
    SpinCount.Left := 180;
    SpinCount.Top := 14;
    SpinCount.Width := 130;
    SpinCount.Parent := Dialog;

    LblOffsetX := TLabel.Create(Dialog);
    LblOffsetX.Caption := 'Step Offset X:';
    LblOffsetX.Left := 16;
    LblOffsetX.Top := 54;
    LblOffsetX.Parent := Dialog;

    SpinOffsetX := TFloatSpinEdit.Create(Dialog);
    SpinOffsetX.DecimalPlaces := 2;
    SpinOffsetX.Increment := 0.5;
    SpinOffsetX.MinValue := -10000;
    SpinOffsetX.MaxValue := 10000;
    SpinOffsetX.Value := DefaultStepX;
    SpinOffsetX.Left := 180;
    SpinOffsetX.Top := 50;
    SpinOffsetX.Width := 130;
    SpinOffsetX.Parent := Dialog;

    LblOffsetY := TLabel.Create(Dialog);
    LblOffsetY.Caption := 'Step Offset Y:';
    LblOffsetY.Left := 16;
    LblOffsetY.Top := 90;
    LblOffsetY.Parent := Dialog;

    SpinOffsetY := TFloatSpinEdit.Create(Dialog);
    SpinOffsetY.DecimalPlaces := 2;
    SpinOffsetY.Increment := 0.5;
    SpinOffsetY.MinValue := -10000;
    SpinOffsetY.MaxValue := 10000;
    SpinOffsetY.Value := 0;
    SpinOffsetY.Left := 180;
    SpinOffsetY.Top := 86;
    SpinOffsetY.Width := 130;
    SpinOffsetY.Parent := Dialog;

    LblOffsetZ := TLabel.Create(Dialog);
    LblOffsetZ.Caption := 'Step Offset Z:';
    LblOffsetZ.Left := 16;
    LblOffsetZ.Top := 126;
    LblOffsetZ.Parent := Dialog;

    SpinOffsetZ := TFloatSpinEdit.Create(Dialog);
    SpinOffsetZ.DecimalPlaces := 2;
    SpinOffsetZ.Increment := 0.5;
    SpinOffsetZ.MinValue := -10000;
    SpinOffsetZ.MaxValue := 10000;
    SpinOffsetZ.Value := 0;
    SpinOffsetZ.Left := 180;
    SpinOffsetZ.Top := 122;
    SpinOffsetZ.Width := 130;
    SpinOffsetZ.Parent := Dialog;

    LblYaw := TLabel.Create(Dialog);
    LblYaw.Caption := 'Step Yaw Rotation (deg):';
    LblYaw.Left := 16;
    LblYaw.Top := 162;
    LblYaw.Parent := Dialog;

    SpinYaw := TFloatSpinEdit.Create(Dialog);
    SpinYaw.DecimalPlaces := 1;
    SpinYaw.Increment := 15.0;
    SpinYaw.MinValue := -360;
    SpinYaw.MaxValue := 360;
    SpinYaw.Value := 0;
    SpinYaw.Left := 180;
    SpinYaw.Top := 158;
    SpinYaw.Width := 130;
    SpinYaw.Parent := Dialog;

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
    BtnOk.Caption := 'Duplicate Array';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ArrayDuplicateSelected(
        SpinCount.Value,
        Vector3(SpinOffsetX.Value, SpinOffsetY.Value, SpinOffsetZ.Value),
        SpinYaw.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonArrayDuplicateClick(Sender: TObject);
begin
  ShowArrayDuplicateDialog;
end;

procedure TDesignFrame.MenuTreeViewItemArrayDuplicateClick(Sender: TObject);
begin
  ShowArrayDuplicateDialog;
end;

procedure TDesignFrame.RadialDuplicateSelected(const Count: Integer;
  const Radius, TotalAngleDeg: Single; const OrientToCenter: Boolean);
var
  SelectedList, SourceTransforms, NewSelection: TComponentList;
  SelectedCount, I, CopyIdx, InsertIdx: Integer;
  Src, ParentT, NewComp: TCastleTransform;
  CompStr: String;
  AngleStepDeg, AngleRad: Single;
  CircleCenter: TVector3;
begin
  if (Count <= 0) or (DesignOwner = nil) then Exit;

  SourceTransforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] is TCastleTransform) and
             Deletable(SelectedList[I]) and
             (TCastleTransform(SelectedList[I]).Parent <> nil) and
             (not IsComponentDescendantOfSelection(SelectedList[I], SelectedList)) then
            SourceTransforms.Add(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;

    if (SourceTransforms.Count = 0) and (CurrentTransform <> nil) and
       Deletable(CurrentTransform) and (CurrentTransform.Parent <> nil) then
      SourceTransforms.Add(CurrentTransform);

    if SourceTransforms.Count = 0 then
    begin
      ErrorBox('Select at least one TCastleTransform (that is not the root or a subcomponent) to radial-duplicate.');
      Exit;
    end;

    if SameValue(Abs(TotalAngleDeg), 360.0, 0.01) then
      AngleStepDeg := TotalAngleDeg / (Count + 1)
    else
      AngleStepDeg := TotalAngleDeg / Count;

    for I := 0 to SourceTransforms.Count - 1 do
    begin
      Src := TCastleTransform(SourceTransforms[I]);
      ParentT := Src.Parent;
      CompStr := ComponentToString(Src);
      InsertIdx := ParentT.List.IndexOf(Src);
      CircleCenter := Src.Translation - Vector3(0, 0, Radius);

      for CopyIdx := 1 to Count do
      begin
        AngleRad := DegToRad(AngleStepDeg * CopyIdx);
        NewComp := StringToComponent(CompStr, DesignOwner) as TCastleTransform;
        if not SameValue(Radius, 0.0, SingleEpsilon) then
          NewComp.Translation := CircleCenter + Vector3(Sin(AngleRad) * Radius, 0, Cos(AngleRad) * Radius)
        else
          NewComp.Translation := RotatePointAroundAxisRad(AngleRad, Src.Translation, Vector3(0, 1, 0));

        if OrientToCenter then
          NewComp.Rotation := (QuatFromAxisAngle(Src.Rotation) *
            QuatFromAxisAngle(Vector4(0, 1, 0, AngleRad))).ToAxisAngle;

        if InsertIdx >= 0 then
        begin
          Inc(InsertIdx);
          ParentT.Insert(InsertIdx, NewComp);
        end else
          ParentT.Add(NewComp);

        NewSelection.Add(NewComp);
      end;
    end;

    if NewSelection.Count > 0 then
    begin
      UpdateDesign;
      SetSelected(NewSelection);
      ModifiedOutsideObjectInspector(
        Format('Radial duplicate (%d copies, R=%.2f, %.1f deg)',
          [Count, Radius, TotalAngleDeg]), ucHigh);
    end;
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(SourceTransforms);
  end;
end;

procedure TDesignFrame.ShowRadialDuplicateDialog;
var
  Dialog: TForm;
  LblCount, LblRadius, LblAngle: TLabel;
  SpinCount: TSpinEdit;
  SpinRadius, SpinAngle: TFloatSpinEdit;
  CheckOrient: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and
     ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one TCastleTransform component before opening Radial Duplicate.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Radial / Circular Duplicate (Ctrl+Alt+D)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 360;
    Dialog.Height := 215;
    Dialog.BorderStyle := bsDialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Caption := 'Number of Copies:';
    LblCount.Left := 16;
    LblCount.Top := 18;
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.MinValue := 1;
    SpinCount.MaxValue := 360;
    SpinCount.Value := 7;
    SpinCount.Left := 190;
    SpinCount.Top := 14;
    SpinCount.Width := 140;
    SpinCount.Parent := Dialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Circle Radius (XZ):';
    LblRadius.Left := 16;
    LblRadius.Top := 54;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := -10000;
    SpinRadius.MaxValue := 10000;
    SpinRadius.Value := 5.0;
    SpinRadius.Left := 190;
    SpinRadius.Top := 50;
    SpinRadius.Width := 140;
    SpinRadius.Parent := Dialog;

    LblAngle := TLabel.Create(Dialog);
    LblAngle.Caption := 'Total Arc Angle (deg):';
    LblAngle.Left := 16;
    LblAngle.Top := 90;
    LblAngle.Parent := Dialog;

    SpinAngle := TFloatSpinEdit.Create(Dialog);
    SpinAngle.DecimalPlaces := 1;
    SpinAngle.Increment := 15.0;
    SpinAngle.MinValue := -360;
    SpinAngle.MaxValue := 360;
    SpinAngle.Value := 360.0;
    SpinAngle.Left := 190;
    SpinAngle.Top := 86;
    SpinAngle.Width := 140;
    SpinAngle.Parent := Dialog;

    CheckOrient := TCheckBox.Create(Dialog);
    CheckOrient.Caption := 'Rotate copies along circle arc (+Y yaw)';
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
    BtnOk.Caption := 'Radial Duplicate';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      RadialDuplicateSelected(
        SpinCount.Value,
        SpinRadius.Value,
        SpinAngle.Value,
        CheckOrient.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonRadialDuplicateClick(Sender: TObject);
begin
  ShowRadialDuplicateDialog;
end;

procedure TDesignFrame.MenuTreeViewItemRadialDuplicateClick(Sender: TObject);
begin
  ShowRadialDuplicateDialog;
end;

procedure TDesignFrame.ReplaceSelectedComponents(const NewClass: TComponentClass;
  const ComponentOnCreate: TNotifyEvent);
var
  SelectedList, RestoredSelection: TComponentList;
  SelectedCount, I: Integer;
  C, NewDesignOwner, NewDesignRoot, TempOwner, TempRoot, ReplacedComp: TComponent;
  NamesToReplace: TStringList;
  Serialized: String;
  LoadInfo: TInternalComponentLoadInfo;
begin
  if (NewClass = nil) or (DesignRoot = nil) or (DesignOwner = nil) then Exit;

  NamesToReplace := TStringList.Create;
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
        begin
          C := SelectedList[I];
          if (C = nil) or (csSubComponent in C.ComponentStyle) or (C.Name = '') or
             (C.ClassType = NewClass) then
            Continue;
          if (NewClass.InheritsFrom(TCastleTransform) and (C is TCastleTransform)) or
             (NewClass.InheritsFrom(TCastleUserInterface) and (C is TCastleUserInterface)) or
             (NewClass.InheritsFrom(TCastleBehavior) and (C is TCastleBehavior)) or
             ((not NewClass.InheritsFrom(TCastleTransform)) and
              (not NewClass.InheritsFrom(TCastleUserInterface)) and
              (not NewClass.InheritsFrom(TCastleBehavior)) and
              (not (C is TCastleTransform)) and
              (not (C is TCastleUserInterface)) and
              (not (C is TCastleBehavior))) then
            NamesToReplace.Add(C.Name);
        end;
    finally
      FreeAndNil(SelectedList);
    end;

    if NamesToReplace.Count = 0 then
    begin
      ErrorBox(Format('No selected components can be replaced with %s (either none selected, or already of class %s).',
        [NewClass.ClassName, NewClass.ClassName]));
      Exit;
    end;

    Serialized := ComponentToString(DesignRoot);
    for I := 0 to NamesToReplace.Count - 1 do
    begin
      LoadInfo := TInternalComponentLoadInfo.Create;
      try
        LoadInfo.ChangeClassName := NamesToReplace[I];
        LoadInfo.ChangeClassClass := NewClass;
        if I < NamesToReplace.Count - 1 then
        begin
          TempOwner := TComponent.Create(nil);
          try
            TempRoot := InternalStringToComponent(Serialized, TempOwner, LoadInfo);
            if Assigned(ComponentOnCreate) then
            begin
              ReplacedComp := TempOwner.FindComponent(NamesToReplace[I]);
              if ReplacedComp <> nil then
                ComponentOnCreate(ReplacedComp);
            end;
            Serialized := ComponentToString(TempRoot);
          finally
            FreeAndNil(TempOwner);
          end;
        end else
        begin
          LoadInfo.PreserveDataAcrossUndo := DesignOwner;
          NewDesignOwner := TComponent.Create(Self);
          NewDesignRoot := InternalStringToComponent(Serialized, NewDesignOwner, LoadInfo);
          if Assigned(ComponentOnCreate) then
          begin
            ReplacedComp := NewDesignOwner.FindComponent(NamesToReplace[I]);
            if ReplacedComp <> nil then
              ComponentOnCreate(ReplacedComp);
          end;
          OpenDesign(NewDesignRoot, NewDesignOwner, FDesignUrl);
        end;
      finally
        FreeAndNil(LoadInfo);
      end;
    end;

    RestoredSelection := TComponentList.Create(false);
    try
      for I := 0 to NamesToReplace.Count - 1 do
      begin
        ReplacedComp := DesignOwner.FindComponent(NamesToReplace[I]);
        if ReplacedComp <> nil then
          RestoredSelection.Add(ReplacedComp);
      end;
      if RestoredSelection.Count > 0 then
        SetSelected(RestoredSelection);
    finally
      FreeAndNil(RestoredSelection);
    end;

    ModifiedOutsideObjectInspector(
      Format('Replace %d component(s) with %s', [NamesToReplace.Count, NewClass.ClassName]), ucHigh);
  finally
    FreeAndNil(NamesToReplace);
  end;
end;

procedure TDesignFrame.ShowReplaceComponentPalette;
var
  Dialog: TForm;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  R: TRegisteredComponent;
begin
  if ControlsTree.SelectionCount = 0 then
  begin
    ErrorBox('Select one or more components first before using Replace Selected With (Ctrl+Shift+R).');
    Exit;
  end;

  FQuickAddReplaceMode := true;
  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Replace Selected Component(s) With... (Ctrl+Shift+R)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 520;
    Dialog.Height := 420;
    Dialog.BorderStyle := bsSizeToolWin;

    FQuickAddEdit := TEdit.Create(Dialog);
    FQuickAddEdit.Align := alTop;
    FQuickAddEdit.BorderSpacing.Around := 8;
    FQuickAddEdit.TextHint := 'Search replacement component class (preserves transform, children & common properties)...';
    FQuickAddEdit.OnChange := @QuickAddEditChange;
    FQuickAddEdit.OnKeyDown := @QuickAddEditKeyDown;
    FQuickAddEdit.Parent := Dialog;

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
    BtnOk.Caption := 'Replace Selected';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    FQuickAddList := TListBox.Create(Dialog);
    FQuickAddList.Align := alClient;
    FQuickAddList.BorderSpacing.Left := 8;
    FQuickAddList.BorderSpacing.Right := 8;
    FQuickAddList.OnDblClick := @QuickAddListDblClick;
    FQuickAddList.Parent := Dialog;

    PopulateQuickAddList('');

    if (Dialog.ShowModal = mrOk) and
       (FQuickAddList.ItemIndex >= 0) and
       (FQuickAddList.Items.Objects[FQuickAddList.ItemIndex] is TRegisteredComponent) then
    begin
      R := TRegisteredComponent(FQuickAddList.Items.Objects[FQuickAddList.ItemIndex]);
      ReplaceSelectedComponents(R.ComponentClass, R.OnCreate);
    end;
  finally
    FQuickAddReplaceMode := false;
    FQuickAddEdit := nil;
    FQuickAddList := nil;
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemReplaceSelectedClick(Sender: TObject);
begin
  ShowReplaceComponentPalette;
end;

procedure TDesignFrame.ButtonAxisViewClick(Sender: TObject);
var
  Opposite: Boolean;
begin
  if not (Sender is TComponent) then Exit;
  Opposite := ssCtrl in GetKeyShiftState;
  case TComponent(Sender).Tag of
    0: if Opposite then
         ViewportViewAxis(Vector3(0, 1, 0), Vector3(0, 0, 1))
       else
         ViewportViewAxis(Vector3(0, -1, 0), Vector3(0, 0, -1));
    1: if Opposite then
         ViewportViewAxis(Vector3(0, 0, 1), Vector3(0, 1, 0))
       else
         ViewportViewAxis(Vector3(0, 0, -1), Vector3(0, 1, 0));
    2: if Opposite then
         ViewportViewAxis(Vector3(1, 0, 0), Vector3(0, 1, 0))
       else
         ViewportViewAxis(Vector3(-1, 0, 0), Vector3(0, 1, 0));
  end;
end;

procedure TDesignFrame.ViewportMeasureToCursor;
var
  V: TCastleViewport;
  RayOrigin, RayDirection, HitPoint, WorldDelta: TVector3;
  Dist: Single;
begin
  V := CurrentViewport;
  if (V = nil) or (CastleControl = nil) or (CastleControl.Container = nil) or
     (TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0) then
    Exit;

  V.PositionToRay(CastleControl.Container.MousePosition, true, RayOrigin, RayDirection);
  Dist := TransformManipulate.MeasureRayDistanceFromSelected(
    RayOrigin, RayDirection, HitPoint, WorldDelta);
  if Dist >= 0 then
  begin
    FMeasureActive := true;
    FMeasureStartWorld := TransformManipulate.SelectionWorkingCenter;
    FMeasureEndWorld := HitPoint;
    FMeasureDistance := Dist;
    FMeasureDelta := WorldDelta;
    FShowStatisticsToolbar := true;
    if ButtonShowStats <> nil then
      ButtonShowStats.Down := true;
  end;
end;

procedure TDesignFrame.ClearViewportMeasurement;
begin
  FMeasureActive := false;
end;

procedure TDesignFrame.GridDuplicateSelected(const CountX, CountY, CountZ: Integer;
  const Spacing: TVector3);
var
  SelectedList, SourceTransforms, NewSelection: TComponentList;
  SelectedCount, I, IX, IY, IZ, InsertIdx, TotalCopies: Integer;
  Src, ParentT, NewComp: TCastleTransform;
  CompStr: String;
  CellOffset: TVector3;
begin
  if (CountX < 1) or (CountY < 1) or (CountZ < 1) or (DesignOwner = nil) then Exit;
  if (CountX = 1) and (CountY = 1) and (CountZ = 1) then Exit;

  SourceTransforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] is TCastleTransform) and
             Deletable(SelectedList[I]) and
             (TCastleTransform(SelectedList[I]).Parent <> nil) and
             (not IsComponentDescendantOfSelection(SelectedList[I], SelectedList)) then
            SourceTransforms.Add(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;

    if (SourceTransforms.Count = 0) and (CurrentTransform <> nil) and
       Deletable(CurrentTransform) and (CurrentTransform.Parent <> nil) then
      SourceTransforms.Add(CurrentTransform);

    if SourceTransforms.Count = 0 then
    begin
      ErrorBox('Select at least one TCastleTransform (that is not the root or a subcomponent) to grid-duplicate.');
      Exit;
    end;

    TotalCopies := 0;
    for I := 0 to SourceTransforms.Count - 1 do
    begin
      Src := TCastleTransform(SourceTransforms[I]);
      ParentT := Src.Parent;
      CompStr := ComponentToString(Src);
      InsertIdx := ParentT.List.IndexOf(Src);

      for IX := 0 to CountX - 1 do
        for IY := 0 to CountY - 1 do
          for IZ := 0 to CountZ - 1 do
          begin
            if (IX = 0) and (IY = 0) and (IZ = 0) then
              Continue; // original already occupies (0,0,0)

            CellOffset := Vector3(
              IX * Spacing.X,
              IY * Spacing.Y,
              IZ * Spacing.Z);

            NewComp := StringToComponent(CompStr, DesignOwner) as TCastleTransform;
            NewComp.Translation := Src.Translation + CellOffset;

            if InsertIdx >= 0 then
            begin
              Inc(InsertIdx);
              ParentT.Insert(InsertIdx, NewComp);
            end else
              ParentT.Add(NewComp);

            NewSelection.Add(NewComp);
            Inc(TotalCopies);
          end;
    end;

    if NewSelection.Count > 0 then
    begin
      UpdateDesign;
      SetSelected(NewSelection);
      ModifiedOutsideObjectInspector(
        Format('Grid duplicate (%dx%dx%d, %d new copies)',
          [CountX, CountY, CountZ, TotalCopies]), ucHigh);
    end;
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(SourceTransforms);
  end;
end;

procedure TDesignFrame.ShowGridDuplicateDialog;
var
  Dialog: TForm;
  LblCountX, LblCountY, LblCountZ, LblSpacingX, LblSpacingY, LblSpacingZ: TLabel;
  SpinCountX, SpinCountY, SpinCountZ: TSpinEdit;
  SpinSpacingX, SpinSpacingY, SpinSpacingZ: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  T: TCastleTransform;
  BBox: TBox3D;
  DefStepX, DefStepY, DefStepZ: Single;
begin
  T := CurrentTransform;
  if (T = nil) and ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one TCastleTransform component before opening Grid Duplicate.');
    Exit;
  end;

  DefStepX := 2.0;
  DefStepY := 2.0;
  DefStepZ := 2.0;
  if T <> nil then
  begin
    BBox := T.WorldBoundingBox;
    if not BBox.IsEmpty then
    begin
      if BBox.SizeX > 0.01 then DefStepX := BBox.SizeX;
      if BBox.SizeY > 0.01 then DefStepY := BBox.SizeY;
      if BBox.SizeZ > 0.01 then DefStepZ := BBox.SizeZ;
    end;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := '2D / 3D Grid Duplicate (Ctrl+Alt+G)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 360;
    Dialog.Height := 300;
    Dialog.BorderStyle := bsDialog;

    LblCountX := TLabel.Create(Dialog);
    LblCountX.Caption := 'Columns X (Count X):';
    LblCountX.Left := 16;
    LblCountX.Top := 18;
    LblCountX.Parent := Dialog;

    SpinCountX := TSpinEdit.Create(Dialog);
    SpinCountX.MinValue := 1;
    SpinCountX.MaxValue := 50;
    SpinCountX.Value := 3;
    SpinCountX.Left := 190;
    SpinCountX.Top := 14;
    SpinCountX.Width := 140;
    SpinCountX.Parent := Dialog;

    LblCountY := TLabel.Create(Dialog);
    LblCountY.Caption := 'Layers Y (Count Y):';
    LblCountY.Left := 16;
    LblCountY.Top := 54;
    LblCountY.Parent := Dialog;

    SpinCountY := TSpinEdit.Create(Dialog);
    SpinCountY.MinValue := 1;
    SpinCountY.MaxValue := 50;
    SpinCountY.Value := 1;
    SpinCountY.Left := 190;
    SpinCountY.Top := 50;
    SpinCountY.Width := 140;
    SpinCountY.Parent := Dialog;

    LblCountZ := TLabel.Create(Dialog);
    LblCountZ.Caption := 'Rows Z (Count Z):';
    LblCountZ.Left := 16;
    LblCountZ.Top := 90;
    LblCountZ.Parent := Dialog;

    SpinCountZ := TSpinEdit.Create(Dialog);
    SpinCountZ.MinValue := 1;
    SpinCountZ.MaxValue := 50;
    SpinCountZ.Value := 3;
    SpinCountZ.Left := 190;
    SpinCountZ.Top := 86;
    SpinCountZ.Width := 140;
    SpinCountZ.Parent := Dialog;

    LblSpacingX := TLabel.Create(Dialog);
    LblSpacingX.Caption := 'Cell Spacing X:';
    LblSpacingX.Left := 16;
    LblSpacingX.Top := 126;
    LblSpacingX.Parent := Dialog;

    SpinSpacingX := TFloatSpinEdit.Create(Dialog);
    SpinSpacingX.DecimalPlaces := 2;
    SpinSpacingX.Increment := 0.5;
    SpinSpacingX.MinValue := -10000;
    SpinSpacingX.MaxValue := 10000;
    SpinSpacingX.Value := DefStepX;
    SpinSpacingX.Left := 190;
    SpinSpacingX.Top := 122;
    SpinSpacingX.Width := 140;
    SpinSpacingX.Parent := Dialog;

    LblSpacingY := TLabel.Create(Dialog);
    LblSpacingY.Caption := 'Cell Spacing Y:';
    LblSpacingY.Left := 16;
    LblSpacingY.Top := 162;
    LblSpacingY.Parent := Dialog;

    SpinSpacingY := TFloatSpinEdit.Create(Dialog);
    SpinSpacingY.DecimalPlaces := 2;
    SpinSpacingY.Increment := 0.5;
    SpinSpacingY.MinValue := -10000;
    SpinSpacingY.MaxValue := 10000;
    SpinSpacingY.Value := DefStepY;
    SpinSpacingY.Left := 190;
    SpinSpacingY.Top := 158;
    SpinSpacingY.Width := 140;
    SpinSpacingY.Parent := Dialog;

    LblSpacingZ := TLabel.Create(Dialog);
    LblSpacingZ.Caption := 'Cell Spacing Z:';
    LblSpacingZ.Left := 16;
    LblSpacingZ.Top := 198;
    LblSpacingZ.Parent := Dialog;

    SpinSpacingZ := TFloatSpinEdit.Create(Dialog);
    SpinSpacingZ.DecimalPlaces := 2;
    SpinSpacingZ.Increment := 0.5;
    SpinSpacingZ.MinValue := -10000;
    SpinSpacingZ.MaxValue := 10000;
    SpinSpacingZ.Value := DefStepZ;
    SpinSpacingZ.Left := 190;
    SpinSpacingZ.Top := 194;
    SpinSpacingZ.Width := 140;
    SpinSpacingZ.Parent := Dialog;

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
    BtnOk.Caption := 'Grid Duplicate';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      GridDuplicateSelected(
        SpinCountX.Value, SpinCountY.Value, SpinCountZ.Value,
        Vector3(SpinSpacingX.Value, SpinSpacingY.Value, SpinSpacingZ.Value));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonGridDuplicateClick(Sender: TObject);
begin
  ShowGridDuplicateDialog;
end;

procedure TDesignFrame.MenuTreeViewItemGridDuplicateClick(Sender: TObject);
begin
  ShowGridDuplicateDialog;
end;

procedure TDesignFrame.InvertSelection;
var
  SelectedList, NewSelection: TComponentList;
  SelectedCount: Integer;
  TreeNode, ScopeParent: TTreeNode;
  C: TComponent;
begin
  GetSelected(SelectedList, SelectedCount, false);
  NewSelection := TComponentList.Create(false);
  try
    ScopeParent := nil;
    if ControlsTree.SelectionCount > 0 then
      ScopeParent := ControlsTree.Selections[0].Parent;

    if ScopeParent <> nil then
    begin
      TreeNode := ScopeParent.GetFirstChild;
      while TreeNode <> nil do
      begin
        C := SelectedFromNode(TreeNode, false);
        if (C <> nil) and (C <> DesignRoot) and
           ((SelectedList = nil) or (SelectedList.IndexOf(C) = -1)) then
          NewSelection.Add(C);
        TreeNode := TreeNode.GetNextSibling;
      end;
    end else
    begin
      TreeNode := ControlsTree.Items.GetFirstNode;
      while TreeNode <> nil do
      begin
        C := SelectedFromNode(TreeNode, false);
        if (C <> nil) and (C <> DesignRoot) and
           ((SelectedList = nil) or (SelectedList.IndexOf(C) = -1)) then
          NewSelection.Add(C);
        TreeNode := TreeNode.GetNext;
      end;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemInvertSelectionClick(Sender: TObject);
begin
  InvertSelection;
end;

procedure TDesignFrame.SelectChildren(const Recursive: Boolean);

  procedure CollectChildNodes(const ParentNode: TTreeNode; const List: TComponentList);
  var
    ChildNode: TTreeNode;
    C: TComponent;
  begin
    if ParentNode = nil then Exit;
    ChildNode := ParentNode.GetFirstChild;
    while ChildNode <> nil do
    begin
      C := SelectedFromNode(ChildNode, false);
      if (C <> nil) and (List.IndexOf(C) = -1) then
        List.Add(C);
      if Recursive then
        CollectChildNodes(ChildNode, List);
      ChildNode := ChildNode.GetNextSibling;
    end;
  end;

var
  NewSelection: TComponentList;
  I: Integer;
begin
  if ControlsTree.SelectionCount = 0 then Exit;

  NewSelection := TComponentList.Create(false);
  try
    for I := 0 to ControlsTree.SelectionCount - 1 do
      CollectChildNodes(ControlsTree.Selections[I], NewSelection);

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectChildrenClick(Sender: TObject);
begin
  SelectChildren(false);
end;

procedure TDesignFrame.MenuTreeViewItemSelectDescendantsClick(Sender: TObject);
begin
  SelectChildren(true);
end;

function TDesignFrame.GetComponentAssetUrl(const C: TComponent): String;
var
  PropInfo: PPropInfo;
begin
  Result := '';
  if C = nil then Exit;
  PropInfo := GetPropInfo(C, 'Url');
  if (PropInfo <> nil) and
     (PropInfo^.PropType^.Kind in [tkAString, tkString, tkLString]) then
    Result := GetStrProp(C, PropInfo);
end;

procedure TDesignFrame.SelectAllWithSameUrl;
var
  Sel, C: TComponent;
  TargetUrl: String;
  TreeNode: TTreeNode;
  NewSelection: TComponentList;
begin
  Sel := SelectedComponent;
  TargetUrl := GetComponentAssetUrl(Sel);
  if TargetUrl = '' then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and Selectable(C) and (not IsComponentLocked(C)) and
         (GetComponentAssetUrl(C) = TargetUrl) then
        NewSelection.Add(C);
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectSameUrlClick(Sender: TObject);
begin
  SelectAllWithSameUrl;
end;

procedure TDesignFrame.SelectWithinRadius(const Radius: Single);
var
  RefTransform, Candidate: TCastleTransform;
  RefCenter, CandidateCenter: TVector3;
  RefBox, CandBox: TBox3D;
  RadiusSq: Single;
  TreeNode: TTreeNode;
  C: TComponent;
  NewSelection: TComponentList;
begin
  if Radius < 0 then Exit;
  RefTransform := CurrentTransform;
  if (RefTransform = nil) and (TransformManipulate <> nil) and
     (TransformManipulate.SelectedCount > 0) then
    RefTransform := TransformManipulate.Selected[0];
  if (RefTransform = nil) or (not RefTransform.HasWorldTransform) then Exit;

  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    RefCenter := TransformManipulate.SelectionWorkingCenter
  else
  begin
    RefBox := RefTransform.WorldBoundingBox;
    if not RefBox.IsEmpty then
      RefCenter := RefBox.Center
    else
      RefCenter := RefTransform.LocalToWorld(TVector3.Zero);
  end;

  RadiusSq := Sqr(Radius);
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        Candidate := TCastleTransform(C);
        if Candidate.Exists and (Candidate.World = RefTransform.World) and
           Candidate.HasWorldTransform then
        begin
          CandBox := Candidate.WorldBoundingBox;
          if not CandBox.IsEmpty then
            CandidateCenter := CandBox.Center
          else
            CandidateCenter := Candidate.LocalToWorld(TVector3.Zero);

          if PointsDistanceSqr(RefCenter, CandidateCenter) <= RadiusSq then
            NewSelection.Add(Candidate);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.ShowSelectWithinRadiusDialog;
var
  Dialog: TForm;
  LblRadius: TLabel;
  SpinRadius: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and
     ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select a TCastleTransform first to use Select Within Radius.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Select Transforms Within Radius';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 340;
    Dialog.Height := 140;
    Dialog.BorderStyle := bsDialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Search Radius (world units):';
    LblRadius.Left := 16;
    LblRadius.Top := 24;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := 0.01;
    SpinRadius.MaxValue := 100000;
    SpinRadius.Value := 10.0;
    SpinRadius.Left := 190;
    SpinRadius.Top := 20;
    SpinRadius.Width := 125;
    SpinRadius.Parent := Dialog;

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
    BtnOk.Caption := 'Select';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SelectWithinRadius(SpinRadius.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectWithinRadiusClick(Sender: TObject);
begin
  ShowSelectWithinRadiusDialog;
end;

procedure TDesignFrame.SaveSelectionSet(const Slot: Integer);
var
  Selected: TComponentList;
  SelectedCount, I: Integer;
  C: TComponent;
begin
  if (Slot < 0) or (Slot > 9) or (FSelectionSets[Slot] = nil) then Exit;
  FSelectionSets[Slot].Clear;

  GetSelected(Selected, SelectedCount, false);
  try
    if Selected <> nil then
      for I := 0 to SelectedCount - 1 do
      begin
        C := Selected[I];
        if (C <> nil) and (C.Name <> '') then
          FSelectionSets[Slot].Add(C.Name);
      end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.RecallSelectionSet(const Slot: Integer; const Additive: Boolean);
var
  Existing, NewSelection: TComponentList;
  ExistingCount, I: Integer;
  TreeNode: TTreeNode;
  C: TComponent;
begin
  if (Slot < 0) or (Slot > 9) or (FSelectionSets[Slot] = nil) or
     (FSelectionSets[Slot].Count = 0) then
    Exit;

  NewSelection := TComponentList.Create(false);
  try
    if Additive then
    begin
      GetSelected(Existing, ExistingCount, false);
      try
        if Existing <> nil then
          for I := 0 to ExistingCount - 1 do
            NewSelection.Add(Existing[I]);
      finally
        FreeAndNil(Existing);
      end;
    end;

    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C.Name <> '') and Selectable(C) and
         (not IsComponentLocked(C)) and
         (FSelectionSets[Slot].IndexOf(C.Name) <> -1) and
         (NewSelection.IndexOf(C) = -1) then
        NewSelection.Add(C);
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.SelectByNamePattern(const Pattern: String);
var
  TrimmedPattern, LowerPattern: String;
  HasWildcard: Boolean;
  TreeNode: TTreeNode;
  C: TComponent;
  NewSelection: TComponentList;
begin
  TrimmedPattern := Trim(Pattern);
  if TrimmedPattern = '' then Exit;

  HasWildcard := (Pos('*', TrimmedPattern) <> 0) or (Pos('?', TrimmedPattern) <> 0);
  LowerPattern := LowerCase(TrimmedPattern);

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and (C.Name <> '') and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        if HasWildcard then
        begin
          if IsWild(C.Name, TrimmedPattern, true) then
            NewSelection.Add(C);
        end else
        begin
          if Pos(LowerPattern, LowerCase(C.Name)) <> 0 then
            NewSelection.Add(C);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.ShowSelectByNamePatternDialog;
var
  Dialog: TForm;
  LblPattern: TLabel;
  EditPattern: TEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  Sel: TComponent;
begin
  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Select Components By Name Pattern';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 360;
    Dialog.Height := 150;
    Dialog.BorderStyle := bsDialog;

    LblPattern := TLabel.Create(Dialog);
    LblPattern.Caption := 'Name Substring or Wildcard (*, ?):';
    LblPattern.Left := 16;
    LblPattern.Top := 16;
    LblPattern.Parent := Dialog;

    EditPattern := TEdit.Create(Dialog);
    EditPattern.Left := 16;
    EditPattern.Top := 42;
    EditPattern.Width := 325;
    EditPattern.TextHint := 'e.g. Tree*, *Light*, Enemy_??';
    Sel := SelectedComponent;
    if (Sel <> nil) and (Sel.Name <> '') then
      EditPattern.Text := StripNumericSuffix(Sel.Name) + '*'
    else
      EditPattern.Text := '*';
    EditPattern.Parent := Dialog;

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
    BtnOk.Caption := 'Select Matching';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SelectByNamePattern(EditPattern.Text);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectByPatternClick(Sender: TObject);
begin
  ShowSelectByNamePatternDialog;
end;

procedure TDesignFrame.SelectOverlappingTransforms;

  function IsAncestorOrDescendant(const A, B: TCastleTransform): Boolean;
  var
    P: TCastleTransform;
  begin
    Result := false;
    if (A = nil) or (B = nil) then Exit;
    P := A.Parent;
    while P <> nil do
    begin
      if P = B then Exit(true);
      P := P.Parent;
    end;
    P := B.Parent;
    while P <> nil do
    begin
      if P = A then Exit(true);
      P := P.Parent;
    end;
  end;

  function TransformsOverlap(const A, B: TCastleTransform): Boolean;
  const
    Tol = 1e-3;
  var
    BoxA, BoxB: TBox3D;
  begin
    Result := false;
    if (A = nil) or (B = nil) or (A = B) then Exit;
    if IsAncestorOrDescendant(A, B) then Exit;
    if (not A.HasWorldTransform) or (not B.HasWorldTransform) or (A.World <> B.World) then
      Exit;

    BoxA := A.WorldBoundingBox;
    BoxB := B.WorldBoundingBox;
    if BoxA.IsEmpty or BoxB.IsEmpty then
    begin
      Result := PointsDistanceSqr(A.WorldTranslation, B.WorldTranslation) < 1e-5;
      Exit;
    end;

    Result :=
      (BoxA.Data[0].X < BoxB.Data[1].X - Tol) and (BoxA.Data[1].X > BoxB.Data[0].X + Tol) and
      (BoxA.Data[0].Y < BoxB.Data[1].Y - Tol) and (BoxA.Data[1].Y > BoxB.Data[0].Y + Tol) and
      (BoxA.Data[0].Z < BoxB.Data[1].Z - Tol) and (BoxA.Data[1].Z > BoxB.Data[0].Z + Tol);
  end;

var
  AllTransforms, RefTransforms, NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  T, RefT, CandT: TCastleTransform;
  I, J: Integer;
begin
  AllTransforms := TComponentList.Create(false);
  RefTransforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        T := TCastleTransform(C);
        if T.Exists and T.HasWorldTransform and (AllTransforms.IndexOf(T) = -1) then
          AllTransforms.Add(T);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
      for I := 0 to TransformManipulate.SelectedCount - 1 do
      begin
        T := TransformManipulate.Selected[I];
        if (T <> nil) and (T <> DesignRoot) and
           (not (T is TCastleAbstractRootTransform)) and T.HasWorldTransform then
          RefTransforms.Add(T);
      end;

    // First check overlaps against currently selected transform(s)
    if RefTransforms.Count > 0 then
      for I := 0 to RefTransforms.Count - 1 do
      begin
        RefT := TCastleTransform(RefTransforms[I]);
        for J := 0 to AllTransforms.Count - 1 do
        begin
          CandT := TCastleTransform(AllTransforms[J]);
          if TransformsOverlap(RefT, CandT) then
          begin
            if NewSelection.IndexOf(RefT) = -1 then
              NewSelection.Add(RefT);
            if NewSelection.IndexOf(CandT) = -1 then
              NewSelection.Add(CandT);
          end;
        end;
      end;

    // Fallback / whole-scene audit: if nothing was selected (or single selected had no overlaps), scan all pairs
    if NewSelection.Count = 0 then
      for I := 0 to AllTransforms.Count - 2 do
        for J := I + 1 to AllTransforms.Count - 1 do
        begin
          RefT := TCastleTransform(AllTransforms[I]);
          CandT := TCastleTransform(AllTransforms[J]);
          if TransformsOverlap(RefT, CandT) then
          begin
            if NewSelection.IndexOf(RefT) = -1 then
              NewSelection.Add(RefT);
            if NewSelection.IndexOf(CandT) = -1 then
              NewSelection.Add(CandT);
          end;
        end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(RefTransforms);
    FreeAndNil(AllTransforms);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectOverlappingClick(Sender: TObject);
begin
  SelectOverlappingTransforms;
end;

procedure TDesignFrame.SelectBySizeRange(const MinDiagonal, MaxDiagonal: Single);
var
  ActualMin, ActualMax, Diag: Single;
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  BBox: TBox3D;
  NewSelection: TComponentList;
begin
  ActualMin := Min(MinDiagonal, MaxDiagonal);
  ActualMax := Max(MinDiagonal, MaxDiagonal);

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        T := TCastleTransform(C);
        if T.Exists then
        begin
          if T.HasWorldTransform then
            BBox := T.WorldBoundingBox
          else
            BBox := T.BoundingBox;
          if not BBox.IsEmpty then
          begin
            Diag := BBox.Size.Length;
            if (Diag >= ActualMin - 1e-4) and (Diag <= ActualMax + 1e-4) and
               (NewSelection.IndexOf(T) = -1) then
              NewSelection.Add(T);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.ShowSelectBySizeRangeDialog;
var
  Dialog: TForm;
  LblMin, LblMax: TLabel;
  SpinMin, SpinMax: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  T: TCastleTransform;
  BBox: TBox3D;
  DefMin, DefMax, RefDiag: Single;
begin
  DefMin := 0.5;
  DefMax := 5.0;
  T := CurrentTransform;
  if (T = nil) and (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    T := TransformManipulate.Selected[0];
  if T <> nil then
  begin
    BBox := T.WorldBoundingBox;
    if (not BBox.IsEmpty) and (BBox.Size.Length > 0.01) then
    begin
      RefDiag := BBox.Size.Length;
      DefMin := RefDiag * 0.8;
      DefMax := RefDiag * 1.2;
    end;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Select Transforms By Bounding-Box Diagonal Size';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 370;
    Dialog.Height := 165;
    Dialog.BorderStyle := bsDialog;

    LblMin := TLabel.Create(Dialog);
    LblMin.Caption := 'Min BBox Diagonal Size:';
    LblMin.Left := 16;
    LblMin.Top := 20;
    LblMin.Parent := Dialog;

    SpinMin := TFloatSpinEdit.Create(Dialog);
    SpinMin.DecimalPlaces := 2;
    SpinMin.Increment := 0.5;
    SpinMin.MinValue := 0.0;
    SpinMin.MaxValue := 1000000;
    SpinMin.Value := DefMin;
    SpinMin.Left := 200;
    SpinMin.Top := 16;
    SpinMin.Width := 140;
    SpinMin.Parent := Dialog;

    LblMax := TLabel.Create(Dialog);
    LblMax.Caption := 'Max BBox Diagonal Size:';
    LblMax.Left := 16;
    LblMax.Top := 58;
    LblMax.Parent := Dialog;

    SpinMax := TFloatSpinEdit.Create(Dialog);
    SpinMax.DecimalPlaces := 2;
    SpinMax.Increment := 0.5;
    SpinMax.MinValue := 0.0;
    SpinMax.MaxValue := 1000000;
    SpinMax.Value := DefMax;
    SpinMax.Left := 200;
    SpinMax.Top := 54;
    SpinMax.Width := 140;
    SpinMax.Parent := Dialog;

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
    BtnOk.Caption := 'Select Matching';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SelectBySizeRange(SpinMin.Value, SpinMax.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectBySizeClick(Sender: TObject);
begin
  ShowSelectBySizeRangeDialog;
end;

procedure TDesignFrame.SelectAtSameElevation(const Tolerance: Single);
var
  RefTransforms, NewSelection: TComponentList;
  I, J: Integer;
  T, RefT, CandT: TCastleTransform;
  RefOriginY, RefBottomY, CandOriginY, CandBottomY: Single;
  RefBox, CandBox: TBox3D;
  HasRefBox, HasCandBox, Matches: Boolean;
  TreeNode: TTreeNode;
  C: TComponent;
begin
  if Tolerance < 0 then Exit;

  RefTransforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
      for I := 0 to TransformManipulate.SelectedCount - 1 do
      begin
        T := TransformManipulate.Selected[I];
        if (T <> nil) and T.HasWorldTransform then
          RefTransforms.Add(T);
      end;

    if (RefTransforms.Count = 0) and (CurrentTransform <> nil) and
       CurrentTransform.HasWorldTransform then
      RefTransforms.Add(CurrentTransform);

    if RefTransforms.Count = 0 then Exit;

    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists and CandT.HasWorldTransform then
        begin
          CandOriginY := CandT.WorldTranslation.Y;
          CandBox := CandT.WorldBoundingBox;
          HasCandBox := not CandBox.IsEmpty;
          if HasCandBox then
            CandBottomY := CandBox.Data[0].Y
          else
            CandBottomY := CandOriginY;

          Matches := false;
          for J := 0 to RefTransforms.Count - 1 do
          begin
            RefT := TCastleTransform(RefTransforms[J]);
            if CandT.World <> RefT.World then Continue;
            RefOriginY := RefT.WorldTranslation.Y;
            RefBox := RefT.WorldBoundingBox;
            HasRefBox := not RefBox.IsEmpty;
            if HasRefBox then
              RefBottomY := RefBox.Data[0].Y
            else
              RefBottomY := RefOriginY;

            if (Abs(CandOriginY - RefOriginY) <= Tolerance) or
               (HasRefBox and HasCandBox and (Abs(CandBottomY - RefBottomY) <= Tolerance)) then
            begin
              Matches := true;
              Break;
            end;
          end;

          if Matches and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(RefTransforms);
  end;
end;

procedure TDesignFrame.ShowSelectAtSameElevationDialog;
var
  Dialog: TForm;
  LblTol: TLabel;
  SpinTol: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and
     ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select a TCastleTransform first to select objects at the same elevation (Ctrl+Shift+E).');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Select Transforms At Same Elevation (Y)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 370;
    Dialog.Height := 145;
    Dialog.BorderStyle := bsDialog;

    LblTol := TLabel.Create(Dialog);
    LblTol.Caption := 'Elevation Y Tolerance (units):';
    LblTol.Left := 16;
    LblTol.Top := 24;
    LblTol.Parent := Dialog;

    SpinTol := TFloatSpinEdit.Create(Dialog);
    SpinTol.DecimalPlaces := 2;
    SpinTol.Increment := 0.1;
    SpinTol.MinValue := 0.0;
    SpinTol.MaxValue := 10000;
    SpinTol.Value := 0.25;
    SpinTol.Left := 210;
    SpinTol.Top := 20;
    SpinTol.Width := 130;
    SpinTol.Parent := Dialog;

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
    BtnOk.Caption := 'Select Matching';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SelectAtSameElevation(SpinTol.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectSameElevationClick(Sender: TObject);
begin
  ShowSelectAtSameElevationDialog;
end;

procedure TDesignFrame.SelectTransformsInCameraFrustum;
var
  V: TCastleViewport;
  Frustum: TFrustum;
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  CandBox: TBox3D;
  NewSelection: TComponentList;
  InFrustum: Boolean;
begin
  V := CurrentViewport;
  if (V = nil) or (V.Camera = nil) then
  begin
    ErrorBox('No active 3D/2D Viewport found for camera frustum selection (Ctrl+Shift+F).');
    Exit;
  end;

  Frustum := V.Camera.Frustum;
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists and CandT.HasWorldTransform and (CandT.World = V.Items) then
        begin
          CandBox := CandT.WorldBoundingBox;
          if not CandBox.IsEmpty then
            InFrustum := Frustum.Box3DCollisionPossibleSimple(CandBox)
          else
            InFrustum := Frustum.SphereCollisionPossibleSimple(CandT.WorldTranslation, 0.01);

          if InFrustum and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectInCameraFrustumClick(Sender: TObject);
begin
  SelectTransformsInCameraFrustum;
end;

procedure TDesignFrame.SelectByAxisRange(const Axis: T3DAxis;
  const MinCoord, MaxCoord: Single);
var
  ActualMin, ActualMax, Coord: Single;
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
begin
  ActualMin := Min(MinCoord, MaxCoord);
  ActualMax := Max(MinCoord, MaxCoord);

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          if CandT.HasWorldTransform then
            Coord := CandT.WorldTranslation[Axis]
          else
            Coord := CandT.Translation[Axis];
          if (Coord >= ActualMin - 1e-4) and (Coord <= ActualMax + 1e-4) and
             (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.ShowSelectByAxisRangeDialog;
var
  Dialog: TForm;
  LblAxis, LblMin, LblMax: TLabel;
  ComboAxis: TComboBox;
  SpinMin, SpinMax: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  T: TCastleTransform;
  DefMin, DefMax, RefY: Single;
begin
  DefMin := -10.0;
  DefMax := 10.0;
  T := CurrentTransform;
  if (T = nil) and (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    T := TransformManipulate.Selected[0];
  if T <> nil then
  begin
    if T.HasWorldTransform then
      RefY := T.WorldTranslation.Y
    else
      RefY := T.Translation.Y;
    DefMin := RefY - 5.0;
    DefMax := RefY + 5.0;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Select Transforms By World Axis Coordinate Slice (Ctrl+Shift+B)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 385;
    Dialog.Height := 195;
    Dialog.BorderStyle := bsDialog;

    LblAxis := TLabel.Create(Dialog);
    LblAxis.Caption := 'World Coordinate Axis:';
    LblAxis.Left := 16;
    LblAxis.Top := 18;
    LblAxis.Parent := Dialog;

    ComboAxis := TComboBox.Create(Dialog);
    ComboAxis.Style := csDropDownList;
    ComboAxis.Items.Add('X Axis');
    ComboAxis.Items.Add('Y Axis (Elevation)');
    ComboAxis.Items.Add('Z Axis');
    ComboAxis.ItemIndex := 1;
    ComboAxis.Left := 200;
    ComboAxis.Top := 14;
    ComboAxis.Width := 155;
    ComboAxis.Parent := Dialog;

    LblMin := TLabel.Create(Dialog);
    LblMin.Caption := 'Min Coordinate Value:';
    LblMin.Left := 16;
    LblMin.Top := 54;
    LblMin.Parent := Dialog;

    SpinMin := TFloatSpinEdit.Create(Dialog);
    SpinMin.DecimalPlaces := 2;
    SpinMin.Increment := 1.0;
    SpinMin.MinValue := -1000000;
    SpinMin.MaxValue := 1000000;
    SpinMin.Value := DefMin;
    SpinMin.Left := 200;
    SpinMin.Top := 50;
    SpinMin.Width := 155;
    SpinMin.Parent := Dialog;

    LblMax := TLabel.Create(Dialog);
    LblMax.Caption := 'Max Coordinate Value:';
    LblMax.Left := 16;
    LblMax.Top := 90;
    LblMax.Parent := Dialog;

    SpinMax := TFloatSpinEdit.Create(Dialog);
    SpinMax.DecimalPlaces := 2;
    SpinMax.Increment := 1.0;
    SpinMax.MinValue := -1000000;
    SpinMax.MaxValue := 1000000;
    SpinMax.Value := DefMax;
    SpinMax.Left := 200;
    SpinMax.Top := 86;
    SpinMax.Width := 155;
    SpinMax.Parent := Dialog;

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
    BtnOk.Caption := 'Select Slice';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      SelectByAxisRange(
        Clamped(ComboAxis.ItemIndex, 0, 2),
        SpinMin.Value,
        SpinMax.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectByAxisRangeClick(Sender: TObject);
begin
  ShowSelectByAxisRangeDialog;
end;

procedure TDesignFrame.SelectEmptyTransforms;

  function HasAnyDesignChildTransforms(const T: TCastleTransform): Boolean;
  var
    I: Integer;
    Child: TCastleTransform;
  begin
    Result := false;
    for I := 0 to T.Count - 1 do
    begin
      Child := T[I];
      if (Child <> nil) and (not (csTransient in Child.ComponentStyle)) and
         Selectable(Child) then
        Exit(true);
    end;
  end;

var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
  IsEmptyGroupOrUnreferenced: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists and
           (CandT.BehaviorsCount = 0) and
           (CandT.NonVisualComponentsCount = 0) and
           (not HasAnyDesignChildTransforms(CandT)) then
        begin
          IsEmptyGroupOrUnreferenced :=
            (CandT.ClassType = TCastleTransform) or
            (((CandT is TCastleScene) or (CandT is TCastleTransformDesign)) and
             (Trim(GetComponentAssetUrl(CandT)) = ''));
          if IsEmptyGroupOrUnreferenced and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectEmptyTransformsClick(Sender: TObject);
begin
  SelectEmptyTransforms;
end;

procedure TDesignFrame.SelectNonUniformlyScaledTransforms;
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  S: TVector3;
  NewSelection: TComponentList;
  IsNonUniformOrNegative: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          S := CandT.Scale;
          IsNonUniformOrNegative :=
            (S.X <= 0) or (S.Y <= 0) or (S.Z <= 0) or
            (not SameValue(S.X, S.Y, 1e-3)) or
            (not SameValue(S.Y, S.Z, 1e-3));
          if IsNonUniformOrNegative and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectNonUniformScaleClick(Sender: TObject);
begin
  SelectNonUniformlyScaledTransforms;
end;

procedure TDesignFrame.SelectRotatedTransforms(const OffVerticalOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  WorldPos, WorldDir, WorldUp: TVector3;
  NewSelection: TComponentList;
  IsRotatedOrTilted: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          if OffVerticalOnly then
          begin
            if CandT.HasWorldTransform then
            begin
              CandT.GetWorldView(WorldPos, WorldDir, WorldUp);
              IsRotatedOrTilted := not TVector3.Equals(WorldUp, Vector3(0, 1, 0), 1e-3);
            end else
              IsRotatedOrTilted :=
                (Abs(CandT.Rotation.W) > 1e-3) and
                ((Abs(CandT.Rotation.X) > 1e-3) or (Abs(CandT.Rotation.Z) > 1e-3));
          end else
          begin
            IsRotatedOrTilted := Abs(CandT.Rotation.W) > 1e-3;
            if (not IsRotatedOrTilted) and CandT.HasWorldTransform then
            begin
              CandT.GetWorldView(WorldPos, WorldDir, WorldUp);
              IsRotatedOrTilted :=
                (not TVector3.Equals(WorldUp, Vector3(0, 1, 0), 1e-3)) or
                (not TVector3.Equals(WorldDir, Vector3(0, 0, -1), 1e-3));
            end;
          end;
          if IsRotatedOrTilted and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectRotatedTransformsClick(Sender: TObject);
begin
  SelectRotatedTransforms(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectTransformsWithBehaviors(const PhysicsOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          if PhysicsOnly then
            Matches := (CandT.FindBehavior(TCastleRigidBody) <> nil) or
                       (CandT.FindBehavior(TCastleCollider) <> nil)
          else
            Matches := CandT.BehaviorsCount > 0;
          if Matches and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectWithBehaviorsClick(Sender: TObject);
begin
  SelectTransformsWithBehaviors(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectLightsAndCameras(const FilterMode: Integer);
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
  IsLight, IsCam, Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          IsLight := CandT is TCastleAbstractLight;
          IsCam := CandT is TCastleCamera;
          case FilterMode of
            1: Matches := IsLight;
            2: Matches := IsCam;
          else
            Matches := IsLight or IsCam;
          end;
          if Matches and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectLightsAndCamerasClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    SelectLightsAndCameras(1)
  else if ssCtrl in ShiftState then
    SelectLightsAndCameras(2)
  else
    SelectLightsAndCameras(0);
end;

procedure TDesignFrame.SelectSoundAndTriggerTransforms(const TriggersOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
  BIndex: Integer;
  HasSoundSource, IsTriggerVolume, Matches: Boolean;
  RBody: TCastleRigidBody;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          HasSoundSource := false;
          for BIndex := 0 to CandT.BehaviorsCount - 1 do
            if CandT.Behaviors[BIndex] is TCastleSoundSource then
            begin
              HasSoundSource := true;
              Break;
            end;

          RBody := CandT.FindBehavior(TCastleRigidBody) as TCastleRigidBody;
          IsTriggerVolume := (RBody <> nil) and RBody.Trigger;

          if TriggersOnly then
            Matches := IsTriggerVolume
          else
            Matches := HasSoundSource or IsTriggerVolume;

          if Matches and (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectSoundSourcesClick(Sender: TObject);
begin
  SelectSoundAndTriggerTransforms(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectHiddenComponents(const TransformsOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  NewSelection: TComponentList;
  IsHidden: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        IsHidden := false;
        if C is TCastleTransform then
          IsHidden := not TCastleTransform(C).Exists
        else if (not TransformsOnly) and (C is TCastleUserInterface) and
                (not (C is TCastleTransformDesign)) then
          IsHidden := not TCastleUserInterface(C).Exists;

        if IsHidden and (NewSelection.IndexOf(C) = -1) then
          NewSelection.Add(C);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectHiddenClick(Sender: TObject);
begin
  SelectHiddenComponents(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectOutlierTransforms(const MinDistance: Single);
var
  TreeNode: TTreeNode;
  C: TComponent;
  CandT: TCastleTransform;
  NewSelection: TComponentList;
  RefPos, CandPos: TVector3;
  EffMinDistSq: Single;
begin
  EffMinDistSq := Sqr(Max(0.01, Abs(MinDistance)));
  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    RefPos := TransformManipulate.SelectionWorkingCenter
  else if (CurrentTransform <> nil) and CurrentTransform.HasWorldTransform then
    RefPos := CurrentTransform.WorldTranslation
  else
    RefPos := TVector3.Zero;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        CandT := TCastleTransform(C);
        if CandT.Exists then
        begin
          if CandT.HasWorldTransform then
            CandPos := CandT.WorldTranslation
          else
            CandPos := CandT.Translation;

          if (PointsDistanceSqr(CandPos, RefPos) > EffMinDistSq) and
             (NewSelection.IndexOf(CandT) = -1) then
            NewSelection.Add(CandT);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectOutliersClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    SelectOutlierTransforms(500.0)
  else
    SelectOutlierTransforms(100.0);
end;

procedure TDesignFrame.SelectTransformsWithMissingUrl(const BrokenOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  PropInfo: PPropInfo;
  AssetUrl: String;
  NewSelection: TComponentList;
  IsMissingOrBroken: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        PropInfo := GetPropInfo(C, 'Url');
        if (PropInfo <> nil) and
           (PropInfo^.PropType^.Kind in [tkAString, tkString, tkLString]) then
        begin
          AssetUrl := Trim(GetStrProp(C, PropInfo));
          if AssetUrl = '' then
            IsMissingOrBroken := not BrokenOnly
          else
            IsMissingOrBroken := not URIFileExists(AssetUrl);

          if IsMissingOrBroken and (NewSelection.IndexOf(C) = -1) then
            NewSelection.Add(C);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectMissingUrlClick(Sender: TObject);
begin
  SelectTransformsWithMissingUrl(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectDuplicatePositionTransforms(
  const SameClassOnly: Boolean;
  const Tolerance: Single);
var
  AllTransforms, NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  T, T1, T2: TCastleTransform;
  Pos1, Pos2: TVector3;
  TolSq: Single;
  I, J: Integer;
begin
  TolSq := Sqr(Max(1e-5, Abs(Tolerance)));
  AllTransforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        T := TCastleTransform(C);
        if T.Exists and (AllTransforms.IndexOf(T) = -1) then
          AllTransforms.Add(T);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    for I := 0 to AllTransforms.Count - 2 do
    begin
      T1 := TCastleTransform(AllTransforms[I]);
      if T1.HasWorldTransform then
        Pos1 := T1.WorldTranslation
      else
        Pos1 := T1.Translation;

      for J := I + 1 to AllTransforms.Count - 1 do
      begin
        T2 := TCastleTransform(AllTransforms[J]);
        if SameClassOnly and (T1.ClassType <> T2.ClassType) then
          Continue;
        if (T1.Parent = T2) or (T2.Parent = T1) then
          Continue;

        if T2.HasWorldTransform then
          Pos2 := T2.WorldTranslation
        else
          Pos2 := T2.Translation;

        if PointsDistanceSqr(Pos1, Pos2) <= TolSq then
        begin
          // Select the later duplicate instance(s) so pressing Delete removes duplicates while keeping the first original
          if NewSelection.IndexOf(T2) = -1 then
            NewSelection.Add(T2);
        end;
      end;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(AllTransforms);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectDuplicatePosClick(Sender: TObject);
begin
  SelectDuplicatePositionTransforms(ssShift in GetKeyShiftState, 0.01);
end;

procedure TDesignFrame.SelectLeafTransforms(const OnlySceneMeshes: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  NewSelection: TComponentList;
  ChildIdx: Integer;
  HasSelectableChildTransform, Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        T := TCastleTransform(C);
        if T.Exists then
        begin
          HasSelectableChildTransform := false;
          for ChildIdx := 0 to T.Count - 1 do
            if Selectable(T[ChildIdx]) then
            begin
              HasSelectableChildTransform := true;
              Break;
            end;

          if not HasSelectableChildTransform then
          begin
            if OnlySceneMeshes then
              Matches := (T is TCastleScene) and (Trim(TCastleScene(T).Url) <> '')
            else
              Matches := true;

            if Matches and (NewSelection.IndexOf(T) = -1) then
              NewSelection.Add(T);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectLeavesClick(Sender: TObject);
begin
  SelectLeafTransforms(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectGroupTransforms(const OnlyPureGroups: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  NewSelection: TComponentList;
  ChildIdx: Integer;
  HasSelectableChildTransform, Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleTransform) and (C <> DesignRoot) and
         (not (C is TCastleAbstractRootTransform)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        T := TCastleTransform(C);
        if T.Exists then
        begin
          HasSelectableChildTransform := false;
          for ChildIdx := 0 to T.Count - 1 do
            if Selectable(T[ChildIdx]) then
            begin
              HasSelectableChildTransform := true;
              Break;
            end;

          if HasSelectableChildTransform then
          begin
            if OnlyPureGroups then
              Matches := T.ClassType = TCastleTransform
            else
              Matches := true;

            if Matches and (NewSelection.IndexOf(T) = -1) then
              NewSelection.Add(T);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectGroupsClick(Sender: TObject);
begin
  SelectGroupTransforms(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectDesignInstances(const TransformsOnly: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  NewSelection: TComponentList;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        if TransformsOnly then
          Matches := (C is TCastleTransformDesign) and TCastleTransformDesign(C).Exists
        else
          Matches := ((C is TCastleTransformDesign) and TCastleTransformDesign(C).Exists) or
                     ((C is TCastleDesign) and TCastleDesign(C).Exists);

        if Matches and (NewSelection.IndexOf(C) = -1) then
          NewSelection.Add(C);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectDesignInstancesClick(Sender: TObject);
begin
  SelectDesignInstances(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectPrimitiveShapes(const OnlyBoxesAndSpheres: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  NewSelection: TComponentList;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleAbstractPrimitive) and (C <> DesignRoot) and
         Selectable(C) and (not IsComponentLocked(C)) and
         TCastleAbstractPrimitive(C).Exists then
      begin
        if OnlyBoxesAndSpheres then
          Matches := (C is TCastleBox) or (C is TCastleSphere)
        else
          Matches := true;

        if Matches and (NewSelection.IndexOf(C) = -1) then
          NewSelection.Add(C);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectPrimitivesClick(Sender: TObject);
begin
  SelectPrimitiveShapes(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectSceneMeshes(const OnlyWithAnimations: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  Scene: TCastleScene;
  NewSelection: TComponentList;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleScene) and (C <> DesignRoot) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        Scene := TCastleScene(C);
        if Scene.Exists and (Trim(Scene.Url) <> '') then
        begin
          if OnlyWithAnimations then
            Matches := (Trim(Scene.AutoAnimation) <> '') or
                       ((Scene.AnimationsList <> nil) and (Scene.AnimationsList.Count > 0))
          else
            Matches := true;

          if Matches and (NewSelection.IndexOf(Scene) = -1) then
            NewSelection.Add(Scene);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectSceneMeshesClick(Sender: TObject);
begin
  SelectSceneMeshes(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfaceControls(const OnlyInteractiveControls: Boolean);
var
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  NewSelection: TComponentList;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists then
        begin
          if OnlyInteractiveControls then
            Matches := (UI is TCastleButton) or (UI is TCastleEdit) or
                       (UI is TCastleCheckbox) or (UI is TCastleIntegerEdit) or
                       (UI is TCastleFloatEdit) or (UI is TCastleScrollView)
          else
            Matches := true;

          if Matches and (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIControlsClick(Sender: TObject);
begin
  SelectUserInterfaceControls(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfaceContainers(const WithinSelection: Boolean);

  function IsUIContainerControl(const UI: TCastleUserInterface): Boolean;
  begin
    Result :=
      (UI.ClassType = TCastleUserInterface) or
      (UI is TCastleRectangleControl) or
      (UI is TCastlePackedGroup) or
      (UI is TCastleScrollView) or
      (UI is TCastleDesign) or
      (UI.ControlsCount > 0);
  end;

var
  Selected, NewSelection: TComponentList;
  SelectedCount, I: Integer;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
begin
  NewSelection := TComponentList.Create(false);
  try
    if WithinSelection and (ControlsTree.SelectionCount > 0) then
    begin
      GetSelected(Selected, SelectedCount, false);
      try
        if Selected <> nil then
          for I := 0 to SelectedCount - 1 do
          begin
            C := Selected[I];
            if (C is TCastleUserInterface) and (C <> DesignRoot) and
               (not (C is TCastleViewport)) and
               Selectable(C) and (not IsComponentLocked(C)) then
            begin
              UI := TCastleUserInterface(C);
              if UI.Exists and IsUIContainerControl(UI) and
                 (NewSelection.IndexOf(UI) = -1) then
                NewSelection.Add(UI);
            end;
          end;
      finally
        FreeAndNil(Selected);
      end;
    end else
    begin
      TreeNode := ControlsTree.Items.GetFirstNode;
      while TreeNode <> nil do
      begin
        C := SelectedFromNode(TreeNode, false);
        if (C is TCastleUserInterface) and (C <> DesignRoot) and
           (not (C is TCastleViewport)) and
           Selectable(C) and (not IsComponentLocked(C)) then
        begin
          UI := TCastleUserInterface(C);
          if UI.Exists and IsUIContainerControl(UI) and
             (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
        TreeNode := TreeNode.GetNext;
      end;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIContainersClick(Sender: TObject);
begin
  SelectUserInterfaceContainers(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfaceImagesAndLabels(const OnlyLabels: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists then
        begin
          if OnlyLabels then
            Matches := UI is TCastleLabel
          else
            Matches := (UI is TCastleImageControl) or
                       (UI is TCastleLabel) or
                       (UI is TCastleShape);

          if Matches and (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIImagesAndLabelsClick(Sender: TObject);
begin
  SelectUserInterfaceImagesAndLabels(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfacesBySizingMode(const OnlyAutoOrFullSize: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists then
        begin
          if OnlyAutoOrFullSize then
            Matches := UI.FullSize or UI.AutoSizeToChildren
          else
            Matches := UI.FullSize or
                       UI.AutoSizeToChildren or
                       (UI.WidthFraction > 0.0) or
                       (UI.HeightFraction > 0.0) or
                       (UI.HorizontalAnchorSelf <> hpLeft) or
                       (UI.VerticalAnchorSelf <> vpBottom) or
                       (UI.HorizontalAnchorParent <> hpLeft) or
                       (UI.VerticalAnchorParent <> vpBottom);

          if Matches and (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUISizingModeClick(Sender: TObject);
begin
  SelectUserInterfacesBySizingMode(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfacesWithCustomStyle(const OnlyCustomFont: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  HasFontOverride, Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists then
        begin
          HasFontOverride :=
            ((UI is TCastleUserInterfaceFont) and
             ((TCastleUserInterfaceFont(UI).CustomFont <> nil) or
              (TCastleUserInterfaceFont(UI).FontSize > 0.0))) or
            ((UI is TCastleCheckbox) and
             ((TCastleCheckbox(UI).CustomFont <> nil) or
              (TCastleCheckbox(UI).FontSize > 0.0)));

          if OnlyCustomFont then
            Matches := HasFontOverride
          else
            Matches := HasFontOverride or
                       (UI.CustomTheme <> nil) or
                       ((UI.Border <> nil) and
                        ((UI.Border.TotalWidth > 0.0) or (UI.Border.TotalHeight > 0.0))) or
                       ((UI is TCastleButton) and
                        (TCastleButton(UI).CustomBackground or TCastleButton(UI).CustomTextColorUse));

          if Matches and (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUICustomStyleClick(Sender: TObject);
begin
  SelectUserInterfacesWithCustomStyle(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectUserInterfacesOutsideParent(const OnlyCompletelyOutside: Boolean);
const
  Eps = 0.5;
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  R, PR: TFloatRectangle;
  Matches: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists and (UI.Parent <> nil) then
        begin
          R := UI.RenderRectWithBorder;
          PR := ParentRenderRect(UI);
          if (not R.IsEmpty) and (not PR.IsEmpty) then
          begin
            if OnlyCompletelyOutside then
              Matches := (R.Right < PR.Left + Eps) or
                         (R.Left > PR.Right - Eps) or
                         (R.Top < PR.Bottom + Eps) or
                         (R.Bottom > PR.Top - Eps)
            else
              Matches := (R.Left < PR.Left - Eps) or
                         (R.Right > PR.Right + Eps) or
                         (R.Bottom < PR.Bottom - Eps) or
                         (R.Top > PR.Top + Eps);

            if Matches and (NewSelection.IndexOf(UI) = -1) then
              NewSelection.Add(UI);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIOutsideParentClick(Sender: TObject);
begin
  SelectUserInterfacesOutsideParent(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectOverlappingUserInterfaces(const OnlyIdenticalRects: Boolean);
const
  Eps = 1.0;
var
  AllUIs, NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI, UI1, UI2: TCastleUserInterface;
  R1, R2: TFloatRectangle;
  I, J: Integer;
  Overlaps: Boolean;
begin
  AllUIs := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Exists and (UI.Parent <> nil) and (not UI.FullSize) and
           (AllUIs.IndexOf(UI) = -1) then
          AllUIs.Add(UI);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    for I := 0 to AllUIs.Count - 2 do
    begin
      UI1 := TCastleUserInterface(AllUIs[I]);
      R1 := UI1.RenderRectWithBorder;
      if R1.IsEmpty then Continue;

      for J := I + 1 to AllUIs.Count - 1 do
      begin
        UI2 := TCastleUserInterface(AllUIs[J]);
        if UI1.Parent <> UI2.Parent then Continue;
        R2 := UI2.RenderRectWithBorder;
        if R2.IsEmpty then Continue;

        if OnlyIdenticalRects then
          Overlaps := (Abs(R1.Left - R2.Left) <= Eps) and
                      (Abs(R1.Bottom - R2.Bottom) <= Eps) and
                      (Abs(R1.Width - R2.Width) <= Eps) and
                      (Abs(R1.Height - R2.Height) <= Eps)
        else
          Overlaps := (Min(R1.Right, R2.Right) - Max(R1.Left, R2.Left) > Eps) and
                      (Min(R1.Top, R2.Top) - Max(R1.Bottom, R2.Bottom) > Eps);

        if Overlaps then
        begin
          if NewSelection.IndexOf(UI1) = -1 then
            NewSelection.Add(UI1);
          if NewSelection.IndexOf(UI2) = -1 then
            NewSelection.Add(UI2);
        end;
      end;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(AllUIs);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIOverlappingClick(Sender: TObject);
begin
  SelectOverlappingUserInterfaces(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectDegenerateUserInterfaces(const IncludeHiddenControls: Boolean);
const
  MinValidDimPx = 2.0;
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  UI: TCastleUserInterface;
  R: TFloatRectangle;
  IsDegenerate: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C is TCastleUserInterface) and (C <> DesignRoot) and
         (not (C is TCastleViewport)) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        UI := TCastleUserInterface(C);
        if UI.Parent <> nil then
        begin
          IsDegenerate := false;
          if IncludeHiddenControls and (not UI.Exists) then
            IsDegenerate := true
          else if UI.Exists and (not UI.FullSize) then
          begin
            R := UI.RenderRectWithBorder;
            if R.IsEmpty or (R.Width < MinValidDimPx) or (R.Height < MinValidDimPx) then
              IsDegenerate := true;
          end;

          if IsDegenerate and (NewSelection.IndexOf(UI) = -1) then
            NewSelection.Add(UI);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIDegenerateClick(Sender: TObject);
begin
  SelectDegenerateUserInterfaces(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectDefaultNamedOrDeepComponents(const DeepNestingOnly: Boolean);
const
  DeepHierarchyLevel = 5;

  function HasTrailingDigitsOnly(const S: String; const StartIdx: Integer): Boolean;
  var
    K: Integer;
  begin
    Result := StartIdx <= Length(S);
    if not Result then Exit;
    for K := StartIdx to Length(S) do
      if not (S[K] in ['0'..'9']) then
        Exit(false);
  end;

  function IsDefaultComponentName(const Comp: TComponent): Boolean;
  var
    CompName, ClsName, ShortClsName: String;
  begin
    CompName := Trim(Comp.Name);
    if CompName = '' then
      Exit(true);
    ClsName := Comp.ClassName;
    if SameText(Copy(ClsName, 1, 7), 'TCastle') then
      ShortClsName := Copy(ClsName, 8, MaxInt)
    else if (Length(ClsName) > 1) and ((ClsName[1] = 'T') or (ClsName[1] = 't')) then
      ShortClsName := Copy(ClsName, 2, MaxInt)
    else
      ShortClsName := ClsName;

    Result :=
      (SameText(Copy(CompName, 1, Length(ShortClsName)), ShortClsName) and
       HasTrailingDigitsOnly(CompName, Length(ShortClsName) + 1)) or
      (SameText(Copy(CompName, 1, Length(ClsName)), ClsName) and
       HasTrailingDigitsOnly(CompName, Length(ClsName) + 1));
  end;

var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  IsMatch: Boolean;
begin
  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and (C <> DesignRoot) and
         Selectable(C) and (not IsComponentLocked(C)) then
      begin
        if DeepNestingOnly then
          IsMatch := TreeNode.Level >= DeepHierarchyLevel
        else
          IsMatch := IsDefaultComponentName(C) or (TreeNode.Level >= DeepHierarchyLevel);

        if IsMatch and (NewSelection.IndexOf(C) = -1) then
          NewSelection.Add(C);
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectDefaultNamedClick(Sender: TObject);
begin
  SelectDefaultNamedOrDeepComponents(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectShadowCastersAndReceivers(const ShadowLightsOnly: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  IsMatch: Boolean;
begin
  if DesignRoot = nil then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if (TreeNode.Data <> nil) and (TObject(TreeNode.Data) is TComponent) then
      begin
        C := TComponent(TreeNode.Data);
        if (C <> DesignRoot) and (not (csSubComponent in C.ComponentStyle)) and
           (not (C is TCastleToolTransform)) and (not IsComponentLocked(C)) then
        begin
          IsMatch := false;
          if C is TCastlePunctualLight then
          begin
            IsMatch := TCastlePunctualLight(C).Exists and TCastlePunctualLight(C).Shadows;
          end else
          if (not ShadowLightsOnly) and (C is TCastleTransform) then
          begin
            T := TCastleTransform(C);
            if T.Exists then
            begin
              if not T.CastShadows then
                IsMatch := true
              else if (C is TCastleScene) and (not TCastleScene(C).ReceiveShadowVolumes) then
                IsMatch := true;
            end;
          end;

          if IsMatch and (NewSelection.IndexOf(C) = -1) then
            NewSelection.Add(C);
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectShadowAuditClick(Sender: TObject);
begin
  SelectShadowCastersAndReceivers(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectPhysicsMisconfigurations(const MissingColliderOnly: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  C: TComponent;
  T: TCastleTransform;
  HasRigidBody, HasCollider, HasNonUniformOrDegenerateScale, IsMatch: Boolean;
begin
  if DesignRoot = nil then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if (TreeNode.Data <> nil) and (TObject(TreeNode.Data) is TComponent) then
      begin
        C := TComponent(TreeNode.Data);
        if (C is TCastleTransform) and (C <> DesignRoot) and
           (not (C is TCastleAbstractRootTransform)) and
           (not (csSubComponent in C.ComponentStyle)) and
           (not (C is TCastleToolTransform)) and (not IsComponentLocked(C)) then
        begin
          T := TCastleTransform(C);
          if T.Exists then
          begin
            HasRigidBody := T.FindBehavior(TCastleRigidBody) <> nil;
            HasCollider := T.FindBehavior(TCastleCollider) <> nil;
            if MissingColliderOnly then
              IsMatch := HasRigidBody and (not HasCollider)
            else
            begin
              HasNonUniformOrDegenerateScale :=
                (T.Scale.X <= 1e-4) or (T.Scale.Y <= 1e-4) or (T.Scale.Z <= 1e-4) or
                (not SameValue(T.Scale.X, T.Scale.Y, 1e-3)) or
                (not SameValue(T.Scale.Y, T.Scale.Z, 1e-3));
              IsMatch :=
                (HasRigidBody <> HasCollider) or
                (HasCollider and HasNonUniformOrDegenerateScale);
            end;

            if IsMatch and (NewSelection.IndexOf(T) = -1) then
              NewSelection.Add(T);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectPhysicsAuditClick(Sender: TObject);
begin
  SelectPhysicsMisconfigurations(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectNegativeScaleTransforms(const OddMirroredOnly: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  Obj: TObject;
  T: TCastleTransform;
  S: TVector3;
  HasNonPositiveAxis, HasNegativeDet, IsMatch: Boolean;
begin
  if DesignOwner = nil then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if TreeNode.Data <> nil then
      begin
        Obj := TObject(TreeNode.Data);
        if (Obj is TCastleTransform) and
           (Obj <> FDesignRoot) and
           (not (csSubComponent in TComponent(Obj).ComponentStyle)) and
           (not IsComponentLocked(TComponent(Obj))) then
        begin
          T := TCastleTransform(Obj);
          if T.Exists then
          begin
            S := T.Scale;
            HasNonPositiveAxis := (S.X <= 1e-5) or (S.Y <= 1e-5) or (S.Z <= 1e-5);
            HasNegativeDet := (S.X * S.Y * S.Z) < -1e-7;
            if OddMirroredOnly then
              IsMatch := HasNegativeDet
            else
              IsMatch := HasNonPositiveAxis or HasNegativeDet;

            if IsMatch and (NewSelection.IndexOf(T) = -1) then
              NewSelection.Add(T);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectNegativeScaleClick(Sender: TObject);
begin
  SelectNegativeScaleTransforms(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectFractionalUserInterfaces(const SnapToWholePixels: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  Obj: TObject;
  UI: TCastleUserInterface;
  HasFracTrans, HasFracSize: Boolean;
  SnappedCount: Integer;
begin
  if DesignOwner = nil then Exit;

  NewSelection := TComponentList.Create(false);
  SnappedCount := 0;
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if TreeNode.Data <> nil then
      begin
        Obj := TObject(TreeNode.Data);
        if (Obj is TCastleUserInterface) and
           (not (Obj is TCastleTransform)) and
           (Obj <> FDesignRoot) and
           (not (csSubComponent in TComponent(Obj).ComponentStyle)) and
           (not IsComponentLocked(TComponent(Obj))) then
        begin
          UI := TCastleUserInterface(Obj);
          if UI.Exists then
          begin
            HasFracTrans :=
              (Abs(UI.Translation.X - Round(UI.Translation.X)) > 0.01) or
              (Abs(UI.Translation.Y - Round(UI.Translation.Y)) > 0.01);
            HasFracSize :=
              ((UI.Width > 0) and (Abs(UI.Width - Round(UI.Width)) > 0.01)) or
              ((UI.Height > 0) and (Abs(UI.Height - Round(UI.Height)) > 0.01));

            if HasFracTrans or HasFracSize then
            begin
              if NewSelection.IndexOf(UI) = -1 then
                NewSelection.Add(UI);
              if SnapToWholePixels then
              begin
                UI.Translation := Vector2(Round(UI.Translation.X), Round(UI.Translation.Y));
                if UI.Width > 0 then
                  UI.Width := Round(UI.Width);
                if UI.Height > 0 then
                  UI.Height := Round(UI.Height);
                Inc(SnappedCount);
              end;
            end;
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
    begin
      SetSelected(NewSelection);
      if SnappedCount > 0 then
        ModifiedOutsideObjectInspector(
          Format('Snap %d fractional-pixel UI control(s) to whole pixels', [SnappedCount]), ucHigh);
    end;
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIFractionalClick(Sender: TObject);
begin
  SelectFractionalUserInterfaces(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectMultiViewportCameras(const SecondaryOnly: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  Obj: TObject;
  V: TCastleViewport;
  Cam: TCastleCamera;
  IsMatch: Boolean;
begin
  if DesignOwner = nil then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if TreeNode.Data <> nil then
      begin
        Obj := TObject(TreeNode.Data);
        if (Obj is TComponent) and
           (Obj <> FDesignRoot) and
           (not (csSubComponent in TComponent(Obj).ComponentStyle)) and
           (not IsComponentLocked(TComponent(Obj))) then
        begin
          IsMatch := false;
          if Obj is TCastleViewport then
          begin
            V := TCastleViewport(Obj);
            if V.Exists then
            begin
              if SecondaryOnly then
                IsMatch := not V.FullSize
              else
                IsMatch := true;
            end;
          end else
          if Obj is TCastleCamera then
          begin
            Cam := TCastleCamera(Obj);
            if Cam.Exists then
            begin
              if SecondaryOnly then
                IsMatch := (CurrentViewport = nil) or (CurrentViewport.Camera <> Cam)
              else
                IsMatch := true;
            end;
          end;

          if IsMatch and (NewSelection.IndexOf(TComponent(Obj)) = -1) then
            NewSelection.Add(TComponent(Obj));
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectMultiViewportsClick(Sender: TObject);
begin
  SelectMultiViewportCameras(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectClippedAndMaskedUserInterfaces(const ClipChildrenOnly: Boolean);
var
  NewSelection: TComponentList;
  TreeNode: TTreeNode;
  Obj: TObject;
  UI: TCastleUserInterface;
  IsMatch: Boolean;
begin
  if FDesignRoot = nil then Exit;

  NewSelection := TComponentList.Create(false);
  try
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if TreeNode.Data <> nil then
      begin
        Obj := TObject(TreeNode.Data);
        if (Obj is TCastleUserInterface) and
           (Obj <> FDesignRoot) and
           (not (csSubComponent in TComponent(Obj).ComponentStyle)) and
           (not IsComponentLocked(TComponent(Obj))) then
        begin
          UI := TCastleUserInterface(Obj);
          if UI.Exists then
          begin
            if ClipChildrenOnly then
              IsMatch := UI.ClipChildren
            else
              IsMatch := UI.ClipChildren or (UI is TCastleScrollViewCustom);

            if IsMatch and (NewSelection.IndexOf(UI) = -1) then
              NewSelection.Add(UI);
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectUIClippedClick(Sender: TObject);
begin
  SelectClippedAndMaskedUserInterfaces(ssShift in GetKeyShiftState);
end;

function TDesignFrame.IsComponentFavorite(const C: TComponent): Boolean;
begin
  Result := (C <> nil) and (FFavoriteComponents <> nil) and
            (FFavoriteComponents.IndexOf(C) <> -1);
end;

procedure TDesignFrame.ToggleSelectedFavorite;
var
  Selected: TComponentList;
  SelectedCount, I: Integer;
  C: TComponent;
  MakeFav: Boolean;
begin
  if FFavoriteComponents = nil then Exit;
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;
    MakeFav := false;
    for I := 0 to SelectedCount - 1 do
      if not IsComponentFavorite(Selected[I]) then
      begin
        MakeFav := true;
        Break;
      end;

    for I := 0 to SelectedCount - 1 do
    begin
      C := Selected[I];
      if C = nil then Continue;
      if MakeFav then
      begin
        if FFavoriteComponents.IndexOf(C) = -1 then
          FFavoriteComponents.Add(C);
      end else
        FFavoriteComponents.Remove(C);
    end;
    ControlsTree.Invalidate;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.SelectFavoriteComponents;
var
  NewSelection: TComponentList;
  I: Integer;
begin
  if (FFavoriteComponents = nil) or (FFavoriteComponents.Count = 0) then Exit;
  NewSelection := TComponentList.Create(false);
  try
    for I := 0 to FFavoriteComponents.Count - 1 do
      if (FFavoriteComponents[I] <> nil) and Selectable(FFavoriteComponents[I]) and
         (not IsComponentLocked(FFavoriteComponents[I])) then
        NewSelection.Add(FFavoriteComponents[I]);
    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemToggleFavoriteClick(Sender: TObject);
begin
  ToggleSelectedFavorite;
end;

procedure TDesignFrame.MenuTreeViewItemSelectFavoritesClick(Sender: TObject);
begin
  SelectFavoriteComponents;
end;

procedure TDesignFrame.UpdateSnapPresetButtonCaption;
var
  TSnap, RSnapDeg, SSnap: Single;
begin
  if (ButtonSnapPreset = nil) or (TransformManipulate = nil) then Exit;
  TSnap := TransformManipulate.TranslateSnap;
  RSnapDeg := RadToDeg(TransformManipulate.RotateSnap);
  SSnap := TransformManipulate.ScaleSnap;

  if (TSnap <= 0.0) and (RSnapDeg <= 0.0) and (SSnap <= 0.0) then
    ButtonSnapPreset.Caption := 'Snap: Off'
  else
    ButtonSnapPreset.Caption := Format('G:%s R:%.0f° S:%s', [
       FloatToStr(SimpleRoundTo(TSnap, -2)),
      RSnapDeg,
      FloatToStr(SimpleRoundTo(SSnap, -2))
    ]);
end;

procedure TDesignFrame.CycleSnapPreset(const SnapKind: Integer);
const
  GridPresets: array[0..7] of Single = (0.0, 0.25, 0.5, 1.0, 5.0, 10.0, 50.0, 100.0);
  AnglePresets: array[0..6] of Single = (0.0, 5.0, 10.0, 15.0, 30.0, 45.0, 90.0);
  ScalePresets: array[0..5] of Single = (0.0, 0.05, 0.1, 0.25, 0.5, 1.0);
var
  CurVal, NextVal: Single;
  I: Integer;
begin
  if TransformManipulate = nil then Exit;

  if SnapKind = 1 then
  begin
    { Shift-click: cycle Rotation Angle Snap }
    CurVal := RadToDeg(TransformManipulate.RotateSnap);
    NextVal := AnglePresets[0];
    for I := 0 to High(AnglePresets) do
      if AnglePresets[I] > CurVal + 0.1 then
      begin
        NextVal := AnglePresets[I];
        Break;
      end;
    TransformManipulate.RotateSnap := DegToRad(NextVal);
  end else
  if SnapKind = 2 then
  begin
    { Ctrl-click: cycle Scale Snap }
    CurVal := TransformManipulate.ScaleSnap;
    NextVal := ScalePresets[0];
    for I := 0 to High(ScalePresets) do
      if ScalePresets[I] > CurVal + 0.001 then
      begin
        NextVal := ScalePresets[I];
        Break;
      end;
    TransformManipulate.ScaleSnap := NextVal;
  end else
  begin
    { Normal click: cycle Translation Grid Snap }
    CurVal := TransformManipulate.TranslateSnap;
    NextVal := GridPresets[0];
    for I := 0 to High(GridPresets) do
      if GridPresets[I] > CurVal + 0.01 then
      begin
        NextVal := GridPresets[I];
        Break;
      end;
    if SpinEditSnap3D <> nil then
      SpinEditSnap3D.Value := NextVal
    else
      TransformManipulate.TranslateSnap := NextVal;
  end;

  UpdateSnapPresetButtonCaption;
end;

procedure TDesignFrame.ButtonSnapPresetClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    CycleSnapPreset(1)
  else if ssCtrl in ShiftState then
    CycleSnapPreset(2)
  else
    CycleSnapPreset(0);
end;

procedure TDesignFrame.ShowParametricArrangePresetDialog;
var
  Dialog: TForm;
  LblInfo: TLabel;
  ComboPreset: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  PresetIdx: Integer;
begin
  if (TransformManipulate = nil) or (TransformManipulate.SelectedCount < 2) then
  begin
    ErrorBox('Select at least 2 unlocked TCastleTransform objects before opening Parametric Surface / Curve presets.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Parametric Surface / Curve / Deformer Presets';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 460;
    Dialog.Height := 165;
    Dialog.BorderStyle := bsDialog;

    LblInfo := TLabel.Create(Dialog);
    LblInfo.Caption := 'Choose a 3D Parametric Surface, Curve, or Spatial Deformer Dialog:';
    LblInfo.Left := 16;
    LblInfo.Top := 16;
    LblInfo.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.DropDownCount := 24;
    ComboPreset.Left := 16;
    ComboPreset.Top := 42;
    ComboPreset.Width := 424;
    ComboPreset.Items.Add('01. Rose / Rhodonea Petal Curve (Ctrl+Alt+O)');
    ComboPreset.Items.Add('02. Triaxial Ellipsoid / Dome Shell (Ctrl+Alt+U)');
    ComboPreset.Items.Add('03. Spherical Spiral / Loxodrome (Ctrl+Alt+W)');
    ComboPreset.Items.Add('04. Superellipse / Squircle / Astroid Star (Ctrl+Alt+E)');
    ComboPreset.Items.Add('05. Viviani Spherical Figure-8 Curve (Ctrl+Alt+Q)');
    ComboPreset.Items.Add('06. Spirograph / Hypotrochoid / Epitrochoid (Ctrl+Alt+R)');
    ComboPreset.Items.Add('07. Mobius Strip / Twisted Ribbon (Ctrl+Alt+Y)');
    ComboPreset.Items.Add('08. Heart Curve / Cardioid Loop (Ctrl+Alt+Z)');
    ComboPreset.Items.Add('09. Lemniscate of Bernoulli Infinity Loop (Ctrl+Alt+'')');
    ComboPreset.Items.Add('10. Toroidal Solenoid / Helical Coil (Ctrl+Alt+[)');
    ComboPreset.Items.Add('11. Butterfly Curve (Ctrl+Alt+.)');
    ComboPreset.Items.Add('12. Clelie Spherical Rosette Orbit (Ctrl+Alt+/)');
    ComboPreset.Items.Add('13. Trefoil / Figure-Eight Knot Curve (Ctrl+Alt+-)');
    ComboPreset.Items.Add('14. Geodesic Latitude-Tier Dome (Ctrl+Alt+=)');
    ComboPreset.Items.Add('15. Cycloid Star (Hypocycloid / Epicycloid) (Ctrl+Alt+4)');
    ComboPreset.Items.Add('16. Hyperboloid of One Sheet / Cooling Tower (Ctrl+Alt+6)');
    ComboPreset.Items.Add('17. Cassini Oval / Pinched Peanut Loop (Ctrl+Alt+9)');
    ComboPreset.Items.Add('18. Catenoid Minimal Surface Shell (Ctrl+Alt+Shift+C)');
    ComboPreset.Items.Add('19. Spherical Hippopede / Tennis-Ball Seam (Ctrl+Alt+Shift+P)');
    ComboPreset.Items.Add('20. Helicoid Minimal Surface / Screw Ramp (Ctrl+Alt+Shift+H)');
    ComboPreset.Items.Add('21. Enneper Minimal Saddle Surface (Ctrl+Alt+Shift+E)');
    ComboPreset.Items.Add('22. Gear-Tooth / Battlement Crenellation Ring (Ctrl+Alt+Shift+G)');
    ComboPreset.Items.Add('23. Klein Bottle Figure-8 Immersion (Ctrl+Alt+Shift+K)');
    ComboPreset.Items.Add('24. Fermat Spiral / Barred Galaxy Pinwheel (Ctrl+Alt+Shift+F)');
    ComboPreset.Items.Add('25. Dini Pseudospherical Twisted Horn (Ctrl+Alt+Shift+T)');
    ComboPreset.Items.Add('26. Euler / Cornu Clothoid S-Curve Spiral (Ctrl+Alt+Shift+L)');
    ComboPreset.Items.Add('27. Schoen Gyroid / Schwarz P TPMS Deform (Ctrl+Alt+Shift+M)');
    ComboPreset.Items.Add('28. Jakob Steiner Roman Projective Surface (Ctrl+Alt+Shift+R)');
    ComboPreset.Items.Add('29. Cochleoid Snail-Shell Spiral Curve (Ctrl+Alt+Shift+A)');
    ComboPreset.Items.Add('30. Scherk Minimal Surface / Saddle Tower Deform (Ctrl+Alt+Shift+J)');
    ComboPreset.Items.Add('31. Werner Boy''s Projective Surface (Ctrl+Alt+Shift+X)');
    ComboPreset.Items.Add('32. Bicorn Cocked-Hat / Piriform Teardrop (Ctrl+Alt+Shift+Y)');
    ComboPreset.Items.Add('33. Inverse Stereographic Conformal Sphere Deform (Ctrl+Alt+Shift+'')');
    ComboPreset.Items.Add('34. Catalan Minimal Surface / Cycloidal Ribbon (Ctrl+Alt+Shift+[)');
    ComboPreset.Items.Add('35. Cylindrical Harmonic / Crown Wave Ring (Ctrl+Alt+Shift+])');
    ComboPreset.Items.Add('36. Dupin Cyclide / Asymmetric Horn Torus (Ctrl+Alt+Shift+,)');
    ComboPreset.Items.Add('37. Edmond Bour Minimal Surface (Ctrl+Alt+Shift+.)');
    ComboPreset.Items.Add('38. Pascal Limacon / Trisectrix Inner-Loop (Ctrl+Alt+Shift+/)');
    ComboPreset.Items.Add('39. Henneberg Non-Orientable Minimal Surface (Ctrl+Alt+Shift+=)');
    ComboPreset.Items.Add('40. Spherical Epicycloid / Cam-Follower Seam (Ctrl+Alt+Shift+~)');
    ComboPreset.Items.Add('41. Henry Fox Talbot Negative-Pedal Curve (Ctrl+Alt+Shift+1)');
    ComboPreset.Items.Add('42. Theodor Kuen Pseudospherical Surface (Ctrl+Alt+Shift+2)');
    ComboPreset.Items.Add('43. Herbert Richmond Planar-End Minimal Surface (Ctrl+Alt+Shift+3)');
    ComboPreset.Items.Add('44. Devil''s Curve / Maltese Cross Lemniscate (Ctrl+Alt+Shift+4)');
    ComboPreset.Items.Add('45. Julius Plucker Ruled Conoid Surface (Ctrl+Alt+Shift+6)');
    ComboPreset.Items.Add('46. Alan Barr Superellipsoid / Lame Surface (Ctrl+Alt+Shift+7)');
    ComboPreset.Items.Add('47. Gerono Figure-Eight Lemniscate / Besace Curve (Ctrl+Alt+Shift+8)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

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
    BtnOk.Caption := 'Configure Preset...';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      PresetIdx := ComboPreset.ItemIndex
    else
      PresetIdx := -1;
  finally
    FreeAndNil(Dialog);
  end;

  case PresetIdx of
    0: ShowArrangeInRoseCurveDialog;
    1: ShowArrangeOnEllipsoidDialog;
    2: ShowArrangeInSphericalSpiralDialog;
    3: ShowArrangeInSuperellipseDialog;
    4: ShowArrangeInVivianiCurveDialog;
    5: ShowArrangeInSpirographDialog;
    6: ShowArrangeInMobiusStripDialog;
    7: ShowArrangeInCardioidOrHeartDialog;
    8: ShowArrangeInLemniscateDialog;
    9: ShowArrangeInTorusHelixDialog;
    10: ShowArrangeInButterflyCurveDialog;
    11: ShowArrangeInClelieCurveDialog;
    12: ShowArrangeInKnotCurveDialog;
    13: ShowArrangeInGeodesicDomeDialog;
    14: ShowArrangeInCycloidDialog;
    15: ShowArrangeOnHyperboloidDialog;
    16: ShowArrangeInCassiniOvalDialog;
    17: ShowArrangeOnCatenoidDialog;
    18: ShowArrangeInHippopedeDialog;
    19: ShowArrangeOnHelicoidDialog;
    20: ShowArrangeOnEnneperSurfaceDialog;
    21: ShowArrangeInGearWheelDialog;
    22: ShowArrangeOnKleinBottleDialog;
    23: ShowArrangeInFermatSpiralDialog;
    24: ShowArrangeOnDiniSurfaceDialog;
    25: ShowArrangeInCornuSpiralDialog;
    26: ShowGyroidDeformSelectionDialog;
    27: ShowArrangeOnRomanSurfaceDialog;
    28: ShowArrangeInCochleoidDialog;
    29: ShowScherkDeformSelectionDialog;
    30: ShowArrangeOnBoysSurfaceDialog;
    31: ShowArrangeInBicornCurveDialog;
    32: ShowStereographicDeformSelectionDialog;
    33: ShowArrangeOnCatalanSurfaceDialog;
    34: ShowArrangeInCylindricalHarmonicDialog;
    35: ShowArrangeOnDupinCyclideDialog;
    36: ShowArrangeOnBourSurfaceDialog;
    37: ShowArrangeInLimaconCurveDialog;
    38: ShowArrangeOnHennebergSurfaceDialog;
    39: ShowArrangeOnSphericalEpicycloidDialog;
    40: ShowArrangeInTalbotCurveDialog;
    41: ShowArrangeOnKuenSurfaceDialog;
    42: ShowArrangeOnRichmondSurfaceDialog;
    43: ShowArrangeInDevilsCurveDialog;
    44: ShowArrangeOnPluckerConoidDialog;
    45: ShowArrangeOnSuperellipsoidDialog;
    46: ShowArrangeInGeronoLemniscateDialog;
  end;
end;

procedure TDesignFrame.ButtonParametricPresetClick(Sender: TObject);
begin
  ShowParametricArrangePresetDialog;
end;

procedure TDesignFrame.ShowSceneAssetStatisticsDialog;
var
  Dialog: TForm;
  MemoReport: TMemo;
  BottomPanel: TPanel;
  BtnSelectIssues, BtnClose: TButton;
  IssueComponents: TComponentList;
  UrlCounts: TStringList;
  TreeNode: TTreeNode;
  Obj: TObject;
  C: TComponent;
  T: TCastleTransform;
  S: TCastleScene;
  UI: TCastleUserInterface;
  TotalComponents, TotalTransforms, TotalScenes, TotalPrimitives,
  TotalLights, TotalCameras, TotalBehaviors, TotalUI,
  HiddenCount, LockedCount, FavCount, MissingUrlCount, EmptyTransformCount,
  NonUniformScaleCount: Integer;
  TotalVertices, TotalTriangles: QWord;
  UrlStr, StatusStr: String;
  UrlIdx, I: Integer;
  SelectFlagged: Boolean;
begin
  if FDesignRoot = nil then Exit;

  IssueComponents := TComponentList.Create(false);
  UrlCounts := TStringList.Create;
  Dialog := TForm.CreateNew(Self);
  try
    TotalComponents := 0;
    TotalTransforms := 0;
    TotalScenes := 0;
    TotalPrimitives := 0;
    TotalLights := 0;
    TotalCameras := 0;
    TotalBehaviors := 0;
    TotalUI := 0;
    HiddenCount := 0;
    LockedCount := 0;
    FavCount := 0;
    MissingUrlCount := 0;
    EmptyTransformCount := 0;
    NonUniformScaleCount := 0;
    TotalVertices := 0;
    TotalTriangles := 0;

    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      if TreeNode.Data <> nil then
      begin
        Obj := TObject(TreeNode.Data);
        if (Obj is TComponent) and (not (csSubComponent in TComponent(Obj).ComponentStyle)) then
        begin
          C := TComponent(Obj);
          Inc(TotalComponents);
          if IsComponentLocked(C) then Inc(LockedCount);
          if IsComponentFavorite(C) then Inc(FavCount);

          if C is TCastleTransform then
          begin
            T := TCastleTransform(C);
            Inc(TotalTransforms);
            if not T.Exists then Inc(HiddenCount);
            if not (SameValue(T.Scale.X, T.Scale.Y, 0.001) and SameValue(T.Scale.Y, T.Scale.Z, 0.001)) then
              Inc(NonUniformScaleCount);

            if T is TCastleScene then
            begin
              S := TCastleScene(T);
              Inc(TotalScenes);
              TotalVertices := TotalVertices + S.VerticesCount;
              TotalTriangles := TotalTriangles + S.TrianglesCount;
            end else
            if T is TCastleAbstractPrimitive then
              Inc(TotalPrimitives)
            else
            if T is TCastleAbstractLight then
              Inc(TotalLights)
            else
            if T is TCastleCamera then
              Inc(TotalCameras)
            else
            if (T.ClassType = TCastleTransform) and (T.Count = 0) and (T.BehaviorsCount = 0) and (T <> FDesignRoot) then
            begin
              Inc(EmptyTransformCount);
              if IssueComponents.IndexOf(T) = -1 then
                IssueComponents.Add(T);
            end;
          end else
          if C is TCastleUserInterface then
          begin
            UI := TCastleUserInterface(C);
            Inc(TotalUI);
            if not UI.Exists then Inc(HiddenCount);
          end else
          if C is TCastleBehavior then
            Inc(TotalBehaviors);

          UrlStr := Trim(GetComponentAssetUrl(C));
          if UrlStr <> '' then
          begin
            UrlIdx := UrlCounts.IndexOfName(UrlStr);
            if UrlIdx = -1 then
              UrlCounts.Add(UrlStr + '=1')
            else
              UrlCounts.ValueFromIndex[UrlIdx] := IntToStr(StrToIntDef(UrlCounts.ValueFromIndex[UrlIdx], 0) + 1);

            if not URIFileExists(UrlStr) then
            begin
              Inc(MissingUrlCount);
              if IssueComponents.IndexOf(C) = -1 then
                IssueComponents.Add(C);
            end;
          end;
        end;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    Dialog.Caption := 'Scene & Asset Statistics / Map Check Audit (Alt+A)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 620;
    Dialog.Height := 480;
    Dialog.BorderStyle := bsSizeable;

    MemoReport := TMemo.Create(Dialog);
    MemoReport.Align := alClient;
    MemoReport.BorderSpacing.Around := 8;
    MemoReport.ReadOnly := true;
    MemoReport.ScrollBars := ssAutoBoth;
    MemoReport.Font.Name := 'Monospace';
    MemoReport.Parent := Dialog;

    MemoReport.Lines.BeginUpdate;
    try
      MemoReport.Lines.Add('=== SCENE & HIERARCHY STATISTICS ===');
      MemoReport.Lines.Add(Format('Root Component       : %s (%s)', [FDesignRoot.Name, FDesignRoot.ClassName]));
      MemoReport.Lines.Add(Format('Total Components     : %d', [TotalComponents]));
      MemoReport.Lines.Add(Format('  3D Transforms      : %d (Scenes: %d, Primitives: %d, Lights: %d, Cameras: %d)',
        [TotalTransforms, TotalScenes, TotalPrimitives, TotalLights, TotalCameras]));
      MemoReport.Lines.Add(Format('  2D UI Controls     : %d', [TotalUI]));
      MemoReport.Lines.Add(Format('  Behaviors          : %d', [TotalBehaviors]));
      MemoReport.Lines.Add(Format('  Starred [★] / Lock : %d Starred, %d Locked, %d Hidden',
        [FavCount, LockedCount, HiddenCount]));
      MemoReport.Lines.Add('');
      MemoReport.Lines.Add('=== 3D GEOMETRY BUDGET (TCastleScene) ===');
      MemoReport.Lines.Add(Format('Total Vertices       : %d', [TotalVertices]));
      MemoReport.Lines.Add(Format('Total Triangles      : %d', [TotalTriangles]));
      MemoReport.Lines.Add('');
      MemoReport.Lines.Add(Format('=== ASSET URL REFERENCES (%d Unique URLs) ===', [UrlCounts.Count]));
      if UrlCounts.Count = 0 then
        MemoReport.Lines.Add('  (No external asset URLs referenced)')
      else
        for I := 0 to UrlCounts.Count - 1 do
        begin
          UrlStr := UrlCounts.Names[I];
          if URIFileExists(UrlStr) then
            StatusStr := '[OK]'
          else
            StatusStr := '[MISSING!]';
          MemoReport.Lines.Add(Format('  %s (%sx) %s', [StatusStr, UrlCounts.ValueFromIndex[I], UrlStr]));
        end;
      MemoReport.Lines.Add('');
      MemoReport.Lines.Add('=== MAP CHECK / HEALTH AUDIT ===');
      MemoReport.Lines.Add(Format('  Missing / Broken Asset URLs : %d', [MissingUrlCount]));
      MemoReport.Lines.Add(Format('  Empty Leaf TCastleTransforms: %d', [EmptyTransformCount]));
      MemoReport.Lines.Add(Format('  Non-Uniformly Scaled 3D     : %d', [NonUniformScaleCount]));
    finally
      MemoReport.Lines.EndUpdate;
    end;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.Default := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnSelectIssues := TButton.Create(Dialog);
    BtnSelectIssues.Caption := Format('Select %d Flagged Issue(s)', [IssueComponents.Count]);
    BtnSelectIssues.Enabled := IssueComponents.Count > 0;
    BtnSelectIssues.ModalResult := mrOk;
    BtnSelectIssues.AutoSize := true;
    BtnSelectIssues.Align := alRight;
    BtnSelectIssues.BorderSpacing.Around := 6;
    BtnSelectIssues.Parent := BottomPanel;

    SelectFlagged := (Dialog.ShowModal = mrOk) and (IssueComponents.Count > 0);
    if SelectFlagged then
      SetSelected(IssueComponents);
  finally
    FreeAndNil(Dialog);
    FreeAndNil(UrlCounts);
    FreeAndNil(IssueComponents);
  end;
end;

procedure TDesignFrame.ButtonSceneStatsClick(Sender: TObject);
begin
  ShowSceneAssetStatisticsDialog;
end;

procedure TDesignFrame.MenuTreeViewItemSceneStatsClick(Sender: TObject);
begin
  ShowSceneAssetStatisticsDialog;
end;

procedure TDesignFrame.ShowBulkPropertyMatrixDialog;
var
  Selected: TComponentList;
  SelectedCount, I, AppliedCount: Integer;
  Dialog: TForm;
  TopPanel, BottomPanel: TPanel;
  LblProp, LblVal, LblMatrix: TLabel;
  ComboProp: TComboBox;
  EditVal: TEdit;
  MemoMatrix: TMemo;
  BtnApply, BtnCancel: TButton;
  C: TComponent;
  T: TCastleTransform;
  UI: TCastleUserInterface;
  PropName, ValStr, PosStr, SizeStr, UrlStr, ExistsStr: String;
  FloatVal: Single;
  IntVal: Integer;
  BoolVal: Boolean;
  Vec3Val: TVector3;
  Vec4Val: TVector4;
  PropInfo: PPropInfo;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then
    begin
      ErrorBox('Select one or more components in the Hierarchy or Viewport before opening the Property Matrix.');
      Exit;
    end;

    Dialog := TForm.CreateNew(Self);
    try
      Dialog.Caption := Format('Property Matrix / Bulk Multi-Component Edit (%d Selected) (Alt+B)', [SelectedCount]);
      Dialog.Position := poMainFormCenter;
      Dialog.Width := 680;
      Dialog.Height := 460;
      Dialog.BorderStyle := bsSizeable;

      TopPanel := TPanel.Create(Dialog);
      TopPanel.Align := alTop;
      TopPanel.Height := 76;
      TopPanel.BevelOuter := bvNone;
      TopPanel.Parent := Dialog;

      LblProp := TLabel.Create(Dialog);
      LblProp.Caption := 'Property to Bulk-Set:';
      LblProp.Left := 12;
      LblProp.Top := 12;
      LblProp.Parent := TopPanel;

      ComboProp := TComboBox.Create(Dialog);
      ComboProp.Left := 150;
      ComboProp.Top := 8;
      ComboProp.Width := 210;
      ComboProp.Items.Add('Exists (true / false)');
      ComboProp.Items.Add('Url (asset path)');
      ComboProp.Items.Add('Tag (integer)');
      ComboProp.Items.Add('Translation (X Y Z)');
      ComboProp.Items.Add('Scale (uniform or X Y Z)');
      ComboProp.Items.Add('Rotation (X Y Z AngleDeg)');
      ComboProp.Items.Add('Width (2D UI)');
      ComboProp.Items.Add('Height (2D UI)');
      ComboProp.Items.Add('FullSize (true / false)');
      ComboProp.Items.Add('ClipChildren (true / false)');
      ComboProp.Items.Add('CastShadows (true / false)');
      ComboProp.Items.Add('Pickable (true / false)');
      ComboProp.Items.Add('Collides (true / false)');
      ComboProp.ItemIndex := 0;
      ComboProp.Parent := TopPanel;

      LblVal := TLabel.Create(Dialog);
      LblVal.Caption := 'New Value:';
      LblVal.Left := 372;
      LblVal.Top := 12;
      LblVal.Parent := TopPanel;

      EditVal := TEdit.Create(Dialog);
      EditVal.Left := 448;
      EditVal.Top := 8;
      EditVal.Width := 216;
      EditVal.Text := 'true';
      EditVal.Parent := TopPanel;

      LblMatrix := TLabel.Create(Dialog);
      LblMatrix.Caption := 'Selected Components Property Matrix Summary (you can also type any published RTTI property name above):';
      LblMatrix.Left := 12;
      LblMatrix.Top := 48;
      LblMatrix.Parent := TopPanel;

      MemoMatrix := TMemo.Create(Dialog);
      MemoMatrix.Align := alClient;
      MemoMatrix.BorderSpacing.Around := 8;
      MemoMatrix.ReadOnly := true;
      MemoMatrix.ScrollBars := ssAutoBoth;
      MemoMatrix.Font.Name := 'Monospace';
      MemoMatrix.Parent := Dialog;

      MemoMatrix.Lines.BeginUpdate;
      try
        MemoMatrix.Lines.Add(Format('%-22s | %-22s | %-6s | %-24s | %-20s | %s',
          ['Name', 'Class', 'Exists', 'Translation / Pos', 'Scale / Size', 'Asset URL']));
        MemoMatrix.Lines.Add(StringOfChar('-', 115));
        for I := 0 to SelectedCount - 1 do
        begin
          C := Selected[I];
          ExistsStr := 'n/a';
          PosStr := '-';
          SizeStr := '-';
          UrlStr := GetComponentAssetUrl(C);
          if C is TCastleTransform then
          begin
            T := TCastleTransform(C);
            ExistsStr := BoolToStr(T.Exists, 'true', 'false');
            PosStr := Format('%.2f, %.2f, %.2f', [T.Translation.X, T.Translation.Y, T.Translation.Z]);
            SizeStr := Format('%.2f, %.2f, %.2f', [T.Scale.X, T.Scale.Y, T.Scale.Z]);
          end else
          if C is TCastleUserInterface then
          begin
            UI := TCastleUserInterface(C);
            ExistsStr := BoolToStr(UI.Exists, 'true', 'false');
            PosStr := Format('%.1f, %.1f', [UI.Translation.X, UI.Translation.Y]);
            SizeStr := Format('%.1f x %.1f', [UI.Width, UI.Height]);
          end;
          MemoMatrix.Lines.Add(Format('%-22s | %-22s | %-6s | %-24s | %-20s | %s',
            [C.Name, C.ClassName, ExistsStr, PosStr, SizeStr, UrlStr]));
        end;
      finally
        MemoMatrix.Lines.EndUpdate;
      end;

      BottomPanel := TPanel.Create(Dialog);
      BottomPanel.Align := alBottom;
      BottomPanel.AutoSize := true;
      BottomPanel.BevelOuter := bvNone;
      BottomPanel.Parent := Dialog;

      BtnCancel := TButton.Create(Dialog);
      BtnCancel.Caption := 'Close';
      BtnCancel.Cancel := true;
      BtnCancel.ModalResult := mrCancel;
      BtnCancel.Align := alRight;
      BtnCancel.BorderSpacing.Around := 6;
      BtnCancel.Parent := BottomPanel;

      BtnApply := TButton.Create(Dialog);
      BtnApply.Caption := Format('Apply to %d Selected', [SelectedCount]);
      BtnApply.Default := true;
      BtnApply.ModalResult := mrOk;
      BtnApply.AutoSize := true;
      BtnApply.Align := alRight;
      BtnApply.BorderSpacing.Around := 6;
      BtnApply.Parent := BottomPanel;

      if Dialog.ShowModal = mrOk then
      begin
        PropName := Trim(ComboProp.Text);
        if Pos(' ', PropName) > 0 then
          PropName := Trim(Copy(PropName, 1, Pos(' ', PropName) - 1));
        ValStr := Trim(EditVal.Text);
        BoolVal := SameText(ValStr, 'true') or SameText(ValStr, '1') or SameText(ValStr, 'yes');
        AppliedCount := 0;

        for I := 0 to SelectedCount - 1 do
        begin
          C := Selected[I];
          if IsComponentLocked(C) then Continue;

          if SameText(PropName, 'Translation') and (C is TCastleTransform) then
          begin
            Vec3Val := Vector3FromStr(ValStr);
            TCastleTransform(C).Translation := Vec3Val;
            Inc(AppliedCount);
          end else
          if SameText(PropName, 'Scale') and (C is TCastleTransform) then
          begin
            if TryStrToFloatDot(ValStr, FloatVal) then
              TCastleTransform(C).Scale := Vector3(FloatVal, FloatVal, FloatVal)
            else
              TCastleTransform(C).Scale := Vector3FromStr(ValStr);
            Inc(AppliedCount);
          end else
          if SameText(PropName, 'Rotation') and (C is TCastleTransform) then
          begin
            Vec4Val := Vector4FromStr(ValStr);
            Vec4Val.W := DegToRad(Vec4Val.W);
            TCastleTransform(C).Rotation := Vec4Val;
            Inc(AppliedCount);
          end else
          begin
            PropInfo := GetPropInfo(C.ClassInfo, PropName);
            if PropInfo <> nil then
            begin
              case PropInfo^.PropType^.Kind of
                tkBool:
                  begin
                    SetOrdProp(C, PropInfo, Ord(BoolVal));
                    Inc(AppliedCount);
                  end;
                tkInteger, tkInt64, tkQWord:
                  if TryStrToInt(ValStr, IntVal) then
                  begin
                    SetOrdProp(C, PropInfo, IntVal);
                    Inc(AppliedCount);
                  end;
                tkFloat:
                  if TryStrToFloatDot(ValStr, FloatVal) then
                  begin
                    SetFloatProp(C, PropInfo, FloatVal);
                    Inc(AppliedCount);
                  end;
                tkSString, tkLString, tkAString, tkWString, tkUString:
                  begin
                    SetStrProp(C, PropInfo, ValStr);
                    Inc(AppliedCount);
                  end;
              end;
            end;
          end;
        end;

        if AppliedCount > 0 then
        begin
          ControlsTree.Invalidate;
          ModifiedOutsideObjectInspector(
            Format('Property Matrix: set %s on %d component(s)', [PropName, AppliedCount]), ucHigh);
        end;
      end;
    finally
      FreeAndNil(Dialog);
    end;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.ButtonPropertyMatrixClick(Sender: TObject);
begin
  ShowBulkPropertyMatrixDialog;
end;

procedure TDesignFrame.MenuTreeViewItemPropertyMatrixClick(Sender: TObject);
begin
  ShowBulkPropertyMatrixDialog;
end;

procedure TDesignFrame.ShowBatchRenameDialog;
var
  Selected, RenameTargets: TComponentList;
  SelectedCount, I, RenamedCount, StartIdx, ZeroPad, NumVal: Integer;
  Dialog: TForm;
  LblBase, LblPrefix, LblSuffix, LblFind, LblReplace, LblStart, LblPad: TLabel;
  EditBase, EditPrefix, EditSuffix, EditFind, EditReplace: TEdit;
  CheckStripDigits, CheckNumbering: TCheckBox;
  SpinStart, SpinPad: TSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  C: TComponent;
  CandidateName, BaseStr, FindStr,ReplStr, PrefixStr, SuffixStr, NumFmt: String;
  SelNode: TTreeNode;

  function StripTrailingDigitsAndUnderscore(const S: String): String;
  var
    Len: Integer;
  begin
    Result := S;
    Len := Length(Result);
    while (Len > 1) and (Result[Len] in ['0'..'9']) do
      Dec(Len);
    if (Len > 1) and (Len < Length(Result)) and (Result[Len] = '_') then
      Dec(Len);
    SetLength(Result, Len);
  end;

begin
  GetSelected(Selected, SelectedCount, false);
  RenameTargets := TComponentList.Create(false);
  try
    if Selected <> nil then
      for I := 0 to SelectedCount - 1 do
        if (Selected[I] <> nil) and RenamePossible(Selected[I]) and
           (not IsComponentLocked(Selected[I])) then
          RenameTargets.Add(Selected[I]);

    if RenameTargets.Count = 0 then
    begin
      ErrorBox('Select one or more unlocked, renamable components in the Hierarchy or Viewport before opening Batch Rename (Ctrl+F2).');
      Exit;
    end;

    Dialog := TForm.CreateNew(Self);
    try
      Dialog.Caption := Format('Batch Rename (%d Selected) (Ctrl+F2)', [RenameTargets.Count]);
      Dialog.Position := poMainFormCenter;
      Dialog.Width := 420;
      Dialog.Height := 340;
      Dialog.BorderStyle := bsDialog;

      LblBase := TLabel.Create(Dialog);
      LblBase.Caption := 'Replace Base Name (empty = keep current):';
      LblBase.Left := 16;
      LblBase.Top := 16;
      LblBase.Parent := Dialog;

      EditBase := TEdit.Create(Dialog);
      EditBase.Left := 250;
      EditBase.Top := 12;
      EditBase.Width := 150;
      EditBase.Text := '';
      EditBase.Parent := Dialog;

      LblPrefix := TLabel.Create(Dialog);
      LblPrefix.Caption := 'Add Prefix:';
      LblPrefix.Left := 16;
      LblPrefix.Top := 50;
      LblPrefix.Parent := Dialog;

      EditPrefix := TEdit.Create(Dialog);
      EditPrefix.Left := 250;
      EditPrefix.Top := 46;
      EditPrefix.Width := 150;
      EditPrefix.Text := '';
      EditPrefix.Parent := Dialog;

      LblSuffix := TLabel.Create(Dialog);
      LblSuffix.Caption := 'Add Suffix:';
      LblSuffix.Left := 16;
      LblSuffix.Top := 84;
      LblSuffix.Parent := Dialog;

      EditSuffix := TEdit.Create(Dialog);
      EditSuffix.Left := 250;
      EditSuffix.Top := 80;
      EditSuffix.Width := 150;
      EditSuffix.Text := '';
      EditSuffix.Parent := Dialog;

      LblFind := TLabel.Create(Dialog);
      LblFind.Caption := 'Find Substring:';
      LblFind.Left := 16;
      LblFind.Top := 118;
      LblFind.Parent := Dialog;

      EditFind := TEdit.Create(Dialog);
      EditFind.Left := 250;
      EditFind.Top := 114;
      EditFind.Width := 150;
      EditFind.Text := '';
      EditFind.Parent := Dialog;

      LblReplace := TLabel.Create(Dialog);
      LblReplace.Caption := 'Replace With:';
      LblReplace.Left := 16;
      LblReplace.Top := 152;
      LblReplace.Parent := Dialog;

      EditReplace := TEdit.Create(Dialog);
      EditReplace.Left := 250;
      EditReplace.Top := 148;
      EditReplace.Width := 150;
      EditReplace.Text := '';
      EditReplace.Parent := Dialog;

      CheckStripDigits := TCheckBox.Create(Dialog);
      CheckStripDigits.Caption := 'Strip existing trailing digits (e.g. Box1 -> Box)';
      CheckStripDigits.Checked := RenameTargets.Count > 1;
      CheckStripDigits.Left := 16;
      CheckStripDigits.Top := 186;
      CheckStripDigits.Parent := Dialog;

      CheckNumbering := TCheckBox.Create(Dialog);
      CheckNumbering.Caption := 'Append sequential numbering (_01, _02, ...)';
      CheckNumbering.Checked := RenameTargets.Count > 1;
      CheckNumbering.Left := 16;
      CheckNumbering.Top := 212;
      CheckNumbering.Parent := Dialog;

      LblStart := TLabel.Create(Dialog);
      LblStart.Caption := 'Start Number:';
      LblStart.Left := 16;
      LblStart.Top := 246;
      LblStart.Parent := Dialog;

      SpinStart := TSpinEdit.Create(Dialog);
      SpinStart.MinValue := 0;
      SpinStart.MaxValue := 99999;
      SpinStart.Value := 1;
      SpinStart.Left := 110;
      SpinStart.Top := 242;
      SpinStart.Width := 80;
      SpinStart.Parent := Dialog;

      LblPad := TLabel.Create(Dialog);
      LblPad.Caption := 'Zero-Pad Digits:';
      LblPad.Left := 210;
      LblPad.Top := 246;
      LblPad.Parent := Dialog;

      SpinPad := TSpinEdit.Create(Dialog);
      SpinPad.MinValue := 1;
      SpinPad.MaxValue := 6;
      SpinPad.Value := 2;
      SpinPad.Left := 320;
      SpinPad.Top := 242;
      SpinPad.Width := 80;
      SpinPad.Parent := Dialog;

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
      BtnOk.Caption := 'Batch Rename';
      BtnOk.Default := true;
      BtnOk.ModalResult := mrOk;
      BtnOk.AutoSize := true;
      BtnOk.Align := alRight;
      BtnOk.BorderSpacing.Around := 6;
      BtnOk.Parent := BottomPanel;

      if Dialog.ShowModal = mrOk then
      begin
        BaseStr := Trim(EditBase.Text);
        PrefixStr := Trim(EditPrefix.Text);
        SuffixStr := Trim(EditSuffix.Text);
        FindStr := EditFind.Text;
        ReplStr := EditReplace.Text;
        StartIdx := SpinStart.Value;
        ZeroPad := SpinPad.Value;
        RenamedCount := 0;

        for I := 0 to RenameTargets.Count - 1 do
        begin
          C := RenameTargets[I];
          if BaseStr <> '' then
            CandidateName := BaseStr
          else
            CandidateName := C.Name;

          if CheckStripDigits.Checked and (BaseStr = '') then
            CandidateName := StripTrailingDigitsAndUnderscore(CandidateName);

          if FindStr <> '' then
            CandidateName := StringReplace(CandidateName, FindStr, ReplStr, [rfReplaceAll, rfIgnoreCase]);

          CandidateName := PrefixStr + CandidateName + SuffixStr;

          if CheckNumbering.Checked then
          begin
            NumVal := StartIdx + I;
            NumFmt := Format('%.*d', [ZeroPad, NumVal]);
            CandidateName := CandidateName + '_' + NumFmt;
          end;

          if (CandidateName <> '') and (CandidateName <> C.Name) and IsValidIdent(CandidateName) then
          begin
            while (DesignOwner <> nil) and
                  (DesignOwner.FindComponent(CandidateName) <> nil) and
                  (DesignOwner.FindComponent(CandidateName) <> C) do
              CandidateName := CandidateName + '_1';

            C.Name := CandidateName;
            if TreeNodeMap.TryGetValue(C, SelNode) then
              SelNode.Text := TreeNodeCaption(C);
            Inc(RenamedCount);
          end;
        end;

        if RenamedCount > 0 then
        begin
          ControlsTree.Invalidate;
          UpdateSelectedControl;
          ModifiedOutsideObjectInspector(
            Format('Batch rename %d component(s)', [RenamedCount]), ucHigh);
        end;
      end;
    finally
      FreeAndNil(Dialog);
    end;
  finally
    FreeAndNil(RenameTargets);
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemBatchRenameClick(Sender: TObject);
begin
  ShowBatchRenameDialog;
end;

procedure TDesignFrame.UpdateSelectionHistoryButtons;
begin
  if ButtonSelBack <> nil then
    ButtonSelBack.Enabled := FSelectionHistoryIndex > 0;
  if ButtonSelForward <> nil then
    ButtonSelForward.Enabled := (FSelectionHistoryIndex >= 0) and
                                (FSelectionHistoryIndex < FSelectionHistoryCount - 1);
end;

procedure TDesignFrame.RecordSelectionHistory(const Selected: TComponentList);
var
  I, J: Integer;
  SameAsCurrent: Boolean;
begin
  if (Selected = nil) or (Selected.Count = 0) then Exit;

  if (FSelectionHistoryIndex >= 0) and (FSelectionHistoryIndex < FSelectionHistoryCount) and
     (FSelectionHistory[FSelectionHistoryIndex] <> nil) then
  begin
    SameAsCurrent := FSelectionHistory[FSelectionHistoryIndex].Count = Selected.Count;
    if SameAsCurrent then
      for I := 0 to Selected.Count - 1 do
        if (Selected[I] = nil) or
           (FSelectionHistory[FSelectionHistoryIndex][I] <> Selected[I].Name) then
        begin
          SameAsCurrent := false;
          Break;
        end;
    if SameAsCurrent then Exit;
  end;

  if FSelectionHistoryIndex < High(FSelectionHistory) then
  begin
    Inc(FSelectionHistoryIndex);
    FSelectionHistoryCount := FSelectionHistoryIndex + 1;
  end else
  begin
    for J := 0 to High(FSelectionHistory) - 1 do
      FSelectionHistory[J].Assign(FSelectionHistory[J + 1]);
    FSelectionHistoryIndex := High(FSelectionHistory);
    FSelectionHistoryCount := High(FSelectionHistory) + 1;
  end;

  FSelectionHistory[FSelectionHistoryIndex].Clear;
  for I := 0 to Selected.Count - 1 do
    if (Selected[I] <> nil) and (Selected[I].Name <> '') then
      FSelectionHistory[FSelectionHistoryIndex].Add(Selected[I].Name);
end;

procedure TDesignFrame.NavigateSelectionHistoryBack;
var
  NewSelection: TComponentList;
  I: Integer;
  C: TComponent;
begin
  if FSelectionHistoryIndex <= 0 then Exit;
  Dec(FSelectionHistoryIndex);

  FNavigatingSelectionHistory := true;
  NewSelection := TComponentList.Create(false);
  try
    for I := 0 to FSelectionHistory[FSelectionHistoryIndex].Count - 1 do
    begin
      if DesignOwner <> nil then
        C := DesignOwner.FindComponent(FSelectionHistory[FSelectionHistoryIndex][I])
      else
        C := nil;
      if (C = nil) and (FDesignRoot <> nil) and
         SameText(FDesignRoot.Name, FSelectionHistory[FSelectionHistoryIndex][I]) then
        C := FDesignRoot;
      if (C <> nil) and Selectable(C) then
        NewSelection.Add(C);
    end;
    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FNavigatingSelectionHistory := false;
    UpdateSelectionHistoryButtons;
  end;
end;

procedure TDesignFrame.NavigateSelectionHistoryForward;
var
  NewSelection: TComponentList;
  I: Integer;
  C: TComponent;
begin
  if (FSelectionHistoryIndex < 0) or
     (FSelectionHistoryIndex >= FSelectionHistoryCount - 1) then Exit;
  Inc(FSelectionHistoryIndex);

  FNavigatingSelectionHistory := true;
  NewSelection := TComponentList.Create(false);
  try
    for I := 0 to FSelectionHistory[FSelectionHistoryIndex].Count - 1 do
    begin
      if DesignOwner <> nil then
        C := DesignOwner.FindComponent(FSelectionHistory[FSelectionHistoryIndex][I])
      else
        C := nil;
      if (C = nil) and (FDesignRoot <> nil) and
         SameText(FDesignRoot.Name, FSelectionHistory[FSelectionHistoryIndex][I]) then
        C := FDesignRoot;
      if (C <> nil) and Selectable(C) then
        NewSelection.Add(C);
    end;
    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
    FNavigatingSelectionHistory := false;
    UpdateSelectionHistoryButtons;
  end;
end;

procedure TDesignFrame.ButtonSelBackClick(Sender: TObject);
begin
  NavigateSelectionHistoryBack;
end;

procedure TDesignFrame.ButtonSelForwardClick(Sender: TObject);
begin
  NavigateSelectionHistoryForward;
end;

procedure TDesignFrame.ShowCameraSettingsDialog;
var
  V: TCastleViewport;
  Cam: TCastleCamera;
  Dialog: TForm;
  LblProj, LblFOV, LblNear, LblFar, LblOrthoW: TLabel;
  ComboProj: TComboBox;
  SpinFOV, SpinNear, SpinFar, SpinOrthoW: TFloatSpinEdit;
  CheckSyncSceneCam: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  V := CurrentViewport;
  if (V = nil) or (V.InternalCamera = nil) then
  begin
    ErrorBox('No active 3D/2D TCastleViewport found in the current design.');
    Exit;
  end;
  Cam := V.InternalCamera;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Viewport Camera Settings (' + V.Name + ')';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 390;
    Dialog.Height := 270;
    Dialog.BorderStyle := bsDialog;

    LblProj := TLabel.Create(Dialog);
    LblProj.Caption := 'Projection Mode:';
    LblProj.Left := 16;
    LblProj.Top := 18;
    LblProj.Parent := Dialog;

    ComboProj := TComboBox.Create(Dialog);
    ComboProj.Style := csDropDownList;
    ComboProj.Left := 215;
    ComboProj.Top := 14;
    ComboProj.Width := 155;
    ComboProj.Items.Add('Perspective');
    ComboProj.Items.Add('Orthographic');
    if Cam.ProjectionType = ptOrthographic then
      ComboProj.ItemIndex := 1
    else
      ComboProj.ItemIndex := 0;
    ComboProj.Parent := Dialog;

    LblFOV := TLabel.Create(Dialog);
    LblFOV.Caption := 'Perspective Field of View (deg):';
    LblFOV.Left := 16;
    LblFOV.Top := 54;
    LblFOV.Parent := Dialog;

    SpinFOV := TFloatSpinEdit.Create(Dialog);
    SpinFOV.DecimalPlaces := 1;
    SpinFOV.Increment := 5.0;
    SpinFOV.MinValue := 10.0;
    SpinFOV.MaxValue := 150.0;
    SpinFOV.Value := RadToDeg(Cam.Perspective.FieldOfView);
    SpinFOV.Left := 215;
    SpinFOV.Top := 50;
    SpinFOV.Width := 155;
    SpinFOV.Parent := Dialog;

    LblNear := TLabel.Create(Dialog);
    LblNear.Caption := 'Projection Near Plane:';
    LblNear.Left := 16;
    LblNear.Top := 90;
    LblNear.Parent := Dialog;

    SpinNear := TFloatSpinEdit.Create(Dialog);
    SpinNear.DecimalPlaces := 3;
    SpinNear.Increment := 0.05;
    SpinNear.MinValue := 0.0;
    SpinNear.MaxValue := 1000.0;
    SpinNear.Value := Cam.ProjectionNear;
    SpinNear.Left := 215;
    SpinNear.Top := 86;
    SpinNear.Width := 155;
    SpinNear.Parent := Dialog;

    LblFar := TLabel.Create(Dialog);
    LblFar.Caption := 'Projection Far Plane (0 = auto):';
    LblFar.Left := 16;
    LblFar.Top := 126;
    LblFar.Parent := Dialog;

    SpinFar := TFloatSpinEdit.Create(Dialog);
    SpinFar.DecimalPlaces := 1;
    SpinFar.Increment := 100.0;
    SpinFar.MinValue := 0.0;
    SpinFar.MaxValue := 1000000.0;
    SpinFar.Value := Cam.ProjectionFar;
    SpinFar.Left := 215;
    SpinFar.Top := 122;
    SpinFar.Width := 155;
    SpinFar.Parent := Dialog;

    LblOrthoW := TLabel.Create(Dialog);
    LblOrthoW.Caption := 'Orthographic Width (0 = auto):';
    LblOrthoW.Left := 16;
    LblOrthoW.Top := 162;
    LblOrthoW.Parent := Dialog;

    SpinOrthoW := TFloatSpinEdit.Create(Dialog);
    SpinOrthoW.DecimalPlaces := 1;
    SpinOrthoW.Increment := 10.0;
    SpinOrthoW.MinValue := 0.0;
    SpinOrthoW.MaxValue := 100000.0;
    SpinOrthoW.Value := Cam.Orthographic.Width;
    SpinOrthoW.Left := 215;
    SpinOrthoW.Top := 158;
    SpinOrthoW.Width := 155;
    SpinOrthoW.Parent := Dialog;

    CheckSyncSceneCam := TCheckBox.Create(Dialog);
    CheckSyncSceneCam.Caption := 'Also apply to Viewport.Camera component (if assigned)';
    CheckSyncSceneCam.Checked := (V.Camera <> nil) and (V.Camera <> Cam);
    CheckSyncSceneCam.Enabled := (V.Camera <> nil) and (V.Camera <> Cam);
    CheckSyncSceneCam.Left := 16;
    CheckSyncSceneCam.Top := 196;
    CheckSyncSceneCam.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Camera Settings';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
    begin
      if ComboProj.ItemIndex = 1 then
        Cam.ProjectionType := ptOrthographic
      else
        Cam.ProjectionType := ptPerspective;
      Cam.Perspective.FieldOfView := DegToRad(SpinFOV.Value);
      Cam.ProjectionNear := SpinNear.Value;
      Cam.ProjectionFar := SpinFar.Value;
      Cam.Orthographic.Width := SpinOrthoW.Value;

      if CheckSyncSceneCam.Checked and (V.Camera <> nil) and (V.Camera <> Cam) then
      begin
        V.Camera.ProjectionType := Cam.ProjectionType;
        V.Camera.Perspective.FieldOfView := Cam.Perspective.FieldOfView;
        V.Camera.ProjectionNear := Cam.ProjectionNear;
        V.Camera.ProjectionFar := Cam.ProjectionFar;
        V.Camera.Orthographic.Width := Cam.Orthographic.Width;
        ModifiedOutsideObjectInspector('Apply camera settings to ' + V.Camera.Name, ucHigh);
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonCameraSettingsClick(Sender: TObject);
begin
  ShowCameraSettingsDialog;
end;

procedure TDesignFrame.PasteComponentHere;
var
  PastedComp: TComponent;
  T: TCastleTransform;
  V: TCastleViewport;
  RayOrigin, RayDir, CamPos, CamDir, CamUp, TargetWorldPos: TVector3;
begin
  PasteComponent;
  PastedComp := SelectedComponent;
  if PastedComp = nil then Exit;

  if PastedComp is TCastleTransform then
  begin
    T := TCastleTransform(PastedComp);
    V := CurrentViewport;
    if (V <> nil) and (TransformManipulate <> nil) then
    begin
      V.PositionToRay(CastleControl.Container.MousePosition, true, RayOrigin, RayDir);
      if not TransformManipulate.SnapSelectedToRay(RayOrigin, RayDir, false, false) then
      begin
        if (V.InternalCamera <> nil) and (T.Parent <> nil) and T.Parent.HasWorldTransform then
        begin
          V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
          TargetWorldPos := CamPos + CamDir * 10.0;
          T.Translation := T.Parent.WorldToLocal(TargetWorldPos);
          ModifiedOutsideObjectInspector('Paste ' + T.Name + ' in front of camera', ucHigh);
        end;
      end;
    end;
  end else
  if PastedComp is TCastleUserInterface then
    CenterSelectedUserInterfacesInParent(true, true);
end;

procedure TDesignFrame.MenuTreeViewItemPasteHereClick(Sender: TObject);
begin
  PasteComponentHere;
end;

function TDesignFrame.GetComponentColorTag(const C: TComponent): Integer;
var
  TagIdx: Integer;
begin
  Result := 0;
  if C = nil then Exit;
  for TagIdx := 1 to 5 do
    if (FComponentColorTags[TagIdx] <> nil) and
       (FComponentColorTags[TagIdx].IndexOf(C) <> -1) then
      Exit(TagIdx);
end;

procedure TDesignFrame.SetComponentColorTag(const C: TComponent; const TagIndex: Integer);
var
  I: Integer;
begin
  if C = nil then Exit;
  for I := 1 to 5 do
    if FComponentColorTags[I] <> nil then
      FComponentColorTags[I].Remove(C);
  if (TagIndex >= 1) and (TagIndex <= 5) and (FComponentColorTags[TagIndex] <> nil) then
    FComponentColorTags[TagIndex].Add(C);
end;

procedure TDesignFrame.CycleSelectedColorTag(const ClearTags: Boolean);
var
  Selected: TComponentList;
  SelectedCount, I, NextTag: Integer;
begin
  GetSelected(Selected, SelectedCount, false);
  try
    if (Selected = nil) or (SelectedCount = 0) then Exit;
    if ClearTags then
      NextTag := 0
    else
      NextTag := (GetComponentColorTag(Selected[0]) + 1) mod 6;

    for I := 0 to SelectedCount - 1 do
      SetComponentColorTag(Selected[I], NextTag);
    ControlsTree.Invalidate;
  finally
    FreeAndNil(Selected);
  end;
end;

procedure TDesignFrame.SelectSameColorTagComponents;
var
  RefTag: Integer;
  NewSelection: TComponentList;
  I: Integer;
  C: TComponent;
begin
  if SelectedComponent = nil then Exit;
  RefTag := GetComponentColorTag(SelectedComponent);
  if (RefTag < 1) or (RefTag > 5) or (FComponentColorTags[RefTag] = nil) then Exit;

  NewSelection := TComponentList.Create(false);
  try
    for I := 0 to FComponentColorTags[RefTag].Count - 1 do
    begin
      C := FComponentColorTags[RefTag][I];
      if (C <> nil) and Selectable(C) and (not IsComponentLocked(C)) then
        NewSelection.Add(C);
    end;
    if NewSelection.Count > 0 then
      SetSelected(NewSelection);
  finally
    FreeAndNil(NewSelection);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemColorTagClick(Sender: TObject);
begin
  CycleSelectedColorTag(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.MenuTreeViewItemSelectColorTagClick(Sender: TObject);
begin
  SelectSameColorTagComponents;
end;

procedure TDesignFrame.ExtractSelectedToSubDesign;
var
  Sel: TComponent;
  SaveUrl, OrigName: String;
  ParentT: TCastleTransform;
  SrcT: TCastleTransform;
  NewTD: TCastleTransformDesign;
  OrigTrans, OrigScale, OrigCenter: TVector3;
  OrigRot, OrigScaleOrient: TVector4;
  OrigVisible, OrigExists: Boolean;
  ParentUI: TCastleUserInterface;
  SrcUI: TCastleUserInterface;
  NewUID: TCastleDesign;
  OrigTrans2D: TVector2;
  OrigHAnchorSelf, OrigHAnchorParent: THorizontalPosition;
  OrigVAnchorSelf, OrigVAnchorParent: TVerticalPosition;
  OrigWidth, OrigHeight, OrigWidthFrac, OrigHeightFrac: Single;
  OrigFullSize: Boolean;
  InsertIdx: Integer;
begin
  Sel := SelectedComponent;
  if (Sel = nil) or (Sel = FDesignRoot) or (not Deletable(Sel)) then
  begin
    ErrorBox('Select a non-root TCastleTransform or TCastleUserInterface component to extract to a reusable sub-design.');
    Exit;
  end;
  if IsComponentLocked(Sel) then
  begin
    ErrorBox('Cannot extract a locked component. Unlock it first (Ctrl+L).');
    Exit;
  end;
  if not ((Sel is TCastleTransform) or (Sel is TCastleUserInterface)) then
  begin
    ErrorBox('Only TCastleTransform or TCastleUserInterface hierarchies can be extracted to a sub-design.');
    Exit;
  end;

  PrepareSaveDesignDialog(SaveDesignDialog, Sel);
  SaveDesignDialog.Url := '';
  if not SaveDesignDialog.Execute then Exit;

  SaveUrl := MaybeUseDataProtocol(SaveDesignDialog.Url);
  if Trim(SaveUrl) = '' then Exit;

  if Sel is TCastleTransform then
  begin
    SrcT := TCastleTransform(Sel);
    ParentT := SrcT.Parent;
    if ParentT = nil then
    begin
      ErrorBox('Selected transform has no parent container.');
      Exit;
    end;
    InsertIdx := ParentT.List.IndexOf(SrcT);
    OrigName := SrcT.Name;
    OrigTrans := SrcT.Translation;
    OrigRot := SrcT.Rotation;
    OrigScale := SrcT.Scale;
    OrigCenter := SrcT.Center;
    OrigScaleOrient := SrcT.ScaleOrientation;
    OrigVisible := SrcT.Visible;
    OrigExists := SrcT.Exists;

    try
      SrcT.Translation := TVector3.Zero;
      SrcT.Rotation := Vector4(0, 1, 0, 0);
      SrcT.Scale := Vector3(1, 1, 1);
      SrcT.Center := TVector3.Zero;
      TransformSave(SrcT, SaveUrl);
    except
      on E: Exception do
      begin
        SrcT.Translation := OrigTrans;
        SrcT.Rotation := OrigRot;
        SrcT.Scale := OrigScale;
        SrcT.Center := OrigCenter;
        ErrorBox('Failed to save sub-design to "' + SaveUrl + '":' + NL + E.Message);
        Exit;
      end;
    end;

    FreeComponentRecursively(SrcT);
    NewTD := TCastleTransformDesign.Create(DesignOwner);
    NewTD.Name := ProposeComponentName(TCastleTransformDesign, DesignOwner, OrigName);
    NewTD.Translation := OrigTrans;
    NewTD.Rotation := OrigRot;
    NewTD.Scale := OrigScale;
    NewTD.Center := OrigCenter;
    NewTD.ScaleOrientation := OrigScaleOrient;
    NewTD.Visible := OrigVisible;
    NewTD.Exists := OrigExists;
    NewTD.Url := SaveUrl;
    if (InsertIdx >= 0) and (InsertIdx <= ParentT.Count) then
      ParentT.Insert(InsertIdx, NewTD)
    else
      ParentT.Add(NewTD);

    UpdateDesign;
    SelectedComponent := NewTD;
    ModifiedOutsideObjectInspector(
      Format('Extract %s to Sub-Design (%s)', [OrigName, ExtractUriName(SaveUrl)]),
      ucHigh);
  end else
  if Sel is TCastleUserInterface then
  begin
    SrcUI := TCastleUserInterface(Sel);
    ParentUI := SrcUI.Parent;
    if ParentUI = nil then
    begin
      ErrorBox('Selected UI control has no parent container.');
      Exit;
    end;
    InsertIdx := ParentUI.IndexOfControl(SrcUI);
    OrigName := SrcUI.Name;
    OrigTrans2D := SrcUI.Translation;
    OrigHAnchorSelf := SrcUI.HorizontalAnchorSelf;
    OrigHAnchorParent := SrcUI.HorizontalAnchorParent;
    OrigVAnchorSelf := SrcUI.VerticalAnchorSelf;
    OrigVAnchorParent := SrcUI.VerticalAnchorParent;
    OrigWidth := SrcUI.Width;
    OrigHeight := SrcUI.Height;
    OrigWidthFrac := SrcUI.WidthFraction;
    OrigHeightFrac := SrcUI.HeightFraction;
    OrigFullSize := SrcUI.FullSize;
    OrigExists := SrcUI.Exists;

    try
      SrcUI.Translation := TVector2.Zero;
      UserInterfaceSave(SrcUI, SaveUrl);
    except
      on E: Exception do
      begin
        SrcUI.Translation := OrigTrans2D;
        ErrorBox('Failed to save UI sub-design to "' + SaveUrl + '":' + NL + E.Message);
        Exit;
      end;
    end;

    FreeComponentRecursively(SrcUI);
    NewUID := TCastleDesign.Create(DesignOwner);
    NewUID.Name := ProposeComponentName(TCastleDesign, DesignOwner, OrigName);
    NewUID.HorizontalAnchorSelf := OrigHAnchorSelf;
    NewUID.HorizontalAnchorParent := OrigHAnchorParent;
    NewUID.VerticalAnchorSelf := OrigVAnchorSelf;
    NewUID.VerticalAnchorParent := OrigVAnchorParent;
    NewUID.Translation := OrigTrans2D;
    NewUID.Width := OrigWidth;
    NewUID.Height := OrigHeight;
    NewUID.WidthFraction := OrigWidthFrac;
    NewUID.HeightFraction := OrigHeightFrac;
    NewUID.FullSize := OrigFullSize;
    NewUID.Exists := OrigExists;
    NewUID.Url := SaveUrl;
    if (InsertIdx >= 0) and (InsertIdx <= ParentUI.ControlsCount) then
      ParentUI.InsertControl(InsertIdx, NewUID)
    else
      ParentUI.InsertFront(NewUID);

    UpdateDesign;
    SelectedComponent := NewUID;
    ModifiedOutsideObjectInspector(
      Format('Extract %s to UI Sub-Design (%s)', [OrigName, ExtractUriName(SaveUrl)]),
      ucHigh);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemExtractSubDesignClick(Sender: TObject);
begin
  ExtractSelectedToSubDesign;
end;

procedure TDesignFrame.UnpackSelectedDesignInstance;
var
  Sel: TComponent;
  TD: TCastleTransformDesign;
  ParentT, LoadedT: TCastleTransform;
  UID: TCastleDesign;
  ParentUI, LoadedUI: TCastleUserInterface;
  SubUrl, OrigName: String;
  InsertIdx: Integer;
begin
  Sel := SelectedComponent;
  if (Sel = nil) or (Sel = FDesignRoot) or (not Deletable(Sel)) then
  begin
    ErrorBox('Select a non-root TCastleTransformDesign or TCastleDesign instance to unpack in-place.');
    Exit;
  end;
  if IsComponentLocked(Sel) then
  begin
    ErrorBox('Cannot unpack a locked design instance. Unlock it first (Ctrl+L).');
    Exit;
  end;

  if Sel is TCastleTransformDesign then
  begin
    TD := TCastleTransformDesign(Sel);
    ParentT := TD.Parent;
    SubUrl := Trim(TD.Url);
    if (ParentT = nil) or (SubUrl = '') then
    begin
      ErrorBox('Selected TCastleTransformDesign must have a parent and a non-empty Url.');
      Exit;
    end;

    try
      LoadedT := TransformLoad(SubUrl, DesignOwner);
    except
      on E: Exception do
      begin
        ErrorBox('Failed to load sub-design "' + SubUrl + '":' + NL + E.Message);
        Exit;
      end;
    end;

    LoadedT.Translation := TD.Translation +
      RotatePointAroundAxis(TD.Rotation, LoadedT.Translation * TD.Scale);
    LoadedT.Rotation := (QuatFromAxisAngle(TD.Rotation) * QuatFromAxisAngle(LoadedT.Rotation)).ToAxisAngle;
    LoadedT.Scale := LoadedT.Scale * TD.Scale;
    LoadedT.Visible := TD.Visible and LoadedT.Visible;
    LoadedT.Exists := TD.Exists and LoadedT.Exists;

    InsertIdx := ParentT.List.IndexOf(TD);
    OrigName := TD.Name;
    FreeComponentRecursively(TD);

    if (OrigName <> '') and IsValidIdent(OrigName) and (DesignOwner.FindComponent(OrigName) = nil) then
      LoadedT.Name := OrigName
    else if (LoadedT.Name = '') or (DesignOwner.FindComponent(LoadedT.Name) <> LoadedT) then
      LoadedT.Name := ProposeComponentName(TComponentClass(LoadedT.ClassType), DesignOwner, OrigName);

    if (InsertIdx >= 0) and (InsertIdx <= ParentT.Count) then
      ParentT.Insert(InsertIdx, LoadedT)
    else
      ParentT.Add(LoadedT);

    UpdateDesign;
    SelectedComponent := LoadedT;
    ModifiedOutsideObjectInspector(
      Format('Unpack Sub-Design %s (%s)', [LoadedT.Name, ExtractUriName(SubUrl)]),
      ucHigh);
  end else
  if Sel is TCastleDesign then
  begin
    UID := TCastleDesign(Sel);
    ParentUI := UID.Parent;
    SubUrl := Trim(UID.Url);
    if (ParentUI = nil) or (SubUrl = '') then
    begin
      ErrorBox('Selected TCastleDesign must have a parent and a non-empty Url.');
      Exit;
    end;

    try
      LoadedUI := UserInterfaceLoad(SubUrl, DesignOwner);
    except
      on E: Exception do
      begin
        ErrorBox('Failed to load UI sub-design "' + SubUrl + '":' + NL + E.Message);
        Exit;
      end;
    end;

    LoadedUI.HorizontalAnchorSelf := UID.HorizontalAnchorSelf;
    LoadedUI.HorizontalAnchorParent := UID.HorizontalAnchorParent;
    LoadedUI.VerticalAnchorSelf := UID.VerticalAnchorSelf;
    LoadedUI.VerticalAnchorParent := UID.VerticalAnchorParent;
    LoadedUI.Translation := UID.Translation + LoadedUI.Translation;
    LoadedUI.Exists := UID.Exists and LoadedUI.Exists;

    InsertIdx := ParentUI.IndexOfControl(UID);
    OrigName := UID.Name;
    FreeComponentRecursively(UID);

    if (OrigName <> '') and IsValidIdent(OrigName) and (DesignOwner.FindComponent(OrigName) = nil) then
      LoadedUI.Name := OrigName
    else if (LoadedUI.Name = '') or (DesignOwner.FindComponent(LoadedUI.Name) <> LoadedUI) then
      LoadedUI.Name := ProposeComponentName(TComponentClass(LoadedUI.ClassType), DesignOwner, OrigName);

    if (InsertIdx >= 0) and (InsertIdx <= ParentUI.ControlsCount) then
      ParentUI.InsertControl(InsertIdx, LoadedUI)
    else
      ParentUI.InsertFront(LoadedUI);

    UpdateDesign;
    SelectedComponent := LoadedUI;
    ModifiedOutsideObjectInspector(
      Format('Unpack UI Sub-Design %s (%s)', [LoadedUI.Name, ExtractUriName(SubUrl)]),
      ucHigh);
  end else
    ErrorBox('Select a TCastleTransformDesign or TCastleDesign component to unpack.');
end;

procedure TDesignFrame.MenuTreeViewItemUnpackDesignClick(Sender: TObject);
begin
  UnpackSelectedDesignInstance;
end;

procedure TDesignFrame.SortSelectedChildren(const SortMode: Integer);

  function GetSortKey(const C: TComponent): Single;
  begin
    Result := 0.0;
    if C is TCastleTransform then
    begin
      case SortMode of
        2: Result := TCastleTransform(C).Translation.X;
        3: Result := TCastleTransform(C).Translation.Y;
        4: Result := TCastleTransform(C).Translation.Z;
      end;
    end else
    if C is TCastleUserInterface then
    begin
      case SortMode of
        2: Result := TCastleUserInterface(C).Translation.X;
        3, 4: Result := TCastleUserInterface(C).Translation.Y;
      end;
    end;
  end;

  function CompareChildren(const A, B: TComponent): Integer;
  var
    KeyA, KeyB: Single;
  begin
    case SortMode of
      0: Result := CompareText(A.Name, B.Name);
      1: Result := -CompareText(A.Name, B.Name);
      else
      begin
        KeyA := GetSortKey(A);
        KeyB := GetSortKey(B);
        if KeyA < KeyB then
          Result := -1
        else if KeyA > KeyB then
          Result := 1
        else
          Result := CompareText(A.Name, B.Name);
      end;
    end;
  end;

var
  Target: TComponent;
  ParentT: TCastleTransform;
  ParentUI: TCastleUserInterface;
  ChildList: TComponentList;
  I, J: Integer;
  TempC: TComponent;
  ModeDesc: String;
begin
  if FDesignRoot = nil then Exit;
  Target := SelectedComponent;
  if Target = nil then
    Target := FDesignRoot;

  if (Target is TCastleViewport) and (TCastleViewport(Target).Items <> nil) and
     (TCastleViewport(Target).Items.Count >= 2) then
    Target := TCastleViewport(Target).Items;

  case SortMode of
    0: ModeDesc := 'A->Z';
    1: ModeDesc := 'Z->A';
    2: ModeDesc := 'Spatial X';
    3: ModeDesc := 'Spatial Y';
    4: ModeDesc := 'Spatial Z';
    else ModeDesc := 'A->Z';
  end;

  if Target is TCastleTransform then
  begin
    ParentT := TCastleTransform(Target);
    if (ParentT.Count < 2) and (ParentT.Parent <> nil) and (ParentT.Parent.Count >= 2) then
      ParentT := ParentT.Parent;

    ChildList := TComponentList.Create(false);
    try
      for I := 0 to ParentT.Count - 1 do
        if Selectable(ParentT[I]) and Deletable(ParentT[I]) then
          ChildList.Add(ParentT[I]);

      if ChildList.Count < 2 then
      begin
        ErrorBox('Selected transform container has fewer than 2 sortable child transforms.');
        Exit;
      end;

      for I := 0 to ChildList.Count - 2 do
        for J := I + 1 to ChildList.Count - 1 do
          if CompareChildren(ChildList[I], ChildList[J]) > 0 then
          begin
            TempC := ChildList[I];
            ChildList[I] := ChildList[J];
            ChildList[J] := TempC;
          end;

      for I := 0 to ChildList.Count - 1 do
      begin
        ParentT.Remove(TCastleTransform(ChildList[I]));
        ParentT.Insert(I, TCastleTransform(ChildList[I]));
      end;

      UpdateDesign;
      ModifiedOutsideObjectInspector(
        Format('Sort %d Children of %s (%s)', [ChildList.Count, ParentT.Name, ModeDesc]),
        ucHigh);
    finally
      FreeAndNil(ChildList);
    end;
  end else
  if Target is TCastleUserInterface then
  begin
    ParentUI := TCastleUserInterface(Target);
    if (ParentUI.ControlsCount < 2) and (ParentUI.Parent <> nil) and (ParentUI.Parent.ControlsCount >= 2) then
      ParentUI := ParentUI.Parent;

    ChildList := TComponentList.Create(false);
    try
      for I := 0 to ParentUI.ControlsCount - 1 do
        if Selectable(ParentUI.Controls[I]) and Deletable(ParentUI.Controls[I]) then
          ChildList.Add(ParentUI.Controls[I]);

      if ChildList.Count < 2 then
      begin
        ErrorBox('Selected UI container has fewer than 2 sortable child controls.');
        Exit;
      end;

      for I := 0 to ChildList.Count - 2 do
        for J := I + 1 to ChildList.Count - 1 do
          if CompareChildren(ChildList[I], ChildList[J]) > 0 then
          begin
            TempC := ChildList[I];
            ChildList[I] := ChildList[J];
            ChildList[J] := TempC;
          end;

      for I := 0 to ChildList.Count - 1 do
      begin
        ParentUI.RemoveControl(TCastleUserInterface(ChildList[I]));
        ParentUI.InsertControl(I, TCastleUserInterface(ChildList[I]));
      end;

      UpdateDesign;
      ModifiedOutsideObjectInspector(
        Format('Sort %d UI Children of %s (%s)', [ChildList.Count, ParentUI.Name, ModeDesc]),
        ucHigh);
    finally
      FreeAndNil(ChildList);
    end;
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSortChildrenAZClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    SortSelectedChildren(1)
  else
    SortSelectedChildren(0);
end;

procedure TDesignFrame.MenuTreeViewItemSortChildrenSpatialClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    SortSelectedChildren(4)
  else if ssShift in ShiftState then
    SortSelectedChildren(3)
  else
    SortSelectedChildren(2);
end;

procedure TDesignFrame.ShowBatchReplaceAssetUrlsDialog;
var
  UrlComponents, SelectedList, ModifiedComponents: TComponentList;
  SelectedCount, I, ReplacedCount, SkippedMissingCount: Integer;
  Dialog: TForm;
  LblInfo, LblFind, LblReplace: TLabel;
  MemoUrls: TMemo;
  EditFind, EditReplace: TEdit;
  CheckCaseSensitive, CheckSelectedOnly, CheckRequireExists: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  DefaultPrefix, CurUrl, NewUrl, FindStr, ReplaceStr: String;
  Flags: TReplaceFlags;
  PropInfo: PPropInfo;

  procedure TraverseForUrls(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
    U: String;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    U := GetComponentAssetUrl(C);
    if (U <> '') and (UrlComponents.IndexOf(C) = -1) then
    begin
      UrlComponents.Add(C);
      MemoUrls.Lines.Add(Format('%s (%s): %s', [C.Name, C.ClassName, U]));
    end;

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for ChildIdx := 0 to CC.NonVisualComponentsCount - 1 do
        TraverseForUrls(CC.NonVisualComponents[ChildIdx]);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.BehaviorsCount - 1 do
        TraverseForUrls(T.Behaviors[ChildIdx]);
      for ChildIdx := 0 to T.Count - 1 do
        TraverseForUrls(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        TraverseForUrls(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        TraverseForUrls(UI.Controls[ChildIdx]);
    end;
  end;

begin
  if FDesignRoot = nil then Exit;

  UrlComponents := TComponentList.Create(false);
  ModifiedComponents := TComponentList.Create(false);
  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Batch Replace Asset URLs (Find & Replace Paths)';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsSizeable;
    Dialog.Width := 620;
    Dialog.Height := 440;

    LblInfo := TLabel.Create(Dialog);
    LblInfo.Align := alTop;
    LblInfo.WordWrap := true;
    LblInfo.BorderSpacing.Around := 8;
    LblInfo.Caption := 'Batch remap asset URLs across TCastleScene, TCastleTransformDesign, TCastleDesign, TCastleImageControl, TCastleImageTransform, TCastleSound, and TCastleTiledMap components:';
    LblInfo.Parent := Dialog;

    MemoUrls := TMemo.Create(Dialog);
    MemoUrls.Align := alClient;
    MemoUrls.ReadOnly := true;
    MemoUrls.ScrollBars := ssAutoBoth;
    MemoUrls.WordWrap := false;
    MemoUrls.BorderSpacing.Around := 8;
    MemoUrls.Parent := Dialog;

    TraverseForUrls(FDesignRoot);
    if UrlComponents.Count = 0 then
      MemoUrls.Lines.Add('(No components with non-empty Url properties found in the current design.)');

    DefaultPrefix := 'castle-data:/';
    if SelectedComponent <> nil then
    begin
      CurUrl := GetComponentAssetUrl(SelectedComponent);
      if CurUrl <> '' then
        DefaultPrefix := ExtractUriPath(CurUrl);
    end;
    if (DefaultPrefix = 'castle-data:/') and (UrlComponents.Count > 0) then
    begin
      CurUrl := GetComponentAssetUrl(UrlComponents[0]);
      if ExtractUriPath(CurUrl) <> '' then
        DefaultPrefix := ExtractUriPath(CurUrl);
    end;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    LblFind := TLabel.Create(Dialog);
    LblFind.Align := alTop;
    LblFind.Caption := 'Find URL Substring (e.g. castle-data:/old_folder/):';
    LblFind.BorderSpacing.Around := 6;
    LblFind.Parent := BottomPanel;

    EditFind := TEdit.Create(Dialog);
    EditFind.Align := alTop;
    EditFind.Text := DefaultPrefix;
    EditFind.BorderSpacing.Around := 6;
    EditFind.Parent := BottomPanel;

    LblReplace := TLabel.Create(Dialog);
    LblReplace.Align := alTop;
    LblReplace.Caption := 'Replace With (e.g. castle-data:/new_folder/):';
    LblReplace.BorderSpacing.Around := 6;
    LblReplace.Parent := BottomPanel;

    EditReplace := TEdit.Create(Dialog);
    EditReplace.Align := alTop;
    EditReplace.Text := DefaultPrefix;
    EditReplace.BorderSpacing.Around := 6;
    EditReplace.Parent := BottomPanel;

    CheckCaseSensitive := TCheckBox.Create(Dialog);
    CheckCaseSensitive.Align := alTop;
    CheckCaseSensitive.Caption := 'Case-sensitive substring match';
    CheckCaseSensitive.Checked := false;
    CheckCaseSensitive.BorderSpacing.Around := 6;
    CheckCaseSensitive.Parent := BottomPanel;

    CheckSelectedOnly := TCheckBox.Create(Dialog);
    CheckSelectedOnly.Align := alTop;
    CheckSelectedOnly.Caption := 'Only replace on currently selected components';
    CheckSelectedOnly.Checked := false;
    CheckSelectedOnly.BorderSpacing.Around := 6;
    CheckSelectedOnly.Parent := BottomPanel;

    CheckRequireExists := TCheckBox.Create(Dialog);
    CheckRequireExists.Align := alTop;
    CheckRequireExists.Caption := 'Only apply replacement if target asset file exists (URIFileExists)';
    CheckRequireExists.Checked := false;
    CheckRequireExists.BorderSpacing.Around := 6;
    CheckRequireExists.Parent := BottomPanel;

    BtnCancel := TButton.Create(Dialog);
    BtnCancel.Caption := 'Cancel';
    BtnCancel.Cancel := true;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Align := alRight;
    BtnCancel.BorderSpacing.Around := 6;
    BtnCancel.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Replace URLs';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
    begin
      FindStr := EditFind.Text;
      ReplaceStr := EditReplace.Text;
      if FindStr = '' then
      begin
        ErrorBox('Specify a non-empty Find URL Substring.');
        Exit;
      end;

      Flags := [rfReplaceAll];
      if not CheckCaseSensitive.Checked then
        Include(Flags, rfIgnoreCase);

      SelectedList := nil;
      try
        if CheckSelectedOnly.Checked then
          GetSelected(SelectedList, SelectedCount, false);

        ReplacedCount := 0;
        SkippedMissingCount := 0;
        for I := 0 to UrlComponents.Count - 1 do
        begin
          if IsComponentLocked(UrlComponents[I]) then Continue;
          if CheckSelectedOnly.Checked and
             ((SelectedList = nil) or (SelectedList.IndexOf(UrlComponents[I]) = -1)) then
            Continue;

          PropInfo := GetPropInfo(UrlComponents[I].ClassInfo, 'Url');
          if (PropInfo = nil) or (PropInfo^.SetProc = nil) then Continue;

          CurUrl := GetStrProp(UrlComponents[I], PropInfo);
          NewUrl := StringReplace(CurUrl, FindStr, ReplaceStr, Flags);
          if NewUrl <> CurUrl then
          begin
            if CheckRequireExists.Checked and (not URIFileExists(NewUrl)) then
            begin
              Inc(SkippedMissingCount);
              Continue;
            end;
            SetStrProp(UrlComponents[I], PropInfo, NewUrl);
            ModifiedComponents.Add(UrlComponents[I]);
            Inc(ReplacedCount);
          end;
        end;
      finally
        FreeAndNil(SelectedList);
      end;

      if ReplacedCount > 0 then
      begin
        UpdateDesign;
        SetSelected(ModifiedComponents);
        ModifiedOutsideObjectInspector(
          Format('Batch Replace %d Asset URL(s) ("%s" -> "%s")', [ReplacedCount, FindStr, ReplaceStr]),
          ucHigh);
      end else
      if SkippedMissingCount > 0 then
        InfoBox(Format('No URLs were replaced (%d candidate replacement(s) skipped because target file did not exist).',
          [SkippedMissingCount]))
      else
        InfoBox('No asset URLs matched "' + FindStr + '".');
    end;
  finally
    FreeAndNil(Dialog);
    FreeAndNil(ModifiedComponents);
    FreeAndNil(UrlComponents);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemBatchReplaceUrlsClick(Sender: TObject);
begin
  ShowBatchReplaceAssetUrlsDialog;
end;

procedure TDesignFrame.AlignSelectedTransformWithCameraView(const OrientationOnly: Boolean);
var
  V: TCastleViewport;
  CamPos, CamDir, CamUp, TPos, TDir, TUp: TVector3;
  SelectedList, Transforms: TComponentList;
  SelectedCount, I: Integer;
  T: TCastleTransform;
begin
  V := CurrentViewport;
  if (V = nil) or (V.InternalCamera = nil) then
  begin
    ErrorBox('No active 3D viewport camera available.');
    Exit;
  end;

  V.InternalCamera.GetWorldView(CamPos, CamDir, CamUp);
  Transforms := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] is TCastleTransform) and
             Deletable(SelectedList[I]) and
             (not IsComponentLocked(SelectedList[I])) and
             (not IsComponentDescendantOfSelection(SelectedList[I], SelectedList)) then
            Transforms.Add(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;

    if (Transforms.Count = 0) and (CurrentTransform <> nil) and
       Deletable(CurrentTransform) and (not IsComponentLocked(CurrentTransform)) then
      Transforms.Add(CurrentTransform);

    if Transforms.Count = 0 then
    begin
      ErrorBox('Select at least one unlocked 3D transform to align with the active camera view.');
      Exit;
    end;

    for I := 0 to Transforms.Count - 1 do
    begin
      T := TCastleTransform(Transforms[I]);
      if OrientationOnly then
      begin
        T.GetWorldView(TPos, TDir, TUp);
        T.SetWorldView(TPos, CamDir, CamUp);
      end else
        T.SetWorldView(CamPos, CamDir, CamUp);
    end;

    if OrientationOnly then
      ModifiedOutsideObjectInspector(
        Format('Match %d Transform Orientation(s) to Camera View', [Transforms.Count]),
        ucHigh)
    else
      ModifiedOutsideObjectInspector(
        Format('Align %d Transform(s) With Active Camera View', [Transforms.Count]),
        ucHigh);
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ButtonAlignTransformToCamClick(Sender: TObject);
begin
  AlignSelectedTransformWithCameraView(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.MenuTreeViewItemAlignTransformToCameraClick(Sender: TObject);
begin
  AlignSelectedTransformWithCameraView(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.ApplyQuickPhysicsCollider(const ColliderShapeMode, RigidBodyMode: Integer;
  const ReplaceExisting: Boolean; const EnableShowColliders: Boolean);
var
  SelectedList, Transforms: TComponentList;
  SelectedCount, I, ModifiedCount: Integer;
  T: TCastleTransform;
  ExistingCollider, NewCollider: TCastleCollider;
  ExistingRBody: TCastleRigidBody;
  ColliderClass: TComponentClass;
begin
  if DesignOwner = nil then Exit;

  Transforms := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] is TCastleTransform) and
             (not (SelectedList[I] is TCastleAbstractRootTransform)) and
             Selectable(SelectedList[I]) and
             (not IsComponentLocked(SelectedList[I])) then
            Transforms.Add(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;

    if (Transforms.Count = 0) and (CurrentTransform <> nil) and
       (not (CurrentTransform is TCastleAbstractRootTransform)) and
       Selectable(CurrentTransform) and (not IsComponentLocked(CurrentTransform)) then
      Transforms.Add(CurrentTransform);

    if Transforms.Count = 0 then
    begin
      ErrorBox('Select at least one unlocked 3D transform to configure physics colliders.');
      Exit;
    end;

    ModifiedCount := 0;
    for I := 0 to Transforms.Count - 1 do
    begin
      T := TCastleTransform(Transforms[I]);
      ExistingCollider := T.FindBehavior(TCastleCollider) as TCastleCollider;
      ExistingRBody := T.FindBehavior(TCastleRigidBody) as TCastleRigidBody;

      if ColliderShapeMode = 6 then
      begin
        // Remove existing collider & rigid body
        if (ExistingCollider <> nil) and Deletable(ExistingCollider) then
        begin
          FreeComponentRecursively(ExistingCollider);
          Inc(ModifiedCount);
        end;
        if (ExistingRBody <> nil) and Deletable(ExistingRBody) then
        begin
          FreeComponentRecursively(ExistingRBody);
          Inc(ModifiedCount);
        end;
        Continue;
      end;

      if (ExistingCollider <> nil) and ReplaceExisting and Deletable(ExistingCollider) then
      begin
        FreeComponentRecursively(ExistingCollider);
        ExistingCollider := nil;
      end;

      if ExistingCollider = nil then
      begin
        case ColliderShapeMode of
          0: begin
               if T is TCastleSphere then
                 ColliderClass := TCastleSphereCollider
               else if T is TCastleCylinder then
                 ColliderClass := TCastleCapsuleCollider
               else if T is TCastlePlane then
                 ColliderClass := TCastlePlaneCollider
               else if (RigidBodyMode = 0) and T.HasColliderMesh and (T is TCastleScene) then
                 ColliderClass := TCastleMeshCollider
               else
                 ColliderClass := TCastleBoxCollider;
             end;
          1: ColliderClass := TCastleBoxCollider;
          2: ColliderClass := TCastleSphereCollider;
          3: ColliderClass := TCastleCapsuleCollider;
          4: ColliderClass := TCastleMeshCollider;
          5: ColliderClass := TCastlePlaneCollider;
          else ColliderClass := TCastleBoxCollider;
        end;

        NewCollider := ColliderClass.Create(DesignOwner) as TCastleCollider;
        NewCollider.Name := ProposeComponentName(ColliderClass, DesignOwner, '');
        T.AddBehavior(NewCollider);
        if (NewCollider is TCastleMeshCollider) and T.HasColliderMesh then
          TCastleMeshCollider(NewCollider).Mesh := T;
        NewCollider.AutoSize := true;
        NewCollider.CalculateSize;
        Inc(ModifiedCount);
      end;

      if RigidBodyMode in [0..3] then
      begin
        if ExistingRBody = nil then
        begin
          ExistingRBody := TCastleRigidBody.Create(DesignOwner);
          ExistingRBody.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, '');
          T.AddBehavior(ExistingRBody);
        end;
        case RigidBodyMode of
          0: begin
               ExistingRBody.Dynamic := false;
               ExistingRBody.Animated := false;
               ExistingRBody.Trigger := false;
             end;
          1: begin
               ExistingRBody.Dynamic := true;
               ExistingRBody.Animated := false;
               ExistingRBody.Gravity := true;
               ExistingRBody.Trigger := false;
             end;
          2: begin
               ExistingRBody.Dynamic := true;
               ExistingRBody.Animated := true;
               ExistingRBody.Gravity := false;
               ExistingRBody.Trigger := false;
             end;
          3: begin
               ExistingRBody.Dynamic := false;
               ExistingRBody.Animated := false;
               ExistingRBody.Trigger := true;
             end;
        end;
        Inc(ModifiedCount);
      end;
    end;

    if EnableShowColliders and (ColliderShapeMode <> 6) then
      ShowColliders := true
    else
      UpdateColliders;

    if ModifiedCount > 0 then
    begin
      UpdateDesign;
      SetSelected(Transforms);
      ModifiedOutsideObjectInspector(
        Format('Quick Physics Collider Setup on %d Transform(s)', [Transforms.Count]),
        ucHigh);
    end;
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ShowQuickAddColliderDialog;
var
  Dialog: TForm;
  LblShape, LblBody: TLabel;
  ComboShape, ComboBody: TComboBox;
  CheckReplace, CheckShowWireframe: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and
     ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one 3D transform to configure physics colliders.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick Physics Collider & RigidBody Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 270;

    LblShape := TLabel.Create(Dialog);
    LblShape.Left := 16;
    LblShape.Top := 16;
    LblShape.Caption := 'Collider Shape:';
    LblShape.Parent := Dialog;

    ComboShape := TComboBox.Create(Dialog);
    ComboShape.Left := 16;
    ComboShape.Top := 38;
    ComboShape.Width := 424;
    ComboShape.Style := csDropDownList;
    ComboShape.Items.Add('Auto-Detect (Sphere/Capsule/Plane/Mesh or Box Collider)');
    ComboShape.Items.Add('Box Collider (TCastleBoxCollider - AutoSize)');
    ComboShape.Items.Add('Sphere Collider (TCastleSphereCollider - AutoSize)');
    ComboShape.Items.Add('Capsule Collider (TCastleCapsuleCollider - AutoSize)');
    ComboShape.Items.Add('Mesh Collider (TCastleMeshCollider - Static Triangle Mesh)');
    ComboShape.Items.Add('Plane Collider (TCastlePlaneCollider - Infinite Floor)');
    ComboShape.Items.Add('Remove Existing Collider & RigidBody Behaviors');
    ComboShape.ItemIndex := 0;
    ComboShape.Parent := Dialog;

    LblBody := TLabel.Create(Dialog);
    LblBody.Left := 16;
    LblBody.Top := 74;
    LblBody.Caption := 'RigidBody Mode (TCastleRigidBody):';
    LblBody.Parent := Dialog;

    ComboBody := TComboBox.Create(Dialog);
    ComboBody.Left := 16;
    ComboBody.Top := 96;
    ComboBody.Width := 424;
    ComboBody.Style := csDropDownList;
    ComboBody.Items.Add('Static Collider (Dynamic = False, Animated = False)');
    ComboBody.Items.Add('Dynamic Physics Body (Dynamic = True, Gravity = True)');
    ComboBody.Items.Add('Kinematic / Animated Body (Dynamic = True, Animated = True)');
    ComboBody.Items.Add('Trigger Volume Only (Dynamic = False, Trigger = True)');
    ComboBody.Items.Add('Collider Only (Do not add TCastleRigidBody)');
    ComboBody.ItemIndex := 0;
    ComboBody.Parent := Dialog;

    CheckReplace := TCheckBox.Create(Dialog);
    CheckReplace.Left := 16;
    CheckReplace.Top := 136;
    CheckReplace.Caption := 'Replace existing TCastleCollider on selected transforms';
    CheckReplace.Checked := true;
    CheckReplace.Parent := Dialog;

    CheckShowWireframe := TCheckBox.Create(Dialog);
    CheckShowWireframe.Left := 16;
    CheckShowWireframe.Top := 164;
    CheckShowWireframe.Caption := 'Enable Show Colliders wireframe visualization in viewport';
    CheckShowWireframe.Checked := true;
    CheckShowWireframe.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Physics Setup';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickPhysicsCollider(
        ComboShape.ItemIndex,
        ComboBody.ItemIndex,
        CheckReplace.Checked,
        CheckShowWireframe.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonQuickColliderClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssCtrl in ShiftState then
    ApplyQuickPhysicsCollider(1, 1, true, true)
  else if ssShift in ShiftState then
    ApplyQuickPhysicsCollider(1, 0, true, true)
  else
    ShowQuickAddColliderDialog;
end;

procedure TDesignFrame.MenuTreeViewItemQuickColliderClick(Sender: TObject);
begin
  ShowQuickAddColliderDialog;
end;

procedure TDesignFrame.CopyAllComponentProperties;
var
  Sel: TComponent;
begin
  Sel := SelectedComponent;
  if (Sel = nil) or (csSubComponent in Sel.ComponentStyle) then
  begin
    ErrorBox('Select a single component (not a subcomponent) to copy all published properties from.');
    Exit;
  end;
  FCopiedComponentPropsJson := ComponentToString(Sel);
  FCopiedComponentPropsSourceName := Sel.Name;
  FCopiedComponentPropsClassName := Sel.ClassName;
end;

procedure TDesignFrame.PasteAllComponentProperties;

  procedure CopyPublishedPropsRecursive(const SrcObj, DstObj: TObject);
  var
    PropList: PPropList;
    PropCount, PIdx: Integer;
    DstProp, SrcProp: PPropInfo;
    PropName: String;
    SrcSubObj, DstSubObj, ResolvedComp: TObject;
  begin
    if (SrcObj = nil) or (DstObj = nil) then Exit;
    PropCount := GetPropList(DstObj.ClassInfo, tkProperties, nil);
    if PropCount <= 0 then Exit;
    GetMem(PropList, PropCount * SizeOf(Pointer));
    try
      GetPropList(DstObj.ClassInfo, tkProperties, PropList);
      for PIdx := 0 to PropCount - 1 do
      begin
        DstProp := PropList^[PIdx];
        if DstProp = nil then Continue;
        PropName := DstProp^.Name;
        if SameText(PropName, 'Name') or SameText(PropName, 'Tag') then
          Continue;

        SrcProp := GetPropInfo(SrcObj.ClassInfo, PropName);
        if (SrcProp = nil) or (SrcProp^.PropType <> DstProp^.PropType) then
          Continue;

        case DstProp^.PropType^.Kind of
          tkInteger, tkChar, tkEnumeration, tkBool, tkWChar, tkSet:
            if DstProp^.SetProc <> nil then
              SetOrdProp(DstObj, DstProp, GetOrdProp(SrcObj, SrcProp));
          tkFloat:
            if DstProp^.SetProc <> nil then
              SetFloatProp(DstObj, DstProp, GetFloatProp(SrcObj, SrcProp));
          tkInt64, tkQWord:
            if DstProp^.SetProc <> nil then
              SetInt64Prop(DstObj, DstProp, GetInt64Prop(SrcObj, SrcProp));
          tkSString, tkLString, tkAString:
            if DstProp^.SetProc <> nil then
              SetStrProp(DstObj, DstProp, GetStrProp(SrcObj, SrcProp));
          tkClass:
            begin
              SrcSubObj := GetObjectProp(SrcObj, SrcProp);
              DstSubObj := GetObjectProp(DstObj, DstProp);
              if (SrcSubObj <> nil) and (DstSubObj <> nil) and
                 (SrcSubObj.ClassType = DstSubObj.ClassType) and
                 ((not (DstSubObj is TComponent)) or
                  (csSubComponent in TComponent(DstSubObj).ComponentStyle)) then
              begin
                CopyPublishedPropsRecursive(SrcSubObj, DstSubObj);
              end else
              if (DstProp^.SetProc <> nil) and (SrcSubObj is TComponent) and
                 (not (csSubComponent in TComponent(SrcSubObj).ComponentStyle)) and
                 (DesignOwner <> nil) then
              begin
                ResolvedComp := DesignOwner.FindComponent(TComponent(SrcSubObj).Name);
                if (ResolvedComp <> nil) and (ResolvedComp <> DstObj) then
                  SetObjectProp(DstObj, DstProp, ResolvedComp);
              end;
            end;
        end;
      end;
    finally
      FreeMem(PropList);
    end;
  end;

var
  TempOwner, SrcComp: TComponent;
  SelectedList: TComponentList;
  SelectedCount, I, PastedCount: Integer;
begin
  if (FCopiedComponentPropsJson = '') or (DesignOwner = nil) then
  begin
    ErrorBox('Copy component properties first using "Copy All Published Component Properties".');
    Exit;
  end;

  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList = nil) or (SelectedList.Count = 0) then
    begin
      ErrorBox('Select one or more target components to paste properties onto.');
      Exit;
    end;

    TempOwner := TComponent.Create(nil);
    try
      SrcComp := StringToComponent(FCopiedComponentPropsJson, TempOwner);
      PastedCount := 0;
      for I := 0 to SelectedList.Count - 1 do
      begin
        if (SelectedList[I] = nil) or IsComponentLocked(SelectedList[I]) or
           (csSubComponent in SelectedList[I].ComponentStyle) then
          Continue;
        CopyPublishedPropsRecursive(SrcComp, SelectedList[I]);
        Inc(PastedCount);
      end;

      if PastedCount > 0 then
      begin
        UpdateDesign;
        SetSelected(SelectedList);
        ModifiedOutsideObjectInspector(
          Format('Paste Properties from %s (%s) onto %d Component(s)',
            [FCopiedComponentPropsSourceName, FCopiedComponentPropsClassName, PastedCount]),
          ucHigh);
      end;
    finally
      FreeAndNil(TempOwner);
    end;
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemCopyPropsClick(Sender: TObject);
begin
  CopyAllComponentProperties;
end;

procedure TDesignFrame.MenuTreeViewItemPastePropsClick(Sender: TObject);
begin
  PasteAllComponentProperties;
end;

procedure TDesignFrame.MoveSelectedInParentOrder(const MoveUp: Boolean;
  const MoveToExtreme: Boolean);
var
  Sel: TComponent;
  T, ParentT: TCastleTransform;
  UI, ParentUI: TCastleUserInterface;
  CurIdx, TargetIdx, I: Integer;
  DirStr: String;
begin
  Sel := SelectedComponent;
  if (Sel = nil) or (Sel = FDesignRoot) or (not Deletable(Sel)) or IsComponentLocked(Sel) then
    Exit;

  if MoveUp then
  begin
    if MoveToExtreme then DirStr := 'Top/First' else DirStr := 'Up';
  end else
  begin
    if MoveToExtreme then DirStr := 'Bottom/Last' else DirStr := 'Down';
  end;

  if Sel is TCastleTransform then
  begin
    T := TCastleTransform(Sel);
    ParentT := T.Parent;
    if ParentT = nil then Exit;
    CurIdx := ParentT.List.IndexOf(T);
    if CurIdx < 0 then Exit;

    TargetIdx := -1;
    if MoveUp then
    begin
      if MoveToExtreme then
      begin
        for I := 0 to CurIdx - 1 do
          if Selectable(ParentT[I]) and Deletable(ParentT[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end else
      begin
        for I := CurIdx - 1 downto 0 do
          if Selectable(ParentT[I]) and Deletable(ParentT[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end;
    end else
    begin
      if MoveToExtreme then
      begin
        for I := ParentT.Count - 1 downto CurIdx + 1 do
          if Selectable(ParentT[I]) and Deletable(ParentT[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end else
      begin
        for I := CurIdx + 1 to ParentT.Count - 1 do
          if Selectable(ParentT[I]) and Deletable(ParentT[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end;
    end;

    if (TargetIdx < 0) or (TargetIdx = CurIdx) then Exit;
    ParentT.Remove(T);
    ParentT.Insert(TargetIdx, T);
    UpdateDesign;
    SelectedComponent := T;
    ModifiedOutsideObjectInspector(
      Format('Move %s %s in %s', [T.Name, DirStr, ParentT.Name]),
      ucHigh);
  end else
  if Sel is TCastleUserInterface then
  begin
    UI := TCastleUserInterface(Sel);
    ParentUI := UI.Parent;
    if ParentUI = nil then Exit;
    CurIdx := ParentUI.IndexOfControl(UI);
    if CurIdx < 0 then Exit;

    TargetIdx := -1;
    if MoveUp then
    begin
      if MoveToExtreme then
      begin
        for I := 0 to CurIdx - 1 do
          if Selectable(ParentUI.Controls[I]) and Deletable(ParentUI.Controls[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end else
      begin
        for I := CurIdx - 1 downto 0 do
          if Selectable(ParentUI.Controls[I]) and Deletable(ParentUI.Controls[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end;
    end else
    begin
      if MoveToExtreme then
      begin
        for I := ParentUI.ControlsCount - 1 downto CurIdx + 1 do
          if Selectable(ParentUI.Controls[I]) and Deletable(ParentUI.Controls[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end else
      begin
        for I := CurIdx + 1 to ParentUI.ControlsCount - 1 do
          if Selectable(ParentUI.Controls[I]) and Deletable(ParentUI.Controls[I]) then
          begin
            TargetIdx := I;
            Break;
          end;
      end;
    end;

    if (TargetIdx < 0) or (TargetIdx = CurIdx) then Exit;
    ParentUI.RemoveControl(UI);
    ParentUI.InsertControl(TargetIdx, UI);
    UpdateDesign;
    SelectedComponent := UI;
    ModifiedOutsideObjectInspector(
      Format('Move UI %s %s in %s', [UI.Name, DirStr, ParentUI.Name]),
      ucHigh);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemMoveUpClick(Sender: TObject);
begin
  MoveSelectedInParentOrder(true, ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.MenuTreeViewItemMoveDownClick(Sender: TObject);
begin
  MoveSelectedInParentOrder(false, ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.SelectComponentReferences(const SelectReferencedTargets: Boolean);
var
  Sel: TComponent;
  ReferencingList, ReferencedList: TComponentList;

  function ObjectReferencesTarget(const Obj: TObject; const Target: TComponent): Boolean;
  var
    PropList: PPropList;
    PropCount, PIdx: Integer;
    PropInfo: PPropInfo;
    ValObj: TObject;
  begin
    Result := false;
    if (Obj = nil) or (Target = nil) then Exit;
    PropCount := GetPropList(Obj.ClassInfo, [tkClass], nil);
    if PropCount <= 0 then Exit;
    GetMem(PropList, PropCount * SizeOf(Pointer));
    try
      GetPropList(Obj.ClassInfo, [tkClass], PropList);
      for PIdx := 0 to PropCount - 1 do
      begin
        PropInfo := PropList^[PIdx];
        if PropInfo = nil then Continue;
        if SameText(PropInfo^.Name, 'Owner') or SameText(PropInfo^.Name, 'Parent') or
           SameText(PropInfo^.Name, 'World') then
          Continue;
        ValObj := GetObjectProp(Obj, PropInfo);
        if ValObj = Target then
          Exit(true);
      end;
    finally
      FreeMem(PropList);
    end;
  end;

  procedure CollectTargetsReferencedBy(const Obj: TObject);
  var
    PropList: PPropList;
    PropCount, PIdx: Integer;
    PropInfo: PPropInfo;
    ValObj: TObject;
    ValComp: TComponent;
  begin
    if Obj = nil then Exit;
    PropCount := GetPropList(Obj.ClassInfo, [tkClass], nil);
    if PropCount <= 0 then Exit;
    GetMem(PropList, PropCount * SizeOf(Pointer));
    try
      GetPropList(Obj.ClassInfo, [tkClass], PropList);
      for PIdx := 0 to PropCount - 1 do
      begin
        PropInfo := PropList^[PIdx];
        if PropInfo = nil then Continue;
        if SameText(PropInfo^.Name, 'Owner') or SameText(PropInfo^.Name, 'Parent') or
           SameText(PropInfo^.Name, 'World') then
          Continue;
        ValObj := GetObjectProp(Obj, PropInfo);
        if (ValObj is TComponent) then
        begin
          ValComp := TComponent(ValObj);
          if (ValComp <> Sel) and Selectable(ValComp) and
             (not (csSubComponent in ValComp.ComponentStyle)) and
             (not IsComponentLocked(ValComp)) and
             (ReferencedList.IndexOf(ValComp) = -1) then
            ReferencedList.Add(ValComp);
        end;
      end;
    finally
      FreeMem(PropList);
    end;
  end;

  procedure TraverseDesignForRefs(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
    SelectableOwner: TComponent;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;

    if (C <> Sel) and ObjectReferencesTarget(C, Sel) then
    begin
      SelectableOwner := C;
      if (SelectableOwner is TCastleBehavior) and (TCastleBehavior(SelectableOwner).Parent <> nil) then
        SelectableOwner := TCastleBehavior(SelectableOwner).Parent;
      if Selectable(SelectableOwner) and (not IsComponentLocked(SelectableOwner)) and
         (ReferencingList.IndexOf(SelectableOwner) = -1) then
        ReferencingList.Add(SelectableOwner);
    end;

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for ChildIdx := 0 to CC.NonVisualComponentsCount - 1 do
        TraverseDesignForRefs(CC.NonVisualComponents[ChildIdx]);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.BehaviorsCount - 1 do
        TraverseDesignForRefs(T.Behaviors[ChildIdx]);
      for ChildIdx := 0 to T.Count - 1 do
        TraverseDesignForRefs(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        TraverseDesignForRefs(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        TraverseDesignForRefs(UI.Controls[ChildIdx]);
    end;
  end;

var
  I: Integer;
begin
  Sel := SelectedComponent;
  if (Sel = nil) or (FDesignRoot = nil) then Exit;

  ReferencingList := TComponentList.Create(false);
  ReferencedList := TComponentList.Create(false);
  try
    CollectTargetsReferencedBy(Sel);
    if Sel is TCastleTransform then
      for I := 0 to TCastleTransform(Sel).BehaviorsCount - 1 do
        CollectTargetsReferencedBy(TCastleTransform(Sel).Behaviors[I]);

    TraverseDesignForRefs(FDesignRoot);

    if SelectReferencedTargets then
    begin
      if ReferencedList.Count > 0 then
        SetSelected(ReferencedList)
      else if ReferencingList.Count > 0 then
        SetSelected(ReferencingList)
      else
        InfoBox(Format('No components are referenced by or referencing "%s".', [Sel.Name]));
    end else
    begin
      if ReferencingList.Count > 0 then
        SetSelected(ReferencingList)
      else if ReferencedList.Count > 0 then
        SetSelected(ReferencedList)
      else
        InfoBox(Format('No components in the design reference "%s" (or are referenced by it).', [Sel.Name]));
    end;
  finally
    FreeAndNil(ReferencedList);
    FreeAndNil(ReferencingList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSelectReferencesClick(Sender: TObject);
begin
  SelectComponentReferences(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.CaptureViewportScreenshot(const HideEditorOverlays: Boolean);
var
  SaveDlg: TSaveDialog;
  SaveUrl, BaseName: String;
  OldLayerExists, OldCamPreviewExists: Boolean;
begin
  if (CastleControl = nil) or (CastleControl.Container = nil) then Exit;

  SaveDlg := TSaveDialog.Create(Self);
  try
    SaveDlg.Title := 'Save Viewport Screenshot';
    SaveDlg.Filter := 'PNG Image (*.png)|*.png|JPEG Image (*.jpg)|*.jpg|All Files (*.*)|*.*';
    SaveDlg.DefaultExt := 'png';
    SaveDlg.Options := [ofOverwritePrompt, ofPathMustExist];
    SaveDlg.InitialDir := UriToFilenameSafe(ApplicationDataOverride);
    if FDesignUrl <> '' then
      BaseName := DeleteUriExt(ExtractUriName(FDesignUrl)) + '_screenshot.png'
    else if FDesignRoot <> nil then
      BaseName := FDesignRoot.Name + '_screenshot.png'
    else
      BaseName := 'viewport_screenshot.png';
    SaveDlg.FileName := BaseName;

    if not SaveDlg.Execute then Exit;
    SaveUrl := FilenameToUriSafe(SaveDlg.FileName);
  finally
    FreeAndNil(SaveDlg);
  end;

  OldLayerExists := (FDesignerLayer <> nil) and FDesignerLayer.Exists;
  OldCamPreviewExists := (CameraPreview <> nil) and (CameraPreview.UiRoot <> nil) and CameraPreview.UiRoot.Exists;
  try
    if HideEditorOverlays then
    begin
      if FDesignerLayer <> nil then
        FDesignerLayer.Exists := false;
      if (CameraPreview <> nil) and (CameraPreview.UiRoot <> nil) then
        CameraPreview.UiRoot.Exists := false;
    end;
    CastleControl.Container.SaveScreen(SaveUrl);
  finally
    if FDesignerLayer <> nil then
      FDesignerLayer.Exists := OldLayerExists;
    if (CameraPreview <> nil) and (CameraPreview.UiRoot <> nil) then
      CameraPreview.UiRoot.Exists := OldCamPreviewExists;
  end;
end;

procedure TDesignFrame.ButtonCaptureScreenshotClick(Sender: TObject);
begin
  CaptureViewportScreenshot(not (ssShift in GetKeyShiftState));
end;

procedure TDesignFrame.FlattenSelectedHierarchy(const PreserveWorldTransform: Boolean);
var
  SelectedList, MovedList: TComponentList;
  SelectedCount, I: Integer;
  C: TComponent;
  T, TargetRootT: TCastleTransform;
  UI, TargetRootUI: TCastleUserInterface;
  HasWorld: Boolean;
  WorldPos, WorldDir, WorldUp, WorldScale, ParentScale: TVector3;
  OldRect: TFloatRectangle;
begin
  if FDesignRoot = nil then Exit;

  GetSelected(SelectedList, SelectedCount, false);
  MovedList := TComponentList.Create(false);
  try
    if (SelectedList = nil) or (SelectedList.Count = 0) then Exit;

    for I := 0 to SelectedList.Count - 1 do
    begin
      C := SelectedList[I];
      if (C = nil) or (C = FDesignRoot) or (not Deletable(C)) or IsComponentLocked(C) then
        Continue;

      if C is TCastleTransform then
      begin
        T := TCastleTransform(C);
        if FDesignRoot is TCastleTransform then
          TargetRootT := TCastleTransform(FDesignRoot)
        else if T.World <> nil then
          TargetRootT := T.World
        else if CurrentViewport <> nil then
          TargetRootT := CurrentViewport.Items
        else
          TargetRootT := nil;

        if (TargetRootT = nil) or (T.Parent = nil) or (T.Parent = TargetRootT) then
          Continue;

        HasWorld := PreserveWorldTransform and T.HasWorldTransform;
        if HasWorld then
        begin
          T.GetWorldView(WorldPos, WorldDir, WorldUp);
          WorldScale := ScaleFromMatrix(T.WorldTransform);
        end;

        T.Parent.Remove(T);
        TargetRootT.Add(T);

        if HasWorld then
        begin
          T.SetWorldView(WorldPos, WorldDir, WorldUp);
          if TargetRootT.HasWorldTransform then
          begin
            ParentScale := ScaleFromMatrix(TargetRootT.WorldTransform);
            T.Scale := Vector3(
              WorldScale.X / Max(0.0001, ParentScale.X),
              WorldScale.Y / Max(0.0001, ParentScale.Y),
              WorldScale.Z / Max(0.0001, ParentScale.Z));
          end else
            T.Scale := WorldScale;
        end;
        MovedList.Add(T);
      end else
      if (C is TCastleUserInterface) and (FDesignRoot is TCastleUserInterface) then
      begin
        UI := TCastleUserInterface(C);
        TargetRootUI := TCastleUserInterface(FDesignRoot);
        if (UI.Parent = nil) or (UI.Parent = TargetRootUI) then
          Continue;

        OldRect := UI.RenderRectWithBorder;
        UI.Parent.RemoveControl(UI);
        TargetRootUI.InsertFront(UI);
        if PreserveWorldTransform and (not OldRect.IsEmpty) then
          AdjustUserInterfaceAnchorsToKeepRect(UI, OldRect);
        MovedList.Add(UI);
      end;
    end;

    if MovedList.Count > 0 then
    begin
      UpdateDesign;
      SetSelected(MovedList);
      ModifiedOutsideObjectInspector(
        Format('Flatten / Unparent %d Component(s) to World Root', [MovedList.Count]),
        ucHigh);
    end else
      InfoBox('Selected component(s) are already at the top-level root.');
  finally
    FreeAndNil(MovedList);
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemFlattenSelectedClick(Sender: TObject);
begin
  FlattenSelectedHierarchy(not (ssShift in GetKeyShiftState));
end;

procedure TDesignFrame.FreezeSelectedPrimitiveScale(const BakeIntoChildrenScale: Boolean);
var
  Transforms: TComponentList;
  I, ChildIdx, FrozenCount: Integer;
  T, ChildT: TCastleTransform;
  S, AbsS: TVector3;
  Collider: TCastleCollider;
  IsPrimitive: Boolean;
begin
  Transforms := TComponentList.Create(false);
  try
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    begin
      for I := 0 to TransformManipulate.SelectedCount - 1 do
        if (TransformManipulate.Selected[I] <> nil) and
           (not IsComponentLocked(TransformManipulate.Selected[I])) then
          Transforms.Add(TransformManipulate.Selected[I]);
    end else
    if (CurrentTransform <> nil) and (not IsComponentLocked(CurrentTransform)) then
      Transforms.Add(CurrentTransform);

    if Transforms.Count = 0 then
    begin
      ErrorBox('Select at least one unlocked 3D transform to freeze/bake scale.');
      Exit;
    end;

    FrozenCount := 0;
    for I := 0 to Transforms.Count - 1 do
    begin
      T := TCastleTransform(Transforms[I]);
      S := T.Scale;
      AbsS := Vector3(Abs(S.X), Abs(S.Y), Abs(S.Z));
      if TVector3.Equals(S, Vector3(1, 1, 1), 0.0001) then
        Continue;

      IsPrimitive := false;
      if T is TCastleBox then
      begin
        TCastleBox(T).Size := Vector3(
          TCastleBox(T).Size.X * AbsS.X,
          TCastleBox(T).Size.Y * AbsS.Y,
          TCastleBox(T).Size.Z * AbsS.Z);
        IsPrimitive := true;
      end else
      if T is TCastleSphere then
      begin
        TCastleSphere(T).Radius := TCastleSphere(T).Radius * ((AbsS.X + AbsS.Y + AbsS.Z) / 3.0);
        IsPrimitive := true;
      end else
      if T is TCastleCylinder then
      begin
        TCastleCylinder(T).Radius := TCastleCylinder(T).Radius * ((AbsS.X + AbsS.Z) * 0.5);
        TCastleCylinder(T).Height := TCastleCylinder(T).Height * AbsS.Y;
        IsPrimitive := true;
      end else
      if T is TCastleCone then
      begin
        TCastleCone(T).BottomRadius := TCastleCone(T).BottomRadius * ((AbsS.X + AbsS.Z) * 0.5);
        TCastleCone(T).Height := TCastleCone(T).Height * AbsS.Y;
        IsPrimitive := true;
      end else
      if T is TCastlePlane then
      begin
        TCastlePlane(T).Size := Vector2(
          TCastlePlane(T).Size.X * AbsS.X,
          TCastlePlane(T).Size.Y * AbsS.Z);
        IsPrimitive := true;
      end;

      for ChildIdx := 0 to T.Count - 1 do
        if Selectable(T[ChildIdx]) then
        begin
          ChildT := T[ChildIdx];
          ChildT.Translation := Vector3(
            ChildT.Translation.X * S.X,
            ChildT.Translation.Y * S.Y,
            ChildT.Translation.Z * S.Z);
          if BakeIntoChildrenScale or (not IsPrimitive) then
            ChildT.Scale := Vector3(
              ChildT.Scale.X * AbsS.X,
              ChildT.Scale.Y * AbsS.Y,
              ChildT.Scale.Z * AbsS.Z);
        end;

      T.Scale := Vector3(1, 1, 1);
      Collider := T.FindBehavior(TCastleCollider) as TCastleCollider;
      if (Collider <> nil) and Collider.AutoSize then
        Collider.CalculateSize;
      Inc(FrozenCount);
    end;

    if FrozenCount > 0 then
    begin
      UpdateColliders;
      UpdateDesign;
      SetSelected(Transforms);
      ModifiedOutsideObjectInspector(
        Format('Bake / Freeze Scale on %d Transform(s)', [FrozenCount]),
        ucHigh);
    end else
      InfoBox('Selected 3D transform(s) already have unit scale (1, 1, 1).');
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ButtonFreezeScaleClick(Sender: TObject);
begin
  FreezeSelectedPrimitiveScale(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.MenuTreeViewItemFreezeScaleClick(Sender: TObject);
begin
  FreezeSelectedPrimitiveScale(ssShift in GetKeyShiftState);
end;

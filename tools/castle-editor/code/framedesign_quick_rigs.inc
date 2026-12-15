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

{ Quick 3D Level/Lighting/Physics/Navigation Rigs, 2D HUD Builders & Readiness Auditor. }
procedure TDesignFrame.ApplyQuickLightingRig(const RigPreset, ColorPreset: Integer;
  const BaseIntensity, RigRadius: Single; const EnableShadows: Boolean);
var
  TargetParent, RigGroup: TCastleTransform;
  FocusCenter, LightPos, DirToCenter: TVector3;
  EffRadius, AngleRad: Single;
  KeyColor, FillColor, RimColor: TCastleColorRGB;
  DirLight: TCastleDirectionalLight;
  PtLight: TCastlePointLight;
  BBox: TBox3D;
  I: Integer;
begin
  if DesignOwner = nil then Exit;
  if FDesignRoot is TCastleTransform then
    TargetParent := TCastleTransform(FDesignRoot)
  else if CurrentViewport <> nil then
    TargetParent := CurrentViewport.Items
  else
  begin
    ErrorBox('Select a 3D viewport or transform design before creating a lighting rig.');
    Exit;
  end;

  FocusCenter := TVector3.Zero;
  EffRadius := Max(1.0, RigRadius);
  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    FocusCenter := TransformManipulate.SelectionWorkingCenter
  else if CurrentTransform <> nil then
  begin
    BBox := CurrentTransform.WorldBoundingBox;
    if not BBox.IsEmpty then
      FocusCenter := BBox.Center
    else
      FocusCenter := CurrentTransform.WorldTranslation;
  end;

  case ColorPreset of
    1: begin // Warm Golden / Sunset
         KeyColor  := Vector3(1.00, 0.86, 0.68);
         FillColor := Vector3(0.55, 0.72, 0.96);
         RimColor  := Vector3(1.00, 0.92, 0.78);
       end;
    2: begin // Cool Sci-Fi / Moonlight
         KeyColor  := Vector3(0.76, 0.90, 1.00);
         FillColor := Vector3(0.45, 0.62, 0.95);
         RimColor  := Vector3(0.90, 0.68, 1.00);
       end;
    3: begin // Dramatic High-Contrast
         KeyColor  := Vector3(1.00, 0.95, 0.88);
         FillColor := Vector3(0.35, 0.45, 0.65);
         RimColor  := Vector3(1.00, 0.55, 0.32);
       end;
    else begin // Neutral Studio
         KeyColor  := Vector3(1.00, 0.98, 0.95);
         FillColor := Vector3(0.75, 0.85, 1.00);
         RimColor  := Vector3(0.95, 0.95, 1.00);
       end;
  end;

  RigGroup := TCastleTransform.Create(DesignOwner);
  RigGroup.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'LightingRig');
  RigGroup.Translation := FocusCenter;
  TargetParent.Add(RigGroup);

  case RigPreset of
    0: begin // Outdoor Sun + Sky Fill Rig
         DirLight := TCastleDirectionalLight.Create(DesignOwner);
         DirLight.Name := ProposeComponentName(TCastleDirectionalLight, DesignOwner, 'SunKeyLight');
         DirLight.Translation := Vector3(EffRadius * 0.5, EffRadius, EffRadius * 0.4);
         DirToCenter := -DirLight.Translation.Normalize;
         DirLight.Direction := DirToCenter;
         DirLight.Color := KeyColor;
         DirLight.Intensity := BaseIntensity;
         DirLight.Shadows := EnableShadows;
         RigGroup.Add(DirLight);

         DirLight := TCastleDirectionalLight.Create(DesignOwner);
         DirLight.Name := ProposeComponentName(TCastleDirectionalLight, DesignOwner, 'SkyFillLight');
         DirLight.Translation := Vector3(-EffRadius * 0.5, EffRadius * 0.8, -EffRadius * 0.4);
         DirLight.Direction := -DirLight.Translation.Normalize;
         DirLight.Color := FillColor;
         DirLight.Intensity := BaseIntensity * 0.35;
         DirLight.Shadows := false;
         RigGroup.Add(DirLight);
       end;
    1: begin // 3-Point Studio Rig (Key + Fill + Rim)
         // Key Light (front-right, elevated 45 deg)
         DirLight := TCastleDirectionalLight.Create(DesignOwner);
         DirLight.Name := ProposeComponentName(TCastleDirectionalLight, DesignOwner, 'StudioKeyLight');
         DirLight.Translation := Vector3(EffRadius * 0.7, EffRadius * 0.8, EffRadius * 0.7);
         DirLight.Direction := -DirLight.Translation.Normalize;
         DirLight.Color := KeyColor;
         DirLight.Intensity := BaseIntensity;
         DirLight.Shadows := EnableShadows;
         RigGroup.Add(DirLight);

         // Fill Light (front-left, softer)
         DirLight := TCastleDirectionalLight.Create(DesignOwner);
         DirLight.Name := ProposeComponentName(TCastleDirectionalLight, DesignOwner, 'StudioFillLight');
         DirLight.Translation := Vector3(-EffRadius * 0.8, EffRadius * 0.45, EffRadius * 0.6);
         DirLight.Direction := -DirLight.Translation.Normalize;
         DirLight.Color := FillColor;
         DirLight.Intensity := BaseIntensity * 0.45;
         DirLight.Shadows := false;
         RigGroup.Add(DirLight);

         // Rim / Back Light (behind subject, elevated)
         DirLight := TCastleDirectionalLight.Create(DesignOwner);
         DirLight.Name := ProposeComponentName(TCastleDirectionalLight, DesignOwner, 'StudioRimLight');
         DirLight.Translation := Vector3(0.0, EffRadius * 0.75, -EffRadius * 0.85);
         DirLight.Direction := -DirLight.Translation.Normalize;
         DirLight.Color := RimColor;
         DirLight.Intensity := BaseIntensity * 0.65;
         DirLight.Shadows := false;
         RigGroup.Add(DirLight);
       end;
    2: begin // Point Light Ring (6 Omni Lights)
         for I := 0 to 5 do
         begin
           AngleRad := (2.0 * Pi * I) / 6.0;
           LightPos := Vector3(Cos(AngleRad) * EffRadius, EffRadius * 0.45, Sin(AngleRad) * EffRadius);
           PtLight := TCastlePointLight.Create(DesignOwner);
           PtLight.Name := ProposeComponentName(TCastlePointLight, DesignOwner, 'RingPointLight');
           PtLight.Translation := LightPos;
           if Odd(I) then
             PtLight.Color := FillColor
           else
             PtLight.Color := KeyColor;
           PtLight.Intensity := BaseIntensity * 0.65;
           PtLight.Shadows := EnableShadows and (I = 0);
           RigGroup.Add(PtLight);
         end;
       end;
  end;

  UpdateDesign;
  SelectedComponent := RigGroup;
  ModifiedOutsideObjectInspector(
    Format('Create 3D Lighting Rig "%s"', [RigGroup.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickLightingRigDialog;
var
  Dialog: TForm;
  LblPreset, LblColor, LblIntensity, LblRadius: TLabel;
  ComboPreset, ComboColor: TComboBox;
  SpinIntensity, SpinRadius: TFloatSpinEdit;
  CheckShadows: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Open or select a 3D viewport or transform design to generate a lighting rig.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Lighting Rig / Preset Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 440;
    Dialog.Height := 310;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Lighting Rig Setup:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 404;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Outdoor Sun + Sky Fill Rig (2 Directional Lights)');
    ComboPreset.Items.Add('3-Point Studio Rig (Key + Fill + Rim Directional Lights)');
    ComboPreset.Items.Add('Point Light Ring (6 Omni Point Lights Around Target)');
    ComboPreset.ItemIndex := 1;
    ComboPreset.Parent := Dialog;

    LblColor := TLabel.Create(Dialog);
    LblColor.Left := 16;
    LblColor.Top := 74;
    LblColor.Caption := 'Color Temperature / Mood Preset:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Left := 16;
    ComboColor.Top := 96;
    ComboColor.Width := 404;
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Neutral Studio (Balanced Warm Key / Cool Fill)');
    ComboColor.Items.Add('Warm Golden / Sunset (Golden Key / Sky Blue Fill)');
    ComboColor.Items.Add('Cool Sci-Fi / Moonlight (Cyan-Blue Key / Violet Rim)');
    ComboColor.Items.Add('Dramatic High-Contrast (Bright Key / Deep Fill / Amber Rim)');
    ComboColor.ItemIndex := 0;
    ComboColor.Parent := Dialog;

    LblIntensity := TLabel.Create(Dialog);
    LblIntensity.Left := 16;
    LblIntensity.Top := 138;
    LblIntensity.Caption := 'Key Light Base Intensity:';
    LblIntensity.Parent := Dialog;

    SpinIntensity := TFloatSpinEdit.Create(Dialog);
    SpinIntensity.Left := 220;
    SpinIntensity.Top := 134;
    SpinIntensity.Width := 120;
    SpinIntensity.MinValue := 0.05;
    SpinIntensity.MaxValue := 1000.0;
    SpinIntensity.Increment := 0.25;
    SpinIntensity.DecimalPlaces := 2;
    SpinIntensity.Value := 1.50;
    SpinIntensity.Parent := Dialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Left := 16;
    LblRadius.Top := 174;
    LblRadius.Caption := 'Rig Radius Around Selection / Origin:';
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.Left := 220;
    SpinRadius.Top := 170;
    SpinRadius.Width := 120;
    SpinRadius.MinValue := 0.5;
    SpinRadius.MaxValue := 1000.0;
    SpinRadius.Increment := 1.0;
    SpinRadius.DecimalPlaces := 1;
    SpinRadius.Value := 8.0;
    SpinRadius.Parent := Dialog;

    CheckShadows := TCheckBox.Create(Dialog);
    CheckShadows.Left := 16;
    CheckShadows.Top := 210;
    CheckShadows.Caption := 'Enable Shadow Casting on Key Light (Shadows := True)';
    CheckShadows.Checked := true;
    CheckShadows.Parent := Dialog;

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
    BtnOk.Caption := 'Create Lighting Rig';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickLightingRig(
        ComboPreset.ItemIndex,
        ComboColor.ItemIndex,
        SpinIntensity.Value,
        SpinRadius.Value,
        CheckShadows.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemLightingRigClick(Sender: TObject);
begin
  ShowQuickLightingRigDialog;
end;

procedure TDesignFrame.ShowCompareComponentsDialog;

  function FormatPropValue(const Obj: TObject; const PropInfo: PPropInfo): String;
  var
    SubObj: TObject;
  begin
    Result := '';
    if (Obj = nil) or (PropInfo = nil) then Exit;
    case PropInfo^.PropType^.Kind of
      tkInteger, tkChar, tkWChar:
        Result := IntToStr(GetOrdProp(Obj, PropInfo));
      tkBool:
        Result := BoolToStr(GetOrdProp(Obj, PropInfo) <> 0, true);
      tkEnumeration:
        Result := GetEnumName(PropInfo^.PropType, GetOrdProp(Obj, PropInfo));
      tkSet:
        Result := SetToString(PropInfo, GetOrdProp(Obj, PropInfo), true);
      tkFloat:
        Result := FormatFloat('0.####', GetFloatProp(Obj, PropInfo));
      tkInt64, tkQWord:
        Result := IntToStr(GetInt64Prop(Obj, PropInfo));
      tkSString, tkLString, tkAString:
        Result := '"' + GetStrProp(Obj, PropInfo) + '"';
      tkClass:
        begin
          SubObj := GetObjectProp(Obj, PropInfo);
          if SubObj = nil then
            Result := 'nil'
          else if SubObj is TComponent then
            Result := TComponent(SubObj).Name + ' (' + SubObj.ClassName + ')'
          else
            Result := '(' + SubObj.ClassName + ')';
        end;
    end;
  end;

  procedure CompareObjectsRecursive(const Prefix: String; const ObjA, ObjB: TObject;
    const DiffLines, EqualLines: TStringList; const SyncDirection: Integer);
  var
    PropList: PPropList;
    PropCount, PIdx: Integer;
    PropA, PropB: PPropInfo;
    PropName, FullPropName, ValA, ValB: String;
    SubA, SubB: TObject;
  begin
    if (ObjA = nil) or (ObjB = nil) then Exit;
    PropCount := GetPropList(ObjA.ClassInfo, tkProperties, nil);
    if PropCount <= 0 then Exit;
    GetMem(PropList, PropCount * SizeOf(Pointer));
    try
      GetPropList(ObjA.ClassInfo, tkProperties, PropList);
      for PIdx := 0 to PropCount - 1 do
      begin
        PropA := PropList^[PIdx];
        if PropA = nil then Continue;
        PropName := PropA^.Name;
        if SameText(PropName, 'Name') or SameText(PropName, 'Owner') or
           SameText(PropName, 'Parent') or SameText(PropName, 'World') then
          Continue;

        PropB := GetPropInfo(ObjB.ClassInfo, PropName);
        if (PropB = nil) or (PropA^.PropType <> PropB^.PropType) then
          Continue;

        FullPropName := Prefix + PropName;
        if PropA^.PropType^.Kind = tkClass then
        begin
          SubA := GetObjectProp(ObjA, PropA);
          SubB := GetObjectProp(ObjB, PropB);
          if (SubA <> nil) and (SubB <> nil) and (SubA.ClassType = SubB.ClassType) and
             ((not (SubA is TComponent)) or (csSubComponent in TComponent(SubA).ComponentStyle)) then
          begin
            CompareObjectsRecursive(FullPropName + '.', SubA, SubB, DiffLines, EqualLines, SyncDirection);
            Continue;
          end;
        end;

        ValA := FormatPropValue(ObjA, PropA);
        ValB := FormatPropValue(ObjB, PropB);
        if ValA <> ValB then
        begin
          if DiffLines <> nil then
            DiffLines.Add(Format('  %-32s | %-24s | %s', [FullPropName, ValA, ValB]));
          if SyncDirection = 1 then
          begin
            if PropB^.SetProc <> nil then
              case PropB^.PropType^.Kind of
                tkInteger, tkChar, tkEnumeration, tkBool, tkWChar, tkSet:
                  SetOrdProp(ObjB, PropB, GetOrdProp(ObjA, PropA));
                tkFloat:
                  SetFloatProp(ObjB, PropB, GetFloatProp(ObjA, PropA));
                tkInt64, tkQWord:
                  SetInt64Prop(ObjB, PropB, GetInt64Prop(ObjA, PropA));
                tkSString, tkLString, tkAString:
                  SetStrProp(ObjB, PropB, GetStrProp(ObjA, PropA));
                tkClass:
                  SetObjectProp(ObjB, PropB, GetObjectProp(ObjA, PropA));
              end;
          end else
          if SyncDirection = 2 then
          begin
            if PropA^.SetProc <> nil then
              case PropA^.PropType^.Kind of
                tkInteger, tkChar, tkEnumeration, tkBool, tkWChar, tkSet:
                  SetOrdProp(ObjA, PropA, GetOrdProp(ObjB, PropB));
                tkFloat:
                  SetFloatProp(ObjA, PropA, GetFloatProp(ObjB, PropB));
                tkInt64, tkQWord:
                  SetInt64Prop(ObjA, PropA, GetInt64Prop(ObjB, PropB));
                tkSString, tkLString, tkAString:
                  SetStrProp(ObjA, PropA, GetStrProp(ObjB, PropB));
                tkClass:
                  SetObjectProp(ObjA, PropA, GetObjectProp(ObjB, PropB));
              end;
          end;
        end else
        begin
          if EqualLines <> nil then
            EqualLines.Add(Format('  %-32s | %-24s | %s', [FullPropName, ValA, ValB]));
        end;
      end;
    finally
      FreeMem(PropList);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, ModalRes: Integer;
  CompA, CompB: TComponent;
  DiffLines, EqualLines: TStringList;
  Dialog: TForm;
  MemoReport: TMemo;
  BottomPanel: TPanel;
  BtnClose, BtnSyncAToB, BtnSyncBToA: TButton;
begin
  CompA := nil;
  CompB := nil;
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList <> nil) and (SelectedList.Count >= 2) then
    begin
      CompA := SelectedList[0];
      CompB := SelectedList[1];
    end else
    if (SelectedList <> nil) and (SelectedList.Count = 1) then
    begin
      CompA := SelectedList[0];
      if (CompA is TCastleTransform) and (TCastleTransform(CompA).Parent <> nil) and
         (TCastleTransform(CompA).Parent.Count >= 2) then
      begin
        if TCastleTransform(CompA).Parent[0] <> CompA then
          CompB := TCastleTransform(CompA).Parent[0]
        else
          CompB := TCastleTransform(CompA).Parent[1];
      end else
      if (CompA is TCastleUserInterface) and (TCastleUserInterface(CompA).Parent <> nil) and
         (TCastleUserInterface(CompA).Parent.ControlsCount >= 2) then
      begin
        if TCastleUserInterface(CompA).Parent.Controls[0] <> CompA then
          CompB := TCastleUserInterface(CompA).Parent.Controls[0]
        else
          CompB := TCastleUserInterface(CompA).Parent.Controls[1];
      end;
    end;
  finally
    FreeAndNil(SelectedList);
  end;

  if (CompA = nil) or (CompB = nil) then
  begin
    ErrorBox('Select 2 components in the Hierarchy Tree (using Ctrl-click) to compare their properties.');
    Exit;
  end;

  DiffLines := TStringList.Create;
  EqualLines := TStringList.Create;
  Dialog := TForm.CreateNew(Self);
  try
    CompareObjectsRecursive('', CompA, CompB, DiffLines, EqualLines, 0);

    Dialog.Caption := Format('Compare Components: %s vs %s', [CompA.Name, CompB.Name]);
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 760;
    Dialog.Height := 520;

    MemoReport := TMemo.Create(Dialog);
    MemoReport.Align := alClient;
    MemoReport.BorderSpacing.Around := 8;
    MemoReport.ReadOnly := true;
    MemoReport.ScrollBars := ssAutoBoth;
    MemoReport.WordWrap := false;
    MemoReport.Font.Name := 'Monospace';
    MemoReport.Parent := Dialog;

    MemoReport.Lines.Add(Format('Component A: %s (%s)', [CompA.Name, CompA.ClassName]));
    MemoReport.Lines.Add(Format('Component B: %s (%s)', [CompB.Name, CompB.ClassName]));
    MemoReport.Lines.Add(StringOfChar('=', 86));
    MemoReport.Lines.Add(Format('  %-32s | %-24s | %s', ['Property', 'Component A (' + CompA.Name + ')', 'Component B (' + CompB.Name + ')']));
    MemoReport.Lines.Add(StringOfChar('-', 86));
    MemoReport.Lines.Add(Format('[DIFFERENT PROPERTIES: %d]', [DiffLines.Count]));
    if DiffLines.Count = 0 then
      MemoReport.Lines.Add('  (All shared published properties are identical!)')
    else
      MemoReport.Lines.AddStrings(DiffLines);
    MemoReport.Lines.Add('');
    MemoReport.Lines.Add(Format('[MATCHING PROPERTIES: %d]', [EqualLines.Count]));
    MemoReport.Lines.AddStrings(EqualLines);

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Default := true;
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnSyncBToA := TButton.Create(Dialog);
    BtnSyncBToA.Caption := Format('Sync All B -> A (%s -> %s)', [CompB.Name, CompA.Name]);
    BtnSyncBToA.ModalResult := 102;
    BtnSyncBToA.AutoSize := true;
    BtnSyncBToA.Align := alRight;
    BtnSyncBToA.BorderSpacing.Around := 6;
    BtnSyncBToA.Enabled := (DiffLines.Count > 0) and (not IsComponentLocked(CompA));
    BtnSyncBToA.Parent := BottomPanel;

    BtnSyncAToB := TButton.Create(Dialog);
    BtnSyncAToB.Caption := Format('Sync All A -> B (%s -> %s)', [CompA.Name, CompB.Name]);
    BtnSyncAToB.ModalResult := 101;
    BtnSyncAToB.AutoSize := true;
    BtnSyncAToB.Align := alRight;
    BtnSyncAToB.BorderSpacing.Around := 6;
    BtnSyncAToB.Enabled := (DiffLines.Count > 0) and (not IsComponentLocked(CompB));
    BtnSyncAToB.Parent := BottomPanel;

    ModalRes := Dialog.ShowModal;
    if ModalRes = 101 then
    begin
      CompareObjectsRecursive('', CompA, CompB, nil, nil, 1);
      UpdateDesign;
      ModifiedOutsideObjectInspector(
        Format('Sync Differing Properties %s -> %s', [CompA.Name, CompB.Name]),
        ucHigh);
    end else
    if ModalRes = 102 then
    begin
      CompareObjectsRecursive('', CompA, CompB, nil, nil, 2);
      UpdateDesign;
      ModifiedOutsideObjectInspector(
        Format('Sync Differing Properties %s -> %s', [CompB.Name, CompA.Name]),
        ucHigh);
    end;
  finally
    FreeAndNil(Dialog);
    FreeAndNil(EqualLines);
    FreeAndNil(DiffLines);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemCompareComponentsClick(Sender: TObject);
begin
  ShowCompareComponentsDialog;
end;

function TDesignFrame.GetComponentNote(const C: TComponent): String;
begin
  if (C = nil) or (FComponentNotes = nil) or (C.Name = '') then
    Exit('');
  Result := Trim(FComponentNotes.Values[C.Name]);
end;

procedure TDesignFrame.SetComponentNote(const C: TComponent; const NoteText: String);
var
  CleanNote: String;
  Idx: Integer;
begin
  if (C = nil) or (FComponentNotes = nil) or (C.Name = '') then
    Exit;
  CleanNote := Trim(NoteText);
  if CleanNote = '' then
  begin
    Idx := FComponentNotes.IndexOfName(C.Name);
    if Idx >= 0 then
      FComponentNotes.Delete(Idx);
  end else
    FComponentNotes.Values[C.Name] := CleanNote;
end;

procedure TDesignFrame.EditSelectedComponentNote;
var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  PrimaryComp: TComponent;
  Dialog: TForm;
  LblNote, LblTag: TLabel;
  EditNote: TEdit;
  SpinTag: TSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnClear, BtnCancel: TButton;
  ModalRes: Integer;
  TagChanged: Boolean;
begin
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList = nil) or (SelectedList.Count = 0) then
    begin
      ErrorBox('Select at least one component to attach a designer note/comment or Tag.');
      Exit;
    end;

    PrimaryComp := SelectedList[0];
    Dialog := TForm.CreateNew(Self);
    try
      Dialog.Caption := Format('Component Note / Comment & Tag (%s)', [PrimaryComp.Name]);
      Dialog.Position := poMainFormCenter;
      Dialog.BorderStyle := bsDialog;
      Dialog.Width := 440;
      Dialog.Height := 190;

      LblNote := TLabel.Create(Dialog);
      LblNote.Left := 16;
      LblNote.Top := 16;
      LblNote.Caption := 'Hierarchy Note / Comment Badge ([#Note], searchable via +note):';
      LblNote.Parent := Dialog;

      EditNote := TEdit.Create(Dialog);
      EditNote.Left := 16;
      EditNote.Top := 38;
      EditNote.Width := 404;
      EditNote.Text := GetComponentNote(PrimaryComp);
      EditNote.TextHint := 'e.g. TODO: adjust collider, Boss Spawn Trigger, Key Door #2...';
      EditNote.Parent := Dialog;

      LblTag := TLabel.Create(Dialog);
      LblTag.Left := 16;
      LblTag.Top := 78;
      LblTag.Caption := 'Component Integer Tag (TComponent.Tag):';
      LblTag.Parent := Dialog;

      SpinTag := TSpinEdit.Create(Dialog);
      SpinTag.Left := 260;
      SpinTag.Top := 74;
      SpinTag.Width := 160;
      SpinTag.MinValue := -2147483648;
      SpinTag.MaxValue := 2147483647;
      SpinTag.Value := PrimaryComp.Tag;
      SpinTag.Parent := Dialog;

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

      BtnClear := TButton.Create(Dialog);
      BtnClear.Caption := 'Clear Note';
      BtnClear.ModalResult := mrIgnore;
      BtnClear.AutoSize := true;
      BtnClear.Align := alRight;
      BtnClear.BorderSpacing.Around := 6;
      BtnClear.Parent := BottomPanel;

      BtnOk := TButton.Create(Dialog);
      BtnOk.Caption := 'Save Note & Tag';
      BtnOk.Default := true;
      BtnOk.ModalResult := mrOk;
      BtnOk.AutoSize := true;
      BtnOk.Align := alRight;
      BtnOk.BorderSpacing.Around := 6;
      BtnOk.Parent := BottomPanel;

      ModalRes := Dialog.ShowModal;
      if (ModalRes = mrOk) or (ModalRes = mrIgnore) then
      begin
        TagChanged := false;
        for I := 0 to SelectedList.Count - 1 do
          if SelectedList[I] <> nil then
          begin
            if ModalRes = mrIgnore then
              SetComponentNote(SelectedList[I], '')
            else
            begin
              SetComponentNote(SelectedList[I], EditNote.Text);
              if SelectedList[I].Tag <> SpinTag.Value then
              begin
                SelectedList[I].Tag := SpinTag.Value;
                TagChanged := true;
              end;
            end;
          end;
        ControlsTree.Invalidate;
        if TagChanged then
          ModifiedOutsideObjectInspector(
            Format('Update Component Note & Tag (%d) on %d Component(s)', [SpinTag.Value, SelectedList.Count]),
            ucHigh);
      end;
    finally
      FreeAndNil(Dialog);
    end;
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemEditNoteClick(Sender: TObject);
begin
  EditSelectedComponentNote;
end;

procedure TDesignFrame.ApplyQuickUiLayoutPreset(const LayoutPreset: Integer;
  const SpacingPx, PaddingPx: Single; const AutoSizeGroup: Boolean);
var
  SelectedList, UiItems: TComponentList;
  SelectedCount, I: Integer;
  TargetParentUI, CreatedRootUI, ChildUI: TCastleUserInterface;
  HGroup: TCastleHorizontalGroup;
  VGroup: TCastleVerticalGroup;
  ScrollView: TCastleScrollView;
  BackdropRect, CardRect, TopBarRect: TCastleRectangleControl;
  TitleLabel, LeftLabel, RightLabel: TCastleLabel;
  CloseBtn, SampleBtn: TCastleButton;
begin
  if DesignOwner = nil then Exit;

  UiItems := TComponentList.Create(false);
  GetSelected(SelectedList, SelectedCount, false);
  try
    if SelectedList <> nil then
      for I := 0 to SelectedList.Count - 1 do
        if (SelectedList[I] is TCastleUserInterface) and
           (SelectedList[I] <> FDesignRoot) and
           Deletable(SelectedList[I]) and
           (not IsComponentLocked(SelectedList[I])) then
          UiItems.Add(SelectedList[I]);
  finally
    FreeAndNil(SelectedList);
  end;

  try
    TargetParentUI := nil;
    if (UiItems.Count > 0) and (TCastleUserInterface(UiItems[0]).Parent <> nil) then
      TargetParentUI := TCastleUserInterface(UiItems[0]).Parent
    else if SelectedUserInterface <> nil then
      TargetParentUI := SelectedUserInterface
    else if FDesignRoot is TCastleUserInterface then
      TargetParentUI := TCastleUserInterface(FDesignRoot);

    if TargetParentUI = nil then
    begin
      ErrorBox('Select a 2D User Interface control or container first.');
      Exit;
    end;

    CreatedRootUI := nil;
    case LayoutPreset of
      0: begin // Horizontal Stack / Toolbar Row (TCastleHorizontalGroup)
           HGroup := TCastleHorizontalGroup.Create(DesignOwner);
           HGroup.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'GroupHorizontal');
           HGroup.Spacing := SpacingPx;
           HGroup.Padding := PaddingPx;
           HGroup.AutoSizeWidth := AutoSizeGroup;
           HGroup.AutoSizeHeight := AutoSizeGroup;
           HGroup.Alignment := vpMiddle;
           if not AutoSizeGroup then
           begin
             HGroup.Width := 420;
             HGroup.Height := 64;
           end;
           HGroup.Anchor(hpMiddle);
           HGroup.Anchor(vpMiddle);
           TargetParentUI.InsertFront(HGroup);

           if UiItems.Count > 0 then
           begin
             for I := 0 to UiItems.Count - 1 do
             begin
               ChildUI := TCastleUserInterface(UiItems[I]);
               if (ChildUI <> HGroup) and (ChildUI.Parent <> nil) then
               begin
                 ChildUI.FullSize := false;
                 ChildUI.Translation := TVector2.Zero;
                 ChildUI.Parent.RemoveControl(ChildUI);
                 HGroup.InsertFront(ChildUI);
               end;
             end;
           end else
           begin
             for I := 1 to 3 do
             begin
               SampleBtn := TCastleButton.Create(DesignOwner);
               SampleBtn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'ButtonToolbar');
               SampleBtn.Caption := Format('Action %d', [I]);
               HGroup.InsertFront(SampleBtn);
             end;
           end;
           CreatedRootUI := HGroup;
         end;

      1: begin // Vertical Stack / Menu Column (TCastleVerticalGroup)
           VGroup := TCastleVerticalGroup.Create(DesignOwner);
           VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'GroupVertical');
           VGroup.Spacing := SpacingPx;
           VGroup.Padding := PaddingPx;
           VGroup.AutoSizeWidth := AutoSizeGroup;
           VGroup.AutoSizeHeight := AutoSizeGroup;
           VGroup.Alignment := hpMiddle;
           if not AutoSizeGroup then
           begin
             VGroup.Width := 260;
             VGroup.Height := 320;
           end;
           VGroup.Anchor(hpMiddle);
           VGroup.Anchor(vpMiddle);
           TargetParentUI.InsertFront(VGroup);

           if UiItems.Count > 0 then
           begin
             for I := 0 to UiItems.Count - 1 do
             begin
               ChildUI := TCastleUserInterface(UiItems[I]);
               if (ChildUI <> VGroup) and (ChildUI.Parent <> nil) then
               begin
                 ChildUI.FullSize := false;
                 ChildUI.Translation := TVector2.Zero;
                 ChildUI.Parent.RemoveControl(ChildUI);
                 VGroup.InsertFront(ChildUI);
               end;
             end;
           end else
           begin
             for I := 1 to 3 do
             begin
               SampleBtn := TCastleButton.Create(DesignOwner);
               SampleBtn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'ButtonMenu');
               SampleBtn.Caption := Format('Menu Option %d', [I]);
               VGroup.InsertFront(SampleBtn);
             end;
           end;
           CreatedRootUI := VGroup;
         end;

      2: begin // Scrollable Panel (TCastleScrollView + TCastleVerticalGroup in ScrollArea)
           ScrollView := TCastleScrollView.Create(DesignOwner);
           ScrollView.Name := ProposeComponentName(TCastleScrollView, DesignOwner, 'ScrollViewPanel');
           ScrollView.Width := 380;
           ScrollView.Height := 320;
           ScrollView.Anchor(hpMiddle);
           ScrollView.Anchor(vpMiddle);
           TargetParentUI.InsertFront(ScrollView);

           VGroup := TCastleVerticalGroup.Create(DesignOwner);
           VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'ScrollContentGroup');
           VGroup.Spacing := SpacingPx;
           VGroup.Padding := PaddingPx;
           VGroup.Anchor(hpLeft);
           VGroup.Anchor(vpTop);
           ScrollView.ScrollArea.InsertFront(VGroup);

           if UiItems.Count > 0 then
           begin
             for I := 0 to UiItems.Count - 1 do
             begin
               ChildUI := TCastleUserInterface(UiItems[I]);
               if (ChildUI <> ScrollView) and (ChildUI.Parent <> nil) then
               begin
                 ChildUI.FullSize := false;
                 ChildUI.Translation := TVector2.Zero;
                 ChildUI.Parent.RemoveControl(ChildUI);
                 VGroup.InsertFront(ChildUI);
               end;
             end;
           end else
           begin
             for I := 1 to 5 do
             begin
               SampleBtn := TCastleButton.Create(DesignOwner);
               SampleBtn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'ButtonScrollItem');
               SampleBtn.Caption := Format('Scroll Item %d', [I]);
               VGroup.InsertFront(SampleBtn);
             end;
           end;
           CreatedRootUI := ScrollView;
         end;

      3: begin // Modal Dialog Card (Backdrop + Card + Title + Close Button)
           BackdropRect := TCastleRectangleControl.Create(DesignOwner);
           BackdropRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'ModalBackdrop');
           BackdropRect.FullSize := true;
           BackdropRect.Color := Vector4(0.0, 0.0, 0.0, 0.65);
           TargetParentUI.InsertFront(BackdropRect);

           CardRect := TCastleRectangleControl.Create(DesignOwner);
           CardRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'ModalCard');
           CardRect.Width := 460;
           CardRect.Height := 300;
           CardRect.Color := Vector4(0.16, 0.18, 0.22, 0.98);
           CardRect.Anchor(hpMiddle);
           CardRect.Anchor(vpMiddle);
           BackdropRect.InsertFront(CardRect);

           TitleLabel := TCastleLabel.Create(DesignOwner);
           TitleLabel.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelModalTitle');
           TitleLabel.Caption := 'Dialog Title';
           TitleLabel.FontSize := 26;
           TitleLabel.Color := Vector4(1.0, 1.0, 1.0, 1.0);
           TitleLabel.Anchor(hpMiddle);
           TitleLabel.Anchor(vpTop, -20);
           CardRect.InsertFront(TitleLabel);

           CloseBtn := TCastleButton.Create(DesignOwner);
           CloseBtn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'ButtonModalClose');
           CloseBtn.Caption := 'OK / Close';
           CloseBtn.Anchor(hpMiddle);
           CloseBtn.Anchor(vpBottom, 20);
           CardRect.InsertFront(CloseBtn);

           CreatedRootUI := BackdropRect;
         end;

      4: begin // HUD Top Status Bar (Full-Width Top Bar + Left/Right Labels)
           TopBarRect := TCastleRectangleControl.Create(DesignOwner);
           TopBarRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudTopBar');
           TopBarRect.WidthFraction := 1.0;
           TopBarRect.Height := 52;
           TopBarRect.Color := Vector4(0.08, 0.10, 0.14, 0.82);
           TopBarRect.Anchor(hpMiddle);
           TopBarRect.Anchor(vpTop);
           TargetParentUI.InsertFront(TopBarRect);

           LeftLabel := TCastleLabel.Create(DesignOwner);
           LeftLabel.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelHudStatus');
           LeftLabel.Caption := 'HP: 100 / 100';
           LeftLabel.FontSize := 22;
           LeftLabel.Anchor(hpLeft, 16);
           LeftLabel.Anchor(vpMiddle);
           TopBarRect.InsertFront(LeftLabel);

           RightLabel := TCastleLabel.Create(DesignOwner);
           RightLabel.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelHudScore');
           RightLabel.Caption := 'Score: 0';
           RightLabel.FontSize := 22;
           RightLabel.Anchor(hpRight, -16);
           RightLabel.Anchor(vpMiddle);
           TopBarRect.InsertFront(RightLabel);

           CreatedRootUI := TopBarRect;
         end;
    end;

    if CreatedRootUI <> nil then
    begin
      UpdateDesign;
      SelectedComponent := CreatedRootUI;
      ModifiedOutsideObjectInspector(
        Format('Create 2D UI Layout "%s"', [CreatedRootUI.Name]),
        ucHigh);
    end;
  finally
    FreeAndNil(UiItems);
  end;
end;

procedure TDesignFrame.ShowQuickUiLayoutDialog;
var
  Dialog: TForm;
  LblPreset, LblSpacing, LblPadding: TLabel;
  ComboPreset: TComboBox;
  SpinSpacing, SpinPadding: TFloatSpinEdit;
  CheckAutoSize: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (SelectedUserInterface = nil) and (not (FDesignRoot is TCastleUserInterface)) then
  begin
    ErrorBox('Open or select a 2D User Interface control first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D UI Layout & Container Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 270;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := '2D UI Container / Template Preset (wraps selected UI or creates sample):';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 424;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Horizontal Stack / Toolbar Row (TCastleHorizontalGroup)');
    ComboPreset.Items.Add('Vertical Stack / Menu Column (TCastleVerticalGroup)');
    ComboPreset.Items.Add('Scrollable Panel (TCastleScrollView + Vertical Content Group)');
    ComboPreset.Items.Add('Modal Dialog Card (Backdrop + Card + Title + Close Button)');
    ComboPreset.Items.Add('HUD Top Status Bar (Full-Width Top Bar + Left/Right Labels)');
    ComboPreset.ItemIndex := 1;
    ComboPreset.Parent := Dialog;

    LblSpacing := TLabel.Create(Dialog);
    LblSpacing.Left := 16;
    LblSpacing.Top := 82;
    LblSpacing.Caption := 'Child Spacing (px):';
    LblSpacing.Parent := Dialog;

    SpinSpacing := TFloatSpinEdit.Create(Dialog);
    SpinSpacing.Left := 240;
    SpinSpacing.Top := 78;
    SpinSpacing.Width := 120;
    SpinSpacing.MinValue := 0.0;
    SpinSpacing.MaxValue := 500.0;
    SpinSpacing.Increment := 2.0;
    SpinSpacing.DecimalPlaces := 1;
    SpinSpacing.Value := 10.0;
    SpinSpacing.Parent := Dialog;

    LblPadding := TLabel.Create(Dialog);
    LblPadding.Left := 16;
    LblPadding.Top := 118;
    LblPadding.Caption := 'Container Padding (px):';
    LblPadding.Parent := Dialog;

    SpinPadding := TFloatSpinEdit.Create(Dialog);
    SpinPadding.Left := 240;
    SpinPadding.Top := 114;
    SpinPadding.Width := 120;
    SpinPadding.MinValue := 0.0;
    SpinPadding.MaxValue := 500.0;
    SpinPadding.Increment := 2.0;
    SpinPadding.DecimalPlaces := 1;
    SpinPadding.Value := 12.0;
    SpinPadding.Parent := Dialog;

    CheckAutoSize := TCheckBox.Create(Dialog);
    CheckAutoSize.Left := 16;
    CheckAutoSize.Top := 156;
    CheckAutoSize.Caption := 'Auto-Size Group to Children (AutoSizeWidth / AutoSizeHeight := True)';
    CheckAutoSize.Checked := true;
    CheckAutoSize.Parent := Dialog;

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
    BtnOk.Caption := 'Generate UI Layout';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickUiLayoutPreset(
        ComboPreset.ItemIndex,
        SpinSpacing.Value,
        SpinPadding.Value,
        CheckAutoSize.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickUiLayoutClick(Sender: TObject);
var
  ShiftState: TShiftState;
begin
  ShiftState := GetKeyShiftState;
  if ssShift in ShiftState then
    ApplyQuickUiLayoutPreset(1, 10.0, 12.0, true)
  else if ssCtrl in ShiftState then
    ApplyQuickUiLayoutPreset(0, 10.0, 12.0, true)
  else
    ShowQuickUiLayoutDialog;
end;

procedure TDesignFrame.ApplyEnvironmentPreset(const EnvPreset: Integer;
  const EnableFog, LinearFog: Boolean; const FogVisibilityRange: Single);
var
  V: TCastleViewport;
  Bg: TCastleBackground;
  FogComp: TCastleFog;
  SkyTop, SkyEq, GroundEq, GroundBot, FogCol: TCastleColorRGB;
begin
  V := CurrentViewport;
  if (V = nil) or (DesignOwner = nil) then
  begin
    ErrorBox('Select a 3D viewport before applying an environment sky/fog preset.');
    Exit;
  end;

  case EnvPreset of
    1: begin // Golden Hour / Sunset
         SkyTop    := Vector3(0.18, 0.24, 0.52);
         SkyEq     := Vector3(0.96, 0.58, 0.30);
         GroundEq  := Vector3(0.45, 0.30, 0.22);
         GroundBot := Vector3(0.14, 0.10, 0.08);
         FogCol    := Vector3(0.92, 0.62, 0.38);
       end;
    2: begin // Overcast / Foggy Mist
         SkyTop    := Vector3(0.58, 0.63, 0.68);
         SkyEq     := Vector3(0.76, 0.80, 0.84);
         GroundEq  := Vector3(0.48, 0.50, 0.52);
         GroundBot := Vector3(0.25, 0.27, 0.28);
         FogCol    := Vector3(0.74, 0.78, 0.82);
       end;
    3: begin // Midnight / Starry Night
         SkyTop    := Vector3(0.02, 0.03, 0.09);
         SkyEq     := Vector3(0.08, 0.13, 0.26);
         GroundEq  := Vector3(0.05, 0.07, 0.12);
         GroundBot := Vector3(0.01, 0.02, 0.04);
         FogCol    := Vector3(0.07, 0.11, 0.22);
       end;
    4: begin // Sci-Fi / Cyberpunk Neon
         SkyTop    := Vector3(0.08, 0.02, 0.18);
         SkyEq     := Vector3(0.55, 0.12, 0.48);
         GroundEq  := Vector3(0.06, 0.25, 0.32);
         GroundBot := Vector3(0.02, 0.05, 0.08);
         FogCol    := Vector3(0.38, 0.14, 0.42);
       end;
    5: begin // Studio Neutral Grey Backdrop
         SkyTop    := Vector3(0.28, 0.29, 0.31);
         SkyEq     := Vector3(0.36, 0.37, 0.39);
         GroundEq  := Vector3(0.24, 0.25, 0.27);
         GroundBot := Vector3(0.16, 0.17, 0.18);
         FogCol    := Vector3(0.34, 0.35, 0.37);
       end;
    else begin // 0: Clear Daylight Sky
         SkyTop    := Vector3(0.22, 0.50, 0.92);
         SkyEq     := Vector3(0.72, 0.86, 0.98);
         GroundEq  := Vector3(0.42, 0.40, 0.36);
         GroundBot := Vector3(0.22, 0.20, 0.18);
         FogCol    := Vector3(0.72, 0.86, 0.98);
       end;
  end;

  Bg := V.Background;
  if (Bg = nil) or (Bg.Owner <> DesignOwner) then
  begin
    Bg := TCastleBackground.Create(DesignOwner);
    Bg.Name := ProposeComponentName(TCastleBackground, DesignOwner, 'BackgroundSky');
    V.AddNonVisualComponent(Bg);
    V.Background := Bg;
  end;
  Bg.SkyTopColor := SkyTop;
  Bg.SkyEquatorColor := SkyEq;
  Bg.GroundEquatorColor := GroundEq;
  Bg.GroundBottomColor := GroundBot;
  Bg.SmoothEquator := 0.12;

  if EnableFog and (EnvPreset <> 5) then
  begin
    FogComp := V.Fog;
    if (FogComp = nil) or (FogComp.Owner <> DesignOwner) then
    begin
      FogComp := TCastleFog.Create(DesignOwner);
      FogComp.Name := ProposeComponentName(TCastleFog, DesignOwner, 'AtmosphericFog');
      V.AddNonVisualComponent(FogComp);
      V.Fog := FogComp;
    end;
    FogComp.Color := FogCol;
    FogComp.VisibilityRange := Max(1.0, FogVisibilityRange);
    if LinearFog then
      FogComp.FogType := ftLinear
    else
      FogComp.FogType := ftExponential;
  end else
  begin
    V.Fog := nil;
  end;

  UpdateDesign;
  SelectedComponent := Bg;
  ModifiedOutsideObjectInspector(
    Format('Apply 3D Environment Preset on %s', [V.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowEnvironmentPresetDialog;
var
  Dialog: TForm;
  LblPreset, LblRange: TLabel;
  ComboPreset: TComboBox;
  CheckFog, CheckLinear: TCheckBox;
  SpinRange: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if CurrentViewport = nil then
  begin
    ErrorBox('Select a 3D viewport before configuring environment sky & fog presets.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Environment / Sky & Fog Preset Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 450;
    Dialog.Height := 250;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Atmosphere / Skybox Gradient & Fog Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 414;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Clear Daylight Sky (Blue Zenith, Soft Horizon & Distance Fog)');
    ComboPreset.Items.Add('Golden Hour / Sunset (Warm Amber Horizon & Golden Haze)');
    ComboPreset.Items.Add('Overcast / Foggy Mist (Muted Grey-Blue Sky & Dense Mist)');
    ComboPreset.Items.Add('Midnight / Starry Night (Deep Navy Sky & Dark Horizon)');
    ComboPreset.Items.Add('Sci-Fi / Cyberpunk Neon (Magenta-Teal Gradient & Neon Fog)');
    ComboPreset.Items.Add('Studio Neutral Grey Backdrop (Look-Dev Grey, No Fog)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    CheckFog := TCheckBox.Create(Dialog);
    CheckFog.Left := 16;
    CheckFog.Top := 80;
    CheckFog.Caption := 'Create & Bind TCastleFog on Active Viewport';
    CheckFog.Checked := true;
    CheckFog.Parent := Dialog;

    CheckLinear := TCheckBox.Create(Dialog);
    CheckLinear.Left := 16;
    CheckLinear.Top := 108;
    CheckLinear.Caption := 'Use Linear Fog Falloff (ftLinear instead of ftExponential)';
    CheckLinear.Checked := false;
    CheckLinear.Parent := Dialog;

    LblRange := TLabel.Create(Dialog);
    LblRange.Left := 16;
    LblRange.Top := 144;
    LblRange.Caption := 'Fog Visibility Range (World Units):';
    LblRange.Parent := Dialog;

    SpinRange := TFloatSpinEdit.Create(Dialog);
    SpinRange.Left := 250;
    SpinRange.Top := 140;
    SpinRange.Width := 120;
    SpinRange.MinValue := 2.0;
    SpinRange.MaxValue := 100000.0;
    SpinRange.Increment := 10.0;
    SpinRange.DecimalPlaces := 1;
    SpinRange.Value := 85.0;
    SpinRange.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Environment';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyEnvironmentPreset(
        ComboPreset.ItemIndex,
        CheckFog.Checked,
        CheckLinear.Checked,
        SpinRange.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemEnvironmentPresetClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyEnvironmentPreset(0, true, false, 85.0)
  else
    ShowEnvironmentPresetDialog;
end;

procedure TDesignFrame.ShowComponentComplexityDialog;
type
  TComplexityEntry = record
    Comp: TComponent;
    Descendants: Integer;
    BehaviorsCount: Integer;
    AssetBytes: Int64;
    BBoxDiag: Single;
    Score: Double;
    SummaryLine: String;
  end;
var
  Entries: array of TComplexityEntry;
  EntryCount: Integer;

  procedure AnalyzeSubtree(const C: TComponent; out SubtreeCount, SubtreeBehaviors: Integer;
    out SubtreeBytes: Int64);
  var
    ChildIdx: Integer;
    ChildNodes, ChildBehs: Integer;
    ChildBytes: Int64;
    UrlStr, LocalFile: String;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
  begin
    SubtreeCount := 0;
    SubtreeBehaviors := 0;
    SubtreeBytes := 0;
    if (C = nil) or (not Selectable(C)) then Exit;

    UrlStr := Trim(GetComponentAssetUrl(C));
    if UrlStr <> '' then
    begin
      LocalFile := UriToFilenameSafe(UrlStr);
      if (LocalFile <> '') and FileExists(LocalFile) then
        SubtreeBytes := SubtreeBytes + Max(0, FileSize(LocalFile));
    end;

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for ChildIdx := 0 to CC.NonVisualComponentsCount - 1 do
        if Selectable(CC.NonVisualComponents[ChildIdx]) then
        begin
          Inc(SubtreeCount);
          AnalyzeSubtree(CC.NonVisualComponents[ChildIdx], ChildNodes, ChildBehs, ChildBytes);
          Inc(SubtreeCount, ChildNodes);
          Inc(SubtreeBehaviors, ChildBehs);
          Inc(SubtreeBytes, ChildBytes);
        end;
    end;

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.BehaviorsCount - 1 do
        if Selectable(T.Behaviors[ChildIdx]) then
          Inc(SubtreeBehaviors);
      for ChildIdx := 0 to T.Count - 1 do
        if Selectable(T[ChildIdx]) then
        begin
          Inc(SubtreeCount);
          AnalyzeSubtree(T[ChildIdx], ChildNodes, ChildBehs, ChildBytes);
          Inc(SubtreeCount, ChildNodes);
          Inc(SubtreeBehaviors, ChildBehs);
          Inc(SubtreeBytes, ChildBytes);
        end;
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if (UI is TCastleViewport) and Selectable(TCastleViewport(UI).Items) then
      begin
        AnalyzeSubtree(TCastleViewport(UI).Items, ChildNodes, ChildBehs, ChildBytes);
        Inc(SubtreeCount, ChildNodes);
        Inc(SubtreeBehaviors, ChildBehs);
        Inc(SubtreeBytes, ChildBytes);
      end;
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        if Selectable(UI.Controls[ChildIdx]) then
        begin
          Inc(SubtreeCount);
          AnalyzeSubtree(UI.Controls[ChildIdx], ChildNodes, ChildBehs, ChildBytes);
          Inc(SubtreeCount, ChildNodes);
          Inc(SubtreeBehaviors, ChildBehs);
          Inc(SubtreeBytes, ChildBytes);
        end;
    end;
  end;

  procedure CollectComponentEntries(const C: TComponent);
  var
    ChildIdx: Integer;
    DescCount, BehCount: Integer;
    AssetB: Int64;
    Diag: Single;
    BBox: TBox3D;
    SizeStr: String;
    T: TCastleTransform;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;

    AnalyzeSubtree(C, DescCount, BehCount, AssetB);
    Diag := 0.0;
    if C is TCastleTransform then
    begin
      BBox := TCastleTransform(C).WorldBoundingBox;
      if not BBox.IsEmpty then
        Diag := BBox.Size.Length;
    end;

    if AssetB >= 1024 * 1024 then
      SizeStr := Format('%.2f MB', [AssetB / (1024.0 * 1024.0)])
    else if AssetB > 0 then
      SizeStr := Format('%.1f KB', [AssetB / 1024.0])
    else
      SizeStr := '-';

    SetLength(Entries, EntryCount + 1);
    Entries[EntryCount].Comp := C;
    Entries[EntryCount].Descendants := DescCount;
    Entries[EntryCount].BehaviorsCount := BehCount;
    Entries[EntryCount].AssetBytes := AssetB;
    Entries[EntryCount].BBoxDiag := Diag;
    Entries[EntryCount].Score :=
      (DescCount * 15.0) + (BehCount * 25.0) + (AssetB / 2048.0) + (Diag * 0.5);
    Entries[EntryCount].SummaryLine := Format(
      '%-26s | %-24s | Subtree:%4d | Beh:%2d | Asset:%9s | Bounds:%.1f',
      [C.Name, C.ClassName, DescCount, BehCount, SizeStr, Diag]);
    Inc(EntryCount);

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        CollectComponentEntries(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectComponentEntries(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectComponentEntries(UI.Controls[ChildIdx]);
    end;
  end;

var
  I, J: Integer;
  Temp: TComplexityEntry;
  Dialog: TForm;
  LblHeader: TLabel;
  ListBox: TListBox;
  BottomPanel: TPanel;
  BtnSelect, BtnClose: TButton;
begin
  if FDesignRoot = nil then Exit;

  EntryCount := 0;
  CollectComponentEntries(FDesignRoot);

  for I := 0 to EntryCount - 2 do
    for J := I + 1 to EntryCount - 1 do
      if Entries[J].Score > Entries[I].Score then
      begin
        Temp := Entries[I];
        Entries[I] := Entries[J];
        Entries[J] := Temp;
      end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Component Complexity & Heavy Subtree Profiler';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 780;
    Dialog.Height := 480;

    LblHeader := TLabel.Create(Dialog);
    LblHeader.Align := alTop;
    LblHeader.BorderSpacing.Around := 8;
    LblHeader.Caption :=
      'Components ranked by subtree node count, attached behaviors/colliders, external asset size on disk, and 3D bounds:';
    LblHeader.Parent := Dialog;

    ListBox := TListBox.Create(Dialog);
    ListBox.Align := alClient;
    ListBox.BorderSpacing.Around := 8;
    ListBox.Font.Name := 'Monospace';
    ListBox.Parent := Dialog;

    for I := 0 to EntryCount - 1 do
      ListBox.Items.AddObject(Entries[I].SummaryLine, Entries[I].Comp);
    if ListBox.Items.Count > 0 then
      ListBox.ItemIndex := 0;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnSelect := TButton.Create(Dialog);
    BtnSelect.Caption := 'Select Highlighted Component in Hierarchy';
    BtnSelect.Default := true;
    BtnSelect.ModalResult := mrOk;
    BtnSelect.AutoSize := true;
    BtnSelect.Align := alRight;
    BtnSelect.BorderSpacing.Around := 6;
    BtnSelect.Enabled := ListBox.Items.Count > 0;
    BtnSelect.Parent := BottomPanel;

    if (Dialog.ShowModal = mrOk) and (ListBox.ItemIndex >= 0) and
       (ListBox.Items.Objects[ListBox.ItemIndex] is TComponent) then
    begin
      SelectedComponent := TComponent(ListBox.Items.Objects[ListBox.ItemIndex]);
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemComplexityProfilerClick(Sender: TObject);
begin
  ShowComponentComplexityDialog;
end;

procedure TDesignFrame.SyncSelectedNamesWithAssetUrl(const EntireDesign: Boolean);

  function CleanPascalToken(const RawText: String): String;
  var
    I: Integer;
    Ch: Char;
    CapNext: Boolean;
  begin
    Result := '';
    CapNext := true;
    for I := 1 to Length(RawText) do
    begin
      Ch := RawText[I];
      if Ch in ['a'..'z', 'A'..'Z', '0'..'9'] then
      begin
        if CapNext and (Ch in ['a'..'z']) then
          Result := Result + UpCase(Ch)
        else
          Result := Result + Ch;
        CapNext := false;
      end else
        CapNext := true;
    end;
  end;

  function DeriveBaseName(const C: TComponent): String;
  var
    UrlStr, FileBase, CapStr, Prefix: String;
    PropInfo: PPropInfo;
  begin
    Result := '';
    if C = nil then Exit;

    UrlStr := Trim(GetComponentAssetUrl(C));
    if UrlStr <> '' then
    begin
      FileBase := CleanPascalToken(DeleteUriExt(ExtractUriName(UrlStr)));
      if FileBase <> '' then
      begin
        if C is TCastleScene then Prefix := 'Scene'
        else if C is TCastleImageControl then Prefix := 'Image'
        else if C is TCastleImageTransform then Prefix := 'ImageTransform'
        else if C is TCastleTransformDesign then Prefix := 'Design'
        else if C is TCastleDesign then Prefix := 'UiDesign'
        else if C is TCastleSoundSource then Prefix := 'Sound'
        else Prefix := StripNumericSuffix(Copy(C.ClassName, 8, MaxInt));
        if StartsText(Prefix, FileBase) then
          Result := FileBase
        else
          Result := Prefix + FileBase;
        Exit;
      end;
    end;

    PropInfo := GetPropInfo(C.ClassInfo, 'Caption');
    if (PropInfo <> nil) and (PropInfo^.PropType^.Kind in [tkSString, tkLString, tkAString]) then
    begin
      CapStr := CleanPascalToken(Copy(Trim(GetStrProp(C, PropInfo)), 1, 28));
      if CapStr <> '' then
      begin
        if C is TCastleButton then Prefix := 'Button'
        else if C is TCastleLabel then Prefix := 'Label'
        else Prefix := StripNumericSuffix(Copy(C.ClassName, 8, MaxInt));
        if StartsText(Prefix, CapStr) then
          Result := CapStr
        else
          Result := Prefix + CapStr;
      end;
    end;
  end;

  procedure CollectTargets(const C: TComponent; const TargetList: TComponentList);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C <> FDesignRoot) and RenamePossible(C) and (not IsComponentLocked(C)) then
      TargetList.Add(C);
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        CollectTargets(T[ChildIdx], TargetList);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectTargets(TCastleViewport(UI).Items, TargetList);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectTargets(UI.Controls[ChildIdx], TargetList);
    end;
  end;

var
  TargetList, SelectedList: TComponentList;
  SelectedCount, I, RenamedCount: Integer;
  C: TComponent;
  BaseName, NewName: String;
begin
  if (FDesignRoot = nil) or (DesignOwner = nil) then Exit;

  TargetList := TComponentList.Create(false);
  try
    if EntireDesign then
      CollectTargets(FDesignRoot, TargetList)
    else
    begin
      GetSelected(SelectedList, SelectedCount, false);
      try
        if SelectedList <> nil then
          for I := 0 to SelectedList.Count - 1 do
            if (SelectedList[I] <> nil) and (SelectedList[I] <> FDesignRoot) and
               RenamePossible(SelectedList[I]) and (not IsComponentLocked(SelectedList[I])) then
              TargetList.Add(SelectedList[I]);
      finally
        FreeAndNil(SelectedList);
      end;
    end;

    if TargetList.Count = 0 then
    begin
      ErrorBox('Select one or more renameable components (or Shift-click to sync names across the entire design).');
      Exit;
    end;

    RenamedCount := 0;
    for I := 0 to TargetList.Count - 1 do
    begin
      C := TargetList[I];
      BaseName := DeriveBaseName(C);
      if BaseName = '' then Continue;
      if SameText(C.Name, BaseName) or StartsText(BaseName, C.Name) then
        Continue;
      NewName := ProposeComponentName(TComponentClass(C.ClassType), DesignOwner, BaseName);
      if (NewName <> '') and IsValidIdent(NewName) and (NewName <> C.Name) then
      begin
        C.Name := NewName;
        Inc(RenamedCount);
      end;
    end;

    if RenamedCount > 0 then
    begin
      UpdateDesign;
      SetSelected(TargetList);
      ModifiedOutsideObjectInspector(
        Format('Sync %d Component Name(s) With Asset URL / Caption', [RenamedCount]),
        ucHigh);
    end else
      InfoBox('All target component names are already synchronized with their Asset URL / Caption.');
  finally
    FreeAndNil(TargetList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSyncNameWithUrlClick(Sender: TObject);
begin
  SyncSelectedNamesWithAssetUrl(ssShift in GetKeyShiftState);
end;

procedure TDesignFrame.ApplyQuickCameraNavigation(const RigPreset: Integer;
  const MoveSpeed, FovOrOrthoHeight: Single; const EnableMouseLook: Boolean);
var
  V: TCastleViewport;
  Cam: TCastleCamera;
  WalkNav: TCastleWalkNavigation;
  ExamNav: TCastleExamineNavigation;
  ThirdNav: TCastleThirdPersonNavigation;
  Nav2D: TCastle2DNavigation;
  AvatarT: TCastleTransform;
  FocusCenter: TVector3;
  BBox: TBox3D;
  I: Integer;
begin
  V := CurrentViewport;
  if (V = nil) or (DesignOwner = nil) then
  begin
    ErrorBox('Select a 3D viewport before creating a Camera & Navigation rig.');
    Exit;
  end;

  FocusCenter := TVector3.Zero;
  AvatarT := CurrentTransform;
  if (AvatarT <> nil) and (AvatarT <> V.Items) and (not (AvatarT is TCastleCamera)) then
  begin
    BBox := AvatarT.WorldBoundingBox;
    if not BBox.IsEmpty then
      FocusCenter := BBox.Center
    else
      FocusCenter := AvatarT.WorldTranslation;
  end else
  begin
    BBox := V.Items.BoundingBox;
    if not BBox.IsEmpty then
      FocusCenter := BBox.Center;
  end;

  for I := V.ControlsCount - 1 downto 0 do
    if (V.Controls[I] is TCastleNavigation) and Deletable(V.Controls[I]) then
      FreeComponentRecursively(V.Controls[I]);

  Cam := V.Camera;
  if (Cam = nil) or (Cam.Owner <> DesignOwner) then
  begin
    Cam := TCastleCamera.Create(DesignOwner);
    Cam.Name := ProposeComponentName(TCastleCamera, DesignOwner, 'GameplayCamera');
    V.Items.Add(Cam);
    V.Camera := Cam;
  end;

  case RigPreset of
    0: begin // First-Person Walk / FPS Rig
         Cam.ProjectionType := ptPerspective;
         Cam.Perspective.FieldOfView := DegToRad(Clamped(FovOrOrthoHeight, 20.0, 140.0));
         Cam.SetWorldView(
           FocusCenter + Vector3(0.0, 1.8, 6.0),
           Vector3(0.0, 0.0, -1.0),
           Vector3(0.0, 1.0, 0.0));

         WalkNav := TCastleWalkNavigation.Create(DesignOwner);
         WalkNav.Name := ProposeComponentName(TCastleWalkNavigation, DesignOwner, 'WalkNavigation');
         WalkNav.MoveSpeed := Max(0.1, MoveSpeed);
         WalkNav.MouseLook := EnableMouseLook;
         WalkNav.PreferredHeight := 1.8;
         V.InsertFront(WalkNav);
       end;

    1: begin // Orbit / Turntable Examine Rig
         Cam.ProjectionType := ptPerspective;
         Cam.Perspective.FieldOfView := DegToRad(Clamped(FovOrOrthoHeight, 20.0, 140.0));
         Cam.SetWorldView(
           FocusCenter + Vector3(0.0, 4.0, 8.0),
           (FocusCenter - (FocusCenter + Vector3(0.0, 4.0, 8.0))).Normalize,
           Vector3(0.0, 1.0, 0.0));

         ExamNav := TCastleExamineNavigation.Create(DesignOwner);
         ExamNav.Name := ProposeComponentName(TCastleExamineNavigation, DesignOwner, 'ExamineNavigation');
         ExamNav.Turntable := true;
         ExamNav.ZoomEnabled := true;
         V.InsertFront(ExamNav);
       end;

    2: begin // Third-Person Follow Rig
         Cam.ProjectionType := ptPerspective;
         Cam.Perspective.FieldOfView := DegToRad(Clamped(FovOrOrthoHeight, 20.0, 140.0));
         Cam.SetWorldView(
           FocusCenter + Vector3(0.0, 2.5, -5.0),
           Vector3(0.0, -0.2, 1.0).Normalize,
           Vector3(0.0, 1.0, 0.0));

         ThirdNav := TCastleThirdPersonNavigation.Create(DesignOwner);
         ThirdNav.Name := ProposeComponentName(TCastleThirdPersonNavigation, DesignOwner, 'ThirdPersonNavigation');
         ThirdNav.MoveSpeed := Max(0.1, MoveSpeed);
         ThirdNav.MouseLook := EnableMouseLook;
         if (AvatarT <> nil) and (AvatarT <> V.Items) and (not (AvatarT is TCastleCamera)) then
         begin
           if AvatarT is TCastleScene then
             ThirdNav.Avatar := TCastleScene(AvatarT)
           else
             ThirdNav.AvatarHierarchy := AvatarT;
         end;
         V.InsertFront(ThirdNav);
       end;

    3: begin // Top-Down / Isometric Strategy Rig
         Cam.ProjectionType := ptPerspective;
         Cam.Perspective.FieldOfView := DegToRad(Clamped(FovOrOrthoHeight, 15.0, 90.0));
         Cam.SetWorldView(
           FocusCenter + Vector3(0.0, 14.0, 10.0),
           Vector3(0.0, -14.0, -10.0).Normalize,
           Vector3(0.0, 1.0, 0.0));

         ExamNav := TCastleExamineNavigation.Create(DesignOwner);
         ExamNav.Name := ProposeComponentName(TCastleExamineNavigation, DesignOwner, 'StrategyNavigation');
         ExamNav.Turntable := true;
         ExamNav.ZoomEnabled := true;
         ExamNav.KeysMoveSpeed := Max(0.1, MoveSpeed);
         V.InsertFront(ExamNav);
       end;

    4: begin // 2D Orthographic Side-Scroller Rig
         Cam.ProjectionType := ptOrthographic;
         Cam.Orthographic.Height := Max(1.0, FovOrOrthoHeight);
         Cam.Orthographic.Origin := Vector2(0.5, 0.5);
         Cam.SetWorldView(
           Vector3(FocusCenter.X, FocusCenter.Y, 10.0),
           Vector3(0.0, 0.0, -1.0),
           Vector3(0.0, 1.0, 0.0));

         Nav2D := TCastle2DNavigation.Create(DesignOwner);
         Nav2D.Name := ProposeComponentName(TCastle2DNavigation, DesignOwner, 'Navigation2D');
         Nav2D.ZoomEnabled := true;
         V.InsertFront(Nav2D);
       end;
  end;

  UpdateDesign;
  SelectedComponent := Cam;
  ModifiedOutsideObjectInspector(
    Format('Configure Camera & Navigation Rig on %s', [V.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickCameraNavigationDialog;
var
  Dialog: TForm;
  LblPreset, LblSpeed, LblFov: TLabel;
  ComboPreset: TComboBox;
  SpinSpeed, SpinFov: TFloatSpinEdit;
  CheckMouseLook: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if CurrentViewport = nil then
  begin
    ErrorBox('Select a 3D viewport before configuring a Camera & Navigation rig.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Camera & Gameplay Navigation Rig';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 270;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Gameplay Camera & Navigation Controller Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 424;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('First-Person Walk / FPS Rig (TCastleWalkNavigation + Camera)');
    ComboPreset.Items.Add('Orbit / Turntable Examine Rig (TCastleExamineNavigation + Camera)');
    ComboPreset.Items.Add('Third-Person Follow Rig (TCastleThirdPersonNavigation + Selected Avatar)');
    ComboPreset.Items.Add('Top-Down / Isometric Strategy Rig (Angled Camera + Pan/Zoom)');
    ComboPreset.Items.Add('2D Orthographic Side-Scroller Rig (TCastle2DNavigation + Ortho Camera)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblSpeed := TLabel.Create(Dialog);
    LblSpeed.Left := 16;
    LblSpeed.Top := 82;
    LblSpeed.Caption := 'Movement Speed (Units / Sec):';
    LblSpeed.Parent := Dialog;

    SpinSpeed := TFloatSpinEdit.Create(Dialog);
    SpinSpeed.Left := 260;
    SpinSpeed.Top := 78;
    SpinSpeed.Width := 120;
    SpinSpeed.MinValue := 0.1;
    SpinSpeed.MaxValue := 5000.0;
    SpinSpeed.Increment := 1.0;
    SpinSpeed.DecimalPlaces := 1;
    SpinSpeed.Value := 8.0;
    SpinSpeed.Parent := Dialog;

    LblFov := TLabel.Create(Dialog);
    LblFov.Left := 16;
    LblFov.Top := 118;
    LblFov.Caption := 'Perspective FOV (deg) / 2D Ortho Height:';
    LblFov.Parent := Dialog;

    SpinFov := TFloatSpinEdit.Create(Dialog);
    SpinFov.Left := 260;
    SpinFov.Top := 114;
    SpinFov.Width := 120;
    SpinFov.MinValue := 5.0;
    SpinFov.MaxValue := 10000.0;
    SpinFov.Increment := 5.0;
    SpinFov.DecimalPlaces := 1;
    SpinFov.Value := 60.0;
    SpinFov.Parent := Dialog;

    CheckMouseLook := TCheckBox.Create(Dialog);
    CheckMouseLook.Left := 16;
    CheckMouseLook.Top := 156;
    CheckMouseLook.Caption := 'Enable Runtime MouseLook (PointerLock) for Walk / Third-Person Rig';
    CheckMouseLook.Checked := true;
    CheckMouseLook.Parent := Dialog;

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
    BtnOk.Caption := 'Setup Camera & Navigation';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickCameraNavigation(
        ComboPreset.ItemIndex,
        SpinSpeed.Value,
        SpinFov.Value,
        CheckMouseLook.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemCameraNavSetupClick(Sender: TObject);
begin
  ShowQuickCameraNavigationDialog;
end;

procedure TDesignFrame.ApplyUiThemePalette(const ThemePreset: Integer;
  const FontScale, BorderWidthPx: Single; const ApplyRecursive: Boolean);
var
  PanelColor, ButtonColor, TextColor, BorderColor: TCastleColor;
  StyledCount: Integer;

  procedure StyleSingleUiControl(const UI: TCastleUserInterface);
  var
    ChildIdx: Integer;
    RectCtrl: TCastleRectangleControl;
    BtnCtrl: TCastleButton;
    LblCtrl: TCastleLabel;
    EditCtrl: TCastleEdit;
    CheckCtrl: TCastleCheckBox;
  begin
    if (UI = nil) or (not Selectable(UI)) then Exit;

    if ( not IsComponentLocked(UI) ) then
    begin
      if UI is TCastleRectangleControl then
      begin
        RectCtrl := TCastleRectangleControl(UI);
        RectCtrl.Color := PanelColor;
        RectCtrl.Border.AllSides := Max(0.0, BorderWidthPx);
        RectCtrl.BorderColor := BorderColor;
        Inc(StyledCount);
      end else
      if UI is TCastleButton then
      begin
        BtnCtrl := TCastleButton(UI);
        BtnCtrl.CustomBackground := true;
        BtnCtrl.CustomBackgroundNormal.Color := ButtonColor;
        BtnCtrl.CustomTextColorUse := true;
        BtnCtrl.CustomTextColor := TextColor;
        if Abs(FontScale - 1.0) > 0.01 then
        begin
          if BtnCtrl.FontSize <= 0 then
            BtnCtrl.FontSize := Round(20.0 * FontScale)
          else
            BtnCtrl.FontSize := Max(8.0, BtnCtrl.FontSize * FontScale);
        end;
        Inc(StyledCount);
      end else
      if UI is TCastleLabel then
      begin
        LblCtrl := TCastleLabel(UI);
        LblCtrl.Color := TextColor;
        if Abs(FontScale - 1.0) > 0.01 then
        begin
          if LblCtrl.FontSize <= 0 then
            LblCtrl.FontSize := Round(20.0 * FontScale)
          else
            LblCtrl.FontSize := Max(8.0, LblCtrl.FontSize * FontScale);
        end;
        Inc(StyledCount);
      end else
      if UI is TCastleEdit then
      begin
        EditCtrl := TCastleEdit(UI);
        EditCtrl.FocusedColor := TextColor;
        EditCtrl.UnfocusedColor := TextColor;
        EditCtrl.BackgroundColor := PanelColor;
        if Abs(FontScale - 1.0) > 0.01 then
        begin
          if EditCtrl.FontSize <= 0 then
            EditCtrl.FontSize := Round(20.0 * FontScale)
          else
            EditCtrl.FontSize := Max(8.0, EditCtrl.FontSize * FontScale);
        end;
        Inc(StyledCount);
      end else
      if UI is TCastleCheckBox then
      begin
        CheckCtrl := TCastleCheckBox(UI);
        CheckCtrl.TextColor := TextColor;
        CheckCtrl.CheckboxColor := ButtonColor;
        if Abs(FontScale - 1.0) > 0.01 then
        begin
          if CheckCtrl.FontSize <= 0 then
            CheckCtrl.FontSize := Round(20.0 * FontScale)
          else
            CheckCtrl.FontSize := Max(8.0, CheckCtrl.FontSize * FontScale);
        end;
        Inc(StyledCount);
      end;
    end;

    if ApplyRecursive then
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        StyleSingleUiControl(UI.Controls[ChildIdx]);
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
begin
  case ThemePreset of
    1: begin // Clean Light / Minimalist Daytime
         PanelColor  := Vector4(0.94, 0.95, 0.97, 0.96);
         ButtonColor := Vector4(0.18, 0.42, 0.78, 1.00);
         TextColor   := Vector4(0.12, 0.15, 0.18, 1.00);
         BorderColor := Vector4(0.75, 0.78, 0.84, 1.00);
       end;
    2: begin // Cyberpunk / Neon Synthwave
         PanelColor  := Vector4(0.08, 0.05, 0.15, 0.94);
         ButtonColor := Vector4(0.84, 0.16, 0.54, 1.00);
         TextColor   := Vector4(0.40, 0.98, 0.95, 1.00);
         BorderColor := Vector4(0.00, 0.90, 0.96, 1.00);
       end;
    3: begin // Medieval / Fantasy Parchment & Gold
         PanelColor  := Vector4(0.23, 0.17, 0.12, 0.95);
         ButtonColor := Vector4(0.62, 0.45, 0.16, 1.00);
         TextColor   := Vector4(0.98, 0.94, 0.86, 1.00);
         BorderColor := Vector4(0.82, 0.64, 0.28, 1.00);
       end;
    4: begin // Retro Arcade / High-Contrast Emerald
         PanelColor  := Vector4(0.04, 0.10, 0.07, 0.94);
         ButtonColor := Vector4(0.12, 0.66, 0.33, 1.00);
         TextColor   := Vector4(0.76, 1.00, 0.85, 1.00);
         BorderColor := Vector4(0.22, 0.88, 0.48, 1.00);
       end;
    else begin // 0: Modern Dark Slate
         PanelColor  := Vector4(0.14, 0.16, 0.20, 0.94);
         ButtonColor := Vector4(0.18, 0.46, 0.80, 1.00);
         TextColor   := Vector4(0.96, 0.97, 0.98, 1.00);
         BorderColor := Vector4(0.28, 0.34, 0.42, 1.00);
       end;
  end;

  StyledCount := 0;
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList <> nil) and (SelectedList.Count > 0) then
    begin
      for I := 0 to SelectedList.Count - 1 do
        if SelectedList[I] is TCastleUserInterface then
          StyleSingleUiControl(TCastleUserInterface(SelectedList[I]));
    end else
    if FDesignRoot is TCastleUserInterface then
      StyleSingleUiControl(TCastleUserInterface(FDesignRoot));

    if StyledCount > 0 then
    begin
      UpdateDesign;
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        SetSelected(SelectedList);
      ModifiedOutsideObjectInspector(
        Format('Apply 2D UI Theme Palette to %d Control(s)', [StyledCount]),
        ucHigh);
    end else
      InfoBox('No 2D UI controls (RectangleControl, Button, Label, Edit, CheckBox) found in the target selection.');
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.ShowUiThemePaletteDialog;
var
  Dialog: TForm;
  LblPreset, LblFontScale, LblBorder: TLabel;
  ComboPreset: TComboBox;
  SpinFontScale, SpinBorder: TFloatSpinEdit;
  CheckRecursive: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (SelectedUserInterface = nil) and (not (FDesignRoot is TCastleUserInterface)) then
  begin
    ErrorBox('Select a 2D User Interface control or container first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D UI Theme / Color Palette Styler';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 450;
    Dialog.Height := 270;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := '2D UI Color & Typography Theme Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 414;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Modern Dark Slate (Slate Panels, Cyan-Blue Buttons, Crisp White Text)');
    ComboPreset.Items.Add('Clean Light / Minimalist Daytime (Soft Alabaster, Royal Blue, Charcoal)');
    ComboPreset.Items.Add('Cyberpunk / Neon Synthwave (Midnight Purple, Magenta Buttons, Cyan Text)');
    ComboPreset.Items.Add('Medieval / Fantasy Parchment & Gold (Warm Umber, Burnished Gold, Cream)');
    ComboPreset.Items.Add('Retro Arcade / High-Contrast Emerald (Terminal Dark, Phosphor Green)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblFontScale := TLabel.Create(Dialog);
    LblFontScale.Left := 16;
    LblFontScale.Top := 82;
    LblFontScale.Caption := 'Font Size Multiplier (1.00 = Unchanged):';
    LblFontScale.Parent := Dialog;

    SpinFontScale := TFloatSpinEdit.Create(Dialog);
    SpinFontScale.Left := 260;
    SpinFontScale.Top := 78;
    SpinFontScale.Width := 110;
    SpinFontScale.MinValue := 0.50;
    SpinFontScale.MaxValue := 4.00;
    SpinFontScale.Increment := 0.10;
    SpinFontScale.DecimalPlaces := 2;
    SpinFontScale.Value := 1.00;
    SpinFontScale.Parent := Dialog;

    LblBorder := TLabel.Create(Dialog);
    LblBorder.Left := 16;
    LblBorder.Top := 118;
    LblBorder.Caption := 'Panel Border Width (px):';
    LblBorder.Parent := Dialog;

    SpinBorder := TFloatSpinEdit.Create(Dialog);
    SpinBorder.Left := 260;
    SpinBorder.Top := 114;
    SpinBorder.Width := 110;
    SpinBorder.MinValue := 0.0;
    SpinBorder.MaxValue := 32.0;
    SpinBorder.Increment := 1.0;
    SpinBorder.DecimalPlaces := 1;
    SpinBorder.Value := 2.0;
    SpinBorder.Parent := Dialog;

    CheckRecursive := TCheckBox.Create(Dialog);
    CheckRecursive.Left := 16;
    CheckRecursive.Top := 156;
    CheckRecursive.Caption := 'Apply Recursively to All Child UI Controls in Subtree';
    CheckRecursive.Checked := true;
    CheckRecursive.Parent := Dialog;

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
    BtnOk.Caption := 'Apply UI Theme';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyUiThemePalette(
        ComboPreset.ItemIndex,
        SpinFontScale.Value,
        SpinBorder.Value,
        CheckRecursive.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemUiThemePaletteClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyUiThemePalette(0, 1.0, 2.0, true)
  else
    ShowUiThemePaletteDialog;
end;

procedure TDesignFrame.ApplyMaterialColorPreset(const ColorPreset, MaterialTypeIndex: Integer;
  const AlphaValue: Single; const ApplyRecursive: Boolean);
var
  StyledCount: Integer;
  ClampedAlpha: Single;

  function SwatchColorForIndex(const ObjIndex: Integer): TCastleColor;
  var
    Rgb: TCastleColorRGB;
    Hue: Single;
  begin
    case ColorPreset of
      0: Rgb := Vector3(0.62, 0.65, 0.68); // Prototyping Greybox Neutral
      1: Rgb := Vector3(0.95, 0.45, 0.12); // Prototyping Accent Orange
      2: Rgb := Vector3(0.20, 0.55, 0.90); // Prototyping Traversable Blue
      3: Rgb := Vector3(0.18, 0.80, 0.42); // Prototyping Goal / Trigger Green
      4: Rgb := Vector3(0.88, 0.22, 0.22); // Prototyping Blocker Crimson Red
      5: Rgb := Vector3(0.92, 0.74, 0.28); // Brushed Gold / Warm Amber
      else
      begin
        // 6: Distinct Per-Object Golden-Ratio HSV Color
        Hue := Frac(ObjIndex * 0.61803398875) * 6.0;
        Rgb := HsvToRgb(Vector3(Hue, 0.68, 0.92));
      end;
    end;
    Result := Vector4(Rgb, ClampedAlpha);
  end;

  procedure StyleTransformNode(const T: TCastleTransform);
  var
    ChildIdx: Integer;
    Prim: TCastleAbstractPrimitive;
    Col: TCastleColor;
  begin
    if (T = nil) or (not Selectable(T)) then Exit;

    if not IsComponentLocked(T) then
    begin
      Col := SwatchColorForIndex(StyledCount);
      if T is TCastleAbstractPrimitive then
      begin
        Prim := TCastleAbstractPrimitive(T);
        Prim.Color := Col;
        case MaterialTypeIndex of
          0: Prim.Material := pmPhysical;
          1: Prim.Material := pmPhong;
          2: Prim.Material := pmUnlit;
        end;
        Inc(StyledCount);
      end else
      if T is TCastleDirectionalLight then
      begin
        TCastleDirectionalLight(T).Color := Vector3(Col.X, Col.Y, Col.Z);
        Inc(StyledCount);
      end else
      if T is TCastlePointLight then
      begin
        TCastlePointLight(T).Color := Vector3(Col.X, Col.Y, Col.Z);
        Inc(StyledCount);
      end else
      if T is TCastleSpotLight then
      begin
        TCastleSpotLight(T).Color := Vector3(Col.X, Col.Y, Col.Z);
        Inc(StyledCount);
      end;
    end;

    if ApplyRecursive then
      for ChildIdx := 0 to T.Count - 1 do
        StyleTransformNode(T[ChildIdx]);
  end;

var
  Transforms: TComponentList;
  I: Integer;
begin
  ClampedAlpha := Clamped(AlphaValue, 0.05, 1.0);
  StyledCount := 0;
  Transforms := TComponentList.Create(false);
  try
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    begin
      for I := 0 to TransformManipulate.SelectedCount - 1 do
        if TransformManipulate.Selected[I] <> nil then
          Transforms.Add(TransformManipulate.Selected[I]);
    end else
    if CurrentTransform <> nil then
      Transforms.Add(CurrentTransform);

    for I := 0 to Transforms.Count - 1 do
      StyleTransformNode(TCastleTransform(Transforms[I]));

    if StyledCount > 0 then
    begin
      UpdateDesign;
      SetSelected(Transforms);
      ModifiedOutsideObjectInspector(
        Format('Apply 3D Material & Color Swatch to %d Object(s)', [StyledCount]),
        ucHigh);
    end else
      InfoBox('Select one or more 3D Primitives (Box, Sphere, Cylinder, Cone, Plane, Text) or Lights to apply a color/material swatch.');
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ShowMaterialColorPresetDialog;
var
  Dialog: TForm;
  LblColor, LblMat, LblAlpha: TLabel;
  ComboColor, ComboMat: TComboBox;
  SpinAlpha: TFloatSpinEdit;
  CheckRecursive: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one 3D primitive or transform group first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Primitive / Greybox Material & Color Swatch';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 450;
    Dialog.Height := 290;

    LblColor := TLabel.Create(Dialog);
    LblColor.Left := 16;
    LblColor.Top := 16;
    LblColor.Caption := 'Level Prototyping / Look-Dev Color Swatch:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Left := 16;
    ComboColor.Top := 38;
    ComboColor.Width := 414;
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Prototyping Greybox Neutral (Cool Slate Grey)');
    ComboColor.Items.Add('Prototyping Accent Orange (Interactive / Hazard)');
    ComboColor.Items.Add('Prototyping Traversable Blue (Walkway / Ramp)');
    ComboColor.Items.Add('Prototyping Goal / Trigger Emerald Green');
    ComboColor.Items.Add('Prototyping Blocker / Danger Crimson Red');
    ComboColor.Items.Add('Brushed Gold / Warm Amber');
    ComboColor.Items.Add('Distinct Per-Object Golden-Ratio Colors (Auto-Tint Each Object)');
    ComboColor.ItemIndex := 6;
    ComboColor.Parent := Dialog;

    LblMat := TLabel.Create(Dialog);
    LblMat.Left := 16;
    LblMat.Top := 78;
    LblMat.Caption := 'Primitive Shading Material Mode (TCastleAbstractPrimitive.Material):';
    LblMat.Parent := Dialog;

    ComboMat := TComboBox.Create(Dialog);
    ComboMat.Left := 16;
    ComboMat.Top := 100;
    ComboMat.Width := 414;
    ComboMat.Style := csDropDownList;
    ComboMat.Items.Add('Physical PBR (pmPhysical - Realistic Lighting)');
    ComboMat.Items.Add('Phong Shading (pmPhong - Classic Specular)');
    ComboMat.Items.Add('Unlit / Emissive (pmUnlit - Flat Self-Illuminated)');
    ComboMat.Items.Add('Keep Existing Material Mode');
    ComboMat.ItemIndex := 0;
    ComboMat.Parent := Dialog;

    LblAlpha := TLabel.Create(Dialog);
    LblAlpha.Left := 16;
    LblAlpha.Top := 142;
    LblAlpha.Caption := 'Opacity / Alpha (0.05 .. 1.00):';
    LblAlpha.Parent := Dialog;

    SpinAlpha := TFloatSpinEdit.Create(Dialog);
    SpinAlpha.Left := 260;
    SpinAlpha.Top := 138;
    SpinAlpha.Width := 110;
    SpinAlpha.MinValue := 0.05;
    SpinAlpha.MaxValue := 1.00;
    SpinAlpha.Increment := 0.05;
    SpinAlpha.DecimalPlaces := 2;
    SpinAlpha.Value := 1.00;
    SpinAlpha.Parent := Dialog;

    CheckRecursive := TCheckBox.Create(Dialog);
    CheckRecursive.Left := 16;
    CheckRecursive.Top := 178;
    CheckRecursive.Caption := 'Apply Recursively to All Child Primitives in Selected Group(s)';
    CheckRecursive.Checked := true;
    CheckRecursive.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Swatch';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyMaterialColorPreset(
        ComboColor.ItemIndex,
        ComboMat.ItemIndex,
        SpinAlpha.Value,
        CheckRecursive.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemMaterialPresetClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyMaterialColorPreset(6, 0, 1.0, true)
  else
    ShowMaterialColorPresetDialog;
end;

procedure TDesignFrame.ShowPascalCodeGeneratorDialog;
var
  TargetComponents: TComponentList;

  procedure CollectAllNamedComponents(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C.Name <> '') and (not (csSubComponent in C.ComponentStyle)) and
       (TargetComponents.IndexOf(C) = -1) then
      TargetComponents.Add(C);

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for ChildIdx := 0 to CC.NonVisualComponentsCount - 1 do
        CollectAllNamedComponents(CC.NonVisualComponents[ChildIdx]);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.BehaviorsCount - 1 do
        CollectAllNamedComponents(T.Behaviors[ChildIdx]);
      for ChildIdx := 0 to T.Count - 1 do
        CollectAllNamedComponents(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectAllNamedComponents(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectAllNamedComponents(UI.Controls[ChildIdx]);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  C: TComponent;
  Dialog: TForm;
  MemoCode: TMemo;
  BottomPanel: TPanel;
  BtnCopy, BtnClose: TButton;
  FieldLines, LookupLines, EventAssignLines, EventMethodLines, EventImplLines: TStringList;
begin
  if FDesignRoot = nil then Exit;

  TargetComponents := TComponentList.Create(false);
  FieldLines := TStringList.Create;
  LookupLines := TStringList.Create;
  EventAssignLines := TStringList.Create;
  EventMethodLines := TStringList.Create;
  EventImplLines := TStringList.Create;
  Dialog := TForm.CreateNew(Self);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) and
         (not ((SelectedList.Count = 1) and (SelectedList[0] = FDesignRoot))) then
      begin
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] <> nil) and (SelectedList[I].Name <> '') and
             (not (csSubComponent in SelectedList[I].ComponentStyle)) then
            TargetComponents.Add(SelectedList[I]);
      end else
        CollectAllNamedComponents(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;

    for I := 0 to TargetComponents.Count - 1 do
    begin
      C := TargetComponents[I];
      FieldLines.Add(Format('    %s: %s;', [C.Name, C.ClassName]));
      LookupLines.Add(Format('  %s := DesignedComponent(''%s'') as %s;', [C.Name, C.Name, C.ClassName]));
      if C is TCastleButton then
      begin
        EventMethodLines.Add(Format('    procedure Click%s(Sender: TObject);', [C.Name]));
        EventAssignLines.Add(Format('  %s.OnClick := {$ifdef FPC}@{$endif}Click%s;', [C.Name, C.Name]));
        EventImplLines.Add(Format('procedure TViewMain.Click%s(Sender: TObject);', [C.Name]));
        EventImplLines.Add('begin');
        EventImplLines.Add(Format('  // Handle %s click', [C.Name]));
        EventImplLines.Add('end;');
        EventImplLines.Add('');
      end else
      if (C is TCastleCheckbox) or (C is TCastleEdit) or
         (C is TCastleFloatSlider) or (C is TCastleIntegerSlider) or
         (C is TCastleScrollViewCustom) then
      begin
        EventMethodLines.Add(Format('    procedure Change%s(Sender: TObject);', [C.Name]));
        EventAssignLines.Add(Format('  %s.OnChange := {$ifdef FPC}@{$endif}Change%s;', [C.Name, C.Name]));
        EventImplLines.Add(Format('procedure TViewMain.Change%s(Sender: TObject);', [C.Name]));
        EventImplLines.Add('begin');
        EventImplLines.Add(Format('  // Handle %s value change', [C.Name]));
        EventImplLines.Add('end;');
        EventImplLines.Add('');
      end else
      if C is TCastleTimer then
      begin
        EventMethodLines.Add(Format('    procedure Timer%s(Sender: TObject);', [C.Name]));
        EventAssignLines.Add(Format('  %s.OnTimer := {$ifdef FPC}@{$endif}Timer%s;', [C.Name, C.Name]));
        EventImplLines.Add(Format('procedure TViewMain.Timer%s(Sender: TObject);', [C.Name]));
        EventImplLines.Add('begin');
        EventImplLines.Add(Format('  // Handle %s periodic timer tick', [C.Name]));
        EventImplLines.Add('end;');
        EventImplLines.Add('');
      end;
    end;

    Dialog.Caption := Format('Pascal TCastleView Code Generator (%d Component(s))', [TargetComponents.Count]);
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 740;
    Dialog.Height := 520;

    MemoCode := TMemo.Create(Dialog);
    MemoCode.Align := alClient;
    MemoCode.BorderSpacing.Around := 8;
    MemoCode.ReadOnly := true;
    MemoCode.ScrollBars := ssAutoBoth;
    MemoCode.WordWrap := false;
    MemoCode.Font.Name := 'Monospace';
    MemoCode.Parent := Dialog;

    MemoCode.Lines.Add('{ 1. Published Fields for TViewMain = class(TCastleView) }');
    MemoCode.Lines.Add('  published');
    MemoCode.Lines.Add('    { Components designed using CGE Editor. }');
    MemoCode.Lines.AddStrings(FieldLines);
    if EventMethodLines.Count > 0 then
    begin
      MemoCode.Lines.Add('  strict private');
      MemoCode.Lines.AddStrings(EventMethodLines);
    end;
    MemoCode.Lines.Add('');
    MemoCode.Lines.Add('{ 2. TViewMain.Start Wire-Up }');
    MemoCode.Lines.Add('procedure TViewMain.Start;');
    MemoCode.Lines.Add('begin');
    MemoCode.Lines.Add('  inherited;');
    if EventAssignLines.Count > 0 then
      MemoCode.Lines.AddStrings(EventAssignLines)
    else
      MemoCode.Lines.Add('  // Published fields above are automatically bound by TCastleView.');
    MemoCode.Lines.Add('end;');
    MemoCode.Lines.Add('');
    if EventImplLines.Count > 0 then
    begin
      MemoCode.Lines.Add('{ 3. Button Click Event Handlers }');
      MemoCode.Lines.AddStrings(EventImplLines);
    end;
    MemoCode.Lines.Add('{ 4. Explicit DesignedComponent(...) Lookups (if not using published fields) }');
    MemoCode.Lines.AddStrings(LookupLines);

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnCopy := TButton.Create(Dialog);
    BtnCopy.Caption := 'Copy Pascal Snippet to Clipboard';
    BtnCopy.Default := true;
    BtnCopy.ModalResult := mrOk;
    BtnCopy.AutoSize := true;
    BtnCopy.Align := alRight;
    BtnCopy.BorderSpacing.Around := 6;
    BtnCopy.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      Clipboard.AsText := MemoCode.Text;
  finally
    FreeAndNil(Dialog);
    FreeAndNil(EventImplLines);
    FreeAndNil(EventMethodLines);
    FreeAndNil(EventAssignLines);
    FreeAndNil(LookupLines);
    FreeAndNil(FieldLines);
    FreeAndNil(TargetComponents);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemGeneratePascalCodeClick(Sender: TObject);
begin
  ShowPascalCodeGeneratorDialog;
end;

procedure TDesignFrame.CopySelectedEventStubToClipboard;
var
  Sel: TComponent;
  Row: TOIPropertyGridRow;
  EventName, HandlerName, ParamsSig, CompName: String;
  Snippet: TStringList;
begin
  Sel := GetSelectedComponent(false);
  if Sel = nil then
    Sel := FDesignRoot;
  if Sel = nil then Exit;

  CompName := Sel.Name;
  if CompName = '' then
    CompName := 'MyComponent';

  EventName := '';
  if Inspector[itEvents] <> nil then
  begin
    Row := Inspector[itEvents].GetActiveRow;
    if (Row <> nil) and (Trim(Row.Name) <> '') then
      EventName := Trim(Row.Name);
  end;

  if EventName = '' then
  begin
    if Sel is TCastleButton then
      EventName := 'OnClick'
    else if (Sel is TCastleCheckbox) or (Sel is TCastleEdit) or
            (Sel is TCastleFloatSlider) or (Sel is TCastleIntegerSlider) or
            (Sel is TCastleScrollViewCustom) then
      EventName := 'OnChange'
    else if Sel is TCastleTimer then
      EventName := 'OnTimer'
    else if Sel is TCastleUserInterface then
      EventName := 'OnPress'
    else
      EventName := 'OnUpdate';
  end;

  if Copy(EventName, 1, 2) = 'On' then
    HandlerName := Copy(EventName, 3, MaxInt) + CompName
  else
    HandlerName := 'Handle' + CompName + EventName;

  if SameText(EventName, 'OnPress') or SameText(EventName, 'OnRelease') then
    ParamsSig := '(const Sender: TCastleUserInterface; const Event: TInputPressRelease; var Handled: Boolean)'
  else if SameText(EventName, 'OnMotion') then
    ParamsSig := '(const Sender: TCastleUserInterface; const Event: TInputMotion; var Handled: Boolean)'
  else if SameText(EventName, 'OnUpdate') and (Sel is TCastleUserInterface) then
    ParamsSig := '(const Sender: TCastleUserInterface; const SecondsPassed: Single; var HandleInput: Boolean)'
  else if SameText(EventName, 'OnCollisionEnter') or SameText(EventName, 'OnCollisionExit') then
    ParamsSig := '(const CollisionDetails: TPhysicsCollisionDetails)'
  else
    ParamsSig := '(Sender: TObject)';

  Snippet := TStringList.Create;
  try
    Snippet.Add(Format('{ 1. Published Field & Event Handler Declaration for %s.%s }', [CompName, EventName]));
    Snippet.Add('  published');
    Snippet.Add(Format('    %s: %s;', [CompName, Sel.ClassName]));
    Snippet.Add('  strict private');
    Snippet.Add(Format('    procedure %s%s;', [HandlerName, ParamsSig]));
    Snippet.Add('');
    Snippet.Add('{ 2. Wire Event in TViewMain.Start }');
    Snippet.Add(Format('  %s.%s := {$ifdef FPC}@{$endif}%s;', [CompName, EventName, HandlerName]));
    Snippet.Add('');
    Snippet.Add('{ 3. Event Handler Implementation }');
    Snippet.Add(Format('procedure TViewMain.%s%s;', [HandlerName, ParamsSig]));
    Snippet.Add('begin');
    Snippet.Add(Format('  // Handle %s.%s', [CompName, EventName]));
    Snippet.Add('end;');

    Clipboard.AsText := Snippet.Text;
    if LabelEventsInfo <> nil then
      LabelEventsInfo.Caption := Format(
        'Copied Pascal event stub for %s.%s (%s) to clipboard! Paste into your TCastleView unit.',
        [CompName, EventName, HandlerName]);
  finally
    FreeAndNil(Snippet);
  end;
end;

procedure TDesignFrame.ButtonCopyEventStubClick(Sender: TObject);
begin
  CopySelectedEventStubToClipboard;
end;

procedure TDesignFrame.ButtonOpenPascalCodeGenClick(Sender: TObject);
begin
  ShowPascalCodeGeneratorDialog;
end;

procedure TDesignFrame.ApplySceneAnimationSettings(const AnimName: String;
  const LoopAnim, TimePlayingEnabled: Boolean; const PlaySpeed: Single;
  const ActionMode: Integer);
var
  Scenes: TComponentList;

  procedure CollectScenes(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C is TCastleScene) and (not IsComponentLocked(C)) and (Scenes.IndexOf(C) = -1) then
      Scenes.Add(C);
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        CollectScenes(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectScenes(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectScenes(UI.Controls[ChildIdx]);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  Sc: TCastleScene;
  TrimmedAnim: String;
begin
  if FDesignRoot = nil then Exit;
  TrimmedAnim := Trim(AnimName);

  Scenes := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          CollectScenes(SelectedList[I]);
      if Scenes.Count = 0 then
        CollectScenes(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;

    if Scenes.Count = 0 then
    begin
      InfoBox('No TCastleScene instances found in the current selection or design.');
      Exit;
    end;

    for I := 0 to Scenes.Count - 1 do
    begin
      Sc := TCastleScene(Scenes[I]);
      Sc.TimePlaying := TimePlayingEnabled;
      Sc.TimePlayingSpeed := Max(0.0, PlaySpeed);
      if ActionMode = 2 then
      begin
        Sc.AutoAnimation := '';
        Sc.StopAnimation;
        Sc.ResetAnimationState;
      end else
      begin
        Sc.ProcessEvents := true;
        Sc.AutoAnimation := TrimmedAnim;
        if TrimmedAnim <> '' then
          Sc.PlayAnimation(TrimmedAnim, LoopAnim)
        else
          Sc.StopAnimation;
      end;
    end;

    UpdateDesign;
    SetSelected(Scenes);
    ModifiedOutsideObjectInspector(
      Format('Configure Animation (%s) on %d Scene(s)', [Iff(TrimmedAnim <> '', TrimmedAnim, 'Stop/Reset'), Scenes.Count]),
      ucHigh);
  finally
    FreeAndNil(Scenes);
  end;
end;

procedure TDesignFrame.ShowAnimationControllerDialog;
var
  Scenes: TComponentList;
  AnimNames: TStringList;

  procedure CollectScenesAndAnims(const C: TComponent);
  var
    ChildIdx, AIdx: Integer;
    Sc: TCastleScene;
    T: TCastleTransform;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C is TCastleScene) and (not IsComponentLocked(C)) then
    begin
      Sc := TCastleScene(C);
      if Scenes.IndexOf(Sc) = -1 then
        Scenes.Add(Sc);
      if Sc.AnimationsList <> nil then
        for AIdx := 0 to Sc.AnimationsList.Count - 1 do
          if (Sc.AnimationsList[AIdx] <> '') and (AnimNames.IndexOf(Sc.AnimationsList[AIdx]) = -1) then
            AnimNames.Add(Sc.AnimationsList[AIdx]);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        CollectScenesAndAnims(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectScenesAndAnims(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectScenesAndAnims(UI.Controls[ChildIdx]);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I, ModalRes: Integer;
  FirstScene: TCastleScene;
  Dialog: TForm;
  LblAnim, LblSpeed: TLabel;
  ComboAnim: TComboBox;
  SpinSpeed: TFloatSpinEdit;
  CheckLoop, CheckTimePlaying: TCheckBox;
  BottomPanel: TPanel;
  BtnPlay, BtnStop, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Scenes := TComponentList.Create(false);
  AnimNames := TStringList.Create;
  Dialog := TForm.CreateNew(Self);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          CollectScenesAndAnims(SelectedList[I]);
      if Scenes.Count = 0 then
        CollectScenesAndAnims(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;

    if Scenes.Count = 0 then
    begin
      ErrorBox('Add or select at least one TCastleScene component to configure animations.');
      Exit;
    end;

    FirstScene := TCastleScene(Scenes[0]);

    Dialog.Caption := Format('Scene Animation & TimeScale Controller (%d Scene(s))', [Scenes.Count]);
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 250;

    LblAnim := TLabel.Create(Dialog);
    LblAnim.Left := 16;
    LblAnim.Top := 16;
    LblAnim.Caption := Format('Animation Clip Name (%d discovered in loaded models):', [AnimNames.Count]);
    LblAnim.Parent := Dialog;

    ComboAnim := TComboBox.Create(Dialog);
    ComboAnim.Left := 16;
    ComboAnim.Top := 38;
    ComboAnim.Width := 424;
    ComboAnim.Items.AddStrings(AnimNames);
    if FirstScene.AutoAnimation <> '' then
      ComboAnim.Text := FirstScene.AutoAnimation
    else if AnimNames.Count > 0 then
      ComboAnim.Text := AnimNames[0]
    else
      ComboAnim.Text := 'idle';
    ComboAnim.Parent := Dialog;

    LblSpeed := TLabel.Create(Dialog);
    LblSpeed.Left := 16;
    LblSpeed.Top := 82;
    LblSpeed.Caption := 'TimePlayingSpeed Multiplier (1.00 = Normal Speed):';
    LblSpeed.Parent := Dialog;

    SpinSpeed := TFloatSpinEdit.Create(Dialog);
    SpinSpeed.Left := 310;
    SpinSpeed.Top := 78;
    SpinSpeed.Width := 110;
    SpinSpeed.MinValue := 0.00;
    SpinSpeed.MaxValue := 20.00;
    SpinSpeed.Increment := 0.10;
    SpinSpeed.DecimalPlaces := 2;
    SpinSpeed.Value := FirstScene.TimePlayingSpeed;
    SpinSpeed.Parent := Dialog;

    CheckLoop := TCheckBox.Create(Dialog);
    CheckLoop.Left := 16;
    CheckLoop.Top := 118;
    CheckLoop.Caption := 'Loop Animation Playback';
    CheckLoop.Checked := true;
    CheckLoop.Parent := Dialog;

    CheckTimePlaying := TCheckBox.Create(Dialog);
    CheckTimePlaying.Left := 16;
    CheckTimePlaying.Top := 146;
    CheckTimePlaying.Caption := 'Enable TimePlaying & ProcessEvents on Target Scene(s)';
    CheckTimePlaying.Checked := FirstScene.TimePlaying;
    CheckTimePlaying.Parent := Dialog;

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

    BtnStop := TButton.Create(Dialog);
    BtnStop.Caption := 'Stop & Reset Pose';
    BtnStop.ModalResult := mrIgnore;
    BtnStop.AutoSize := true;
    BtnStop.Align := alRight;
    BtnStop.BorderSpacing.Around := 6;
    BtnStop.Parent := BottomPanel;

    BtnPlay := TButton.Create(Dialog);
    BtnPlay.Caption := 'Apply & Play Animation';
    BtnPlay.Default := true;
    BtnPlay.ModalResult := mrOk;
    BtnPlay.AutoSize := true;
    BtnPlay.Align := alRight;
    BtnPlay.BorderSpacing.Around := 6;
    BtnPlay.Parent := BottomPanel;

    ModalRes := Dialog.ShowModal;
    if ModalRes = mrOk then
      ApplySceneAnimationSettings(
        ComboAnim.Text,
        CheckLoop.Checked,
        CheckTimePlaying.Checked,
        SpinSpeed.Value,
        1)
    else if ModalRes = mrIgnore then
      ApplySceneAnimationSettings(
        '',
        CheckLoop.Checked,
        CheckTimePlaying.Checked,
        SpinSpeed.Value,
        2);
  finally
    FreeAndNil(Dialog);
    FreeAndNil(AnimNames);
    FreeAndNil(Scenes);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemAnimationControllerClick(Sender: TObject);
begin
  ShowAnimationControllerDialog;
end;

procedure TDesignFrame.ReplaceSelectedWithDesignFile;
var
  OpenDlg: TCastleOpenDialog;
  ChosenUrl, Ext, BaseToken: String;
  SelectedList, NewSelection: TComponentList;
  SelectedCount, I, InsertIdx, ReplacedCount: Integer;
  C: TComponent;
  OldT, ParentT, NewT: TCastleTransform;
  OldUI, ParentUI, NewUI: TCastleUserInterface;
begin
  if (FDesignRoot = nil) or (DesignOwner = nil) then Exit;

  GetSelected(SelectedList, SelectedCount, false);
  NewSelection := TComponentList.Create(false);
  OpenDlg := TCastleOpenDialog.Create(Self);
  try
    if (SelectedList = nil) or (SelectedList.Count = 0) then
    begin
      ErrorBox('Select one or more 3D transforms or 2D UI controls to replace with a sub-design or model file.');
      Exit;
    end;

    OpenDlg.Title := 'Choose Sub-Design or 3D Model File to Replace Selection With';
    OpenDlg.Filter :=
      'All Reusable Designs & Models (*.castle-transform;*.castle-user-interface;*.gltf;*.glb;*.x3d;*.x3dv;*.obj)|*.castle-transform;*.castle-user-interface;*.gltf;*.glb;*.x3d;*.x3dv;*.obj|' +
      'Transform Sub-Design (*.castle-transform)|*.castle-transform|' +
      'UI Sub-Design (*.castle-user-interface)|*.castle-user-interface|' +
      '3D Models (*.gltf;*.glb;*.x3d;*.x3dv;*.obj)|*.gltf;*.glb;*.x3d;*.x3dv;*.obj|' +
      'All Files (*.*)|*.*';
    OpenDlg.AdviceDataDirectory := true;
    if not OpenDlg.Execute then Exit;

    ChosenUrl := OpenDlg.Url;
    Ext := LowerCase(ExtractUriExt(ChosenUrl));
    BaseToken := DeleteUriExt(ExtractUriName(ChosenUrl));

    ReplacedCount := 0;
    for I := 0 to SelectedList.Count - 1 do
    begin
      C := SelectedList[I];
      if (C = nil) or (C = FDesignRoot) or (not Deletable(C)) or IsComponentLocked(C) then
        Continue;

      if (C is TCastleTransform) and (Ext <> '.castle-user-interface') then
      begin
        OldT := TCastleTransform(C);
        ParentT := OldT.Parent;
        if ParentT = nil then Continue;
        InsertIdx := ParentT.List.IndexOf(OldT);

        if Ext = '.castle-transform' then
        begin
          NewT := TCastleTransformDesign.Create(DesignOwner);
          NewT.Name := ProposeComponentName(TCastleTransformDesign, DesignOwner, 'Design' + BaseToken);
          TCastleTransformDesign(NewT).Url := ChosenUrl;
        end else
        begin
          NewT := TCastleScene.Create(DesignOwner);
          NewT.Name := ProposeComponentName(TCastleScene, DesignOwner, 'Scene' + BaseToken);
          TCastleScene(NewT).Url := ChosenUrl;
        end;

        NewT.Translation := OldT.Translation;
        NewT.Rotation := OldT.Rotation;
        NewT.Scale := OldT.Scale;
        if InsertIdx >= 0 then
          ParentT.Insert(InsertIdx, NewT)
        else
          ParentT.Add(NewT);

        FreeComponentRecursively(OldT);
        NewSelection.Add(NewT);
        Inc(ReplacedCount);
      end else
      if (C is TCastleUserInterface) and (Ext = '.castle-user-interface') then
      begin
        OldUI := TCastleUserInterface(C);
        ParentUI := OldUI.Parent;
        if ParentUI = nil then Continue;
        InsertIdx := ParentUI.IndexOfControl(OldUI);

        NewUI := TCastleDesign.Create(DesignOwner);
        NewUI.Name := ProposeComponentName(TCastleDesign, DesignOwner, 'UiDesign' + BaseToken);
        TCastleDesign(NewUI).Url := ChosenUrl;
        NewUI.HorizontalAnchorSelf := OldUI.HorizontalAnchorSelf;
        NewUI.HorizontalAnchorParent := OldUI.HorizontalAnchorParent;
        NewUI.VerticalAnchorSelf := OldUI.VerticalAnchorSelf;
        NewUI.VerticalAnchorParent := OldUI.VerticalAnchorParent;
        NewUI.Translation := OldUI.Translation;
        NewUI.Width := OldUI.Width;
        NewUI.Height := OldUI.Height;
        NewUI.FullSize := OldUI.FullSize;

        if InsertIdx >= 0 then
          ParentUI.InsertControl(InsertIdx, NewUI)
        else
          ParentUI.InsertFront(NewUI);

        FreeComponentRecursively(OldUI);
        NewSelection.Add(NewUI);
        Inc(ReplacedCount);
      end;
    end;

    if ReplacedCount > 0 then
    begin
      UpdateDesign;
      SetSelected(NewSelection);
      ModifiedOutsideObjectInspector(
        Format('Replace %d Component(s) With "%s"', [ReplacedCount, ExtractUriName(ChosenUrl)]),
        ucHigh);
    end else
      ErrorBox('Selected component type does not match the chosen file type (.castle-transform / 3D model requires 3D transforms; .castle-user-interface requires 2D UI controls).');
  finally
    FreeAndNil(OpenDlg);
    FreeAndNil(NewSelection);
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemReplaceWithDesignFileClick(Sender: TObject);
begin
  ReplaceSelectedWithDesignFile;
end;

procedure TDesignFrame.ApplyQuickBlockoutKit(const KitPreset, ItemCount: Integer;
  const SpanWidth, SpanHeight, SpanDepth: Single;
  const AddStaticColliders: Boolean);
var
  TargetParent, KitGroup: TCastleTransform;
  FocusCenter: TVector3;
  BBox: TBox3D;
  EffW, EffH, EffD: Single;
  ActualCount, I: Integer;
  KitPrefix: String;
  SwatchCol, AccentCol: TCastleColor;

  function AddBlockoutBox(const PiecePrefix: String; const Pos, BoxSize: TVector3;
    const Col: TCastleColor): TCastleBox;
  var
    ColBehavior: TCastleBoxCollider;
    BodyBehavior: TCastleRigidBody;
  begin
    Result := TCastleBox.Create(DesignOwner);
    Result.Name := ProposeComponentName(TCastleBox, DesignOwner, PiecePrefix);
    Result.Translation := Pos;
    Result.Size := Vector3(Max(0.05, BoxSize.X), Max(0.05, BoxSize.Y), Max(0.05, BoxSize.Z));
    Result.Color := Col;
    Result.Material := pmPhysical;
    KitGroup.Add(Result);

    if AddStaticColliders then
    begin
      ColBehavior := TCastleBoxCollider.Create(DesignOwner);
      ColBehavior.Name := ProposeComponentName(TCastleBoxCollider, DesignOwner, Result.Name + 'Collider');
      ColBehavior.AutoSize := true;
      Result.AddBehavior(ColBehavior);

      BodyBehavior := TCastleRigidBody.Create(DesignOwner);
      BodyBehavior.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, Result.Name + 'Body');
      BodyBehavior.Dynamic := false;
      BodyBehavior.Animated := false;
      BodyBehavior.Gravity := false;
      Result.AddBehavior(BodyBehavior);
    end;
  end;

  function AddBlockoutCylinder(const PiecePrefix: String; const Pos: TVector3;
    const Rad, CylHeight: Single; const Col: TCastleColor): TCastleCylinder;
  var
    ColBehavior: TCastleBoxCollider;
    BodyBehavior: TCastleRigidBody;
  begin
    Result := TCastleCylinder.Create(DesignOwner);
    Result.Name := ProposeComponentName(TCastleCylinder, DesignOwner, PiecePrefix);
    Result.Translation := Pos;
    Result.Radius := Max(0.05, Rad);
    Result.Height := Max(0.05, CylHeight);
    Result.Color := Col;
    Result.Material := pmPhysical;
    KitGroup.Add(Result);

    if AddStaticColliders then
    begin
      ColBehavior := TCastleBoxCollider.Create(DesignOwner);
      ColBehavior.Name := ProposeComponentName(TCastleBoxCollider, DesignOwner, Result.Name + 'Collider');
      ColBehavior.AutoSize := true;
      Result.AddBehavior(ColBehavior);

      BodyBehavior := TCastleRigidBody.Create(DesignOwner);
      BodyBehavior.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, Result.Name + 'Body');
      BodyBehavior.Dynamic := false;
      BodyBehavior.Animated := false;
      BodyBehavior.Gravity := false;
      Result.AddBehavior(BodyBehavior);
    end;
  end;

var
  StepH, StepD, WallT, DoorW, DoorH, SideWallW, PillarW, LintelH: Single;
  TierFrac, TierH: Single;
begin
  if DesignOwner = nil then Exit;
  if FDesignRoot is TCastleTransform then
    TargetParent := TCastleTransform(FDesignRoot)
  else if CurrentViewport <> nil then
    TargetParent := CurrentViewport.Items
  else
  begin
    ErrorBox('Select a 3D viewport or transform design before spawning a 3D Blockout Kit.');
    Exit;
  end;

  FocusCenter := TVector3.Zero;
  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    FocusCenter := TransformManipulate.SelectionWorkingCenter
  else if CurrentTransform <> nil then
  begin
    BBox := CurrentTransform.WorldBoundingBox;
    if not BBox.IsEmpty then
      FocusCenter := Vector3(BBox.Center.X, BBox.Data[0].Y, BBox.Center.Z)
    else
      FocusCenter := CurrentTransform.WorldTranslation;
  end;

  EffW := Max(1.0, SpanWidth);
  EffH := Max(0.5, SpanHeight);
  EffD := Max(1.0, SpanDepth);
  ActualCount := Clamped(ItemCount, 2, 64);

  SwatchCol := Vector4(0.62, 0.66, 0.70, 1.0);
  AccentCol := Vector4(0.24, 0.56, 0.88, 1.0);

  case KitPreset of
    1: KitPrefix := 'BlockoutRoom';
    2: KitPrefix := 'BlockoutArchway';
    3: KitPrefix := 'BlockoutColonnade';
    4: KitPrefix := 'BlockoutArenaTiers';
    else KitPrefix := 'BlockoutStairs';
  end;

  KitGroup := TCastleTransform.Create(DesignOwner);
  KitGroup.Name := ProposeComponentName(TCastleTransform, DesignOwner, KitPrefix);
  KitGroup.Translation := FocusCenter;
  TargetParent.Add(KitGroup);

  case KitPreset of
    0: begin // Staircase / Steps Ramp
         StepH := EffH / ActualCount;
         StepD := EffD / ActualCount;
         for I := 0 to ActualCount - 1 do
         begin
           if (I mod 2) = 0 then
             AddBlockoutBox('StairStep',
               Vector3(0, StepH * (I + 0.5), -EffD * 0.5 + StepD * (I + 0.5)),
               Vector3(EffW, StepH, StepD),
               SwatchCol)
           else
             AddBlockoutBox('StairStep',
               Vector3(0, StepH * (I + 0.5), -EffD * 0.5 + StepD * (I + 0.5)),
               Vector3(EffW, StepH, StepD),
               AccentCol);
         end;
       end;
    1: begin // Walled Room Enclosure with Doorway Opening
         WallT := Max(0.2, Min(EffW, EffD) * 0.05);
         DoorW := Min(EffW * 0.35, 2.2);
         DoorH := Min(EffH * 0.75, 2.4);
         SideWallW := Max(0.2, (EffW - DoorW) * 0.5);

         // Floor Slab
         AddBlockoutBox('RoomFloor',
           Vector3(0, WallT * 0.5, 0),
           Vector3(EffW, WallT, EffD),
           SwatchCol);
         // Back Wall (-Z)
         AddBlockoutBox('RoomWallBack',
           Vector3(0, EffH * 0.5, -EffD * 0.5 + WallT * 0.5),
           Vector3(EffW, EffH, WallT),
           SwatchCol);
         // Left Wall (-X)
         AddBlockoutBox('RoomWallLeft',
           Vector3(-EffW * 0.5 + WallT * 0.5, EffH * 0.5, 0),
           Vector3(WallT, EffH, EffD - WallT * 2.0),
           SwatchCol);
         // Right Wall (+X)
         AddBlockoutBox('RoomWallRight',
           Vector3(EffW * 0.5 - WallT * 0.5, EffH * 0.5, 0),
           Vector3(WallT, EffH, EffD - WallT * 2.0),
           SwatchCol);
         // Front Wall Left Segment (+Z)
         AddBlockoutBox('RoomFrontLeft',
           Vector3(-EffW * 0.5 + SideWallW * 0.5, EffH * 0.5, EffD * 0.5 - WallT * 0.5),
           Vector3(SideWallW, EffH, WallT),
           SwatchCol);
         // Front Wall Right Segment (+Z)
         AddBlockoutBox('RoomFrontRight',
           Vector3(EffW * 0.5 - SideWallW * 0.5, EffH * 0.5, EffD * 0.5 - WallT * 0.5),
           Vector3(SideWallW, EffH, WallT),
           SwatchCol);
         // Doorway Header Lintel (+Z)
         if EffH > DoorH + 0.1 then
           AddBlockoutBox('RoomDoorHeader',
             Vector3(0, DoorH + (EffH - DoorH) * 0.5, EffD * 0.5 - WallT * 0.5),
             Vector3(DoorW, EffH - DoorH, WallT),
             AccentCol);
       end;
    2: begin // Archway / Portal Frame
         PillarW := Max(0.3, EffW * 0.18);
         LintelH := Max(0.3, EffH * 0.18);
         // Left Pillar
         AddBlockoutBox('ArchPillarLeft',
           Vector3(-EffW * 0.5 + PillarW * 0.5, (EffH - LintelH) * 0.5, 0),
           Vector3(PillarW, EffH - LintelH, EffD),
           SwatchCol);
         // Right Pillar
         AddBlockoutBox('ArchPillarRight',
           Vector3(EffW * 0.5 - PillarW * 0.5, (EffH - LintelH) * 0.5, 0),
           Vector3(PillarW, EffH - LintelH, EffD),
           SwatchCol);
         // Top Lintel Beam
         AddBlockoutBox('ArchLintelBeam',
           Vector3(0, EffH - LintelH * 0.5, 0),
           Vector3(EffW + PillarW * 0.4, LintelH, EffD * 1.15),
           AccentCol);
       end;
    3: begin // Colonnade / Pillar Corridor
         WallT := 0.25;
         PillarW := Max(0.2, Min(EffW, EffD) * 0.06);
         // Corridor Floor
         AddBlockoutBox('CorridorFloor',
           Vector3(0, WallT * 0.5, 0),
           Vector3(EffW, WallT, EffD),
           SwatchCol);
         // Two rows of cylindrical columns
         for I := 0 to ActualCount - 1 do
         begin
           StepD := -EffD * 0.45 + (EffD * 0.90) * (I / Max(1, ActualCount - 1));
           AddBlockoutCylinder('ColumnLeft',
             Vector3(-EffW * 0.40, WallT + (EffH - WallT * 2.0) * 0.5, StepD),
             PillarW, EffH - WallT * 2.0, AccentCol);
           AddBlockoutCylinder('ColumnRight',
             Vector3(EffW * 0.40, WallT + (EffH - WallT * 2.0) * 0.5, StepD),
             PillarW, EffH - WallT * 2.0, AccentCol);
         end;
         // Top Architrave Beams
         AddBlockoutBox('ArchitraveLeft',
           Vector3(-EffW * 0.40, EffH - WallT * 0.5, 0),
           Vector3(PillarW * 2.4, WallT, EffD),
           SwatchCol);
         AddBlockoutBox('ArchitraveRight',
           Vector3(EffW * 0.40, EffH - WallT * 0.5, 0),
           Vector3(PillarW * 2.4, WallT, EffD),
           SwatchCol);
       end;
    4: begin // Multi-Tier Stepped Arena Platforms
         TierH := EffH / ActualCount;
         for I := 0 to ActualCount - 1 do
         begin
           TierFrac := 1.0 - (I / (ActualCount + 0.5));
           if (I mod 2) = 0 then
             AddBlockoutBox('ArenaTier',
               Vector3(0, TierH * (I + 0.5), 0),
               Vector3(EffW * TierFrac, TierH, EffD * TierFrac),
               SwatchCol)
           else
             AddBlockoutBox('ArenaTier',
               Vector3(0, TierH * (I + 0.5), 0),
               Vector3(EffW * TierFrac, TierH, EffD * TierFrac),
               AccentCol);
         end;
       end;
  end;

  if AddStaticColliders then
    UpdateColliders;
  UpdateDesign;
  SetSelectedComponent(KitGroup);
  ModifiedOutsideObjectInspector(
    Format('Create 3D Level Blockout Kit (%s)', [KitGroup.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickBlockoutKitDialog;
var
  Dialog: TForm;
  LblPreset, LblCount, LblWidth, LblHeight, LblDepth: TLabel;
  ComboPreset: TComboBox;
  SpinCount: TSpinEdit;
  SpinWidth, SpinHeight, SpinDepth: TFloatSpinEdit;
  CheckColliders: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a 3D viewport or transform design before opening the 3D Blockout Kit Generator.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Level Blockout / Architectural Kit Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 340;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Architectural / Level Blockout Assembly Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 424;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Staircase / Steps Ramp (Multi-Step Traversable Ramp)');
    ComboPreset.Items.Add('Walled Room Enclosure with Front Doorway & Header');
    ComboPreset.Items.Add('Archway / Portal Frame (Left/Right Pillars + Lintel Beam)');
    ComboPreset.Items.Add('Colonnade / Pillar Corridor (Floor + Dual Column Rows + Beams)');
    ComboPreset.Items.Add('Multi-Tier Arena Platforms (Concentric Stepped Dais)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Left := 16;
    LblCount.Top := 82;
    LblCount.Caption := 'Steps / Columns / Tiers Count (2..64):';
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.Left := 290;
    SpinCount.Top := 78;
    SpinCount.Width := 110;
    SpinCount.MinValue := 2;
    SpinCount.MaxValue := 64;
    SpinCount.Value := 8;
    SpinCount.Parent := Dialog;

    LblWidth := TLabel.Create(Dialog);
    LblWidth.Left := 16;
    LblWidth.Top := 118;
    LblWidth.Caption := 'Total Span Width X (m):';
    LblWidth.Parent := Dialog;

    SpinWidth := TFloatSpinEdit.Create(Dialog);
    SpinWidth.Left := 290;
    SpinWidth.Top := 114;
    SpinWidth.Width := 110;
    SpinWidth.MinValue := 1.0;
    SpinWidth.MaxValue := 500.0;
    SpinWidth.Increment := 0.5;
    SpinWidth.DecimalPlaces := 2;
    SpinWidth.Value := 4.0;
    SpinWidth.Parent := Dialog;

    LblHeight := TLabel.Create(Dialog);
    LblHeight.Left := 16;
    LblHeight.Top := 154;
    LblHeight.Caption := 'Total Elevation / Wall Height Y (m):';
    LblHeight.Parent := Dialog;

    SpinHeight := TFloatSpinEdit.Create(Dialog);
    SpinHeight.Left := 290;
    SpinHeight.Top := 150;
    SpinHeight.Width := 110;
    SpinHeight.MinValue := 0.5;
    SpinHeight.MaxValue := 500.0;
    SpinHeight.Increment := 0.5;
    SpinHeight.DecimalPlaces := 2;
    SpinHeight.Value := 3.0;
    SpinHeight.Parent := Dialog;

    LblDepth := TLabel.Create(Dialog);
    LblDepth.Left := 16;
    LblDepth.Top := 190;
    LblDepth.Caption := 'Total Run / Corridor Depth Z (m):';
    LblDepth.Parent := Dialog;

    SpinDepth := TFloatSpinEdit.Create(Dialog);
    SpinDepth.Left := 290;
    SpinDepth.Top := 186;
    SpinDepth.Width := 110;
    SpinDepth.MinValue := 1.0;
    SpinDepth.MaxValue := 500.0;
    SpinDepth.Increment := 0.5;
    SpinDepth.DecimalPlaces := 2;
    SpinDepth.Value := 6.0;
    SpinDepth.Parent := Dialog;

    CheckColliders := TCheckBox.Create(Dialog);
    CheckColliders.Left := 16;
    CheckColliders.Top := 228;
    CheckColliders.Caption := 'Attach Auto-Sized Static Box Colliders & RigidBodies to All Pieces';
    CheckColliders.Checked := true;
    CheckColliders.Parent := Dialog;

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
    BtnOk.Caption := 'Create Blockout Kit';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickBlockoutKit(
        ComboPreset.ItemIndex,
        SpinCount.Value,
        SpinWidth.Value,
        SpinHeight.Value,
        SpinDepth.Value,
        CheckColliders.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemBlockoutKitClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickBlockoutKit(0, 8, 4.0, 3.0, 6.0, true)
  else
    ShowQuickBlockoutKitDialog;
end;

procedure TDesignFrame.ApplyQuickSoundSetup(const SoundUrl: String;
  const StreamAudio, SpatialAudio, AutoPlayLoop: Boolean;
  const VolumeVal, PitchVal, RefDist, MaxDist: Single);
var
  EmitterTransform, TargetParent: TCastleTransform;
  SoundComp: TCastleSound;
  SoundSource: TCastleSoundSource;
  RawToken, BaseToken: String;
  Ch: Char;
begin
  if (FDesignRoot = nil) or (DesignOwner = nil) then Exit;

  EmitterTransform := CurrentTransform;
  if EmitterTransform = nil then
  begin
    if FDesignRoot is TCastleTransform then
      TargetParent := TCastleTransform(FDesignRoot)
    else if CurrentViewport <> nil then
      TargetParent := CurrentViewport.Items
    else
    begin
      ErrorBox('Select a 3D transform or viewport before creating a 3D Spatial Audio Emitter.');
      Exit;
    end;

    EmitterTransform := TCastleTransform.Create(DesignOwner);
    EmitterTransform.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'SoundEmitter');
    TargetParent.Add(EmitterTransform);
  end;

  RawToken := DeleteUriExt(ExtractUriName(Trim(SoundUrl)));
  BaseToken := '';
  for Ch in RawToken do
    if Ch in ['A'..'Z', 'a'..'z', '0'..'9'] then
      BaseToken := BaseToken + Ch;
  if BaseToken = '' then
    BaseToken := 'Ambient';

  SoundComp := TCastleSound.Create(DesignOwner);
  SoundComp.Name := ProposeComponentName(TCastleSound, DesignOwner, 'Sound' + BaseToken);
  SoundComp.Stream := StreamAudio;
  if Trim(SoundUrl) <> '' then
    SoundComp.Url := Trim(SoundUrl);
  SoundComp.Volume := Clamped(VolumeVal, 0.0, 4.0);
  SoundComp.Pitch := Clamped(PitchVal, 0.1, 4.0);
  SoundComp.ReferenceDistance := Max(0.1, RefDist);
  SoundComp.MaxDistance := Max(SoundComp.ReferenceDistance + 0.1, MaxDist);

  if FDesignRoot is TCastleComponent then
    TCastleComponent(FDesignRoot).AddNonVisualComponent(SoundComp)
  else
    EmitterTransform.AddNonVisualComponent(SoundComp);

  SoundSource := EmitterTransform.FindBehavior(TCastleSoundSource) as TCastleSoundSource;
  if SoundSource = nil then
  begin
    SoundSource := TCastleSoundSource.Create(DesignOwner);
    SoundSource.Name := ProposeComponentName(TCastleSoundSource, DesignOwner, 'SoundSource' + BaseToken);
    EmitterTransform.AddBehavior(SoundSource);
  end;

  SoundSource.Spatial := SpatialAudio;
  SoundSource.Volume := 1.0;
  SoundSource.Pitch := 1.0;
  SoundSource.Sound := SoundComp;
  SoundSource.SoundPlaying := AutoPlayLoop;

  UpdateDesign;
  SetSelectedComponent(SoundSource);
  ModifiedOutsideObjectInspector(
    Format('Setup 3D Sound Emitter (%s -> %s)', [EmitterTransform.Name, SoundComp.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickSoundSetupDialog;
var
  Dialog: TForm;
  LblUrl, LblVol, LblPitch, LblRefDist, LblMaxDist: TLabel;
  EditUrl: TEdit;
  SpinVol, SpinPitch, SpinRefDist, SpinMaxDist: TFloatSpinEdit;
  CheckSpatial, CheckLoop, CheckStream: TCheckBox;
  BottomPanel: TPanel;
  BtnBrowse, BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if (FDesignRoot = nil) or ((CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform))) then
  begin
    ErrorBox('Open a 3D viewport or transform design before configuring a 3D Sound Emitter.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Spatial Audio & Sound Emitter Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 470;
    Dialog.Height := 340;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Left := 16;
    LblUrl.Top := 16;
    LblUrl.Caption := 'Audio Clip URL (castle-data:/... .wav, .ogg, .mp3 - optional):';
    LblUrl.Parent := Dialog;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Left := 16;
    EditUrl.Top := 38;
    EditUrl.Width := 434;
    EditUrl.Text := '';
    EditUrl.Parent := Dialog;

    LblVol := TLabel.Create(Dialog);
    LblVol.Left := 16;
    LblVol.Top := 78;
    LblVol.Caption := 'Sound Volume (0.00 .. 2.00):';
    LblVol.Parent := Dialog;

    SpinVol := TFloatSpinEdit.Create(Dialog);
    SpinVol.Left := 320;
    SpinVol.Top := 74;
    SpinVol.Width := 110;
    SpinVol.MinValue := 0.00;
    SpinVol.MaxValue := 2.00;
    SpinVol.Increment := 0.10;
    SpinVol.DecimalPlaces := 2;
    SpinVol.Value := 1.00;
    SpinVol.Parent := Dialog;

    LblPitch := TLabel.Create(Dialog);
    LblPitch.Left := 16;
    LblPitch.Top := 112;
    LblPitch.Caption := 'Sound Pitch / Playback Speed (0.10 .. 4.00):';
    LblPitch.Parent := Dialog;

    SpinPitch := TFloatSpinEdit.Create(Dialog);
    SpinPitch.Left := 320;
    SpinPitch.Top := 108;
    SpinPitch.Width := 110;
    SpinPitch.MinValue := 0.10;
    SpinPitch.MaxValue := 4.00;
    SpinPitch.Increment := 0.05;
    SpinPitch.DecimalPlaces := 2;
    SpinPitch.Value := 1.00;
    SpinPitch.Parent := Dialog;

    LblRefDist := TLabel.Create(Dialog);
    LblRefDist.Left := 16;
    LblRefDist.Top := 146;
    LblRefDist.Caption := 'Spatial Reference Distance (Full Volume Radius):';
    LblRefDist.Parent := Dialog;

    SpinRefDist := TFloatSpinEdit.Create(Dialog);
    SpinRefDist.Left := 320;
    SpinRefDist.Top := 142;
    SpinRefDist.Width := 110;
    SpinRefDist.MinValue := 0.10;
    SpinRefDist.MaxValue := 1000.0;
    SpinRefDist.Increment := 1.0;
    SpinRefDist.DecimalPlaces := 1;
    SpinRefDist.Value := 2.0;
    SpinRefDist.Parent := Dialog;

    LblMaxDist := TLabel.Create(Dialog);
    LblMaxDist.Left := 16;
    LblMaxDist.Top := 180;
    LblMaxDist.Caption := 'Spatial Max Attenuation Distance:';
    LblMaxDist.Parent := Dialog;

    SpinMaxDist := TFloatSpinEdit.Create(Dialog);
    SpinMaxDist.Left := 320;
    SpinMaxDist.Top := 176;
    SpinMaxDist.Width := 110;
    SpinMaxDist.MinValue := 1.0;
    SpinMaxDist.MaxValue := 50000.0;
    SpinMaxDist.Increment := 10.0;
    SpinMaxDist.DecimalPlaces := 1;
    SpinMaxDist.Value := 50.0;
    SpinMaxDist.Parent := Dialog;

    CheckSpatial := TCheckBox.Create(Dialog);
    CheckSpatial.Left := 16;
    CheckSpatial.Top := 214;
    CheckSpatial.Caption := '3D Spatialized Audio (Attenuate & Pan by 3D Listener Distance)';
    CheckSpatial.Checked := true;
    CheckSpatial.Parent := Dialog;

    CheckLoop := TCheckBox.Create(Dialog);
    CheckLoop.Left := 16;
    CheckLoop.Top := 238;
    CheckLoop.Caption := 'Auto-Play Looping Sound (SoundPlaying := true)';
    CheckLoop.Checked := true;
    CheckLoop.Parent := Dialog;

    CheckStream := TCheckBox.Create(Dialog);
    CheckStream.Left := 16;
    CheckStream.Top := 262;
    CheckStream.Caption := 'Stream Audio From Disk (Recommended for Ambient Loops & Music)';
    CheckStream.Checked := false;
    CheckStream.Parent := Dialog;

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

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse Audio File...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Around := 6;
    BtnBrowse.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Create Sound & Source';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Sound File';
              OpenDlg.Filter := 'Audio Files (*.wav;*.ogg;*.mp3)|*.wav;*.ogg;*.mp3|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickSoundSetup(
              EditUrl.Text,
              CheckStream.Checked,
              CheckSpatial.Checked,
              CheckLoop.Checked,
              SpinVol.Value,
              SpinPitch.Value,
              SpinRefDist.Value,
              SpinMaxDist.Value);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickSoundSetupClick(Sender: TObject);
begin
  ShowQuickSoundSetupDialog;
end;

procedure TDesignFrame.ApplyQuickPhysicsJoint(const JointKind: Integer;
  const PinFirstStatic, ConnectedCollideFlag, BreakableFlag: Boolean;
  const ParamA, ParamB: Single);
var
  Transforms: TComponentList;
  I, CreatedJoints: Integer;
  T, NextT: TCastleTransform;
  Col: TCastleBoxCollider;
  Body: TCastleRigidBody;
  HingeJ: TCastleHingeJoint;
  BallJ: TCastleBallJoint;
  RopeJ: TCastleRopeJoint;
  DistJ: TCastleDistanceJoint;
  GrabJ: TCastleGrabJoint;
  TwoBodyJ: TCastleAbstractTwoBodiesJoint;
begin
  if DesignOwner = nil then Exit;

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

    if (JointKind <> 4) and (Transforms.Count < 2) then
    begin
      ErrorBox('Select at least 2 TCastleTransform objects in sequence to connect with a two-body physics joint (Hinge, Ball, Rope, or Distance).');
      Exit;
    end;
    if Transforms.Count < 1 then
    begin
      ErrorBox('Select at least 1 TCastleTransform object to attach a Grab Joint.');
      Exit;
    end;

    // Ensure every participating transform has a collider and a rigid body
    for I := 0 to Transforms.Count - 1 do
    begin
      T := TCastleTransform(Transforms[I]);
      if T.FindBehavior(TCastleCollider) = nil then
      begin
        Col := TCastleBoxCollider.Create(DesignOwner);
        Col.Name := ProposeComponentName(TCastleBoxCollider, DesignOwner, T.Name + 'Collider');
        Col.AutoSize := true;
        T.AddBehavior(Col);
      end;

      Body := T.FindBehavior(TCastleRigidBody) as TCastleRigidBody;
      if Body = nil then
      begin
        Body := TCastleRigidBody.Create(DesignOwner);
        Body.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, T.Name + 'Body');
        T.AddBehavior(Body);
      end;

      if (JointKind <> 4) and (Transforms.Count >= 2) and PinFirstStatic then
      begin
        Body.Dynamic := (I > 0);
        Body.Gravity := (I > 0);
      end else
      begin
        Body.Dynamic := true;
        Body.Gravity := true;
      end;
    end;

    CreatedJoints := 0;
    if JointKind = 4 then
    begin
      // TCastleGrabJoint on each selected transform
      for I := 0 to Transforms.Count - 1 do
      begin
        T := TCastleTransform(Transforms[I]);
        GrabJ := TCastleGrabJoint.Create(DesignOwner);
        GrabJ.Name := ProposeComponentName(TCastleGrabJoint, DesignOwner, T.Name + 'GrabJoint');
        GrabJ.TargetWorld := T.WorldTranslation;
        GrabJ.FrequencyHz := Max(0.1, ParamA);
        GrabJ.DampingRatio := Clamped(ParamB, 0.0, 10.0);
        GrabJ.Breakable := BreakableFlag;
        T.AddBehavior(GrabJ);
        Inc(CreatedJoints);
      end;
    end else
    begin
      // Chain T[I] -> T[I + 1]
      for I := 0 to Transforms.Count - 2 do
      begin
        T := TCastleTransform(Transforms[I]);
        NextT := TCastleTransform(Transforms[I + 1]);
        TwoBodyJ := nil;

        case JointKind of
          0: begin
               HingeJ := TCastleHingeJoint.Create(DesignOwner);
               HingeJ.Name := ProposeComponentName(TCastleHingeJoint, DesignOwner, T.Name + 'HingeJoint');
               HingeJ.Axis := Vector3(0, 1, 0);
               if ParamA > 0.0 then
               begin
                 HingeJ.AngleLimits := true;
                 HingeJ.MinAngle := -DegToRad(Min(179.0, ParamA));
                 HingeJ.MaxAngle := DegToRad(Min(179.0, ParamA));
               end;
               TwoBodyJ := HingeJ;
             end;
          1: begin
               BallJ := TCastleBallJoint.Create(DesignOwner);
               BallJ.Name := ProposeComponentName(TCastleBallJoint, DesignOwner, T.Name + 'BallJoint');
               TwoBodyJ := BallJ;
             end;
          2: begin
               RopeJ := TCastleRopeJoint.Create(DesignOwner);
               RopeJ.Name := ProposeComponentName(TCastleRopeJoint, DesignOwner, T.Name + 'RopeJoint');
               if ParamA > 0.0 then
                 RopeJ.Distance := ParamA
               else
                 RopeJ.Distance := Max(0.25, PointsDistance(T.WorldTranslation, NextT.WorldTranslation) * 1.05);
               TwoBodyJ := RopeJ;
             end;
          3: begin
               DistJ := TCastleDistanceJoint.Create(DesignOwner);
               DistJ.Name := ProposeComponentName(TCastleDistanceJoint, DesignOwner, T.Name + 'DistanceJoint');
               DistJ.FrequencyHz := Max(0.1, ParamA);
               DistJ.DampingRatio := Clamped(ParamB, 0.0, 10.0);
               TwoBodyJ := DistJ;
             end;
        end;

        if TwoBodyJ <> nil then
        begin
          T.AddBehavior(TwoBodyJ);
          TwoBodyJ.Connected := NextT;
          TwoBodyJ.ConnectedCollide := ConnectedCollideFlag;
          TwoBodyJ.Breakable := BreakableFlag;
          if BreakableFlag and (ParamB > 0.0) then
          begin
            TwoBodyJ.BreakThresholdForce := ParamB;
            TwoBodyJ.BreakThresholdTorque := ParamB;
          end;
          Inc(CreatedJoints);
        end;
      end;
    end;

    ShowColliders := true;
    UpdateColliders;
    ShowAllJointsTools;
    UpdateDesign;
    SetSelected(Transforms);
    ModifiedOutsideObjectInspector(
      Format('Connect %d Physics Joint(s) Across %d Transform(s)', [CreatedJoints, Transforms.Count]),
      ucHigh);
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ShowQuickPhysicsJointDialog;
var
  Dialog: TForm;
  LblJoint, LblParamA, LblParamB: TLabel;
  ComboJoint: TComboBox;
  SpinParamA, SpinParamB: TFloatSpinEdit;
  CheckPinFirst, CheckCollide, CheckBreakable: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select 2 or more 3D transforms (or 1+ for Grab Joint) to connect with physics joints.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Physics Joint & Chain Connector';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 470;
    Dialog.Height := 310;

    LblJoint := TLabel.Create(Dialog);
    LblJoint.Left := 16;
    LblJoint.Top := 16;
    LblJoint.Caption := 'Physics Constraint / Joint Type (Chains Selected T[0]->T[1]->...):';
    LblJoint.Parent := Dialog;

    ComboJoint := TComboBox.Create(Dialog);
    ComboJoint.Left := 16;
    ComboJoint.Top := 38;
    ComboJoint.Width := 434;
    ComboJoint.Style := csDropDownList;
    ComboJoint.Items.Add('Hinge Joint (TCastleHingeJoint - Door / Pendulum / Axle)');
    ComboJoint.Items.Add('Ball & Socket Joint (TCastleBallJoint - Chain Link / Ragdoll)');
    ComboJoint.Items.Add('Rope Constraint (TCastleRopeJoint - Max Distance Tether)');
    ComboJoint.Items.Add('Spring / Distance Joint (TCastleDistanceJoint - Elastic Suspension)');
    ComboJoint.Items.Add('World Grab / Spring Joint (TCastleGrabJoint - Hold in World Space)');
    ComboJoint.ItemIndex := 1;
    ComboJoint.Parent := Dialog;

    LblParamA := TLabel.Create(Dialog);
    LblParamA.Left := 16;
    LblParamA.Top := 82;
    LblParamA.Caption := 'Angle Limit Deg / Rope Dist / Spring Frequency Hz (0 = Auto):';
    LblParamA.Parent := Dialog;

    SpinParamA := TFloatSpinEdit.Create(Dialog);
    SpinParamA.Left := 340;
    SpinParamA.Top := 78;
    SpinParamA.Width := 110;
    SpinParamA.MinValue := 0.0;
    SpinParamA.MaxValue := 1000.0;
    SpinParamA.Increment := 1.0;
    SpinParamA.DecimalPlaces := 2;
    SpinParamA.Value := 0.0;
    SpinParamA.Parent := Dialog;

    LblParamB := TLabel.Create(Dialog);
    LblParamB.Left := 16;
    LblParamB.Top := 118;
    LblParamB.Caption := 'Spring Damping Ratio / Break Threshold Force:';
    LblParamB.Parent := Dialog;

    SpinParamB := TFloatSpinEdit.Create(Dialog);
    SpinParamB.Left := 340;
    SpinParamB.Top := 114;
    SpinParamB.Width := 110;
    SpinParamB.MinValue := 0.0;
    SpinParamB.MaxValue := 100000.0;
    SpinParamB.Increment := 0.5;
    SpinParamB.DecimalPlaces := 2;
    SpinParamB.Value := 0.70;
    SpinParamB.Parent := Dialog;

    CheckPinFirst := TCheckBox.Create(Dialog);
    CheckPinFirst.Left := 16;
    CheckPinFirst.Top := 156;
    CheckPinFirst.Caption := 'Pin First Selected Transform as Static Anchor (Dynamic := false)';
    CheckPinFirst.Checked := true;
    CheckPinFirst.Parent := Dialog;

    CheckCollide := TCheckBox.Create(Dialog);
    CheckCollide.Left := 16;
    CheckCollide.Top := 182;
    CheckCollide.Caption := 'Connected Bodies Collide With Each Other (ConnectedCollide)';
    CheckCollide.Checked := false;
    CheckCollide.Parent := Dialog;

    CheckBreakable := TCheckBox.Create(Dialog);
    CheckBreakable.Left := 16;
    CheckBreakable.Top := 208;
    CheckBreakable.Caption := 'Breakable Joint Under High Force / Torque';
    CheckBreakable.Checked := false;
    CheckBreakable.Parent := Dialog;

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
    BtnOk.Caption := 'Connect Physics Joint(s)';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickPhysicsJoint(
        ComboJoint.ItemIndex,
        CheckPinFirst.Checked,
        CheckCollide.Checked,
        CheckBreakable.Checked,
        SpinParamA.Value,
        SpinParamB.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickPhysicsJointClick(Sender: TObject);
begin
  ShowQuickPhysicsJointDialog;
end;

procedure TDesignFrame.ApplyRenderingOptimization(const CastShadowsFlag, ReceiveShadowsFlag,
  ShapeCullingFlag, SceneCullingFlag, ManifoldFlag: Boolean;
  const TransformOptIndex: Integer; const DistCulling: Single;
  const EntireDesign: Boolean);
var
  ModifiedTransforms, ModifiedScenes: Integer;

  procedure OptimizeNode(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    Sc: TCastleScene;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;

    if (C is TCastleTransform) and (not IsComponentLocked(C)) and (C <> FDesignRoot) then
    begin
      T := TCastleTransform(C);
      T.CastShadows := CastShadowsFlag;
      Inc(ModifiedTransforms);

      if T is TCastleScene then
      begin
        Sc := TCastleScene(T);
        Sc.ReceiveShadowVolumes := ReceiveShadowsFlag;
        Sc.ShapeFrustumCulling := ShapeCullingFlag;
        Sc.SceneFrustumCulling := SceneCullingFlag;
        Sc.RenderOptions.WholeSceneManifold := ManifoldFlag;
        Sc.DistanceCulling := Max(0.0, DistCulling);
        case TransformOptIndex of
          1: Sc.TransformOptimization := toStatic;
          2: Sc.TransformOptimization := toDynamic;
          else Sc.TransformOptimization := toAutomatic;
        end;
        Inc(ModifiedScenes);
      end;
    end;

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        OptimizeNode(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        OptimizeNode(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        OptimizeNode(UI.Controls[ChildIdx]);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
begin
  if FDesignRoot = nil then Exit;

  ModifiedTransforms := 0;
  ModifiedScenes := 0;
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (not EntireDesign) and (SelectedList <> nil) and (SelectedList.Count > 0) and
       (not ((SelectedList.Count = 1) and (SelectedList[0] = FDesignRoot))) then
    begin
      for I := 0 to SelectedList.Count - 1 do
        OptimizeNode(SelectedList[I]);
    end else
      OptimizeNode(FDesignRoot);

    if ModifiedTransforms > 0 then
    begin
      UpdateDesign;
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        SetSelected(SelectedList);
      ModifiedOutsideObjectInspector(
        Format('Optimize Rendering on %d Transform(s) (%d Scene(s))',
          [ModifiedTransforms, ModifiedScenes]),
        ucHigh);
    end else
      InfoBox('No 3D transforms or scenes found in the target scope to optimize.');
  finally
    FreeAndNil(SelectedList);
  end;
end;

procedure TDesignFrame.ShowRenderingOptimizerDialog;
var
  Dialog: TForm;
  LblOpt, LblDist: TLabel;
  ComboOpt: TComboBox;
  SpinDist: TFloatSpinEdit;
  CheckCastShadows, CheckReceiveShadows, CheckShapeCull, CheckSceneCull,
    CheckManifold, CheckEntireDesign: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Scene Shadow, Culling & Rendering Optimizer';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 480;
    Dialog.Height := 340;

    LblOpt := TLabel.Create(Dialog);
    LblOpt.Left := 16;
    LblOpt.Top := 16;
    LblOpt.Caption := 'Scene Transform Shader Optimization (TCastleScene.TransformOptimization):';
    LblOpt.Parent := Dialog;

    ComboOpt := TComboBox.Create(Dialog);
    ComboOpt.Left := 16;
    ComboOpt.Top := 38;
    ComboOpt.Width := 444;
    ComboOpt.Style := csDropDownList;
    ComboOpt.Items.Add('Automatic Detection (toAutomatic - Recommended Default)');
    ComboOpt.Items.Add('Static Level / Environment Geometry (toStatic - Faster Light Shaders)');
    ComboOpt.Items.Add('Dynamic Moving Actor / Prop (toDynamic - Avoid Shader Rebuilds)');
    ComboOpt.ItemIndex := 0;
    ComboOpt.Parent := Dialog;

    LblDist := TLabel.Create(Dialog);
    LblDist.Left := 16;
    LblDist.Top := 82;
    LblDist.Caption := 'Distance Culling Far Threshold (0 = Disabled / Infinite):';
    LblDist.Parent := Dialog;

    SpinDist := TFloatSpinEdit.Create(Dialog);
    SpinDist.Left := 340;
    SpinDist.Top := 78;
    SpinDist.Width := 110;
    SpinDist.MinValue := 0.0;
    SpinDist.MaxValue := 50000.0;
    SpinDist.Increment := 10.0;
    SpinDist.DecimalPlaces := 1;
    SpinDist.Value := 0.0;
    SpinDist.Parent := Dialog;

    CheckCastShadows := TCheckBox.Create(Dialog);
    CheckCastShadows.Left := 16;
    CheckCastShadows.Top := 118;
    CheckCastShadows.Caption := 'Cast Shadows (TCastleTransform.CastShadows)';
    CheckCastShadows.Checked := true;
    CheckCastShadows.Parent := Dialog;

    CheckReceiveShadows := TCheckBox.Create(Dialog);
    CheckReceiveShadows.Left := 16;
    CheckReceiveShadows.Top := 142;
    CheckReceiveShadows.Caption := 'Receive Shadow Volumes (TCastleScene.ReceiveShadowVolumes)';
    CheckReceiveShadows.Checked := true;
    CheckReceiveShadows.Parent := Dialog;

    CheckShapeCull := TCheckBox.Create(Dialog);
    CheckShapeCull.Left := 16;
    CheckShapeCull.Top := 166;
    CheckShapeCull.Caption := 'Per-Shape Frustum Culling (TCastleScene.ShapeFrustumCulling)';
    CheckShapeCull.Checked := true;
    CheckShapeCull.Parent := Dialog;

    CheckSceneCull := TCheckBox.Create(Dialog);
    CheckSceneCull.Left := 16;
    CheckSceneCull.Top := 190;
    CheckSceneCull.Caption := 'Whole-Scene Frustum Culling (TCastleScene.SceneFrustumCulling)';
    CheckSceneCull.Checked := true;
    CheckSceneCull.Parent := Dialog;

    CheckManifold := TCheckBox.Create(Dialog);
    CheckManifold.Left := 16;
    CheckManifold.Top := 214;
    CheckManifold.Caption := 'Force WholeSceneManifold for Shadow Volumes (RenderOptions.WholeSceneManifold)';
    CheckManifold.Checked := false;
    CheckManifold.Parent := Dialog;

    CheckEntireDesign := TCheckBox.Create(Dialog);
    CheckEntireDesign.Left := 16;
    CheckEntireDesign.Top := 242;
    CheckEntireDesign.Caption := 'Apply to Entire Design Hierarchy (Uncheck for Selected Subtree Only)';
    CheckEntireDesign.Checked := (ControlsTree.SelectionCount <= 1);
    CheckEntireDesign.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Rendering Optimization';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyRenderingOptimization(
        CheckCastShadows.Checked,
        CheckReceiveShadows.Checked,
        CheckShapeCull.Checked,
        CheckSceneCull.Checked,
        CheckManifold.Checked,
        ComboOpt.ItemIndex,
        SpinDist.Value,
        CheckEntireDesign.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemRenderingOptimizerClick(Sender: TObject);
begin
  ShowRenderingOptimizerDialog;
end;

procedure TDesignFrame.ShowBookmarksAndSelectionSetsDialog;
var
  Dialog: TForm;
  ListEntries: TListBox;
  BottomPanel: TPanel;
  BtnRecall, BtnAddSelect, BtnSaveSlot, BtnClearSlot, BtnClose: TButton;

  procedure PopulateEntries;
  var
    Slot, TagIdx, I, ValidCount: Integer;
    PreviewNames: String;
    C: TComponent;
  begin
    ListEntries.Items.BeginUpdate;
    try
      ListEntries.Items.Clear;
      // 0..9: Selection Sets 0..9
      for Slot := 0 to 9 do
      begin
        ValidCount := 0;
        PreviewNames := '';
        if FSelectionSets[Slot] <> nil then
          for I := 0 to FSelectionSets[Slot].Count - 1 do
          begin
            C := DesignOwner.FindComponent(FSelectionSets[Slot][I]);
            if (C <> nil) and Selectable(C) then
            begin
              Inc(ValidCount);
              if PreviewNames <> '' then
                PreviewNames := PreviewNames + ', ';
              if Length(PreviewNames) < 48 then
                PreviewNames := PreviewNames + C.Name;
            end;
          end;
        if ValidCount > 0 then
          ListEntries.Items.AddObject(
            Format('[Selection Set #%d]  %d component(s): %s', [Slot, ValidCount, PreviewNames]),
            TObject(PtrInt(Slot)))
        else
          ListEntries.Items.AddObject(
            Format('[Selection Set #%d]  (empty - Ctrl+Alt+%d to save)', [Slot, Slot]),
            TObject(PtrInt(Slot)));
      end;

      // 10..19: Camera Bookmarks 0..9
      for Slot := 0 to 9 do
      begin
        if FCameraBookmarks[Slot].Valid then
          ListEntries.Items.AddObject(
            Format('[Camera Bookmark #%d]  Pos (%.1f, %.1f, %.1f)  Dir (%.2f, %.2f, %.2f)',
              [Slot,
               FCameraBookmarks[Slot].Pos.X, FCameraBookmarks[Slot].Pos.Y, FCameraBookmarks[Slot].Pos.Z,
               FCameraBookmarks[Slot].Dir.X, FCameraBookmarks[Slot].Dir.Y, FCameraBookmarks[Slot].Dir.Z]),
            TObject(PtrInt(10 + Slot)))
        else
          ListEntries.Items.AddObject(
            Format('[Camera Bookmark #%d]  (empty - Ctrl+%d to save view)', [Slot, Slot]),
            TObject(PtrInt(10 + Slot)));
      end;

      // 20: Favorites
      ValidCount := 0;
      if FFavoriteComponents <> nil then
        ValidCount := FFavoriteComponents.Count;
      ListEntries.Items.AddObject(
        Format('[★ Favorite Components]  %d bookmarked component(s)', [ValidCount]),
        TObject(PtrInt(20)));

      // 21..25: Color Tags 1..5
      for TagIdx := 1 to 5 do
      begin
        ValidCount := 0;
        if FComponentColorTags[TagIdx] <> nil then
          ValidCount := FComponentColorTags[TagIdx].Count;
        case TagIdx of
          1: PreviewNames := 'Red';
          2: PreviewNames := 'Gold';
          3: PreviewNames := 'Green';
          4: PreviewNames := 'Blue';
          else PreviewNames := 'Purple';
        end;
        ListEntries.Items.AddObject(
          Format('[Color Tag #%d: %s]  %d tagged component(s)',
            [TagIdx, PreviewNames, ValidCount]),
          TObject(PtrInt(20 + TagIdx)));
      end;

      // 26: Annotated [#Note] components
      ValidCount := 0;
      if FComponentNotes <> nil then
        ValidCount := FComponentNotes.Count;
      ListEntries.Items.AddObject(
        Format('[# Annotated Components]  %d component(s) with notes', [ValidCount]),
        TObject(PtrInt(26)));
    finally
      ListEntries.Items.EndUpdate;
    end;
    if ListEntries.Items.Count > 0 then
      ListEntries.ItemIndex := 0;
  end;

  procedure SelectTagOrNoteGroup(const Code: Integer; const Additive: Boolean);
  var
    List, CurSel: TComponentList;
    CurCount, I, TagIdx: Integer;
    C: TComponent;
  begin
    List := TComponentList.Create(false);
    try
      if Additive then
      begin
        GetSelected(CurSel, CurCount, false);
        try
          if CurSel <> nil then
            for I := 0 to CurSel.Count - 1 do
              if List.IndexOf(CurSel[I]) = -1 then
                List.Add(CurSel[I]);
        finally
          FreeAndNil(CurSel);
        end;
      end;

      if Code = 20 then
      begin
        if FFavoriteComponents <> nil then
          for I := 0 to FFavoriteComponents.Count - 1 do
            if Selectable(FFavoriteComponents[I]) and (List.IndexOf(FFavoriteComponents[I]) = -1) then
              List.Add(FFavoriteComponents[I]);
      end else
      if (Code >= 21) and (Code <= 25) then
      begin
        TagIdx := Code - 20;
        if FComponentColorTags[TagIdx] <> nil then
          for I := 0 to FComponentColorTags[TagIdx].Count - 1 do
            if Selectable(FComponentColorTags[TagIdx][I]) and (List.IndexOf(FComponentColorTags[TagIdx][I]) = -1) then
              List.Add(FComponentColorTags[TagIdx][I]);
      end else
      if (Code = 26) and (FComponentNotes <> nil) and (DesignOwner <> nil) then
      begin
        for I := 0 to FComponentNotes.Count - 1 do
        begin
          C := DesignOwner.FindComponent(FComponentNotes.Names[I]);
          if (C <> nil) and Selectable(C) and (List.IndexOf(C) = -1) then
            List.Add(C);
        end;
      end;

      if List.Count > 0 then
        SetSelected(List)
      else
        InfoBox('No matching components in the chosen group.');
    finally
      FreeAndNil(List);
    end;
  end;

var
  ModalRes, EntryCode: Integer;
begin
  if (FDesignRoot = nil) or (DesignOwner = nil) then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Bookmarks, Selection Sets & Tagged Groups Manager';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 680;
    Dialog.Height := 480;

    ListEntries := TListBox.Create(Dialog);
    ListEntries.Align := alClient;
    ListEntries.BorderSpacing.Around := 8;
    ListEntries.Font.Name := 'Monospace';
    ListEntries.Parent := Dialog;

    PopulateEntries;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnClearSlot := TButton.Create(Dialog);
    BtnClearSlot.Caption := 'Clear Highlighted Slot';
    BtnClearSlot.ModalResult := mrAbort;
    BtnClearSlot.AutoSize := true;
    BtnClearSlot.Align := alRight;
    BtnClearSlot.BorderSpacing.Around := 6;
    BtnClearSlot.Parent := BottomPanel;

    BtnSaveSlot := TButton.Create(Dialog);
    BtnSaveSlot.Caption := 'Save Current to Slot';
    BtnSaveSlot.ModalResult := mrRetry;
    BtnSaveSlot.AutoSize := true;
    BtnSaveSlot.Align := alRight;
    BtnSaveSlot.BorderSpacing.Around := 6;
    BtnSaveSlot.Parent := BottomPanel;

    BtnAddSelect := TButton.Create(Dialog);
    BtnAddSelect.Caption := 'Add Slot to Selection';
    BtnAddSelect.ModalResult := mrYes;
    BtnAddSelect.AutoSize := true;
    BtnAddSelect.Align := alRight;
    BtnAddSelect.BorderSpacing.Around := 6;
    BtnAddSelect.Parent := BottomPanel;

    BtnRecall := TButton.Create(Dialog);
    BtnRecall.Caption := 'Recall / Jump to Slot';
    BtnRecall.Default := true;
    BtnRecall.ModalResult := mrOk;
    BtnRecall.AutoSize := true;
    BtnRecall.Align := alRight;
    BtnRecall.BorderSpacing.Around := 6;
    BtnRecall.Parent := BottomPanel;

    while true do
    begin
      ModalRes := Dialog.ShowModal;
      if (ModalRes = mrCancel) or (ListEntries.ItemIndex < 0) then
        Break;

      EntryCode := PtrInt(ListEntries.Items.Objects[ListEntries.ItemIndex]);
      case ModalRes of
        mrOk:
          begin
            if (EntryCode >= 0) and (EntryCode <= 9) then
              RecallSelectionSet(EntryCode, false)
            else if (EntryCode >= 10) and (EntryCode <= 19) then
              RecallCameraBookmark(EntryCode - 10)
            else
              SelectTagOrNoteGroup(EntryCode, false);
            Break;
          end;
        mrYes:
          begin
            if (EntryCode >= 0) and (EntryCode <= 9) then
              RecallSelectionSet(EntryCode, true)
            else if (EntryCode >= 10) and (EntryCode <= 19) then
              RecallCameraBookmark(EntryCode - 10)
            else
              SelectTagOrNoteGroup(EntryCode, true);
            Break;
          end;
        mrRetry:
          begin
            if (EntryCode >= 0) and (EntryCode <= 9) then
              SaveSelectionSet(EntryCode)
            else if (EntryCode >= 10) and (EntryCode <= 19) then
              SaveCameraBookmark(EntryCode - 10);
            PopulateEntries;
            ListEntries.ItemIndex := EntryCode;
          end;
        mrAbort:
          begin
            if (EntryCode >= 0) and (EntryCode <= 9) and (FSelectionSets[EntryCode] <> nil) then
              FSelectionSets[EntryCode].Clear
            else if (EntryCode >= 10) and (EntryCode <= 19) then
              FCameraBookmarks[EntryCode - 10].Valid := false;
            PopulateEntries;
            ListEntries.ItemIndex := EntryCode;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemBookmarksManagerClick(Sender: TObject);
begin
  ShowBookmarksAndSelectionSetsDialog;
end;

procedure TDesignFrame.ApplyGameplayMarkersRig(const MarkerPreset, WaypointCount: Integer;
  const VolumeWidth, VolumeHeight, VolumeDepth: Single;
  const VisibleAtRuntime: Boolean);
var
  TargetParent, SpawnedRoot, WpNode: TCastleTransform;
  FocusCenter: TVector3;
  BBox: TBox3D;
  EffW, EffH, EffD, AngleRad: Single;
  ActualCount, I: Integer;
  BoxVol: TCastleBox;
  SphereVol: TCastleSphere;
  PadCyl: TCastleCylinder;
  ArrowCone: TCastleCone;
  BoxCol: TCastleBoxCollider;
  SphereCol: TCastleSphereCollider;
  Body: TCastleRigidBody;
begin
  if DesignOwner = nil then Exit;
  if FDesignRoot is TCastleTransform then
    TargetParent := TCastleTransform(FDesignRoot)
  else if CurrentViewport <> nil then
    TargetParent := CurrentViewport.Items
  else
  begin
    ErrorBox('Select a 3D viewport or transform design before spawning gameplay volumes or markers.');
    Exit;
  end;

  FocusCenter := TVector3.Zero;
  if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    FocusCenter := TransformManipulate.SelectionWorkingCenter
  else if CurrentTransform <> nil then
  begin
    BBox := CurrentTransform.WorldBoundingBox;
    if not BBox.IsEmpty then
      FocusCenter := Vector3(BBox.Center.X, BBox.Data[0].Y, BBox.Center.Z)
    else
      FocusCenter := CurrentTransform.WorldTranslation;
  end;

  EffW := Max(0.5, VolumeWidth);
  EffH := Max(0.5, VolumeHeight);
  EffD := Max(0.5, VolumeDepth);
  ActualCount := Clamped(WaypointCount, 2, 64);
  SpawnedRoot := nil;

  case MarkerPreset of
    0, 1:
      begin // 0: Trigger Volume Box, 1: Hazard / Kill Zone Volume
        BoxVol := TCastleBox.Create(DesignOwner);
        if MarkerPreset = 0 then
        begin
          BoxVol.Name := ProposeComponentName(TCastleBox, DesignOwner, 'TriggerVolume');
          BoxVol.Color := Vector4(0.15, 0.90, 0.45, 0.28);
        end else
        begin
          BoxVol.Name := ProposeComponentName(TCastleBox, DesignOwner, 'HazardZoneVolume');
          BoxVol.Color := Vector4(0.95, 0.20, 0.20, 0.28);
        end;
        BoxVol.Translation := FocusCenter + Vector3(0, EffH * 0.5, 0);
        BoxVol.Size := Vector3(EffW, EffH, EffD);
        BoxVol.Material := pmUnlit;
        BoxVol.CastShadows := false;
        BoxVol.Visible := VisibleAtRuntime;
        TargetParent.Add(BoxVol);

        BoxCol := TCastleBoxCollider.Create(DesignOwner);
        BoxCol.Name := ProposeComponentName(TCastleBoxCollider, DesignOwner, BoxVol.Name + 'Collider');
        BoxCol.AutoSize := true;
        BoxVol.AddBehavior(BoxCol);

        Body := TCastleRigidBody.Create(DesignOwner);
        Body.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, BoxVol.Name + 'SensorBody');
        Body.Dynamic := false;
        Body.Animated := false;
        Body.Gravity := false;
        Body.Trigger := true;
        BoxVol.AddBehavior(Body);

        SpawnedRoot := BoxVol;
      end;
    2:
      begin // Player Start / Spawn Point Rig
        SpawnedRoot := TCastleTransform.Create(DesignOwner);
        SpawnedRoot.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'PlayerSpawnPoint');
        SpawnedRoot.Translation := FocusCenter;
        SpawnedRoot.MiddleHeight := Max(0.9, EffH * 0.5);
        TargetParent.Add(SpawnedRoot);

        PadCyl := TCastleCylinder.Create(DesignOwner);
        PadCyl.Name := ProposeComponentName(TCastleCylinder, DesignOwner, 'SpawnBasePad');
        PadCyl.Radius := EffW * 0.35;
        PadCyl.Height := 0.12;
        PadCyl.Translation := Vector3(0, 0.06, 0);
        PadCyl.Color := Vector4(0.20, 0.72, 1.00, 0.85);
        PadCyl.Material := pmUnlit;
        PadCyl.CastShadows := false;
        PadCyl.Collides := false;
        PadCyl.Visible := VisibleAtRuntime;
        SpawnedRoot.Add(PadCyl);

        ArrowCone := TCastleCone.Create(DesignOwner);
        ArrowCone.Name := ProposeComponentName(TCastleCone, DesignOwner, 'SpawnForwardArrow');
        ArrowCone.BottomRadius := 0.22;
        ArrowCone.Height := 0.75;
        ArrowCone.Translation := Vector3(0, 0.90, -0.45);
        ArrowCone.Rotation := Vector4(1, 0, 0, -Pi * 0.5);
        ArrowCone.Color := Vector4(1.00, 0.85, 0.20, 0.90);
        ArrowCone.Material := pmUnlit;
        ArrowCone.CastShadows := false;
        ArrowCone.Collides := false;
        ArrowCone.Visible := VisibleAtRuntime;
        SpawnedRoot.Add(ArrowCone);
      end;
    3:
      begin // AI Patrol / Waypoint Route
        SpawnedRoot := TCastleTransform.Create(DesignOwner);
        SpawnedRoot.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'PatrolWaypointRoute');
        SpawnedRoot.Translation := FocusCenter;
        TargetParent.Add(SpawnedRoot);

        for I := 0 to ActualCount - 1 do
        begin
          AngleRad := (2.0 * Pi * I) / ActualCount;
          SphereVol := TCastleSphere.Create(DesignOwner);
          SphereVol.Name := ProposeComponentName(TCastleSphere, DesignOwner, Format('Waypoint%.2d', [I + 1]));
          SphereVol.Radius := 0.30;
          SphereVol.Translation := Vector3(Sin(AngleRad) * EffW, 0.30, Cos(AngleRad) * EffD);
          SphereVol.Color := Vector4(1.00, 0.72, 0.15, 0.85);
          SphereVol.Material := pmUnlit;
          SphereVol.CastShadows := false;
          SphereVol.Collides := false;
          SphereVol.Visible := VisibleAtRuntime;
          WpNode := SphereVol;
          SpawnedRoot.Add(WpNode);
        end;
      end;
    4:
      begin // Collectible / Pickup Sensor Sphere
        SphereVol := TCastleSphere.Create(DesignOwner);
        SphereVol.Name := ProposeComponentName(TCastleSphere, DesignOwner, 'PickupTriggerSphere');
        SphereVol.Radius := EffW * 0.5;
        SphereVol.Translation := FocusCenter + Vector3(0, EffW * 0.5, 0);
        SphereVol.Color := Vector4(1.00, 0.84, 0.18, 0.75);
        SphereVol.Material := pmUnlit;
        SphereVol.CastShadows := false;
        SphereVol.Visible := VisibleAtRuntime;
        TargetParent.Add(SphereVol);

        SphereCol := TCastleSphereCollider.Create(DesignOwner);
        SphereCol.Name := ProposeComponentName(TCastleSphereCollider, DesignOwner, SphereVol.Name + 'Collider');
        SphereCol.AutoSize := true;
        SphereVol.AddBehavior(SphereCol);

        Body := TCastleRigidBody.Create(DesignOwner);
        Body.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, SphereVol.Name + 'SensorBody');
        Body.Dynamic := false;
        Body.Animated := false;
        Body.Gravity := false;
        Body.Trigger := true;
        SphereVol.AddBehavior(Body);

        SpawnedRoot := SphereVol;
      end;
  end;

  if SpawnedRoot <> nil then
  begin
    ShowColliders := true;
    UpdateColliders;
    UpdateDesign;
    SetSelectedComponent(SpawnedRoot);
    ModifiedOutsideObjectInspector(
      Format('Create Gameplay Marker / Trigger Rig (%s)', [SpawnedRoot.Name]),
      ucHigh);
  end;
end;

procedure TDesignFrame.ShowGameplayMarkersRigDialog;
var
  Dialog: TForm;
  LblPreset, LblCount, LblW, LblH, LblD: TLabel;
  ComboPreset: TComboBox;
  SpinCount: TSpinEdit;
  SpinW, SpinH, SpinD: TFloatSpinEdit;
  CheckVisible: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a 3D viewport or transform design before spawning gameplay volumes or markers.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Trigger Volume, Waypoint Route & Spawn Point Rig';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 470;
    Dialog.Height := 340;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Gameplay Volume / Level Marker Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 434;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Trigger Volume Box (TCastleBox + BoxCollider + Trigger RigidBody)');
    ComboPreset.Items.Add('Hazard / Kill Zone Volume (Crimson Sensor Box + Trigger RigidBody)');
    ComboPreset.Items.Add('Player Start / Spawn Point Rig (Pad + Forward Direction Cone)');
    ComboPreset.Items.Add('AI Patrol / Waypoint Route (Group of Numbered Waypoint01..N Nodes)');
    ComboPreset.Items.Add('Collectible / Pickup Sensor Sphere (SphereCollider + Trigger Body)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Left := 16;
    LblCount.Top := 82;
    LblCount.Caption := 'Waypoint Count (for Patrol Route preset, 2..64):';
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.Left := 320;
    SpinCount.Top := 78;
    SpinCount.Width := 110;
    SpinCount.MinValue := 2;
    SpinCount.MaxValue := 64;
    SpinCount.Value := 6;
    SpinCount.Parent := Dialog;

    LblW := TLabel.Create(Dialog);
    LblW.Left := 16;
    LblW.Top := 118;
    LblW.Caption := 'Volume Width X / Route Radius X (m):';
    LblW.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.Left := 320;
    SpinW.Top := 114;
    SpinW.Width := 110;
    SpinW.MinValue := 0.5;
    SpinW.MaxValue := 500.0;
    SpinW.Increment := 0.5;
    SpinW.DecimalPlaces := 2;
    SpinW.Value := 4.0;
    SpinW.Parent := Dialog;

    LblH := TLabel.Create(Dialog);
    LblH.Left := 16;
    LblH.Top := 154;
    LblH.Caption := 'Volume Height Y / Spawn Eye Height (m):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.Left := 320;
    SpinH.Top := 150;
    SpinH.Width := 110;
    SpinH.MinValue := 0.5;
    SpinH.MaxValue := 500.0;
    SpinH.Increment := 0.5;
    SpinH.DecimalPlaces := 2;
    SpinH.Value := 2.5;
    SpinH.Parent := Dialog;

    LblD := TLabel.Create(Dialog);
    LblD.Left := 16;
    LblD.Top := 190;
    LblD.Caption := 'Volume Depth Z / Route Radius Z (m):';
    LblD.Parent := Dialog;

    SpinD := TFloatSpinEdit.Create(Dialog);
    SpinD.Left := 320;
    SpinD.Top := 186;
    SpinD.Width := 110;
    SpinD.MinValue := 0.5;
    SpinD.MaxValue := 500.0;
    SpinD.Increment := 0.5;
    SpinD.DecimalPlaces := 2;
    SpinD.Value := 4.0;
    SpinD.Parent := Dialog;

    CheckVisible := TCheckBox.Create(Dialog);
    CheckVisible.Left := 16;
    CheckVisible.Top := 228;
    CheckVisible.Caption := 'Keep Volume / Marker Mesh Visible at Runtime (Uncheck for Invisible Trigger)';
    CheckVisible.Checked := true;
    CheckVisible.Parent := Dialog;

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
    BtnOk.Caption := 'Create Gameplay Rig';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyGameplayMarkersRig(
        ComboPreset.ItemIndex,
        SpinCount.Value,
        SpinW.Value,
        SpinH.Value,
        SpinD.Value,
        CheckVisible.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemGameplayMarkersClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyGameplayMarkersRig(0, 6, 4.0, 2.5, 4.0, true)
  else
    ShowGameplayMarkersRigDialog;
end;

procedure TDesignFrame.ApplyBillboardAndSurfaceBehavior(const ModeIndex: Integer;
  const MatchCameraDir, OnlyDesignTime, ConfigureViewportSort: Boolean);
var
  Transforms: TComponentList;
  I, AppliedCount: Integer;
  T, SurfaceTarget: TCastleTransform;
  BB: TCastleBillboard;
  Stick: TCastleStickToSurface;
begin
  if DesignOwner = nil then Exit;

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
      ErrorBox('Select at least one 3D transform to configure Billboard or StickToSurface behaviors.');
      Exit;
    end;

    if (ModeIndex = 2) and (Transforms.Count < 2) then
    begin
      ErrorBox('For Stick To Surface, select 2 or more transforms: first select the terrain/surface target, then Shift-select the objects that should stick to it.');
      Exit;
    end;

    AppliedCount := 0;
    if ModeIndex = 2 then
    begin
      SurfaceTarget := TCastleTransform(Transforms[0]);
      for I := 1 to Transforms.Count - 1 do
      begin
        T := TCastleTransform(Transforms[I]);
        Stick := T.FindBehavior(TCastleStickToSurface) as TCastleStickToSurface;
        if Stick = nil then
        begin
          Stick := TCastleStickToSurface.Create(DesignOwner);
          Stick.Name := ProposeComponentName(TCastleStickToSurface, DesignOwner, T.Name + 'StickToSurface');
          T.AddBehavior(Stick);
        end;
        Stick.Target := SurfaceTarget;
        Stick.Direction := Vector3(0, -1, 0);
        Stick.OnlyAtDesign := OnlyDesignTime;
        Inc(AppliedCount);
      end;
    end else
    for I := 0 to Transforms.Count - 1 do
    begin
      T := TCastleTransform(Transforms[I]);
      case ModeIndex of
        0, 1:
          begin
            BB := T.FindBehavior(TCastleBillboard) as TCastleBillboard;
            if BB = nil then
            begin
              BB := TCastleBillboard.Create(DesignOwner);
              BB.Name := ProposeComponentName(TCastleBillboard, DesignOwner, T.Name + 'Billboard');
              T.AddBehavior(BB);
            end;
            if ModeIndex = 0 then
              BB.AxisOfRotation := Vector3(0, 1, 0)
            else
              BB.AxisOfRotation := TVector3.Zero;
            BB.MatchCameraDirection := MatchCameraDir;
            Inc(AppliedCount);
          end;
        3:
          begin
            BB := T.FindBehavior(TCastleBillboard) as TCastleBillboard;
            if BB <> nil then
            begin
              FreeComponentRecursively(BB);
              Inc(AppliedCount);
            end;
            Stick := T.FindBehavior(TCastleStickToSurface) as TCastleStickToSurface;
            if Stick <> nil then
            begin
              FreeComponentRecursively(Stick);
              Inc(AppliedCount);
            end;
          end;
      end;
    end;

    if ConfigureViewportSort and (CurrentViewport <> nil) then
    begin
      if ModeIndex = 0 then
        CurrentViewport.BlendingSort := sort3DVerticalBillboards
      else if ModeIndex = 1 then
        CurrentViewport.BlendingSort := sort3D;
    end;

    if AppliedCount > 0 then
    begin
      UpdateDesign;
      SetSelected(Transforms);
      ModifiedOutsideObjectInspector(
        Format('Configure Billboard / StickToSurface on %d Transform(s)', [AppliedCount]),
        ucHigh);
    end else
      InfoBox('No Billboard or StickToSurface changes were needed on the selected transforms.');
  finally
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ShowBillboardAndSurfaceBehaviorDialog;
var
  Dialog: TForm;
  LblMode: TLabel;
  ComboMode: TComboBox;
  CheckMatchCam, CheckOnlyDesign, CheckViewportSort: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one 3D transform first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Billboard & Stick-To-Surface Behavior Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 480;
    Dialog.Height := 250;

    LblMode := TLabel.Create(Dialog);
    LblMode.Left := 16;
    LblMode.Top := 16;
    LblMode.Caption := 'Behavior Mode to Apply to Selected 3D Transform(s):';
    LblMode.Parent := Dialog;

    ComboMode := TComboBox.Create(Dialog);
    ComboMode.Left := 16;
    ComboMode.Top := 38;
    ComboMode.Width := 444;
    ComboMode.Style := csDropDownList;
    ComboMode.Items.Add('Cylindrical Upright Y-Axis Billboard (AxisOfRotation = +Y, Trees / Foliage)');
    ComboMode.Items.Add('Spherical Full-3D Camera-Facing Billboard (AxisOfRotation = 0, Sprites / FX)');
    ComboMode.Items.Add('Stick To Surface (Attach Selected[1..N] onto Selected[0] Terrain/Floor)');
    ComboMode.Items.Add('Remove Billboard & StickToSurface Behaviors from Selection');
    ComboMode.ItemIndex := 0;
    ComboMode.Parent := Dialog;

    CheckMatchCam := TCheckBox.Create(Dialog);
    CheckMatchCam.Left := 16;
    CheckMatchCam.Top := 82;
    CheckMatchCam.Caption := 'Billboard MatchCameraDirection (Parallel to Camera Plane)';
    CheckMatchCam.Checked := true;
    CheckMatchCam.Parent := Dialog;

    CheckViewportSort := TCheckBox.Create(Dialog);
    CheckViewportSort.Left := 16;
    CheckViewportSort.Top := 110;
    CheckViewportSort.Caption := 'Auto-Configure Viewport.BlendingSort (sort3DVerticalBillboards / sort3D)';
    CheckViewportSort.Checked := true;
    CheckViewportSort.Parent := Dialog;

    CheckOnlyDesign := TCheckBox.Create(Dialog);
    CheckOnlyDesign.Left := 16;
    CheckOnlyDesign.Top := 138;
    CheckOnlyDesign.Caption := 'StickToSurface OnlyAtDesign := true (Zero Runtime Overhead)';
    CheckOnlyDesign.Checked := true;
    CheckOnlyDesign.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Behavior';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyBillboardAndSurfaceBehavior(
        ComboMode.ItemIndex,
        CheckMatchCam.Checked,
        CheckOnlyDesign.Checked,
        CheckViewportSort.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemBillboardStickSetupClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyBillboardAndSurfaceBehavior(0, true, true, true)
  else
    ShowBillboardAndSurfaceBehaviorDialog;
end;

procedure TDesignFrame.ApplySceneInstancing(const UnlinkReferences: Boolean;
  const RefTransformMode: Integer; const EntireDesign: Boolean);
var
  Candidates, NewSelection: TComponentList;
  MasterUrls: TStringList;
  MasterScenes: TComponentList;

  procedure CollectCandidates(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C <> FDesignRoot) and Deletable(C) and (not IsComponentLocked(C)) then
    begin
      if UnlinkReferences then
      begin
        if (C is TCastleTransformReference) and (TCastleTransformReference(C).Reference <> nil) and
           (Candidates.IndexOf(C) = -1) then
          Candidates.Add(C);
      end else
      begin
        if (C is TCastleScene) and (Trim(TCastleScene(C).Url) <> '') and
           (TCastleScene(C).Count = 0) and (TCastleScene(C).BehaviorsCount = 0) and
           (Candidates.IndexOf(C) = -1) then
          Candidates.Add(C);
      end;
    end;

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        CollectCandidates(T[ChildIdx]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        CollectCandidates(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        CollectCandidates(UI.Controls[ChildIdx]);
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I, UrlIdx, InsertIdx, ConvertedCount: Integer;
  Sc, MasterSc: TCastleScene;
  RefComp: TCastleTransformReference;
  ClonedT, ParentT: TCastleTransform;
  NormUrl, OrigName, CompStr: String;
begin
  if (FDesignRoot = nil) or (DesignOwner = nil) then Exit;

  Candidates := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  MasterUrls := TStringList.Create;
  MasterScenes := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (not EntireDesign) and (SelectedList <> nil) and (SelectedList.Count > 0) and
         (not ((SelectedList.Count = 1) and (SelectedList[0] = FDesignRoot))) then
      begin
        for I := 0 to SelectedList.Count - 1 do
          CollectCandidates(SelectedList[I]);
      end else
        CollectCandidates(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;

    ConvertedCount := 0;
    if UnlinkReferences then
    begin
      for I := 0 to Candidates.Count - 1 do
      begin
        RefComp := TCastleTransformReference(Candidates[I]);
        if (RefComp.Reference = nil) or (RefComp.Parent = nil) then Continue;
        ParentT := RefComp.Parent;
        InsertIdx := ParentT.List.IndexOf(RefComp);
        OrigName := RefComp.Name;

        CompStr := ComponentToString(RefComp.Reference);
        ClonedT := StringToComponent(CompStr, DesignOwner) as TCastleTransform;
        ClonedT.Translation := RefComp.Translation;
        ClonedT.Rotation := RefComp.Rotation;
        ClonedT.Scale := RefComp.Scale;
        ClonedT.Visible := RefComp.Visible;
        ClonedT.Exists := RefComp.Exists;

        FreeComponentRecursively(RefComp);
        if (OrigName <> '') and (DesignOwner.FindComponent(OrigName) = nil) then
          ClonedT.Name := OrigName;

        if InsertIdx >= 0 then
          ParentT.Insert(InsertIdx, ClonedT)
        else
          ParentT.Add(ClonedT);

        NewSelection.Add(ClonedT);
        Inc(ConvertedCount);
      end;

      if ConvertedCount > 0 then
      begin
        UpdateDesign;
        SetSelected(NewSelection);
        ModifiedOutsideObjectInspector(
          Format('Unlink %d TCastleTransformReference Instance(s) to Independent Clones', [ConvertedCount]),
          ucHigh);
      end else
        InfoBox('No TCastleTransformReference instances with a valid Reference were found in the target scope.');
    end else
    begin
      for I := 0 to Candidates.Count - 1 do
      begin
        Sc := TCastleScene(Candidates[I]);
        NormUrl := LowerCase(Trim(Sc.Url));
        UrlIdx := MasterUrls.IndexOf(NormUrl);
        if UrlIdx < 0 then
        begin
          MasterUrls.Add(NormUrl);
          MasterScenes.Add(Sc);
        end else
        begin
          MasterSc := TCastleScene(MasterScenes[UrlIdx]);
          ParentT := Sc.Parent;
          if (ParentT = nil) or (MasterSc = nil) or (Sc.World <> MasterSc.World) then
            Continue;

          InsertIdx := ParentT.List.IndexOf(Sc);
          RefComp := TCastleTransformReference.Create(DesignOwner);
          RefComp.Name := ProposeComponentName(TCastleTransformReference, DesignOwner, Sc.Name + 'Ref');
          RefComp.Translation := Sc.Translation;
          RefComp.Rotation := Sc.Rotation;
          RefComp.Scale := Sc.Scale;
          RefComp.Visible := Sc.Visible;
          RefComp.Exists := Sc.Exists;
          RefComp.CastShadows := Sc.CastShadows;
          case RefTransformMode of
            1: RefComp.ReferenceTransformation := rtIgnoreTranslation;
            2: RefComp.ReferenceTransformation := rtDoNotIgnore;
            else RefComp.ReferenceTransformation := rtIgnoreTransform;
          end;
          RefComp.Reference := MasterSc;

          if InsertIdx >= 0 then
            ParentT.Insert(InsertIdx, RefComp)
          else
            ParentT.Add(RefComp);

          FreeComponentRecursively(Sc);
          NewSelection.Add(RefComp);
          Inc(ConvertedCount);
        end;
      end;

      if ConvertedCount > 0 then
      begin
        UpdateDesign;
        SetSelected(NewSelection);
        ModifiedOutsideObjectInspector(
          Format('Convert %d Duplicate TCastleScene(s) into TCastleTransformReference Instances (%d Master URL(s))',
            [ConvertedCount, MasterUrls.Count]),
          ucHigh);
      end else
        InfoBox('No duplicate leaf TCastleScene instances sharing the same asset URL were found to deduplicate.');
    end;
  finally
    FreeAndNil(MasterScenes);
    FreeAndNil(MasterUrls);
    FreeAndNil(NewSelection);
    FreeAndNil(Candidates);
  end;
end;

procedure TDesignFrame.ShowSceneInstancingDialog;
var
  Dialog: TForm;
  LblAction, LblRefMode: TLabel;
  ComboAction, ComboRefMode: TComboBox;
  CheckEntireDesign: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Scene Instancing & TCastleTransformReference Deduplicator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 490;
    Dialog.Height := 250;

    LblAction := TLabel.Create(Dialog);
    LblAction.Left := 16;
    LblAction.Top := 16;
    LblAction.Caption := 'Scene Instancing / Reference Operation:';
    LblAction.Parent := Dialog;

    ComboAction := TComboBox.Create(Dialog);
    ComboAction.Left := 16;
    ComboAction.Top := 38;
    ComboAction.Width := 454;
    ComboAction.Style := csDropDownList;
    ComboAction.Items.Add('Deduplicate Identical-URL TCastleScenes -> TCastleTransformReference');
    ComboAction.Items.Add('Unlink / Make Unique: Convert TCastleTransformReference -> Independent Clone');
    ComboAction.ItemIndex := 0;
    ComboAction.Parent := Dialog;

    LblRefMode := TLabel.Create(Dialog);
    LblRefMode.Left := 16;
    LblRefMode.Top := 82;
    LblRefMode.Caption := 'ReferenceTransformation Mode (when creating TCastleTransformReference):';
    LblRefMode.Parent := Dialog;

    ComboRefMode := TComboBox.Create(Dialog);
    ComboRefMode.Left := 16;
    ComboRefMode.Top := 104;
    ComboRefMode.Width := 454;
    ComboRefMode.Style := csDropDownList;
    ComboRefMode.Items.Add('Ignore Master Transform (rtIgnoreTransform - Recommended)');
    ComboRefMode.Items.Add('Ignore Master Translation Only (rtIgnoreTranslation - Share Rot/Scale)');
    ComboRefMode.Items.Add('Do Not Ignore Master Transform (rtDoNotIgnore)');
    ComboRefMode.ItemIndex := 0;
    ComboRefMode.Parent := Dialog;

    CheckEntireDesign := TCheckBox.Create(Dialog);
    CheckEntireDesign.Left := 16;
    CheckEntireDesign.Top := 148;
    CheckEntireDesign.Caption := 'Scan Entire Design Hierarchy (Uncheck for Selected Subtree Only)';
    CheckEntireDesign.Checked := (ControlsTree.SelectionCount <= 1);
    CheckEntireDesign.Parent := Dialog;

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
    BtnOk.Caption := 'Execute Instancing Operation';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplySceneInstancing(
        ComboAction.ItemIndex = 1,
        ComboRefMode.ItemIndex,
        CheckEntireDesign.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemSceneInstancingClick(Sender: TObject);
begin
  ShowSceneInstancingDialog;
end;

procedure TDesignFrame.ApplyPhysicsWorldConfiguration(const GravityVal, FreqVal: Single;
  const MaxTicks: Integer; const EnableCcd, EnableRk4: Boolean;
  const ApplyToSelectedBodies: Boolean; const LayerIdx: Integer;
  const FrictionVal, RestitutionVal, DensityVal: Single);
var
  PhysProps: TPhysicsProperties;
  SelectedList: TComponentList;
  SelectedCount, I, UpdatedBodies: Integer;

  procedure ConfigureTransformPhysics(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    Col: TCastleCollider;
    Body: TCastleRigidBody;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    if (C is TCastleTransform) and (not IsComponentLocked(C)) then
    begin
      T := TCastleTransform(C);
      Col := T.FindBehavior(TCastleCollider) as TCastleCollider;
      if Col <> nil then
      begin
        Col.Friction := Max(0.0, FrictionVal);
        Col.Restitution := Clamped(RestitutionVal, 0.0, 2.0);
        Col.Density := Max(0.01, DensityVal);
        Inc(UpdatedBodies);
      end;
      Body := T.FindBehavior(TCastleRigidBody) as TCastleRigidBody;
      if Body <> nil then
      begin
        Body.Layer := Clamped(LayerIdx, Low(TPhysicsLayer), High(TPhysicsLayer));
        Inc(UpdatedBodies);
      end;
      for ChildIdx := 0 to T.Count - 1 do
        ConfigureTransformPhysics(T[ChildIdx]);
    end;
  end;

begin
  if CurrentViewport <> nil then
  begin
    PhysProps := CurrentViewport.Items.PhysicsProperties;
    PhysProps.GravityStrength := Max(0.0, GravityVal);
    PhysProps.Frequency := Max(10.0, FreqVal);
    PhysProps.MaxPhysicsTicksPerUpdate := Max(0, MaxTicks);
    PhysProps.ContinuousCollisionDetection := EnableCcd;
    PhysProps.LinearVelocityRK4Integration := EnableRk4;
    PhysProps.AngularVelocityRK4Integration := EnableRk4;
  end;

  UpdatedBodies := 0;
  if ApplyToSelectedBodies then
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          ConfigureTransformPhysics(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  UpdateDesign;
  ModifiedOutsideObjectInspector(
    Format('Configure Physics World (Gravity=%.2f, %.0f Hz, %d Body/Collider Props)',
      [GravityVal, FreqVal, UpdatedBodies]),
    ucHigh);
end;

procedure TDesignFrame.ShowPhysicsWorldConfiguratorDialog;
var
  PhysProps: TPhysicsProperties;
  Dialog: TForm;
  LblGrav, LblFreq, LblTicks, LblLayer, LblFriction, LblRestitution, LblDensity: TLabel;
  SpinGrav, SpinFreq, SpinFriction, SpinRestitution, SpinDensity: TFloatSpinEdit;
  SpinTicks, SpinLayer: TSpinEdit;
  CheckCcd, CheckRk4, CheckApplySelected: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a 3D viewport or transform design to configure physics settings.');
    Exit;
  end;

  if CurrentViewport <> nil then
    PhysProps := CurrentViewport.Items.PhysicsProperties
  else
    PhysProps := nil;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Physics World Gravity, Solver & Collider Material Configurator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 490;
    Dialog.Height := 390;

    LblGrav := TLabel.Create(Dialog);
    LblGrav.Left := 16;
    LblGrav.Top := 16;
    LblGrav.Caption := 'World Gravity Strength (Earth = 9.81, Moon = 1.62, Zero-G = 0):';
    LblGrav.Parent := Dialog;

    SpinGrav := TFloatSpinEdit.Create(Dialog);
    SpinGrav.Left := 360;
    SpinGrav.Top := 12;
    SpinGrav.Width := 110;
    SpinGrav.MinValue := 0.0;
    SpinGrav.MaxValue := 500.0;
    SpinGrav.Increment := 0.5;
    SpinGrav.DecimalPlaces := 2;
    if PhysProps <> nil then
      SpinGrav.Value := PhysProps.GravityStrength
    else
      SpinGrav.Value := 9.81;
    SpinGrav.Parent := Dialog;

    LblFreq := TLabel.Create(Dialog);
    LblFreq.Left := 16;
    LblFreq.Top := 50;
    LblFreq.Caption := 'Physics Solver Frequency Hz (Default = 60, High-Precision = 120):';
    LblFreq.Parent := Dialog;

    SpinFreq := TFloatSpinEdit.Create(Dialog);
    SpinFreq.Left := 360;
    SpinFreq.Top := 46;
    SpinFreq.Width := 110;
    SpinFreq.MinValue := 15.0;
    SpinFreq.MaxValue := 240.0;
    SpinFreq.Increment := 15.0;
    SpinFreq.DecimalPlaces := 0;
    if PhysProps <> nil then
      SpinFreq.Value := PhysProps.Frequency
    else
      SpinFreq.Value := 60.0;
    SpinFreq.Parent := Dialog;

    LblTicks := TLabel.Create(Dialog);
    LblTicks.Left := 16;
    LblTicks.Top := 84;
    LblTicks.Caption := 'Max Physics Ticks Per Update (Spiral-of-Death Guard):';
    LblTicks.Parent := Dialog;

    SpinTicks := TSpinEdit.Create(Dialog);
    SpinTicks.Left := 360;
    SpinTicks.Top := 80;
    SpinTicks.Width := 110;
    SpinTicks.MinValue := 0;
    SpinTicks.MaxValue := 30;
    if PhysProps <> nil then
      SpinTicks.Value := PhysProps.MaxPhysicsTicksPerUpdate
    else
      SpinTicks.Value := 5;
    SpinTicks.Parent := Dialog;

    CheckCcd := TCheckBox.Create(Dialog);
    CheckCcd.Left := 16;
    CheckCcd.Top := 116;
    CheckCcd.Caption := 'Enable Continuous Collision Detection (CCD)';
    CheckCcd.Checked := (PhysProps = nil) or PhysProps.ContinuousCollisionDetection;
    CheckCcd.Parent := Dialog;

    CheckRk4 := TCheckBox.Create(Dialog);
    CheckRk4.Left := 16;
    CheckRk4.Top := 140;
    CheckRk4.Caption := 'Enable RK4 Runge-Kutta Velocity Integration (Higher Precision)';
    CheckRk4.Checked := (PhysProps <> nil) and PhysProps.LinearVelocityRK4Integration;
    CheckRk4.Parent := Dialog;

    CheckApplySelected := TCheckBox.Create(Dialog);
    CheckApplySelected.Left := 16;
    CheckApplySelected.Top := 172;
    CheckApplySelected.Caption := 'Also Apply Collider Material & Layer Below to Selected Transform(s):';
    CheckApplySelected.Checked := ControlsTree.SelectionCount > 0;
    CheckApplySelected.Parent := Dialog;

    LblLayer := TLabel.Create(Dialog);
    LblLayer.Left := 16;
    LblLayer.Top := 204;
    LblLayer.Caption := 'RigidBody Physics Layer (0..31):';
    LblLayer.Parent := Dialog;

    SpinLayer := TSpinEdit.Create(Dialog);
    SpinLayer.Left := 360;
    SpinLayer.Top := 200;
    SpinLayer.Width := 110;
    SpinLayer.MinValue := Low(TPhysicsLayer);
    SpinLayer.MaxValue := High(TPhysicsLayer);
    SpinLayer.Value := 0;
    SpinLayer.Parent := Dialog;

    LblFriction := TLabel.Create(Dialog);
    LblFriction.Left := 16;
    LblFriction.Top := 238;
    LblFriction.Caption := 'Collider Surface Friction (Ice = 0.05, Default = 0.50, Rubber = 0.95):';
    LblFriction.Parent := Dialog;

    SpinFriction := TFloatSpinEdit.Create(Dialog);
    SpinFriction.Left := 360;
    SpinFriction.Top := 234;
    SpinFriction.Width := 110;
    SpinFriction.MinValue := 0.0;
    SpinFriction.MaxValue := 5.0;
    SpinFriction.Increment := 0.05;
    SpinFriction.DecimalPlaces := 2;
    SpinFriction.Value := 0.50;
    SpinFriction.Parent := Dialog;

    LblRestitution := TLabel.Create(Dialog);
    LblRestitution.Left := 16;
    LblRestitution.Top := 272;
    LblRestitution.Caption := 'Collider Bounciness / Restitution (0.00 = Inelastic .. 1.00 = Elastic):';
    LblRestitution.Parent := Dialog;

    SpinRestitution := TFloatSpinEdit.Create(Dialog);
    SpinRestitution.Left := 360;
    SpinRestitution.Top := 268;
    SpinRestitution.Width := 110;
    SpinRestitution.MinValue := 0.0;
    SpinRestitution.MaxValue := 2.0;
    SpinRestitution.Increment := 0.05;
    SpinRestitution.DecimalPlaces := 2;
    SpinRestitution.Value := 0.15;
    SpinRestitution.Parent := Dialog;

    LblDensity := TLabel.Create(Dialog);
    LblDensity.Left := 16;
    LblDensity.Top := 306;
    LblDensity.Caption := 'Collider Density (kg/m³):';
    LblDensity.Parent := Dialog;

    SpinDensity := TFloatSpinEdit.Create(Dialog);
    SpinDensity.Left := 360;
    SpinDensity.Top := 302;
    SpinDensity.Width := 110;
    SpinDensity.MinValue := 0.01;
    SpinDensity.MaxValue := 50000.0;
    SpinDensity.Increment := 0.5;
    SpinDensity.DecimalPlaces := 2;
    SpinDensity.Value := 1.00;
    SpinDensity.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Physics Configuration';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyPhysicsWorldConfiguration(
        SpinGrav.Value,
        SpinFreq.Value,
        SpinTicks.Value,
        CheckCcd.Checked,
        CheckRk4.Checked,
        CheckApplySelected.Checked,
        SpinLayer.Value,
        SpinFriction.Value,
        SpinRestitution.Value,
        SpinDensity.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemPhysicsConfiguratorClick(Sender: TObject);
begin
  ShowPhysicsWorldConfiguratorDialog;
end;

procedure TDesignFrame.ApplyUiResolutionPreset(const ResolutionPreset: Integer;
  const CustomWidth, CustomHeight: Single);
var
  TargetUI: TCastleUserInterface;
  TargetW, TargetH: Single;
  PresetLabel: String;
begin
  if SelectedUserInterface <> nil then
    TargetUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    TargetUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D User Interface root or container control to test screen resolution presets.');
    Exit;
  end;

  if IsComponentLocked(TargetUI) then
  begin
    ErrorBox('Target UI control is locked. Unlock it first (Ctrl+L).');
    Exit;
  end;

  if ResolutionPreset = 0 then
  begin
    TargetUI.FullSize := true;
    TargetUI.Translation := TVector2.Zero;
    PresetLabel := 'Responsive FullSize Fill';
  end else
  begin
    case ResolutionPreset of
      1: begin TargetW := 1920; TargetH := 1080; PresetLabel := '1920x1080 (Full HD 16:9)'; end;
      2: begin TargetW := 1280; TargetH := 720;  PresetLabel := '1280x720 (HD 16:9)'; end;
      3: begin TargetW := 1280; TargetH := 800;  PresetLabel := '1280x800 (Steam Deck 16:10)'; end;
      4: begin TargetW := 2560; TargetH := 1080; PresetLabel := '2560x1080 (Ultrawide 21:9)'; end;
      5: begin TargetW := 540;  TargetH := 960;  PresetLabel := '540x960 (Mobile Portrait 9:16)'; end;
      6: begin TargetW := 1024; TargetH := 768;  PresetLabel := '1024x768 (Tablet 4:3)'; end;
      else
      begin
        TargetW := Max(64.0, CustomWidth);
        TargetH := Max(64.0, CustomHeight);
        PresetLabel := Format('Custom %.0fx%.0f', [TargetW, TargetH]);
      end;
    end;

    TargetUI.FullSize := false;
    TargetUI.AutoSizeToChildren := false;
    TargetUI.WidthFraction := 0.0;
    TargetUI.HeightFraction := 0.0;
    TargetUI.Width := TargetW;
    TargetUI.Height := TargetH;
    TargetUI.HorizontalAnchorSelf := hpMiddle;
    TargetUI.HorizontalAnchorParent := hpMiddle;
    TargetUI.VerticalAnchorSelf := vpMiddle;
    TargetUI.VerticalAnchorParent := vpMiddle;
    TargetUI.Translation := TVector2.Zero;
  end;

  UpdateDesign;
  SetSelectedComponent(TargetUI);
  ModifiedOutsideObjectInspector(
    Format('Apply 2D UI Resolution Preset (%s) on %s', [PresetLabel, TargetUI.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowUiResolutionTesterDialog;
var
  Dialog: TForm;
  LblPreset, LblW, LblH: TLabel;
  ComboPreset: TComboBox;
  SpinW, SpinH: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (SelectedUserInterface = nil) and (not (FDesignRoot is TCastleUserInterface)) then
  begin
    ErrorBox('Select a 2D User Interface root or container control first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := '2D UI Responsive Screen Resolution & Aspect Ratio Tester';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 460;
    Dialog.Height := 240;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Target Screen Resolution / Aspect Ratio Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 424;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Responsive Full-Viewport Fill (FullSize := true - Restore Default)');
    ComboPreset.Items.Add('Full HD 1080p Landscape (1920 x 1080 - 16:9)');
    ComboPreset.Items.Add('HD 720p / Handheld Landscape (1280 x 720 - 16:9)');
    ComboPreset.Items.Add('Steam Deck / Laptop Widescreen (1280 x 800 - 16:10)');
    ComboPreset.Items.Add('Ultrawide Cinema Display (2560 x 1080 - 21:9)');
    ComboPreset.Items.Add('Mobile Smartphone Portrait (540 x 960 - 9:16)');
    ComboPreset.Items.Add('Tablet / Classic Monitor (1024 x 768 - 4:3)');
    ComboPreset.Items.Add('Custom Width x Height Frame (Specify Below)');
    ComboPreset.ItemIndex := 2;
    ComboPreset.Parent := Dialog;

    LblW := TLabel.Create(Dialog);
    LblW.Left := 16;
    LblW.Top := 84;
    LblW.Caption := 'Custom Frame Width (px):';
    LblW.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.Left := 290;
    SpinW.Top := 80;
    SpinW.Width := 110;
    SpinW.MinValue := 64.0;
    SpinW.MaxValue := 7680.0;
    SpinW.Increment := 64.0;
    SpinW.DecimalPlaces := 0;
    SpinW.Value := 1280.0;
    SpinW.Parent := Dialog;

    LblH := TLabel.Create(Dialog);
    LblH.Left := 16;
    LblH.Top := 120;
    LblH.Caption := 'Custom Frame Height (px):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.Left := 290;
    SpinH.Top := 116;
    SpinH.Width := 110;
    SpinH.MinValue := 64.0;
    SpinH.MaxValue := 4320.0;
    SpinH.Increment := 64.0;
    SpinH.DecimalPlaces := 0;
    SpinH.Value := 720.0;
    SpinH.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Resolution Frame';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyUiResolutionPreset(
        ComboPreset.ItemIndex,
        SpinW.Value,
        SpinH.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemUiResolutionTesterClick(Sender: TObject);
begin
  ShowUiResolutionTesterDialog;
end;

procedure TDesignFrame.ApplyWorldTextCallout(const CustomCaption: String;
  const UseObjectName: Boolean; const FontSize, VerticalOffset: Single;
  const ColorPreset: Integer; const AttachBillboard: Boolean);
var
  Transforms, NewSelection: TComponentList;
  TargetParent, T: TCastleTransform;
  TextNode: TCastleText;
  BB: TCastleBillboard;
  LocalBox: TBox3D;
  TextCol: TCastleColor;
  TopY: Single;
  I: Integer;
begin
  if DesignOwner = nil then Exit;

  case ColorPreset of
    1: TextCol := Vector4(1.00, 0.84, 0.20, 1.0); // Cyber Gold
    2: TextCol := Vector4(0.20, 0.95, 0.52, 1.0); // Emerald Alert
    3: TextCol := Vector4(1.00, 0.30, 0.30, 1.0); // Crimson Warning
    4: TextCol := Vector4(0.32, 0.86, 1.00, 1.0); // Sky Cyan
    else TextCol := Vector4(0.98, 0.98, 1.00, 1.0); // Crisp White
  end;

  Transforms := TComponentList.Create(false);
  NewSelection := TComponentList.Create(false);
  try
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
    begin
      for I := 0 to TransformManipulate.SelectedCount - 1 do
        if (TransformManipulate.Selected[I] <> nil) and
           (not IsComponentLocked(TransformManipulate.Selected[I])) then
          Transforms.Add(TransformManipulate.Selected[I]);
    end else
    if (CurrentTransform <> nil) and (not IsComponentLocked(CurrentTransform)) and
       (CurrentTransform <> FDesignRoot) then
      Transforms.Add(CurrentTransform);

    if Transforms.Count > 0 then
    begin
      for I := 0 to Transforms.Count - 1 do
      begin
        T := TCastleTransform(Transforms[I]);
        LocalBox := T.LocalBoundingBox;
        if not LocalBox.IsEmpty then
          TopY := LocalBox.Data[1].Y + VerticalOffset
        else
          TopY := VerticalOffset;

        TextNode := TCastleText.Create(DesignOwner);
        TextNode.Name := ProposeComponentName(TCastleText, DesignOwner, T.Name + 'Label');
        if UseObjectName or (Trim(CustomCaption) = '') then
          TextNode.Caption := T.Name
        else
          TextNode.Caption := CustomCaption;
        TextNode.Size := Max(0.05, FontSize);
        TextNode.Alignment := hpMiddle;
        TextNode.VerticalAlignment := vpBottom;
        TextNode.Color := TextCol;
        TextNode.Material := pmUnlit;
        TextNode.DoubleSided := true;
        TextNode.CastShadows := false;
        TextNode.Collides := false;
        TextNode.Translation := Vector3(0, TopY, 0);
        T.Add(TextNode);

        if AttachBillboard then
        begin
          BB := TCastleBillboard.Create(DesignOwner);
          BB.Name := ProposeComponentName(TCastleBillboard, DesignOwner, TextNode.Name + 'Billboard');
          BB.AxisOfRotation := Vector3(0, 1, 0);
          BB.MatchCameraDirection := true;
          TextNode.AddBehavior(BB);
        end;

        NewSelection.Add(TextNode);
      end;
    end else
    begin
      if FDesignRoot is TCastleTransform then
        TargetParent := TCastleTransform(FDesignRoot)
      else if CurrentViewport <> nil then
        TargetParent := CurrentViewport.Items
      else
      begin
        ErrorBox('Select a 3D transform or viewport before creating a 3D World-Space Text Callout.');
        Exit;
      end;

      TextNode := TCastleText.Create(DesignOwner);
      TextNode.Name := ProposeComponentName(TCastleText, DesignOwner, 'WorldSignText');
      if Trim(CustomCaption) <> '' then
        TextNode.Caption := CustomCaption
      else
        TextNode.Caption := 'LEVEL ZONE 01';
      TextNode.Size := Max(0.05, FontSize);
      TextNode.Alignment := hpMiddle;
      TextNode.VerticalAlignment := vpBottom;
      TextNode.Color := TextCol;
      TextNode.Material := pmUnlit;
      TextNode.DoubleSided := true;
      TextNode.CastShadows := false;
      TextNode.Collides := false;
      TextNode.Translation := Vector3(0, VerticalOffset, 0);
      TargetParent.Add(TextNode);

      if AttachBillboard then
      begin
        BB := TCastleBillboard.Create(DesignOwner);
        BB.Name := ProposeComponentName(TCastleBillboard, DesignOwner, TextNode.Name + 'Billboard');
        BB.AxisOfRotation := Vector3(0, 1, 0);
        BB.MatchCameraDirection := true;
        TextNode.AddBehavior(BB);
      end;

      NewSelection.Add(TextNode);
    end;

    UpdateDesign;
    SetSelected(NewSelection);
    ModifiedOutsideObjectInspector(
      Format('Create %d 3D World-Space Text Callout(s)', [NewSelection.Count]),
      ucHigh);
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(Transforms);
  end;
end;

procedure TDesignFrame.ShowWorldTextCalloutDialog;
var
  Dialog: TForm;
  LblCaption, LblSize, LblOffset, LblColor: TLabel;
  EditCaption: TEdit;
  SpinSize, SpinOffset: TFloatSpinEdit;
  ComboColor: TComboBox;
  CheckUseObjName, CheckBillboard: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a 3D viewport or transform design before creating a 3D Text Callout.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D World-Space Text Callout & Room Sign Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 470;
    Dialog.Height := 320;

    LblCaption := TLabel.Create(Dialog);
    LblCaption.Left := 16;
    LblCaption.Top := 16;
    LblCaption.Caption := '3D Sign / Callout Text (or leave blank to use Object Name):';
    LblCaption.Parent := Dialog;

    EditCaption := TEdit.Create(Dialog);
    EditCaption.Left := 16;
    EditCaption.Top := 38;
    EditCaption.Width := 434;
    if (CurrentTransform <> nil) and (CurrentTransform <> FDesignRoot) then
      EditCaption.Text := CurrentTransform.Name
    else
      EditCaption.Text := 'SECTOR A - MAIN HALL';
    EditCaption.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Left := 16;
    LblSize.Top := 78;
    LblSize.Caption := '3D Font Line Height / Size (m):';
    LblSize.Parent := Dialog;

    SpinSize := TFloatSpinEdit.Create(Dialog);
    SpinSize.Left := 320;
    SpinSize.Top := 74;
    SpinSize.Width := 110;
    SpinSize.MinValue := 0.05;
    SpinSize.MaxValue := 100.0;
    SpinSize.Increment := 0.10;
    SpinSize.DecimalPlaces := 2;
    SpinSize.Value := 0.45;
    SpinSize.Parent := Dialog;

    LblOffset := TLabel.Create(Dialog);
    LblOffset.Left := 16;
    LblOffset.Top := 114;
    LblOffset.Caption := 'Vertical Height Offset Above Object Top (m):';
    LblOffset.Parent := Dialog;

    SpinOffset := TFloatSpinEdit.Create(Dialog);
    SpinOffset.Left := 320;
    SpinOffset.Top := 110;
    SpinOffset.Width := 110;
    SpinOffset.MinValue := -50.0;
    SpinOffset.MaxValue := 200.0;
    SpinOffset.Increment := 0.25;
    SpinOffset.DecimalPlaces := 2;
    SpinOffset.Value := 0.50;
    SpinOffset.Parent := Dialog;

    LblColor := TLabel.Create(Dialog);
    LblColor.Left := 16;
    LblColor.Top := 150;
    LblColor.Caption := '3D Text Color Swatch:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Left := 190;
    ComboColor.Top := 146;
    ComboColor.Width := 260;
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Crisp White');
    ComboColor.Items.Add('Cyber Gold / Amber');
    ComboColor.Items.Add('Emerald Alert Green');
    ComboColor.Items.Add('Crimson Danger Red');
    ComboColor.Items.Add('Sky Cyan');
    ComboColor.ItemIndex := 1;
    ComboColor.Parent := Dialog;

    CheckUseObjName := TCheckBox.Create(Dialog);
    CheckUseObjName.Left := 16;
    CheckUseObjName.Top := 188;
    CheckUseObjName.Caption := 'Use Each Selected Parent Transform''s Name as Callout Text';
    CheckUseObjName.Checked := (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 1);
    CheckUseObjName.Parent := Dialog;

    CheckBillboard := TCheckBox.Create(Dialog);
    CheckBillboard.Left := 16;
    CheckBillboard.Top := 214;
    CheckBillboard.Caption := 'Attach Upright Y-Axis TCastleBillboard (Always Face Camera)';
    CheckBillboard.Checked := true;
    CheckBillboard.Parent := Dialog;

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
    BtnOk.Caption := 'Create 3D Text Callout';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyWorldTextCallout(
        EditCaption.Text,
        CheckUseObjName.Checked,
        SpinSize.Value,
        SpinOffset.Value,
        ComboColor.ItemIndex,
        CheckBillboard.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemWorldTextCalloutClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyWorldTextCallout('', true, 0.45, 0.50, 1, true)
  else
    ShowWorldTextCalloutDialog;
end;

procedure TDesignFrame.ApplyQuickImageTransform(const ImagePreset: Integer;
  const ImageUrl: String; const WidthVal, HeightVal, RepeatX, RepeatY: Single;
  const AttachBillboard: Boolean);
var
  TargetParent: TCastleTransform;
  ImgT: TCastleImageTransform;
  BB: TCastleBillboard;
  FocusCenter: TVector3;
begin
  if DesignOwner = nil then Exit;

  if CurrentTransform is TCastleImageTransform then
    ImgT := TCastleImageTransform(CurrentTransform)
  else
  begin
    if FDesignRoot is TCastleTransform then
      TargetParent := TCastleTransform(FDesignRoot)
    else if CurrentViewport <> nil then
      TargetParent := CurrentViewport.Items
    else
    begin
      ErrorBox('Select a 3D viewport or transform design before creating a TCastleImageTransform.');
      Exit;
    end;

    FocusCenter := TVector3.Zero;
    if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
      FocusCenter := TransformManipulate.SelectionWorkingCenter
    else if CurrentTransform <> nil then
      FocusCenter := CurrentTransform.WorldTranslation;

    ImgT := TCastleImageTransform.Create(DesignOwner);
    ImgT.Name := ProposeComponentName(TCastleImageTransform, DesignOwner, 'ImageTransform');
    ImgT.Translation := FocusCenter;
    TargetParent.Add(ImgT);
  end;

  if Trim(ImageUrl) <> '' then
    ImgT.Url := Trim(ImageUrl);
  ImgT.Size := Vector2(Max(0.0, WidthVal), Max(0.0, HeightVal));
  ImgT.RepeatImage := Vector2(Max(0.1, RepeatX), Max(0.1, RepeatY));

  case ImagePreset of
    0: begin // Pixel-Art 2D Sprite (Feet Pivot, Nearest-Neighbor)
         ImgT.SmoothScaling := false;
         ImgT.Mipmaps := false;
         ImgT.Material := pmUnlit;
         ImgT.Pivot := Vector2(0.5, 0.0);
         ImgT.Color := Vector4(1, 1, 1, 1);
       end;
    1: begin // High-Res HD Sprite / Billboard Card
         ImgT.SmoothScaling := true;
         ImgT.Mipmaps := true;
         ImgT.Material := pmUnlit;
         ImgT.Pivot := Vector2(0.5, 0.5);
         ImgT.Color := Vector4(1, 1, 1, 1);
       end;
    2: begin // Tiled Seamless Floor / Ground Plane
         ImgT.SmoothScaling := true;
         ImgT.Mipmaps := true;
         ImgT.Material := pmPhysical;
         ImgT.Pivot := Vector2(0.5, 0.5);
         ImgT.Rotation := Vector4(1, 0, 0, -Pi * 0.5);
         ImgT.Color := Vector4(1, 1, 1, 1);
       end;
    3: begin // Level Reference Blueprint / Semi-Transparent Floorplan
         ImgT.SmoothScaling := true;
         ImgT.Mipmaps := true;
         ImgT.Material := pmUnlit;
         ImgT.Pivot := Vector2(0.5, 0.5);
         ImgT.Rotation := Vector4(1, 0, 0, -Pi * 0.5);
         ImgT.Color := Vector4(1.0, 1.0, 1.0, 0.55);
         ImgT.Pickable := false;
         ImgT.Collides := false;
         ImgT.CastShadows := false;
       end;
  end;

  if AttachBillboard and (ImgT.FindBehavior(TCastleBillboard) = nil) then
  begin
    BB := TCastleBillboard.Create(DesignOwner);
    BB.Name := ProposeComponentName(TCastleBillboard, DesignOwner, ImgT.Name + 'Billboard');
    BB.AxisOfRotation := Vector3(0, 1, 0);
    BB.MatchCameraDirection := true;
    ImgT.AddBehavior(BB);
  end;

  UpdateDesign;
  SetSelectedComponent(ImgT);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleImageTransform (%s)', [ImgT.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickImageTransformDialog;
var
  Dialog: TForm;
  LblPreset, LblUrl, LblSize, LblRepeat: TLabel;
  ComboPreset: TComboBox;
  EditUrl: TEdit;
  SpinW, SpinH, SpinRepX, SpinRepY: TFloatSpinEdit;
  CheckBillboard: TCheckBox;
  BottomPanel: TPanel;
  BtnBrowse, BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if (CurrentViewport = nil) and (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a 3D viewport or transform design before configuring a TCastleImageTransform.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D/3D Sprite, Decal & Tiled ImageTransform Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 480;
    Dialog.Height := 310;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'TCastleImageTransform Workflow Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 444;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Pixel-Art 2D Sprite (SmoothScaling=false, Mipmaps=false, Bottom Feet Pivot)');
    ComboPreset.Items.Add('High-Res HD Sprite / Decal Card (SmoothScaling=true, Center Pivot)');
    ComboPreset.Items.Add('Tiled Seamless Floor / Ground Plane (Horizontal XZ, pmPhysical)');
    ComboPreset.Items.Add('Level Reference Blueprint Overlay (Horizontal XZ, 55% Alpha, Non-Pickable)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Left := 16;
    LblUrl.Top := 78;
    LblUrl.Caption := 'Image / Texture URL (castle-data:/... .png, .jpg, .webp):';
    LblUrl.Parent := Dialog;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Left := 16;
    EditUrl.Top := 100;
    EditUrl.Width := 444;
    if CurrentTransform is TCastleImageTransform then
      EditUrl.Text := TCastleImageTransform(CurrentTransform).Url
    else
      EditUrl.Text := '';
    EditUrl.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Left := 16;
    LblSize.Top := 140;
    LblSize.Caption := 'Quad Size Width X & Height Y (0 = Native Image Size):';
    LblSize.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.Left := 300;
    SpinW.Top := 136;
    SpinW.Width := 75;
    SpinW.MinValue := 0.0;
    SpinW.MaxValue := 5000.0;
    SpinW.Increment := 1.0;
    SpinW.DecimalPlaces := 2;
    SpinW.Value := 2.0;
    SpinW.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.Left := 385;
    SpinH.Top := 136;
    SpinH.Width := 75;
    SpinH.MinValue := 0.0;
    SpinH.MaxValue := 5000.0;
    SpinH.Increment := 1.0;
    SpinH.DecimalPlaces := 2;
    SpinH.Value := 2.0;
    SpinH.Parent := Dialog;

    LblRepeat := TLabel.Create(Dialog);
    LblRepeat.Left := 16;
    LblRepeat.Top := 176;
    LblRepeat.Caption := 'UV Texture Repeat X & Y (RepeatImage):';
    LblRepeat.Parent := Dialog;

    SpinRepX := TFloatSpinEdit.Create(Dialog);
    SpinRepX.Left := 300;
    SpinRepX.Top := 172;
    SpinRepX.Width := 75;
    SpinRepX.MinValue := 0.1;
    SpinRepX.MaxValue := 500.0;
    SpinRepX.Increment := 1.0;
    SpinRepX.DecimalPlaces := 1;
    SpinRepX.Value := 1.0;
    SpinRepX.Parent := Dialog;

    SpinRepY := TFloatSpinEdit.Create(Dialog);
    SpinRepY.Left := 385;
    SpinRepY.Top := 172;
    SpinRepY.Width := 75;
    SpinRepY.MinValue := 0.1;
    SpinRepY.MaxValue := 500.0;
    SpinRepY.Increment := 1.0;
    SpinRepY.DecimalPlaces := 1;
    SpinRepY.Value := 1.0;
    SpinRepY.Parent := Dialog;

    CheckBillboard := TCheckBox.Create(Dialog);
    CheckBillboard.Left := 16;
    CheckBillboard.Top := 214;
    CheckBillboard.Caption := 'Attach Upright Y-Axis TCastleBillboard Behavior';
    CheckBillboard.Checked := false;
    CheckBillboard.Parent := Dialog;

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

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse Image...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Around := 6;
    BtnBrowse.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Apply ImageTransform';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Image File';
              OpenDlg.Filter := 'Image Files (*.png;*.jpg;*.jpeg;*.webp;*.dds;*.ktx)|*.png;*.jpg;*.jpeg;*.webp;*.dds;*.ktx|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickImageTransform(
              ComboPreset.ItemIndex,
              EditUrl.Text,
              SpinW.Value,
              SpinH.Value,
              SpinRepX.Value,
              SpinRepY.Value,
              CheckBillboard.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickImageTransformClick(Sender: TObject);
begin
  ShowQuickImageTransformDialog;
end;

procedure TDesignFrame.ApplyHierarchySanitizer(const RoundEpsilon, FixZeroScale,
  NormalizeRot, SnapUiPixels, PruneEmptyLeaves, EntireDesign: Boolean);
var
  SanitizedCount, PrunedCount: Integer;
  EmptyLeaves: TComponentList;

  function CleanFloat(const V, TargetVal: Single): Single;
  begin
    if Abs(V - TargetVal) < 1e-4 then
      Result := TargetVal
    else if Abs(V - Round(V)) < 1e-4 then
      Result := Round(V)
    else
      Result := V;
  end;

  procedure SanitizeNode(const C: TComponent);
  var
    ChildIdx: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    Pos, Sc, AxisVec: TVector3;
    Rot: TVector4;
    NodeChanged: Boolean;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.Count - 1 do
        SanitizeNode(T[ChildIdx]);

      if (C <> FDesignRoot) and (not IsComponentLocked(C)) then
      begin
        NodeChanged := false;
        Pos := T.Translation;
        Sc := T.Scale;
        Rot := T.Rotation;

        if RoundEpsilon then
        begin
          Pos.X := CleanFloat(Pos.X, 0.0);
          Pos.Y := CleanFloat(Pos.Y, 0.0);
          Pos.Z := CleanFloat(Pos.Z, 0.0);
          Sc.X := CleanFloat(Sc.X, 1.0);
          Sc.Y := CleanFloat(Sc.Y, 1.0);
          Sc.Z := CleanFloat(Sc.Z, 1.0);
          if Abs(Rot.W) < 1e-4 then
            Rot := Vector4(0, 1, 0, 0);
          NodeChanged := true;
        end;

        if FixZeroScale then
        begin
          if Abs(Sc.X) < 1e-4 then begin Sc.X := 1.0; NodeChanged := true; end;
          if Abs(Sc.Y) < 1e-4 then begin Sc.Y := 1.0; NodeChanged := true; end;
          if Abs(Sc.Z) < 1e-4 then begin Sc.Z := 1.0; NodeChanged := true; end;
        end;

        if NormalizeRot then
        begin
          AxisVec := Vector3(Rot.X, Rot.Y, Rot.Z);
          if AxisVec.LengthSqr < 1e-6 then
            Rot := Vector4(0, 1, 0, 0)
          else
          begin
            AxisVec := AxisVec.Normalize;
            Rot := Vector4(AxisVec.X, AxisVec.Y, AxisVec.Z, Rot.W);
          end;
          NodeChanged := true;
        end;

        if NodeChanged then
        begin
          T.Translation := Pos;
          T.Scale := Sc;
          T.Rotation := Rot;
          Inc(SanitizedCount);
        end;

        if PruneEmptyLeaves and (T.ClassType = TCastleTransform) and
           (T.Count = 0) and (T.BehaviorsCount = 0) and
           (T.NonVisualComponentsCount = 0) and Deletable(T) then
          EmptyLeaves.Add(T);
      end;
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        SanitizeNode(TCastleViewport(UI).Items);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        SanitizeNode(UI.Controls[ChildIdx]);

      if SnapUiPixels and (C <> FDesignRoot) and (not IsComponentLocked(C)) then
      begin
        UI.Translation := Vector2(Round(UI.Translation.X), Round(UI.Translation.Y));
        if UI.Width > 0 then
          UI.Width := Round(UI.Width);
        if UI.Height > 0 then
          UI.Height := Round(UI.Height);
        Inc(SanitizedCount);
      end;
    end;
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
begin
  if FDesignRoot = nil then Exit;

  SanitizedCount := 0;
  PrunedCount := 0;
  EmptyLeaves := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (not EntireDesign) and (SelectedList <> nil) and (SelectedList.Count > 0) and
         (not ((SelectedList.Count = 1) and (SelectedList[0] = FDesignRoot))) then
      begin
        for I := 0 to SelectedList.Count - 1 do
          SanitizeNode(SelectedList[I]);
      end else
        SanitizeNode(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;

    for I := 0 to EmptyLeaves.Count - 1 do
      if (EmptyLeaves[I] <> nil) and (EmptyLeaves[I] <> FDesignRoot) then
      begin
        FreeComponentRecursively(EmptyLeaves[I]);
        Inc(PrunedCount);
      end;

    if (SanitizedCount > 0) or (PrunedCount > 0) then
    begin
      UpdateDesign;
      ModifiedOutsideObjectInspector(
        Format('Sanitize Hierarchy (%d Sanitized, %d Empty Leaf Node(s) Pruned)',
          [SanitizedCount, PrunedCount]),
        ucHigh);
    end else
      InfoBox('All transforms and UI controls in the target scope are already clean.');
  finally
    FreeAndNil(EmptyLeaves);
  end;
end;

procedure TDesignFrame.ShowHierarchySanitizerDialog;
var
  Dialog: TForm;
  CheckEpsilon, CheckZeroScale, CheckNormRot, CheckSnapUi,
    CheckPruneEmpty, CheckEntireDesign: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Hierarchy Transform & UI Pixel Sanitizer / Cleanup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 480;
    Dialog.Height := 270;

    CheckEpsilon := TCheckBox.Create(Dialog);
    CheckEpsilon.Left := 16;
    CheckEpsilon.Top := 18;
    CheckEpsilon.Caption := 'Clean Floating-Point Drift (Snap |v| < 0.0001 to exact 0.0 / 1.0 integers)';
    CheckEpsilon.Checked := true;
    CheckEpsilon.Parent := Dialog;

    CheckZeroScale := TCheckBox.Create(Dialog);
    CheckZeroScale.Left := 16;
    CheckZeroScale.Top := 46;
    CheckZeroScale.Caption := 'Repair Degenerate Zero Scales (Restore |Scale.X/Y/Z| < 0.0001 to 1.0)';
    CheckZeroScale.Checked := true;
    CheckZeroScale.Parent := Dialog;

    CheckNormRot := TCheckBox.Create(Dialog);
    CheckNormRot.Left := 16;
    CheckNormRot.Top := 74;
    CheckNormRot.Caption := 'Normalize 3D Rotation Axis Vectors (Ensure Unit Axis or (0,1,0,0))';
    CheckNormRot.Checked := true;
    CheckNormRot.Parent := Dialog;

    CheckSnapUi := TCheckBox.Create(Dialog);
    CheckSnapUi.Left := 16;
    CheckSnapUi.Top := 102;
    CheckSnapUi.Caption := 'Snap 2D UI Controls (Translation, Width, Height) to Whole Pixels';
    CheckSnapUi.Checked := true;
    CheckSnapUi.Parent := Dialog;

    CheckPruneEmpty := TCheckBox.Create(Dialog);
    CheckPruneEmpty.Left := 16;
    CheckPruneEmpty.Top := 130;
    CheckPruneEmpty.Caption := 'Prune Empty Leaf TCastleTransform Nodes (0 Children, 0 Behaviors)';
    CheckPruneEmpty.Checked := false;
    CheckPruneEmpty.Parent := Dialog;

    CheckEntireDesign := TCheckBox.Create(Dialog);
    CheckEntireDesign.Left := 16;
    CheckEntireDesign.Top := 162;
    CheckEntireDesign.Caption := 'Apply to Entire Design Hierarchy (Uncheck for Selected Subtree Only)';
    CheckEntireDesign.Checked := (ControlsTree.SelectionCount <= 1);
    CheckEntireDesign.Parent := Dialog;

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
    BtnOk.Caption := 'Sanitize Hierarchy';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyHierarchySanitizer(
        CheckEpsilon.Checked,
        CheckZeroScale.Checked,
        CheckNormRot.Checked,
        CheckSnapUi.Checked,
        CheckPruneEmpty.Checked,
        CheckEntireDesign.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemHierarchySanitizerClick(Sender: TObject);
begin
  ShowHierarchySanitizerDialog;
end;

procedure TDesignFrame.ShowExportHierarchyReportDialog;
var
  MdLines, CsvLines: TStringList;
  TotalNodes: Integer;

  procedure WalkReport(const C: TComponent; const Depth: Integer; const ParentPath: String);
  var
    ChildIdx: Integer;
    IndentStr, CurPath, PosOrRectStr, UrlStr, NoteStr: String;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
    WPos: TVector3;
  begin
    if (C = nil) or (not Selectable(C)) then Exit;
    Inc(TotalNodes);

    IndentStr := DupeString('  ', Depth);
    if ParentPath = '' then
      CurPath := C.Name
    else
      CurPath := ParentPath + '/' + C.Name;

    PosOrRectStr := '-';
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      if T.HasWorldTransform then
        WPos := T.WorldTranslation
      else
        WPos := T.Translation;
      PosOrRectStr := Format('(%.2f, %.2f, %.2f)', [WPos.X, WPos.Y, WPos.Z]);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      PosOrRectStr := Format('%.0fx%.0f @ (%.0f,%.0f)',
        [UI.EffectiveWidth, UI.EffectiveHeight, UI.Translation.X, UI.Translation.Y]);
    end;

    UrlStr := GetComponentAssetUrl(C);
    NoteStr := GetComponentNote(C);

    MdLines.Add(Format('%s- **%s** (`%s`) — %s%s%s',
      [IndentStr, C.Name, C.ClassName, PosOrRectStr,
       Iff(UrlStr <> '', ' — `' + UrlStr + '`', ''),
       Iff(NoteStr <> '', ' — *[#' + NoteStr + ']*', '')]));

    CsvLines.Add(Format('%d,"%s","%s","%s","%s","%s","%s"',
      [Depth, CurPath, C.Name, C.ClassName, PosOrRectStr, UrlStr, NoteStr]));

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for ChildIdx := 0 to CC.NonVisualComponentsCount - 1 do
        WalkReport(CC.NonVisualComponents[ChildIdx], Depth + 1, CurPath);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for ChildIdx := 0 to T.BehaviorsCount - 1 do
        WalkReport(T.Behaviors[ChildIdx], Depth + 1, CurPath);
      for ChildIdx := 0 to T.Count - 1 do
        WalkReport(T[ChildIdx], Depth + 1, CurPath);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      if UI is TCastleViewport then
        WalkReport(TCastleViewport(UI).Items, Depth + 1, CurPath);
      for ChildIdx := 0 to UI.ControlsCount - 1 do
        WalkReport(UI.Controls[ChildIdx], Depth + 1, CurPath);
    end;
  end;

var
  Dialog: TForm;
  MemoReport: TMemo;
  BottomPanel: TPanel;
  BtnToggleCsv, BtnSaveFile, BtnCopy, BtnClose: TButton;
  SaveDlg: TSaveDialog;
  ShowingCsv: Boolean;
  ModalRes: Integer;
begin
  if FDesignRoot = nil then Exit;

  MdLines := TStringList.Create;
  CsvLines := TStringList.Create;
  Dialog := TForm.CreateNew(Self);
  try
    TotalNodes := 0;
    MdLines.Add('# Castle Game Engine Design Hierarchy & Asset Manifest');
    MdLines.Add('');
    CsvLines.Add('Depth,HierarchyPath,Name,ClassName,TransformOrRect,AssetUrl,Note');

    WalkReport(FDesignRoot, 0, '');

    ShowingCsv := false;
    Dialog.Caption := Format('Design Hierarchy Tree & Asset Manifest (%d Component(s))', [TotalNodes]);
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 760;
    Dialog.Height := 520;

    MemoReport := TMemo.Create(Dialog);
    MemoReport.Align := alClient;
    MemoReport.BorderSpacing.Around := 8;
    MemoReport.ReadOnly := true;
    MemoReport.ScrollBars := ssAutoBoth;
    MemoReport.WordWrap := false;
    MemoReport.Font.Name := 'Monospace';
    MemoReport.Lines.Assign(MdLines);
    MemoReport.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 6;
    BtnClose.Parent := BottomPanel;

    BtnSaveFile := TButton.Create(Dialog);
    BtnSaveFile.Caption := 'Save Report to File...';
    BtnSaveFile.ModalResult := mrYes;
    BtnSaveFile.AutoSize := true;
    BtnSaveFile.Align := alRight;
    BtnSaveFile.BorderSpacing.Around := 6;
    BtnSaveFile.Parent := BottomPanel;

    BtnToggleCsv := TButton.Create(Dialog);
    BtnToggleCsv.Caption := 'Switch Format (Markdown <-> CSV)';
    BtnToggleCsv.ModalResult := mrRetry;
    BtnToggleCsv.AutoSize := true;
    BtnToggleCsv.Align := alRight;
    BtnToggleCsv.BorderSpacing.Around := 6;
    BtnToggleCsv.Parent := BottomPanel;

    BtnCopy := TButton.Create(Dialog);
    BtnCopy.Caption := 'Copy Report to Clipboard';
    BtnCopy.Default := true;
    BtnCopy.ModalResult := mrOk;
    BtnCopy.AutoSize := true;
    BtnCopy.Align := alRight;
    BtnCopy.BorderSpacing.Around := 6;
    BtnCopy.Parent := BottomPanel;

    while true do
    begin
      ModalRes := Dialog.ShowModal;
      case ModalRes of
        mrRetry:
          begin
            ShowingCsv := not ShowingCsv;
            if ShowingCsv then
              MemoReport.Lines.Assign(CsvLines)
            else
              MemoReport.Lines.Assign(MdLines);
          end;
        mrYes:
          begin
            SaveDlg := TSaveDialog.Create(Self);
            try
              SaveDlg.Title := 'Save Design Hierarchy Report';
              if ShowingCsv then
              begin
                SaveDlg.Filter := 'CSV Spreadsheet (*.csv)|*.csv|All Files (*.*)|*.*';
                SaveDlg.DefaultExt := 'csv';
                SaveDlg.FileName := FDesignRoot.Name + '_hierarchy.csv';
              end else
              begin
                SaveDlg.Filter := 'Markdown Document (*.md)|*.md|All Files (*.*)|*.*';
                SaveDlg.DefaultExt := 'md';
                SaveDlg.FileName := FDesignRoot.Name + '_hierarchy.md';
              end;
              if SaveDlg.Execute then
                MemoReport.Lines.SaveToFile(SaveDlg.FileName);
            finally
              FreeAndNil(SaveDlg);
            end;
          end;
        mrOk:
          begin
            Clipboard.AsText := MemoReport.Text;
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
    FreeAndNil(CsvLines);
    FreeAndNil(MdLines);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemExportHierarchyReportClick(Sender: TObject);
begin
  ShowExportHierarchyReportDialog;
end;

procedure TDesignFrame.ApplyQuickHudElements(const HudPreset, ColorPreset: Integer;
  const BarWidth, BarHeight: Single);
var
  TargetParent, SpawnedRoot: TCastleUserInterface;
  FrameRect, FillRect, TickRect: TCastleRectangleControl;
  TitleLbl, ValLbl: TCastleLabel;
  FillCol, FrameCol: TCastleColor;
  EffW, EffH: Single;
begin
  if DesignOwner = nil then Exit;
  if SelectedUserInterface <> nil then
    TargetParent := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    TargetParent := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D User Interface container or open a UI design before creating HUD elements.');
    Exit;
  end;

  case ColorPreset of
    1: FillCol := Vector4(0.18, 0.56, 0.96, 1.0); // Stamina / Mana Azure Blue
    2: FillCol := Vector4(0.95, 0.72, 0.16, 1.0); // XP / Shield Amber Gold
    3: FillCol := Vector4(0.88, 0.20, 0.24, 1.0); // Crimson Boss / Health Red
    else FillCol := Vector4(0.20, 0.84, 0.42, 1.0); // Vitality Emerald Green
  end;
  FrameCol := Vector4(0.10, 0.12, 0.16, 0.88);
  EffW := Max(32.0, BarWidth);
  EffH := Max(12.0, BarHeight);
  SpawnedRoot := nil;

  case HudPreset of
    0: begin // Health / Stamina / Mana Progress Bar (Top-Left)
         FrameRect := TCastleRectangleControl.Create(DesignOwner);
         FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudStatusBarFrame');
         FrameRect.Width := EffW;
         FrameRect.Height := EffH;
         FrameRect.Color := FrameCol;
         FrameRect.Border.AllSides := 2;
         FrameRect.BorderColor := Vector4(0.75, 0.80, 0.88, 0.90);
         FrameRect.HorizontalAnchorSelf := hpLeft;
         FrameRect.HorizontalAnchorParent := hpLeft;
         FrameRect.VerticalAnchorSelf := vpTop;
         FrameRect.VerticalAnchorParent := vpTop;
         FrameRect.Translation := Vector2(24, -24);
         TargetParent.InsertFront(FrameRect);

         FillRect := TCastleRectangleControl.Create(DesignOwner);
         FillRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudStatusBarFill');
         FillRect.Width := Max(8.0, (EffW - 8.0) * 0.75);
         FillRect.Height := Max(6.0, EffH - 8.0);
         FillRect.Color := FillCol;
         FillRect.HorizontalAnchorSelf := hpLeft;
         FillRect.HorizontalAnchorParent := hpLeft;
         FillRect.VerticalAnchorSelf := vpMiddle;
         FillRect.VerticalAnchorParent := vpMiddle;
         FillRect.Translation := Vector2(4, 0);
         FrameRect.InsertFront(FillRect);

         ValLbl := TCastleLabel.Create(DesignOwner);
         ValLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelStatusValue');
         ValLbl.Caption := '75 / 100';
         ValLbl.FontSize := Max(12.0, Round(EffH * 0.55));
         ValLbl.Color := Vector4(1, 1, 1, 1);
         ValLbl.HorizontalAnchorSelf := hpMiddle;
         ValLbl.HorizontalAnchorParent := hpMiddle;
         ValLbl.VerticalAnchorSelf := vpMiddle;
         ValLbl.VerticalAnchorParent := vpMiddle;
         FrameRect.InsertFront(ValLbl);

         SpawnedRoot := FrameRect;
       end;
    1: begin // Center Reticle / Crosshair
         SpawnedRoot := TCastleUserInterface.Create(DesignOwner);
         SpawnedRoot.Name := ProposeComponentName(TCastleUserInterface, DesignOwner, 'HudCrosshairReticle');
         SpawnedRoot.Width := 48;
         SpawnedRoot.Height := 48;
         SpawnedRoot.HorizontalAnchorSelf := hpMiddle;
         SpawnedRoot.HorizontalAnchorParent := hpMiddle;
         SpawnedRoot.VerticalAnchorSelf := vpMiddle;
         SpawnedRoot.VerticalAnchorParent := vpMiddle;
         TargetParent.InsertFront(SpawnedRoot);

         // Center dot
         TickRect := TCastleRectangleControl.Create(DesignOwner);
         TickRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'CrosshairCenterDot');
         TickRect.Width := 4;
         TickRect.Height := 4;
         TickRect.Color := FillCol;
         TickRect.HorizontalAnchorSelf := hpMiddle;
         TickRect.HorizontalAnchorParent := hpMiddle;
         TickRect.VerticalAnchorSelf := vpMiddle;
         TickRect.VerticalAnchorParent := vpMiddle;
         SpawnedRoot.InsertFront(TickRect);

         // Left / Right / Top / Bottom ticks
         TickRect := TCastleRectangleControl.Create(DesignOwner);
         TickRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'CrosshairTickLeft');
         TickRect.Width := 10; TickRect.Height := 2; TickRect.Color := FillCol;
         TickRect.HorizontalAnchorSelf := hpMiddle; TickRect.HorizontalAnchorParent := hpMiddle;
         TickRect.VerticalAnchorSelf := vpMiddle; TickRect.VerticalAnchorParent := vpMiddle;
         TickRect.Translation := Vector2(-12, 0);
         SpawnedRoot.InsertFront(TickRect);

         TickRect := TCastleRectangleControl.Create(DesignOwner);
         TickRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'CrosshairTickRight');
         TickRect.Width := 10; TickRect.Height := 2; TickRect.Color := FillCol;
         TickRect.HorizontalAnchorSelf := hpMiddle; TickRect.HorizontalAnchorParent := hpMiddle;
         TickRect.VerticalAnchorSelf := vpMiddle; TickRect.VerticalAnchorParent := vpMiddle;
         TickRect.Translation := Vector2(12, 0);
         SpawnedRoot.InsertFront(TickRect);

         TickRect := TCastleRectangleControl.Create(DesignOwner);
         TickRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'CrosshairTickTop');
         TickRect.Width := 2; TickRect.Height := 10; TickRect.Color := FillCol;
         TickRect.HorizontalAnchorSelf := hpMiddle; TickRect.HorizontalAnchorParent := hpMiddle;
         TickRect.VerticalAnchorSelf := vpMiddle; TickRect.VerticalAnchorParent := vpMiddle;
         TickRect.Translation := Vector2(0, 12);
         SpawnedRoot.InsertFront(TickRect);

         TickRect := TCastleRectangleControl.Create(DesignOwner);
         TickRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'CrosshairTickBottom');
         TickRect.Width := 2; TickRect.Height := 10; TickRect.Color := FillCol;
         TickRect.HorizontalAnchorSelf := hpMiddle; TickRect.HorizontalAnchorParent := hpMiddle;
         TickRect.VerticalAnchorSelf := vpMiddle; TickRect.VerticalAnchorParent := vpMiddle;
         TickRect.Translation := Vector2(0, -12);
         SpawnedRoot.InsertFront(TickRect);
       end;
    2: begin // Top-Right Minimap / Radar Frame
         FrameRect := TCastleRectangleControl.Create(DesignOwner);
         FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudMinimapFrame');
         FrameRect.Width := Max(120.0, EffW);
         FrameRect.Height := Max(120.0, EffW);
         FrameRect.Color := FrameCol;
         FrameRect.Border.AllSides := 3;
         FrameRect.BorderColor := FillCol;
         FrameRect.HorizontalAnchorSelf := hpRight;
         FrameRect.HorizontalAnchorParent := hpRight;
         FrameRect.VerticalAnchorSelf := vpTop;
         FrameRect.VerticalAnchorParent := vpTop;
         FrameRect.Translation := Vector2(-24, -24);
         TargetParent.InsertFront(FrameRect);

         TitleLbl := TCastleLabel.Create(DesignOwner);
         TitleLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelCompassNorth');
         TitleLbl.Caption := 'N';
         TitleLbl.FontSize := 18;
         TitleLbl.Color := FillCol;
         TitleLbl.HorizontalAnchorSelf := hpMiddle;
         TitleLbl.HorizontalAnchorParent := hpMiddle;
         TitleLbl.VerticalAnchorSelf := vpTop;
         TitleLbl.VerticalAnchorParent := vpTop;
         TitleLbl.Translation := Vector2(0, -6);
         FrameRect.InsertFront(TitleLbl);

         ValLbl := TCastleLabel.Create(DesignOwner);
         ValLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelRadarCoords');
         ValLbl.Caption := '004, 128';
         ValLbl.FontSize := 14;
         ValLbl.Color := Vector4(0.85, 0.90, 0.95, 1.0);
         ValLbl.HorizontalAnchorSelf := hpMiddle;
         ValLbl.HorizontalAnchorParent := hpMiddle;
         ValLbl.VerticalAnchorSelf := vpBottom;
         ValLbl.VerticalAnchorParent := vpBottom;
         ValLbl.Translation := Vector2(0, 6);
         FrameRect.InsertFront(ValLbl);

         SpawnedRoot := FrameRect;
       end;
    3: begin // Top-Center Boss Health Bar Banner
         FrameRect := TCastleRectangleControl.Create(DesignOwner);
         FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudBossHealthFrame');
         FrameRect.Width := Max(320.0, EffW * 2.0);
         FrameRect.Height := EffH;
         FrameRect.Color := FrameCol;
         FrameRect.Border.AllSides := 2;
         FrameRect.BorderColor := Vector4(0.90, 0.72, 0.25, 1.0);
         FrameRect.HorizontalAnchorSelf := hpMiddle;
         FrameRect.HorizontalAnchorParent := hpMiddle;
         FrameRect.VerticalAnchorSelf := vpTop;
         FrameRect.VerticalAnchorParent := vpTop;
         FrameRect.Translation := Vector2(0, -48);
         TargetParent.InsertFront(FrameRect);

         FillRect := TCastleRectangleControl.Create(DesignOwner);
         FillRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudBossHealthFill');
         FillRect.Width := FrameRect.Width - 8;
         FillRect.Height := EffH - 8;
         FillRect.Color := Vector4(0.88, 0.18, 0.22, 1.0);
         FillRect.HorizontalAnchorSelf := hpLeft;
         FillRect.HorizontalAnchorParent := hpLeft;
         FillRect.VerticalAnchorSelf := vpMiddle;
         FillRect.VerticalAnchorParent := vpMiddle;
         FillRect.Translation := Vector2(4, 0);
         FrameRect.InsertFront(FillRect);

         TitleLbl := TCastleLabel.Create(DesignOwner);
         TitleLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelBossTitle');
         TitleLbl.Caption := 'GUARDIAN OF THE CITADEL';
         TitleLbl.FontSize := 20;
         TitleLbl.Color := Vector4(1.0, 0.92, 0.72, 1.0);
         TitleLbl.HorizontalAnchorSelf := hpMiddle;
         TitleLbl.HorizontalAnchorParent := hpMiddle;
         TitleLbl.VerticalAnchorSelf := vpBottom;
         TitleLbl.VerticalAnchorParent := vpTop;
         TitleLbl.Translation := Vector2(0, 6);
         FrameRect.InsertFront(TitleLbl);

         SpawnedRoot := FrameRect;
       end;
    4: begin // Bottom-Center Interaction Prompt Pill
         FrameRect := TCastleRectangleControl.Create(DesignOwner);
         FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'HudInteractionPrompt');
         FrameRect.Width := Max(180.0, EffW);
         FrameRect.Height := Max(36.0, EffH);
         FrameRect.Color := FrameCol;
         FrameRect.Border.AllSides := 2;
         FrameRect.BorderColor := FillCol;
         FrameRect.HorizontalAnchorSelf := hpMiddle;
         FrameRect.HorizontalAnchorParent := hpMiddle;
         FrameRect.VerticalAnchorSelf := vpBottom;
         FrameRect.VerticalAnchorParent := vpBottom;
         FrameRect.Translation := Vector2(0, 72);
         TargetParent.InsertFront(FrameRect);

         ValLbl := TCastleLabel.Create(DesignOwner);
         ValLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelPromptAction');
         ValLbl.Caption := '[E] Interact / Examine';
         ValLbl.FontSize := 18;
         ValLbl.Color := Vector4(1, 1, 1, 1);
         ValLbl.HorizontalAnchorSelf := hpMiddle;
         ValLbl.HorizontalAnchorParent := hpMiddle;
         ValLbl.VerticalAnchorSelf := vpMiddle;
         ValLbl.VerticalAnchorParent := vpMiddle;
         FrameRect.InsertFront(ValLbl);

         SpawnedRoot := FrameRect;
       end;
  end;

  if SpawnedRoot <> nil then
  begin
    UpdateDesign;
    SetSelectedComponent(SpawnedRoot);
    ModifiedOutsideObjectInspector(
      Format('Create 2D HUD Widget (%s)', [SpawnedRoot.Name]),
      ucHigh);
  end;
end;

procedure TDesignFrame.ShowQuickHudElementsDialog;
var
  Dialog: TForm;
  LblPreset, LblColor, LblW, LblH: TLabel;
  ComboPreset, ComboColor: TComboBox;
  SpinW, SpinH: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (SelectedUserInterface = nil) and (not (FDesignRoot is TCastleUserInterface)) then
  begin
    ErrorBox('Select a 2D User Interface container or open a UI design first.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D HUD Bars, Crosshair & Minimap Frame Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 470;
    Dialog.Height := 290;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Left := 16;
    LblPreset.Top := 16;
    LblPreset.Caption := 'Gameplay 2D HUD Widget Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Left := 16;
    ComboPreset.Top := 38;
    ComboPreset.Width := 434;
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Player Health / Stamina / Mana Progress Bar (Top-Left)');
    ComboPreset.Items.Add('Center Screen Crosshair / Aim Reticle (4 Ticks + Dot)');
    ComboPreset.Items.Add('Corner Minimap / Radar Frame with Compass & Coords (Top-Right)');
    ComboPreset.Items.Add('Boss Health Bar Banner with Header Title (Top-Center)');
    ComboPreset.Items.Add('Interaction Prompt Pill "[E] Interact" (Bottom-Center)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblColor := TLabel.Create(Dialog);
    LblColor.Left := 16;
    LblColor.Top := 78;
    LblColor.Caption := 'HUD Accent / Fill Color Swatch:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Left := 16;
    ComboColor.Top := 100;
    ComboColor.Width := 434;
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Vitality Emerald Green');
    ComboColor.Items.Add('Stamina / Mana Azure Blue');
    ComboColor.Items.Add('Shield / XP Amber Gold');
    ComboColor.Items.Add('Crimson Health Red');
    ComboColor.ItemIndex := 0;
    ComboColor.Parent := Dialog;

    LblW := TLabel.Create(Dialog);
    LblW.Left := 16;
    LblW.Top := 142;
    LblW.Caption := 'Widget Width (px):';
    LblW.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.Left := 320;
    SpinW.Top := 138;
    SpinW.Width := 110;
    SpinW.MinValue := 32.0;
    SpinW.MaxValue := 2048.0;
    SpinW.Increment := 16.0;
    SpinW.DecimalPlaces := 0;
    SpinW.Value := 260.0;
    SpinW.Parent := Dialog;

    LblH := TLabel.Create(Dialog);
    LblH.Left := 16;
    LblH.Top := 178;
    LblH.Caption := 'Widget Height (px):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.Left := 320;
    SpinH.Top := 174;
    SpinH.Width := 110;
    SpinH.MinValue := 12.0;
    SpinH.MaxValue := 1024.0;
    SpinH.Increment := 4.0;
    SpinH.DecimalPlaces := 0;
    SpinH.Value := 32.0;
    SpinH.Parent := Dialog;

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
    BtnOk.Caption := 'Create HUD Widget';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickHudElements(
        ComboPreset.ItemIndex,
        ComboColor.ItemIndex,
        SpinW.Value,
        SpinH.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickHudElementsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickHudElements(0, 0, 260.0, 32.0)
  else
    ShowQuickHudElementsDialog;
end;

procedure TDesignFrame.ApplyQuickTerrainGenerator(const TerrainPreset: Integer;
  const TerrainSize, AmplitudeVal, FrequencyVal: Single;
  const SubdivCount, SeedVal: Integer; const HeightmapUrl: String;
  const AddStaticCollider: Boolean);
var
  ParentT: TCastleTransform;
  TerrainComp: TCastleTerrain;
  NoiseComp: TCastleTerrainNoise;
  ImgComp: TCastleTerrainImage;
  MeshCol: TCastleMeshCollider;
  RBody: TCastleRigidBody;
  ActualSize: Single;
  ActualSubdiv: Integer;
begin
  if DesignOwner = nil then Exit;

  ParentT := nil;
  TerrainComp := nil;
  if CurrentTransform is TCastleTerrain then
  begin
    TerrainComp := TCastleTerrain(CurrentTransform);
    ParentT := TerrainComp.Parent;
  end else
  if CurrentTransform <> nil then
    ParentT := CurrentTransform
  else
  if CurrentViewport <> nil then
    ParentT := CurrentViewport.Items
  else
  if FDesignRoot is TCastleTransform then
    ParentT := TCastleTransform(FDesignRoot);

  if (TerrainComp = nil) and (ParentT = nil) then
  begin
    ErrorBox('Open a 3D Transform or Viewport design before generating a 3D Terrain.');
    Exit;
  end;

  ActualSize := Max(10.0, TerrainSize);
  ActualSubdiv := Max(8, Min(512, SubdivCount));

  if TerrainComp = nil then
  begin
    TerrainComp := TCastleTerrain.Create(DesignOwner);
    TerrainComp.Name := ProposeComponentName(TCastleTerrain, DesignOwner);
    ParentT.Add(TerrainComp);
  end;

  TerrainComp.Size := Vector2(ActualSize, ActualSize);
  TerrainComp.Subdivisions := Vector2(ActualSubdiv, ActualSubdiv);
  TerrainComp.PreciseCollisions := true;

  if TerrainPreset = 4 then
  begin
    if TerrainComp.Data is TCastleTerrainImage then
      ImgComp := TCastleTerrainImage(TerrainComp.Data)
    else
    begin
      ImgComp := TCastleTerrainImage.Create(DesignOwner);
      ImgComp.Name := ProposeComponentName(TCastleTerrainImage, DesignOwner);
    end;
    ImgComp.Url := Trim(HeightmapUrl);
    ImgComp.MinLevel := 0.0;
    ImgComp.MaxLevel := Max(1.0, AmplitudeVal);
    TerrainComp.Data := ImgComp;
    TerrainComp.Height1 := AmplitudeVal * 0.35;
    TerrainComp.Height2 := AmplitudeVal * 0.75;
    TerrainComp.SteepEmphasize := 2.0;
    TerrainComp.Layer1.Color := Vector3(0.28, 0.52, 0.24);
    TerrainComp.Layer2.Color := Vector3(0.42, 0.38, 0.34);
    TerrainComp.Layer3.Color := Vector3(0.82, 0.85, 0.88);
    TerrainComp.Layer4.Color := Vector3(0.32, 0.30, 0.28);
  end else
  begin
    if TerrainComp.Data is TCastleTerrainNoise then
      NoiseComp := TCastleTerrainNoise(TerrainComp.Data)
    else
    begin
      NoiseComp := TCastleTerrainNoise.Create(DesignOwner);
      NoiseComp.Name := ProposeComponentName(TCastleTerrainNoise, DesignOwner);
    end;
    NoiseComp.Amplitude := Max(0.5, AmplitudeVal);
    NoiseComp.Frequency := Max(0.002, FrequencyVal);
    NoiseComp.Seed := Cardinal(Max(0, SeedVal));
    NoiseComp.Interpolation := niCosine;

    case TerrainPreset of
      0: // Gentle Rolling Hills (Grassland / Rock / Snow)
        begin
          NoiseComp.Octaves := 4.0;
          NoiseComp.Smoothness := 2.2;
          NoiseComp.Heterogeneous := 0.5;
          TerrainComp.Height1 := AmplitudeVal * 0.35;
          TerrainComp.Height2 := AmplitudeVal * 0.75;
          TerrainComp.SteepEmphasize := 2.0;
          TerrainComp.Layer1.Color := Vector3(0.26, 0.54, 0.22); // Low flat grass
          TerrainComp.Layer2.Color := Vector3(0.44, 0.39, 0.33); // Low steep dirt/cliff
          TerrainComp.Layer3.Color := Vector3(0.62, 0.68, 0.45); // High flat meadow/snow
          TerrainComp.Layer4.Color := Vector3(0.36, 0.36, 0.38); // High steep rock
        end;
      1: // Rugged Alpine Mountains (Granite / Snow Peaks)
        begin
          NoiseComp.Octaves := 6.0;
          NoiseComp.Smoothness := 1.8;
          NoiseComp.Heterogeneous := 0.85;
          TerrainComp.Height1 := AmplitudeVal * 0.30;
          TerrainComp.Height2 := AmplitudeVal * 0.65;
          TerrainComp.SteepEmphasize := 3.0;
          TerrainComp.Layer1.Color := Vector3(0.22, 0.42, 0.24); // Alpine valley pine green
          TerrainComp.Layer2.Color := Vector3(0.38, 0.37, 0.36); // Steep granite
          TerrainComp.Layer3.Color := Vector3(0.92, 0.95, 0.98); // Snow cap
          TerrainComp.Layer4.Color := Vector3(0.30, 0.32, 0.36); // Dark slate cliff
        end;
      2: // Desert Sand Dunes
        begin
          NoiseComp.Octaves := 2.5;
          NoiseComp.Smoothness := 2.8;
          NoiseComp.Heterogeneous := 0.2;
          NoiseComp.Blur := true;
          TerrainComp.Height1 := AmplitudeVal * 0.40;
          TerrainComp.Height2 := AmplitudeVal * 0.80;
          TerrainComp.SteepEmphasize := 1.6;
          TerrainComp.Layer1.Color := Vector3(0.84, 0.68, 0.42); // Golden sand
          TerrainComp.Layer2.Color := Vector3(0.72, 0.52, 0.30); // Shaded dune slope
          TerrainComp.Layer3.Color := Vector3(0.92, 0.80, 0.55); // Sunlit dune crest
          TerrainComp.Layer4.Color := Vector3(0.64, 0.44, 0.26); // Sandstone outcrop
        end;
      else // 3: Volcanic / Alien Crater Badlands
        begin
          NoiseComp.Octaves := 5.0;
          NoiseComp.Smoothness := 1.65;
          NoiseComp.Heterogeneous := 0.75;
          TerrainComp.Height1 := AmplitudeVal * 0.25;
          TerrainComp.Height2 := AmplitudeVal * 0.70;
          TerrainComp.SteepEmphasize := 2.6;
          TerrainComp.Layer1.Color := Vector3(0.85, 0.28, 0.08); // Lava / ember basin
          TerrainComp.Layer2.Color := Vector3(0.18, 0.16, 0.18); // Obsidian wall
          TerrainComp.Layer3.Color := Vector3(0.28, 0.26, 0.30); // Ash plateau
          TerrainComp.Layer4.Color := Vector3(0.14, 0.12, 0.14); // Basalt crag
        end;
    end;
    TerrainComp.Data := NoiseComp;
  end;

  if AddStaticCollider then
  begin
    MeshCol := TerrainComp.FindBehavior(TCastleMeshCollider) as TCastleMeshCollider;
    if MeshCol = nil then
    begin
      MeshCol := TCastleMeshCollider.Create(DesignOwner);
      MeshCol.Name := ProposeComponentName(TCastleMeshCollider, DesignOwner);
      TerrainComp.AddBehavior(MeshCol);
    end;
    MeshCol.Mesh := TerrainComp;

    RBody := TerrainComp.FindBehavior(TCastleRigidBody) as TCastleRigidBody;
    if RBody = nil then
    begin
      RBody := TCastleRigidBody.Create(DesignOwner);
      RBody.Name := ProposeComponentName(TCastleRigidBody, DesignOwner);
      TerrainComp.AddBehavior(RBody);
    end;
    RBody.Dynamic := false;
  end;

  UpdateDesign;
  SetSelectedComponent(TerrainComp);
  ModifiedOutsideObjectInspector(
    Format('Generate 3D Terrain (%s, %.0fx%.0f, Subdiv %d)',
      [TerrainComp.Name, ActualSize, ActualSize, ActualSubdiv]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickTerrainGeneratorDialog;
var
  Dialog: TForm;
  LblPreset, LblSize, LblSubdiv, LblAmp, LblFreq, LblSeed, LblUrl: TLabel;
  ComboPreset: TComboBox;
  SpinSize, SpinAmp, SpinFreq: TFloatSpinEdit;
  SpinSubdiv, SpinSeed: TSpinEdit;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  CheckCollider: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Procedural & Heightmap Terrain Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Terrain Biome / Height Source Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Gentle Rolling Hills (Grassland / Rock / Meadow)');
    ComboPreset.Items.Add('Rugged Alpine Mountains (Steep Granite / Snow Peaks)');
    ComboPreset.Items.Add('Desert Sand Dunes (Smooth Wind-Swept Dunes)');
    ComboPreset.Items.Add('Volcanic / Alien Crater Badlands (Basalt / Ember Basin)');
    ComboPreset.Items.Add('Heightmap Image Terrain (TCastleTerrainImage from URL)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Terrain World Size (X and Z Span in Meters):';
    LblSize.Parent := Dialog;

    SpinSize := TFloatSpinEdit.Create(Dialog);
    SpinSize.MinValue := 10.0;
    SpinSize.MaxValue := 5000.0;
    SpinSize.Increment := 20.0;
    SpinSize.DecimalPlaces := 1;
    SpinSize.Value := 100.0;
    SpinSize.Parent := Dialog;

    LblSubdiv := TLabel.Create(Dialog);
    LblSubdiv.Caption := 'Mesh Subdivisions (Grid Resolution X and Z):';
    LblSubdiv.Parent := Dialog;

    SpinSubdiv := TSpinEdit.Create(Dialog);
    SpinSubdiv.MinValue := 8;
    SpinSubdiv.MaxValue := 512;
    SpinSubdiv.Increment := 16;
    SpinSubdiv.Value := 64;
    SpinSubdiv.Parent := Dialog;

    LblAmp := TLabel.Create(Dialog);
    LblAmp.Caption := 'Height Amplitude / Max Elevation (Y Meters):';
    LblAmp.Parent := Dialog;

    SpinAmp := TFloatSpinEdit.Create(Dialog);
    SpinAmp.MinValue := 0.5;
    SpinAmp.MaxValue := 500.0;
    SpinAmp.Increment := 2.0;
    SpinAmp.DecimalPlaces := 1;
    SpinAmp.Value := 10.0;
    SpinAmp.Parent := Dialog;

    LblFreq := TLabel.Create(Dialog);
    LblFreq.Caption := 'Noise Frequency (Hill Density, e.g. 0.04):';
    LblFreq.Parent := Dialog;

    SpinFreq := TFloatSpinEdit.Create(Dialog);
    SpinFreq.MinValue := 0.002;
    SpinFreq.MaxValue := 1.0;
    SpinFreq.Increment := 0.005;
    SpinFreq.DecimalPlaces := 3;
    SpinFreq.Value := 0.040;
    SpinFreq.Parent := Dialog;

    LblSeed := TLabel.Create(Dialog);
    LblSeed.Caption := 'Random Seed (Integer >= 0):';
    LblSeed.Parent := Dialog;

    SpinSeed := TSpinEdit.Create(Dialog);
    SpinSeed.MinValue := 0;
    SpinSeed.MaxValue := 999999;
    SpinSeed.Value := 42;
    SpinSeed.Parent := Dialog;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Heightmap Image URL (Used for Heightmap Image Preset):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    EditUrl.Text := '';
    EditUrl.TextHint := 'castle-data:/terrains/heightmap.png';
    EditUrl.Parent := UrlPanel;

    CheckCollider := TCheckBox.Create(Dialog);
    CheckCollider.Caption := 'Attach Static Mesh Collider (TCastleMeshCollider + TCastleRigidBody)';
    CheckCollider.Checked := true;
    CheckCollider.Parent := Dialog;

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
    BtnOk.Caption := 'Generate Terrain';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Heightmap Image File';
              OpenDlg.Filter := 'Image Files (*.png;*.jpg;*.jpeg;*.webp;*.dds;*.ktx)|*.png;*.jpg;*.jpeg;*.webp;*.dds;*.ktx|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if Trim(EditUrl.Text) <> '' then
                OpenDlg.Url := Trim(EditUrl.Text);
              if OpenDlg.Execute then
              begin
                EditUrl.Text := OpenDlg.Url;
                ComboPreset.ItemIndex := 4;
              end;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickTerrainGenerator(
              ComboPreset.ItemIndex,
              SpinSize.Value,
              SpinAmp.Value,
              SpinFreq.Value,
              SpinSubdiv.Value,
              SpinSeed.Value,
              EditUrl.Text,
              CheckCollider.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickTerrainGeneratorClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickTerrainGenerator(0, 100.0, 10.0, 0.04, 64, 42, '', true)
  else
    ShowQuickTerrainGeneratorDialog;
end;

procedure TDesignFrame.ApplyLivingAiBehavior(const RolePreset: Integer;
  const MaxLifeVal, MoveSpeedVal, AttackDistVal, SmellDistVal: Single;
  const AnimIdle, AnimMove, AnimAttack, AnimDie: String;
  const LinkPrimaryAsEnemy: Boolean);
var
  SelectedList, TargetTransforms: TComponentList;
  SelectedCount, I, AppliedCount: Integer;
  T, PrimaryT: TCastleTransform;
  LivingBeh, PrimaryLiving: TCastleLiving;
  MoveAtk: TCastleMoveAttack;
begin
  if DesignOwner = nil then Exit;

  TargetTransforms := TComponentList.Create(false);
  try
    GetSelected(SelectedList, SelectedCount, false);
    try
      if SelectedList <> nil then
        for I := 0 to SelectedList.Count - 1 do
          if (SelectedList[I] is TCastleTransform) and
             (not IsComponentLocked(SelectedList[I])) then
            TargetTransforms.Add(SelectedList[I]);
    finally
      FreeAndNil(SelectedList);
    end;

    if (TargetTransforms.Count = 0) and (CurrentTransform <> nil) and
       (not IsComponentLocked(CurrentTransform)) then
      TargetTransforms.Add(CurrentTransform);

    if TargetTransforms.Count = 0 then
    begin
      ErrorBox('Select one or more TCastleTransform objects to attach Living / AI Combat Behaviors.');
      Exit;
    end;

    PrimaryT := TCastleTransform(TargetTransforms[0]);
    PrimaryLiving := PrimaryT.FindBehavior(TCastleLiving) as TCastleLiving;
    if (PrimaryLiving = nil) and LinkPrimaryAsEnemy and (TargetTransforms.Count >= 2) then
    begin
      PrimaryLiving := TCastleLiving.Create(DesignOwner);
      PrimaryLiving.Name := ProposeComponentName(TCastleLiving, DesignOwner);
      PrimaryLiving.MaxLife := 100.0;
      PrimaryLiving.Life := 100.0;
      PrimaryT.AddBehavior(PrimaryLiving);
    end;

    AppliedCount := 0;
    for I := 0 to TargetTransforms.Count - 1 do
    begin
      T := TCastleTransform(TargetTransforms[I]);
      // If 2+ selected and LinkPrimaryAsEnemy is true, T[0] is the Player/Target and T[1..N-1] are the AI NPCs
      if LinkPrimaryAsEnemy and (TargetTransforms.Count >= 2) and (I = 0) then
        Continue;

      LivingBeh := T.FindBehavior(TCastleLiving) as TCastleLiving;
      if LivingBeh = nil then
      begin
        LivingBeh := TCastleLiving.Create(DesignOwner);
        LivingBeh.Name := ProposeComponentName(TCastleLiving, DesignOwner);
        T.AddBehavior(LivingBeh);
      end;
      LivingBeh.MaxLife := Max(1.0, MaxLifeVal);
      LivingBeh.Life := LivingBeh.MaxLife;

      if RolePreset > 0 then
      begin
        MoveAtk := T.FindBehavior(TCastleMoveAttack) as TCastleMoveAttack;
        if MoveAtk = nil then
        begin
          MoveAtk := TCastleMoveAttack.Create(DesignOwner);
          MoveAtk.Name := ProposeComponentName(TCastleMoveAttack, DesignOwner);
          T.AddBehavior(MoveAtk);
        end;

        MoveAtk.MoveSpeed := Max(0.0, MoveSpeedVal);
        MoveAtk.SmellDistance := Max(0.0, SmellDistVal);
        if Trim(AnimIdle) <> '' then MoveAtk.AnimationIdle := Trim(AnimIdle);
        if Trim(AnimMove) <> '' then MoveAtk.AnimationMove := Trim(AnimMove);
        if Trim(AnimDie) <> '' then MoveAtk.AnimationDie := Trim(AnimDie);

        case RolePreset of
          1: // Melee Chaser Enemy NPC
            begin
              MoveAtk.AttackMaxDistance := Max(0.5, AttackDistVal);
              MoveAtk.PreferredDistance := Max(0.5, AttackDistVal * 0.85);
              MoveAtk.RunAwayLife := 0.2;
              MoveAtk.RunAwayDistance := 10.0;
              if Trim(AnimAttack) <> '' then MoveAtk.AnimationAttack := Trim(AnimAttack);
            end;
          2: // Ranged / Turret Enemy NPC
            begin
              MoveAtk.FireMissileMaxDistance := Max(2.0, AttackDistVal);
              MoveAtk.PreferredDistance := Max(1.0, AttackDistVal * 0.65);
              MoveAtk.RunAwayLife := 0.35;
              MoveAtk.RunAwayDistance := 12.0;
              if Trim(AnimAttack) <> '' then MoveAtk.AnimationFireMissile := Trim(AnimAttack);
            end;
          3: // Boss / Heavy Tank NPC
            begin
              MoveAtk.AttackMaxDistance := Max(1.0, AttackDistVal);
              MoveAtk.PreferredDistance := Max(1.0, AttackDistVal * 0.8);
              MoveAtk.RunAwayLife := 0.0; // Never flees
              if Trim(AnimAttack) <> '' then MoveAtk.AnimationAttack := Trim(AnimAttack);
            end;
          4: // Timid / Fleeing Critter
            begin
              MoveAtk.RunAwayLife := 1.0; // Always flees when enemy approaches
              MoveAtk.RunAwayDistance := Max(5.0, AttackDistVal);
              MoveAtk.PreferredDistance := Max(5.0, AttackDistVal);
            end;
        end;

        if LinkPrimaryAsEnemy and (PrimaryLiving <> nil) and (PrimaryLiving <> LivingBeh) then
          MoveAtk.Enemy := PrimaryLiving;
      end;

      Inc(AppliedCount);
    end;

    UpdateDesign;
    ModifiedOutsideObjectInspector(
      Format('Setup Living / AI Combat Behavior on %d Transform(s)', [AppliedCount]),
      ucHigh);
  finally
    FreeAndNil(TargetTransforms);
  end;
end;

procedure TDesignFrame.ShowLivingAiBehaviorDialog;
var
  Dialog: TForm;
  LblRole, LblLife, LblSpeed, LblDist, LblSmell, LblAnims: TLabel;
  ComboRole: TComboBox;
  SpinLife, SpinSpeed, SpinDist, SpinSmell: TFloatSpinEdit;
  EditIdle, EditMove, EditAttack, EditDie: TEdit;
  CheckLinkEnemy: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Living Creature & AI Combat Behavior Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 6;
    Dialog.Constraints.MinWidth := 460;

    LblRole := TLabel.Create(Dialog);
    LblRole.Caption := 'Character / AI Role Preset:';
    LblRole.Parent := Dialog;

    ComboRole := TComboBox.Create(Dialog);
    ComboRole.Style := csDropDownList;
    ComboRole.Items.Add('Player / Friendly Character (TCastleLiving Only)');
    ComboRole.Items.Add('Melee Chaser Enemy NPC (TCastleLiving + TCastleMoveAttack)');
    ComboRole.Items.Add('Ranged / Missile Enemy NPC (TCastleLiving + TCastleMoveAttack)');
    ComboRole.Items.Add('Boss / Heavy Tank NPC (High Life, Never Flees)');
    ComboRole.Items.Add('Timid / Fleeing Critter (Always Runs Away From Enemy)');
    ComboRole.ItemIndex := 1;
    ComboRole.Parent := Dialog;

    LblLife := TLabel.Create(Dialog);
    LblLife.Caption := 'MaxLife & Initial Life (Hit Points):';
    LblLife.Parent := Dialog;

    SpinLife := TFloatSpinEdit.Create(Dialog);
    SpinLife.MinValue := 1.0;
    SpinLife.MaxValue := 100000.0;
    SpinLife.Increment := 25.0;
    SpinLife.DecimalPlaces := 0;
    SpinLife.Value := 100.0;
    SpinLife.Parent := Dialog;

    LblSpeed := TLabel.Create(Dialog);
    LblSpeed.Caption := 'AI MoveSpeed (Units / Sec):';
    LblSpeed.Parent := Dialog;

    SpinSpeed := TFloatSpinEdit.Create(Dialog);
    SpinSpeed.MinValue := 0.0;
    SpinSpeed.MaxValue := 100.0;
    SpinSpeed.Increment := 0.5;
    SpinSpeed.DecimalPlaces := 1;
    SpinSpeed.Value := 4.0;
    SpinSpeed.Parent := Dialog;

    LblDist := TLabel.Create(Dialog);
    LblDist.Caption := 'Attack / Missile / Flee Range (Meters):';
    LblDist.Parent := Dialog;

    SpinDist := TFloatSpinEdit.Create(Dialog);
    SpinDist.MinValue := 0.5;
    SpinDist.MaxValue := 500.0;
    SpinDist.Increment := 1.0;
    SpinDist.DecimalPlaces := 1;
    SpinDist.Value := 2.5;
    SpinDist.Parent := Dialog;

    LblSmell := TLabel.Create(Dialog);
    LblSmell.Caption := '360° Detection / Smell Distance (Meters):';
    LblSmell.Parent := Dialog;

    SpinSmell := TFloatSpinEdit.Create(Dialog);
    SpinSmell.MinValue := 0.0;
    SpinSmell.MaxValue := 500.0;
    SpinSmell.Increment := 2.0;
    SpinSmell.DecimalPlaces := 1;
    SpinSmell.Value := 12.0;
    SpinSmell.Parent := Dialog;

    LblAnims := TLabel.Create(Dialog);
    LblAnims.Caption := 'Animation Names (Idle / Move / Attack / Die):';
    LblAnims.Parent := Dialog;

    EditIdle := TEdit.Create(Dialog);
    EditIdle.Text := 'idle';
    EditIdle.TextHint := 'Idle Animation (e.g. idle)';
    EditIdle.Parent := Dialog;

    EditMove := TEdit.Create(Dialog);
    EditMove.Text := 'move';
    EditMove.TextHint := 'Move Animation (e.g. walk, run, move)';
    EditMove.Parent := Dialog;

    EditAttack := TEdit.Create(Dialog);
    EditAttack.Text := 'attack';
    EditAttack.TextHint := 'Attack / Shoot Animation (e.g. attack, shoot)';
    EditAttack.Parent := Dialog;

    EditDie := TEdit.Create(Dialog);
    EditDie.Text := 'die';
    EditDie.TextHint := 'Die Animation (e.g. die)';
    EditDie.Parent := Dialog;

    CheckLinkEnemy := TCheckBox.Create(Dialog);
    CheckLinkEnemy.Caption := 'If 2+ Transforms Selected: Set 1st Selected as Enemy Target of Others';
    CheckLinkEnemy.Checked := true;
    CheckLinkEnemy.Parent := Dialog;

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
    BtnOk.Caption := 'Apply AI Setup';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyLivingAiBehavior(
        ComboRole.ItemIndex,
        SpinLife.Value,
        SpinSpeed.Value,
        SpinDist.Value,
        SpinSmell.Value,
        EditIdle.Text,
        EditMove.Text,
        EditAttack.Text,
        EditDie.Text,
        CheckLinkEnemy.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemLivingAiSetupClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyLivingAiBehavior(1, 100.0, 4.0, 2.5, 12.0, 'idle', 'move', 'attack', 'die', true)
  else
    ShowLivingAiBehaviorDialog;
end;

procedure TDesignFrame.ApplyQuickGameScreenTemplate(const ScreenPreset, ThemePreset: Integer;
  const ScreenTitle: String);
var
  ParentUI: TCastleUserInterface;
  ScreenRoot, CardRect, PortraitRect, SlotRect: TCastleRectangleControl;
  LblTitle, LblSub, LblBody: TCastleLabel;
  Btn: TCastleButton;
  Chk: TCastleCheckBox;
  BgCol, CardCol, AccentCol, TextCol: TCastleColor;
  I, Row, Col: Integer;
  ActualTitle: String;
  BtnCaptions: array [0..3] of String;
begin
  if DesignOwner = nil then Exit;

  ParentUI := SelectedUserInterface;
  if (ParentUI = nil) and (FDesignRoot is TCastleUserInterface) then
    ParentUI := TCastleUserInterface(FDesignRoot);
  if ParentUI = nil then
  begin
    ErrorBox('Select a 2D User Interface container (or open a .castle-user-interface design) first.');
    Exit;
  end;

  case ThemePreset of
    1: // Sci-Fi Cyan
      begin
        BgCol := Vector4(0.03, 0.07, 0.12, 0.90);
        CardCol := Vector4(0.06, 0.14, 0.22, 0.95);
        AccentCol := Vector4(0.15, 0.78, 0.96, 1.0);
        TextCol := Vector4(0.90, 0.98, 1.0, 1.0);
      end;
    2: // Medieval Gold & Parchment Dark
      begin
        BgCol := Vector4(0.09, 0.07, 0.05, 0.92);
        CardCol := Vector4(0.16, 0.12, 0.08, 0.96);
        AccentCol := Vector4(0.92, 0.74, 0.26, 1.0);
        TextCol := Vector4(0.98, 0.94, 0.84, 1.0);
      end;
    3: // Crimson Dark
      begin
        BgCol := Vector4(0.09, 0.03, 0.04, 0.92);
        CardCol := Vector4(0.18, 0.06, 0.08, 0.96);
        AccentCol := Vector4(0.92, 0.24, 0.28, 1.0);
        TextCol := Vector4(0.98, 0.92, 0.92, 1.0);
      end;
    else // 0: Modern Dark Slate
      begin
        BgCol := Vector4(0.06, 0.08, 0.11, 0.88);
        CardCol := Vector4(0.12, 0.15, 0.20, 0.96);
        AccentCol := Vector4(0.28, 0.62, 0.96, 1.0);
        TextCol := Vector4(0.95, 0.97, 1.0, 1.0);
      end;
  end;

  ActualTitle := Trim(ScreenTitle);
  if ActualTitle = '' then
    ActualTitle := 'CASTLE GAME';

  ScreenRoot := TCastleRectangleControl.Create(DesignOwner);
  ParentUI.InsertFront(ScreenRoot);

  case ScreenPreset of
    0: // Main Title Menu Screen
      begin
        ScreenRoot.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        ScreenRoot.FullSize := true;
        ScreenRoot.Color := BgCol;

        LblTitle := TCastleLabel.Create(DesignOwner);
        LblTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblTitle.Caption := ActualTitle;
        LblTitle.FontSize := 54;
        LblTitle.Color := AccentCol;
        LblTitle.Anchor(hpMiddle, 0);
        LblTitle.Anchor(vpTop, -110);
        ScreenRoot.InsertFront(LblTitle);

        LblSub := TCastleLabel.Create(DesignOwner);
        LblSub.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblSub.Caption := 'PRESS PLAY TO BEGIN';
        LblSub.FontSize := 20;
        LblSub.Color := TextCol;
        LblSub.Anchor(hpMiddle, 0);
        LblSub.Anchor(vpTop, -180);
        ScreenRoot.InsertFront(LblSub);

        BtnCaptions[0] := 'Play Game';
        BtnCaptions[1] := 'Options';
        BtnCaptions[2] := 'Credits';
        BtnCaptions[3] := 'Quit to Desktop';
        for I := 0 to 3 do
        begin
          Btn := TCastleButton.Create(DesignOwner);
          Btn.Name := ProposeComponentName(TCastleButton, DesignOwner);
          Btn.Caption := BtnCaptions[I];
          Btn.AutoSize := false;
          Btn.Width := 320;
          Btn.Height := 54;
          Btn.CustomBackground := true;
          Btn.CustomBackgroundNormal.Color := CardCol;
          Btn.CustomTextColorUse := true;
          Btn.CustomTextColor := TextCol;
          Btn.Anchor(hpMiddle, 0);
          Btn.Anchor(vpMiddle, 70 - I * 68);
          ScreenRoot.InsertFront(Btn);
        end;
      end;

    1: // Pause Overlay Modal
      begin
        ScreenRoot.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        ScreenRoot.FullSize := true;
        ScreenRoot.Color := Vector4(0.0, 0.0, 0.0, 0.65);

        CardRect := TCastleRectangleControl.Create(DesignOwner);
        CardRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        CardRect.Width := 420;
        CardRect.Height := 360;
        CardRect.Color := CardCol;
        CardRect.Anchor(hpMiddle, 0);
        CardRect.Anchor(vpMiddle, 0);
        ScreenRoot.InsertFront(CardRect);

        LblTitle := TCastleLabel.Create(DesignOwner);
        LblTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblTitle.Caption := 'GAME PAUSED';
        LblTitle.FontSize := 32;
        LblTitle.Color := AccentCol;
        LblTitle.Anchor(hpMiddle, 0);
        LblTitle.Anchor(vpTop, -28);
        CardRect.InsertFront(LblTitle);

        BtnCaptions[0] := 'Resume Game';
        BtnCaptions[1] := 'Restart Level';
        BtnCaptions[2] := 'Settings';
        BtnCaptions[3] := 'Quit to Main Menu';
        for I := 0 to 3 do
        begin
          Btn := TCastleButton.Create(DesignOwner);
          Btn.Name := ProposeComponentName(TCastleButton, DesignOwner);
          Btn.Caption := BtnCaptions[I];
          Btn.AutoSize := false;
          Btn.Width := 300;
          Btn.Height := 48;
          Btn.Anchor(hpMiddle, 0);
          Btn.Anchor(vpTop, -96 - I * 60);
          CardRect.InsertFront(Btn);
        end;
      end;

    2: // RPG / Adventure Dialogue Box
      begin
        ScreenRoot.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        ScreenRoot.Width := 920;
        ScreenRoot.Height := 220;
        ScreenRoot.Color := CardCol;
        ScreenRoot.Anchor(hpMiddle, 0);
        ScreenRoot.Anchor(vpBottom, 24);

        PortraitRect := TCastleRectangleControl.Create(DesignOwner);
        PortraitRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        PortraitRect.Width := 160;
        PortraitRect.Height := 160;
        PortraitRect.Color := AccentCol;
        PortraitRect.Anchor(hpLeft, 24);
        PortraitRect.Anchor(vpMiddle, 0);
        ScreenRoot.InsertFront(PortraitRect);

        LblTitle := TCastleLabel.Create(DesignOwner);
        LblTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblTitle.Caption := ActualTitle;
        LblTitle.FontSize := 24;
        LblTitle.Color := AccentCol;
        LblTitle.Anchor(hpLeft, 208);
        LblTitle.Anchor(vpTop, -22);
        ScreenRoot.InsertFront(LblTitle);

        LblBody := TCastleLabel.Create(DesignOwner);
        LblBody.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblBody.Caption := '"Traveler, the ancient gates ahead are sealed. Choose your path wisely."';
        LblBody.MaxWidth := 680;
        LblBody.FontSize := 19;
        LblBody.Color := TextCol;
        LblBody.Anchor(hpLeft, 208);
        LblBody.Anchor(vpTop, -64);
        ScreenRoot.InsertFront(LblBody);

        Btn := TCastleButton.Create(DesignOwner);
        Btn.Name := ProposeComponentName(TCastleButton, DesignOwner);
        Btn.Caption := '1. Ask about the key';
        Btn.AutoSize := false;
        Btn.Width := 320;
        Btn.Height := 40;
        Btn.Anchor(hpLeft, 208);
        Btn.Anchor(vpBottom, 20);
        ScreenRoot.InsertFront(Btn);

        Btn := TCastleButton.Create(DesignOwner);
        Btn.Name := ProposeComponentName(TCastleButton, DesignOwner);
        Btn.Caption := '2. Leave immediately';
        Btn.AutoSize := false;
        Btn.Width := 320;
        Btn.Height := 40;
        Btn.Anchor(hpLeft, 548);
        Btn.Anchor(vpBottom, 20);
        ScreenRoot.InsertFront(Btn);
      end;

    3: // Settings / Options Screen
      begin
        ScreenRoot.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        ScreenRoot.FullSize := true;
        ScreenRoot.Color := BgCol;

        CardRect := TCastleRectangleControl.Create(DesignOwner);
        CardRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        CardRect.Width := 560;
        CardRect.Height := 420;
        CardRect.Color := CardCol;
        CardRect.Anchor(hpMiddle, 0);
        CardRect.Anchor(vpMiddle, 0);
        ScreenRoot.InsertFront(CardRect);

        LblTitle := TCastleLabel.Create(DesignOwner);
        LblTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblTitle.Caption := 'SETTINGS & OPTIONS';
        LblTitle.FontSize := 30;
        LblTitle.Color := AccentCol;
        LblTitle.Anchor(hpMiddle, 0);
        LblTitle.Anchor(vpTop, -24);
        CardRect.InsertFront(LblTitle);

        BtnCaptions[0] := 'Fullscreen Display';
        BtnCaptions[1] := 'Enable VSync';
        BtnCaptions[2] := 'Enable Spatial Audio & Music';
        BtnCaptions[3] := 'Show Performance FPS Counter';
        for I := 0 to 3 do
        begin
          Chk := TCastleCheckBox.Create(DesignOwner);
          Chk.Name := ProposeComponentName(TCastleCheckBox, DesignOwner);
          Chk.Caption := BtnCaptions[I];
          Chk.Checked := I < 3;
          Chk.TextColor := TextCol;
          Chk.CheckboxColor := AccentCol;
          Chk.Anchor(hpLeft, 64);
          Chk.Anchor(vpTop, -100 - I * 52);
          CardRect.InsertFront(Chk);
        end;

        Btn := TCastleButton.Create(DesignOwner);
        Btn.Name := ProposeComponentName(TCastleButton, DesignOwner);
        Btn.Caption := 'Apply & Close';
        Btn.AutoSize := false;
        Btn.Width := 220;
        Btn.Height := 46;
        Btn.Anchor(hpMiddle, 0);
        Btn.Anchor(vpBottom, 24);
        CardRect.InsertFront(Btn);
      end;

    else // 4: Grid Inventory / Loot Window (4x3 Slot Grid)
      begin
        ScreenRoot.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        ScreenRoot.Width := 480;
        ScreenRoot.Height := 430;
        ScreenRoot.Color := CardCol;
        ScreenRoot.Anchor(hpMiddle, 0);
        ScreenRoot.Anchor(vpMiddle, 0);

        LblTitle := TCastleLabel.Create(DesignOwner);
        LblTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner);
        LblTitle.Caption := 'INVENTORY';
        LblTitle.FontSize := 28;
        LblTitle.Color := AccentCol;
        LblTitle.Anchor(hpMiddle, 0);
        LblTitle.Anchor(vpTop, -20);
        ScreenRoot.InsertFront(LblTitle);

        for Row := 0 to 2 do
          for Col := 0 to 3 do
          begin
            SlotRect := TCastleRectangleControl.Create(DesignOwner);
            SlotRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
            SlotRect.Width := 92;
            SlotRect.Height := 92;
            SlotRect.Color := BgCol;
            SlotRect.Border.AllSides := 2;
            SlotRect.BorderColor := AccentCol;
            SlotRect.Anchor(hpLeft, 36 + Col * 104);
            SlotRect.Anchor(vpTop, -76 - Row * 104);
            ScreenRoot.InsertFront(SlotRect);
          end;
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(ScreenRoot);
  ModifiedOutsideObjectInspector(
    Format('Generate 2D Game Screen Template (%s)', [ScreenRoot.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickGameScreenTemplateDialog;
var
  Dialog: TForm;
  LblPreset, LblTheme, LblTitle: TLabel;
  ComboPreset, ComboTheme: TComboBox;
  EditTitle: TEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Full-Screen Game Menu & Dialogue Screen Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 460;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Game Screen / Overlay Template:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Main Title Menu Screen (Title + Play / Options / Credits / Quit)');
    ComboPreset.Items.Add('Pause Overlay Modal (Dimmed Backdrop + Centered Pause Card)');
    ComboPreset.Items.Add('RPG / Adventure Dialogue Box (Portrait + Speaker + Text + 2 Choices)');
    ComboPreset.Items.Add('Settings / Options Screen (Audio / Display Checkboxes + Apply Button)');
    ComboPreset.Items.Add('Grid Inventory / Loot Window (Header + 4x3 Item Slot Grid)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblTheme := TLabel.Create(Dialog);
    LblTheme.Caption := 'Color Theme Palette:';
    LblTheme.Parent := Dialog;

    ComboTheme := TComboBox.Create(Dialog);
    ComboTheme.Style := csDropDownList;
    ComboTheme.Items.Add('Modern Dark Slate (Blue Accent)');
    ComboTheme.Items.Add('Sci-Fi Cyan Hologram');
    ComboTheme.Items.Add('Medieval Gold & Dark Parchment');
    ComboTheme.Items.Add('Crimson Dark');
    ComboTheme.ItemIndex := 0;
    ComboTheme.Parent := Dialog;

    LblTitle := TLabel.Create(Dialog);
    LblTitle.Caption := 'Game Title / Speaker Name Caption:';
    LblTitle.Parent := Dialog;

    EditTitle := TEdit.Create(Dialog);
    EditTitle.Text := 'CASTLE GAME';
    EditTitle.Parent := Dialog;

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
    BtnOk.Caption := 'Generate Screen';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickGameScreenTemplate(
        ComboPreset.ItemIndex,
        ComboTheme.ItemIndex,
        EditTitle.Text);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemGameScreenTemplateClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickGameScreenTemplate(0, 0, 'CASTLE GAME')
  else
    ShowQuickGameScreenTemplateDialog;
end;

procedure TDesignFrame.ApplyMultiViewportSetup(const LayoutPreset: Integer;
  const OverlayWidth, OverlayHeight, CamHeight: Single);
var
  PrimaryVP, SecVP: TCastleViewport;
  ParentUI: TCastleUserInterface;
  FrameRect: TCastleRectangleControl;
  SecCam: TCastleCamera;
begin
  if DesignOwner = nil then Exit;
  PrimaryVP := CurrentViewport;
  if (PrimaryVP = nil) or (not (FDesignRoot is TCastleUserInterface)) then
  begin
    ErrorBox('Open a .castle-user-interface design containing a TCastleViewport first.');
    Exit;
  end;

  ParentUI := PrimaryVP.Parent;
  if ParentUI = nil then
    ParentUI := TCastleUserInterface(FDesignRoot);

  SecCam := TCastleCamera.Create(DesignOwner);
  SecCam.Name := ProposeComponentName(TCastleCamera, DesignOwner);
  PrimaryVP.Items.Add(SecCam);

  SecVP := TCastleViewport.Create(DesignOwner);
  SecVP.Name := ProposeComponentName(TCastleViewport, DesignOwner);
  SecVP.Items := PrimaryVP.Items;
  SecVP.Camera := SecCam;

  case LayoutPreset of
    0: // Top-Right 3D Minimap / Radar Viewport (Orthographic Top-Down)
      begin
        SecCam.ProjectionType := ptOrthographic;
        SecCam.Orthographic.Width := Max(10.0, CamHeight);
        SecCam.Orthographic.Origin := Vector2(0.5, 0.5);
        SecCam.SetView(
          Vector3(0.0, Max(10.0, CamHeight), 0.0),
          Vector3(0.0, -1.0, 0.0),
          Vector3(0.0, 0.0, -1.0));

        FrameRect := TCastleRectangleControl.Create(DesignOwner);
        FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        FrameRect.Width := Max(80.0, OverlayWidth) + 8.0;
        FrameRect.Height := Max(80.0, OverlayHeight) + 8.0;
        FrameRect.Color := Vector4(0.12, 0.16, 0.22, 0.92);
        FrameRect.Border.AllSides := 2;
        FrameRect.BorderColor := Vector4(0.35, 0.75, 0.98, 1.0);
        FrameRect.Anchor(hpRight, -16.0);
        FrameRect.Anchor(vpTop, -16.0);
        ParentUI.InsertFront(FrameRect);

        SecVP.FullSize := false;
        SecVP.Width := Max(80.0, OverlayWidth);
        SecVP.Height := Max(80.0, OverlayHeight);
        SecVP.Anchor(hpMiddle, 0.0);
        SecVP.Anchor(vpMiddle, 0.0);
        FrameRect.InsertFront(SecVP);
      end;

    1: // Top-Center Rear-View Mirror Viewport
      begin
        SecCam.ProjectionType := ptPerspective;
        SecCam.SetView(
          Vector3(0.0, 2.0, 0.0),
          Vector3(0.0, 0.0, 1.0),
          Vector3(0.0, 1.0, 0.0));

        FrameRect := TCastleRectangleControl.Create(DesignOwner);
        FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        FrameRect.Width := Max(120.0, OverlayWidth) + 8.0;
        FrameRect.Height := Max(60.0, OverlayHeight) + 8.0;
        FrameRect.Color := Vector4(0.10, 0.12, 0.15, 0.92);
        FrameRect.Border.AllSides := 2;
        FrameRect.BorderColor := Vector4(0.75, 0.80, 0.85, 1.0);
        FrameRect.Anchor(hpMiddle, 0.0);
        FrameRect.Anchor(vpTop, -14.0);
        ParentUI.InsertFront(FrameRect);

        SecVP.FullSize := false;
        SecVP.Width := Max(120.0, OverlayWidth);
        SecVP.Height := Max(60.0, OverlayHeight);
        SecVP.Anchor(hpMiddle, 0.0);
        SecVP.Anchor(vpMiddle, 0.0);
        FrameRect.InsertFront(SecVP);
      end;

    2: // Bottom-Right Picture-in-Picture Security / Boss Cam
      begin
        SecCam.ProjectionType := ptPerspective;
        SecCam.SetView(
          Vector3(12.0, Max(4.0, CamHeight * 0.35), 12.0),
          Vector3(-0.7, -0.3, -0.7),
          Vector3(0.0, 1.0, 0.0));

        FrameRect := TCastleRectangleControl.Create(DesignOwner);
        FrameRect.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner);
        FrameRect.Width := Max(100.0, OverlayWidth) + 8.0;
        FrameRect.Height := Max(80.0, OverlayHeight) + 8.0;
        FrameRect.Color := Vector4(0.08, 0.10, 0.14, 0.94);
        FrameRect.Border.AllSides := 2;
        FrameRect.BorderColor := Vector4(0.95, 0.65, 0.20, 1.0);
        FrameRect.Anchor(hpRight, -16.0);
        FrameRect.Anchor(vpBottom, 16.0);
        ParentUI.InsertFront(FrameRect);

        SecVP.FullSize := false;
        SecVP.Width := Max(100.0, OverlayWidth);
        SecVP.Height := Max(80.0, OverlayHeight);
        SecVP.Anchor(hpMiddle, 0.0);
        SecVP.Anchor(vpMiddle, 0.0);
        FrameRect.InsertFront(SecVP);
      end;

    3: // Left / Right 2-Player Split-Screen Viewports (50% / 50%)
      begin
        SecCam.ProjectionType := ptPerspective;
        SecCam.SetView(
          Vector3(4.0, 2.0, 10.0),
          Vector3(0.0, 0.0, -1.0),
          Vector3(0.0, 1.0, 0.0));

        PrimaryVP.FullSize := false;
        PrimaryVP.WidthFraction := 0.5;
        PrimaryVP.HeightFraction := 1.0;
        PrimaryVP.Anchor(hpLeft, 0.0);
        PrimaryVP.Anchor(vpBottom, 0.0);

        SecVP.FullSize := false;
        SecVP.WidthFraction := 0.5;
        SecVP.HeightFraction := 1.0;
        SecVP.Anchor(hpRight, 0.0);
        SecVP.Anchor(vpBottom, 0.0);
        ParentUI.InsertFront(SecVP);
      end;

    else // 4: Top / Bottom 2-Player Split-Screen Viewports (50% / 50%)
      begin
        SecCam.ProjectionType := ptPerspective;
        SecCam.SetView(
          Vector3(4.0, 2.0, 10.0),
          Vector3(0.0, 0.0, -1.0),
          Vector3(0.0, 1.0, 0.0));

        PrimaryVP.FullSize := false;
        PrimaryVP.WidthFraction := 1.0;
        PrimaryVP.HeightFraction := 0.5;
        PrimaryVP.Anchor(hpLeft, 0.0);
        PrimaryVP.Anchor(vpTop, 0.0);

        SecVP.FullSize := false;
        SecVP.WidthFraction := 1.0;
        SecVP.HeightFraction := 0.5;
        SecVP.Anchor(hpLeft, 0.0);
        SecVP.Anchor(vpBottom, 0.0);
        ParentUI.InsertFront(SecVP);
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(SecVP);
  ModifiedOutsideObjectInspector(
    Format('Setup Secondary Viewport (%s -> %s.Items)', [SecVP.Name, PrimaryVP.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowMultiViewportSetupDialog;
var
  Dialog: TForm;
  LblPreset, LblW, LblH, LblCamH: TLabel;
  ComboPreset: TComboBox;
  SpinW, SpinH, SpinCamH: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Multi-Viewport PiP, 3D Minimap & Split-Screen Camera Rig';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 460;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Secondary Viewport Layout & Camera Rig:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Top-Right 3D Minimap / Radar Viewport (Orthographic Top-Down)');
    ComboPreset.Items.Add('Top-Center Rear-View Mirror Viewport (Backward Camera)');
    ComboPreset.Items.Add('Bottom-Right Picture-in-Picture (PiP) Security / Boss Camera');
    ComboPreset.Items.Add('2-Player Left / Right Split-Screen Viewports (50% / 50% WidthFraction)');
    ComboPreset.Items.Add('2-Player Top / Bottom Split-Screen Viewports (50% / 50% HeightFraction)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblW := TLabel.Create(Dialog);
    LblW.Caption := 'Overlay Viewport Width (Pixels, for Minimap / Mirror / PiP):';
    LblW.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.MinValue := 60.0;
    SpinW.MaxValue := 1920.0;
    SpinW.Increment := 20.0;
    SpinW.DecimalPlaces := 0;
    SpinW.Value := 240.0;
    SpinW.Parent := Dialog;

    LblH := TLabel.Create(Dialog);
    LblH.Caption := 'Overlay Viewport Height (Pixels, for Minimap / Mirror / PiP):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.MinValue := 60.0;
    SpinH.MaxValue := 1080.0;
    SpinH.Increment := 20.0;
    SpinH.DecimalPlaces := 0;
    SpinH.Value := 240.0;
    SpinH.Parent := Dialog;

    LblCamH := TLabel.Create(Dialog);
    LblCamH.Caption := 'Minimap Ortho Span / Camera Elevation (Meters):';
    LblCamH.Parent := Dialog;

    SpinCamH := TFloatSpinEdit.Create(Dialog);
    SpinCamH.MinValue := 5.0;
    SpinCamH.MaxValue := 1000.0;
    SpinCamH.Increment := 5.0;
    SpinCamH.DecimalPlaces := 1;
    SpinCamH.Value := 40.0;
    SpinCamH.Parent := Dialog;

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
    BtnOk.Caption := 'Create Secondary Viewport';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyMultiViewportSetup(
        ComboPreset.ItemIndex,
        SpinW.Value,
        SpinH.Value,
        SpinCamH.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemMultiViewportSetupClick(Sender: TObject);
begin
  ShowMultiViewportSetupDialog;
end;

procedure TDesignFrame.ShowComponentPresetDialog;
var
  Dialog: TForm;
  LblInfo, LblName: TLabel;
  ListPresets: TListBox;
  EditName: TEdit;
  CheckKeepPlacement: TCheckBox;
  ActionPanel, BottomPanel: TPanel;
  BtnSaveCurrent, BtnApplySelected, BtnDeletePreset, BtnClose: TButton;

  procedure RefreshPresetList;
  var
    I, Sep1, Sep2: Integer;
    LineStr, PName, PClass: String;
  begin
    ListPresets.Items.BeginUpdate;
    try
      ListPresets.Items.Clear;
      for I := 0 to FComponentPresets.Count - 1 do
      begin
        LineStr := FComponentPresets[I];
        Sep1 := Pos('|', LineStr);
        if Sep1 > 0 then
        begin
          PName := Copy(LineStr, 1, Sep1 - 1);
          Sep2 := PosEx('|', LineStr, Sep1 + 1);
          if Sep2 > Sep1 then
          begin
            PClass := Copy(LineStr, Sep1 + 1, Sep2 - Sep1 - 1);
            ListPresets.Items.Add(Format('[%d] %s  (%s)', [I + 1, PName, PClass]));
          end;
        end;
      end;
      if (ListPresets.Items.Count > 0) and (ListPresets.ItemIndex < 0) then
        ListPresets.ItemIndex := 0;
    finally
      ListPresets.Items.EndUpdate;
    end;
  end;

  procedure CopyPresetPropsRecursive(const SrcObj, DstObj: TObject; const KeepPlacement: Boolean);
  var
    PropList: PPropList;
    PropCount, PIdx: Integer;
    DstProp, SrcProp: PPropInfo;
    PropName: String;
    SrcSubObj, DstSubObj: TObject;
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
        if KeepPlacement and (
           SameText(PropName, 'TranslationPersistent') or
           SameText(PropName, 'RotationPersistent') or
           SameText(PropName, 'HorizontalAnchorSelf') or
           SameText(PropName, 'HorizontalAnchorParent') or
           SameText(PropName, 'HorizontalAnchorDelta') or
           SameText(PropName, 'VerticalAnchorSelf') or
           SameText(PropName, 'VerticalAnchorParent') or
           SameText(PropName, 'VerticalAnchorDelta')) then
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
                CopyPresetPropsRecursive(SrcSubObj, DstSubObj, KeepPlacement);
            end;
        end;
      end;
    finally
      FreeMem(PropList);
    end;
  end;

  procedure SaveCurrentClick(Sender: TObject);
  var
    Sel: TComponent;
    PName, JsonStr: String;
  begin
    Sel := SelectedComponent;
    if (Sel = nil) or (csSubComponent in Sel.ComponentStyle) then
    begin
      ErrorBox('Select a single component in the design to save as a preset.');
      Exit;
    end;
    PName := Trim(EditName.Text);
    if PName = '' then
      PName := Sel.Name + ' Preset';
    PName := StringReplace(PName, '|', '/', [rfReplaceAll]);
    JsonStr := ComponentToString(Sel);
    FComponentPresets.Add(PName + '|' + Sel.ClassName + '|' + JsonStr);
    RefreshPresetList;
    ListPresets.ItemIndex := ListPresets.Items.Count - 1;
  end;

  procedure ApplySelectedClick(Sender: TObject);
  var
    Idx, Sep1, Sep2, I, AppliedCount, SelectedCount: Integer;
    LineStr, PName, JsonStr: String;
    TempOwner, SrcComp: TComponent;
    SelectedList: TComponentList;
  begin
    Idx := ListPresets.ItemIndex;
    if (Idx < 0) or (Idx >= FComponentPresets.Count) then
    begin
      ErrorBox('Select a saved preset from the list first.');
      Exit;
    end;
    LineStr := FComponentPresets[Idx];
    Sep1 := Pos('|', LineStr);
    Sep2 := PosEx('|', LineStr, Sep1 + 1);
    if (Sep1 <= 0) or (Sep2 <= Sep1) then Exit;
    PName := Copy(LineStr, 1, Sep1 - 1);
    JsonStr := Copy(LineStr, Sep2 + 1, MaxInt);

    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList = nil) or (SelectedList.Count = 0) then
      begin
        ErrorBox('Select one or more target components in the Hierarchy to apply this preset onto.');
        Exit;
      end;

      TempOwner := TComponent.Create(nil);
      try
        SrcComp := StringToComponent(JsonStr, TempOwner);
        AppliedCount := 0;
        for I := 0 to SelectedList.Count - 1 do
        begin
          if (SelectedList[I] = nil) or IsComponentLocked(SelectedList[I]) or
             (csSubComponent in SelectedList[I].ComponentStyle) then
            Continue;
          CopyPresetPropsRecursive(SrcComp, SelectedList[I], CheckKeepPlacement.Checked);
          Inc(AppliedCount);
        end;

        if AppliedCount > 0 then
        begin
          UpdateDesign;
          SetSelected(SelectedList);
          ModifiedOutsideObjectInspector(
            Format('Apply Component Preset "%s" onto %d Component(s)', [PName, AppliedCount]),
            ucHigh);
        end;
      finally
        FreeAndNil(TempOwner);
      end;
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  procedure DeletePresetClick(Sender: TObject);
  var
    Idx: Integer;
  begin
    Idx := ListPresets.ItemIndex;
    if (Idx >= 0) and (Idx < FComponentPresets.Count) then
    begin
      FComponentPresets.Delete(Idx);
      RefreshPresetList;
    end;
  end;

begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Component Property Template / Preset Manager';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsSizeToolWin;
    Dialog.Width := 560;
    Dialog.Height := 420;
    Dialog.ChildSizing.LeftRightSpacing := 12;
    Dialog.ChildSizing.TopBottomSpacing := 10;
    Dialog.ChildSizing.VerticalSpacing := 6;

    LblInfo := TLabel.Create(Dialog);
    LblInfo.Align := alTop;
    LblInfo.WordWrap := true;
    LblInfo.Caption :=
      'Save any selected component''s published properties as a reusable template preset, ' +
      'and apply saved presets onto one or more selected components.';
    LblInfo.Parent := Dialog;

    LblName := TLabel.Create(Dialog);
    LblName.Align := alTop;
    LblName.Caption := 'New Preset Name (when saving selected component):';
    LblName.Parent := Dialog;

    EditName := TEdit.Create(Dialog);
    EditName.Align := alTop;
    if SelectedComponent <> nil then
      EditName.Text := SelectedComponent.Name + ' Preset'
    else
      EditName.Text := 'My Component Preset';
    EditName.Parent := Dialog;

    CheckKeepPlacement := TCheckBox.Create(Dialog);
    CheckKeepPlacement.Align := alTop;
    CheckKeepPlacement.Caption :=
      'Preserve Target Position / Rotation / 2D Anchors When Applying Preset';
    CheckKeepPlacement.Checked := true;
    CheckKeepPlacement.Parent := Dialog;

    BottomPanel := TPanel.Create(Dialog);
    BottomPanel.Align := alBottom;
    BottomPanel.AutoSize := true;
    BottomPanel.BevelOuter := bvNone;
    BottomPanel.Parent := Dialog;

    BtnClose := TButton.Create(Dialog);
    BtnClose.Caption := 'Close';
    BtnClose.Cancel := true;
    BtnClose.ModalResult := mrCancel;
    BtnClose.Align := alRight;
    BtnClose.BorderSpacing.Around := 4;
    BtnClose.Parent := BottomPanel;

    ActionPanel := TPanel.Create(Dialog);
    ActionPanel.Align := alBottom;
    ActionPanel.AutoSize := true;
    ActionPanel.BevelOuter := bvNone;
    ActionPanel.Parent := Dialog;

    BtnSaveCurrent := TButton.Create(Dialog);
    BtnSaveCurrent.Caption := 'Save Selected as Preset';
    BtnSaveCurrent.ModalResult := mrYes;
    BtnSaveCurrent.AutoSize := true;
    BtnSaveCurrent.Align := alLeft;
    BtnSaveCurrent.BorderSpacing.Around := 4;
    BtnSaveCurrent.Parent := ActionPanel;

    BtnApplySelected := TButton.Create(Dialog);
    BtnApplySelected.Caption := 'Apply Preset to Selection';
    BtnApplySelected.ModalResult := mrOk;
    BtnApplySelected.AutoSize := true;
    BtnApplySelected.Align := alLeft;
    BtnApplySelected.BorderSpacing.Around := 4;
    BtnApplySelected.Parent := ActionPanel;

    BtnDeletePreset := TButton.Create(Dialog);
    BtnDeletePreset.Caption := 'Delete Preset';
    BtnDeletePreset.ModalResult := mrIgnore;
    BtnDeletePreset.AutoSize := true;
    BtnDeletePreset.Align := alLeft;
    BtnDeletePreset.BorderSpacing.Around := 4;
    BtnDeletePreset.Parent := ActionPanel;

    ListPresets := TListBox.Create(Dialog);
    ListPresets.Align := alClient;
    ListPresets.Parent := Dialog;

    RefreshPresetList;
    while true do
    begin
      case Dialog.ShowModal of
        mrYes:
          SaveCurrentClick(nil);
        mrOk:
          ApplySelectedClick(nil);
        mrIgnore:
          DeletePresetClick(nil);
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemComponentPresetsClick(Sender: TObject);
begin
  ShowComponentPresetDialog;
end;

procedure TDesignFrame.ApplyQuickTiledMap(const MapPreset: Integer; const TmxUrl: String;
  const UniformScale, LayersZDist: Single; const SetupOrtho2DCam: Boolean);
var
  ParentT: TCastleTransform;
  TiledComp: TCastleTiledMap;
  ActualScale: Single;
  VP: TCastleViewport;
begin
  if DesignOwner = nil then Exit;

  TiledComp := nil;
  ParentT := nil;
  if CurrentTransform is TCastleTiledMap then
  begin
    TiledComp := TCastleTiledMap(CurrentTransform);
    ParentT := TiledComp.Parent;
  end else
  if CurrentTransform <> nil then
    ParentT := CurrentTransform
  else
  if CurrentViewport <> nil then
    ParentT := CurrentViewport.Items
  else
  if FDesignRoot is TCastleTransform then
    ParentT := TCastleTransform(FDesignRoot);

  if (TiledComp = nil) and (ParentT = nil) then
  begin
    ErrorBox('Open a 3D/2D Viewport or Transform design before creating a TCastleTiledMap.');
    Exit;
  end;

  if TiledComp = nil then
  begin
    TiledComp := TCastleTiledMap.Create(DesignOwner);
    TiledComp.Name := ProposeComponentName(TCastleTiledMap, DesignOwner);
    ParentT.Add(TiledComp);
  end;

  ActualScale := Max(0.001, UniformScale);
  TiledComp.Scale := Vector3(ActualScale, ActualScale, ActualScale);
  TiledComp.LayersZDistance := Max(0.1, LayersZDist);

  case MapPreset of
    0: // Pixel-Art 2D Map (Nearest-Neighbor, Crisp Pixels)
      begin
        TiledComp.SmoothScaling := false;
        TiledComp.SmoothScalingSafeBorder := false;
        TiledComp.ForceTilesetSpacing := false;
        TiledComp.Rotation := Vector4(0, 1, 0, 0);
      end;
    1: // HD / Hand-Drawn 2D Map (Bilinear + Safe Border)
      begin
        TiledComp.SmoothScaling := true;
        TiledComp.SmoothScalingSafeBorder := true;
        TiledComp.ForceTilesetSpacing := false;
        TiledComp.Rotation := Vector4(0, 1, 0, 0);
      end;
    2: // HD 2D Map with Forced Tileset Spacing
      begin
        TiledComp.SmoothScaling := true;
        TiledComp.SmoothScalingSafeBorder := false;
        TiledComp.ForceTilesetSpacing := true;
        TiledComp.Rotation := Vector4(0, 1, 0, 0);
      end;
    else // 3: 3D Floor / Tabletop Map in Perspective World (XZ Plane)
      begin
        TiledComp.SmoothScaling := false;
        TiledComp.SmoothScalingSafeBorder := false;
        TiledComp.ForceTilesetSpacing := false;
        TiledComp.Rotation := Vector4(1, 0, 0, -Pi * 0.5);
      end;
  end;

  if Trim(TmxUrl) <> '' then
    TiledComp.Url := Trim(TmxUrl);

  if SetupOrtho2DCam and (CurrentViewport <> nil) then
  begin
    VP := CurrentViewport;
    if VP.Camera <> nil then
    begin
      VP.Camera.ProjectionType := ptOrthographic;
      VP.Camera.Orthographic.Origin := Vector2(0.0, 0.0);
      VP.Camera.SetView(
        Vector3(0.0, 0.0, 500.0),
        Vector3(0.0, 0.0, -1.0),
        Vector3(0.0, 1.0, 0.0));
    end;
  end;

  UpdateDesign;
  SetSelectedComponent(TiledComp);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleTiledMap (%s)', [TiledComp.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickTiledMapDialog;
var
  Dialog: TForm;
  LblPreset, LblUrl, LblScale, LblZDist: TLabel;
  ComboPreset: TComboBox;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  SpinScale, SpinZDist: TFloatSpinEdit;
  CheckOrtho2D: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D/3D Tiled Map (TCastleTiledMap) Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Tiled Map Rendering & Orientation Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Pixel-Art 2D Map (SmoothScaling=false, Nearest Filter)');
    ComboPreset.Items.Add('HD / Hand-Drawn 2D Map (SmoothScaling=true, SafeBorder=true)');
    ComboPreset.Items.Add('HD 2D Map with Forced Tileset Spacing (ForceTilesetSpacing=true)');
    ComboPreset.Items.Add('3D Floor / Tabletop Map on Horizontal XZ Plane');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Tiled Map (.tmx) File URL:';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse .tmx...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    if CurrentTransform is TCastleTiledMap then
      EditUrl.Text := TCastleTiledMap(CurrentTransform).Url
    else
      EditUrl.Text := '';
    EditUrl.TextHint := 'castle-data:/maps/level1.tmx';
    EditUrl.Parent := UrlPanel;

    LblScale := TLabel.Create(Dialog);
    LblScale.Caption := 'Uniform Map Scale (e.g. 1.0 = 1 Pixel per Unit, 0.05 = 20 Pixels per Meter):';
    LblScale.Parent := Dialog;

    SpinScale := TFloatSpinEdit.Create(Dialog);
    SpinScale.MinValue := 0.001;
    SpinScale.MaxValue := 100.0;
    SpinScale.Increment := 0.25;
    SpinScale.DecimalPlaces := 3;
    SpinScale.Value := 1.0;
    SpinScale.Parent := Dialog;

    LblZDist := TLabel.Create(Dialog);
    LblZDist.Caption := 'Layers Z Distance (Separation Between Map Layers):';
    LblZDist.Parent := Dialog;

    SpinZDist := TFloatSpinEdit.Create(Dialog);
    SpinZDist.MinValue := 0.1;
    SpinZDist.MaxValue := 1000.0;
    SpinZDist.Increment := 1.0;
    SpinZDist.DecimalPlaces := 1;
    SpinZDist.Value := 10.0;
    SpinZDist.Parent := Dialog;

    CheckOrtho2D := TCheckBox.Create(Dialog);
    CheckOrtho2D.Caption := 'Configure Active Viewport Camera as 2D Orthographic';
    CheckOrtho2D.Checked := false;
    CheckOrtho2D.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Tiled Map';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Tiled Map (.tmx) File';
              OpenDlg.Filter := LoadTiledMap_FileFilters;
              OpenDlg.AdviceDataDirectory := true;
              if Trim(EditUrl.Text) <> '' then
                OpenDlg.Url := Trim(EditUrl.Text);
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickTiledMap(
              ComboPreset.ItemIndex,
              EditUrl.Text,
              SpinScale.Value,
              SpinZDist.Value,
              CheckOrtho2D.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickTiledMapClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickTiledMap(0, '', 1.0, 10.0, false)
  else
    ShowQuickTiledMapDialog;
end;

procedure TDesignFrame.ApplyQuickFlashEffect(const FlashPreset: Integer;
  const DurationSec: Single; const MaskImageUrl: String;
  const PreviewImmediately: Boolean);
var
  ParentUI: TCastleUserInterface;
  FlashComp: TCastleFlashEffect;
  FlashCol: TCastleColor;
  IsDark: Boolean;
begin
  if DesignOwner = nil then Exit;

  FlashComp := nil;
  ParentUI := nil;
  if SelectedUserInterface is TCastleFlashEffect then
  begin
    FlashComp := TCastleFlashEffect(SelectedUserInterface);
    ParentUI := FlashComp.Parent;
  end else
  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else
  if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot);

  if (FlashComp = nil) and (ParentUI = nil) then
  begin
    ErrorBox('Select a 2D User Interface container (or open a .castle-user-interface design) first.');
    Exit;
  end;

  if FlashComp = nil then
  begin
    FlashComp := TCastleFlashEffect.Create(DesignOwner);
    FlashComp.Name := ProposeComponentName(TCastleFlashEffect, DesignOwner);
    FlashComp.FullSize := true;
    ParentUI.InsertFront(FlashComp);
  end;

  FlashComp.Duration := Max(0.05, DurationSec);
  if Trim(MaskImageUrl) <> '' then
    FlashComp.Image.Url := Trim(MaskImageUrl);

  IsDark := false;
  case FlashPreset of
    0: FlashCol := Vector4(0.95, 0.12, 0.12, 0.78); // Damage Hit Red Flash
    1: FlashCol := Vector4(0.15, 0.92, 0.42, 0.65); // Heal / Shield Green Pulse
    2: begin
         FlashCol := Vector4(0.0, 0.0, 0.0, 1.0);   // Level Transition Black Fade
         IsDark := true;
       end;
    3: FlashCol := Vector4(1.0, 0.98, 0.90, 0.95);  // Explosion / Lightning White Flash
    else
       FlashCol := Vector4(0.68, 0.18, 0.95, 0.72); // Poison / Arcane Purple Flash
  end;

  if PreviewImmediately then
    FlashComp.Flash(FlashCol, IsDark);

  UpdateDesign;
  SetSelectedComponent(FlashComp);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleFlashEffect (%s, %.2fs)', [FlashComp.Name, FlashComp.Duration]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickFlashEffectDialog;
var
  Dialog: TForm;
  LblPreset, LblDur, LblUrl: TLabel;
  ComboPreset: TComboBox;
  SpinDur: TFloatSpinEdit;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  CheckPreview: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Screen Flash, Fade & Damage Vignette (TCastleFlashEffect)';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Screen Flash / Fade Effect Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Damage Hit Red Flash (RGBA 0.95, 0.12, 0.12, 0.78)');
    ComboPreset.Items.Add('Heal / Stamina / Shield Green Pulse');
    ComboPreset.Items.Add('Level Transition / Teleport Black Fade (Dark=true)');
    ComboPreset.Items.Add('Explosion / Lightning Blind White Flash');
    ComboPreset.Items.Add('Poison / Arcane Purple Screen Tint');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblDur := TLabel.Create(Dialog);
    LblDur.Caption := 'Flash / Fade Duration (Seconds):';
    LblDur.Parent := Dialog;

    SpinDur := TFloatSpinEdit.Create(Dialog);
    SpinDur.MinValue := 0.05;
    SpinDur.MaxValue := 20.0;
    SpinDur.Increment := 0.10;
    SpinDur.DecimalPlaces := 2;
    SpinDur.Value := 0.50;
    SpinDur.Parent := Dialog;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Optional Vignette / Border Mask Image URL (Image.Url):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    if SelectedUserInterface is TCastleFlashEffect then
      EditUrl.Text := TCastleFlashEffect(SelectedUserInterface).Image.Url
    else
      EditUrl.Text := '';
    EditUrl.TextHint := 'Optional vignette mask image (leave empty for full-screen)';
    EditUrl.Parent := UrlPanel;

    CheckPreview := TCheckBox.Create(Dialog);
    CheckPreview.Caption := 'Trigger Live Preview Flash Immediately in Viewport';
    CheckPreview.Checked := true;
    CheckPreview.Parent := Dialog;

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
    BtnOk.Caption := 'Create & Flash';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Vignette Mask Image';
              OpenDlg.Filter := 'Image Files (*.png;*.jpg;*.jpeg;*.webp)|*.png;*.jpg;*.jpeg;*.webp|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickFlashEffect(
              ComboPreset.ItemIndex,
              SpinDur.Value,
              EditUrl.Text,
              CheckPreview.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickFlashEffectClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickFlashEffect(0, 0.50, '', true)
  else
    ShowQuickFlashEffectDialog;
end;

procedure TDesignFrame.ApplyQuickNotifications(const NotifPreset, MaxMsgs: Integer;
  const TimeoutSec, FadeSec: Single; const FontSizeVal: Single;
  const CollectHist, PreviewMessages: Boolean);
var
  ParentUI: TCastleUserInterface;
  NotifComp: TCastleNotifications;
begin
  if DesignOwner = nil then Exit;

  NotifComp := nil;
  ParentUI := nil;
  if SelectedUserInterface is TCastleNotifications then
  begin
    NotifComp := TCastleNotifications(SelectedUserInterface);
    ParentUI := NotifComp.Parent;
  end else
  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else
  if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot);

  if (NotifComp = nil) and (ParentUI = nil) then
  begin
    ErrorBox('Select a 2D User Interface container (or open a .castle-user-interface design) first.');
    Exit;
  end;

  if NotifComp = nil then
  begin
    NotifComp := TCastleNotifications.Create(DesignOwner);
    NotifComp.Name := ProposeComponentName(TCastleNotifications, DesignOwner);
    ParentUI.InsertFront(NotifComp);
  end;

  NotifComp.MaxMessages := Max(1, MaxMsgs);
  NotifComp.Timeout := Max(0.5, TimeoutSec);
  NotifComp.Fade := Max(0.1, Min(NotifComp.Timeout, FadeSec));
  NotifComp.FontSize := Max(8.0, FontSizeVal);
  NotifComp.CollectHistory := CollectHist;

  case NotifPreset of
    0: // Top-Left Quest / Pickup Log
      begin
        NotifComp.Anchor(hpLeft, 18.0);
        NotifComp.Anchor(vpTop, -18.0);
        NotifComp.TextAlignment := hpLeft;
        NotifComp.Color := Vector4(0.98, 0.90, 0.55, 1.0);
      end;
    1: // Bottom-Center Subtitle / Toast Feed
      begin
        NotifComp.Anchor(hpMiddle, 0.0);
        NotifComp.Anchor(vpBottom, 42.0);
        NotifComp.TextAlignment := hpMiddle;
        NotifComp.Color := Vector4(0.96, 0.98, 1.0, 1.0);
      end;
    2: // Top-Right Achievement / Kill Feed
      begin
        NotifComp.Anchor(hpRight, -18.0);
        NotifComp.Anchor(vpTop, -18.0);
        NotifComp.TextAlignment := hpRight;
        NotifComp.Color := Vector4(0.35, 0.88, 0.98, 1.0);
      end;
    else // 3: Bottom-Left RPG Combat / Loot Log
      begin
        NotifComp.Anchor(hpLeft, 18.0);
        NotifComp.Anchor(vpBottom, 24.0);
        NotifComp.TextAlignment := hpLeft;
        NotifComp.Color := Vector4(0.65, 0.96, 0.68, 1.0);
      end;
  end;

  if PreviewMessages then
  begin
    NotifComp.Clear;
    NotifComp.Show('[Quest Updated] Explore the Ancient Citadel');
    NotifComp.Show('Picked up +25 Gold Coins');
    NotifComp.Show('Checkpoint Reached');
  end;

  UpdateDesign;
  SetSelectedComponent(NotifComp);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleNotifications (%s)', [NotifComp.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickNotificationsDialog;
var
  Dialog: TForm;
  LblPreset, LblMax, LblTimeout, LblFade, LblFont: TLabel;
  ComboPreset: TComboBox;
  SpinMax: TSpinEdit;
  SpinTimeout, SpinFade, SpinFont: TFloatSpinEdit;
  CheckHist, CheckPreview: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D In-Game Notifications & Combat Log (TCastleNotifications)';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 460;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Notifications Feed Position & Style Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Top-Left Quest & Pickup Feed (Left-Aligned, Warm Gold)');
    ComboPreset.Items.Add('Bottom-Center Subtitle & Toast Feed (Centered, Crisp White)');
    ComboPreset.Items.Add('Top-Right Kill & Achievement Feed (Right-Aligned, Sci-Fi Cyan)');
    ComboPreset.Items.Add('Bottom-Left RPG Combat & Loot Log (Left-Aligned, Emerald Green)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblMax := TLabel.Create(Dialog);
    LblMax.Caption := 'Max Visible Messages (MaxMessages):';
    LblMax.Parent := Dialog;

    SpinMax := TSpinEdit.Create(Dialog);
    SpinMax.MinValue := 1;
    SpinMax.MaxValue := 32;
    SpinMax.Value := 5;
    SpinMax.Parent := Dialog;

    LblTimeout := TLabel.Create(Dialog);
    LblTimeout.Caption := 'Message Display Timeout (Seconds):';
    LblTimeout.Parent := Dialog;

    SpinTimeout := TFloatSpinEdit.Create(Dialog);
    SpinTimeout.MinValue := 0.5;
    SpinTimeout.MaxValue := 60.0;
    SpinTimeout.Increment := 0.5;
    SpinTimeout.DecimalPlaces := 1;
    SpinTimeout.Value := 5.0;
    SpinTimeout.Parent := Dialog;

    LblFade := TLabel.Create(Dialog);
    LblFade.Caption := 'Fade-Out Duration (Seconds):';
    LblFade.Parent := Dialog;

    SpinFade := TFloatSpinEdit.Create(Dialog);
    SpinFade.MinValue := 0.1;
    SpinFade.MaxValue := 10.0;
    SpinFade.Increment := 0.25;
    SpinFade.DecimalPlaces := 2;
    SpinFade.Value := 1.0;
    SpinFade.Parent := Dialog;

    LblFont := TLabel.Create(Dialog);
    LblFont.Caption := 'Font Size (Pixels):';
    LblFont.Parent := Dialog;

    SpinFont := TFloatSpinEdit.Create(Dialog);
    SpinFont.MinValue := 8.0;
    SpinFont.MaxValue := 72.0;
    SpinFont.Increment := 2.0;
    SpinFont.DecimalPlaces := 0;
    SpinFont.Value := 20.0;
    SpinFont.Parent := Dialog;

    CheckHist := TCheckBox.Create(Dialog);
    CheckHist.Caption := 'Collect Full Message History (CollectHistory := true)';
    CheckHist.Checked := true;
    CheckHist.Parent := Dialog;

    CheckPreview := TCheckBox.Create(Dialog);
    CheckPreview.Caption := 'Emit Sample Game Notifications Immediately in Viewport';
    CheckPreview.Checked := true;
    CheckPreview.Parent := Dialog;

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
    BtnOk.Caption := 'Create Notifications';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickNotifications(
        ComboPreset.ItemIndex,
        SpinMax.Value,
        SpinTimeout.Value,
        SpinFade.Value,
        SpinFont.Value,
        CheckHist.Checked,
        CheckPreview.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickNotificationsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickNotifications(0, 5, 5.0, 1.0, 20.0, true, true)
  else
    ShowQuickNotificationsDialog;
end;

procedure TDesignFrame.ApplyClipPlaneSlicer(const SliceMode: Integer;
  const PlaneOffset: Single; const EntireDesign: Boolean);
const
  CutawayNodeName = 'EditorCutawayClipPlane';
var
  AffectedScenes: Integer;
  PlaneEq: TVector4;

  procedure ProcessSceneClipPlane(const S: TCastleScene);
  var
    I: Integer;
    ExistingClip: TClipPlaneNode;
  begin
    if (S = nil) or (S.RootNode = nil) then Exit;

    ExistingClip := nil;
    for I := 0 to S.RootNode.FdChildren.Count - 1 do
      if (S.RootNode.FdChildren[I] is TClipPlaneNode) and
         (S.RootNode.FdChildren[I].X3DName = CutawayNodeName) then
      begin
        ExistingClip := TClipPlaneNode(S.RootNode.FdChildren[I]);
        Break;
      end;

    if SliceMode = 6 then
    begin
      if ExistingClip <> nil then
      begin
        ExistingClip.Enabled := false;
        S.RootNode.RemoveChildren(ExistingClip);
        Inc(AffectedScenes);
      end;
      Exit;
    end;

    if ExistingClip = nil then
    begin
      ExistingClip := TClipPlaneNode.Create(CutawayNodeName);
      S.RootNode.AddChildren(ExistingClip);
    end;
    ExistingClip.Plane := PlaneEq;
    ExistingClip.Enabled := true;
    Inc(AffectedScenes);
  end;

  procedure TraverseForClipPlane(const C: TComponent);
  var
    I: Integer;
    T: TCastleTransform;
  begin
    if C = nil then Exit;
    if C is TCastleScene then
      ProcessSceneClipPlane(TCastleScene(C));
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for I := 0 to T.Count - 1 do
        TraverseForClipPlane(T[I]);
    end else
    if C is TCastleViewport then
      TraverseForClipPlane(TCastleViewport(C).Items)
    else
    if C is TCastleUserInterface then
      for I := 0 to TCastleUserInterface(C).ControlsCount - 1 do
        TraverseForClipPlane(TCastleUserInterface(C).Controls[I]);
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
begin
  if FDesignRoot = nil then Exit;

  case SliceMode of
    0: PlaneEq := Vector4(0.0, -1.0, 0.0, PlaneOffset);  // Keep Y <= Offset (Dollhouse Top-Off)
    1: PlaneEq := Vector4(0.0, 1.0, 0.0, -PlaneOffset);  // Keep Y >= Offset (Slice Floor Off)
    2: PlaneEq := Vector4(0.0, 0.0, -1.0, PlaneOffset);  // Keep Z <= Offset (Slice +Z Front Off)
    3: PlaneEq := Vector4(0.0, 0.0, 1.0, -PlaneOffset);  // Keep Z >= Offset (Slice -Z Back Off)
    4: PlaneEq := Vector4(-1.0, 0.0, 0.0, PlaneOffset);  // Keep X <= Offset (Slice +X Right Off)
    5: PlaneEq := Vector4(1.0, 0.0, 0.0, -PlaneOffset);  // Keep X >= Offset (Slice -X Left Off)
    else
       PlaneEq := Vector4(0.0, -1.0, 0.0, 0.0);
  end;

  AffectedScenes := 0;
  if EntireDesign then
    TraverseForClipPlane(FDesignRoot)
  else
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          TraverseForClipPlane(SelectedList[I])
      else
        TraverseForClipPlane(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  if CastleControl <> nil then
    CastleControl.Invalidate;
  ModifiedOutsideObjectInspector(
    Format('Apply 3D Cutaway ClipPlane on %d Scene(s)', [AffectedScenes]),
    ucHigh);
end;

procedure TDesignFrame.ShowClipPlaneSlicerDialog;
var
  Dialog: TForm;
  LblMode, LblOffset: TLabel;
  ComboMode: TComboBox;
  SpinOffset: TFloatSpinEdit;
  CheckEntire: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnClear, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Cross-Section Cutaway & ClipPlane Slicer';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblMode := TLabel.Create(Dialog);
    LblMode.Caption := 'Cross-Section Cutaway Plane Direction:';
    LblMode.Parent := Dialog;

    ComboMode := TComboBox.Create(Dialog);
    ComboMode.Style := csDropDownList;
    ComboMode.Items.Add('Dollhouse Top-Off Cutaway (Keep Y <= Offset, Inspect Rooms From Above)');
    ComboMode.Items.Add('Bottom-Off Cutaway (Keep Y >= Offset)');
    ComboMode.Items.Add('Front-Wall (+Z) Cutaway (Keep Z <= Offset)');
    ComboMode.Items.Add('Back-Wall (-Z) Cutaway (Keep Z >= Offset)');
    ComboMode.Items.Add('Right-Side (+X) Cross-Section (Keep X <= Offset)');
    ComboMode.Items.Add('Left-Side (-X) Cross-Section (Keep X >= Offset)');
    ComboMode.Items.Add('Remove / Clear All Cutaway ClipPlanes');
    ComboMode.ItemIndex := 0;
    ComboMode.Parent := Dialog;

    LblOffset := TLabel.Create(Dialog);
    LblOffset.Caption := 'Cutaway Plane Position / Offset Along Axis (Meters):';
    LblOffset.Parent := Dialog;

    SpinOffset := TFloatSpinEdit.Create(Dialog);
    SpinOffset.MinValue := -5000.0;
    SpinOffset.MaxValue := 5000.0;
    SpinOffset.Increment := 0.5;
    SpinOffset.DecimalPlaces := 2;
    SpinOffset.Value := 2.50;
    SpinOffset.Parent := Dialog;

    CheckEntire := TCheckBox.Create(Dialog);
    CheckEntire.Caption := 'Apply Across Entire Design (Unchecked = Selected Subtree Only)';
    CheckEntire.Checked := true;
    CheckEntire.Parent := Dialog;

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

    BtnClear := TButton.Create(Dialog);
    BtnClear.Caption := 'Clear Cutaways';
    BtnClear.ModalResult := mrIgnore;
    BtnClear.AutoSize := true;
    BtnClear.Align := alRight;
    BtnClear.BorderSpacing.Around := 6;
    BtnClear.Parent := BottomPanel;

    BtnOk := TButton.Create(Dialog);
    BtnOk.Caption := 'Apply Cutaway Slice';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    case Dialog.ShowModal of
      mrOk:
        ApplyClipPlaneSlicer(ComboMode.ItemIndex, SpinOffset.Value, CheckEntire.Checked);
      mrIgnore:
        ApplyClipPlaneSlicer(6, 0.0, CheckEntire.Checked);
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemClipPlaneSlicerClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyClipPlaneSlicer(0, 2.50, true)
  else
    ShowClipPlaneSlicerDialog;
end;

procedure TDesignFrame.ApplyLevelBoundaryWalls(const WallHeight, WallThickness,
  MarginPad, KillZDepth: Single; const AddCeiling, AddKillZTrigger,
  InvisibleAtRuntime: Boolean);
var
  ParentT, GroupT: TCastleTransform;
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  CombinedBox, B: TBox3D;
  MinPt, MaxPt, CenterPt, Span: TVector3;
  ActualH, ActualThick, ActualPad, BaseY: Single;

  procedure SpawnBoundaryBox(const BaseName: String; const Pos, BoxSz: TVector3;
    const IsTrigger: Boolean; const Col: TCastleColor);
  var
    WallBox: TCastleBox;
    BoxCol: TCastleBoxCollider;
    RBody: TCastleRigidBody;
  begin
    WallBox := TCastleBox.Create(DesignOwner);
    WallBox.Name := ProposeComponentName(TCastleBox, DesignOwner, BaseName);
    WallBox.Translation := Pos;
    WallBox.Size := BoxSz;
    WallBox.Material := pmUnlit;
    WallBox.Color := Col;
    WallBox.CastShadows := false;
    WallBox.Visible := not InvisibleAtRuntime;
    GroupT.Add(WallBox);

    BoxCol := TCastleBoxCollider.Create(DesignOwner);
    BoxCol.Name := ProposeComponentName(TCastleBoxCollider, DesignOwner);
    BoxCol.AutoSize := false;
    BoxCol.Size := BoxSz;
    WallBox.AddBehavior(BoxCol);

    RBody := TCastleRigidBody.Create(DesignOwner);
    RBody.Name := ProposeComponentName(TCastleRigidBody, DesignOwner);
    RBody.Dynamic := false;
    RBody.Trigger := IsTrigger;
    WallBox.AddBehavior(RBody);
  end;

begin
  if DesignOwner = nil then Exit;

  if CurrentViewport <> nil then
    ParentT := CurrentViewport.Items
  else if FDesignRoot is TCastleTransform then
    ParentT := TCastleTransform(FDesignRoot)
  else
  begin
    ErrorBox('Open a 3D Viewport or Transform design before generating Level Boundary Walls.');
    Exit;
  end;

  CombinedBox := TBox3D.Empty;
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList <> nil) and (SelectedList.Count > 0) then
      for I := 0 to SelectedList.Count - 1 do
        if (SelectedList[I] is TCastleTransform) and (SelectedList[I] <> ParentT) then
        begin
          B := TCastleTransform(SelectedList[I]).WorldBoundingBox;
          if not B.IsEmpty then
            CombinedBox.Include(B);
        end;
  finally
    FreeAndNil(SelectedList);
  end;

  if CombinedBox.IsEmpty then
    CombinedBox := ParentT.WorldBoundingBox;
  if CombinedBox.IsEmpty then
    CombinedBox := Box3D(Vector3(-25.0, 0.0, -25.0), Vector3(25.0, 4.0, 25.0));

  ActualPad := Max(0.0, MarginPad);
  ActualH := Max(1.0, WallHeight);
  ActualThick := Max(0.1, WallThickness);

  MinPt := CombinedBox.Data[0] - Vector3(ActualPad, 0.0, ActualPad);
  MaxPt := CombinedBox.Data[1] + Vector3(ActualPad, 0.0, ActualPad);
  CenterPt := (MinPt + MaxPt) * 0.5;
  Span := MaxPt - MinPt;
  Span.X := Max(4.0, Span.X);
  Span.Z := Max(4.0, Span.Z);
  BaseY := MinPt.Y;

  GroupT := TCastleTransform.Create(DesignOwner);
  GroupT.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'LevelBoundaryWalls');
  ParentT.Add(GroupT);

  // North (-Z), South (+Z), West (-X), East (+X) Perimeter Blocker Walls
  SpawnBoundaryBox('BoundaryWallNorth',
    Vector3(CenterPt.X, BaseY + ActualH * 0.5, MinPt.Z - ActualThick * 0.5),
    Vector3(Span.X + ActualThick * 2.0, ActualH, ActualThick),
    false, Vector4(0.20, 0.78, 0.96, 0.28));

  SpawnBoundaryBox('BoundaryWallSouth',
    Vector3(CenterPt.X, BaseY + ActualH * 0.5, MaxPt.Z + ActualThick * 0.5),
    Vector3(Span.X + ActualThick * 2.0, ActualH, ActualThick),
    false, Vector4(0.20, 0.78, 0.96, 0.28));

  SpawnBoundaryBox('BoundaryWallWest',
    Vector3(MinPt.X - ActualThick * 0.5, BaseY + ActualH * 0.5, CenterPt.Z),
    Vector3(ActualThick, ActualH, Span.Z),
    false, Vector4(0.20, 0.78, 0.96, 0.28));

  SpawnBoundaryBox('BoundaryWallEast',
    Vector3(MaxPt.X + ActualThick * 0.5, BaseY + ActualH * 0.5, CenterPt.Z),
    Vector3(ActualThick, ActualH, Span.Z),
    false, Vector4(0.20, 0.78, 0.96, 0.28));

  if AddCeiling then
    SpawnBoundaryBox('BoundaryCeiling',
      Vector3(CenterPt.X, BaseY + ActualH + ActualThick * 0.5, CenterPt.Z),
      Vector3(Span.X + ActualThick * 2.0, ActualThick, Span.Z + ActualThick * 2.0),
      false, Vector4(0.20, 0.78, 0.96, 0.18));

  if AddKillZTrigger then
    SpawnBoundaryBox('KillZTriggerVolume',
      Vector3(CenterPt.X, BaseY - Max(1.0, KillZDepth), CenterPt.Z),
      Vector3(Span.X * 2.5 + 40.0, 2.0, Span.Z * 2.5 + 40.0),
      true, Vector4(0.96, 0.22, 0.22, 0.30));

  UpdateDesign;
  SetSelectedComponent(GroupT);
  ModifiedOutsideObjectInspector(
    Format('Generate Level Boundary Walls (%s, %.1fx%.1fm)', [GroupT.Name, Span.X, Span.Z]),
    ucHigh);
end;

procedure TDesignFrame.ShowLevelBoundaryWallDialog;
var
  Dialog: TForm;
  LblH, LblThick, LblPad, LblKillZ: TLabel;
  SpinH, SpinThick, SpinPad, SpinKillZ: TFloatSpinEdit;
  CheckCeiling, CheckKillZ, CheckInvisible: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Level Bounds, Kill-Z & Invisible Perimeter Walls';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 460;

    LblH := TLabel.Create(Dialog);
    LblH.Caption := 'Perimeter Blocker Wall Height (Meters):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.MinValue := 1.0;
    SpinH.MaxValue := 500.0;
    SpinH.Increment := 2.0;
    SpinH.DecimalPlaces := 1;
    SpinH.Value := 12.0;
    SpinH.Parent := Dialog;

    LblThick := TLabel.Create(Dialog);
    LblThick.Caption := 'Wall Collider Thickness (Meters):';
    LblThick.Parent := Dialog;

    SpinThick := TFloatSpinEdit.Create(Dialog);
    SpinThick.MinValue := 0.1;
    SpinThick.MaxValue := 50.0;
    SpinThick.Increment := 0.25;
    SpinThick.DecimalPlaces := 2;
    SpinThick.Value := 1.0;
    SpinThick.Parent := Dialog;

    LblPad := TLabel.Create(Dialog);
    LblPad.Caption := 'Outward Margin Padding Around Bounds (Meters):';
    LblPad.Parent := Dialog;

    SpinPad := TFloatSpinEdit.Create(Dialog);
    SpinPad.MinValue := 0.0;
    SpinPad.MaxValue := 500.0;
    SpinPad.Increment := 1.0;
    SpinPad.DecimalPlaces := 1;
    SpinPad.Value := 2.0;
    SpinPad.Parent := Dialog;

    LblKillZ := TLabel.Create(Dialog);
    LblKillZ.Caption := 'Kill-Z / Fall-Catcher Depth Below Floor (Meters):';
    LblKillZ.Parent := Dialog;

    SpinKillZ := TFloatSpinEdit.Create(Dialog);
    SpinKillZ.MinValue := 1.0;
    SpinKillZ.MaxValue := 1000.0;
    SpinKillZ.Increment := 5.0;
    SpinKillZ.DecimalPlaces := 1;
    SpinKillZ.Value := 20.0;
    SpinKillZ.Parent := Dialog;

    CheckCeiling := TCheckBox.Create(Dialog);
    CheckCeiling.Caption := 'Include Top Ceiling Blocker Collider';
    CheckCeiling.Checked := false;
    CheckCeiling.Parent := Dialog;

    CheckKillZ := TCheckBox.Create(Dialog);
    CheckKillZ.Caption := 'Include Bottom Kill-Z Trigger Volume (RBody.Trigger := true)';
    CheckKillZ.Checked := true;
    CheckKillZ.Parent := Dialog;

    CheckInvisible := TCheckBox.Create(Dialog);
    CheckInvisible.Caption := 'Invisible at Runtime (Visible := false; Uncheck for Translucent Guide)';
    CheckInvisible.Checked := false;
    CheckInvisible.Parent := Dialog;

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
    BtnOk.Caption := 'Generate Boundary Walls';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyLevelBoundaryWalls(
        SpinH.Value,
        SpinThick.Value,
        SpinPad.Value,
        SpinKillZ.Value,
        CheckCeiling.Checked,
        CheckKillZ.Checked,
        CheckInvisible.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemLevelBoundaryWallsClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyLevelBoundaryWalls(12.0, 1.0, 2.0, 20.0, false, true, false)
  else
  ShowLevelBoundaryWallDialog;
end;

procedure TDesignFrame.ApplyQuickMaskSetup(const MaskPreset: Integer;
  const MaskWidth, MaskHeight: Single; const InvertMask, AddBorderRing: Boolean;
  const MaskImageUrl: String);

  procedure DisableChildViewportShadows(const C: TCastleUserInterface);
  var
    I: Integer;
  begin
    if C = nil then Exit;
    if C is TCastleViewport then
      TCastleViewport(C).ShadowVolumes := false;
    for I := 0 to C.ControlsCount - 1 do
      DisableChildViewportShadows(C.Controls[I]);
  end;

var
  TargetUI, ParentUI: TCastleUserInterface;
  MaskComp: TCastleMask;
  MaskShape, RingShape: TCastleShape;
  MaskImg: TCastleImageControl;
  SampleContent: TCastleRectangleControl;
  InsertIdx, I: Integer;
  ActualW, ActualH: Single;
begin
  if DesignOwner = nil then Exit;

  TargetUI := SelectedUserInterface;
  if (TargetUI <> nil) and (TargetUI is TCastleMask) then
  begin
    MaskComp := TCastleMask(TargetUI);
    ParentUI := MaskComp.Parent;
  end else
  if (TargetUI <> nil) and (TargetUI <> FDesignRoot) and (TargetUI.Parent <> nil) and Deletable(TargetUI) then
  begin
    ParentUI := TargetUI.Parent;
    InsertIdx := ParentUI.IndexOfControl(TargetUI);
    MaskComp := TCastleMask.Create(DesignOwner);
    MaskComp.Name := ProposeComponentName(TCastleMask, DesignOwner);
    MaskComp.HorizontalAnchorSelf := TargetUI.HorizontalAnchorSelf;
    MaskComp.HorizontalAnchorParent := TargetUI.HorizontalAnchorParent;
    MaskComp.VerticalAnchorSelf := TargetUI.VerticalAnchorSelf;
    MaskComp.VerticalAnchorParent := TargetUI.VerticalAnchorParent;
    MaskComp.Translation := TargetUI.Translation;
    if (TargetUI.Width > 1.0) and (TargetUI.Height > 1.0) then
    begin
      MaskComp.Width := TargetUI.Width;
      MaskComp.Height := TargetUI.Height;
    end else
    begin
      MaskComp.Width := Max(32.0, MaskWidth);
      MaskComp.Height := Max(32.0, MaskHeight);
    end;
    ParentUI.RemoveControl(TargetUI);
    if InsertIdx >= 0 then
      ParentUI.InsertControl(InsertIdx, MaskComp)
    else
      ParentUI.InsertFront(MaskComp);
    TargetUI.Anchor(hpMiddle, 0.0);
    TargetUI.Anchor(vpMiddle, 0.0);
    TargetUI.FullSize := true;
    MaskComp.InsertFront(TargetUI);
  end else
  begin
    if TargetUI <> nil then
      ParentUI := TargetUI
    else if FDesignRoot is TCastleUserInterface then
      ParentUI := TCastleUserInterface(FDesignRoot)
    else
    begin
      ErrorBox('Select a 2D UI control or open a .castle-user-interface design first.');
      Exit;
    end;

    MaskComp := TCastleMask.Create(DesignOwner);
    MaskComp.Name := ProposeComponentName(TCastleMask, DesignOwner);
    MaskComp.Anchor(hpMiddle, 0.0);
    MaskComp.Anchor(vpMiddle, 0.0);
    MaskComp.Width := Max(32.0, MaskWidth);
    MaskComp.Height := Max(32.0, MaskHeight);
    ParentUI.InsertFront(MaskComp);

    SampleContent := TCastleRectangleControl.Create(DesignOwner);
    SampleContent.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'MaskedContent');
    SampleContent.FullSize := true;
    SampleContent.Color := Vector4(0.16, 0.42, 0.68, 0.92);
    MaskComp.InsertFront(SampleContent);
  end;

  ActualW := Max(32.0, MaskWidth);
  ActualH := Max(32.0, MaskHeight);
  MaskComp.Width := ActualW;
  MaskComp.Height := ActualH;
  if InvertMask then
    MaskComp.MaskRendering := mrChildrenWhereNoMask
  else
    MaskComp.MaskRendering := mrChildrenWhereMask;

  // Clear existing stencil children inside MaskComp.Mask
  for I := MaskComp.Mask.ControlsCount - 1 downto 0 do
    FreeComponentRecursively(MaskComp.Mask.Controls[I]);

  if (MaskPreset = 4) and (Trim(MaskImageUrl) <> '') then
  begin
    MaskImg := TCastleImageControl.Create(DesignOwner);
    MaskImg.Name := ProposeComponentName(TCastleImageControl, DesignOwner, 'MaskStencilImage');
    MaskImg.FullSize := true;
    MaskImg.Stretch := true;
    MaskImg.Url := Trim(MaskImageUrl);
    MaskComp.Mask.InsertFront(MaskImg);
  end else
  begin
    MaskShape := TCastleShape.Create(DesignOwner);
    MaskShape.Name := ProposeComponentName(TCastleShape, DesignOwner, 'MaskStencilShape');
    MaskShape.FullSize := true;
    MaskShape.Filled := true;
    MaskShape.Outline := false;
    MaskShape.Color := White;
    case MaskPreset of
      0: MaskShape.ShapeType := stCircle;
      1: MaskShape.ShapeType := stRectangle;
      2: MaskShape.ShapeType := stTriangleUp;
      3: MaskShape.ShapeType := stTriangleDown;
      else MaskShape.ShapeType := stCircle;
    end;
    MaskComp.Mask.InsertFront(MaskShape);
  end;

  if AddBorderRing then
  begin
    RingShape := TCastleShape.Create(DesignOwner);
    RingShape.Name := ProposeComponentName(TCastleShape, DesignOwner, 'MaskBorderFrame');
    RingShape.FullSize := true;
    RingShape.Filled := false;
    RingShape.Outline := true;
    RingShape.OutlineThick := true;
    RingShape.OutlineWidth := 3.0;
    RingShape.OutlineColor := Vector4(0.85, 0.92, 1.0, 0.90);
    case MaskPreset of
      0, 4: RingShape.ShapeType := stCircle;
      1: RingShape.ShapeType := stRectangle;
      2: RingShape.ShapeType := stTriangleUp;
      3: RingShape.ShapeType := stTriangleDown;
    end;
    MaskComp.InsertFront(RingShape);
  end;

  DisableChildViewportShadows(MaskComp);

  UpdateDesign;
  SetSelectedComponent(MaskComp);
  ModifiedOutsideObjectInspector(
    Format('Configure 2D Stencil Mask (%s)', [MaskComp.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickMaskSetupDialog;
var
  Dialog: TForm;
  LblPreset, LblW, LblH, LblUrl: TLabel;
  ComboPreset: TComboBox;
  SpinW, SpinH: TFloatSpinEdit;
  CheckInvert, CheckBorder: TCheckBox;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Stencil Mask (TCastleMask) & Shape Clipping Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Stencil Mask Shape Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Circular Radar / Avatar Portrait Mask (stCircle)');
    ComboPreset.Items.Add('Rectangular Panel / Card Stencil Mask (stRectangle)');
    ComboPreset.Items.Add('Upward Triangle / Shield Crest Mask (stTriangleUp)');
    ComboPreset.Items.Add('Downward Triangle / Pendant Mask (stTriangleDown)');
    ComboPreset.Items.Add('Custom Alpha Image Stencil Mask (TCastleImageControl)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblW := TLabel.Create(Dialog);
    LblW.Caption := 'Mask Container Width (Pixels):';
    LblW.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.MinValue := 32.0;
    SpinW.MaxValue := 4096.0;
    SpinW.Increment := 16.0;
    SpinW.DecimalPlaces := 0;
    if (SelectedUserInterface <> nil) and (SelectedUserInterface.Width > 1.0) then
      SpinW.Value := SelectedUserInterface.Width
    else
      SpinW.Value := 220.0;
    SpinW.Parent := Dialog;

    LblH := TLabel.Create(Dialog);
    LblH.Caption := 'Mask Container Height (Pixels):';
    LblH.Parent := Dialog;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.MinValue := 32.0;
    SpinH.MaxValue := 4096.0;
    SpinH.Increment := 16.0;
    SpinH.DecimalPlaces := 0;
    if (SelectedUserInterface <> nil) and (SelectedUserInterface.Height > 1.0) then
      SpinH.Value := SelectedUserInterface.Height
    else
      SpinH.Value := 220.0;
    SpinH.Parent := Dialog;

    CheckInvert := TCheckBox.Create(Dialog);
    CheckInvert.Caption := 'Invert Stencil Cutout (mrChildrenWhereNoMask — Keyhole / Cutout Hole)';
    CheckInvert.Checked := false;
    CheckInvert.Parent := Dialog;

    CheckBorder := TCheckBox.Create(Dialog);
    CheckBorder.Caption := 'Add Matching Vector Outline Ring / Frame Overlay';
    CheckBorder.Checked := true;
    CheckBorder.Parent := Dialog;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Optional Custom Stencil Image URL (for Preset #5):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    EditUrl.Text := '';
    EditUrl.TextHint := 'castle-data:/ui/mask_alpha.png';
    EditUrl.Parent := UrlPanel;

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
    BtnOk.Caption := 'Apply Stencil Mask';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Alpha Stencil Mask Image';
              OpenDlg.Filter := 'Image Files (*.png;*.webp)|*.png;*.webp|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
              begin
                EditUrl.Text := OpenDlg.Url;
                ComboPreset.ItemIndex := 4;
              end;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickMaskSetup(
              ComboPreset.ItemIndex,
              SpinW.Value,
              SpinH.Value,
              CheckInvert.Checked,
              CheckBorder.Checked,
              EditUrl.Text);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickMaskSetupClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickMaskSetup(0, 220.0, 220.0, false, true, '')
  else
    ShowQuickMaskSetupDialog;
end;

procedure TDesignFrame.ApplyQuickTypography(const FontUrl: String;
  const OptimalSize: Integer; const AntiAliased, DistanceField: Boolean;
  const FontSizeVal, OutlineThick: Integer; const StylePreset: Integer;
  const EntireDesign: Boolean);
var
  FontComp: TCastleFont;
  StyledCount: Integer;
  OutlineCol: TCastleColor;

  procedure ApplyFontToComponent(const C: TComponent);
  var
    UIFont: TCastleUserInterfaceFont;
    Txt3D: TCastleText;
    I: Integer;
  begin
    if C = nil then Exit;
    if C is TCastleUserInterfaceFont then
    begin
      UIFont := TCastleUserInterfaceFont(C);
      if FontComp <> nil then
        UIFont.CustomFont := FontComp;
      if FontSizeVal > 0 then
        UIFont.FontSize := FontSizeVal;
      UIFont.Outline := Max(0, OutlineThick);
      UIFont.OutlineColor := OutlineCol;
      UIFont.OutlineHighQuality := OutlineThick >= 2;
      Inc(StyledCount);
    end else
    if C is TCastleText then
    begin
      Txt3D := TCastleText(C);
      if FontComp <> nil then
        Txt3D.CustomFont := FontComp;
      Inc(StyledCount);
    end;

    if C is TCastleUserInterface then
    begin
      for I := 0 to TCastleUserInterface(C).ControlsCount - 1 do
        ApplyFontToComponent(TCastleUserInterface(C).Controls[I]);
      if C is TCastleViewport then
        ApplyFontToComponent(TCastleViewport(C).Items);
    end else
    if C is TCastleTransform then
      for I := 0 to TCastleTransform(C).Count - 1 do
        ApplyFontToComponent(TCastleTransform(C)[I]);
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
  Child: TComponent;
begin
  if (DesignOwner = nil) or (FDesignRoot = nil) then Exit;

  case StylePreset of
    0: OutlineCol := Vector4(0.05, 0.06, 0.08, 0.95); // Crisp Dark Shadow Outline
    1: OutlineCol := Vector4(0.10, 0.55, 0.85, 0.92); // Sci-Fi Cyan Glow Outline
    2: OutlineCol := Vector4(0.45, 0.25, 0.05, 0.95); // RPG Warm Bronze Outline
    else OutlineCol := Vector4(0.95, 0.96, 0.98, 0.90); // Inverted Light Halo Outline
  end;

  FontComp := nil;
  if SelectedComponent is TCastleFont then
    FontComp := TCastleFont(SelectedComponent)
  else if FDesignRoot is TCastleComponent then
    for Child in TCastleComponent(FDesignRoot).NonVisualComponentsEnumerate do
      if Child is TCastleFont then
      begin
        FontComp := TCastleFont(Child);
        Break;
      end;

  if Trim(FontUrl) <> '' then
  begin
    if (FontComp = nil) and (FDesignRoot is TCastleComponent) then
    begin
      FontComp := TCastleFont.Create(DesignOwner);
      FontComp.Name := ProposeComponentName(TCastleFont, DesignOwner, 'GameCustomFont');
      TCastleComponent(FDesignRoot).AddNonVisualComponent(FontComp);
    end;
    if FontComp <> nil then
    begin
      FontComp.OptimalSize := Max(8, OptimalSize);
      FontComp.AntiAliased := AntiAliased;
      FontComp.DistanceField := DistanceField;
      FontComp.Url := Trim(FontUrl);
    end;
  end;

  StyledCount := 0;
  if EntireDesign then
    ApplyFontToComponent(FDesignRoot)
  else
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          ApplyFontToComponent(SelectedList[I])
      else
        ApplyFontToComponent(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  UpdateDesign;
  if FontComp <> nil then
    SetSelectedComponent(FontComp);
  ModifiedOutsideObjectInspector(
    Format('Apply Typography & Outline Style to %d Control(s)', [StyledCount]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickTypographyDialog;
var
  Dialog: TForm;
  LblUrl, LblOpt, LblSize, LblOut, LblStyle: TLabel;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  SpinOpt, SpinSize, SpinOutline: TSpinEdit;
  CheckAA, CheckSDF, CheckEntire: TCheckBox;
  ComboStyle: TComboBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick Custom Font (TCastleFont) & Typography Outline Styler';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Optional TTF / OTF Font File URL (Creates / Updates TCastleFont):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    if SelectedComponent is TCastleFont then
      EditUrl.Text := TCastleFont(SelectedComponent).Url
    else
      EditUrl.Text := '';
    EditUrl.TextHint := 'Leave empty to style existing font with outline & size';
    EditUrl.Parent := UrlPanel;

    LblOpt := TLabel.Create(Dialog);
    LblOpt.Caption := 'TCastleFont Optimal Texture Size (Pixels):';
    LblOpt.Parent := Dialog;

    SpinOpt := TSpinEdit.Create(Dialog);
    SpinOpt.MinValue := 8;
    SpinOpt.MaxValue := 200;
    SpinOpt.Value := 32;
    SpinOpt.Parent := Dialog;

    CheckAA := TCheckBox.Create(Dialog);
    CheckAA.Caption := 'Smooth Anti-Aliased Font Atlas (AntiAliased := true)';
    CheckAA.Checked := true;
    CheckAA.Parent := Dialog;

    CheckSDF := TCheckBox.Create(Dialog);
    CheckSDF.Caption := 'Signed Distance Field Rendering (DistanceField := true for 3D / Scaling)';
    CheckSDF.Checked := false;
    CheckSDF.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Target UI Control FontSize (0 = Keep Existing Size):';
    LblSize.Parent := Dialog;

    SpinSize := TSpinEdit.Create(Dialog);
    SpinSize.MinValue := 0;
    SpinSize.MaxValue := 160;
    SpinSize.Value := 0;
    SpinSize.Parent := Dialog;

    LblOut := TLabel.Create(Dialog);
    LblOut.Caption := 'Text Outline Thickness (Pixels, 0 = No Outline):';
    LblOut.Parent := Dialog;

    SpinOutline := TSpinEdit.Create(Dialog);
    SpinOutline.MinValue := 0;
    SpinOutline.MaxValue := 12;
    SpinOutline.Value := 2;
    SpinOutline.Parent := Dialog;

    LblStyle := TLabel.Create(Dialog);
    LblStyle.Caption := 'Outline Color Preset:';
    LblStyle.Parent := Dialog;

    ComboStyle := TComboBox.Create(Dialog);
    ComboStyle.Style := csDropDownList;
    ComboStyle.Items.Add('Crisp Dark Shadow Outline (High-Contrast HUD Readability)');
    ComboStyle.Items.Add('Sci-Fi Cyan Glow Outline');
    ComboStyle.Items.Add('RPG Warm Dark Bronze Outline');
    ComboStyle.Items.Add('Light Halo Outline (For Dark Text)');
    ComboStyle.ItemIndex := 0;
    ComboStyle.Parent := Dialog;

    CheckEntire := TCheckBox.Create(Dialog);
    CheckEntire.Caption := 'Apply Across Entire Design (Unchecked = Selected Subtree Only)';
    CheckEntire.Checked := true;
    CheckEntire.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Typography';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Font File (.ttf / .otf)';
              OpenDlg.Filter := 'Font Files (*.ttf;*.otf)|*.ttf;*.otf|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickTypography(
              EditUrl.Text,
              SpinOpt.Value,
              CheckAA.Checked,
              CheckSDF.Checked,
              SpinSize.Value,
              SpinOutline.Value,
              ComboStyle.ItemIndex,
              CheckEntire.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickTypographyClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickTypography('', 32, true, false, 0, 2, 0, true)
  else
    ShowQuickTypographyDialog;
end;

procedure TDesignFrame.ApplyQuickComponentFactory(const TemplateUrl: String;
  const ExportCurrentSelection: Boolean; const SpawnCount: Integer;
  const SpawnSpacing: Single);
var
  FactoryComp: TCastleComponentFactory;
  FinalUrl: String;
  SaveDlg: TCastleSaveDialog;
  Sel: TComponent;
  I: Integer;
  SpawnedComp: TComponent;
  SpawnedT, ParentT: TCastleTransform;
  SpawnedUI, ParentUI: TCastleUserInterface;
  BasePos: TVector3;
begin
  if (DesignOwner = nil) or not (FDesignRoot is TCastleComponent) then Exit;

  FinalUrl := Trim(TemplateUrl);
  Sel := SelectedComponent;

  if ExportCurrentSelection and (Sel <> nil) and (Sel <> FDesignRoot) and
     ((Sel is TCastleTransform) or (Sel is TCastleUserInterface)) then
  begin
    if FinalUrl = '' then
    begin
      SaveDlg := TCastleSaveDialog.Create(Self);
      try
        SaveDlg.AdviceDataDirectory := true;
        if Sel is TCastleTransform then
        begin
          SaveDlg.Title := 'Export Selected Transform as Factory Prefab (.castle-transform)';
          SaveDlg.DefaultExt := 'castle-transform';
          SaveDlg.Filter := 'Castle Transform Design (*.castle-transform)|*.castle-transform|All Files (*.*)|*.*';
        end else
        begin
          SaveDlg.Title := 'Export Selected UI as Factory Prefab (.castle-user-interface)';
          SaveDlg.DefaultExt := 'castle-user-interface';
          SaveDlg.Filter := 'Castle UI Design (*.castle-user-interface)|*.castle-user-interface|All Files (*.*)|*.*';
        end;
        if not SaveDlg.Execute then Exit;
        FinalUrl := SaveDlg.Url;
      finally
        FreeAndNil(SaveDlg);
      end;
    end;

    if Sel is TCastleTransform then
      TransformSave(TCastleTransform(Sel), FinalUrl)
    else if Sel is TCastleUserInterface then
      UserInterfaceSave(TCastleUserInterface(Sel), FinalUrl);
  end;

  if SelectedComponent is TCastleComponentFactory then
    FactoryComp := TCastleComponentFactory(SelectedComponent)
  else
  begin
    FactoryComp := TCastleComponentFactory.Create(DesignOwner);
    FactoryComp.Name := ProposeComponentName(TCastleComponentFactory, DesignOwner, 'PrefabFactory');
    TCastleComponent(FDesignRoot).AddNonVisualComponent(FactoryComp);
  end;

  if FinalUrl <> '' then
    FactoryComp.Url := FinalUrl;

  if (SpawnCount > 0) and (Trim(FactoryComp.Url) <> '') then
  begin
    ParentT := nil;
    if CurrentTransform <> nil then
    begin
      BasePos := CurrentTransform.Translation;
      if CurrentTransform.Parent <> nil then
        ParentT := CurrentTransform.Parent
      else
        ParentT := CurrentTransform;
    end else
    if CurrentViewport <> nil then
    begin
      ParentT := CurrentViewport.Items;
      BasePos := Vector3(0.0, 0.0, 0.0);
    end else
    if FDesignRoot is TCastleTransform then
    begin
      ParentT := TCastleTransform(FDesignRoot);
      BasePos := Vector3(0.0, 0.0, 0.0);
    end;

    ParentUI := nil;
    if SelectedUserInterface <> nil then
      ParentUI := SelectedUserInterface
    else if FDesignRoot is TCastleUserInterface then
      ParentUI := TCastleUserInterface(FDesignRoot);

    for I := 0 to SpawnCount - 1 do
    begin
      SpawnedComp := FactoryComp.ComponentLoad(DesignOwner);
      if SpawnedComp is TCastleTransform then
      begin
        SpawnedT := TCastleTransform(SpawnedComp);
        SpawnedT.Name := ProposeComponentName( TComponentClass(SpawnedT.ClassType), DesignOwner, SpawnedT.Name);
        SpawnedT.Translation := BasePos + Vector3((I + 1) * SpawnSpacing, 0.0, 0.0);
        if ParentT <> nil then
          ParentT.Add(SpawnedT);
      end else
      if SpawnedComp is TCastleUserInterface then
      begin
        SpawnedUI := TCastleUserInterface(SpawnedComp);
        SpawnedUI.Name := ProposeComponentName(TComponentClass(SpawnedUI.ClassType), DesignOwner, SpawnedUI.Name);
        SpawnedUI.Translation := SpawnedUI.Translation + Vector2((I + 1) * SpawnSpacing * 16.0, 0.0);
        if ParentUI <> nil then
          ParentUI.InsertFront(SpawnedUI);
      end;
    end;
  end;

  UpdateDesign;
  SetSelectedComponent(FactoryComp);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleComponentFactory (%s)', [FactoryComp.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickComponentFactoryDialog;
var
  Dialog: TForm;
  LblUrl, LblCount, LblStep: TLabel;
  UrlPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  CheckExport: TCheckBox;
  SpinCount: TSpinEdit;
  SpinStep: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick Component Factory (TCastleComponentFactory) & Spawner Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Template Design URL (.castle-transform or .castle-user-interface):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    if SelectedComponent is TCastleComponentFactory then
      EditUrl.Text := TCastleComponentFactory(SelectedComponent).Url
    else
      EditUrl.Text := '';
    EditUrl.TextHint := 'castle-data:/prefabs/projectile.castle-transform';
    EditUrl.Parent := UrlPanel;

    CheckExport := TCheckBox.Create(Dialog);
    CheckExport.Caption := 'Save Currently Selected Component as New Prefab File & Bind to Factory';
    CheckExport.Checked := false;
    CheckExport.Enabled := (SelectedComponent <> nil) and (SelectedComponent <> FDesignRoot) and
      ((SelectedComponent is TCastleTransform) or (SelectedComponent is TCastleUserInterface));
    CheckExport.Parent := Dialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Caption := 'Optional Test Instances to Spawn Now via Factory.ComponentLoad (0 = None):';
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.MinValue := 0;
    SpinCount.MaxValue := 50;
    SpinCount.Value := 0;
    SpinCount.Parent := Dialog;

    LblStep := TLabel.Create(Dialog);
    LblStep.Caption := 'Test Instance Offset Spacing (Meters / 16x Pixels):';
    LblStep.Parent := Dialog;

    SpinStep := TFloatSpinEdit.Create(Dialog);
    SpinStep.MinValue := 0.25;
    SpinStep.MaxValue := 500.0;
    SpinStep.Increment := 0.5;
    SpinStep.DecimalPlaces := 2;
    SpinStep.Value := 2.0;
    SpinStep.Parent := Dialog;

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
    BtnOk.Caption := 'Create Factory';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Template Design File';
              OpenDlg.Filter := 'Castle Designs (*.castle-transform;*.castle-user-interface)|*.castle-transform;*.castle-user-interface|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickComponentFactory(
              EditUrl.Text,
              CheckExport.Checked,
              SpinCount.Value,
              SpinStep.Value);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickComponentFactoryClick(Sender: TObject);
begin
  ShowQuickComponentFactoryDialog;
end;

procedure TDesignFrame.ApplyQuickShapeGenerator(const ShapePreset: Integer;
  const WidgetSize, OutlineWidthVal: Single; const ColorPreset: Integer);
var
  ParentUI, RootWidget: TCastleUserInterface;
  FillCol, OutCol: TCastleColor;
  Sz, OutW: Single;

  function CreateStyledShape(const BaseName: String; const AType: TShapeType;
    const W, H: Single; const IsFilled, HasOutline: Boolean;
    const FCol, OCol: TCastleColor): TCastleShape;
  begin
    Result := TCastleShape.Create(DesignOwner);
    Result.Name := ProposeComponentName(TCastleShape, DesignOwner, BaseName);
    Result.ShapeType := AType;
    Result.Width := W;
    Result.Height := H;
    Result.Filled := IsFilled;
    Result.Color := FCol;
    Result.Outline := HasOutline;
    Result.OutlineThick := HasOutline and (OutW > 1.0);
    Result.OutlineWidth := OutW;
    Result.OutlineColor := OCol;
  end;

var
  S1, S2, S3, S4: TCastleShape;
  Lbl: TCastleLabel;
begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI parent or open a .castle-user-interface design first.');
    Exit;
  end;

  Sz := Max(16.0, WidgetSize);
  OutW := Max(1.0, OutlineWidthVal);

  case ColorPreset of
    0: // Quest Gold & Amber
      begin
        FillCol := Vector4(0.98, 0.80, 0.18, 0.92);
        OutCol := Vector4(1.0, 0.95, 0.65, 1.0);
      end;
    1: // Sci-Fi Tactical Cyan
      begin
        FillCol := Vector4(0.12, 0.78, 0.96, 0.85);
        OutCol := Vector4(0.65, 0.95, 1.0, 1.0);
      end;
    2: // Danger Crimson Red
      begin
        FillCol := Vector4(0.95, 0.18, 0.20, 0.90);
        OutCol := Vector4(1.0, 0.72, 0.72, 1.0);
      end;
    else // Emerald Friendly Green
      begin
        FillCol := Vector4(0.18, 0.88, 0.42, 0.90);
        OutCol := Vector4(0.75, 1.0, 0.82, 1.0);
      end;
  end;

  case ShapePreset of
    0: // Quest Objective Down-Arrow Pointer
      begin
        RootWidget := TCastleUserInterface.Create(DesignOwner);
        RootWidget.Name := ProposeComponentName(TCastleUserInterface, DesignOwner, 'QuestArrowPointer');
        RootWidget.Width := Sz;
        RootWidget.Height := Sz * 1.25;
        RootWidget.Anchor(hpMiddle, 0.0);
        RootWidget.Anchor(vpMiddle, 0.0);
        ParentUI.InsertFront(RootWidget);

        S1 := CreateStyledShape('ArrowHeadDown', stTriangleDown, Sz, Sz * 0.75, true, true, FillCol, OutCol);
        S1.Anchor(hpMiddle, 0.0);
        S1.Anchor(vpBottom, 0.0);
        RootWidget.InsertFront(S1);

        S2 := CreateStyledShape('ArrowDiamondTop', stCircle, Sz * 0.36, Sz * 0.36, true, true, OutCol, FillCol);
        S2.Anchor(hpMiddle, 0.0);
        S2.Anchor(vpTop, 0.0);
        RootWidget.InsertFront(S2);
      end;
    1: // Circular Radar Blip / Badge Ring
      begin
        RootWidget := CreateStyledShape('CircularBadgeShape', stCircle, Sz, Sz, true, true, FillCol, OutCol);
        RootWidget.Anchor(hpMiddle, 0.0);
        RootWidget.Anchor(vpMiddle, 0.0);
        ParentUI.InsertFront(RootWidget);
      end;
    2: // Compass North/South Diamond Indicator
      begin
        RootWidget := TCastleUserInterface.Create(DesignOwner);
        RootWidget.Name := ProposeComponentName(TCastleUserInterface, DesignOwner, 'CompassDiamond');
        RootWidget.Width := Sz * 0.75;
        RootWidget.Height := Sz * 1.4;
        RootWidget.Anchor(hpMiddle, 0.0);
        RootWidget.Anchor(vpMiddle, 0.0);
        ParentUI.InsertFront(RootWidget);

        S1 := CreateStyledShape('CompassNorthNeedle', stTriangleUp, Sz * 0.75, Sz * 0.70, true, true,
          Vector4(0.95, 0.22, 0.22, 0.95), OutCol);
        S1.Anchor(hpMiddle, 0.0);
        S1.Anchor(vpTop, 0.0);
        RootWidget.InsertFront(S1);

        S2 := CreateStyledShape('CompassSouthNeedle', stTriangleDown, Sz * 0.75, Sz * 0.70, true, true,
          Vector4(0.82, 0.86, 0.92, 0.85), OutCol);
        S2.Anchor(hpMiddle, 0.0);
        S2.Anchor(vpBottom, 0.0);
        RootWidget.InsertFront(S2);
      end;
    3: // Warning Triangle Sign (!)
      begin
        RootWidget := CreateStyledShape('WarningTriangleSign', stTriangleUp, Sz, Sz * 0.90, true, true, FillCol, OutCol);
        RootWidget.Anchor(hpMiddle, 0.0);
        RootWidget.Anchor(vpMiddle, 0.0);
        ParentUI.InsertFront(RootWidget);

        Lbl := TCastleLabel.Create(DesignOwner);
        Lbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'WarningExclamation');
        Lbl.Caption := '!';
        Lbl.FontSize := Max(12.0, Sz * 0.45);
        Lbl.Outline := 2;
        Lbl.OutlineColor := Vector4(0.05, 0.05, 0.05, 1.0);
        Lbl.Color := White;
        Lbl.Anchor(hpMiddle, 0.0);
        Lbl.Anchor(vpBottom, Sz * 0.12);
        RootWidget.InsertFront(Lbl);
      end;
    else // 4: 4-Triangle Target Lock Reticle Ring
      begin
        RootWidget := TCastleUserInterface.Create(DesignOwner);
        RootWidget.Name := ProposeComponentName(TCastleUserInterface, DesignOwner, 'TargetLockReticle');
        RootWidget.Width := Sz * 1.6;
        RootWidget.Height := Sz * 1.6;
        RootWidget.Anchor(hpMiddle, 0.0);
        RootWidget.Anchor(vpMiddle, 0.0);
        ParentUI.InsertFront(RootWidget);

        S1 := CreateStyledShape('ReticleRing', stCircle, Sz * 1.2, Sz * 1.2, false, true, FillCol, OutCol);
        S1.Anchor(hpMiddle, 0.0);
        S1.Anchor(vpMiddle, 0.0);
        RootWidget.InsertFront(S1);

        S2 := CreateStyledShape('ReticleTopTick', stTriangleDown, Sz * 0.28, Sz * 0.28, true, false, FillCol, OutCol);
        S2.Anchor(hpMiddle, 0.0);
        S2.Anchor(vpTop, 0.0);
        RootWidget.InsertFront(S2);

        S3 := CreateStyledShape('ReticleBottomTick', stTriangleUp, Sz * 0.28, Sz * 0.28, true, false, FillCol, OutCol);
        S3.Anchor(hpMiddle, 0.0);
        S3.Anchor(vpBottom, 0.0);
        RootWidget.InsertFront(S3);

        S4 := CreateStyledShape('ReticleLeftTick', stTriangleRight, Sz * 0.28, Sz * 0.28, true, false, FillCol, OutCol);
        S4.Anchor(hpLeft, 0.0);
        S4.Anchor(vpMiddle, 0.0);
        RootWidget.InsertFront(S4);

        S1 := CreateStyledShape('ReticleRightTick', stTriangleLeft, Sz * 0.28, Sz * 0.28, true, false, FillCol, OutCol);
        S1.Anchor(hpRight, 0.0);
        S1.Anchor(vpMiddle, 0.0);
        RootWidget.InsertFront(S1);
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(RootWidget);
  ModifiedOutsideObjectInspector(
    Format('Generate 2D Vector Shape Widget (%s)', [RootWidget.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickShapeGeneratorDialog;
var
  Dialog: TForm;
  LblPreset, LblSize, LblOut, LblColor: TLabel;
  ComboPreset, ComboColor: TComboBox;
  SpinSize, SpinOut: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Vector Shape (TCastleShape) Badge, Pointer & Reticle Generator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Vector Shape Widget Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Quest Objective Down-Arrow Pointer (stTriangleDown + Top Jewel)');
    ComboPreset.Items.Add('Circular Badge / Radar Blip Dot (stCircle + Thick Outline)');
    ComboPreset.Items.Add('Compass North/South Diamond Needle (stTriangleUp + stTriangleDown)');
    ComboPreset.Items.Add('Hazard Warning Triangle Sign (!) (stTriangleUp + Label)');
    ComboPreset.Items.Add('4-Triangle Target Lock Reticle & Ring');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Base Widget Size (Pixels):';
    LblSize.Parent := Dialog;

    SpinSize := TFloatSpinEdit.Create(Dialog);
    SpinSize.MinValue := 16.0;
    SpinSize.MaxValue := 1024.0;
    SpinSize.Increment := 8.0;
    SpinSize.DecimalPlaces := 0;
    SpinSize.Value := 64.0;
    SpinSize.Parent := Dialog;

    LblOut := TLabel.Create(Dialog);
    LblOut.Caption := 'Vector Outline Width (Pixels):';
    LblOut.Parent := Dialog;

    SpinOut := TFloatSpinEdit.Create(Dialog);
    SpinOut.MinValue := 1.0;
    SpinOut.MaxValue := 24.0;
    SpinOut.Increment := 0.5;
    SpinOut.DecimalPlaces := 1;
    SpinOut.Value := 2.5;
    SpinOut.Parent := Dialog;

    LblColor := TLabel.Create(Dialog);
    LblColor.Caption := 'Color Palette Swatch:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Quest Gold & Warm Amber');
    ComboColor.Items.Add('Sci-Fi Tactical Cyan');
    ComboColor.Items.Add('Danger / Hostile Crimson Red');
    ComboColor.Items.Add('Friendly / Waypoint Emerald Green');
    ComboColor.ItemIndex := 0;
    ComboColor.Parent := Dialog;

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
    BtnOk.Caption := 'Generate Shape Widget';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickShapeGenerator(
        ComboPreset.ItemIndex,
        SpinSize.Value,
        SpinOut.Value,
        ComboColor.ItemIndex);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickShapeGeneratorClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickShapeGenerator(0, 64.0, 2.5, 0)
  else
    ShowQuickShapeGeneratorDialog;
end;

procedure TDesignFrame.ApplyQuickInteractiveForm(const FormPreset: Integer;
  const AddPeriodicTimer: Boolean; const TimerIntervalSec: Single);
var
  ParentUI: TCastleUserInterface;
  Card: TCastleRectangleControl;
  VGroup: TCastleVerticalGroup;
  HeaderLbl: TCastleLabel;
  TimerComp: TCastleTimer;

  procedure AddFloatSliderRow(const RowName, CapText: String;
    const MinVal, MaxVal, DefVal: Single);
  var
    Row: TCastleHorizontalGroup;
    Lbl: TCastleLabel;
    Slider: TCastleFloatSlider;
  begin
    Row := TCastleHorizontalGroup.Create(DesignOwner);
    Row.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'Row' + RowName);
    Row.Spacing := 14.0;
    Row.Alignment := vpMiddle;
    VGroup.InsertFront(Row);

    Lbl := TCastleLabel.Create(DesignOwner);
    Lbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'Label' + RowName);
    Lbl.Caption := CapText;
    Lbl.FontSize := 18;
    Lbl.Color := Vector4(0.90, 0.94, 0.98, 1.0);
    Row.InsertFront(Lbl);

    Slider := TCastleFloatSlider.Create(DesignOwner);
    Slider.Name := ProposeComponentName(TCastleFloatSlider, DesignOwner, 'Slider' + RowName);
    Slider.Width := 220;
    Slider.Height := 30;
    Slider.Min := MinVal;
    Slider.Max := MaxVal;
    Slider.Value := DefVal;
    Row.InsertFront(Slider);
  end;

  procedure AddIntSliderRow(const RowName, CapText: String;
    const MinVal, MaxVal, DefVal: Integer);
  var
    Row: TCastleHorizontalGroup;
    Lbl: TCastleLabel;
    Slider: TCastleIntegerSlider;
  begin
    Row := TCastleHorizontalGroup.Create(DesignOwner);
    Row.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'Row' + RowName);
    Row.Spacing := 14.0;
    Row.Alignment := vpMiddle;
    VGroup.InsertFront(Row);

    Lbl := TCastleLabel.Create(DesignOwner);
    Lbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'Label' + RowName);
    Lbl.Caption := CapText;
    Lbl.FontSize := 18;
    Lbl.Color := Vector4(0.90, 0.94, 0.98, 1.0);
    Row.InsertFront(Lbl);

    Slider := TCastleIntegerSlider.Create(DesignOwner);
    Slider.Name := ProposeComponentName(TCastleIntegerSlider, DesignOwner, 'Slider' + RowName);
    Slider.Width := 220;
    Slider.Height := 30;
    Slider.Min := MinVal;
    Slider.Max := MaxVal;
    Slider.Value := DefVal;
    Row.InsertFront(Slider);
  end;

  procedure AddEditRow(const RowName, CapText, PlaceholderStr: String;
    const EditKind: Integer);
  var
    Row: TCastleHorizontalGroup;
    Lbl: TCastleLabel;
    EdText: TCastleEdit;
    EdFloat: TCastleFloatEdit;
    EdInt: TCastleIntegerEdit;
  begin
    Row := TCastleHorizontalGroup.Create(DesignOwner);
    Row.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'Row' + RowName);
    Row.Spacing := 14.0;
    Row.Alignment := vpMiddle;
    VGroup.InsertFront(Row);

    Lbl := TCastleLabel.Create(DesignOwner);
    Lbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'Label' + RowName);
    Lbl.Caption := CapText;
    Lbl.FontSize := 18;
    Lbl.Color := Vector4(0.90, 0.94, 0.98, 1.0);
    Row.InsertFront(Lbl);

    if EditKind = 1 then
    begin
      EdInt := TCastleIntegerEdit.Create(DesignOwner);
      EdInt.Name := ProposeComponentName(TCastleIntegerEdit, DesignOwner, 'Edit' + RowName);
      EdInt.Width := 180;
      EdInt.Value := 27015;
      Row.InsertFront(EdInt);
    end else
    if EditKind = 2 then
    begin
      EdFloat := TCastleFloatEdit.Create(DesignOwner);
      EdFloat.Name := ProposeComponentName(TCastleFloatEdit, DesignOwner, 'Edit' + RowName);
      EdFloat.Width := 180;
      EdFloat.Value := 1.0;
      Row.InsertFront(EdFloat);
    end else
    begin
      EdText := TCastleEdit.Create(DesignOwner);
      EdText.Name := ProposeComponentName(TCastleEdit, DesignOwner, 'Edit' + RowName);
      EdText.Width := 220;
      EdText.Placeholder := PlaceholderStr;
      Row.InsertFront(EdText);
    end;
  end;

begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI parent or open a .castle-user-interface design first.');
    Exit;
  end;

  Card := TCastleRectangleControl.Create(DesignOwner);
  Card.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'InteractiveFormCard');
  Card.Width := 480;
  Card.Height := 300;
  Card.Anchor(hpMiddle, 0.0);
  Card.Anchor(vpMiddle, 0.0);
  Card.Color := Vector4(0.08, 0.11, 0.16, 0.92);
  Card.Border.AllSides := 2;
  Card.BorderColor := Vector4(0.28, 0.62, 0.92, 0.85);
  ParentUI.InsertFront(Card);

  VGroup := TCastleVerticalGroup.Create(DesignOwner);
  VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'FormRowsGroup');
  VGroup.Anchor(hpMiddle, 0.0);
  VGroup.Anchor(vpMiddle, 0.0);
  VGroup.Spacing := 14.0;
  VGroup.Padding := 18.0;
  Card.InsertFront(VGroup);

  HeaderLbl := TCastleLabel.Create(DesignOwner);
  HeaderLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'FormHeaderLabel');
  HeaderLbl.FontSize := 24;
  HeaderLbl.Outline := 2;
  HeaderLbl.OutlineColor := Vector4(0.02, 0.04, 0.08, 1.0);
  HeaderLbl.Color := Vector4(0.98, 0.88, 0.45, 1.0);
  VGroup.InsertFront(HeaderLbl);

  case FormPreset of
    0: // Audio, FOV & Sensitivity Sliders Form
      begin
        HeaderLbl.Caption := 'AUDIO & CAMERA SETTINGS';
        AddFloatSliderRow('MasterVolume', 'Master Volume:', 0.0, 1.0, 0.85);
        AddFloatSliderRow('MouseSensitivity', 'Mouse Look Sensitivity:', 0.1, 5.0, 1.0);
        AddIntSliderRow('CameraFov', 'Field of View (deg):', 60, 120, 90);
      end;
    1: // Player Profile & Server Join Input Form
      begin
        HeaderLbl.Caption := 'PLAYER PROFILE & SERVER';
        AddEditRow('PlayerName', 'Player Callsign:', 'Enter hero name...', 0);
        AddEditRow('ServerHost', 'Server Address:', '127.0.0.1', 0);
        AddEditRow('ServerPort', 'Server Port:', '', 1);
      end;
    else // 2: Gameplay Tuning & Timer Card
      begin
        HeaderLbl.Caption := 'GAMEPLAY PARAMETERS';
        AddEditRow('WorldSeed', 'World Seed Name:', 'CastleSeed42', 0);
        AddEditRow('TimeScale', 'Simulation Speed:', '', 2);
        AddIntSliderRow('DifficultyTier', 'Difficulty Tier:', 1, 5, 2);
      end;
  end;

  if AddPeriodicTimer then
  begin
    TimerComp := TCastleTimer.Create(DesignOwner);
    TimerComp.Name := ProposeComponentName(TCastleTimer, DesignOwner, 'PeriodicUpdateTimer');
    TimerComp.IntervalSeconds := Max(0.05, TimerIntervalSec);
    Card.InsertFront(TimerComp);
  end;

  UpdateDesign;
  SetSelectedComponent(Card);
  ModifiedOutsideObjectInspector(
    Format('Generate Interactive 2D Form Card (%s)', [Card.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickInteractiveFormDialog;
var
  Dialog: TForm;
  LblPreset, LblInt: TLabel;
  ComboPreset: TComboBox;
  CheckTimer: TCheckBox;
  SpinInt: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Timer, Slider & Input Form Builder';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Interactive 2D Form Card Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Audio, Mouse Sensitivity & FOV Sliders (TCastleFloatSlider + TCastleIntegerSlider)');
    ComboPreset.Items.Add('Player Profile & Server Join Inputs (TCastleEdit + TCastleIntegerEdit)');
    ComboPreset.Items.Add('Gameplay Seed, Speed & Difficulty Card (TCastleEdit + TCastleFloatEdit + Slider)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    CheckTimer := TCheckBox.Create(Dialog);
    CheckTimer.Caption := 'Include Periodic TCastleTimer Component Inside Card';
    CheckTimer.Checked := true;
    CheckTimer.Parent := Dialog;

    LblInt := TLabel.Create(Dialog);
    LblInt.Caption := 'TCastleTimer IntervalSeconds:';
    LblInt.Parent := Dialog;

    SpinInt := TFloatSpinEdit.Create(Dialog);
    SpinInt.MinValue := 0.05;
    SpinInt.MaxValue := 3600.0;
    SpinInt.Increment := 0.25;
    SpinInt.DecimalPlaces := 2;
    SpinInt.Value := 1.00;
    SpinInt.Parent := Dialog;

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
    BtnOk.Caption := 'Build Form Card';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickInteractiveForm(
        ComboPreset.ItemIndex,
        CheckTimer.Checked,
        SpinInt.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickInteractiveFormClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickInteractiveForm(0, true, 1.0)
  else
    ShowQuickInteractiveFormDialog;
end;

procedure TDesignFrame.ApplyQuickTouchNavigation(const TouchPreset: Integer;
  const ControlScale: Single; const AutoTouchDevice: Boolean);
var
  ParentUI: TCastleUserInterface;
  TouchNav: TCastleTouchNavigation;
  TargetVP: TCastleViewport;
begin
  if DesignOwner = nil then Exit;

  TargetVP := CurrentViewport;
  TouchNav := nil;
  ParentUI := nil;

  if SelectedUserInterface is TCastleTouchNavigation then
  begin
    TouchNav := TCastleTouchNavigation(SelectedUserInterface);
    ParentUI := TouchNav.Parent;
  end else
  if TargetVP <> nil then
    ParentUI := TargetVP
  else
  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else
  if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot);

  if (TouchNav = nil) and (ParentUI = nil) then
  begin
    ErrorBox('Select a TCastleViewport or 2D UI container first.');
    Exit;
  end;

  if TouchNav = nil then
  begin
    TouchNav := TCastleTouchNavigation.Create(DesignOwner);
    TouchNav.Name := ProposeComponentName(TCastleTouchNavigation, DesignOwner);
    TouchNav.FullSize := true;
    ParentUI.InsertFront(TouchNav);
  end;

  if (TouchNav.Viewport = nil) and (TargetVP <> nil) then
    TouchNav.Viewport := TargetVP;

  TouchNav.Scale := Max(0.25, ControlScale);
  TouchNav.AutoTouchInterface := AutoTouchDevice;

  case TouchPreset of
    0: // Dual Virtual Touchsticks (Walk + Rotate)
      begin
        TouchNav.AutoWalkTouchInterface := tiWalkRotate;
        if not AutoTouchDevice then
          TouchNav.TouchInterface := tiWalkRotate;
      end;
    1: // Single Walk + Side-Rotate Stick
      begin
        TouchNav.AutoWalkTouchInterface := tiWalk;
        if not AutoTouchDevice then
          TouchNav.TouchInterface := tiWalk;
      end;
    2: // Dual 3D Flight + Walk Touchsticks (tiFlyWalk)
      begin
        TouchNav.AutoWalkTouchInterface := tiFlyWalk;
        if not AutoTouchDevice then
          TouchNav.TouchInterface := tiFlyWalk;
      end;
    else // 3: 2D / Examine Panning Touchstick (tiPan)
      begin
        TouchNav.AutoExamineTouchInterface := tiPan;
        if not AutoTouchDevice then
          TouchNav.TouchInterface := tiPan;
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(TouchNav);
  ModifiedOutsideObjectInspector(
    Format('Configure TCastleTouchNavigation (%s)', [TouchNav.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickTouchNavigationDialog;
var
  Dialog: TForm;
  LblPreset, LblScale: TLabel;
  ComboPreset: TComboBox;
  SpinScale: TFloatSpinEdit;
  CheckAuto: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Touch Navigation (TCastleTouchNavigation) & Mobile Joystick Setup';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Touch Navigation Virtual Joystick Layout:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Dual Virtual Touchsticks — Left Walk + Right Look/Rotate (tiWalkRotate)');
    ComboPreset.Items.Add('Single Left Touchstick — Walk + Side Turn (tiWalk)');
    ComboPreset.Items.Add('Dual 3D Flight & Walk Touchsticks (tiFlyWalk)');
    ComboPreset.Items.Add('Examine / 2D Camera Pan Touchstick (tiPan)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblScale := TLabel.Create(Dialog);
    LblScale.Caption := 'Touch Gizmo Visual Scale Multiplier (Scale):';
    LblScale.Parent := Dialog;

    SpinScale := TFloatSpinEdit.Create(Dialog);
    SpinScale.MinValue := 0.25;
    SpinScale.MaxValue := 4.0;
    SpinScale.Increment := 0.10;
    SpinScale.DecimalPlaces := 2;
    SpinScale.Value := 1.00;
    SpinScale.Parent := Dialog;

    CheckAuto := TCheckBox.Create(Dialog);
    CheckAuto.Caption := 'Auto-Adjust From Active Viewport Navigation (AutoTouchInterface := true)';
    CheckAuto.Checked := false;
    CheckAuto.Parent := Dialog;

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
    BtnOk.Caption := 'Create Touch Navigation';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickTouchNavigation(
        ComboPreset.ItemIndex,
        SpinScale.Value,
        CheckAuto.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickTouchNavClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickTouchNavigation(0, 1.0, false)
  else
    ShowQuickTouchNavigationDialog;
end;

procedure TDesignFrame.ApplyQuickToggleGroup(const TogglePreset: Integer;
  const UsePillToggleButtons: Boolean; const FontSizeVal: Single);
var
  ParentUI: TCastleUserInterface;
  Card: TCastleRectangleControl;
  VGroup: TCastleVerticalGroup;
  HeaderLbl: TCastleLabel;
  ActualFont: Single;

  procedure AddToggleItem(const BaseName, CapStr: String; const DefChecked: Boolean);
  var
    Chk: TCastleCheckbox;
    Btn: TCastleButton;
  begin
    if UsePillToggleButtons then
    begin
      Btn := TCastleButton.Create(DesignOwner);
      Btn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'ToggleBtn' + BaseName);
      Btn.Caption := CapStr;
      Btn.Toggle := true;
      Btn.Pressed := DefChecked;
      Btn.AutoSize := false;
      Btn.Width := 340;
      Btn.Height := 42;
      Btn.FontSize := ActualFont;
      Btn.CustomBackground := true;
      Btn.CustomColorNormal := Vector4(0.14, 0.19, 0.27, 0.94);
      Btn.CustomColorPressed := Vector4(0.18, 0.56, 0.86, 0.96);
      Btn.CustomColorFocused := Vector4(0.22, 0.30, 0.42, 0.96);
      Btn.CustomTextColorUse := true;
      Btn.CustomTextColor := White;
      VGroup.InsertFront(Btn);
    end else
    begin
      Chk := TCastleCheckbox.Create(DesignOwner);
      Chk.Name := ProposeComponentName(TCastleCheckbox, DesignOwner, 'Checkbox' + BaseName);
      Chk.Caption := CapStr;
      Chk.Checked := DefChecked;
      Chk.FontSize := ActualFont;
      Chk.CheckboxSize := Max(20.0, ActualFont + 4.0);
      Chk.TextColor := Vector4(0.92, 0.95, 0.99, 1.0);
      Chk.CheckboxColor := Vector4(0.32, 0.82, 0.98, 1.0);
      VGroup.InsertFront(Chk);
    end;
  end;

begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI container or open a .castle-user-interface design first.');
    Exit;
  end;

  ActualFont := Max(12.0, FontSizeVal);

  Card := TCastleRectangleControl.Create(DesignOwner);
  Card.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'ToggleSettingsCard');
  Card.Width := 420;
  Card.Height := 310;
  Card.Anchor(hpMiddle, 0.0);
  Card.Anchor(vpMiddle, 0.0);
  Card.Color := Vector4(0.07, 0.10, 0.15, 0.93);
  Card.Border.AllSides := 2;
  Card.BorderColor := Vector4(0.26, 0.68, 0.94, 0.85);
  ParentUI.InsertFront(Card);

  VGroup := TCastleVerticalGroup.Create(DesignOwner);
  VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'ToggleRowsGroup');
  VGroup.Anchor(hpMiddle, 0.0);
  VGroup.Anchor(vpMiddle, 0.0);
  VGroup.Spacing := 14.0;
  VGroup.Padding := 18.0;
  Card.InsertFront(VGroup);

  HeaderLbl := TCastleLabel.Create(DesignOwner);
  HeaderLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'ToggleGroupHeader');
  HeaderLbl.FontSize := ActualFont + 4.0;
  HeaderLbl.Outline := 2;
  HeaderLbl.OutlineColor := Vector4(0.02, 0.04, 0.08, 1.0);
  HeaderLbl.Color := Vector4(0.98, 0.88, 0.45, 1.0);
  VGroup.InsertFront(HeaderLbl);

  case TogglePreset of
    0: // Graphics & Display Toggles
      begin
        HeaderLbl.Caption := 'DISPLAY & GRAPHICS OPTIONS';
        AddToggleItem('Fullscreen', 'Fullscreen Display Mode', true);
        AddToggleItem('VSync', 'Vertical Sync (VSync)', true);
        AddToggleItem('Shadows', 'Dynamic Shadow Volumes', true);
        AddToggleItem('AntiAliasing', 'Anti-Aliasing & Post-FX', false);
      end;
    1: // Gameplay & Camera Toggles
      begin
        HeaderLbl.Caption := 'GAMEPLAY & CAMERA';
        AddToggleItem('InvertY', 'Invert Vertical Mouse Look', false);
        AddToggleItem('ScreenShake', 'Camera Screen Shake Effects', true);
        AddToggleItem('AutoSprint', 'Auto-Sprint Movement', false);
        AddToggleItem('HitMarkers', 'Show Combat Damage Numbers', true);
      end;
    else // 2: Accessibility & Audio Toggles
      begin
        HeaderLbl.Caption := 'ACCESSIBILITY & AUDIO';
        AddToggleItem('Subtitles', 'Dialogue & Cutscene Subtitles', true);
        AddToggleItem('HighContrast', 'High-Contrast HUD Outlines', false);
        AddToggleItem('MuteUnfocused', 'Mute Audio When Window Unfocused', true);
        AddToggleItem(' arachnophobiaSafe', 'Simplified Arachnid/Hazard Visuals', false);
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(Card);
  ModifiedOutsideObjectInspector(
    Format('Generate 2D Toggle Settings Card (%s)', [Card.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickToggleGroupDialog;
var
  Dialog: TForm;
  LblPreset, LblFont: TLabel;
  ComboPreset: TComboBox;
  SpinFont: TFloatSpinEdit;
  CheckPills: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Checkbox (TCastleCheckbox) & Toggle Pill Settings Card Builder';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Toggle Settings Group Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Display & Graphics Options (Fullscreen, VSync, Shadows, Anti-Aliasing)');
    ComboPreset.Items.Add('Gameplay & Camera Toggles (Invert Y, Screen Shake, Auto-Sprint, Hit Markers)');
    ComboPreset.Items.Add('Accessibility & Audio Toggles (Subtitles, High-Contrast HUD, Mute Unfocused)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblFont := TLabel.Create(Dialog);
    LblFont.Caption := 'Toggle Caption Font Size (Pixels):';
    LblFont.Parent := Dialog;

    SpinFont := TFloatSpinEdit.Create(Dialog);
    SpinFont.MinValue := 12.0;
    SpinFont.MaxValue := 64.0;
    SpinFont.Increment := 2.0;
    SpinFont.DecimalPlaces := 0;
    SpinFont.Value := 20.0;
    SpinFont.Parent := Dialog;

    CheckPills := TCheckBox.Create(Dialog);
    CheckPills.Caption := 'Use Toggleable Pill Buttons (TCastleButton.Toggle := true) Instead of TCastleCheckbox';
    CheckPills.Checked := false;
    CheckPills.Parent := Dialog;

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
    BtnOk.Caption := 'Build Toggle Card';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickToggleGroup(
        ComboPreset.ItemIndex,
        CheckPills.Checked,
        SpinFont.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickToggleGroupClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickToggleGroup(0, false, 20.0)
  else
    ShowQuickToggleGroupDialog;
end;

procedure TDesignFrame.ApplyNineSliceSetup(const MarginLeft, MarginRight,
  MarginTop, MarginBottom: Single; const TargetW, TargetH: Single;
  const ImageUrl: String; const SmoothScale: Boolean;
  const SkinPreset: Integer = 0);
var
  SelectedList: TComponentList;
  SelectedCount, I, ConfiguredCount: Integer;
  ParentUI: TCastleUserInterface;
  NewImg: TCastleImageControl;
  ColNormal, ColFocused, ColPressed, ColDisabled, ColText: TCastleColor;

  procedure ConfigureBorderSides(const B: TBorder);
  begin
    if B = nil then Exit;
    B.AllSides := 0;
    B.Left := Max(0.0, MarginLeft);
    B.Right := Max(0.0, MarginRight);
    B.Top := Max(0.0, MarginTop);
    B.Bottom := Max(0.0, MarginBottom);
  end;

  procedure ResolveSkinColors;
  begin
    case SkinPreset of
      1: // Dark Slate Cyber Skin
        begin
          ColNormal   := Vector4(0.14, 0.18, 0.26, 0.95);
          ColFocused  := Vector4(0.20, 0.28, 0.42, 0.98);
          ColPressed  := Vector4(0.10, 0.42, 0.68, 1.00);
          ColDisabled := Vector4(0.12, 0.14, 0.18, 0.55);
          ColText     := Vector4(0.92, 0.96, 1.00, 1.00);
        end;
      2: // Royal Gold RPG Skin
        begin
          ColNormal   := Vector4(0.24, 0.18, 0.10, 0.95);
          ColFocused  := Vector4(0.36, 0.27, 0.14, 0.98);
          ColPressed  := Vector4(0.52, 0.38, 0.16, 1.00);
          ColDisabled := Vector4(0.18, 0.15, 0.12, 0.55);
          ColText     := Vector4(1.00, 0.92, 0.68, 1.00);
        end;
      3: // Emerald Tactical HUD Skin
        begin
          ColNormal   := Vector4(0.08, 0.22, 0.16, 0.94);
          ColFocused  := Vector4(0.12, 0.34, 0.24, 0.98);
          ColPressed  := Vector4(0.16, 0.48, 0.32, 1.00);
          ColDisabled := Vector4(0.08, 0.14, 0.12, 0.55);
          ColText     := Vector4(0.82, 1.00, 0.90, 1.00);
        end;
      4: // Crimson Action Skin
        begin
          ColNormal   := Vector4(0.32, 0.10, 0.12, 0.95);
          ColFocused  := Vector4(0.46, 0.14, 0.16, 0.98);
          ColPressed  := Vector4(0.64, 0.18, 0.20, 1.00);
          ColDisabled := Vector4(0.20, 0.12, 0.12, 0.55);
          ColText     := Vector4(1.00, 0.92, 0.92, 1.00);
        end;
      else
        begin
          ColNormal   := Vector4(0.20, 0.22, 0.26, 0.95);
          ColFocused  := Vector4(0.28, 0.32, 0.38, 0.98);
          ColPressed  := Vector4(0.16, 0.18, 0.22, 1.00);
          ColDisabled := Vector4(0.15, 0.15, 0.15, 0.50);
          ColText     := White;
        end;
    end;
  end;

  procedure ProcessUIForNineSlice(const C: TComponent);
  var
    ImgCtrl: TCastleImageControl;
    BtnCtrl: TCastleButton;
    EditCtrl: TCastleEdit;
    CheckCtrl: TCastleCheckbox;
    RectCtrl: TCastleRectangleControl;
  begin
    if C is TCastleImageControl then
    begin
      ImgCtrl := TCastleImageControl(C);
      if Trim(ImageUrl) <> '' then
        ImgCtrl.Url := Trim(ImageUrl);
      ImgCtrl.Stretch := true;
      ImgCtrl.ProportionalScaling := psNone;
      ImgCtrl.SmoothScaling := SmoothScale;
      if TargetW > 0 then ImgCtrl.Width := TargetW;
      if TargetH > 0 then ImgCtrl.Height := TargetH;
      ConfigureBorderSides(ImgCtrl.ProtectedSides);
      if SkinPreset in [1..4] then
        ImgCtrl.Color := ColNormal
      else if SkinPreset = 5 then
        ImgCtrl.Color := White;
      Inc(ConfiguredCount);
    end else
    if C is TCastleButton then
    begin
      BtnCtrl := TCastleButton(C);
      BtnCtrl.CustomBackground := SkinPreset <> 5;
      if Trim(ImageUrl) <> '' then
        BtnCtrl.CustomBackgroundNormal.Url := Trim(ImageUrl);
      BtnCtrl.CustomBackgroundNormal.SmoothScaling := SmoothScale;
      ConfigureBorderSides(BtnCtrl.CustomBackgroundNormal.ProtectedSides);
      ConfigureBorderSides(BtnCtrl.CustomBackgroundPressed.ProtectedSides);
      ConfigureBorderSides(BtnCtrl.CustomBackgroundFocused.ProtectedSides);
      ConfigureBorderSides(BtnCtrl.CustomBackgroundDisabled.ProtectedSides);
      if SkinPreset in [1..4] then
      begin
        BtnCtrl.CustomColorNormal := ColNormal;
        BtnCtrl.CustomColorFocused := ColFocused;
        BtnCtrl.CustomColorPressed := ColPressed;
        BtnCtrl.CustomColorDisabled := ColDisabled;
        BtnCtrl.CustomTextColorUse := true;
        BtnCtrl.CustomTextColor := ColText;
      end else
      if SkinPreset = 5 then
        BtnCtrl.CustomTextColorUse := false;
      if (TargetW > 0) and (TargetH > 0) then
      begin
        BtnCtrl.AutoSize := false;
        BtnCtrl.Width := TargetW;
        BtnCtrl.Height := TargetH;
      end;
      Inc(ConfiguredCount);
    end else
    if C is TCastleEdit then
    begin
      EditCtrl := TCastleEdit(C);
      if SkinPreset in [1..4] then
      begin
        EditCtrl.BackgroundColor := ColNormal;
        EditCtrl.FocusedColor := ColText;
        EditCtrl.UnfocusedColor := ColText;
      end;
      Inc(ConfiguredCount);
    end else
    if C is TCastleCheckbox then
    begin
      CheckCtrl := TCastleCheckbox(C);
      if SkinPreset in [1..4] then
      begin
        CheckCtrl.TextColor := ColText;
        CheckCtrl.CheckboxColor := ColFocused;
      end;
      Inc(ConfiguredCount);
    end else
    if C is TCastleRectangleControl then
    begin
      RectCtrl := TCastleRectangleControl(C);
      if SkinPreset in [1..4] then
        RectCtrl.Color := ColNormal;
      if TargetW > 0 then RectCtrl.Width := TargetW;
      if TargetH > 0 then RectCtrl.Height := TargetH;
      Inc(ConfiguredCount);
    end;
  end;

begin
  if DesignOwner = nil then Exit;
  ResolveSkinColors;

  ConfiguredCount := 0;
  GetSelected(SelectedList, SelectedCount, false);
  try
    if (SelectedList <> nil) and (SelectedList.Count > 0) then
      for I := 0 to SelectedList.Count - 1 do
        ProcessUIForNineSlice(SelectedList[I]);
  finally
    FreeAndNil(SelectedList);
  end;

  if ConfiguredCount = 0 then
  begin
    if SelectedUserInterface <> nil then
      ParentUI := SelectedUserInterface
    else if FDesignRoot is TCastleUserInterface then
      ParentUI := TCastleUserInterface(FDesignRoot)
    else
    begin
      ErrorBox('Select a TCastleImageControl, TCastleButton, or 2D UI parent first.');
      Exit;
    end;

    NewImg := TCastleImageControl.Create(DesignOwner);
    NewImg.Name := ProposeComponentName(TCastleImageControl, DesignOwner, 'NineSliceFrame');
    NewImg.Anchor(hpMiddle, 0.0);
    NewImg.Anchor(vpMiddle, 0.0);
    ParentUI.InsertFront(NewImg);
    ProcessUIForNineSlice(NewImg);
    SetSelectedComponent(NewImg);
  end;

  UpdateDesign;
  ModifiedOutsideObjectInspector(
    Format('Configure 9-Slice ProtectedSides on %d Control(s)', [ConfiguredCount]),
    ucHigh);
end;

procedure TDesignFrame.ShowNineSliceSetupDialog;
var
  Dialog: TForm;
  LblMargins, LblSize, LblUrl, LblSkin: TLabel;
  MarginPanel, SizePanel, UrlPanel: TPanel;
  SpinL, SpinR, SpinT, SpinB, SpinW, SpinH: TFloatSpinEdit;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  ComboSkinPreset: TComboBox;
  CheckSmooth: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Nine-Slice (ProtectedSides) & Control Theme/Color Skin Configurator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblMargins := TLabel.Create(Dialog);
    LblMargins.Caption := '9-Slice Unstretched Corner/Edge Margins — Left / Right / Top / Bottom (px):';
    LblMargins.Parent := Dialog;

    MarginPanel := TPanel.Create(Dialog);
    MarginPanel.BevelOuter := bvNone;
    MarginPanel.AutoSize := true;
    MarginPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    MarginPanel.ChildSizing.ControlsPerLine := 4;
    MarginPanel.ChildSizing.HorizontalSpacing := 8;
    MarginPanel.Parent := Dialog;

    SpinL := TFloatSpinEdit.Create(Dialog);
    SpinL.MinValue := 0;
    SpinL.MaxValue := 512;
    SpinL.DecimalPlaces := 0;
    SpinL.Value := 16;
    SpinL.Parent := MarginPanel;

    SpinR := TFloatSpinEdit.Create(Dialog);
    SpinR.MinValue := 0;
    SpinR.MaxValue := 512;
    SpinR.DecimalPlaces := 0;
    SpinR.Value := 16;
    SpinR.Parent := MarginPanel;

    SpinT := TFloatSpinEdit.Create(Dialog);
    SpinT.MinValue := 0;
    SpinT.MaxValue := 512;
    SpinT.DecimalPlaces := 0;
    SpinT.Value := 16;
    SpinT.Parent := MarginPanel;

    SpinB := TFloatSpinEdit.Create(Dialog);
    SpinB.MinValue := 0;
    SpinB.MaxValue := 512;
    SpinB.DecimalPlaces := 0;
    SpinB.Value := 16;
    SpinB.Parent := MarginPanel;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Stretched Frame Width & Height (Pixels, 0 = Keep Existing):';
    LblSize.Parent := Dialog;

    SizePanel := TPanel.Create(Dialog);
    SizePanel.BevelOuter := bvNone;
    SizePanel.AutoSize := true;
    SizePanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    SizePanel.ChildSizing.ControlsPerLine := 2;
    SizePanel.ChildSizing.HorizontalSpacing := 10;
    SizePanel.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.MinValue := 0;
    SpinW.MaxValue := 4096;
    SpinW.DecimalPlaces := 0;
    SpinW.Value := 360;
    SpinW.Parent := SizePanel;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.MinValue := 0;
    SpinH.MaxValue := 4096;
    SpinH.DecimalPlaces := 0;
    SpinH.Value := 220;
    SpinH.Parent := SizePanel;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Optional 9-Slice Frame Image URL (Leave Empty to Keep Current):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    if SelectedUserInterface is TCastleImageControl then
      EditUrl.Text := TCastleImageControl(SelectedUserInterface).Url
    else
      EditUrl.Text := '';
    EditUrl.TextHint := 'castle-data:/ui/panel_frame_9slice.png';
    EditUrl.Parent := UrlPanel;

    LblSkin := TLabel.Create(Dialog);
    LblSkin.Caption := 'Control-Level Button & UI Color/Theme Skin Preset:';
    LblSkin.Parent := Dialog;

    ComboSkinPreset := TComboBox.Create(Dialog);
    ComboSkinPreset.Style := csDropDownList;
    ComboSkinPreset.Items.Add('Keep Existing Control Colors (Configure 9-Slice & Background Image Only)');
    ComboSkinPreset.Items.Add('Dark Slate Cyber Skin (CustomColorNormal/Focused/Pressed & TextColor)');
    ComboSkinPreset.Items.Add('Royal Gold RPG Skin (Warm Bronze/Gold States & Parchment Text)');
    ComboSkinPreset.Items.Add('Emerald Tactical HUD Skin (Night-Vision Green States & Mint Text)');
    ComboSkinPreset.Items.Add('Crimson Action Skin (Ruby/Crimson States & Crisp White Text)');
    ComboSkinPreset.Items.Add('Reset to Default Engine Theme (CustomBackground := false)');
    ComboSkinPreset.ItemIndex := 0;
    ComboSkinPreset.Parent := Dialog;

    CheckSmooth := TCheckBox.Create(Dialog);
    CheckSmooth.Caption := 'Smooth Bilinear Filtering (Uncheck for Crisp Pixel-Art 9-Slice Borders)';
    CheckSmooth.Checked := true;
    CheckSmooth.Parent := Dialog;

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
    BtnOk.Caption := 'Apply 9-Slice & Skin';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select 9-Slice Frame Image';
              OpenDlg.Filter := 'Image Files (*.png;*.webp;*.jpg)|*.png;*.webp;*.jpg|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyNineSliceSetup(
              SpinL.Value,
              SpinR.Value,
              SpinT.Value,
              SpinB.Value,
              SpinW.Value,
              SpinH.Value,
              EditUrl.Text,
              CheckSmooth.Checked,
              ComboSkinPreset.ItemIndex);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemNineSliceSetupClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyNineSliceSetup(16.0, 16.0, 16.0, 16.0, 360.0, 220.0, '', true)
  else
    ShowNineSliceSetupDialog;
end;

procedure TDesignFrame.ApplyMultiLightTweaker(const TempPreset: Integer;
  const IntensityMult: Single; const ShadowPolicy: Integer;
  const EntireDesign: Boolean);
var
  TargetCol: TCastleColorRGB;
  AffectedLights: Integer;
  ShadowAssigned: Boolean;

  procedure ProcessLightComponent(const C: TComponent);
  var
    DirL: TCastleDirectionalLight;
    PtL: TCastlePointLight;
    SpotL: TCastleSpotLight;
    PuncL: TCastlePunctualLight;
    I: Integer;
  begin
    if C = nil then Exit;

    if C is TCastleDirectionalLight then
    begin
      DirL := TCastleDirectionalLight(C);
      if TempPreset < 6 then
        DirL.Color := TargetCol;
      DirL.Intensity := Max(0.0, DirL.Intensity * IntensityMult);
      Inc(AffectedLights);
    end else
    if C is TCastlePointLight then
    begin
      PtL := TCastlePointLight(C);
      if TempPreset < 6 then
        PtL.Color := TargetCol;
      PtL.Intensity := Max(0.0, PtL.Intensity * IntensityMult);
      Inc(AffectedLights);
    end else
    if C is TCastleSpotLight then
    begin
      SpotL := TCastleSpotLight(C);
      if TempPreset < 6 then
        SpotL.Color := TargetCol;
      SpotL.Intensity := Max(0.0, SpotL.Intensity * IntensityMult);
      Inc(AffectedLights);
    end;

    if (C is TCastlePunctualLight) and (ShadowPolicy > 0) then
    begin
      PuncL := TCastlePunctualLight(C);
      if ShadowPolicy = 2 then
        PuncL.Shadows := false
      else if ShadowPolicy = 1 then
      begin
        if (not ShadowAssigned) and ((C is TCastleDirectionalLight) or (C is TCastleSpotLight)) then
        begin
          PuncL.Shadows := true;
          ShadowAssigned := true;
        end else
          PuncL.Shadows := false;
      end;
    end;

    if C is TCastleTransform then
      for I := 0 to TCastleTransform(C).Count - 1 do
        ProcessLightComponent(TCastleTransform(C)[I])
    else if C is TCastleViewport then
      ProcessLightComponent(TCastleViewport(C).Items)
    else if C is TCastleUserInterface then
      for I := 0 to TCastleUserInterface(C).ControlsCount - 1 do
        ProcessLightComponent(TCastleUserInterface(C).Controls[I]);
  end;

var
  SelectedList: TComponentList;
  SelectedCount, I: Integer;
begin
  if FDesignRoot = nil then Exit;

  case TempPreset of
    0: TargetCol := Vector3(1.00, 0.58, 0.24); // 1900K Candle / Torch Flame
    1: TargetCol := Vector3(1.00, 0.78, 0.52); // 2700K Warm Incandescent Bulb
    2: TargetCol := Vector3(1.00, 0.88, 0.68); // 3800K Golden Hour Sunset
    3: TargetCol := Vector3(1.00, 0.98, 0.96); // 5500K Noon Daylight White
    4: TargetCol := Vector3(0.84, 0.92, 1.00); // 7500K Overcast Cool Sky
    5: TargetCol := Vector3(0.62, 0.80, 1.00); // 9500K Moonlight / Sci-Fi Cyan
    else TargetCol := Vector3(1.0, 1.0, 1.0);  // 6: Keep Existing Colors
  end;

  AffectedLights := 0;
  ShadowAssigned := false;

  if EntireDesign then
    ProcessLightComponent(FDesignRoot)
  else
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          ProcessLightComponent(SelectedList[I])
      else
        ProcessLightComponent(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  UpdateDesign;
  ModifiedOutsideObjectInspector(
    Format('Tweak %d 3D Light(s) (Kelvin & Intensity x%.2f)', [AffectedLights, IntensityMult]),
    ucHigh);
end;

procedure TDesignFrame.ShowMultiLightTweakerDialog;
var
  Dialog: TForm;
  LblTemp, LblMult, LblShadows: TLabel;
  ComboTemp, ComboShadows: TComboBox;
  SpinMult: TFloatSpinEdit;
  CheckEntire: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if FDesignRoot = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Multi-Light Kelvin Color Temperature, Intensity & Shadow Tweaker';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblTemp := TLabel.Create(Dialog);
    LblTemp.Caption := 'Kelvin Color Temperature Preset:';
    LblTemp.Parent := Dialog;

    ComboTemp := TComboBox.Create(Dialog);
    ComboTemp.Style := csDropDownList;
    ComboTemp.Items.Add('1900K Candle / Dungeon Torch Flame (Deep Warm Amber)');
    ComboTemp.Items.Add('2700K Warm Incandescent Indoor Lamp');
    ComboTemp.Items.Add('3800K Golden Hour Sunset / Sunrise');
    ComboTemp.Items.Add('5500K Noon Daylight Neutral White');
    ComboTemp.Items.Add('7500K Overcast Cool Sky');
    ComboTemp.Items.Add('9500K Moonlight / Sci-Fi Cyber Cyan');
    ComboTemp.Items.Add('Keep Existing Light Colors (Scale Intensity Only)');
    ComboTemp.ItemIndex := 2;
    ComboTemp.Parent := Dialog;

    LblMult := TLabel.Create(Dialog);
    LblMult.Caption := 'Light Intensity Multiplier (1.00 = Unchanged):';
    LblMult.Parent := Dialog;

    SpinMult := TFloatSpinEdit.Create(Dialog);
    SpinMult.MinValue := 0.05;
    SpinMult.MaxValue := 20.0;
    SpinMult.Increment := 0.10;
    SpinMult.DecimalPlaces := 2;
    SpinMult.Value := 1.00;
    SpinMult.Parent := Dialog;

    LblShadows := TLabel.Create(Dialog);
    LblShadows.Caption := 'Shadow Volumes Policy (TCastlePunctualLight.Shadows):';
    LblShadows.Parent := Dialog;

    ComboShadows := TComboBox.Create(Dialog);
    ComboShadows.Style := csDropDownList;
    ComboShadows.Items.Add('Keep Existing Light Shadow Settings');
    ComboShadows.Items.Add('Enable Shadows on First Directional/Spot Light Only (Recommended)');
    ComboShadows.Items.Add('Disable Shadows on All Lights');
    ComboShadows.ItemIndex := 1;
    ComboShadows.Parent := Dialog;

    CheckEntire := TCheckBox.Create(Dialog);
    CheckEntire.Caption := 'Apply Across Entire Design (Unchecked = Selected Subtree Only)';
    CheckEntire.Checked := true;
    CheckEntire.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Light Tweak';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyMultiLightTweaker(
        ComboTemp.ItemIndex,
        SpinMult.Value,
        ComboShadows.ItemIndex,
        CheckEntire.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemMultiLightTweakerClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyMultiLightTweaker(2, 1.0, 1, true)
  else
    ShowMultiLightTweakerDialog;
end;

procedure TDesignFrame.ApplyQuickFontFamily(const RegularUrl, BoldUrl, ItalicUrl,
  BoldItalicUrl: String; const OptimalSize, FontSizeVal: Integer;
  const EnableHtml, ApplySampleHtml, EntireDesign: Boolean);
var
  HostComp: TCastleComponent;
  FamilyComp: TCastleFontFamily;
  RegFont, BoldFont, ItalFont, BoldItalFont: TCastleFont;
  StyledCount, I: Integer;
  SelectedList: TComponentList;
  SelectedCount: Integer;

  function CreateOrConfigureVariantFont(const BaseName, UrlStr: String): TCastleFont;
  begin
    Result := TCastleFont.Create(DesignOwner);
    Result.Name := ProposeComponentName(TCastleFont, DesignOwner, BaseName);
    Result.OptimalSize := Max(8, OptimalSize);
    Result.AntiAliased := true;
    if Trim(UrlStr) <> '' then
    begin
      try
        Result.Url := Trim(UrlStr);
      except
        on E: Exception do
          WritelnWarning('Quick Font Family', 'Could not load font URL "%s": %s', [UrlStr, E.Message]);
      end;
    end;
    HostComp.AddNonVisualComponent(Result);
  end;

  procedure ApplyFamilyToTree(const C: TComponent);
  var
    UIFont: TCastleUserInterfaceFont;
    Lbl: TCastleLabel;
    Btn: TCastleButton;
    ChildIdx: Integer;
  begin
    if C = nil then Exit;

    if C is TCastleUserInterfaceFont then
    begin
      UIFont := TCastleUserInterfaceFont(C);
      UIFont.CustomFont := FamilyComp;
      if FontSizeVal > 0 then
        UIFont.FontSize := FontSizeVal;
      if C is TCastleLabel then
      begin
        Lbl := TCastleLabel(C);
        Lbl.Html := EnableHtml;
        if EnableHtml and ApplySampleHtml and (Pos('<', Lbl.Caption) = 0) and (Trim(Lbl.Caption) <> '') then
          Lbl.Caption := '<b>' + Lbl.Caption + '</b> <font color="#58a6ff"><i>(Rich HTML)</i></font>';
      end else
      if C is TCastleButton then
      begin
        Btn := TCastleButton(C);
        Btn.Html := EnableHtml;
        if EnableHtml and ApplySampleHtml and (Pos('<', Btn.Caption) = 0) and (Trim(Btn.Caption) <> '') then
          Btn.Caption := '<b>' + Btn.Caption + '</b>';
      end;
      Inc(StyledCount);
    end;

    if EntireDesign then
    begin
      if C is TCastleUserInterface then
        for ChildIdx := 0 to TCastleUserInterface(C).ControlsCount - 1 do
          ApplyFamilyToTree(TCastleUserInterface(C).Controls[ChildIdx]);
    end;
  end;

begin
  if (DesignOwner = nil) or (FDesignRoot = nil) then Exit;
  if not (FDesignRoot is TCastleComponent) then Exit;
  HostComp := TCastleComponent(FDesignRoot);

  FamilyComp := nil;
  for I := 0 to HostComp.NonVisualComponentsCount - 1 do
    if HostComp.NonVisualComponents[I] is TCastleFontFamily then
    begin
      FamilyComp := TCastleFontFamily(HostComp.NonVisualComponents[I]);
      Break;
    end;

  if FamilyComp = nil then
  begin
    FamilyComp := TCastleFontFamily.Create(DesignOwner);
    FamilyComp.Name := ProposeComponentName(TCastleFontFamily, DesignOwner, 'UiFontFamily');
    HostComp.AddNonVisualComponent(FamilyComp);
  end;

  if (FamilyComp.Regular = nil) or (Trim(RegularUrl) <> '') then
  begin
    RegFont := CreateOrConfigureVariantFont('FontRegular', RegularUrl);
    FamilyComp.Regular := RegFont;
  end;
  if Trim(BoldUrl) <> '' then
  begin
    BoldFont := CreateOrConfigureVariantFont('FontBold', BoldUrl);
    FamilyComp.Bold := BoldFont;
  end;
  if Trim(ItalicUrl) <> '' then
  begin
    ItalFont := CreateOrConfigureVariantFont('FontItalic', ItalicUrl);
    FamilyComp.Italic := ItalFont;
  end;
  if Trim(BoldItalicUrl) <> '' then
  begin
    BoldItalFont := CreateOrConfigureVariantFont('FontBoldItalic', BoldItalicUrl);
    FamilyComp.BoldItalic := BoldItalFont;
  end;

  StyledCount := 0;
  if EntireDesign then
    ApplyFamilyToTree(FDesignRoot)
  else
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          ApplyFamilyToTree(SelectedList[I])
      else
        ApplyFamilyToTree(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  UpdateDesign;
  SetSelectedComponent(FamilyComp);
  ModifiedOutsideObjectInspector(
    Format('Configure Font Family (%s) & Style %d Control(s)', [FamilyComp.Name, StyledCount]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickFontFamilyDialog;
var
  Dialog: TForm;
  LblReg, LblBold, LblItal, LblBoldItal, LblSizes: TLabel;
  RegPanel, BoldPanel, ItalPanel, BoldItalPanel, SizesPanel: TPanel;
  EditReg, EditBold, EditItal, EditBoldItal: TEdit;
  BtnReg, BtnBold, BtnItal, BtnBoldItal: TButton;
  SpinOptSize, SpinFontSize: TSpinEdit;
  CheckHtml, CheckSampleHtml, CheckEntire: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
  ModalRes: Integer;

  procedure BrowseFontUrl(const TargetEdit: TEdit; const DialogTitle: String);
  begin
    OpenDlg := TCastleOpenDialog.Create(Self);
    try
      OpenDlg.Title := DialogTitle;
      OpenDlg.Filter := 'Font Files (*.ttf;*.otf)|*.ttf;*.otf|All Files (*.*)|*.*';
      OpenDlg.AdviceDataDirectory := true;
      if OpenDlg.Execute then
        TargetEdit.Text := OpenDlg.Url;
    finally
      FreeAndNil(OpenDlg);
    end;
  end;

begin
  if (DesignOwner = nil) or (FDesignRoot = nil) then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Font Family (TCastleFontFamily) & HTML Rich-Text Styler';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 6;
    Dialog.Constraints.MinWidth := 500;

    LblReg := TLabel.Create(Dialog);
    LblReg.Caption := 'Regular Font URL (.ttf / .otf):';
    LblReg.Parent := Dialog;

    RegPanel := TPanel.Create(Dialog);
    RegPanel.BevelOuter := bvNone;
    RegPanel.AutoSize := true;
    RegPanel.Parent := Dialog;

    BtnReg := TButton.Create(Dialog);
    BtnReg.Caption := 'Browse...';
    BtnReg.ModalResult := 101;
    BtnReg.AutoSize := true;
    BtnReg.Align := alRight;
    BtnReg.BorderSpacing.Left := 6;
    BtnReg.Parent := RegPanel;

    EditReg := TEdit.Create(Dialog);
    EditReg.Align := alClient;
    EditReg.TextHint := 'castle-data:/fonts/Inter-Regular.ttf';
    EditReg.Parent := RegPanel;

    LblBold := TLabel.Create(Dialog);
    LblBold.Caption := 'Bold Font URL (for <b>...</b> tags):';
    LblBold.Parent := Dialog;

    BoldPanel := TPanel.Create(Dialog);
    BoldPanel.BevelOuter := bvNone;
    BoldPanel.AutoSize := true;
    BoldPanel.Parent := Dialog;

    BtnBold := TButton.Create(Dialog);
    BtnBold.Caption := 'Browse...';
    BtnBold.ModalResult := 102;
    BtnBold.AutoSize := true;
    BtnBold.Align := alRight;
    BtnBold.BorderSpacing.Left := 6;
    BtnBold.Parent := BoldPanel;

    EditBold := TEdit.Create(Dialog);
    EditBold.Align := alClient;
    EditBold.TextHint := 'castle-data:/fonts/Inter-Bold.ttf';
    EditBold.Parent := BoldPanel;

    LblItal := TLabel.Create(Dialog);
    LblItal.Caption := 'Italic Font URL (for <i>...</i> tags):';
    LblItal.Parent := Dialog;

    ItalPanel := TPanel.Create(Dialog);
    ItalPanel.BevelOuter := bvNone;
    ItalPanel.AutoSize := true;
    ItalPanel.Parent := Dialog;

    BtnItal := TButton.Create(Dialog);
    BtnItal.Caption := 'Browse...';
    BtnItal.ModalResult := 103;
    BtnItal.AutoSize := true;
    BtnItal.Align := alRight;
    BtnItal.BorderSpacing.Left := 6;
    BtnItal.Parent := ItalPanel;

    EditItal := TEdit.Create(Dialog);
    EditItal.Align := alClient;
    EditItal.TextHint := 'castle-data:/fonts/Inter-Italic.ttf';
    EditItal.Parent := ItalPanel;

    LblBoldItal := TLabel.Create(Dialog);
    LblBoldItal.Caption := 'Bold-Italic Font URL (for <b><i>...</i></b> tags):';
    LblBoldItal.Parent := Dialog;

    BoldItalPanel := TPanel.Create(Dialog);
    BoldItalPanel.BevelOuter := bvNone;
    BoldItalPanel.AutoSize := true;
    BoldItalPanel.Parent := Dialog;

    BtnBoldItal := TButton.Create(Dialog);
    BtnBoldItal.Caption := 'Browse...';
    BtnBoldItal.ModalResult := 104;
    BtnBoldItal.AutoSize := true;
    BtnBoldItal.Align := alRight;
    BtnBoldItal.BorderSpacing.Left := 6;
    BtnBoldItal.Parent := BoldItalPanel;

    EditBoldItal := TEdit.Create(Dialog);
    EditBoldItal.Align := alClient;
    EditBoldItal.TextHint := 'castle-data:/fonts/Inter-BoldItalic.ttf';
    EditBoldItal.Parent := BoldItalPanel;

    LblSizes := TLabel.Create(Dialog);
    LblSizes.Caption := 'Optimal Glyph Size (px)  |  Control FontSize Override (0 = Keep):';
    LblSizes.Parent := Dialog;

    SizesPanel := TPanel.Create(Dialog);
    SizesPanel.BevelOuter := bvNone;
    SizesPanel.AutoSize := true;
    SizesPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    SizesPanel.ChildSizing.ControlsPerLine := 2;
    SizesPanel.ChildSizing.HorizontalSpacing := 10;
    SizesPanel.Parent := Dialog;

    SpinOptSize := TSpinEdit.Create(Dialog);
    SpinOptSize.MinValue := 8;
    SpinOptSize.MaxValue := 128;
    SpinOptSize.Value := 28;
    SpinOptSize.Parent := SizesPanel;

    SpinFontSize := TSpinEdit.Create(Dialog);
    SpinFontSize.MinValue := 0;
    SpinFontSize.MaxValue := 128;
    SpinFontSize.Value := 24;
    SpinFontSize.Parent := SizesPanel;

    CheckHtml := TCheckBox.Create(Dialog);
    CheckHtml.Caption := 'Enable HTML Rich-Text Markup (Html := true on TCastleLabel & TCastleButton)';
    CheckHtml.Checked := true;
    CheckHtml.Parent := Dialog;

    CheckSampleHtml := TCheckBox.Create(Dialog);
    CheckSampleHtml.Caption := 'Wrap Plain Label/Button Captions with Sample <b> / <i> / <font color> Tags';
    CheckSampleHtml.Checked := false;
    CheckSampleHtml.Parent := Dialog;

    CheckEntire := TCheckBox.Create(Dialog);
    CheckEntire.Caption := 'Apply Font Family Across Entire Design (Unchecked = Selected Controls Only)';
    CheckEntire.Checked := true;
    CheckEntire.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Font Family';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      ModalRes := Dialog.ShowModal;
      case ModalRes of
        101: BrowseFontUrl(EditReg, 'Select Regular Font (.ttf / .otf)');
        102: BrowseFontUrl(EditBold, 'Select Bold Font (.ttf / .otf)');
        103: BrowseFontUrl(EditItal, 'Select Italic Font (.ttf / .otf)');
        104: BrowseFontUrl(EditBoldItal, 'Select Bold-Italic Font (.ttf / .otf)');
        mrOk:
          begin
            ApplyQuickFontFamily(
              EditReg.Text,
              EditBold.Text,
              EditItal.Text,
              EditBoldItal.Text,
              SpinOptSize.Value,
              SpinFontSize.Value,
              CheckHtml.Checked,
              CheckSampleHtml.Checked,
              CheckEntire.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickFontFamilyClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickFontFamily('', '', '', '', 28, 24, true, true, true)
  else
    ShowQuickFontFamilyDialog;
end;

procedure TDesignFrame.ApplyQuickBitmapFont(const ImageUrl: String;
  const Cols, Rows, ImgMargin: Cardinal; const DispMargin, FontSizeVal: Single;
  const EntireDesign: Boolean);
var
  HostComp: TCastleComponent;
  BmpFont: TCastleBitmapFont;
  StyledCount, I: Integer;
  SelectedList: TComponentList;
  SelectedCount: Integer;

  procedure ApplyBmpFontToTree(const C: TComponent);
  var
    UIFont: TCastleUserInterfaceFont;
    ChildIdx: Integer;
  begin
    if C = nil then Exit;

    if C is TCastleUserInterfaceFont then
    begin
      UIFont := TCastleUserInterfaceFont(C);
      UIFont.CustomFont := BmpFont;
      if FontSizeVal > 0 then
        UIFont.FontSize := FontSizeVal;
      Inc(StyledCount);
    end;

    if EntireDesign and (C is TCastleUserInterface) then
      for ChildIdx := 0 to TCastleUserInterface(C).ControlsCount - 1 do
        ApplyBmpFontToTree(TCastleUserInterface(C).Controls[ChildIdx]);
  end;

begin
  if (DesignOwner = nil) or (FDesignRoot = nil) then Exit;
  if not (FDesignRoot is TCastleComponent) then Exit;
  HostComp := TCastleComponent(FDesignRoot);

  BmpFont := nil;
  for I := 0 to HostComp.NonVisualComponentsCount - 1 do
    if HostComp.NonVisualComponents[I] is TCastleBitmapFont then
    begin
      BmpFont := TCastleBitmapFont(HostComp.NonVisualComponents[I]);
      Break;
    end;

  if BmpFont = nil then
  begin
    BmpFont := TCastleBitmapFont.Create(DesignOwner);
    BmpFont.Name := ProposeComponentName(TCastleBitmapFont, DesignOwner, 'RetroBitmapFont');
    HostComp.AddNonVisualComponent(BmpFont);
  end;

  BmpFont.ImageColumns := Max(1, Cols);
  BmpFont.ImageRows := Max(1, Rows);
  BmpFont.ImageMargin := ImgMargin;
  BmpFont.DisplayMargin := DispMargin;
  if Trim(ImageUrl) <> '' then
  begin
    try
      BmpFont.ImageUrl := Trim(ImageUrl);
    except
      on E: Exception do
        WritelnWarning('Quick Bitmap Font', 'Could not load sprite-sheet font URL "%s": %s', [ImageUrl, E.Message]);
    end;
  end;

  StyledCount := 0;
  if EntireDesign then
    ApplyBmpFontToTree(FDesignRoot)
  else
  begin
    GetSelected(SelectedList, SelectedCount, false);
    try
      if (SelectedList <> nil) and (SelectedList.Count > 0) then
        for I := 0 to SelectedList.Count - 1 do
          ApplyBmpFontToTree(SelectedList[I])
      else
        ApplyBmpFontToTree(FDesignRoot);
    finally
      FreeAndNil(SelectedList);
    end;
  end;

  UpdateDesign;
  SetSelectedComponent(BmpFont);
  ModifiedOutsideObjectInspector(
    Format('Configure Sprite-Sheet Bitmap Font (%s) on %d Control(s)', [BmpFont.Name, StyledCount]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickBitmapFontDialog;
var
  Dialog: TForm;
  LblUrl, LblGrid, LblMargins: TLabel;
  UrlPanel, GridPanel, MarginPanel: TPanel;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  SpinCols, SpinRows, SpinImgMargin: TSpinEdit;
  SpinDispMargin, SpinFontSize: TFloatSpinEdit;
  CheckEntire: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if (DesignOwner = nil) or (FDesignRoot = nil) then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Sprite-Sheet Bitmap Font (TCastleBitmapFont) Configurator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Sprite-Sheet Font Atlas Image URL (ASCII 32..126 Grid):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    EditUrl.TextHint := 'castle-data:/fonts/pixel_ascii_16x6.png';
    EditUrl.Parent := UrlPanel;

    LblGrid := TLabel.Create(Dialog);
    LblGrid.Caption := 'Atlas Grid Columns  |  Rows  |  Tile ImageMargin (px):';
    LblGrid.Parent := Dialog;

    GridPanel := TPanel.Create(Dialog);
    GridPanel.BevelOuter := bvNone;
    GridPanel.AutoSize := true;
    GridPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    GridPanel.ChildSizing.ControlsPerLine := 3;
    GridPanel.ChildSizing.HorizontalSpacing := 10;
    GridPanel.Parent := Dialog;

    SpinCols := TSpinEdit.Create(Dialog);
    SpinCols.MinValue := 1;
    SpinCols.MaxValue := 64;
    SpinCols.Value := 16;
    SpinCols.Parent := GridPanel;

    SpinRows := TSpinEdit.Create(Dialog);
    SpinRows.MinValue := 1;
    SpinRows.MaxValue := 64;
    SpinRows.Value := 6;
    SpinRows.Parent := GridPanel;

    SpinImgMargin := TSpinEdit.Create(Dialog);
    SpinImgMargin.MinValue := 0;
    SpinImgMargin.MaxValue := 32;
    SpinImgMargin.Value := 1;
    SpinImgMargin.Parent := GridPanel;

    LblMargins := TLabel.Create(Dialog);
    LblMargins.Caption := 'Letter DisplayMargin Spacing (px)  |  Control FontSize (0 = Native):';
    LblMargins.Parent := Dialog;

    MarginPanel := TPanel.Create(Dialog);
    MarginPanel.BevelOuter := bvNone;
    MarginPanel.AutoSize := true;
    MarginPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    MarginPanel.ChildSizing.ControlsPerLine := 2;
    MarginPanel.ChildSizing.HorizontalSpacing := 10;
    MarginPanel.Parent := Dialog;

    SpinDispMargin := TFloatSpinEdit.Create(Dialog);
    SpinDispMargin.MinValue := -16.0;
    SpinDispMargin.MaxValue := 32.0;
    SpinDispMargin.Increment := 1.0;
    SpinDispMargin.DecimalPlaces := 1;
    SpinDispMargin.Value := 1.0;
    SpinDispMargin.Parent := MarginPanel;

    SpinFontSize := TFloatSpinEdit.Create(Dialog);
    SpinFontSize.MinValue := 0.0;
    SpinFontSize.MaxValue := 128.0;
    SpinFontSize.Increment := 2.0;
    SpinFontSize.DecimalPlaces := 0;
    SpinFontSize.Value := 0.0;
    SpinFontSize.Parent := MarginPanel;

    CheckEntire := TCheckBox.Create(Dialog);
    CheckEntire.Caption := 'Bind Bitmap Font Across Entire Design (Unchecked = Selected Controls Only)';
    CheckEntire.Checked := true;
    CheckEntire.Parent := Dialog;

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
    BtnOk.Caption := 'Apply Bitmap Font';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Sprite-Sheet Bitmap Font Image';
              OpenDlg.Filter := 'Image Files (*.png;*.webp;*.jpg)|*.png;*.webp;*.jpg|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickBitmapFont(
              EditUrl.Text,
              Cardinal(Max(1, SpinCols.Value)),
              Cardinal(Max(1, SpinRows.Value)),
              Cardinal(Max(0, SpinImgMargin.Value)),
              SpinDispMargin.Value,
              SpinFontSize.Value,
              CheckEntire.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickBitmapFontClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickBitmapFont('', 16, 6, 1, 1.0, 0.0, true)
  else
    ShowQuickBitmapFontDialog;
end;

procedure TDesignFrame.ApplyQuickScrollView(const ScrollPreset, RowCount: Integer;
  const ViewWidth, ViewHeight: Single; const EnableTouchDrag: Boolean);
var
  ParentUI: TCastleUserInterface;
  FrameCard, RowCard: TCastleRectangleControl;
  HeaderLabel, RowTitle, RowMeta: TCastleLabel;
  ScrollV: TCastleScrollView;
  VGroup: TCastleVerticalGroup;
  I, ActualRows: Integer;
  CardTitle: String;
  AccentCol: TCastleColor;
begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI parent control first to build a ScrollView.');
    Exit;
  end;

  case ScrollPreset of
    0:
      begin
        CardTitle := 'ACTIVE QUESTS & OBJECTIVES';
        AccentCol := Vector4(0.35, 0.72, 1.0, 1.0);
      end;
    1:
      begin
        CardTitle := 'GLOBAL HIGH-SCORE LEADERBOARD';
        AccentCol := Vector4(1.0, 0.80, 0.25, 1.0);
      end;
    2:
      begin
        CardTitle := 'CREDITS & STUDIO CONTRIBUTORS';
        AccentCol := Vector4(0.65, 0.85, 0.95, 1.0);
      end;
    else
      begin
        CardTitle := 'MULTIPLAYER SERVER BROWSER';
        AccentCol := Vector4(0.30, 0.90, 0.55, 1.0);
      end;
  end;

  FrameCard := TCastleRectangleControl.Create(DesignOwner);
  FrameCard.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'PanelScrollViewCard');
  FrameCard.Width := Max(240.0, ViewWidth);
  FrameCard.Height := Max(180.0, ViewHeight);
  FrameCard.Anchor(hpMiddle, 0.0);
  FrameCard.Anchor(vpMiddle, 0.0);
  FrameCard.Color := Vector4(0.08, 0.10, 0.14, 0.94);
  FrameCard.Border.AllSides := 2.0;
  FrameCard.BorderColor := Vector4(AccentCol.X, AccentCol.Y, AccentCol.Z, 0.65);
  ParentUI.InsertFront(FrameCard);

  HeaderLabel := TCastleLabel.Create(DesignOwner);
  HeaderLabel.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelScrollHeader');
  HeaderLabel.Caption := CardTitle;
  HeaderLabel.FontSize := 22.0;
  HeaderLabel.Color := AccentCol;
  HeaderLabel.Anchor(hpMiddle, 0.0);
  HeaderLabel.Anchor(vpTop, -14.0);
  FrameCard.InsertFront(HeaderLabel);

  ScrollV := TCastleScrollView.Create(DesignOwner);
  ScrollV.Name := ProposeComponentName(TCastleScrollView, DesignOwner, 'ScrollViewList');
  ScrollV.Width := FrameCard.Width - 28.0;
  ScrollV.Height := FrameCard.Height - 62.0;
  ScrollV.Anchor(hpMiddle, 0.0);
  ScrollV.Anchor(vpBottom, 14.0);
  ScrollV.ScrollBarWidth := 14.0;
  ScrollV.KeyScrollSpeed := 240.0;
  ScrollV.WheelScrollSpeed := 40.0;
  ScrollV.EnableDragging := EnableTouchDrag;
  ScrollV.TintScrollBarInactive := Vector4(0.65, 0.72, 0.82, 0.45);
  FrameCard.InsertFront(ScrollV);

  ScrollV.ScrollArea.AutoSizeToChildren := true;

  VGroup := TCastleVerticalGroup.Create(DesignOwner);
  VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'GroupScrollRows');
  VGroup.Spacing := 8.0;
  VGroup.Padding := 6.0;
  VGroup.Anchor(hpLeft, 0.0);
  VGroup.Anchor(vpTop, 0.0);
  ScrollV.ScrollArea.InsertFront(VGroup);

  ActualRows := Clamped(RowCount, 2, 32);
  for I := 1 to ActualRows do
  begin
    RowCard := TCastleRectangleControl.Create(DesignOwner);
    RowCard.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner,
      Format('ScrollRow%.2d', [I]));
    RowCard.Width := Max(160.0, ScrollV.Width - 28.0);
    RowCard.Height := 52.0;
    if Odd(I) then
      RowCard.Color := Vector4(0.14, 0.17, 0.23, 0.90)
    else
      RowCard.Color := Vector4(0.11, 0.14, 0.19, 0.90);
    RowCard.Border.AllSides := 1.0;
    RowCard.BorderColor := Vector4(0.28, 0.34, 0.44, 0.55);
    VGroup.InsertFront(RowCard);

    RowTitle := TCastleLabel.Create(DesignOwner);
    RowTitle.Name := ProposeComponentName(TCastleLabel, DesignOwner,
      Format('LabelRowTitle%.2d', [I]));
    RowTitle.FontSize := 18.0;
    RowTitle.Color := Vector4(0.95, 0.97, 1.0, 1.0);
    RowTitle.Anchor(hpLeft, 12.0);
    RowTitle.Anchor(vpMiddle, 0.0);

    RowMeta := TCastleLabel.Create(DesignOwner);
    RowMeta.Name := ProposeComponentName(TCastleLabel, DesignOwner,
      Format('LabelRowMeta%.2d', [I]));
    RowMeta.FontSize := 16.0;
    RowMeta.Color := AccentCol;
    RowMeta.Anchor(hpRight, -12.0);
    RowMeta.Anchor(vpMiddle, 0.0);

    case ScrollPreset of
      0:
        begin
          RowTitle.Caption := Format('Quest %.2d: Investigate Sector %d Beacon', [I, I * 3]);
          if I = 1 then
            RowMeta.Caption := '[ACTIVE]'
          else
            RowMeta.Caption := Format('+%d XP', [I * 250]);
        end;
      1:
        begin
          RowTitle.Caption := Format('#%.2d   Commander_%.2d', [I, I]);
          RowMeta.Caption := Format('%d pts', [(ActualRows - I + 1) * 12500]);
        end;
      2:
        begin
          RowTitle.Caption := Format('Department Lead %.2d — Core Architecture & Art', [I]);
          RowMeta.Caption := 'Castle Game Engine';
        end;
      else
        begin
          RowTitle.Caption := Format('EU-Central Dedicated Server #%.2d [Arena]', [I]);
          RowMeta.Caption := Format('%d/32  (%dms)', [Min(32, I * 3), 18 + I * 4]);
        end;
    end;

    RowCard.InsertFront(RowTitle);
    RowCard.InsertFront(RowMeta);
  end;

  UpdateDesign;
  SetSelectedComponent(ScrollV);
  ModifiedOutsideObjectInspector(
    Format('Build 2D ScrollView (%s) with %d Rows', [ScrollV.Name, ActualRows]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickScrollViewDialog;
var
  Dialog: TForm;
  LblPreset, LblRows, LblSize: TLabel;
  ComboPreset: TComboBox;
  SpinRows: TSpinEdit;
  SizePanel: TPanel;
  SpinW, SpinH: TFloatSpinEdit;
  CheckDrag: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Scrollable List & Table View (TCastleScrollView) Builder';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 480;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'ScrollView Content Template Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Quest / Mission Objectives Log (Title + XP Status Rows)');
    ComboPreset.Items.Add('Global High-Score Leaderboard Table (Rank + Player + Score)');
    ComboPreset.Items.Add('Rolling Credits & Contributors List');
    ComboPreset.Items.Add('Multiplayer Server Browser Rows (Server Name + Players/Ping)');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblRows := TLabel.Create(Dialog);
    LblRows.Caption := 'Initial Populated Row Count (Inside ScrollArea VerticalGroup):';
    LblRows.Parent := Dialog;

    SpinRows := TSpinEdit.Create(Dialog);
    SpinRows.MinValue := 2;
    SpinRows.MaxValue := 32;
    SpinRows.Value := 8;
    SpinRows.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'ScrollView Frame Width & Height (Pixels):';
    LblSize.Parent := Dialog;

    SizePanel := TPanel.Create(Dialog);
    SizePanel.BevelOuter := bvNone;
    SizePanel.AutoSize := true;
    SizePanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    SizePanel.ChildSizing.ControlsPerLine := 2;
    SizePanel.ChildSizing.HorizontalSpacing := 10;
    SizePanel.Parent := Dialog;

    SpinW := TFloatSpinEdit.Create(Dialog);
    SpinW.MinValue := 240.0;
    SpinW.MaxValue := 2560.0;
    SpinW.DecimalPlaces := 0;
    SpinW.Value := 620.0;
    SpinW.Parent := SizePanel;

    SpinH := TFloatSpinEdit.Create(Dialog);
    SpinH.MinValue := 180.0;
    SpinH.MaxValue := 1440.0;
    SpinH.DecimalPlaces := 0;
    SpinH.Value := 420.0;
    SpinH.Parent := SizePanel;

    CheckDrag := TCheckBox.Create(Dialog);
    CheckDrag.Caption := 'Enable Touch & Mouse Drag Scrolling (TCastleScrollView.EnableDragging := true)';
    CheckDrag.Checked := true;
    CheckDrag.Parent := Dialog;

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
    BtnOk.Caption := 'Build ScrollView';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickScrollView(
        ComboPreset.ItemIndex,
        SpinRows.Value,
        SpinW.Value,
        SpinH.Value,
        CheckDrag.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickScrollViewClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickScrollView(0, 8, 620.0, 420.0, true)
  else
    ShowQuickScrollViewDialog;
end;

procedure TDesignFrame.ApplyQuickCrosshair(const ShapeIndex, ColorPreset: Integer;
  const ReticleSize: Single);
var
  ParentUI: TCastleUserInterface;
  CrossCtrl: TCastleCrosshair;
  TintCol: TCastleColor;
begin
  if DesignOwner = nil then Exit;

  CrossCtrl := nil;
  if SelectedUserInterface is TCastleCrosshair then
    CrossCtrl := TCastleCrosshair(SelectedUserInterface);

  if CrossCtrl = nil then
  begin
    if CurrentViewport <> nil then
      ParentUI := CurrentViewport
    else if SelectedUserInterface <> nil then
      ParentUI := SelectedUserInterface
    else if FDesignRoot is TCastleUserInterface then
      ParentUI := TCastleUserInterface(FDesignRoot)
    else
    begin
      ErrorBox('Select a TCastleViewport or 2D UI parent first.');
      Exit;
    end;

    CrossCtrl := TCastleCrosshair.Create(DesignOwner);
    CrossCtrl.Name := ProposeComponentName(TCastleCrosshair, DesignOwner, 'CrosshairReticle');
    ParentUI.InsertFront(CrossCtrl);
  end;

  if ShapeIndex = 1 then
    CrossCtrl.Shape := csCrossRect
  else
    CrossCtrl.Shape := csCross;

  CrossCtrl.Width := Max(8.0, ReticleSize);
  CrossCtrl.Height := Max(8.0, ReticleSize);
  CrossCtrl.Anchor(hpMiddle, 0.0);
  CrossCtrl.Anchor(vpMiddle, 0.0);

  case ColorPreset of
    0: TintCol := Vector4(0.25, 0.95, 1.00, 0.90); // Tactical Cyan
    1: TintCol := Vector4(0.30, 1.00, 0.45, 0.90); // Night-Vision Green
    2: TintCol := Vector4(1.00, 0.28, 0.25, 0.92); // Hostile Target Red
    3: TintCol := Vector4(1.00, 0.85, 0.20, 0.90); // Amber Gold
    else TintCol := Vector4(1.00, 1.00, 1.00, 0.85); // Crisp White
  end;
  CrossCtrl.Color := TintCol;

  UpdateDesign;
  SetSelectedComponent(CrossCtrl);
  ModifiedOutsideObjectInspector(
    Format('Configure 2D Crosshair (%s)', [CrossCtrl.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickCrosshairDialog;
var
  Dialog: TForm;
  LblShape, LblColor, LblSize: TLabel;
  ComboShape, ComboColor: TComboBox;
  SpinSize: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Built-In Crosshair (TCastleCrosshair) & Aim Reticle Configurator';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 450;

    LblShape := TLabel.Create(Dialog);
    LblShape.Caption := 'Crosshair Shape (TCastleCrosshairShape):';
    LblShape.Parent := Dialog;

    ComboShape := TComboBox.Create(Dialog);
    ComboShape.Style := csDropDownList;
    ComboShape.Items.Add('Classic Precision Cross (csCross)');
    ComboShape.Items.Add('Framed Box & Cross Reticle (csCrossRect)');
    ComboShape.ItemIndex := 0;
    ComboShape.Parent := Dialog;

    LblColor := TLabel.Create(Dialog);
    LblColor.Caption := 'Reticle Tint Color Preset:';
    LblColor.Parent := Dialog;

    ComboColor := TComboBox.Create(Dialog);
    ComboColor.Style := csDropDownList;
    ComboColor.Items.Add('Tactical Sci-Fi Cyan');
    ComboColor.Items.Add('Night-Vision Emerald Green');
    ComboColor.Items.Add('Hostile Lock-On Crimson Red');
    ComboColor.Items.Add('Industrial Amber Gold');
    ComboColor.Items.Add('Crisp High-Contrast White');
    ComboColor.ItemIndex := 0;
    ComboColor.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Crosshair Reticle Size (Width & Height in Pixels):';
    LblSize.Parent := Dialog;

    SpinSize := TFloatSpinEdit.Create(Dialog);
    SpinSize.MinValue := 8.0;
    SpinSize.MaxValue := 256.0;
    SpinSize.Increment := 4.0;
    SpinSize.DecimalPlaces := 0;
    SpinSize.Value := 32.0;
    SpinSize.Parent := Dialog;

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
    BtnOk.Caption := 'Spawn / Update Crosshair';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickCrosshair(
        ComboShape.ItemIndex,
        ComboColor.ItemIndex,
        SpinSize.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickCrosshairClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickCrosshair(0, 0, 32.0)
  else
    ShowQuickCrosshairDialog;
end;

procedure TDesignFrame.ApplyQuickTerrainCombine(const CombineOp: Integer;
  const TerrainSize, MacroAmp, MacroFreq, DetailAmp, DetailFreq: Single;
  const SubdivCount: Integer; const HeightmapUrl: String;
  const AddStaticCollider: Boolean);
var
  ParentT: TCastleTransform;
  Terrain: TCastleTerrain;
  CombineData: TCastleTerrainCombine;
  MacroNoise, DetailNoise: TCastleTerrainNoise;
  ImgData: TCastleTerrainImage;
  MeshCol: TCastleMeshCollider;
  RBody: TCastleRigidBody;
begin
  if DesignOwner = nil then Exit;

  Terrain := nil;
  if CurrentTransform is TCastleTerrain then
    Terrain := TCastleTerrain(CurrentTransform);

  if Terrain = nil then
  begin
    if (CurrentTransform <> nil) and (CurrentTransform <> FDesignRoot) then
      ParentT := CurrentTransform
    else if CurrentViewport <> nil then
      ParentT := CurrentViewport.Items
    else if FDesignRoot is TCastleTransform then
      ParentT := TCastleTransform(FDesignRoot)
    else
    begin
      ErrorBox('Select a 3D viewport or TCastleTransform parent first.');
      Exit;
    end;

    Terrain := TCastleTerrain.Create(DesignOwner);
    Terrain.Name := ProposeComponentName(TCastleTerrain, DesignOwner, 'CombinedTerrain');
    ParentT.Add(Terrain);
  end;

  Terrain.Size := Vector2(Max(10.0, TerrainSize), Max(10.0, TerrainSize));
  Terrain.Subdivisions := Vector2(Clamped(SubdivCount, 8, 512), Clamped(SubdivCount, 8, 512));

  MacroNoise := TCastleTerrainNoise.Create(DesignOwner);
  MacroNoise.Name := ProposeComponentName(TCastleTerrainNoise, DesignOwner, 'TerrainMacroNoise');
  MacroNoise.Amplitude := Max(0.1, MacroAmp);
  MacroNoise.Frequency := Max(0.001, MacroFreq);
  MacroNoise.Octaves := 4.0;
  MacroNoise.Smoothness := 2.0;
  MacroNoise.Heterogeneous := 0.5;
  Terrain.AddNonVisualComponent(MacroNoise);

  CombineData := TCastleTerrainCombine.Create(DesignOwner);
  CombineData.Name := ProposeComponentName(TCastleTerrainCombine, DesignOwner, 'TerrainCombineData');
  case CombineOp of
    0: CombineData.Operation := opAdd;
    1: CombineData.Operation := opMax;
    2: CombineData.Operation := opMin;
    else CombineData.Operation := opMultiply;
  end;
  CombineData.Data1 := MacroNoise;

  if Trim(HeightmapUrl) <> '' then
  begin
    ImgData := TCastleTerrainImage.Create(DesignOwner);
    ImgData.Name := ProposeComponentName(TCastleTerrainImage, DesignOwner, 'TerrainDetailImage');
    ImgData.MinLevel := 0.0;
    ImgData.MaxLevel := Max(0.1, DetailAmp);
    try
      ImgData.Url := Trim(HeightmapUrl);
    except
      on E: Exception do
        WritelnWarning('Quick Terrain Combine', 'Could not load heightmap URL "%s": %s', [HeightmapUrl, E.Message]);
    end;
    Terrain.AddNonVisualComponent(ImgData);
    CombineData.Data2 := ImgData;
  end else
  begin
    DetailNoise := TCastleTerrainNoise.Create(DesignOwner);
    DetailNoise.Name := ProposeComponentName(TCastleTerrainNoise, DesignOwner, 'TerrainDetailNoise');
    DetailNoise.Amplitude := Max(0.1, DetailAmp);
    DetailNoise.Frequency := Max(0.001, DetailFreq);
    DetailNoise.Octaves := 6.0;
    DetailNoise.Smoothness := 1.4;
    DetailNoise.Seed := 42;
    Terrain.AddNonVisualComponent(DetailNoise);
    CombineData.Data2 := DetailNoise;
  end;

  Terrain.AddNonVisualComponent(CombineData);
  Terrain.Data := CombineData;

  if AddStaticCollider and (Terrain.FindBehavior(TCastleCollider) = nil) then
  begin
    MeshCol := TCastleMeshCollider.Create(DesignOwner);
    MeshCol.Name := ProposeComponentName(TCastleMeshCollider, DesignOwner, 'TerrainCollider');
    MeshCol.Mesh := Terrain;
    Terrain.AddBehavior(MeshCol);

    if Terrain.FindBehavior(TCastleRigidBody) = nil then
    begin
      RBody := TCastleRigidBody.Create(DesignOwner);
      RBody.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, 'TerrainRigidBody');
      RBody.Dynamic := false;
      Terrain.AddBehavior(RBody);
    end;
  end;

  UpdateDesign;
  SetSelectedComponent(Terrain);
  ModifiedOutsideObjectInspector(
    Format('Configure Combined Multi-Source Terrain (%s)', [Terrain.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickTerrainCombineDialog;
var
  Dialog: TForm;
  LblOp, LblSize, LblMacro, LblDetail, LblUrl: TLabel;
  ComboOp: TComboBox;
  SizePanel, MacroPanel, DetailPanel, UrlPanel: TPanel;
  SpinSize, SpinMacroAmp, SpinMacroFreq, SpinDetailAmp, SpinDetailFreq: TFloatSpinEdit;
  SpinSubdiv: TSpinEdit;
  EditUrl: TEdit;
  BtnBrowse: TButton;
  CheckCollider: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  OpenDlg: TCastleOpenDialog;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Combined Multi-Source Terrain (TCastleTerrainCombine) Rig';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 490;

    LblOp := TLabel.Create(Dialog);
    LblOp.Caption := 'Terrain Combine Operation (TCastleTerrainCombineOperation):';
    LblOp.Parent := Dialog;

    ComboOp := TComboBox.Create(Dialog);
    ComboOp.Style := csDropDownList;
    ComboOp.Items.Add('Additive Superposition — Data1 + Data2 (opAdd)');
    ComboOp.Items.Add('Maximum Peak Envelope — Max(Data1, Data2) (opMax)');
    ComboOp.Items.Add('Minimum Canyon Carve — Min(Data1, Data2) (opMin)');
    ComboOp.Items.Add('Multiplicative Masking — Data1 * Data2 (opMultiply)');
    ComboOp.ItemIndex := 0;
    ComboOp.Parent := Dialog;

    LblSize := TLabel.Create(Dialog);
    LblSize.Caption := 'Terrain Size (XZ Meters)  |  Grid Subdivisions:';
    LblSize.Parent := Dialog;

    SizePanel := TPanel.Create(Dialog);
    SizePanel.BevelOuter := bvNone;
    SizePanel.AutoSize := true;
    SizePanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    SizePanel.ChildSizing.ControlsPerLine := 2;
    SizePanel.ChildSizing.HorizontalSpacing := 10;
    SizePanel.Parent := Dialog;

    SpinSize := TFloatSpinEdit.Create(Dialog);
    SpinSize.MinValue := 10.0;
    SpinSize.MaxValue := 4096.0;
    SpinSize.DecimalPlaces := 0;
    SpinSize.Value := 160.0;
    SpinSize.Parent := SizePanel;

    SpinSubdiv := TSpinEdit.Create(Dialog);
    SpinSubdiv.MinValue := 16;
    SpinSubdiv.MaxValue := 512;
    SpinSubdiv.Value := 96;
    SpinSubdiv.Parent := SizePanel;

    LblMacro := TLabel.Create(Dialog);
    LblMacro.Caption := 'Primary Macro Noise (Data1) — Amplitude (m)  |  Frequency:';
    LblMacro.Parent := Dialog;

    MacroPanel := TPanel.Create(Dialog);
    MacroPanel.BevelOuter := bvNone;
    MacroPanel.AutoSize := true;
    MacroPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    MacroPanel.ChildSizing.ControlsPerLine := 2;
    MacroPanel.ChildSizing.HorizontalSpacing := 10;
    MacroPanel.Parent := Dialog;

    SpinMacroAmp := TFloatSpinEdit.Create(Dialog);
    SpinMacroAmp.MinValue := 0.5;
    SpinMacroAmp.MaxValue := 500.0;
    SpinMacroAmp.DecimalPlaces := 1;
    SpinMacroAmp.Value := 24.0;
    SpinMacroAmp.Parent := MacroPanel;

    SpinMacroFreq := TFloatSpinEdit.Create(Dialog);
    SpinMacroFreq.MinValue := 0.001;
    SpinMacroFreq.MaxValue := 2.0;
    SpinMacroFreq.Increment := 0.005;
    SpinMacroFreq.DecimalPlaces := 3;
    SpinMacroFreq.Value := 0.018;
    SpinMacroFreq.Parent := MacroPanel;

    LblDetail := TLabel.Create(Dialog);
    LblDetail.Caption := 'Secondary Detail Source (Data2) — Amplitude (m)  |  Noise Frequency:';
    LblDetail.Parent := Dialog;

    DetailPanel := TPanel.Create(Dialog);
    DetailPanel.BevelOuter := bvNone;
    DetailPanel.AutoSize := true;
    DetailPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    DetailPanel.ChildSizing.ControlsPerLine := 2;
    DetailPanel.ChildSizing.HorizontalSpacing := 10;
    DetailPanel.Parent := Dialog;

    SpinDetailAmp := TFloatSpinEdit.Create(Dialog);
    SpinDetailAmp.MinValue := 0.2;
    SpinDetailAmp.MaxValue := 200.0;
    SpinDetailAmp.DecimalPlaces := 1;
    SpinDetailAmp.Value := 4.5;
    SpinDetailAmp.Parent := DetailPanel;

    SpinDetailFreq := TFloatSpinEdit.Create(Dialog);
    SpinDetailFreq.MinValue := 0.005;
    SpinDetailFreq.MaxValue := 5.0;
    SpinDetailFreq.Increment := 0.01;
    SpinDetailFreq.DecimalPlaces := 3;
    SpinDetailFreq.Value := 0.085;
    SpinDetailFreq.Parent := DetailPanel;

    LblUrl := TLabel.Create(Dialog);
    LblUrl.Caption := 'Optional Data2 Heightmap Image URL (Leave Empty for Procedural Detail Noise):';
    LblUrl.Parent := Dialog;

    UrlPanel := TPanel.Create(Dialog);
    UrlPanel.BevelOuter := bvNone;
    UrlPanel.AutoSize := true;
    UrlPanel.Parent := Dialog;

    BtnBrowse := TButton.Create(Dialog);
    BtnBrowse.Caption := 'Browse...';
    BtnBrowse.ModalResult := mrRetry;
    BtnBrowse.AutoSize := true;
    BtnBrowse.Align := alRight;
    BtnBrowse.BorderSpacing.Left := 6;
    BtnBrowse.Parent := UrlPanel;

    EditUrl := TEdit.Create(Dialog);
    EditUrl.Align := alClient;
    EditUrl.TextHint := 'castle-data:/terrains/canyon_heightmap.png';
    EditUrl.Parent := UrlPanel;

    CheckCollider := TCheckBox.Create(Dialog);
    CheckCollider.Caption := 'Attach Static Physics Mesh Collider (TCastleMeshCollider + TCastleRigidBody)';
    CheckCollider.Checked := true;
    CheckCollider.Parent := Dialog;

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
    BtnOk.Caption := 'Generate Combined Terrain';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    while true do
    begin
      case Dialog.ShowModal of
        mrRetry:
          begin
            OpenDlg := TCastleOpenDialog.Create(Self);
            try
              OpenDlg.Title := 'Select Terrain Heightmap Image';
              OpenDlg.Filter := 'Image Files (*.png;*.jpg;*.webp)|*.png;*.jpg;*.webp|All Files (*.*)|*.*';
              OpenDlg.AdviceDataDirectory := true;
              if OpenDlg.Execute then
                EditUrl.Text := OpenDlg.Url;
            finally
              FreeAndNil(OpenDlg);
            end;
          end;
        mrOk:
          begin
            ApplyQuickTerrainCombine(
              ComboOp.ItemIndex,
              SpinSize.Value,
              SpinMacroAmp.Value,
              SpinMacroFreq.Value,
              SpinDetailAmp.Value,
              SpinDetailFreq.Value,
              SpinSubdiv.Value,
              EditUrl.Text,
              CheckCollider.Checked);
            Break;
          end;
        else
          Break;
      end;
    end;
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickTerrainCombineClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickTerrainCombine(0, 160.0, 24.0, 0.018, 4.5, 0.085, 96, '', true)
  else
    ShowQuickTerrainCombineDialog;
end;

procedure TDesignFrame.ApplyQuickThirdPersonRig(const AimMode: Integer;
  const CamDist, CamHeight, MoveSpd, RunSpd, JumpSpd: Single;
  const FixBlockedCam, AddPhysicsCapsule: Boolean);
var
  V: TCastleViewport;
  Nav: TCastleThirdPersonNavigation;
  AvatarRoot: TCastleTransform;
  AvatarScene: TCastleScene;
  CapCol: TCastleCapsuleCollider;
  RBody: TCastleRigidBody;
  I: Integer;
begin
  if DesignOwner = nil then Exit;
  V := CurrentViewport;
  if V = nil then
  begin
    ErrorBox('Select a 3D TCastleViewport first to configure Third-Person Navigation.');
    Exit;
  end;

  AvatarRoot := nil;
  AvatarScene := nil;

  if (CurrentTransform <> nil) and (CurrentTransform <> V.Items) then
  begin
    AvatarRoot := CurrentTransform;
    if AvatarRoot is TCastleScene then
      AvatarScene := TCastleScene(AvatarRoot)
    else
    begin
      for I := 0 to AvatarRoot.Count - 1 do
        if AvatarRoot[I] is TCastleScene then
        begin
          AvatarScene := TCastleScene(AvatarRoot[I]);
          Break;
        end;
    end;
  end;

  if AvatarRoot = nil then
  begin
    AvatarRoot := TCastleTransform.Create(DesignOwner);
    AvatarRoot.Name := ProposeComponentName(TCastleTransform, DesignOwner, 'PlayerAvatar');
    V.Items.Add(AvatarRoot);

    AvatarScene := TCastleScene.Create(DesignOwner);
    AvatarScene.Name := ProposeComponentName(TCastleScene, DesignOwner, 'SceneAvatarMesh');
    AvatarRoot.Add(AvatarScene);
  end;

  if AddPhysicsCapsule then
  begin
    if AvatarRoot.FindBehavior(TCastleCollider) = nil then
    begin
      CapCol := TCastleCapsuleCollider.Create(DesignOwner);
      CapCol.Name := ProposeComponentName(TCastleCapsuleCollider, DesignOwner, 'AvatarCapsuleCollider');
      CapCol.Radius := 0.45;
      CapCol.Height := 1.0;
      AvatarRoot.AddBehavior(CapCol);
    end;
    if AvatarRoot.FindBehavior(TCastleRigidBody) = nil then
    begin
      RBody := TCastleRigidBody.Create(DesignOwner);
      RBody.Name := ProposeComponentName(TCastleRigidBody, DesignOwner, 'AvatarRigidBody');
      RBody.Dynamic := true;
      RBody.LockRotation := [0, 2];
      AvatarRoot.AddBehavior(RBody);
    end;
  end else
  begin
    AvatarRoot.MiddleHeight := 0.9;
    AvatarRoot.CollisionSphereRadius := 0.5;
    AvatarRoot.GrowSpeed := 10.0;
    AvatarRoot.FallSpeed := 10.0;
  end;

  Nav := nil;
  for I := 0 to V.ControlsCount - 1 do
    if V.Controls[I] is TCastleThirdPersonNavigation then
    begin
      Nav := TCastleThirdPersonNavigation(V.Controls[I]);
      Break;
    end;

  if Nav = nil then
  begin
    Nav := TCastleThirdPersonNavigation.Create(DesignOwner);
    Nav.Name := ProposeComponentName(TCastleThirdPersonNavigation, DesignOwner, 'ThirdPersonNavigation');
    V.InsertFront(Nav);
  end;

  Nav.AvatarHierarchy := AvatarRoot;
  if AvatarScene <> nil then
    Nav.Avatar := AvatarScene;
  Nav.DistanceToAvatarTarget := Max(0.5, CamDist);
  Nav.InitialHeightAboveTarget := CamHeight;
  Nav.MoveSpeed := Max(0.1, MoveSpd);
  Nav.RunSpeed := Max(0.1, RunSpd);
  Nav.CrouchSpeed := Max(0.1, MoveSpd * 0.5);
  Nav.JumpSpeed := Max(0.0, JumpSpd);
  Nav.ImmediatelyFixBlockedCamera := FixBlockedCam;
  case AimMode of
    0: Nav.AimAvatar := aaNone;
    1: Nav.AimAvatar := aaHorizontal;
    else Nav.AimAvatar := aaFlying;
  end;
  Nav.Init;

  UpdateDesign;
  SetSelectedComponent(Nav);
  ModifiedOutsideObjectInspector(
    Format('Configure 3D Third-Person Rig (%s -> %s)', [Nav.Name, AvatarRoot.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickThirdPersonRigDialog;
var
  Dialog: TForm;
  LblAim, LblCam, LblSpeeds: TLabel;
  ComboAim: TComboBox;
  CamPanel, SpeedsPanel: TPanel;
  SpinDist, SpinHeight, SpinMove, SpinRun, SpinJump: TFloatSpinEdit;
  CheckFixCam, CheckPhysics: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 3D Third-Person Character & Follow-Camera Rig (TCastleThirdPersonNavigation)';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 490;

    LblAim := TLabel.Create(Dialog);
    LblAim.Caption := 'Avatar Aim & Camera Orbit Mode (TAimAvatar):';
    LblAim.Parent := Dialog;

    ComboAim := TComboBox.Create(Dialog);
    ComboAim.Style := csDropDownList;
    ComboAim.Items.Add('Free Orbit Around Avatar (aaNone — Adventure / Exploration)');
    ComboAim.Items.Add('Horizontal Aim Follows Camera Look (aaHorizontal — Action RPG / Shooter)');
    ComboAim.Items.Add('Full 3D Pitch & Yaw Aim (aaFlying — Jetpack / Space / Swim)');
    ComboAim.ItemIndex := 1;
    ComboAim.Parent := Dialog;

    LblCam := TLabel.Create(Dialog);
    LblCam.Caption := 'DistanceToAvatarTarget (m)  |  InitialHeightAboveTarget (m):';
    LblCam.Parent := Dialog;

    CamPanel := TPanel.Create(Dialog);
    CamPanel.BevelOuter := bvNone;
    CamPanel.AutoSize := true;
    CamPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    CamPanel.ChildSizing.ControlsPerLine := 2;
    CamPanel.ChildSizing.HorizontalSpacing := 10;
    CamPanel.Parent := Dialog;

    SpinDist := TFloatSpinEdit.Create(Dialog);
    SpinDist.MinValue := 0.5;
    SpinDist.MaxValue := 50.0;
    SpinDist.Increment := 0.5;
    SpinDist.DecimalPlaces := 2;
    SpinDist.Value := 4.5;
    SpinDist.Parent := CamPanel;

    SpinHeight := TFloatSpinEdit.Create(Dialog);
    SpinHeight.MinValue := -5.0;
    SpinHeight.MaxValue := 20.0;
    SpinHeight.Increment := 0.25;
    SpinHeight.DecimalPlaces := 2;
    SpinHeight.Value := 1.2;
    SpinHeight.Parent := CamPanel;

    LblSpeeds := TLabel.Create(Dialog);
    LblSpeeds.Caption := 'MoveSpeed (m/s)  |  RunSpeed (m/s)  |  JumpSpeed (m/s):';
    LblSpeeds.Parent := Dialog;

    SpeedsPanel := TPanel.Create(Dialog);
    SpeedsPanel.BevelOuter := bvNone;
    SpeedsPanel.AutoSize := true;
    SpeedsPanel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    SpeedsPanel.ChildSizing.ControlsPerLine := 3;
    SpeedsPanel.ChildSizing.HorizontalSpacing := 10;
    SpeedsPanel.Parent := Dialog;

    SpinMove := TFloatSpinEdit.Create(Dialog);
    SpinMove.MinValue := 0.5;
    SpinMove.MaxValue := 100.0;
    SpinMove.DecimalPlaces := 1;
    SpinMove.Value := 4.0;
    SpinMove.Parent := SpeedsPanel;

    SpinRun := TFloatSpinEdit.Create(Dialog);
    SpinRun.MinValue := 0.5;
    SpinRun.MaxValue := 150.0;
    SpinRun.DecimalPlaces := 1;
    SpinRun.Value := 8.0;
    SpinRun.Parent := SpeedsPanel;

    SpinJump := TFloatSpinEdit.Create(Dialog);
    SpinJump.MinValue := 0.0;
    SpinJump.MaxValue := 50.0;
    SpinJump.DecimalPlaces := 1;
    SpinJump.Value := 6.0;
    SpinJump.Parent := SpeedsPanel;

    CheckFixCam := TCheckBox.Create(Dialog);
    CheckFixCam.Caption := 'Immediately Fix Wall-Blocked Camera (ImmediatelyFixBlockedCamera := true)';
    CheckFixCam.Checked := true;
    CheckFixCam.Parent := Dialog;

    CheckPhysics := TCheckBox.Create(Dialog);
    CheckPhysics.Caption := 'Attach Upright Dynamic Physics Capsule (TCastleCapsuleCollider + TCastleRigidBody)';
    CheckPhysics.Checked := true;
    CheckPhysics.Parent := Dialog;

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
    BtnOk.Caption := 'Configure 3rd-Person Rig';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickThirdPersonRig(
        ComboAim.ItemIndex,
        SpinDist.Value,
        SpinHeight.Value,
        SpinMove.Value,
        SpinRun.Value,
        SpinJump.Value,
        CheckFixCam.Checked,
        CheckPhysics.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickThirdPersonRigClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickThirdPersonRig(1, 4.5, 1.2, 4.0, 8.0, 6.0, true, true)
  else
    ShowQuickThirdPersonRigDialog;
end;

procedure TDesignFrame.ApplyQuickVirtualKeyboard(const KeyboardPreset: Integer;
  const KeyFontSize: Single);
var
  ParentUI: TCastleUserInterface;
  Card: TCastleRectangleControl;
  EditBox: TCastleEdit;
  VGroup: TCastleVerticalGroup;

  procedure AddKeyRow(const Keys: array of String; const KeyW, KeyH: Single);
  var
    HGroup: TCastleHorizontalGroup;
    Btn: TCastleButton;
    Idx: Integer;
  begin
    HGroup := TCastleHorizontalGroup.Create(DesignOwner);
    HGroup.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'RowKeys');
    HGroup.Spacing := 6.0;
    HGroup.Alignment := vpMiddle;
    VGroup.InsertFront(HGroup);

    for Idx := Low(Keys) to High(Keys) do
    begin
      Btn := TCastleButton.Create(DesignOwner);
      Btn.Name := ProposeComponentName(TCastleButton, DesignOwner, 'BtnKey');
      Btn.Caption := Keys[Idx];
      Btn.AutoSize := false;
      if Length(Keys[Idx]) > 1 then
        Btn.Width := KeyW * 1.85
      else
        Btn.Width := KeyW;
      Btn.Height := KeyH;
      Btn.FontSize := KeyFontSize;
      Btn.CustomBackground := true;
      Btn.CustomBackgroundNormal.Color := Vector4(0.16, 0.20, 0.28, 0.96);
      Btn.CustomBackgroundFocused.Color := Vector4(0.24, 0.44, 0.72, 0.98);
      Btn.CustomBackgroundPressed.Color := Vector4(0.32, 0.62, 0.95, 1.0);
      Btn.CustomTextColorUse := true;
      Btn.CustomTextColor := Vector4(0.95, 0.98, 1.0, 1.0);
      HGroup.InsertFront(Btn);
    end;
  end;

begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI parent first.');
    Exit;
  end;

  Card := TCastleRectangleControl.Create(DesignOwner);
  Card.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'PanelVirtualKeyboard');
  Card.Anchor(hpMiddle, 0.0);
  Card.Anchor(vpBottom, 24.0);
  Card.Color := Vector4(0.08, 0.10, 0.14, 0.95);
  Card.Border.AllSides := 2.0;
  Card.BorderColor := Vector4(0.32, 0.58, 0.90, 0.75);
  ParentUI.InsertFront(Card);

  EditBox := TCastleEdit.Create(DesignOwner);
  EditBox.Name := ProposeComponentName(TCastleEdit, DesignOwner, 'EditVirtualKeyboardInput');
  EditBox.Anchor(hpMiddle, 0.0);
  EditBox.Anchor(vpTop, -14.0);
  EditBox.Height := 42.0;
  EditBox.FontSize := KeyFontSize;
  Card.InsertFront(EditBox);

  VGroup := TCastleVerticalGroup.Create(DesignOwner);
  VGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'GroupKeyboardRows');
  VGroup.Spacing := 6.0;
  VGroup.Alignment := hpMiddle;
  VGroup.Anchor(hpMiddle, 0.0);
  VGroup.Anchor(vpBottom, 14.0);
  Card.InsertFront(VGroup);

  case KeyboardPreset of
    0: // Full QWERTY Alphanumeric
      begin
        Card.Width := 680.0;
        Card.Height := 320.0;
        EditBox.Width := 636.0;
        EditBox.Placeholder := 'Enter player name or chat message...';
        AddKeyRow(['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'], 54.0, 44.0);
        AddKeyRow(['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'], 54.0, 44.0);
        AddKeyRow(['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'], 54.0, 44.0);
        AddKeyRow(['BACK', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'OK'], 50.0, 44.0);
      end;
    1: // 4x3 Numeric PIN / Security Keypad
      begin
        Card.Width := 300.0;
        Card.Height := 340.0;
        EditBox.Width := 256.0;
        EditBox.Placeholder := 'PIN CODE';
        EditBox.PasswordChar := '*';
        AddKeyRow(['1', '2', '3'], 76.0, 54.0);
        AddKeyRow(['4', '5', '6'], 76.0, 54.0);
        AddKeyRow(['7', '8', '9'], 76.0, 54.0);
        AddKeyRow(['CLR', '0', 'OK'], 60.0, 54.0);
      end;
    else // Arcade 3-Letter High-Score Initials
      begin
        Card.Width := 540.0;
        Card.Height := 290.0;
        EditBox.Width := 496.0;
        EditBox.MaxLength := 3;
        EditBox.Text := 'AAA';
        AddKeyRow(['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'], 48.0, 44.0);
        AddKeyRow(['J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R'], 48.0, 44.0);
        AddKeyRow(['S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', 'END'], 46.0, 44.0);
      end;
  end;

  UpdateDesign;
  SetSelectedComponent(Card);
  ModifiedOutsideObjectInspector(
    Format('Build 2D Virtual On-Screen Keyboard (%s)', [Card.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickVirtualKeyboardDialog;
var
  Dialog: TForm;
  LblPreset, LblFont: TLabel;
  ComboPreset: TComboBox;
  SpinFont: TFloatSpinEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Virtual On-Screen Keyboard & Gamepad Key-Grid Builder';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 470;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Virtual Keyboard / Keypad Layout Preset:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Full QWERTY Alphanumeric Virtual Keyboard (Console / Steam Deck / VR)');
    ComboPreset.Items.Add('4x3 Numeric Security PIN & Door Code Keypad');
    ComboPreset.Items.Add('Arcade 3-Letter High-Score Initials Entry Grid');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblFont := TLabel.Create(Dialog);
    LblFont.Caption := 'Key Button Caption Font Size (Pixels):';
    LblFont.Parent := Dialog;

    SpinFont := TFloatSpinEdit.Create(Dialog);
    SpinFont.MinValue := 12.0;
    SpinFont.MaxValue := 48.0;
    SpinFont.Increment := 2.0;
    SpinFont.DecimalPlaces := 0;
    SpinFont.Value := 20.0;
    SpinFont.Parent := Dialog;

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
    BtnOk.Caption := 'Build Virtual Keyboard';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickVirtualKeyboard(ComboPreset.ItemIndex, SpinFont.Value);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickVirtualKeyboardClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickVirtualKeyboard(0, 20.0)
  else
    ShowQuickVirtualKeyboardDialog;
end;

procedure TDesignFrame.ApplyQuickColorCustomizer(const SwatchPreset: Integer;
  const DefaultTitle: String);
var
  ParentUI: TCastleUserInterface;
  Card, PreviewSwatch: TCastleRectangleControl;
  HeaderLbl: TCastleLabel;
  SwatchRow: TCastleHorizontalGroup;
  SlidersGroup: TCastleVerticalGroup;
  SwatchBtn: TCastleButton;
  I: Integer;
  SwatchColors: array [0..5] of TCastleColor;

  procedure AddChannelSlider(const ChannelName: String; const InitialVal: Single);
  var
    Row: TCastleHorizontalGroup;
    Lbl: TCastleLabel;
    Sld: TCastleFloatSlider;
  begin
    Row := TCastleHorizontalGroup.Create(DesignOwner);
    Row.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'RowChannel' + ChannelName);
    Row.Spacing := 10.0;
    Row.Alignment := vpMiddle;
    SlidersGroup.InsertFront(Row);

    Lbl := TCastleLabel.Create(DesignOwner);
    Lbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelChannel' + ChannelName);
    Lbl.Caption := ChannelName;
    Lbl.FontSize := 18.0;
    Lbl.Color := Vector4(0.90, 0.94, 1.0, 1.0);
    Row.InsertFront(Lbl);

    Sld := TCastleFloatSlider.Create(DesignOwner);
    Sld.Name := ProposeComponentName(TCastleFloatSlider, DesignOwner, 'SliderChannel' + ChannelName);
    Sld.Min := 0.0;
    Sld.Max := 1.0;
    Sld.Value := InitialVal;
    Sld.Width := 240.0;
    Sld.Height := 26.0;
    Row.InsertFront(Sld);
  end;

begin
  if DesignOwner = nil then Exit;

  if SelectedUserInterface <> nil then
    ParentUI := SelectedUserInterface
  else if FDesignRoot is TCastleUserInterface then
    ParentUI := TCastleUserInterface(FDesignRoot)
  else
  begin
    ErrorBox('Select a 2D UI parent first.');
    Exit;
  end;

  case SwatchPreset of
    0: // Sci-Fi Armor & Neon Swatches
      begin
        SwatchColors[0] := Vector4(0.18, 0.85, 1.00, 1.0);
        SwatchColors[1] := Vector4(1.00, 0.22, 0.55, 1.0);
        SwatchColors[2] := Vector4(0.30, 0.95, 0.45, 1.0);
        SwatchColors[3] := Vector4(1.00, 0.72, 0.15, 1.0);
        SwatchColors[4] := Vector4(0.62, 0.35, 1.00, 1.0);
        SwatchColors[5] := Vector4(0.88, 0.92, 0.98, 1.0);
      end;
    1: // Fantasy Heraldry & Cloth Dye Swatches
      begin
        SwatchColors[0] := Vector4(0.75, 0.16, 0.16, 1.0);
        SwatchColors[1] := Vector4(0.18, 0.38, 0.78, 1.0);
        SwatchColors[2] := Vector4(0.16, 0.58, 0.28, 1.0);
        SwatchColors[3] := Vector4(0.88, 0.72, 0.22, 1.0);
        SwatchColors[4] := Vector4(0.45, 0.24, 0.62, 1.0);
        SwatchColors[5] := Vector4(0.24, 0.22, 0.20, 1.0);
      end;
    else // Racing Vehicle Paint & Metallic Swatches
      begin
        SwatchColors[0] := Vector4(0.92, 0.12, 0.15, 1.0);
        SwatchColors[1] := Vector4(1.00, 0.82, 0.08, 1.0);
        SwatchColors[2] := Vector4(0.10, 0.52, 0.95, 1.0);
        SwatchColors[3] := Vector4(0.98, 0.45, 0.08, 1.0);
        SwatchColors[4] := Vector4(0.78, 0.82, 0.86, 1.0);
        SwatchColors[5] := Vector4(0.12, 0.14, 0.16, 1.0);
      end;
  end;

  Card := TCastleRectangleControl.Create(DesignOwner);
  Card.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'PanelColorCustomizer');
  Card.Width := 440.0;
  Card.Height := 340.0;
  Card.Anchor(hpMiddle, 0.0);
  Card.Anchor(vpMiddle, 0.0);
  Card.Color := Vector4(0.08, 0.10, 0.14, 0.95);
  Card.Border.AllSides := 2.0;
  Card.BorderColor := SwatchColors[0];
  ParentUI.InsertFront(Card);

  HeaderLbl := TCastleLabel.Create(DesignOwner);
  HeaderLbl.Name := ProposeComponentName(TCastleLabel, DesignOwner, 'LabelColorCustomizerTitle');
  if Trim(DefaultTitle) <> '' then
    HeaderLbl.Caption := Trim(DefaultTitle)
  else
    HeaderLbl.Caption := 'ARMOR & LIVERY COLOR CUSTOMIZER';
  HeaderLbl.FontSize := 20.0;
  HeaderLbl.Color := SwatchColors[0];
  HeaderLbl.Anchor(hpMiddle, 0.0);
  HeaderLbl.Anchor(vpTop, -14.0);
  Card.InsertFront(HeaderLbl);

  PreviewSwatch := TCastleRectangleControl.Create(DesignOwner);
  PreviewSwatch.Name := ProposeComponentName(TCastleRectangleControl, DesignOwner, 'RectColorPreview');
  PreviewSwatch.Width := 92.0;
  PreviewSwatch.Height := 136.0;
  PreviewSwatch.Anchor(hpLeft, 20.0);
  PreviewSwatch.Anchor(vpMiddle, 12.0);
  PreviewSwatch.Color := SwatchColors[0];
  PreviewSwatch.Border.AllSides := 2.0;
  PreviewSwatch.BorderColor := Vector4(1.0, 1.0, 1.0, 0.85);
  Card.InsertFront(PreviewSwatch);

  SlidersGroup := TCastleVerticalGroup.Create(DesignOwner);
  SlidersGroup.Name := ProposeComponentName(TCastleVerticalGroup, DesignOwner, 'GroupRgbaSliders');
  SlidersGroup.Spacing := 10.0;
  SlidersGroup.Anchor(hpRight, -20.0);
  SlidersGroup.Anchor(vpMiddle, 12.0);
  Card.InsertFront(SlidersGroup);

  AddChannelSlider('R', SwatchColors[0].X);
  AddChannelSlider('G', SwatchColors[0].Y);
  AddChannelSlider('B', SwatchColors[0].Z);
  AddChannelSlider('A', 1.0);

  SwatchRow := TCastleHorizontalGroup.Create(DesignOwner);
  SwatchRow.Name := ProposeComponentName(TCastleHorizontalGroup, DesignOwner, 'GroupPresetSwatches');
  SwatchRow.Spacing := 10.0;
  SwatchRow.Anchor(hpMiddle, 0.0);
  SwatchRow.Anchor(vpBottom, 16.0);
  Card.InsertFront(SwatchRow);

  for I := 0 to High(SwatchColors) do
  begin
    SwatchBtn := TCastleButton.Create(DesignOwner);
    SwatchBtn.Name := ProposeComponentName(TCastleButton, DesignOwner,
      Format('BtnColorSwatch%.2d', [I + 1]));
    SwatchBtn.Caption := '';
    SwatchBtn.AutoSize := false;
    SwatchBtn.Width := 54.0;
    SwatchBtn.Height := 42.0;
    SwatchBtn.CustomBackground := true;
    SwatchBtn.CustomBackgroundNormal.Color := SwatchColors[I];
    SwatchBtn.CustomBackgroundFocused.Color := SwatchColors[I];
    SwatchBtn.CustomBackgroundPressed.Color := SwatchColors[I];
    SwatchRow.InsertFront(SwatchBtn);
  end;

  UpdateDesign;
  SetSelectedComponent(Card);
  ModifiedOutsideObjectInspector(
    Format('Build 2D Color Swatch & RGBA Customizer Card (%s)', [Card.Name]),
    ucHigh);
end;

procedure TDesignFrame.ShowQuickColorCustomizerDialog;
var
  Dialog: TForm;
  LblPreset, LblTitle: TLabel;
  ComboPreset: TComboBox;
  EditTitle: TEdit;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if DesignOwner = nil then Exit;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Quick 2D Color Swatch & RGBA Sliders Customizer Card Builder';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.AutoSize := true;
    Dialog.ChildSizing.LeftRightSpacing := 14;
    Dialog.ChildSizing.TopBottomSpacing := 12;
    Dialog.ChildSizing.VerticalSpacing := 8;
    Dialog.Constraints.MinWidth := 460;

    LblPreset := TLabel.Create(Dialog);
    LblPreset.Caption := 'Color Swatch Palette Theme:';
    LblPreset.Parent := Dialog;

    ComboPreset := TComboBox.Create(Dialog);
    ComboPreset.Style := csDropDownList;
    ComboPreset.Items.Add('Sci-Fi Cyber Armor & Neon Energy Swatches');
    ComboPreset.Items.Add('Fantasy Heraldry, Banner & Cloth Dye Swatches');
    ComboPreset.Items.Add('Racing Vehicle Livery & Metallic Paint Swatches');
    ComboPreset.ItemIndex := 0;
    ComboPreset.Parent := Dialog;

    LblTitle := TLabel.Create(Dialog);
    LblTitle.Caption := 'Card Header Title:';
    LblTitle.Parent := Dialog;

    EditTitle := TEdit.Create(Dialog);
    EditTitle.Text := 'ARMOR & LIVERY COLOR CUSTOMIZER';
    EditTitle.Parent := Dialog;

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
    BtnOk.Caption := 'Build Color Card';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ApplyQuickColorCustomizer(ComboPreset.ItemIndex, EditTitle.Text);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemQuickColorCustomizerClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ApplyQuickColorCustomizer(0, 'ARMOR & LIVERY COLOR CUSTOMIZER')
  else
    ShowQuickColorCustomizerDialog;
end;

procedure TDesignFrame.ShowDesignReadinessAuditDialog;
var
  TotalUICount, TotalTransformCount, TotalBehaviorCount, TotalNonVisualCount: Integer;
  BrokenUrlCount, PhysicsMismatchCount, UnlinkedRefCount, DegenerateUiCount, HiddenCount, UnresolvedReviewPinCount: Integer;
  FlaggedList: TComponentList;
  ReportLines: TStringList;
  Dialog: TForm;
  MemoReport: TMemo;
  BottomPanel: TPanel;
  BtnClose, BtnCopy, BtnSelectIssues: TButton;
  ModalRes: Integer;

  procedure FlagComponent(const C: TComponent; const IssueDesc: String);
  begin
    if C = nil then Exit;
    if FlaggedList.IndexOf(C) = -1 then
      FlaggedList.Add(C);
    ReportLines.Add(Format('  [!] %s (%s): %s', [C.Name, C.ClassName, IssueDesc]));
  end;

  procedure AuditNode(const C: TComponent);
  var
    UrlStr: String;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
    I: Integer;
  begin
    if C = nil then Exit;
    if csTransient in C.ComponentStyle then Exit;

    if C is TCastleUserInterface then
    begin
      Inc(TotalUICount);
      UI := TCastleUserInterface(C);
      if not UI.Exists then
        Inc(HiddenCount);
      if (UI <> FDesignRoot) and (not UI.FullSize) and
         (UI.EffectiveWidth <= 0.01) and (UI.EffectiveHeight <= 0.01) and
         (not (UI is TCastleTimer)) then
      begin
        Inc(DegenerateUiCount);
        FlagComponent(UI, 'Zero effective Width/Height (invisible at runtime)');
      end;
      if (UI is TCastleDesignAnnotationUi) and TCastleDesignAnnotationUi(UI).IsUnresolvedActionable then
      begin
        Inc(UnresolvedReviewPinCount);
        FlagComponent(UI, Format('Unresolved [%s] UI Review Pin (P%d): %s',
          [DesignAnnotationCategoryTag(TCastleDesignAnnotationUi(UI).Category),
           TCastleDesignAnnotationUi(UI).Priority,
           TCastleDesignAnnotationUi(UI).Title]));
      end;
    end else
    if C is TCastleTransform then
    begin
      Inc(TotalTransformCount);
      T := TCastleTransform(C);
      if not T.Exists then
        Inc(HiddenCount);
      if (T.FindBehavior(TCastleCollider) <> nil) and (T.FindBehavior(TCastleRigidBody) = nil) then
      begin
        Inc(PhysicsMismatchCount);
        FlagComponent(T, 'Has TCastleCollider behavior without a paired TCastleRigidBody');
      end;
      if (T is TCastleTransformReference) and (TCastleTransformReference(T).Reference = nil) then
      begin
        Inc(UnlinkedRefCount);
        FlagComponent(T, 'TCastleTransformReference.Reference is nil');
      end;
      if (T is TCastleDesignAnnotation) and TCastleDesignAnnotation(T).IsUnresolvedActionable then
      begin
        Inc(UnresolvedReviewPinCount);
        FlagComponent(T, Format('Unresolved [%s] 3D Review Pin (P%d): %s',
          [DesignAnnotationCategoryTag(TCastleDesignAnnotation(T).Category),
           TCastleDesignAnnotation(T).Priority,
           TCastleDesignAnnotation(T).Title]));
      end;
    end else
    if C is TCastleBehavior then
      Inc(TotalBehaviorCount)
    else
      Inc(TotalNonVisualCount);

    if (C is TCastleThirdPersonNavigation) and
       (TCastleThirdPersonNavigation(C).Avatar = nil) and
       (TCastleThirdPersonNavigation(C).AvatarHierarchy = nil) then
    begin
      Inc(UnlinkedRefCount);
      FlagComponent(C, 'TCastleThirdPersonNavigation has neither Avatar nor AvatarHierarchy assigned');
    end;

    UrlStr := Trim(GetComponentAssetUrl(C));
    if (UrlStr <> '') and (not UriFileExists(UrlStr)) then
    begin
      Inc(BrokenUrlCount);
      FlagComponent(C, Format('Missing asset file for URL "%s"', [UrlStr]));
    end;

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for I := 0 to CC.NonVisualComponentsCount - 1 do
        AuditNode(CC.NonVisualComponents[I]);
    end;

    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for I := 0 to T.BehaviorsCount - 1 do
        AuditNode(T.Behaviors[I]);
      for I := 0 to T.Count - 1 do
        AuditNode(T[I]);
    end else
    if C is TCastleViewport then
    begin
      for I := 0 to TCastleViewport(C).ControlsCount - 1 do
        AuditNode(TCastleViewport(C).Controls[I]);
      AuditNode(TCastleViewport(C).Items);
    end else
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      for I := 0 to UI.ControlsCount - 1 do
        AuditNode(UI.Controls[I]);
    end;
  end;

begin
  if FDesignRoot = nil then Exit;

  TotalUICount := 0;
  TotalTransformCount := 0;
  TotalBehaviorCount := 0;
  TotalNonVisualCount := 0;
  BrokenUrlCount := 0;
  PhysicsMismatchCount := 0;
  UnlinkedRefCount := 0;
  DegenerateUiCount := 0;
  HiddenCount := 0;
  UnresolvedReviewPinCount := 0;

  FlaggedList := TComponentList.Create(false);
  ReportLines := TStringList.Create;
  try
    ReportLines.Add('=== CASTLE GAME ENGINE — PRE-RELEASE DESIGN READINESS AUDIT ===');
    if FDesignUrl <> '' then
      ReportLines.Add('Design File: ' + FDesignUrl)
    else
      ReportLines.Add('Design File: (Unsaved In-Memory Design)');
    ReportLines.Add(Format('Root Component: %s (%s)', [FDesignRoot.Name, FDesignRoot.ClassName]));
    ReportLines.Add('');
    ReportLines.Add('--- FlAGGED WARNINGS & INTEGRITY CHECKS ---');

    AuditNode(FDesignRoot);

    if FlaggedList.Count = 0 then
      ReportLines.Add('  [OK] Zero warnings found! All URLs, physics colliders, references, and UI bounds passed verification.');

    ReportLines.Add('');
    ReportLines.Add('--- HIERARCHY COMPONENT SUMMARY ---');
    ReportLines.Add(Format('  2D UI Controls (TCastleUserInterface):  %d', [TotalUICount]));
    ReportLines.Add(Format('  3D Transforms (TCastleTransform):       %d', [TotalTransformCount]));
    ReportLines.Add(Format('  Behaviors (TCastleBehavior):            %d', [TotalBehaviorCount]));
    ReportLines.Add(Format('  Non-Visual Components:                  %d', [TotalNonVisualCount]));
    ReportLines.Add(Format('  Hidden Components (Exists = false):     %d', [HiddenCount]));
    ReportLines.Add('');
    ReportLines.Add('--- AUDIT CHECKLIST METRICS ---');
    ReportLines.Add(Format('  Missing / Broken Asset URLs:            %d', [BrokenUrlCount]));
    ReportLines.Add(Format('  Collider Without RigidBody Mismatches:  %d', [PhysicsMismatchCount]));
    ReportLines.Add(Format('  Unlinked References / Navigations:      %d', [UnlinkedRefCount]));
    ReportLines.Add(Format('  Zero-Sized 2D UI Controls:              %d', [DegenerateUiCount]));
    ReportLines.Add(Format('  Unresolved Bug/TODO Review Pins:        %d', [UnresolvedReviewPinCount]));
    ReportLines.Add(Format('  Total Flagged Components:               %d', [FlaggedList.Count]));

    Dialog := TForm.CreateNew(Self);
    try
      Dialog.Caption := 'Final Pre-Release Design Readiness & Asset Integrity Auditor';
      Dialog.Position := poMainFormCenter;
      Dialog.Width := 680;
      Dialog.Height := 480;

      MemoReport := TMemo.Create(Dialog);
      MemoReport.Align := alClient;
      MemoReport.BorderSpacing.Around := 10;
      MemoReport.ReadOnly := true;
      MemoReport.ScrollBars := ssBoth;
      MemoReport.Font.Name := 'Monospace';
      MemoReport.Lines.Assign(ReportLines);
      MemoReport.Parent := Dialog;

      BottomPanel := TPanel.Create(Dialog);
      BottomPanel.Align := alBottom;
      BottomPanel.AutoSize := true;
      BottomPanel.BevelOuter := bvNone;
      BottomPanel.Parent := Dialog;

      BtnClose := TButton.Create(Dialog);
      BtnClose.Caption := 'Close';
      BtnClose.Default := true;
      BtnClose.Cancel := true;
      BtnClose.ModalResult := mrCancel;
      BtnClose.Align := alRight;
      BtnClose.BorderSpacing.Around := 6;
      BtnClose.Parent := BottomPanel;

      BtnCopy := TButton.Create(Dialog);
      BtnCopy.Caption := 'Copy Audit Report';
      BtnCopy.ModalResult := mrRetry;
      BtnCopy.AutoSize := true;
      BtnCopy.Align := alRight;
      BtnCopy.BorderSpacing.Around := 6;
      BtnCopy.Parent := BottomPanel;

      BtnSelectIssues := TButton.Create(Dialog);
      BtnSelectIssues.Caption := Format('Select %d Flagged Component(s)', [FlaggedList.Count]);
      BtnSelectIssues.Enabled := FlaggedList.Count > 0;
      BtnSelectIssues.ModalResult := mrOk;
      BtnSelectIssues.AutoSize := true;
      BtnSelectIssues.Align := alRight;
      BtnSelectIssues.BorderSpacing.Around := 6;
      BtnSelectIssues.Parent := BottomPanel;

      while true do
      begin
        ModalRes := Dialog.ShowModal;
        if ModalRes = mrRetry then
          Clipboard.AsText := ReportLines.Text
        else if ModalRes = mrOk then
        begin
          if FlaggedList.Count > 0 then
            SetSelected(FlaggedList);
          Break;
        end else
          Break;
      end;
    finally
      FreeAndNil(Dialog);
    end;
  finally
    FreeAndNil(ReportLines);
    FreeAndNil(FlaggedList);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemDesignReadinessAuditClick(Sender: TObject);
begin
  ShowDesignReadinessAuditDialog;
end;

procedure TDesignFrame.BuildHierarchyStudioCatalogSubmenu;
var
  Catalog: TStudioCatalogEntryArray;
  RootItem, MiStudio: TMenuItem;
  CatMenus: array [TStudioHubCategory] of TMenuItem;
  Cat: TStudioHubCategory;
  I: Integer;
begin
  if MenuTreeView = nil then
    Exit;
  Catalog := TStudioHubManager.AllStudios;

  RootItem := TMenuItem.Create(Self);
  RootItem.Caption := Format('Unreal Studios (%d)', [Length(Catalog)]);
  MenuTreeView.Items.Add(RootItem);

  for Cat := Low(TStudioHubCategory) to High(TStudioHubCategory) do
  begin
    CatMenus[Cat] := TMenuItem.Create(Self);
    CatMenus[Cat].Caption := StringReplace(
      TStudioHubManager.CategoryDisplayName(Cat), '&', '&&', [rfReplaceAll]);
    RootItem.Add(CatMenus[Cat]);
  end;

  for I := 0 to High(Catalog) do
  begin
    MiStudio := TMenuItem.Create(Self);
    MiStudio.Caption := StringReplace(Catalog[I].Title, '&', '&&', [rfReplaceAll]) + '...';
    MiStudio.Hint := Catalog[I].StudioId;
    MiStudio.OnClick := @HandleUeStudioMenuItemClick;
    CatMenus[Catalog[I].Category].Add(MiStudio);
  end;
end;

procedure TDesignFrame.OrganizeHierarchyContextMenuSubmenus;

  procedure MoveItemToSubmenu(const TargetSubmenu, Item: TMenuItem);
  begin
    if (TargetSubmenu = nil) or (Item = nil) then Exit;
    if Item.Parent <> nil then
      Item.Parent.Remove(Item);
    TargetSubmenu.Add(Item);
  end;

begin
  if MenuTreeView = nil then Exit;

  MenuTreeViewSubmenu3DTools := TMenuItem.Create(Self);
  MenuTreeViewSubmenu3DTools.Caption := '3D Level, Scene & Physics Tools';
  MenuTreeView.Items.Add(MenuTreeViewSubmenu3DTools);

  MenuTreeViewSubmenu2DTools := TMenuItem.Create(Self);
  MenuTreeViewSubmenu2DTools.Caption := '2D UI, HUD & Screen Generators';
  MenuTreeView.Items.Add(MenuTreeViewSubmenu2DTools);

  MenuTreeViewSubmenuBatchTools := TMenuItem.Create(Self);
  MenuTreeViewSubmenuBatchTools.Caption := 'Batch, Prefab & Asset Utilities';
  MenuTreeView.Items.Add(MenuTreeViewSubmenuBatchTools);

  MenuTreeViewSubmenuDuplicate := TMenuItem.Create(Self);
  MenuTreeViewSubmenuDuplicate.Caption := 'Duplicate, Group & Array';
  MenuTreeView.Items.Add(MenuTreeViewSubmenuDuplicate);

  MenuTreeViewSubmenuSelect := TMenuItem.Create(Self);
  MenuTreeViewSubmenuSelect.Caption := 'Select & Scene Audit Filters';
  MenuTreeView.Items.Add(MenuTreeViewSubmenuSelect);

  BuildHierarchyStudioCatalogSubmenu;

  // 1. 3D Level, Scene & Physics Tools
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemAlignTransformToCamera);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickCollider);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemFreezeScale);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemLightingRig);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemMultiLightTweaker);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemEnvironmentPreset);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemCameraNavSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickThirdPersonRig);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemMaterialPreset);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemAnimationController);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemBlockoutKit);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickSoundSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickPhysicsJoint);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemRenderingOptimizer);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemGameplayMarkers);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemBillboardStickSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemPhysicsConfigurator);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemWorldTextCallout);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickImageTransform);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickTerrainGenerator);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickTerrainCombine);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemLivingAiSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemQuickTiledMap);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemClipPlaneSlicer);
  MoveItemToSubmenu(MenuTreeViewSubmenu3DTools, MenuTreeViewItemLevelBoundaryWalls);

  // 2. 2D UI, HUD & Screen Generators
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickUiLayout);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemUiThemePalette);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemUiResolutionTester);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickHudElements);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemGameScreenTemplate);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemMultiViewportSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickFlashEffect);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickNotifications);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickMaskSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickTypography);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickFontFamily);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickBitmapFont);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickShapeGenerator);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickInteractiveForm);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickScrollView);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickTouchNav);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickToggleGroup);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemNineSliceSetup);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickCrosshair);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickVirtualKeyboard);
  MoveItemToSubmenu(MenuTreeViewSubmenu2DTools, MenuTreeViewItemQuickColorCustomizer);

  // 3. Batch, Prefab & Asset Utilities
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemDesignReadinessAudit);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemExportModelWizard);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemPropertyMatrix);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemSceneStats);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemComplexityProfiler);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemBatchRename);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemBatchReplaceUrls);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemSyncNameWithUrl);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemExtractSubDesign);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemUnpackDesign);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemReplaceWithDesignFile);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemQuickComponentFactory);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemComponentPresets);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemSceneInstancing);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemCompareComponents);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemGeneratePascalCode);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemHierarchySanitizer);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemExportHierarchyReport);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemBookmarksManager);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemEditNote);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemCopyProps);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemPasteProps);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemCopyTransform);
  MoveItemToSubmenu(MenuTreeViewSubmenuBatchTools, MenuTreeViewItemPasteTransform);

  // 4. Duplicate, Group & Array
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemGroupSelected);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemUngroupSelected);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemFlattenSelected);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemMoveUp);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemMoveDown);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemSortChildrenAZ);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemSortChildrenSpatial);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemArrayDuplicate);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemRadialDuplicate);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemGridDuplicate);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemScatterDuplicate);
  MoveItemToSubmenu(MenuTreeViewSubmenuDuplicate, MenuTreeViewItemReplaceSelected);

  // 5. Select & Scene Audit Filters
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemInvertSelection);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectChildren);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectDescendants);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectFavorites);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectColorTag);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectReferences);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectSameClass);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectSameUrl);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectWithinRadius);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectByPattern);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectOverlapping);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectBySize);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectSameElevation);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectInCameraFrustum);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectByAxisRange);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectEmptyTransforms);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectNonUniformScale);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectRotatedTransforms);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectWithBehaviors);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectLightsAndCameras);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectSoundSources);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectHidden);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectOutliers);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectMissingUrl);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectDuplicatePos);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectLeaves);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectGroups);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectDesignInstances);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectPrimitives);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectSceneMeshes);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIControls);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIContainers);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIImagesAndLabels);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUISizingMode);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUICustomStyle);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIOutsideParent);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIOverlapping);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIDegenerate);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectDefaultNamed);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectShadowAudit);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectPhysicsAudit);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectNegativeScale);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIFractional);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectMultiViewports);
  MoveItemToSubmenu(MenuTreeViewSubmenuSelect, MenuTreeViewItemSelectUIClipped);
end;

procedure TDesignFrame.ScatterDuplicateSelected(const Count: Integer;
  const Radius, MaxYawDeg, ScaleMin, ScaleMax: Single;
  const SnapToGround, AlignToNormal: Boolean);
var
  SelectedList, SourceTransforms, NewSelection: TComponentList;
  SelectedCount, I, CopyIdx, InsertIdx: Integer;
  Src, ParentT, NewComp: TCastleTransform;
  CompStr: String;
  Angle, Dist, YawRad, ScaleFactor, ActualScaleMin, ActualScaleMax: Single;
  Offset: TVector3;
  Q: TQuaternion;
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
      ErrorBox('Select at least one TCastleTransform (that is not the root or a subcomponent) to scatter-duplicate.');
      Exit;
    end;

    ActualScaleMin := Min(ScaleMin, ScaleMax);
    ActualScaleMax := Max(ScaleMin, ScaleMax);

    for I := 0 to SourceTransforms.Count - 1 do
    begin
      Src := TCastleTransform(SourceTransforms[I]);
      ParentT := Src.Parent;
      CompStr := ComponentToString(Src);
      InsertIdx := ParentT.List.IndexOf(Src);

      for CopyIdx := 1 to Count do
      begin
        NewComp := StringToComponent(CompStr, DesignOwner) as TCastleTransform;

        if Radius > 0 then
        begin
          Angle := Random * 2 * Pi;
          // Use Sqrt(Random) for uniform area distribution across the disk
          Dist := Sqrt(Random) * Radius;
          Offset := Vector3(Cos(Angle) * Dist, 0, Sin(Angle) * Dist);
          NewComp.Translation := Src.Translation + Offset;
        end;

        if MaxYawDeg > 0 then
        begin
          YawRad := (Random * 2 - 1) * DegToRad(MaxYawDeg);
          Q := QuatFromAxisAngle(Vector4(0, 1, 0, YawRad)) *
               QuatFromAxisAngle(Src.Rotation);
          NewComp.Rotation := Q.ToAxisAngle;
        end;

        if (ActualScaleMax > 0) and (not SameValue(ActualScaleMin, ActualScaleMax)) then
        begin
          ScaleFactor := ActualScaleMin + Random * (ActualScaleMax - ActualScaleMin);
          NewComp.Scale := Src.Scale * ScaleFactor;
        end else
        if (ActualScaleMax > 0) and (not SameValue(ActualScaleMin, 1.0)) then
          NewComp.Scale := Src.Scale * ActualScaleMin;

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
      if SnapToGround and (TransformManipulate <> nil) then
        TransformManipulate.SnapToFloor(AlignToNormal);
      ModifiedOutsideObjectInspector(
        Format('Scatter duplicate (%d copies, radius %.2f)',
          [NewSelection.Count, Radius]), ucHigh);
    end;
  finally
    FreeAndNil(NewSelection);
    FreeAndNil(SourceTransforms);
  end;
end;

procedure TDesignFrame.ShowScatterDuplicateDialog;
var
  Dialog: TForm;
  LblCount, LblRadius, LblMaxYaw, LblScaleMin, LblScaleMax: TLabel;
  SpinCount: TSpinEdit;
  SpinRadius, SpinMaxYaw, SpinScaleMin, SpinScaleMax: TFloatSpinEdit;
  CheckSnapFloor, CheckAlignNormal: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
begin
  if (CurrentTransform = nil) and
     ((TransformManipulate = nil) or (TransformManipulate.SelectedCount = 0)) then
  begin
    ErrorBox('Select at least one TCastleTransform component before opening Scatter Duplicate.');
    Exit;
  end;

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Scatter Duplicate on Ground (Ctrl+Alt+S)';
    Dialog.Position := poMainFormCenter;
    Dialog.Width := 370;
    Dialog.Height := 310;
    Dialog.BorderStyle := bsDialog;

    LblCount := TLabel.Create(Dialog);
    LblCount.Caption := 'Copies per Selected Object:';
    LblCount.Left := 16;
    LblCount.Top := 18;
    LblCount.Parent := Dialog;

    SpinCount := TSpinEdit.Create(Dialog);
    SpinCount.MinValue := 1;
    SpinCount.MaxValue := 500;
    SpinCount.Value := 8;
    SpinCount.Left := 200;
    SpinCount.Top := 14;
    SpinCount.Width := 140;
    SpinCount.Parent := Dialog;

    LblRadius := TLabel.Create(Dialog);
    LblRadius.Caption := 'Scatter Radius (XZ disk):';
    LblRadius.Left := 16;
    LblRadius.Top := 54;
    LblRadius.Parent := Dialog;

    SpinRadius := TFloatSpinEdit.Create(Dialog);
    SpinRadius.DecimalPlaces := 2;
    SpinRadius.Increment := 1.0;
    SpinRadius.MinValue := 0.0;
    SpinRadius.MaxValue := 10000;
    SpinRadius.Value := 5.0;
    SpinRadius.Left := 200;
    SpinRadius.Top := 50;
    SpinRadius.Width := 140;
    SpinRadius.Parent := Dialog;

    LblMaxYaw := TLabel.Create(Dialog);
    LblMaxYaw.Caption := 'Max Random Yaw (deg):';
    LblMaxYaw.Left := 16;
    LblMaxYaw.Top := 90;
    LblMaxYaw.Parent := Dialog;

    SpinMaxYaw := TFloatSpinEdit.Create(Dialog);
    SpinMaxYaw.DecimalPlaces := 1;
    SpinMaxYaw.Increment := 15.0;
    SpinMaxYaw.MinValue := 0.0;
    SpinMaxYaw.MaxValue := 360.0;
    SpinMaxYaw.Value := 180.0;
    SpinMaxYaw.Left := 200;
    SpinMaxYaw.Top := 86;
    SpinMaxYaw.Width := 140;
    SpinMaxYaw.Parent := Dialog;

    LblScaleMin := TLabel.Create(Dialog);
    LblScaleMin.Caption := 'Min Uniform Scale Multiplier:';
    LblScaleMin.Left := 16;
    LblScaleMin.Top := 126;
    LblScaleMin.Parent := Dialog;

    SpinScaleMin := TFloatSpinEdit.Create(Dialog);
    SpinScaleMin.DecimalPlaces := 2;
    SpinScaleMin.Increment := 0.05;
    SpinScaleMin.MinValue := 0.05;
    SpinScaleMin.MaxValue := 100.0;
    SpinScaleMin.Value := 0.85;
    SpinScaleMin.Left := 200;
    SpinScaleMin.Top := 122;
    SpinScaleMin.Width := 140;
    SpinScaleMin.Parent := Dialog;

    LblScaleMax := TLabel.Create(Dialog);
    LblScaleMax.Caption := 'Max Uniform Scale Multiplier:';
    LblScaleMax.Left := 16;
    LblScaleMax.Top := 162;
    LblScaleMax.Parent := Dialog;

    SpinScaleMax := TFloatSpinEdit.Create(Dialog);
    SpinScaleMax.DecimalPlaces := 2;
    SpinScaleMax.Increment := 0.05;
    SpinScaleMax.MinValue := 0.05;
    SpinScaleMax.MaxValue := 100.0;
    SpinScaleMax.Value := 1.15;
    SpinScaleMax.Left := 200;
    SpinScaleMax.Top := 158;
    SpinScaleMax.Width := 140;
    SpinScaleMax.Parent := Dialog;

    CheckSnapFloor := TCheckBox.Create(Dialog);
    CheckSnapFloor.Caption := 'Snap scattered copies onto floor below';
    CheckSnapFloor.Checked := true;
    CheckSnapFloor.Left := 16;
    CheckSnapFloor.Top := 196;
    CheckSnapFloor.Parent := Dialog;

    CheckAlignNormal := TCheckBox.Create(Dialog);
    CheckAlignNormal.Caption := 'Align +Y Up to floor surface normal';
    CheckAlignNormal.Checked := false;
    CheckAlignNormal.Left := 16;
    CheckAlignNormal.Top := 222;
    CheckAlignNormal.Parent := Dialog;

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
    BtnOk.Caption := 'Scatter Duplicate';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ScatterDuplicateSelected(
        SpinCount.Value,
        SpinRadius.Value,
        SpinMaxYaw.Value,
        SpinScaleMin.Value,
        SpinScaleMax.Value,
        CheckSnapFloor.Checked,
        CheckAlignNormal.Checked);
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.ButtonScatterDuplicateClick(Sender: TObject);
begin
  ShowScatterDuplicateDialog;
end;

procedure TDesignFrame.MenuTreeViewItemScatterDuplicateClick(Sender: TObject);
begin
  ShowScatterDuplicateDialog;
end;

procedure TDesignFrame.ButtonRotateModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moRotate);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.ButtonScaleModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moScale);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.ButtonSelectModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moSelect);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.ButtonTranslateModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moTranslate);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.ButtonInteractModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moInteract);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.ButtonUniversalModeClick(Sender: TObject);
begin
  if InsideToggleModeClick then Exit;
  InsideToggleModeClick := true;
  ChangeMode(moUniversal);
  InsideToggleModeClick := false;
end;

procedure TDesignFrame.UpdateGizmoSizeButtonCaption;
begin
  if (ButtonGizmoSize <> nil) and (TransformManipulate <> nil) then
    ButtonGizmoSize.Caption := Format('Gizmo: %d%%', [
      Round(TransformManipulate.GizmoSizeScale * 100.0)]);
end;

procedure TDesignFrame.AdjustGizmoSizeScale(const Factor: Single);
begin
  if TransformManipulate = nil then Exit;
  TransformManipulate.GizmoSizeScale := TransformManipulate.GizmoSizeScale * Factor;
  UpdateGizmoSizeButtonCaption;
end;

procedure TDesignFrame.ButtonGizmoSizeClick(Sender: TObject);
const
  Presets: array [0..5] of Single = (0.50, 0.75, 1.00, 1.25, 1.50, 2.00);
var
  I, NextIdx: Integer;
  Cur: Single;
begin
  if TransformManipulate = nil then Exit;
  if ssShift in GetKeyShiftState then
    TransformManipulate.GizmoSizeScale := 1.0
  else
  begin
    Cur := TransformManipulate.GizmoSizeScale;
    NextIdx := 0;
    for I := 0 to High(Presets) do
      if Cur < Presets[I] - 0.02 then
      begin
        NextIdx := I;
        Break;
      end;
    TransformManipulate.GizmoSizeScale := Presets[NextIdx];
  end;
  UpdateGizmoSizeButtonCaption;
end;

procedure TDesignFrame.CycleGizmoMode;
begin
  case Mode of
    moTranslate: ChangeMode(moRotate);
    moRotate: ChangeMode(moScale);
    moScale: ChangeMode(moUniversal);
    moUniversal: ChangeMode(moTranslate);
    else ChangeMode(moTranslate);
  end;
end;

procedure TDesignFrame.FrameResize(Sender: TObject);

  { Buttons on top panel are resized by LCL to have height equal panel height,
    but this makes them non-square. Fix them to be square.
    Fixes problem observed on Windows. }
  procedure FixButtonSquare(const B: TSpeedButton);
  begin
    if B.Width < B.Height then
      B.Constraints.MinWidth := B.Height;
  end;

begin
  UpdateEditorDataForPropertyEditors;

  FixButtonSquare(ButtonInteractMode);
  FixButtonSquare(ButtonSelectMode);
  FixButtonSquare(ButtonTranslateMode);
  FixButtonSquare(ButtonRotateMode);
  FixButtonSquare(ButtonScaleMode);
  FixButtonSquare(ButtonPlayStop);
  FixButtonSquare(ButtonSimulationPlayStop);
  FixButtonSquare(ButtonSimulationPause);

  { Make ButtonApiReferenceForCurrent square, with size following
    LabelControlSelected.Height.
    Fixes the button being larger than LabelControlSelected,
    which looks bad. }
  ButtonApiReferenceForCurrent.Width := LabelControlSelected.Height;
  ButtonApiReferenceForCurrent.Height := LabelControlSelected.Height;
end;

procedure TDesignFrame.MenuItemAddComponentClick(Sender: TObject);
var
  R: TRegisteredComponent;
begin
  R := TRegisteredComponent(Pointer((Sender as TComponent).Tag));
  AddComponent(R.ComponentClass, R.OnCreate);
end;

procedure TDesignFrame.MenuTreeViewItemCutClick(Sender: TObject);
begin
  CutComponent;
end;

procedure TDesignFrame.MenuTreeViewItemDuplicateLinkedClick(Sender: TObject);
begin
  DuplicateLinkedComponent;
end;

procedure TDesignFrame.MenuTreeViewItemRenameClick(Sender: TObject);
begin
  RenameSelectedItem;
end;

procedure TDesignFrame.MenuTreeViewItemDeleteClick(Sender: TObject);
begin
  DeleteComponent;
end;

procedure TDesignFrame.MenuTreeViewItemCopyClick(Sender: TObject);
begin
  CopyComponent;
end;

procedure TDesignFrame.MenuTreeViewItemPasteClick(Sender: TObject);
begin
  PasteComponent;
end;

procedure TDesignFrame.MenuTreeViewItemSaveSelectedClick(Sender: TObject);
begin
  SaveSelected;
end;

procedure TDesignFrame.MenuTreeViewPopup(Sender: TObject);

  procedure ClearComponentEditorVerbs;
  begin
    { remove all TMenuItemToExecuteVerb }
    while (MenuTreeView.Items.Count > 0) and
          (MenuTreeView.Items[0] is TMenuItemToExecuteVerb) do
      MenuTreeView.Items[0].Free;

    { remove separator }
    if (MenuTreeView.Items.Count > 0) and
       (MenuTreeView.Items[0].Caption = '-') then
      MenuTreeView.Items[0].Free;
  end;

  procedure AddComponentEditorVerbs(const C: TComponent);
  var
    E: TBaseComponentEditor;
    I: Integer;
    MenuItem: TMenuItemToExecuteVerb;
    MenuItemSeparator: TMenuItem;
    InsertedVerbs: Cardinal;
  begin
    E := GetComponentEditor(C, FComponentEditorDesigner);
    if E <> nil then
    begin
      InsertedVerbs := 0;
      for I := 0 to E.GetVerbCount - 1 do
      begin
        { Ignore "Create default event" that we couldn't handle now,
          as our designer cannot initialize Code Tools to insert the event in code. }
        if E.GetVerb(I) = oisCreateDefaultEvent then
          Continue;
        MenuItem := TMenuItemToExecuteVerb.Create(Self);
        MenuItem.Caption := E.GetVerb(I);
        MenuItem.VerbIndex := I;
        MenuItem.ComponentEditor := E;
        MenuItem.ComponentToExecute := C;
        MenuTreeView.Items.Insert(InsertedVerbs, MenuItem);
        Inc(InsertedVerbs);
      end;

      { add separator if needed }
      if InsertedVerbs <> 0 then
      begin
        MenuItemSeparator := TMenuItem.Create(Self);
        MenuItemSeparator.Caption := '-';
        MenuTreeView.Items.Insert(InsertedVerbs, MenuItemSeparator);
      end;
    end;
  end;

var
  Sel: TComponent;
  CanAddUserInterface, CanAddTransform, CanAddBehavior: Boolean;
begin
  Sel := SelectedComponent;

  ClearComponentEditorVerbs;
  if Sel <> nil then
    AddComponentEditorVerbs(Sel);

  MenuTreeViewItemRename.Enabled := RenameSelectedPossible;
  MenuTreeViewItemDuplicate.Enabled := ControlsTree.SelectionCount > 0;
  MenuTreeViewItemDuplicateLinked.Enabled := Sel <> nil;
  if MenuTreeViewItemToggleVisibility <> nil then
    MenuTreeViewItemToggleVisibility.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemIsolateSelected <> nil then
    MenuTreeViewItemIsolateSelected.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemShowAllHidden <> nil then
    MenuTreeViewItemShowAllHidden.Enabled := ControlsTree.Items.Count > 0;
  if MenuTreeViewItemToggleLock <> nil then
    MenuTreeViewItemToggleLock.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemUnlockAll <> nil then
    MenuTreeViewItemUnlockAll.Enabled := (FLockedComponents <> nil) and (FLockedComponents.Count > 0);
  if MenuTreeViewItemToggleFavorite <> nil then
    MenuTreeViewItemToggleFavorite.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemSelectFavorites <> nil then
    MenuTreeViewItemSelectFavorites.Enabled := (FFavoriteComponents <> nil) and (FFavoriteComponents.Count > 0);
  if MenuTreeViewItemPropertyMatrix <> nil then
    MenuTreeViewItemPropertyMatrix.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemSceneStats <> nil then
    MenuTreeViewItemSceneStats.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemBatchRename <> nil then
    MenuTreeViewItemBatchRename.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemPasteHere <> nil then
    MenuTreeViewItemPasteHere.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemColorTag <> nil then
    MenuTreeViewItemColorTag.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemSelectColorTag <> nil then
    MenuTreeViewItemSelectColorTag.Enabled := (Sel <> nil) and (GetComponentColorTag(Sel) > 0);
  if MenuTreeViewItemExtractSubDesign <> nil then
    MenuTreeViewItemExtractSubDesign.Enabled := (Sel <> nil) and (Sel <> FDesignRoot) and
      Deletable(Sel) and ((Sel is TCastleTransform) or (Sel is TCastleUserInterface));
  if MenuTreeViewItemUnpackDesign <> nil then
    MenuTreeViewItemUnpackDesign.Enabled := (Sel <> nil) and (Sel <> FDesignRoot) and
      Deletable(Sel) and (((Sel is TCastleTransformDesign) and (Trim(TCastleTransformDesign(Sel).Url) <> '')) or
                          ((Sel is TCastleDesign) and (Trim(TCastleDesign(Sel).Url) <> '')));
  if MenuTreeViewItemSortChildrenAZ <> nil then
    MenuTreeViewItemSortChildrenAZ.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemSortChildrenSpatial <> nil then
    MenuTreeViewItemSortChildrenSpatial.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemBatchReplaceUrls <> nil then
    MenuTreeViewItemBatchReplaceUrls.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemAlignTransformToCamera <> nil then
    MenuTreeViewItemAlignTransformToCamera.Enabled := (CurrentViewport <> nil) and
      ((CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0)));
  if MenuTreeViewItemQuickCollider <> nil then
    MenuTreeViewItemQuickCollider.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemCopyProps <> nil then
    MenuTreeViewItemCopyProps.Enabled := Sel <> nil;
  if MenuTreeViewItemPasteProps <> nil then
    MenuTreeViewItemPasteProps.Enabled := (FCopiedComponentPropsJson <> '') and (ControlsTree.SelectionCount > 0);
  if MenuTreeViewItemMoveUp <> nil then
    MenuTreeViewItemMoveUp.Enabled := (Sel <> nil) and (Sel <> FDesignRoot) and
      Deletable(Sel) and ((Sel is TCastleTransform) or (Sel is TCastleUserInterface));
  if MenuTreeViewItemMoveDown <> nil then
    MenuTreeViewItemMoveDown.Enabled := (Sel <> nil) and (Sel <> FDesignRoot) and
      Deletable(Sel) and ((Sel is TCastleTransform) or (Sel is TCastleUserInterface));
  if MenuTreeViewItemSelectReferences <> nil then
    MenuTreeViewItemSelectReferences.Enabled := (Sel <> nil) and (FDesignRoot <> nil);
  if MenuTreeViewItemFlattenSelected <> nil then
    MenuTreeViewItemFlattenSelected.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemFreezeScale <> nil then
    MenuTreeViewItemFreezeScale.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemLightingRig <> nil then
    MenuTreeViewItemLightingRig.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemCompareComponents <> nil then
    MenuTreeViewItemCompareComponents.Enabled := ControlsTree.SelectionCount >= 1;
  if MenuTreeViewItemEditNote <> nil then
    MenuTreeViewItemEditNote.Enabled := ControlsTree.SelectionCount >= 1;
  if MenuTreeViewItemQuickUiLayout <> nil then
    MenuTreeViewItemQuickUiLayout.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemEnvironmentPreset <> nil then
    MenuTreeViewItemEnvironmentPreset.Enabled := CurrentViewport <> nil;
  if MenuTreeViewItemComplexityProfiler <> nil then
    MenuTreeViewItemComplexityProfiler.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemSyncNameWithUrl <> nil then
    MenuTreeViewItemSyncNameWithUrl.Enabled :=
      (ControlsTree.SelectionCount >= 1) or (FDesignRoot <> nil);
  if MenuTreeViewItemCameraNavSetup <> nil then
    MenuTreeViewItemCameraNavSetup.Enabled := CurrentViewport <> nil;
  if MenuTreeViewItemUiThemePalette <> nil then
    MenuTreeViewItemUiThemePalette.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemMaterialPreset <> nil then
    MenuTreeViewItemMaterialPreset.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemGeneratePascalCode <> nil then
    MenuTreeViewItemGeneratePascalCode.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemAnimationController <> nil then
    MenuTreeViewItemAnimationController.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemReplaceWithDesignFile <> nil then
    MenuTreeViewItemReplaceWithDesignFile.Enabled := ControlsTree.SelectionCount >= 1;
  if MenuTreeViewItemBlockoutKit <> nil then
    MenuTreeViewItemBlockoutKit.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickSoundSetup <> nil then
    MenuTreeViewItemQuickSoundSetup.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickPhysicsJoint <> nil then
    MenuTreeViewItemQuickPhysicsJoint.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemRenderingOptimizer <> nil then
    MenuTreeViewItemRenderingOptimizer.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemBookmarksManager <> nil then
    MenuTreeViewItemBookmarksManager.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemGameplayMarkers <> nil then
    MenuTreeViewItemGameplayMarkers.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemBillboardStickSetup <> nil then
    MenuTreeViewItemBillboardStickSetup.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemSceneInstancing <> nil then
    MenuTreeViewItemSceneInstancing.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemPhysicsConfigurator <> nil then
    MenuTreeViewItemPhysicsConfigurator.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemUiResolutionTester <> nil then
    MenuTreeViewItemUiResolutionTester.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemWorldTextCallout <> nil then
    MenuTreeViewItemWorldTextCallout.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickImageTransform <> nil then
    MenuTreeViewItemQuickImageTransform.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemHierarchySanitizer <> nil then
    MenuTreeViewItemHierarchySanitizer.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemExportHierarchyReport <> nil then
    MenuTreeViewItemExportHierarchyReport.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickHudElements <> nil then
    MenuTreeViewItemQuickHudElements.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickTerrainGenerator <> nil then
    MenuTreeViewItemQuickTerrainGenerator.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemLivingAiSetup <> nil then
    MenuTreeViewItemLivingAiSetup.Enabled :=
      (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemGameScreenTemplate <> nil then
    MenuTreeViewItemGameScreenTemplate.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemMultiViewportSetup <> nil then
    MenuTreeViewItemMultiViewportSetup.Enabled :=
      (CurrentViewport <> nil) and (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemComponentPresets <> nil then
    MenuTreeViewItemComponentPresets.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickTiledMap <> nil then
    MenuTreeViewItemQuickTiledMap.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickFlashEffect <> nil then
    MenuTreeViewItemQuickFlashEffect.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickNotifications <> nil then
    MenuTreeViewItemQuickNotifications.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemClipPlaneSlicer <> nil then
    MenuTreeViewItemClipPlaneSlicer.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemLevelBoundaryWalls <> nil then
    MenuTreeViewItemLevelBoundaryWalls.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickMaskSetup <> nil then
    MenuTreeViewItemQuickMaskSetup.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickTypography <> nil then
    MenuTreeViewItemQuickTypography.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickComponentFactory <> nil then
    MenuTreeViewItemQuickComponentFactory.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickShapeGenerator <> nil then
    MenuTreeViewItemQuickShapeGenerator.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickInteractiveForm <> nil then
    MenuTreeViewItemQuickInteractiveForm.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickTouchNav <> nil then
    MenuTreeViewItemQuickTouchNav.Enabled :=
      (CurrentViewport <> nil) or (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickToggleGroup <> nil then
    MenuTreeViewItemQuickToggleGroup.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemNineSliceSetup <> nil then
    MenuTreeViewItemNineSliceSetup.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemMultiLightTweaker <> nil then
    MenuTreeViewItemMultiLightTweaker.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickFontFamily <> nil then
    MenuTreeViewItemQuickFontFamily.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickBitmapFont <> nil then
    MenuTreeViewItemQuickBitmapFont.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemQuickScrollView <> nil then
    MenuTreeViewItemQuickScrollView.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickCrosshair <> nil then
    MenuTreeViewItemQuickCrosshair.Enabled :=
      (CurrentViewport <> nil) or (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickTerrainCombine <> nil then
    MenuTreeViewItemQuickTerrainCombine.Enabled :=
      (CurrentViewport <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemQuickThirdPersonRig <> nil then
    MenuTreeViewItemQuickThirdPersonRig.Enabled := CurrentViewport <> nil;
  if MenuTreeViewItemQuickVirtualKeyboard <> nil then
    MenuTreeViewItemQuickVirtualKeyboard.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemQuickColorCustomizer <> nil then
    MenuTreeViewItemQuickColorCustomizer.Enabled :=
      (SelectedUserInterface <> nil) or (FDesignRoot is TCastleUserInterface);
  if MenuTreeViewItemDesignReadinessAudit <> nil then
    MenuTreeViewItemDesignReadinessAudit.Enabled := FDesignRoot <> nil;
  if MenuTreeViewItemExportModelWizard <> nil then
    MenuTreeViewItemExportModelWizard.Enabled :=
      (CurrentViewport <> nil) or (CurrentTransform <> nil) or (FDesignRoot is TCastleTransform);
  if MenuTreeViewItemGroupSelected <> nil then
    MenuTreeViewItemGroupSelected.Enabled := (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0);
  if MenuTreeViewItemUngroupSelected <> nil then
    MenuTreeViewItemUngroupSelected.Enabled := (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0);
  if MenuTreeViewItemArrayDuplicate <> nil then
    MenuTreeViewItemArrayDuplicate.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemRadialDuplicate <> nil then
    MenuTreeViewItemRadialDuplicate.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemGridDuplicate <> nil then
    MenuTreeViewItemGridDuplicate.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemScatterDuplicate <> nil then
    MenuTreeViewItemScatterDuplicate.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemReplaceSelected <> nil then
    MenuTreeViewItemReplaceSelected.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemSelectSameClass <> nil then
    MenuTreeViewItemSelectSameClass.Enabled := Sel <> nil;
  if MenuTreeViewItemSelectSameUrl <> nil then
    MenuTreeViewItemSelectSameUrl.Enabled := GetComponentAssetUrl(Sel) <> '';
  if MenuTreeViewItemSelectWithinRadius <> nil then
    MenuTreeViewItemSelectWithinRadius.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemSelectByPattern <> nil then
    MenuTreeViewItemSelectByPattern.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectOverlapping <> nil then
    MenuTreeViewItemSelectOverlapping.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectBySize <> nil then
    MenuTreeViewItemSelectBySize.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectSameElevation <> nil then
    MenuTreeViewItemSelectSameElevation.Enabled := (CurrentTransform <> nil) or ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));
  if MenuTreeViewItemSelectInCameraFrustum <> nil then
    MenuTreeViewItemSelectInCameraFrustum.Enabled := CurrentViewport <> nil;
  if MenuTreeViewItemSelectByAxisRange <> nil then
    MenuTreeViewItemSelectByAxisRange.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectEmptyTransforms <> nil then
    MenuTreeViewItemSelectEmptyTransforms.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectNonUniformScale <> nil then
    MenuTreeViewItemSelectNonUniformScale.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectRotatedTransforms <> nil then
    MenuTreeViewItemSelectRotatedTransforms.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectWithBehaviors <> nil then
    MenuTreeViewItemSelectWithBehaviors.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectLightsAndCameras <> nil then
    MenuTreeViewItemSelectLightsAndCameras.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectSoundSources <> nil then
    MenuTreeViewItemSelectSoundSources.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectHidden <> nil then
    MenuTreeViewItemSelectHidden.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectOutliers <> nil then
    MenuTreeViewItemSelectOutliers.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectMissingUrl <> nil then
    MenuTreeViewItemSelectMissingUrl.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectDuplicatePos <> nil then
    MenuTreeViewItemSelectDuplicatePos.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectLeaves <> nil then
    MenuTreeViewItemSelectLeaves.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectGroups <> nil then
    MenuTreeViewItemSelectGroups.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectDesignInstances <> nil then
    MenuTreeViewItemSelectDesignInstances.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectPrimitives <> nil then
    MenuTreeViewItemSelectPrimitives.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectSceneMeshes <> nil then
    MenuTreeViewItemSelectSceneMeshes.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIControls <> nil then
    MenuTreeViewItemSelectUIControls.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIContainers <> nil then
    MenuTreeViewItemSelectUIContainers.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIImagesAndLabels <> nil then
    MenuTreeViewItemSelectUIImagesAndLabels.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUISizingMode <> nil then
    MenuTreeViewItemSelectUISizingMode.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUICustomStyle <> nil then
    MenuTreeViewItemSelectUICustomStyle.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIOutsideParent <> nil then
    MenuTreeViewItemSelectUIOutsideParent.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIOverlapping <> nil then
    MenuTreeViewItemSelectUIOverlapping.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIDegenerate <> nil then
    MenuTreeViewItemSelectUIDegenerate.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectDefaultNamed <> nil then
    MenuTreeViewItemSelectDefaultNamed.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectShadowAudit <> nil then
    MenuTreeViewItemSelectShadowAudit.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectPhysicsAudit <> nil then
    MenuTreeViewItemSelectPhysicsAudit.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectNegativeScale <> nil then
    MenuTreeViewItemSelectNegativeScale.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIFractional <> nil then
    MenuTreeViewItemSelectUIFractional.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectMultiViewports <> nil then
    MenuTreeViewItemSelectMultiViewports.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectUIClipped <> nil then
    MenuTreeViewItemSelectUIClipped.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemCopyTransform <> nil then
    MenuTreeViewItemCopyTransform.Enabled := (CurrentTransform <> nil) or (SelectedUserInterface <> nil) or (ControlsTree.SelectionCount > 0);
  if MenuTreeViewItemPasteTransform <> nil then
    MenuTreeViewItemPasteTransform.Enabled := (FCopiedTransformValid or FCopiedUIValid) and (ControlsTree.SelectionCount > 0);
  if MenuTreeViewItemInvertSelection <> nil then
    MenuTreeViewItemInvertSelection.Enabled := ControlsTree.Items.Count > 1;
  if MenuTreeViewItemSelectChildren <> nil then
    MenuTreeViewItemSelectChildren.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemSelectDescendants <> nil then
    MenuTreeViewItemSelectDescendants.Enabled := ControlsTree.SelectionCount > 0;
  if MenuTreeViewItemExpandAll <> nil then
    MenuTreeViewItemExpandAll.Enabled := ControlsTree.Items.Count > 0;
  if MenuTreeViewItemCollapseAll <> nil then
    MenuTreeViewItemCollapseAll.Enabled := ControlsTree.Items.Count > 0;
  MenuTreeViewItemCut.Enabled := Sel <> nil;
  MenuTreeViewItemCopy.Enabled := Sel <> nil;
  MenuTreeViewItemSaveSelected.Enabled := Sel <> nil;
  MenuTreeViewItemDelete.Enabled := ControlsTree.SelectionCount > 0; // delete can handle multiple objects

  CanAddUserInterface := false;
  CanAddTransform := false;
  CanAddBehavior := false;

  if (Sel is TCastleUserInterface) or ((Sel = nil) and (DesignRoot is TCastleUserInterface)) then
  begin
    CanAddUserInterface := true;
  end else
  if (Sel is TCastleTransform) or ((Sel = nil) and (DesignRoot is TCastleTransform)) then
  begin
    CanAddTransform := true;
    CanAddBehavior := true;
  end else
  if Sel is TCastleBehavior then
  begin
    CanAddBehavior := true;
  end;
  // on other components, you can add only NonVisualComponent

  MenuTreeViewItemAddUserInterface.SetEnabledVisible(CanAddUserInterface);
  MenuTreeViewItemAddTransform.SetEnabledVisible(CanAddTransform);
  MenuTreeViewItemAddBehavior.SetEnabledVisible(CanAddBehavior);

  // at most one of MenuItemChangeClassXxx is enabled
  MenuItemChangeClassUserInterface.SetEnabledVisible(false);
  MenuItemChangeClassTransform.SetEnabledVisible(false);
  MenuItemChangeClassBehavior.SetEnabledVisible(false);
  MenuItemChangeClassNonVisual.SetEnabledVisible(false);
  if Sel is TCastleUserInterface then
    MenuItemChangeClassUserInterface.SetEnabledVisible(true)
  else
  if Sel is TCastleTransform then
    MenuItemChangeClassTransform.SetEnabledVisible(true)
  else
  if Sel is TCastleBehavior then
    MenuItemChangeClassBehavior.SetEnabledVisible(true)
  else
  if Sel <> nil then
    MenuItemChangeClassNonVisual.SetEnabledVisible(true);

  MenuTreeView.PopupComponent := ControlsTree; // I'm not sure what it means, something like menu owner?
end;

procedure TDesignFrame.MenuTreeViewItemDuplicateClick(Sender: TObject);
begin
  DuplicateComponent;
end;

procedure TDesignFrame.ViewportSetup2D;
var
  V: TCastleViewport;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  V.Setup2D;
  ModifiedOutsideObjectInspector('2D Camera And Projection At Runtime: ' + V.Name, ucHigh);
end;

procedure TDesignFrame.ViewportToggleProjection;
var
  V: TCastleViewport;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  if V.InternalCamera.ProjectionType = ptPerspective then
    V.InternalCamera.ProjectionType := ptOrthographic
  else
    V.InternalCamera.ProjectionType := ptPerspective;
end;

function TDesignFrame.CameraToSynchronize(const V: TCastleViewport): TCastleCamera;
begin
  { Prefer to use camera from CameraPreview, as this is most natural in UI,
    because user sees CameraPreview.
    Do this even when SelectedTransform is also (maybe different) camera. }
  if (CameraPreview <> nil) and
     (CameraPreview.SelectedCamera <> nil) and
     (CameraPreview.SelectedCamera.World = V.Items) then
    Result := CameraPreview.SelectedCamera
  else
  if (SelectedTransform is TCastleCamera) and
     (TCastleCamera(SelectedTransform).World = V.Items) then
    Result := TCastleCamera(SelectedTransform)
  else
    Result := V.Camera;
end;

procedure TDesignFrame.CameraSynchronize(const Source, Target: TCastleCamera; const MakeUndo: Boolean);
var
  BeginPos, BeginDir, BeginUp, EndPos, EndDir, EndUp: TVector3;
begin
  Target.ProjectionType := Source.ProjectionType;
  Target.Perspective.FieldOfView     := Source.Perspective.FieldOfView;
  Target.Perspective.FieldOfViewAxis := Source.Perspective.FieldOfViewAxis;
  Target.Orthographic.Origin  := Source.Orthographic.Origin;
  Target.Orthographic.Width   := Source.Orthographic.Width;
  Target.Orthographic.Height  := Source.Orthographic.Height;

  Target.GetWorldView(BeginPos, BeginDir, BeginUp);
  Source.GetWorldView(EndPos, EndDir, EndUp);

  { Instead of using FixCamera2D, just explicitly force Z values to be unchanged. }
  if (Source.ProjectionType = ptOrthographic) and
     TVector3.Equals(EndDir, Vector3(0, 0, -1)) and
     TVector3.Equals(EndUp, Vector3(0, 1, 0)) then
  begin
    EndPos.Z := BeginPos.Z;
  end;

  if MakeUndo then
  begin
    { To record undo for Target camera pos/dir/up, we do a little trick.
      As we want to animate using AnimateTo, but we want to record undo state
      with already final pos/dir/up, so we *temporarily* adjust Target instantly
      to Source pos/dir/up. }
    Target.SetWorldView(EndPos, EndDir, EndUp);
    ModifiedOutsideObjectInspector('Align Camera To View: ' + Target.Name, ucHigh);
    // restore Target to begin positions, to animate to it
    Target.SetWorldView(BeginPos, BeginDir, BeginUp);
  end;

  Target.AnimateTo(EndPos, EndDir, EndUp, CameraTransitionTime);
end;

procedure TDesignFrame.ViewportAlignViewToCamera;
var
  V: TCastleViewport;
  C: TCastleCamera;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  C := CameraToSynchronize(V);
  if C <> nil then
    CameraSynchronize(C, V.InternalCamera, false);
end;

procedure TDesignFrame.ViewportAlignCameraToView;
var
  V: TCastleViewport;
  C: TCastleCamera;
begin
  V := CurrentViewport;
  if V = nil then Exit;

  C := CameraToSynchronize(V);
  if C <> nil then
    CameraSynchronize(V.InternalCamera, C, true);
end;

procedure TDesignFrame.UpdateColliders(T: TCastleTransform);

  procedure UpdateCollidersInTransform(const TargetT: TCastleTransform);
  var
    BehList: TCastleBehaviorList;
    B: TCastleBehavior;
  begin
    if TargetT = nil then Exit;
    BehList := TargetT.FindAllBehaviors(TCastleCollider);
    try
      for B in BehList do
        if FShowColliders then
          TCastleCollider(B).InternalDesigningBegin
        else
          TCastleCollider(B).InternalDesigningEnd;
    finally
      FreeAndNil(BehList);
    end;
  end;

  procedure UpdateCollidersInUI(const UI: TCastleUserInterface);
  var
    I: Integer;
  begin
    if UI = nil then Exit;
    if (UI is TCastleViewport) and (TCastleViewport(UI).Items <> nil) then
      UpdateCollidersInTransform(TCastleViewport(UI).Items);
    for I := 0 to UI.ControlsCount - 1 do
      UpdateCollidersInUI(UI.Controls[I]);
  end;

begin
  if T <> nil then
  begin
    UpdateCollidersInTransform(T);
    Exit;
  end;

  if FDesignRoot is TCastleTransform then
    UpdateCollidersInTransform(TCastleTransform(FDesignRoot))
  else if FDesignRoot is TCastleUserInterface then
    UpdateCollidersInUI(TCastleUserInterface(FDesignRoot))
  else if (CurrentViewport <> nil) and (CurrentViewport.Items <> nil) then
    UpdateCollidersInTransform(CurrentViewport.Items);
end;

{
function TDesignFrame.SelectionSave: Classes.TList;
var
  I: Integer;
begin
  Result := Classes.TList.Create;
  Result.Count := ControlsTree.SelectionCount;
  for I := 0 to Result.Count - 1 do
    Result[I] := ControlsTree.Selections[I];
end;

procedure TDesignFrame.SelectionRestoreAndFree(var Selection: Classes.TList);
begin
  ControlsTree.Select(Selection);
  FreeAndNil(Selection);
end;
}

procedure TDesignFrame.SetParent(AParent: TWinControl);
{$ifdef LCLwin32}
var
  H: Integer;
  InspectorType: TInspectorType;
{$endif}
begin
  inherited SetParent(AParent);
  {$ifdef LCLwin32}
  // fix height of rows of object inspector
  if AParent <> nil then
  begin
    H := Canvas.TextHeight('Wg') + 4;
    for InspectorType in TInspectorType do
      Inspector[InspectorType].DefaultItemHeight := H;
  end;
  {$endif}
end;

procedure TDesignFrame.UpdateAnchors(const UI: TCastleUserInterface;
  const AllowToHideParentAnchorsFrame: Boolean);
begin
  SelfAnchorsFrame.HorizontalAnchor := UI.HorizontalAnchorSelf;
  SelfAnchorsFrame.VerticalAnchor := UI.VerticalAnchorSelf;
  ParentAnchorsFrame.HorizontalAnchor := UI.HorizontalAnchorParent;
  ParentAnchorsFrame.VerticalAnchor := UI.VerticalAnchorParent;

  if AllowToHideParentAnchorsFrame then
  begin
    CheckParentSelfAnchorsEqual.Checked :=
      (UI.HorizontalAnchorSelf = UI.HorizontalAnchorParent) and
      (UI.VerticalAnchorSelf = UI.VerticalAnchorParent);
    { The above will automatically call CheckParentSelfAnchorsEqualChanged,
      if Checked just changed. }
  end;
end;

procedure TDesignFrame.UpdateButtonForDarkTheme(const Button: TSpeedButton);
var
  IsActive: Boolean;
begin
  if Button = nil then
    Exit;
  IsActive := Button.Down or
    ((Button.Action is TCustomAction) and TCustomAction(Button.Action).Checked);
  if not Button.Enabled then
    Button.Images := Icons.ToolbarIconsDarkDisabled
  else
  if IsActive then
    Button.Images := Icons.ToolbarIconsDarkActive
  else
    Button.Images := Icons.ToolbarIconsDarkInactive;
end;

procedure TDesignFrame.ChangeMode(const NewMode: TMode);

  { For dark theme: change button colors, and also make them depending on
    active/inactive/disabled states.
    Note: the disabled state is never used now in practice,
    as these buttons are never disabled (for now). }
  procedure AdjustToolbarButtonsTheme;
  begin
    if UseIconsAndColorsForDarkTheme then
    begin
      UpdateButtonForDarkTheme(ButtonInteractMode);
      UpdateButtonForDarkTheme(ButtonSelectMode);
      UpdateButtonForDarkTheme(ButtonTranslateMode);
      UpdateButtonForDarkTheme(ButtonRotateMode);
      UpdateButtonForDarkTheme(ButtonScaleMode);
      if ButtonUniversalMode <> nil then
        UpdateButtonForDarkTheme(ButtonUniversalMode);
    end;
  end;

begin
  Mode := NewMode;

  ButtonInteractMode.Down := Mode = moInteract;
  ButtonSelectMode.Down := Mode = moSelect;
  ButtonTranslateMode.Down := Mode = moTranslate;
  ButtonRotateMode.Down := Mode = moRotate;
  ButtonScaleMode.Down := Mode = moScale;
  if ButtonUniversalMode <> nil then
    ButtonUniversalMode.Down := Mode = moUniversal;

  AdjustToolbarButtonsTheme;

  if FTerrainBrushActive then
    SetTerrainBrushActive(false);

  case Mode of
    moTranslate: TransformManipulate.Mode := mmTranslate;
    moRotate: TransformManipulate.Mode := mmRotate;
    moScale: TransformManipulate.Mode := mmScale;
    moUniversal: TransformManipulate.Mode := mmUniversal;
    else TransformManipulate.Mode := mmSelect;
  end;
end;

procedure TDesignFrame.ModifiedOutsideObjectInspector(const UndoComment: String;
  const UndoCommentPriority: TUndoCommentPriority; const UndoOnRelease: Boolean = false);
var
  InspectorType: TInspectorType;
  SavedTopY: array [TInspectorType] of Integer;
  SavedLayoutScrollPos: Integer;
begin
  SavedLayoutScrollPos := 0;
  if (TabLayoutScrollBox <> nil) and (TabLayoutScrollBox.VertScrollBar <> nil) then
    SavedLayoutScrollPos := TabLayoutScrollBox.VertScrollBar.Position;

  for InspectorType in TInspectorType do
  begin
    SavedTopY[InspectorType] := Inspector[InspectorType].TopY;
    Inspector[InspectorType].RefreshPropertyValues;
  end;

  { Update selected component UI/info directly via UpdateSelectedControlModified
    instead of PropertyGridModified(nil), avoiding a redundant intermediate Undo
    serialization when UndoOnRelease is false and preserving scrollbar positions. }
  if ControlsTree.SelectionCount <> 0 then
    UpdateSelectedControlModified;

  for InspectorType in TInspectorType do
    if Inspector[InspectorType].TopY <> SavedTopY[InspectorType] then
      Inspector[InspectorType].TopY := SavedTopY[InspectorType];

  if (TabLayoutScrollBox <> nil) and (TabLayoutScrollBox.VertScrollBar <> nil) and
     (TabLayoutScrollBox.VertScrollBar.Position <> SavedLayoutScrollPos) then
    TabLayoutScrollBox.VertScrollBar.Position := SavedLayoutScrollPos;

  MarkModified;

  if UndoOnRelease then
    UndoSystem.ScheduleRecordUndoOnRelease := true
  else
    RecordUndo(UndoComment, UndoCommentPriority);
end;

procedure TDesignFrame.NewDesign(const ComponentClass: TComponentClass;
  const ComponentOnCreate: TNotifyEvent);
var
  NewRoot: TComponent;
  NewDesignOwner: TComponent;
begin
  NewDesignOwner := TComponent.Create(Self);

  NewRoot := ComponentClass.Create(NewDesignOwner);
  if Assigned(ComponentOnCreate) then
    ComponentOnCreate(NewRoot);
  NewRoot.Name := ProposeComponentName(ComponentClass, NewDesignOwner);

  { In these special cases, set FullSize to true,
    since this is almost certainly what user wants when creating a new UI
    that has this component class as root. }
  if (ComponentClass = TCastleUserInterface) or
     (ComponentClass = TCastleRectangleControl) then
    (NewRoot as TCastleUserInterface).FullSize := true;

  UndoSystem.ClearUndoHistory;

  OpenDesign(NewRoot, NewDesignOwner, '');
  if (ControlsTree.SelectionCount = 0) and (NewRoot <> nil) then
    SetSelectedComponent(NewRoot);

  RecordUndo('Start new design', High(TUndoCommentPriority)); // This Undo comment is never seen
end;

procedure TDesignFrame.ReleaseAllKeysAndMouse;
begin
  CastleControl.ReleaseAllKeysAndMouse;
end;

procedure TDesignFrame.FocusDesign;
begin
  { Note that we ignore this call when CastleControl is disabled or invisible.
    Otherwise SetFocus would raise an error: understandably, we cannot focus
    disabled or invisible control.
    Ignoring it here prevents errors at "Escape" key or Undo when the design
    is non-visual (like sounds.castle-component). }
  if CastleControl.Enabled and CastleControl.Visible then
    CastleControl.SetFocus;
end;

procedure TDesignFrame.FindToggle;
begin
  if FindActive and (not EditFindInHierarchy.Focused) then
  begin
    EditFindInHierarchy.SetFocus;
    EditFindInHierarchy.SelectAll;
    Exit;
  end;
  FindActive := not FindActive;
  SetEnabledVisible(EditFindInHierarchy, FindActive);
  if FindActive then
  begin
    EditFindInHierarchy.Text := ''; // clear edit when showing it
    // Note: SetFocus must be done after making it enabled, otherwise exception is raised
    EditFindInHierarchy.SetFocus;
  end;
  ControlsTree.Invalidate;
end;

procedure TDesignFrame.EditFindInHierarchyChange(Sender: TObject);
var
  TreeNode: TTreeNode;
  C: TComponent;
begin
  ControlsTree.Invalidate;
  if FindActive and (Trim(EditFindInHierarchy.Text) <> '') then
  begin
    TreeNode := ControlsTree.Items.GetFirstNode;
    while TreeNode <> nil do
    begin
      C := SelectedFromNode(TreeNode, false);
      if (C <> nil) and NodeMatchesHierarchyFilter(C) then
      begin
        SelectedComponent := C;
        Exit;
      end;
      TreeNode := TreeNode.GetNext;
    end;

    Beep; // nothing found
  end;
end;

procedure TDesignFrame.FindNext;
var
  TreeNode: TTreeNode;
  Sel, C: TComponent;
  SeenSelection: Boolean;
begin
  if FindActive and (Trim(EditFindInHierarchy.Text) <> '') then
  begin
    if SelectedComponent = nil then
    begin
      { try to find first match }
      EditFindInHierarchyChange(nil)
    end else
    begin
      Sel := GetSelectedComponent(false);

      // first pass: go to selected component, find first match after it
      SeenSelection := false;

      TreeNode := ControlsTree.Items.GetFirstNode;
      while TreeNode <> nil do
      begin
        C := SelectedFromNode(TreeNode, false);

        if SeenSelection and
           (C <> nil) and
           NodeMatchesHierarchyFilter(C) then
        begin
          SelectedComponent := C;
          Exit;
        end;
        if C = Sel then
          SeenSelection := true;

        TreeNode := TreeNode.GetNext;
      end;

      // no match found after selected component, search from the beginning

      if not SeenSelection then
      begin
        WritelnWarning('Not found SelectedComponent %s among tree nodes, something is wrong', [Sel.Name]);
        Exit;
      end;

      TreeNode := ControlsTree.Items.GetFirstNode;
      while TreeNode <> nil do
      begin
        C := SelectedFromNode(TreeNode, false);

        if C = Sel then
        begin
          // we reached selection again, so no next match found
          Exit;
        end;

        if (C <> nil) and NodeMatchesHierarchyFilter(C) then
        begin
          SelectedComponent := C;
          Exit;
        end;

        TreeNode := TreeNode.GetNext;
      end;
    end;
  end;
end;

procedure TDesignFrame.ExportToModelWithOptions(const UrlModeIndex: Integer;
  const ExportSelectedSubtreeOnly, ZeroRootOrigin: Boolean);
var
  RootNode: TX3DRootNode;
  ExportedChildNode: TAbstractChildNode;
  SaveUrl: String;
  UrlProcessing: TUrlProcessing;
  TargetTransform: TCastleTransform;
  SavedTranslation: TVector3;
begin
  case UrlModeIndex of
    1: UrlProcessing := suChangeAllPathsToRelative;
    2: UrlProcessing := suEmbedResources;
    3: UrlProcessing := suCopyResourcesToSubdirectory;
    4: UrlProcessing := suNone;
    else UrlProcessing := suChangeCastleDataToRelative;
  end;

  TargetTransform := nil;
  if ExportSelectedSubtreeOnly then
  begin
    if CurrentTransform <> nil then
      TargetTransform := CurrentTransform
    else if (TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0) then
      TargetTransform := TransformManipulate.Selected[0]
    else if FDesignRoot is TCastleTransform then
      TargetTransform := TCastleTransform(FDesignRoot);

    if TargetTransform = nil then
    begin
      ErrorBox('Select a TCastleTransform node or subtree in the hierarchy or 3D viewport to export.');
      Exit;
    end;
  end else
  begin
    if (CurrentViewport = nil) and (FDesignRoot is TCastleTransform) then
      TargetTransform := TCastleTransform(FDesignRoot)
    else if (CurrentViewport = nil) and (CurrentTransform <> nil) then
      TargetTransform := CurrentTransform;

    if (CurrentViewport = nil) and (TargetTransform = nil) then
    begin
      ErrorBox('Select a viewport or 3D transform to export first.' + NL + NL +
        'Do it by selecting any TCastleViewport or TCastleTransform in the hierarchy, or hover your mouse over a 3D viewport.');
      Exit;
    end;
  end;

  if ExportToModelDialog.Execute then
  begin
    SaveUrl := ExportToModelDialog.Url;
    if TargetTransform <> nil then
    begin
      RootNode := TX3DRootNode.Create;
      try
        SavedTranslation := TargetTransform.Translation;
        if ZeroRootOrigin then
          TargetTransform.Translation := TVector3.Zero;
        try
          ExportedChildNode := TargetTransform.InternalBuildNode as TAbstractChildNode;
        finally
          if ZeroRootOrigin then
            TargetTransform.Translation := SavedTranslation;
        end;
        if ExportedChildNode <> nil then
          RootNode.AddChildren(ExportedChildNode);
        ProcessUrls(RootNode, SaveUrl, UrlProcessing);
        SaveNode(RootNode, SaveUrl);
      finally
        FreeAndNil(RootNode);
      end;
    end else
    begin
      RootNode := CurrentViewport.InternalBuildNode(SaveUrl, UrlProcessing);
      try
        SaveNode(RootNode, SaveUrl);
      finally
        FreeAndNil(RootNode);
      end;
    end;
  end;
end;

procedure TDesignFrame.ShowExportModelDialog;
var
  Dialog: TForm;
  LblScope, LblUrlMode: TLabel;
  ComboScope, ComboUrlMode: TComboBox;
  CheckZeroOrigin: TCheckBox;
  BottomPanel: TPanel;
  BtnOk, BtnCancel: TButton;
  HasSelectedTransform: Boolean;
begin
  if (CurrentViewport = nil) and (CurrentTransform = nil) and
     (not (FDesignRoot is TCastleTransform)) then
  begin
    ErrorBox('Select a TCastleViewport or TCastleTransform to export first.');
    Exit;
  end;

  HasSelectedTransform := (CurrentTransform <> nil) or
    ((TransformManipulate <> nil) and (TransformManipulate.SelectedCount > 0));

  Dialog := TForm.CreateNew(Self);
  try
    Dialog.Caption := 'Export 3D Viewport / Subtree to Model (glTF / X3D / STL)';
    Dialog.Position := poMainFormCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.Width := 560;
    Dialog.Height := 250;

    LblScope := TLabel.Create(Dialog);
    LblScope.Left := 16;
    LblScope.Top := 16;
    LblScope.Caption := '3D Export Scope:';
    LblScope.Parent := Dialog;

    ComboScope := TComboBox.Create(Dialog);
    ComboScope.Left := 16;
    ComboScope.Top := 38;
    ComboScope.Width := 528;
    ComboScope.Style := csDropDownList;
    ComboScope.Items.Add('Entire Active 3D Viewport (Items, Lights, Background, Fog & Navigation)');
    ComboScope.Items.Add('Selected TCastleTransform Subtree Only (Kitbashed Prop / Terrain / Group)');
    if (CurrentViewport = nil) and HasSelectedTransform then
      ComboScope.ItemIndex := 1
    else
      ComboScope.ItemIndex := 0;
    ComboScope.Parent := Dialog;

    LblUrlMode := TLabel.Create(Dialog);
    LblUrlMode.Left := 16;
    LblUrlMode.Top := 78;
    LblUrlMode.Caption := 'Resource & Texture URL Packaging (TUrlProcessing):';
    LblUrlMode.Parent := Dialog;

    ComboUrlMode := TComboBox.Create(Dialog);
    ComboUrlMode.Left := 16;
    ComboUrlMode.Top := 100;
    ComboUrlMode.Width := 528;
    ComboUrlMode.Style := csDropDownList;
    ComboUrlMode.Items.Add('Convert castle-data:/ URLs to Relative Paths (Default — suChangeCastleDataToRelative)');
    ComboUrlMode.Items.Add('Convert All castle-data:/ & Local File URLs to Relative Paths (suChangeAllPathsToRelative)');
    ComboUrlMode.Items.Add('Embed All Textures & Resources Using data: URIs (Self-Contained — suEmbedResources)');
    ComboUrlMode.Items.Add('Copy All Referenced Resources to <name>_resources/ Subdirectory (suCopyResourcesToSubdirectory)');
    ComboUrlMode.Items.Add('None — Keep Original castle-data:/ URLs Unmodified (suNone)');
    ComboUrlMode.ItemIndex := 0;
    ComboUrlMode.Parent := Dialog;

    CheckZeroOrigin := TCheckBox.Create(Dialog);
    CheckZeroOrigin.Left := 16;
    CheckZeroOrigin.Top := 142;
    CheckZeroOrigin.Caption := 'Center / Zero Root Translation at (0, 0, 0) When Exporting Selected Subtree';
    CheckZeroOrigin.Checked := true;
    CheckZeroOrigin.Parent := Dialog;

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
    BtnOk.Caption := 'Choose File & Export...';
    BtnOk.Default := true;
    BtnOk.ModalResult := mrOk;
    BtnOk.AutoSize := true;
    BtnOk.Align := alRight;
    BtnOk.BorderSpacing.Around := 6;
    BtnOk.Parent := BottomPanel;

    if Dialog.ShowModal = mrOk then
      ExportToModelWithOptions(
        ComboUrlMode.ItemIndex,
        ComboScope.ItemIndex = 1,
        CheckZeroOrigin.Checked and (ComboScope.ItemIndex = 1));
  finally
    FreeAndNil(Dialog);
  end;
end;

procedure TDesignFrame.MenuTreeViewItemExportModelWizardClick(Sender: TObject);
begin
  if ssShift in GetKeyShiftState then
    ExportToModelWithOptions(
      2 {suEmbedResources},
      (CurrentTransform <> nil) and (CurrentTransform <> FDesignRoot),
      true)
  else
    ShowExportModelDialog;
end;


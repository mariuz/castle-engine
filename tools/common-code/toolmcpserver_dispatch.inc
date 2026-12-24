{%MainUnit toolmcpserver.pas}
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

{ MCP JSON-RPC 2.0 Tool Execution Router (ExecuteMcpTool). }
function TCastleMcpServer.ExecuteMcpToolBatch1(const ToolName: String;
  const ArgsObj: TJSONObject; out IsToolError, Handled: Boolean): TJSONObject;

  function FindRegisteredComp(const CName: String): TRegisteredComponent;
  var
    R: TRegisteredComponent;
  begin
    Result := nil;
    for R in RegisteredComponents do
      if SameText(R.ComponentClass.ClassName, CName) then
        Exit(R);
  end;

  function RequireAutonomy(const MinMode: TMcpAutonomyMode;
    out DeniedResult: TJSONObject): Boolean;
  begin
    Result := Ord(FAutonomyMode) >= Ord(MinMode);
    if not Result then
    begin
      IsToolError := true;
      DeniedResult := MakeToolTextResult(Format(
        'Tool "%s" requires autonomy mode "%s", but current mode is "%s".',
        [ToolName, McpAutonomyModeToString(MinMode), McpAutonomyModeToString(FAutonomyMode)]),
        true);
    end;
  end;

  function DefaultAddChildComponent(const ParentComp: TComponent;
    const Reg: TRegisteredComponent; const DesignOwner: TComponent;
    const BaseName: String; out ErrMsg: String): TComponent;
  var
    CleanBase: String;
  begin
    ErrMsg := '';
    Result := Reg.ComponentClass.Create(DesignOwner);
    if Assigned(Reg.OnCreate) then
      Reg.OnCreate(Result);
    if BaseName <> '' then
      CleanBase := BaseName
    else
      CleanBase := PrefixRemove('TCastle', Reg.ComponentClass.ClassName, true);
    if DesignOwner <> nil then
      Result.Name := ProposeComponentName(Reg.ComponentClass, DesignOwner, CleanBase)
    else
      Result.Name := CleanBase;

    if (Result is TCastleUserInterface) and (ParentComp is TCastleUserInterface) then
      TCastleUserInterface(ParentComp).InsertFront(TCastleUserInterface(Result))
    else
    if (Result is TCastleTransform) and (ParentComp is TCastleViewport) then
      TCastleViewport(ParentComp).Items.Add(TCastleTransform(Result))
    else
    if (Result is TCastleTransform) and (ParentComp is TCastleTransform) then
      TCastleTransform(ParentComp).Add(TCastleTransform(Result))
    else
    if (Result is TCastleBehavior) and (ParentComp is TCastleTransform) then
      TCastleTransform(ParentComp).AddBehavior(TCastleBehavior(Result))
    else
    if (ParentComp is TCastleComponent) then
      TCastleComponent(ParentComp).AddNonVisualComponent(Result)
    else
    begin
      FreeAndNil(Result);
      ErrMsg := Format('Cannot attach %s as a child of %s (%s)',
        [Reg.ComponentClass.ClassName, ParentComp.Name, ParentComp.ClassName]);
    end;
  end;

var
  DesignRoot, DesignOwner, TargetComp, ParentComp, NewComp: TComponent;
  DesignUrl, CompName, ClassNameStr, ParentName, BaseName, FilterStr, ErrMsg, ActionName, DirectionStr, CmdStr, UndoDesc, EncodedPng: String;
  DesignModified, OnlyNonDefault, IsRedo: Boolean;
  OutPayload, PropsMap: TJSONObject;
  ClassesArr, TargetsArr, LinesArr, ContentArr: TJSONArray;
  Reg: TRegisteredComponent;
  I, MaxLines, WarnCount, ErrCount, ColumnsCount: Integer;
  Manip: TCastleTransformManipulate;
  CompList: TComponentList;
  GridStep, RadiusVal: Single;
  UI: TCastleUserInterface;
  ScreenshotImg: TRGBImage;
  PngStream: TMemoryStream;
  ImgBlock, MetaBlock, StudioItemObj: TJSONObject;
  OutLines: TStringList;
  StudioMatches: TStudioCatalogEntryArray;
  HealthReport: TStudioWorldHealthReport;
  CatFilter: Integer;
  TelemetryProf: TTelemetryInsightsProfiler;
  TelemetryStats: TTelemetryAggregateStats;
  IncludeChromeTrace: Boolean;
  DetAudit: TDeterminismAuditResult;
  DetSnap: TGoldenWorldSnapshot;
  DetSeed: Integer;
  CookRep: TCookAuditReport;
  CheckDiskUrls: Boolean;
  CollabLeaseSec: Double;
  CollabOk: Boolean;
  CollabLock: TCollabSubtreeLock;
  MacroStepKind: TMacroStepKind;
  MacroAffected: Integer;
  MacroMult: Single;
  MacroStepItem: TEditorMacroStep;
  DiffMergeRep: TThreeWayMergeReport;
  DiffPolicy: TMergeConflictPolicy;
  DiffBaseStr, DiffOursStr, DiffTheirsStr: String;
  BudgetRep: TSceneBudgetTreemapReport;
  BudgetLimitVal, NodeCapVal, TreemapW, TreemapH: Single;
  LodInstRep: TLodInstancingReport;
  MinBatchInstVal, LodMinTrisVal: Integer;
  LodFovVal: Single;
  OverdrawRep: TShaderComplexityReport;
  MaxTransLayersVal, AluCapVal: Integer;
  BpAudit: TBlueprintSceneAuditReport;
  BpComp: TCastleBlueprint;
  BpPresetVal: TBlueprintPreset;
  BpErrStr, BpEventStr, ActionStr: String;
  PcgAudit: TPcgSceneAuditReport;
  PcgComp: TCastlePcgGraph;
  PcgPresetVal: TPcgGraphPreset;
  PcgPts: TPcgPointArray;
  PcgNodeIdStr: String;
  AnimBpAudit: TAnimBlueprintAuditReport;
  AnimBpComp: TCastleAnimBlueprint;
  AnimBpPresetVal: TAnimBlueprintPreset;
  BtAudit: TBehaviorTreeAuditReport;
  BtComp: TCastleBehaviorTree;
  BtPresetVal: TBehaviorTreePreset;
  BtKeyStr: String;
  NiagAudit: TNiagaraSceneAuditReport;
  NiagComp: TCastleNiagaraSystem;
  NiagPresetVal: TNiagaraSystemPreset;
  NiagModId: String;
  UmgAudit: TUmgWidgetSceneAuditReport;
  UmgComp: TCastleWidgetAnimator;
  UmgPresetVal: TUmgWidgetAnimPreset;
  UmgClipStr: String;
  UmgTimeVal: Single;
  IkRtgAudit: TIkRetargetSceneAuditReport;
  IkRtgComp: TCastleIkRetargeter;
  IkRtgPresetVal: TIkRetargetPreset;
  PhAtAudit: TPhysicsAssetAuditReport;
  PhAtComp: TCastlePhysicsAsset;
  PhAtPresetVal: TPhAtAssetPreset;
  PhAtBodyStr: String;
  UvAudit: TUvSceneAuditReport;
  UvComp: TCastleUvEditorMesh;
  UvPresetVal: TUvMeshPreset;
  UvProjVal: TUvProjectionMode;
  LiAudit: TLevelInstanceAuditReport;
  LiComp: TCastleLevelInstance;
  LiPresetVal: TLevelInstancePreset;
  OfpaRepo: TOfpaActorFileEntryArray;
  OfpaArr: TJSONArray;
  OfpaObj: TJSONObject;
  MiAudit: TMaterialInstanceAuditReport;
  MiComp, MiParentOut, MiChildOut: TCastleMaterialInstance;
  MpcComp: TCastleMaterialParameterCollection;
  MpcPresetVal: TMpcEnvironmentPreset;
  MiSurf: TResolvedPbrSurface;
  MiParamStr: String;
  MiScalarVal: Single;
  MeshAudit: TMeshEditorSceneAudit;
  MeshComp: TCastleMeshEditorAsset;
  MeshPresetVal: TMeshEditorPreset;
  MeshMaxHulls: Integer;
  MeshSockStr: String;
  TanAuditRes: TMeshTangentAudit;
  RecastAudit: TRecastSceneAudit;
  RecastComp: TCastleRecastNavMesh;
  RecastPresetVal: TRecastNavPreset;
  RecastAgentH: Single;
  RecastPathRes: TRecastPathResult;

  function RequireOpenDesign(const RequiredMode: TMcpAutonomyMode; out ErrRes: TJSONObject): Boolean;
  begin
    if not RequireAutonomy(RequiredMode, ErrRes) then
      Exit(False);
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      ErrRes := MakeToolTextResult('No design is currently open.', true);
      Exit(False);
    end;
    Result := True;
  end;

begin
  Result := nil;
  IsToolError := false;
  Handled := true;

  if ToolName = 'cge_get_hierarchy' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('designUrl', DesignUrl);
      OutPayload.Add('designModified', DesignModified);
      if DesignRoot <> nil then
        OutPayload.Add('root', BuildHierarchyJson(DesignRoot))
      else
        OutPayload.Add('root', TJSONNull.Create);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_get_component_properties' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;
    CompName := '';
    OnlyNonDefault := false;
    if ArgsObj <> nil then
    begin
      CompName := ArgsObj.Get('name', '');
      OnlyNonDefault := ArgsObj.Get('onlyNonDefault', false);
    end;
    TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, CompName);
    if TargetComp = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Component "%s" not found in design.', [CompName]), true));
    end;
    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('name', TargetComp.Name);
      OutPayload.Add('className', TargetComp.ClassName);
      OutPayload.Add('properties', BuildPropertiesJson(TargetComp, OnlyNonDefault));
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_list_component_classes' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    FilterStr := '';
    if ArgsObj <> nil then
      FilterStr := LowerCase(Trim(ArgsObj.Get('filter', '')));
    ClassesArr := TJSONArray.Create;
    try
      for Reg in RegisteredComponents do
        if (not Reg.IsDeprecated) and
           ((FilterStr = '') or (Pos(FilterStr, LowerCase(Reg.ComponentClass.ClassName)) > 0)) then
        begin
          OutPayload := TJSONObject.Create;
          OutPayload.Add('className', Reg.ComponentClass.ClassName);
          if Reg.ComponentClass.InheritsFrom(TCastleUserInterface) then
            OutPayload.Add('category', 'UserInterface')
          else
          if Reg.ComponentClass.InheritsFrom(TCastleTransform) then
            OutPayload.Add('category', 'Transform')
          else
          if Reg.ComponentClass.InheritsFrom(TCastleBehavior) then
            OutPayload.Add('category', 'Behavior')
          else
            OutPayload.Add('category', 'NonVisual');
          ClassesArr.Add(OutPayload);
        end;
      Result := MakeToolTextResult(ClassesArr.FormatJSON);
    finally
      FreeAndNil(ClassesArr);
    end;
    Exit;
  end;

  if ToolName = 'cge_set_component_properties' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;
    if (ArgsObj = nil) or (ArgsObj.Find('properties') = nil) or
       (not (ArgsObj.Find('properties') is TJSONObject)) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Missing "properties" object argument.', true));
    end;
    CompName := ArgsObj.Get('name', '');
    TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, CompName);
    if TargetComp = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Component "%s" not found.', [CompName]), true));
    end;
    PropsMap := TJSONObject(ArgsObj.Find('properties'));
    for I := 0 to PropsMap.Count - 1 do
      if not SetSinglePropertyFromJson(TargetComp, PropsMap.Names[I], PropsMap.Items[I], ErrMsg) then
      begin
        IsToolError := true;
        Exit(MakeToolTextResult(ErrMsg, true));
      end;

    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Format('MCP set properties on %s', [TargetComp.Name]));

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('updatedComponent', TargetComp.Name);
      OutPayload.Add('updatedPropertiesCount', PropsMap.Count);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_add_component' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;
    ClassNameStr := '';
    ParentName := '';
    BaseName := '';
    if ArgsObj <> nil then
    begin
      ClassNameStr := ArgsObj.Get('className', '');
      ParentName := ArgsObj.Get('parentName', '');
      BaseName := ArgsObj.Get('baseName', '');
    end;
    Reg := FindRegisteredComp(ClassNameStr);
    if Reg = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Component class "%s" is not registered.', [ClassNameStr]), true));
    end;
    ParentComp := FindComponentInDesign(DesignRoot, DesignOwner, ParentName);
    if ParentComp = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Parent component "%s" not found.', [ParentName]), true));
    end;

    if Assigned(FOnAddComponent) then
    begin
      NewComp := FOnAddComponent(ParentComp, Reg.ComponentClass, Reg.OnCreate, BaseName);
      if NewComp = nil then
      begin
        IsToolError := true;
        Exit(MakeToolTextResult(Format('Editor refused adding %s under %s.', [ClassNameStr, ParentComp.Name]), true));
      end;
    end else
    begin
      NewComp := DefaultAddChildComponent(ParentComp, Reg, DesignOwner, BaseName, ErrMsg);
      if NewComp = nil then
      begin
        IsToolError := true;
        Exit(MakeToolTextResult(ErrMsg, true));
      end;
    end;

    if (ArgsObj <> nil) and (ArgsObj.Find('properties') is TJSONObject) then
    begin
      PropsMap := TJSONObject(ArgsObj.Find('properties'));
      for I := 0 to PropsMap.Count - 1 do
        if not SetSinglePropertyFromJson(NewComp, PropsMap.Names[I], PropsMap.Items[I], ErrMsg) then
        begin
          IsToolError := true;
          Exit(MakeToolTextResult(ErrMsg, true));
        end;
    end;

    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Format('MCP add %s (%s)', [NewComp.Name, NewComp.ClassName]));

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('name', NewComp.Name);
      OutPayload.Add('className', NewComp.ClassName);
      OutPayload.Add('parent', ParentComp.Name);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_delete_component' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;
    CompName := '';
    if ArgsObj <> nil then
      CompName := ArgsObj.Get('name', '');
    if CompName = '' then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Component "name" is required.', true));
    end;
    TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, CompName);
    if TargetComp = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Component "%s" not found.', [CompName]), true));
    end;
    if TargetComp = DesignRoot then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Cannot delete DesignRoot.', true));
    end;
    if (csTransient in TargetComp.ComponentStyle) or
       (csSubComponent in TargetComp.ComponentStyle) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Component "%s" is an internal/subcomponent and cannot be deleted.', [CompName]), true));
    end;

    if Assigned(FOnDeleteComponent) then
    begin
      if not FOnDeleteComponent(TargetComp, ErrMsg) then
      begin
        IsToolError := true;
        Exit(MakeToolTextResult(ErrMsg, true));
      end;
    end else
      FreeAndNil(TargetComp);

    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Format('MCP delete %s', [CompName]));

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('deleted', CompName);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_execute_layout_action' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;
    if (ArgsObj = nil) or (not (ArgsObj.Find('targets') is TJSONArray)) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Missing "targets" component name array.', true));
    end;
    ActionName := LowerCase(Trim(ArgsObj.Get('action', '')));
    GridStep := JsonGetFloat(ArgsObj, 'gridStep', 1.0);
    RadiusVal := JsonGetFloat(ArgsObj, 'radius', 5.0);
    ColumnsCount := Max(1, ArgsObj.Get('columns', 3));
    TargetsArr := TJSONArray(ArgsObj.Find('targets'));

    CompList := TComponentList.Create(false);
    Manip := TCastleTransformManipulate.Create(nil);
    try
      for I := 0 to TargetsArr.Count - 1 do
      begin
        TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, TargetsArr.Strings[I]);
        if TargetComp <> nil then
          CompList.Add(TargetComp);
      end;
      if CompList.Count = 0 then
      begin
        IsToolError := true;
        Exit(MakeToolTextResult('None of the target components were found.', true));
      end;

      if ActionName = 'center_in_parent' then
      begin
        for I := 0 to CompList.Count - 1 do
          if CompList[I] is TCastleUserInterface then
          begin
            UI := TCastleUserInterface(CompList[I]);
            UI.Anchor(hpMiddle, 0);
            UI.Anchor(vpMiddle, 0);
          end;
      end else
      begin
        Manip.SetSelected(CompList);
        if ActionName = 'snap_to_grid' then
        begin
          Manip.TranslateSnap := Max(0.01, GridStep);
          Manip.SnapSelectedToGrid;
        end
        else
        if ActionName = 'reset_transform' then
          Manip.ResetSelectedTransform(true, true, true)
        else
        if ActionName = 'align_x' then
          Manip.AlignSelected(0)
        else
        if ActionName = 'align_y' then
          Manip.AlignSelected(1)
        else
        if ActionName = 'align_z' then
          Manip.AlignSelected(2)
        else
        if ActionName = 'distribute_x' then
          Manip.DistributeSelected(0)
        else
        if ActionName = 'distribute_y' then
          Manip.DistributeSelected(1)
        else
        if ActionName = 'distribute_z' then
          Manip.DistributeSelected(2)
        else
        if ActionName = 'arrange_circle' then
          Manip.ArrangeSelectedInCircle(RadiusVal, 360.0, true)
        else
        if ActionName = 'arrange_grid' then
          Manip.ArrangeSelectedInGrid(ColumnsCount, 0, Vector3(GridStep, 0, GridStep), true)
        else
        begin
          IsToolError := true;
          Exit(MakeToolTextResult('Unknown layout action: ' + ActionName, true));
        end;
      end;

      FStandaloneDesignModified := true;
      if Assigned(FOnAfterModify) then
        FOnAfterModify(Format('MCP layout %s (%d items)', [ActionName, CompList.Count]));

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('action', ActionName);
        OutPayload.Add('affectedCount', CompList.Count);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(Manip);
      FreeAndNil(CompList);
    end;
    Exit;
  end;

  if ToolName = 'cge_undo_redo' then
  begin
    if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    DirectionStr := 'undo';
    if ArgsObj <> nil then
      DirectionStr := LowerCase(Trim(ArgsObj.Get('direction', 'undo')));
    IsRedo := DirectionStr = 'redo';
    if not Assigned(FOnUndoRedo) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Undo/Redo host callback is not attached.', true));
    end;
    if not FOnUndoRedo(IsRedo, UndoDesc) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(Format('Nothing available to %s.', [DirectionStr]), true));
    end;
    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('direction', DirectionStr);
      OutPayload.Add('comment', UndoDesc);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_capture_viewport_screenshot' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    if not Assigned(FOnCaptureScreenshot) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Viewport screenshot callback is not available.', true));
    end;
    ScreenshotImg := FOnCaptureScreenshot();
    if ScreenshotImg = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Viewport OpenGL context is not active or no design is open.', true));
    end;
    PngStream := TMemoryStream.Create;
    try
      SaveImage(ScreenshotImg, 'image/png', PngStream);
      SetLength(EncodedPng, 0);
      if PngStream.Size > 0 then
      begin
        SetString(EncodedPng, PChar(PngStream.Memory), PngStream.Size);
        EncodedPng := EncodeStringBase64(EncodedPng);
      end;
      Result := TJSONObject.Create;
      ContentArr := TJSONArray.Create;
      MetaBlock := TJSONObject.Create;
      MetaBlock.Add('type', 'text');
      MetaBlock.Add('text', Format('Captured viewport screenshot (%dx%d PNG)',
        [ScreenshotImg.Width, ScreenshotImg.Height]));
      ContentArr.Add(MetaBlock);
      ImgBlock := TJSONObject.Create;
      ImgBlock.Add('type', 'image');
      ImgBlock.Add('data', EncodedPng);
      ImgBlock.Add('mimeType', 'image/png');
      ContentArr.Add(ImgBlock);
      Result.Add('content', ContentArr);
    finally
      FreeAndNil(PngStream);
      FreeAndNil(ScreenshotImg);
    end;
    Exit;
  end;

  if ToolName = 'cge_get_build_output' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    MaxLines := 50;
    if ArgsObj <> nil then
      MaxLines := Clamped(ArgsObj.Get('maxLines', 50), 1, 500);
    OutLines := TStringList.Create;
    OutPayload := TJSONObject.Create;
    try
      WarnCount := 0;
      ErrCount := 0;
      if Assigned(FOnGetBuildOutput) then
        FOnGetBuildOutput(MaxLines, OutLines, WarnCount, ErrCount);
      OutPayload.Add('warningsCount', WarnCount);
      OutPayload.Add('errorsCount', ErrCount);
      LinesArr := TJSONArray.Create;
      for I := 0 to OutLines.Count - 1 do
        LinesArr.Add(OutLines[I]);
      OutPayload.Add('lines', LinesArr);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
      FreeAndNil(OutLines);
    end;
    Exit;
  end;

  if ToolName = 'cge_save_design' then
  begin
    if not RequireAutonomy(mamFullControl, Result) then Exit;
    if not Assigned(FOnSaveDesign) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Save design callback is not attached.', true));
    end;
    if not FOnSaveDesign(ErrMsg) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(ErrMsg, true));
    end;
    Exit(MakeToolTextResult('{"saved":true}'));
  end;

  if ToolName = 'cge_run_build_command' then
  begin
    if not RequireAutonomy(mamFullControl, Result) then Exit;
    CmdStr := '';
    if ArgsObj <> nil then
      CmdStr := LowerCase(Trim(ArgsObj.Get('command', '')));
    if not Assigned(FOnRunBuildCommand) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('Build command callback is not attached.', true));
    end;
    if not FOnRunBuildCommand(CmdStr, ErrMsg) then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult(ErrMsg, true));
    end;
    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('command', CmdStr);
      OutPayload.Add('status', ErrMsg);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_list_studios' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    FilterStr := '';
    CatFilter := -1;
    if ArgsObj <> nil then
    begin
      FilterStr := ArgsObj.Get('query', '');
      CatFilter := ArgsObj.Get('category', -1);
    end;
    TStudioHubManager.FilterStudios(CatFilter, FilterStr, StudioMatches);
    OutPayload := TJSONObject.Create;
    ClassesArr := TJSONArray.Create;
    try
      OutPayload.Add('totalCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('matchedCount', Length(StudioMatches));
      for I := 0 to High(StudioMatches) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('studioId', StudioMatches[I].StudioId);
        StudioItemObj.Add('title', StudioMatches[I].Title);
        StudioItemObj.Add('shortBadge', StudioMatches[I].ShortBadge);
        StudioItemObj.Add('category', TStudioHubManager.CategoryDisplayName(StudioMatches[I].Category));
        StudioItemObj.Add('phaseNumber', StudioMatches[I].PhaseNumber);
        StudioItemObj.Add('summary', StudioMatches[I].Summary);
        ClassesArr.Add(StudioItemObj);
      end;
      OutPayload.Add('studios', ClassesArr);
      ClassesArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(ClassesArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_world_readiness' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;
    HealthReport := TStudioHubManager.AuditEntireDesign(DesignRoot, DesignOwner);
    OutPayload := TJSONObject.Create;
    LinesArr := TJSONArray.Create;
    try
      OutPayload.Add('readinessScore', HealthReport.ReadinessScore);
      OutPayload.Add('readinessGrade', HealthReport.ReadinessGrade);
      OutPayload.Add('totalTransforms', HealthReport.TotalTransforms);
      OutPayload.Add('totalUserInterfaces', HealthReport.TotalUserInterfaces);
      OutPayload.Add('totalModernSubsystems', HealthReport.TotalModernSubsystems);
      OutPayload.Add('issuesCount', Length(HealthReport.Issues));
      for I := 0 to High(HealthReport.Issues) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('severityPoints', HealthReport.Issues[I].SeverityPoints);
        StudioItemObj.Add('recommendedStudioId', HealthReport.Issues[I].RecommendedStudioId);
        StudioItemObj.Add('message', HealthReport.Issues[I].MessageText);
        LinesArr.Add(StudioItemObj);
      end;
      OutPayload.Add('issues', LinesArr);
      LinesArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(LinesArr);
      FreeAndNil(OutPayload);
      FreeAndNil(HealthReport);
    end;
    Exit;
  end;

  if ToolName = 'cge_capture_telemetry_trace' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;
    MaxLines := 30;
    IncludeChromeTrace := False;
    if ArgsObj <> nil then
    begin
      MaxLines := EnsureRange(ArgsObj.Get('frames', 30), 1, 120);
      IncludeChromeTrace := ArgsObj.Get('includeChromeTrace', False);
    end;
    TelemetryProf := TTelemetryInsightsProfiler.Create(120);
    OutPayload := TJSONObject.Create;
    try
      TelemetryProf.CaptureLiveHierarchyProfileRun(DesignRoot, DesignOwner, MaxLines);
      TelemetryStats := TelemetryProf.ComputeAggregateStats(16.67);
      OutPayload.Add('capturedFrames', TelemetryStats.CapturedFrames);
      OutPayload.Add('totalSpansRecorded', TelemetryStats.TotalSpansRecorded);
      OutPayload.Add('meanFrameMs', TelemetryStats.MeanFrameMs);
      OutPayload.Add('minFrameMs', TelemetryStats.MinFrameMs);
      OutPayload.Add('maxFrameMs', TelemetryStats.MaxFrameMs);
      OutPayload.Add('p50FrameMs', TelemetryStats.P50FrameMs);
      OutPayload.Add('p95FrameMs', TelemetryStats.P95FrameMs);
      OutPayload.Add('p99FrameMs', TelemetryStats.P99FrameMs);
      OutPayload.Add('hitchSpikeCount', TelemetryStats.HitchSpikeCount);
      OutPayload.Add('topHotspotCategory', TelemetryStats.TopHotspotCategory);
      if IncludeChromeTrace then
        OutPayload.Add('traceEvents', TelemetryProf.ExportChromeTraceEventsArray);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
      FreeAndNil(TelemetryProf);
    end;
    Exit;
  end;

  if ToolName = 'cge_verify_determinism_hash' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;
    MaxLines := 20;
    DetSeed := 20260346;
    if ArgsObj <> nil then
    begin
      MaxLines := EnsureRange(ArgsObj.Get('steps', 20), 1, 240);
      DetSeed := ArgsObj.Get('seed', 20260346);
    end;
    DetSnap := TDeterminismRegressionHarness.CaptureWorldSnapshot(
      DesignRoot, DesignOwner, 'McpBaseline', 0, DetSeed);
    OutPayload := TJSONObject.Create;
    try
      DetAudit := TDeterminismRegressionHarness.VerifyDualRunDeterminism(
        DesignRoot, DesignOwner, MaxLines, 1.0 / 60.0, DetSeed);
      OutPayload.Add('worldHashHex', DetSnap.WorldHashHex);
      OutPayload.Add('bitExactMatch', DetAudit.BitExactMatch);
      OutPayload.Add('runAHashHex', DetAudit.RunAHashHex);
      OutPayload.Add('runBHashHex', DetAudit.RunBHashHex);
      OutPayload.Add('actorsCompared', DetAudit.ActorsCompared);
      OutPayload.Add('driftedActorCount', DetAudit.DriftedActorCount);
      OutPayload.Add('maxPositionDriftMeters', DetAudit.MaxPositionDriftMeters);
      OutPayload.Add('stateRestoredCleanly', DetAudit.StateRestoredCleanly);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
      FreeAndNil(DetSnap);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_package_cook' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;
    CheckDiskUrls := False;
    if ArgsObj <> nil then
      CheckDiskUrls := ArgsObj.Get('checkDiskUrls', False);
    CookRep := TLiveCodingCookBroker.AuditPackageCookReadiness(DesignRoot, DesignOwner, CheckDiskUrls);
    OutPayload := TJSONObject.Create;
    LinesArr := TJSONArray.Create;
    try
      for I := 0 to CookRep.Findings.Count - 1 do
        LinesArr.Add(CookRep.Findings[I]);
      OutPayload.Add('cookReadinessScore', CookRep.CookReadinessScore);
      OutPayload.Add('cookReadyToShip', CookRep.CookReadyToShip);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('totalCookableComponents', CookRep.TotalCookableComponents);
      OutPayload.Add('brokenAssetUrlCount', CookRep.BrokenAssetUrlCount);
      OutPayload.Add('chooserIssueCount', CookRep.ChooserIssueCount);
      OutPayload.Add('invertedSoftBodyCount', CookRep.InvertedSoftBodyCount);
      OutPayload.Add('trafficHazardCount', CookRep.TrafficHazardCount);
      OutPayload.Add('estimatedCookedPayloadKB', CookRep.EstimatedCookedPayloadKB);
      OutPayload.Add('findings', LinesArr);
      LinesArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(LinesArr);
      FreeAndNil(OutPayload);
      FreeAndNil(CookRep);
    end;
    Exit;
  end;

  if ToolName = 'cge_manage_collab_locks' then
  begin
    ActionName := 'list';
    BaseName := '';
    CompName := '';
    CollabLeaseSec := 30.0;
    if ArgsObj <> nil then
    begin
      ActionName := LowerCase(Trim(ArgsObj.Get('action', 'list')));
      BaseName := Trim(ArgsObj.Get('userId', ''));
      CompName := Trim(ArgsObj.Get('subtree', ''));
      CollabLeaseSec := JsonGetFloat(ArgsObj, 'leaseSec', 30.0);
    end;
    if SameText(ActionName, 'list') then
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    ErrMsg := '';
    CollabOk := True;
    if SameText(ActionName, 'acquire') then
      CollabOk := TCollabPresenceBroker.SharedBroker.AcquireSubtreeLock(
        DesignRoot, BaseName, BaseName, CompName, CollabLeaseSec, ErrMsg)
    else if SameText(ActionName, 'release') then
      CollabOk := TCollabPresenceBroker.SharedBroker.ReleaseSubtreeLock(BaseName, CompName)
    else if SameText(ActionName, 'heartbeat') then
      CollabOk := TCollabPresenceBroker.SharedBroker.RenewHeartbeat(BaseName, CompName, CollabLeaseSec)
    else if SameText(ActionName, 'expire') then
      TCollabPresenceBroker.SharedBroker.ExpireStaleLocks;

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    try
      for I := 0 to TCollabPresenceBroker.SharedBroker.ActiveLockCount - 1 do
      begin
        CollabLock := TCollabPresenceBroker.SharedBroker.GetLock(I);
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('lockId', CollabLock.LockId);
        StudioItemObj.Add('userId', CollabLock.UserId);
        StudioItemObj.Add('subtree', CollabLock.SubtreeRootName);
        StudioItemObj.Add('leaseExpiresAtSec', CollabLock.LeaseExpiresAtSec);
        StudioItemObj.Add('heartbeats', CollabLock.HeartbeatCount);
        TargetsArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', CollabOk);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('conflictReason', ErrMsg);
      OutPayload.Add('activeLockCount', TCollabPresenceBroker.SharedBroker.ActiveLockCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('locks', TargetsArr);
      TargetsArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_run_editor_macro' then
  begin
    ActionName := 'status';
    FilterStr := '';
    MacroMult := 1.0;
    if ArgsObj <> nil then
    begin
      ActionName := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      FilterStr := Trim(ArgsObj.Get('targetFilter', ''));
      MacroMult := JsonGetFloat(ArgsObj, 'multiplier', 1.0);
    end;

    if SameText(ActionName, 'status') then
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    CollabOk := True;
    MacroAffected := 0;
    ErrMsg := '';

    if SameText(ActionName, 'clear') then
      TEditorMacroRecorder.SharedRecorder.ClearSteps
    else if SameText(ActionName, 'record_step') then
    begin
      if (ArgsObj = nil) or (not TEditorMacroRecorder.StringToStepKind(
         ArgsObj.Get('stepKind', 'add_translate'), MacroStepKind)) then
      begin
        CollabOk := False;
        ErrMsg := 'INVALID_STEP_KIND';
      end else
        TEditorMacroRecorder.SharedRecorder.RecordStep(
          MacroStepKind,
          FilterStr,
          Vector3(
            JsonGetFloat(ArgsObj, 'vecX', 0.0),
            JsonGetFloat(ArgsObj, 'vecY', 0.0),
            JsonGetFloat(ArgsObj, 'vecZ', 0.0)),
          JsonGetFloat(ArgsObj, 'scalarParam', 0.0),
          ArgsObj.Get('strParam', ''));
    end else if SameText(ActionName, 'import_json') then
    begin
      CollabOk := (ArgsObj <> nil) and
        TEditorMacroRecorder.SharedRecorder.ImportMacroJson(ArgsObj.Get('macroJson', ''));
      if not CollabOk then
        ErrMsg := 'INVALID_MACRO_JSON';
    end else if SameText(ActionName, 'replay') then
    begin
      if DesignRoot = nil then
      begin
        CollabOk := False;
        ErrMsg := 'NO_OPEN_DESIGN';
      end else
      begin
        MacroAffected := TEditorMacroRecorder.SharedRecorder.ReplayMacro(DesignRoot, MacroMult);
        if (MacroAffected > 0) and Assigned(FOnAfterModify) then
          FOnAfterModify(Format('MCP replay macro %s (%d transforms)',
            [TEditorMacroRecorder.SharedRecorder.MacroName, MacroAffected]));
      end;
    end;

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    try
      for I := 0 to TEditorMacroRecorder.SharedRecorder.StepCount - 1 do
      begin
        MacroStepItem := TEditorMacroRecorder.SharedRecorder.GetStep(I);
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('kind', TEditorMacroRecorder.StepKindToString(MacroStepItem.Kind));
        StudioItemObj.Add('targetFilter', MacroStepItem.TargetFilter);
        StudioItemObj.Add('vecX', MacroStepItem.VecParam.X);
        StudioItemObj.Add('vecY', MacroStepItem.VecParam.Y);
        StudioItemObj.Add('vecZ', MacroStepItem.VecParam.Z);
        StudioItemObj.Add('scalarParam', MacroStepItem.ScalarParam);
        StudioItemObj.Add('strParam', MacroStepItem.StrParam);
        TargetsArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', CollabOk);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('errorReason', ErrMsg);
      OutPayload.Add('macroName', TEditorMacroRecorder.SharedRecorder.MacroName);
      OutPayload.Add('stepCount', TEditorMacroRecorder.SharedRecorder.StepCount);
      OutPayload.Add('affectedTransforms', MacroAffected);
      OutPayload.Add('replayCount', TEditorMacroRecorder.SharedRecorder.ReplayCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('macroJson', TEditorMacroRecorder.SharedRecorder.ExportMacroJson);
      OutPayload.Add('steps', TargetsArr);
      TargetsArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_diff_merge_scene' then
  begin
    ActionName := 'status';
    DiffBaseStr := '';
    DiffOursStr := '';
    DiffTheirsStr := '';
    DiffPolicy := mcpPreferOurs;
    if ArgsObj <> nil then
    begin
      ActionName := LowerCase(Trim(ArgsObj.Get('action', 'diff_three_way')));
      DiffBaseStr := ArgsObj.Get('baseJson', '');
      DiffOursStr := ArgsObj.Get('oursJson', '');
      DiffTheirsStr := ArgsObj.Get('theirsJson', '');
      DiffPolicy := TPrefabDiffMergeEngine.StringToPolicy(
        ArgsObj.Get('conflictPolicy', 'prefer_ours'));
    end;

    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);

    if SameText(ActionName, 'capture_base') then
    begin
      TPrefabDiffMergeEngine.SharedEngine.CaptureBaseSnapshotFromComponent(DesignRoot);
      DiffMergeRep := TPrefabDiffMergeEngine.SharedEngine.LastReport;
    end else
    if SameText(ActionName, 'diff_three_way') then
    begin
      if (DiffBaseStr = '') and (TPrefabDiffMergeEngine.SharedEngine.CapturedBaseJson <> '') then
        DiffBaseStr := TPrefabDiffMergeEngine.SharedEngine.CapturedBaseJson;
      if (DiffOursStr = '') and (DesignRoot <> nil) then
        DiffOursStr := ComponentToString(DesignRoot);
      DiffMergeRep := TPrefabDiffMergeEngine.SharedEngine.RunMergeAndStore(
        DiffBaseStr, DiffOursStr, DiffTheirsStr, DiffPolicy);
    end else
      DiffMergeRep := TPrefabDiffMergeEngine.SharedEngine.LastReport;

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    try
      for I := 0 to High(DiffMergeRep.Changes) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('component', DiffMergeRep.Changes[I].ComponentName);
        StudioItemObj.Add('property', DiffMergeRep.Changes[I].PropertyPath);
        StudioItemObj.Add('kind', TPrefabDiffMergeEngine.ChangeKindToString(DiffMergeRep.Changes[I].Kind));
        StudioItemObj.Add('resolved', DiffMergeRep.Changes[I].ResolvedValueJson);
        TargetsArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('policy', TPrefabDiffMergeEngine.PolicyToString(DiffMergeRep.PolicyUsed));
      OutPayload.Add('autoMergedCount', DiffMergeRep.AutoMergedCount);
      OutPayload.Add('conflictCount', DiffMergeRep.ConflictCount);
      OutPayload.Add('addedNodesCount', DiffMergeRep.AddedNodesCount);
      OutPayload.Add('deletedNodesCount', DiffMergeRep.DeletedNodesCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('mergedJson', DiffMergeRep.MergedSceneJson);
      OutPayload.Add('changes', TargetsArr);
      TargetsArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_scene_budget' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ActionName := 'audit_viewport';
    BudgetLimitVal := 8192.0;
    NodeCapVal := 2048.0;
    TreemapW := 640.0;
    TreemapH := 360.0;
    if ArgsObj <> nil then
    begin
      ActionName := ArgsObj.Get('action', 'audit_viewport');
      BudgetLimitVal := JsonGetFloat(ArgsObj, 'budgetLimitKB', 8192.0);
      NodeCapVal := JsonGetFloat(ArgsObj, 'perNodeCapKB', 2048.0);
      TreemapW := JsonGetFloat(ArgsObj, 'canvasWidth', 640.0);
      TreemapH := JsonGetFloat(ArgsObj, 'canvasHeight', 360.0);
    end;
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if SameText(ActionName, 'status') then
      BudgetRep := TSceneBudgetTreemapAnalyzer.SharedAnalyzer.LastReport
    else
      BudgetRep := TSceneBudgetTreemapAnalyzer.SharedAnalyzer.AnalyzeSceneTreemap(
        DesignRoot, BudgetLimitVal, NodeCapVal, TreemapW, TreemapH);

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    try
      for I := 0 to High(BudgetRep.Cells) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('name', BudgetRep.Cells[I].ComponentName);
        StudioItemObj.Add('className', BudgetRep.Cells[I].ComponentClassName);
        StudioItemObj.Add('memoryKB', BudgetRep.Cells[I].EstimatedMemoryKB);
        StudioItemObj.Add('triangles', BudgetRep.Cells[I].EstimatedTriangles);
        StudioItemObj.Add('rectX', BudgetRep.Cells[I].RectX);
        StudioItemObj.Add('rectY', BudgetRep.Cells[I].RectY);
        StudioItemObj.Add('rectW', BudgetRep.Cells[I].RectW);
        StudioItemObj.Add('rectH', BudgetRep.Cells[I].RectH);
        StudioItemObj.Add('overCap', BudgetRep.Cells[I].IsOverNodeCap);
        TargetsArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('totalComponents', BudgetRep.TotalComponents);
      OutPayload.Add('totalEstimatedMemoryKB', BudgetRep.TotalEstimatedMemoryKB);
      OutPayload.Add('totalEstimatedTriangles', BudgetRep.TotalEstimatedTriangles);
      OutPayload.Add('overBudgetNodeCount', BudgetRep.OverBudgetNodeCount);
      OutPayload.Add('worstCellAspectRatio', BudgetRep.WorstCellAspectRatio);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('cells', TargetsArr);
      TargetsArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_optimize_lod_instancing' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ActionName := 'analyze_scene';
    MinBatchInstVal := 2;
    LodFovVal := 60.0;
    LodMinTrisVal := 500;
    if ArgsObj <> nil then
    begin
      ActionName := ArgsObj.Get('action', 'analyze_scene');
      MinBatchInstVal := ArgsObj.Get('minBatchInstances', 2);
      LodFovVal := JsonGetFloat(ArgsObj, 'verticalFovDeg', 60.0);
      LodMinTrisVal := ArgsObj.Get('lodMinTriangles', 500);
    end;
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if SameText(ActionName, 'status') then
      LodInstRep := TLodInstancingOptimizer.SharedOptimizer.LastReport
    else
      LodInstRep := TLodInstancingOptimizer.SharedOptimizer.AnalyzeSceneInstancingAndLod(
        DesignRoot, MinBatchInstVal, LodFovVal, LodMinTrisVal);

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    ClassesArr := TJSONArray.Create;
    try
      for I := 0 to High(LodInstRep.Batches) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('signature', LodInstRep.Batches[I].SignatureKey);
        StudioItemObj.Add('representative', LodInstRep.Batches[I].RepresentativeName);
        StudioItemObj.Add('instances', LodInstRep.Batches[I].InstanceCount);
        StudioItemObj.Add('savedDrawCalls', LodInstRep.Batches[I].SavedDrawCalls);
        TargetsArr.Add(StudioItemObj);
      end;
      for I := 0 to High(LodInstRep.LodPlans) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('archetype', LodInstRep.LodPlans[I].ArchetypeName);
        StudioItemObj.Add('baseTriangles', LodInstRep.LodPlans[I].BaseLod0Triangles);
        StudioItemObj.Add('lod1DistMeters', LodInstRep.LodPlans[I].Tiers[1].EnterDistanceMeters);
        StudioItemObj.Add('lod2DistMeters', LodInstRep.LodPlans[I].Tiers[2].EnterDistanceMeters);
        StudioItemObj.Add('lod3DistMeters', LodInstRep.LodPlans[I].Tiers[3].EnterDistanceMeters);
        ClassesArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('totalTransforms', LodInstRep.TotalAnalyzedTransforms);
      OutPayload.Add('baselineDrawCalls', LodInstRep.BaselineDrawCalls);
      OutPayload.Add('optimizedDrawCalls', LodInstRep.OptimizedDrawCalls);
      OutPayload.Add('savedDrawCalls', LodInstRep.PotentialDrawCallReduction);
      OutPayload.Add('reductionPercent', LodInstRep.ReductionPercent);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('batches', TargetsArr);
      TargetsArr := nil;
      OutPayload.Add('lodPlans', ClassesArr);
      ClassesArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(ClassesArr);
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_overdraw_shaders' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ActionName := 'audit_viewport';
    MaxTransLayersVal := 3;
    AluCapVal := 320;
    if ArgsObj <> nil then
    begin
      ActionName := ArgsObj.Get('action', 'audit_viewport');
      MaxTransLayersVal := ArgsObj.Get('maxTranslucentLayers', 3);
      AluCapVal := ArgsObj.Get('aluHotspotCap', 320);
    end;
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if SameText(ActionName, 'status') then
      OverdrawRep := TShaderComplexityAuditor.SharedAuditor.LastReport
    else
      OverdrawRep := TShaderComplexityAuditor.SharedAuditor.AuditViewportOverdraw(
        DesignRoot, MaxTransLayersVal, AluCapVal);

    OutPayload := TJSONObject.Create;
    TargetsArr := TJSONArray.Create;
    try
      for I := 0 to High(OverdrawRep.Contributors) do
      begin
        StudioItemObj := TJSONObject.Create;
        StudioItemObj.Add('name', OverdrawRep.Contributors[I].ComponentName);
        StudioItemObj.Add('translucent', OverdrawRep.Contributors[I].IsTranslucent);
        StudioItemObj.Add('estimatedAlu', OverdrawRep.Contributors[I].EstimatedAluCost);
        StudioItemObj.Add('coveredTiles', OverdrawRep.Contributors[I].CoveredTileCount);
        StudioItemObj.Add('remediation', OverdrawRep.Contributors[I].RemediationHint);
        TargetsArr.Add(StudioItemObj);
      end;
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionName);
      OutPayload.Add('analyzedLayerCount', OverdrawRep.AnalyzedLayerCount);
      OutPayload.Add('opaqueLayerCount', OverdrawRep.OpaqueLayerCount);
      OutPayload.Add('translucentLayerCount', OverdrawRep.TranslucentLayerCount);
      OutPayload.Add('peakTranslucentOverdraw', OverdrawRep.PeakTranslucentOverdraw);
      OutPayload.Add('peakTileAluInstructions', OverdrawRep.PeakTileAluInstructions);
      OutPayload.Add('averageTileAluInstructions', OverdrawRep.AverageTileAluInstructions);
      OutPayload.Add('hotspotTileCount', OverdrawRep.HotspotTileCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('contributors', TargetsArr);
      TargetsArr := nil;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(TargetsArr);
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_compile_blueprint' then
  begin
    ActionStr := 'status';
    CompName := '';
    BpEventStr := 'begin_play';
    MacroMult := 0.25;
    BpPresetVal := bppPillarRowConstructionAndSpinPickup;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      BpEventStr := Trim(ArgsObj.Get('eventName', 'begin_play'));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.25);
      if SameText(ArgsObj.Get('preset', ''), 'door_timeline') then
        BpPresetVal := bppSlidingDoorTimelineAndGate
      else if SameText(ArgsObj.Get('preset', ''), 'warmup_branch') then
        BpPresetVal := bppPatrolBranchAndLatentDelay;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'run_construction') or
       SameText(ActionStr, 'fire_event') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      BpComp := TBlueprintEditorHelper.SpawnBlueprintPresetInDesign(
        DesignRoot, DesignOwner, BpPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Blueprint');
    end else
      BpComp := TBlueprintEditorHelper.FindBlueprintByName(DesignRoot, DesignOwner, CompName);

    BpErrStr := '';
    if SameText(ActionStr, 'compile') then
      BpAudit := TBlueprintEditorHelper.CompileAllBlueprintsInDesign(DesignRoot, BpErrStr)
    else
    begin
      if (BpComp <> nil) and SameText(ActionStr, 'run_construction') then
        BpComp.RunConstructionScript
      else if (BpComp <> nil) and SameText(ActionStr, 'fire_event') then
      begin
        if SameText(BpEventStr, 'begin_play') then
          BpComp.ExecuteBeginPlay
        else if SameText(BpEventStr, 'tick') then
          BpComp.StepBlueprintTick(MacroMult)
        else if SameText(BpEventStr, 'overlap') then
          BpComp.ExecuteActorBeginOverlap('McpAgent')
        else
          BpComp.ExecuteCustomEvent(BpEventStr);
      end;
      BpAudit := TBlueprintEditorHelper.AuditBlueprintsInDesign(DesignRoot);
    end;

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('blueprintCount', BpAudit.BlueprintCount);
      OutPayload.Add('compiledOkCount', BpAudit.CompiledOkCount);
      OutPayload.Add('errorBlueprintCount', BpAudit.ErrorBlueprintCount);
      OutPayload.Add('totalNodeCount', BpAudit.TotalNodeCount);
      OutPayload.Add('totalVariableCount', BpAudit.TotalVariableCount);
      OutPayload.Add('totalConstructionMeshes', BpAudit.TotalConstructionMeshes);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('compileErrors', BpErrStr);
      if BpComp <> nil then
      begin
        OutPayload.Add('activeBlueprint', BpComp.Name);
        OutPayload.Add('summaryBadge', BpComp.BlueprintSummaryBadge);
        if SameText(ActionStr, 'generate_pascal') then
          OutPayload.Add('pascalUnit', BpComp.GeneratePascalUnit);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_execute_pcg_graph' then
  begin
    ActionStr := 'status';
    CompName := '';
    PcgNodeIdStr := '';
    DetSeed := 4242;
    PcgPresetVal := pgpForestWithRoadClearing;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      PcgNodeIdStr := Trim(ArgsObj.Get('nodeId', ''));
      DetSeed := ArgsObj.Get('seed', 4242);
      if SameText(ArgsObj.Get('preset', ''), 'rock_union') then
        PcgPresetVal := pgpRockOutcropAndShrubUnion
      else if SameText(ArgsObj.Get('preset', ''), 'spline_posts') then
        PcgPresetVal := pgpSplineFenceColonnade;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'execute') or
       SameText(ActionStr, 'reseed') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      PcgComp := TPcgGraphHelper.SpawnPcgPresetInDesign(
        DesignRoot, DesignOwner, PcgPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn PCG Graph');
    end else
      PcgComp := TPcgGraphHelper.FindPcgGraphByName(DesignRoot, DesignOwner, CompName);

    BpErrStr := '';
    if SameText(ActionStr, 'execute') then
      PcgAudit := TPcgGraphHelper.ExecuteAllPcgGraphsInDesign(DesignRoot, BpErrStr)
    else
    begin
      if (PcgComp <> nil) and SameText(ActionStr, 'reseed') then
        PcgComp.GraphSeed := DetSeed;
      PcgAudit := TPcgGraphHelper.AuditPcgGraphsInDesign(DesignRoot);
    end;

    PcgPts := nil;
    if (PcgComp <> nil) and SameText(ActionStr, 'inspect_node') and (PcgNodeIdStr <> '') then
      PcgComp.EvaluateNodeOutput(PcgNodeIdStr, PcgPts);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('graphCount', PcgAudit.GraphCount);
      OutPayload.Add('validGraphCount', PcgAudit.ValidGraphCount);
      OutPayload.Add('errorGraphCount', PcgAudit.ErrorGraphCount);
      OutPayload.Add('totalNodeCount', PcgAudit.TotalNodeCount);
      OutPayload.Add('totalSpawnedInstances', PcgAudit.TotalSpawnedInstances);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('validationErrors', BpErrStr);
      if PcgComp <> nil then
      begin
        OutPayload.Add('activeGraph', PcgComp.Name);
        OutPayload.Add('summaryBadge', PcgComp.PcgSummaryBadge);
        if SameText(ActionStr, 'inspect_node') then
        begin
          OutPayload.Add('inspectedNodeId', PcgNodeIdStr);
          OutPayload.Add('inspectedPointCount', Length(PcgPts));
        end;
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_anim_blueprint' then
  begin
    ActionStr := 'status';
    CompName := '';
    MacroMult := 0.25;
    AnimBpPresetVal := abpLocomotionUpperBodyAimAndFootIk;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.25);
      if SameText(ArgsObj.Get('preset', ''), 'combat_slot') then
        AnimBpPresetVal := abpCombatSlotMontageOverride
      else if SameText(ArgsObj.Get('preset', ''), 'jump_air') then
        AnimBpPresetVal := abpAirborneJumpStateCrossfade;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'step_pose') or
       SameText(ActionStr, 'set_params') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      AnimBpComp := TAnimBlueprintHelper.SpawnAnimBlueprintPresetInDesign(
        DesignRoot, DesignOwner, AnimBpPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn AnimBlueprint');
    end else
      AnimBpComp := TAnimBlueprintHelper.FindAnimBlueprintByName(DesignRoot, DesignOwner, CompName);

    if (AnimBpComp <> nil) and SameText(ActionStr, 'set_params') and (ArgsObj <> nil) then
    begin
      AnimBpComp.SpeedMps := ArgsObj.Get('speedMps', AnimBpComp.SpeedMps);
      AnimBpComp.UpperBodyAimWeight := ArgsObj.Get('upperAimWeight', AnimBpComp.UpperBodyAimWeight);
      AnimBpComp.IsInAir := ArgsObj.Get('isInAir', AnimBpComp.IsInAir);
      AnimBpComp.StepAnimBlueprint(0.0);
    end else if (AnimBpComp <> nil) and SameText(ActionStr, 'step_pose') then
      AnimBpComp.StepAnimBlueprint(MacroMult);

    AnimBpAudit := TAnimBlueprintHelper.AuditAnimBlueprintsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('animBpCount', AnimBpAudit.AnimBpCount);
      OutPayload.Add('validCount', AnimBpAudit.ValidCount);
      OutPayload.Add('errorCount', AnimBpAudit.ErrorCount);
      OutPayload.Add('totalPoseNodeCount', AnimBpAudit.TotalPoseNodeCount);
      OutPayload.Add('totalNotifyTrackCount', AnimBpAudit.TotalNotifyTrackCount);
      OutPayload.Add('totalTriggeredNotifies', AnimBpAudit.TotalTriggeredNotifies);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if AnimBpComp <> nil then
      begin
        OutPayload.Add('activeAnimBlueprint', AnimBpComp.Name);
        OutPayload.Add('activeState', AnimBpComp.ActiveLocomotionState);
        OutPayload.Add('playheadSec', AnimBpComp.PlayheadTimeSec);
        OutPayload.Add('summaryBadge', AnimBpComp.AnimBlueprintSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_tick_behavior_tree' then
  begin
    ActionStr := 'status';
    CompName := '';
    BtKeyStr := 'HasLineOfSight';
    MacroMult := 0.25;
    BtPresetVal := btpTacticalGuardObserverAborts;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      BtKeyStr := Trim(ArgsObj.Get('bbKey', 'HasLineOfSight'));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.25);
      if SameText(ArgsObj.Get('preset', ''), 'simple_parallel') then
        BtPresetVal := btpSimpleParallelSuppressAndMove
      else if SameText(ArgsObj.Get('preset', ''), 'ammo_reload') then
        BtPresetVal := btpAmmoReloadFallbackSequence;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'tick') or
       SameText(ActionStr, 'set_blackboard') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      BtComp := TBehaviorTreeHelper.SpawnBehaviorTreePresetInDesign(
        DesignRoot, DesignOwner, BtPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Behavior Tree');
    end else
      BtComp := TBehaviorTreeHelper.FindBehaviorTreeByName(DesignRoot, DesignOwner, CompName);

    if (BtComp <> nil) and SameText(ActionStr, 'set_blackboard') and (ArgsObj <> nil) then
      BtComp.SetBlackboardBool(BtKeyStr, ArgsObj.Get('bbBool', True))
    else if (BtComp <> nil) and SameText(ActionStr, 'tick') then
      BtComp.TickBehaviorTree(MacroMult);

    BtAudit := TBehaviorTreeHelper.AuditBehaviorTreesInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('treeCount', BtAudit.TreeCount);
      OutPayload.Add('validTreeCount', BtAudit.ValidTreeCount);
      OutPayload.Add('errorTreeCount', BtAudit.ErrorTreeCount);
      OutPayload.Add('totalNodeCount', BtAudit.TotalNodeCount);
      OutPayload.Add('totalBlackboardKeys', BtAudit.TotalBlackboardKeys);
      OutPayload.Add('totalObserverAborts', BtAudit.TotalObserverAborts);
      OutPayload.Add('totalServiceTicks', BtAudit.TotalServiceTicks);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if BtComp <> nil then
      begin
        OutPayload.Add('activeTree', BtComp.Name);
        OutPayload.Add('runningLeafNodeId', BtComp.RunningLeafNodeId);
        OutPayload.Add('summaryBadge', BtComp.BehaviorTreeSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_niagara_stack' then
  begin
    ActionStr := 'status';
    CompName := '';
    NiagModId := '';
    MacroMult := 0.25;
    NiagPresetVal := nspArcaneVortexPortal;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      NiagModId := Trim(ArgsObj.Get('moduleId', ''));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.25);
      if SameText(ArgsObj.Get('preset', ''), 'collision_sparks') then
        NiagPresetVal := nspAnvilSparksCollisionBurst
      else if SameText(ArgsObj.Get('preset', ''), 'campfire_embers') then
        NiagPresetVal := nspCampfireEmberColumn;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'step_sim') or
       SameText(ActionStr, 'toggle_module') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      NiagComp := TNiagaraStackHelper.SpawnNiagaraPresetInDesign(
        DesignRoot, DesignOwner, NiagPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Niagara System');
    end else
      NiagComp := TNiagaraStackHelper.FindNiagaraSystemByName(DesignRoot, DesignOwner, CompName);

    if (NiagComp <> nil) and SameText(ActionStr, 'toggle_module') and (NiagModId <> '') then
      NiagComp.ToggleModuleEnabled(NiagModId)
    else if (NiagComp <> nil) and SameText(ActionStr, 'step_sim') then
      NiagComp.StepSystem(MacroMult);

    NiagAudit := TNiagaraStackHelper.AuditNiagaraSystemsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('systemCount', NiagAudit.SystemCount);
      OutPayload.Add('totalModuleCount', NiagAudit.TotalModuleCount);
      OutPayload.Add('enabledModuleCount', NiagAudit.EnabledModuleCount);
      OutPayload.Add('totalActiveParticles', NiagAudit.TotalActiveParticles);
      OutPayload.Add('totalCollisionEvents', NiagAudit.TotalCollisionEvents);
      OutPayload.Add('totalSubSparksSpawned', NiagAudit.TotalSubSparksSpawned);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if NiagComp <> nil then
      begin
        OutPayload.Add('activeSystem', NiagComp.Name);
        OutPayload.Add('summaryBadge', NiagComp.NiagaraSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_animate_umg_widget' then
  begin
    ActionStr := 'status';
    CompName := '';
    UmgClipStr := 'Anim_ModalOpen';
    UmgTimeVal := 0.30;
    UmgPresetVal := uwapModalPopupSlideBounceAndFade;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      UmgClipStr := Trim(ArgsObj.Get('clipName', 'Anim_ModalOpen'));
      UmgTimeVal := JsonGetFloat(ArgsObj, 'timeSec', 0.30);
      if SameText(ArgsObj.Get('preset', ''), 'hud_damage') then
        UmgPresetVal := uwapHudDamageToastAndHealthFlash
      else if SameText(ArgsObj.Get('preset', ''), 'boss_banner') then
        UmgPresetVal := uwapBossHealthBannerStretchReveal;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'play_clip') or
       SameText(ActionStr, 'scrub') or SameText(ActionStr, 'fire_event') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      UmgComp := TWidgetAnimHelper.SpawnWidgetAnimPresetInDesign(
        DesignRoot, DesignOwner, UmgPresetVal);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn UMG Widget Animator');
    end else
      UmgComp := TWidgetAnimHelper.FindWidgetAnimatorByName(DesignRoot, DesignOwner, CompName);

    if (UmgComp <> nil) and SameText(ActionStr, 'play_clip') then
      UmgComp.PlayAnimation(UmgClipStr, upmForward, 1, 1.0)
    else if (UmgComp <> nil) and SameText(ActionStr, 'scrub') then
      UmgComp.ScrubTimeline(UmgTimeVal)
    else if (UmgComp <> nil) and SameText(ActionStr, 'fire_event') then
      UmgComp.FireUiEvent('', uetOnShow);

    UmgAudit := TWidgetAnimHelper.AuditWidgetAnimatorsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('animatorCount', UmgAudit.AnimatorCount);
      OutPayload.Add('slotCount', UmgAudit.SlotCount);
      OutPayload.Add('clipCount', UmgAudit.ClipCount);
      OutPayload.Add('trackCount', UmgAudit.TrackCount);
      OutPayload.Add('keyframeCount', UmgAudit.KeyframeCount);
      OutPayload.Add('bindingCount', UmgAudit.BindingCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if UmgComp <> nil then
      begin
        OutPayload.Add('activeAnimator', UmgComp.Name);
        OutPayload.Add('currentTimeSec', UmgComp.CurrentTimeSec);
        OutPayload.Add('summaryBadge', UmgComp.WidgetAnimSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_retarget_ik_skeleton' then
  begin
    ActionStr := 'status';
    CompName := '';
    MacroMult := 0.25;
    IkRtgPresetVal := irpMannequinToCompactAPose;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.25);
      if SameText(ArgsObj.Get('preset', ''), 'brute_ogre') then
        IkRtgPresetVal := irpMannequinToBruteOgre
      else if SameText(ArgsObj.Get('preset', ''), 'two_hand_ik') then
        IkRtgPresetVal := irpTwoHandedGripIkRetarget;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'step_walk') or
       SameText(ActionStr, 'toggle_ref_delta') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      IkRtgComp := TIkRetargeterHelper.SpawnIkRetargetPresetInDesign(
        DesignRoot, DesignOwner, IkRtgPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Skeletal IK Retargeter');
    end else
      IkRtgComp := TIkRetargeterHelper.FindIkRetargeterByName(DesignRoot, DesignOwner, CompName);

    if (IkRtgComp <> nil) and SameText(ActionStr, 'step_walk') then
      IkRtgComp.StepRetargeter(MacroMult)
    else if (IkRtgComp <> nil) and SameText(ActionStr, 'toggle_ref_delta') then
      IkRtgComp.CompensateRefPoseDelta := not IkRtgComp.CompensateRefPoseDelta;

    IkRtgAudit := TIkRetargeterHelper.AuditIkRetargetersInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('retargeterCount', IkRtgAudit.RetargeterCount);
      OutPayload.Add('totalMappedChains', IkRtgAudit.TotalMappedChains);
      OutPayload.Add('ikEnabledChainCount', IkRtgAudit.IkEnabledChainCount);
      OutPayload.Add('refDeltaCompensatedCount', IkRtgAudit.RefDeltaCompensatedCount);
      OutPayload.Add('maxLimbLengthErrorMeters', IkRtgAudit.MaxLimbLengthErrorMeters);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if IkRtgComp <> nil then
      begin
        OutPayload.Add('activeRetargeter', IkRtgComp.Name);
        OutPayload.Add('scaleRatio', IkRtgComp.PelvisHeightScaleRatio);
        OutPayload.Add('summaryBadge', IkRtgComp.IkRetargetSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_physics_asset' then
  begin
    ActionStr := 'status';
    CompName := '';
    PhAtBodyStr := 'LowerArm_L';
    MacroMult := 0.04;
    PhAtPresetVal := papHumanoidRagdoll11Bodies;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      PhAtBodyStr := Trim(ArgsObj.Get('bodyName', 'LowerArm_L'));
      MacroMult := JsonGetFloat(ArgsObj, 'deltaSec', 0.04);
      if SameText(ArgsObj.Get('preset', ''), 'pinned_test') then
        PhAtPresetVal := papKinematicPinnedUpperBodyTest
      else if SameText(ArgsObj.Get('preset', ''), 'heavy_brute') then
        PhAtPresetVal := papHeavyArmoredBruteRagdoll;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'step_sim') or
       SameText(ActionStr, 'poke_body') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      PhAtComp := TPhysicsAssetHelper.SpawnPhysicsAssetPresetInDesign(
        DesignRoot, DesignOwner, PhAtPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Physics Asset (PhAT)');
    end else
      PhAtComp := TPhysicsAssetHelper.FindPhysicsAssetByName(DesignRoot, DesignOwner, CompName);

    if (PhAtComp <> nil) and SameText(ActionStr, 'poke_body') then
    begin
      PhAtComp.ApplyPokeImpulse(PhAtBodyStr, Vector3(28.0, 12.0, 8.0));
      PhAtComp.StepSimulation(MacroMult);
    end else if (PhAtComp <> nil) and SameText(ActionStr, 'step_sim') then
      PhAtComp.StepSimulation(MacroMult);

    PhAtAudit := TPhysicsAssetHelper.AuditPhysicsAssetsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('assetCount', PhAtAudit.AssetCount);
      OutPayload.Add('totalBodies', PhAtAudit.TotalBodies);
      OutPayload.Add('totalConstraints', PhAtAudit.TotalConstraints);
      OutPayload.Add('totalDisabledPairs', PhAtAudit.TotalDisabledPairs);
      OutPayload.Add('totalMassKg', PhAtAudit.TotalMassKg);
      OutPayload.Add('maxConeViolationDeg', PhAtAudit.MaxConeViolationDeg);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if PhAtComp <> nil then
      begin
        OutPayload.Add('activeAsset', PhAtComp.Name);
        OutPayload.Add('pokeImpulseCount', PhAtComp.PokeImpulseCount);
        OutPayload.Add('summaryBadge', PhAtComp.PhAtSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_unwrap_pack_uvs' then
  begin
    ActionStr := 'status';
    CompName := '';
    UvPresetVal := umpArchitecturalCrate6Islands;
    UvProjVal := upmBox6FaceTriplanar;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      if SameText(ArgsObj.Get('preset', ''), 'cylindrical_column') then
        UvPresetVal := umpCylindricalColumnSeamUnwrap
      else if SameText(ArgsObj.Get('preset', ''), 'overlap_demo') then
        UvPresetVal := umpOverlappingStackedUvRepairDemo;

      if SameText(ArgsObj.Get('projection', ''), 'cylindrical') then
        UvProjVal := upmCylindricalSeam
      else if SameText(ArgsObj.Get('projection', ''), 'planar') then
        UvProjVal := upmPlanarTopXZ
      else if SameText(ArgsObj.Get('projection', ''), 'conformal') then
        UvProjVal := upmConformalSeamRelax;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'unwrap_pack') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      UvComp := TUvEditorHelper.SpawnUvMeshPresetInDesign(
        DesignRoot, DesignOwner, UvPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn UV Editor Mesh');
    end else
      UvComp := TUvEditorHelper.FindUvMeshByName(DesignRoot, DesignOwner, CompName);

    if (UvComp <> nil) and SameText(ActionStr, 'unwrap_pack') then
      UvComp.AutoUnwrapAndPack(UvProjVal);

    UvAudit := TUvEditorHelper.AuditUvMeshesInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('meshCount', UvAudit.MeshCount);
      OutPayload.Add('totalTriangles', UvAudit.TotalTriangles);
      OutPayload.Add('totalIslands', UvAudit.TotalIslands);
      OutPayload.Add('totalOverlappingPairs', UvAudit.TotalOverlappingPairs);
      OutPayload.Add('totalInvertedTriangles', UvAudit.TotalInvertedTriangles);
      OutPayload.Add('avgCoveragePercent', UvAudit.AvgCoveragePercent);
      OutPayload.Add('avgTexelsPerMeter', UvAudit.AvgTexelsPerMeter);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if UvComp <> nil then
      begin
        OutPayload.Add('activeMesh', UvComp.Name);
        OutPayload.Add('summaryBadge', UvComp.UvSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_manage_ofpa_actors' then
  begin
    ActionStr := 'status';
    CompName := '';
    LiPresetVal := lipMedievalWatchtower10Actors;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      if SameText(ArgsObj.Get('preset', ''), 'cyber_street') then
        LiPresetVal := lipCyberpunkStreetBlock12Actors
      else if SameText(ArgsObj.Get('preset', ''), 'dungeon_room') then
        LiPresetVal := lipDungeonRoomModular8Actors;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'edit_in_place') or
       SameText(ActionStr, 'commit_sync') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      LiComp := TLevelInstanceHelper.SpawnLevelInstancePresetInDesign(
        DesignRoot, DesignOwner, LiPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Level Instance');
    end else
      LiComp := TLevelInstanceHelper.FindLevelInstanceByName(DesignRoot, DesignOwner, CompName);

    if (LiComp <> nil) and SameText(ActionStr, 'edit_in_place') then
      LiComp.BeginEditInPlace
    else if (LiComp <> nil) and SameText(ActionStr, 'commit_sync') then
    begin
      if LiComp.CommitInPlaceEdits then
        TLevelInstanceHelper.SyncSiblingInstancesInDesign(DesignRoot, LiComp);
    end;

    LiAudit := TLevelInstanceHelper.AuditLevelInstancesInDesign(DesignRoot);
    OfpaRepo := TLevelInstanceHelper.ExportDesignToOfpaRepo(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('levelInstanceCount', LiAudit.LevelInstanceCount);
      OutPayload.Add('totalSubActors', LiAudit.TotalSubActors);
      OutPayload.Add('totalPackedBatches', LiAudit.TotalPackedBatches);
      OutPayload.Add('ofpaActorFileCount', Length(OfpaRepo));
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if LiComp <> nil then
      begin
        OutPayload.Add('activeLevelInstance', LiComp.Name);
        OutPayload.Add('drawCallReductionPercent', LiComp.DrawCallReductionPercent);
        OutPayload.Add('summaryBadge', LiComp.LevelInstanceSummaryBadge);
      end;
      if SameText(ActionStr, 'export_ofpa') then
      begin
        OfpaArr := TJSONArray.Create;
        for I := 0 to High(OfpaRepo) do
        begin
          OfpaObj := TJSONObject.Create;
          OfpaObj.Add('actorName', OfpaRepo[I].ActorName);
          OfpaObj.Add('relativePath', OfpaRepo[I].RelativeOfpaPath);
          OfpaObj.Add('contentHash', OfpaRepo[I].ContentHashHex);
          OfpaArr.Add(OfpaObj);
        end;
        OutPayload.Add('ofpaManifest', OfpaArr);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_override_material_instance' then
  begin
    ActionStr := 'status';
    CompName := '';
    MiParamStr := 'Roughness';
    MiScalarVal := 0.25;
    MpcPresetVal := mpcpMonsoonRainStorm;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      MiParamStr := Trim(ArgsObj.Get('paramName', 'Roughness'));
      MiScalarVal := JsonGetFloat(ArgsObj, 'scalarValue', 0.25);
      if SameText(ArgsObj.Get('mpcPreset', ''), 'dry_noon') then
        MpcPresetVal := mpcpClearNoonDry
      else if SameText(ArgsObj.Get('mpcPreset', ''), 'blizzard_snow') then
        MpcPresetVal := mpcpBlizzardSnowline
      else if SameText(ArgsObj.Get('mpcPreset', ''), 'neon_night') then
        MpcPresetVal := mpcpCyberpunkNeonNight;
    end;

    if SameText(ActionStr, 'spawn_showcase') or SameText(ActionStr, 'override_scalar') or
       SameText(ActionStr, 'reset_overrides') or SameText(ActionStr, 'broadcast_mpc') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    MpcComp := TMaterialInstanceHelper.FindFirstMpc(DesignRoot);
    if SameText(ActionStr, 'spawn_showcase') then
    begin
      TMaterialInstanceHelper.SpawnParentChildMpcShowcaseInDesign(
        DesignRoot, DesignOwner, MpcComp, MiParentOut, MiChildOut);
      MiComp := MiChildOut;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Material Instance + MPC Showcase');
    end else
      MiComp := TMaterialInstanceHelper.FindMaterialInstanceByName(DesignRoot, DesignOwner, CompName);

    if (MiComp <> nil) and SameText(ActionStr, 'override_scalar') then
    begin
      MiComp.SetScalarParameterValue(MiParamStr, MiScalarVal);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Override Material Instance Scalar ' + MiParamStr);
    end else
    if (MiComp <> nil) and SameText(ActionStr, 'reset_overrides') then
    begin
      MiComp.ResetAllOverrides;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Reset Material Instance Overrides');
    end else
    if SameText(ActionStr, 'broadcast_mpc') then
    begin
      TMaterialInstanceHelper.BroadcastMpcPresetInDesign(DesignRoot, MpcPresetVal);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Broadcast MPC Preset');
    end;

    MiAudit := TMaterialInstanceHelper.AuditMaterialInstancesInDesign(DesignRoot);
    MpcComp := TMaterialInstanceHelper.FindFirstMpc(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('materialInstanceCount', MiAudit.MaterialInstanceCount);
      OutPayload.Add('parentLinkedInstanceCount', MiAudit.ParentLinkedInstanceCount);
      OutPayload.Add('mpcCount', MiAudit.MpcCount);
      OutPayload.Add('totalOverriddenSlots', MiAudit.TotalOverriddenSlots);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if MiComp <> nil then
      begin
        MiSurf := MiComp.EvaluateEffectiveSurface(MpcComp);
        OutPayload.Add('activeMaterialInstance', MiComp.Name);
        OutPayload.Add('hierarchyChain', MiComp.HierarchyChainString);
        OutPayload.Add('finalRoughness', MiSurf.FinalRoughness);
        OutPayload.Add('finalMetallic', MiSurf.FinalMetallic);
        OutPayload.Add('shaderPermutationsCompiled', MiSurf.ShaderPermutationsCompiled);
        OutPayload.Add('summaryBadge', MiComp.MaterialInstanceSummaryBadge);
      end;
      if MpcComp <> nil then
      begin
        OutPayload.Add('mpcCollectionKey', MpcComp.CollectionKey);
        OutPayload.Add('globalWetness', MpcComp.GlobalWetness);
        OutPayload.Add('snowCoverage', MpcComp.SnowCoverage);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_edit_mesh_sockets_collision' then
  begin
    ActionStr := 'status';
    CompName := '';
    MeshPresetVal := mepGothicArchwayConcave3Hulls;
    MeshMaxHulls := 3;
    MeshSockStr := '';
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      MeshMaxHulls := ArgsObj.Get('maxHulls', 3);
      MeshSockStr := Trim(ArgsObj.Get('socketName', ''));
      if SameText(ArgsObj.Get('preset', ''), 'halberd') then
        MeshPresetVal := mepSkeletalHalberdWeapon4Sockets
      else if SameText(ArgsObj.Get('preset', ''), 'turret') then
        MeshPresetVal := mepSciFiDefenseTurretMultiPart;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'decompose_convex') or
       SameText(ActionStr, 'attach_socket_prop') or SameText(ActionStr, 'recompute_tangents') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      MeshComp := TMeshEditorHelper.SpawnMeshEditorPresetInDesign(
        DesignRoot, DesignOwner, MeshPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Mesh Editor Asset');
    end else
      MeshComp := TMeshEditorHelper.FindMeshEditorAssetByName(DesignRoot, DesignOwner, CompName);

    if (MeshComp <> nil) and SameText(ActionStr, 'decompose_convex') then
    begin
      MeshComp.GenerateAutoConvexCollision(MeshMaxHulls, kdm18DopBeveled, 20);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Decompose Auto-Convex Hulls');
    end else
    if (MeshComp <> nil) and SameText(ActionStr, 'attach_socket_prop') then
    begin
      if (MeshSockStr = '') and (Length(MeshComp.Sockets) > 0) then
        MeshSockStr := MeshComp.Sockets[0].SocketName;
      TMeshEditorHelper.SpawnPreviewPropOnSocket(MeshComp, DesignOwner, MeshSockStr);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Attach Prop to Socket ' + MeshSockStr);
    end else
    if (MeshComp <> nil) and SameText(ActionStr, 'recompute_tangents') then
    begin
      MeshComp.RecomputeNormalsAndMikkTangents(60.0);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Recompute MikkTSpace Tangents');
    end;

    MeshAudit := TMeshEditorHelper.AuditMeshAssetsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('meshAssetCount', MeshAudit.MeshAssetCount);
      OutPayload.Add('skeletalMeshCount', MeshAudit.SkeletalMeshCount);
      OutPayload.Add('totalSocketCount', MeshAudit.TotalSocketCount);
      OutPayload.Add('totalConvexHullCount', MeshAudit.TotalConvexHullCount);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if MeshComp <> nil then
      begin
        TanAuditRes := MeshComp.LastTangentAudit;
        OutPayload.Add('activeMeshAsset', MeshComp.Name);
        OutPayload.Add('convexHullCount', Length(MeshComp.ConvexHulls));
        OutPayload.Add('socketCount', Length(MeshComp.Sockets));
        OutPayload.Add('centerOpeningClear',
          not MeshComp.PointHitsAnyConvexHull(Vector3(0.0, 1.2, 0.0)));
        OutPayload.Add('nonOrthogonalTangents', TanAuditRes.NonOrthogonalTangentCount);
        OutPayload.Add('summaryBadge', MeshComp.MeshEditorSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_build_recast_navmesh' then
  begin
    ActionStr := 'status';
    CompName := '';
    RecastPresetVal := rnpTwoStoryBridgeAndStairs;
    RecastAgentH := 1.80;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      RecastAgentH := JsonGetFloat(ArgsObj, 'agentHeight', 1.80);
      if SameText(ArgsObj.Get('preset', ''), 'dungeon_keep') then
        RecastPresetVal := rnpMultiFloorDungeonKeep
      else if SameText(ArgsObj.Get('preset', ''), 'canyon_parkour') then
        RecastPresetVal := rnpSteepCanyonParkourLinks;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'build_navmesh') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      RecastComp := TRecastNavMeshHelper.SpawnRecastPresetInDesign(
        DesignRoot, DesignOwner, RecastPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn 3D Recast NavMesh Volume');
    end else
      RecastComp := TRecastNavMeshHelper.FindRecastNavMeshByName(DesignRoot, DesignOwner, CompName);

    if (RecastComp <> nil) and SameText(ActionStr, 'build_navmesh') then
    begin
      RecastComp.AgentHeight := RecastAgentH;
      RecastComp.BuildPolygonalNavMesh;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Rebuild 3D Recast NavMesh');
    end else
    if (RecastComp <> nil) and SameText(ActionStr, 'find_path') then
    begin
      RecastPathRes := RecastComp.FindPath3D(
        Vector3(6.5, 0.0, -2.5), Vector3(8.2, 3.0, 2.6));
      if not RecastPathRes.Found then ;
    end;

    RecastAudit := TRecastNavMeshHelper.AuditRecastNavMeshesInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('navVolumeCount', RecastAudit.NavVolumeCount);
      OutPayload.Add('totalPolys', RecastAudit.TotalPolys);
      OutPayload.Add('totalNavTriangles', RecastAudit.TotalNavTriangles);
      OutPayload.Add('totalNavLinks', RecastAudit.TotalNavLinks);
      OutPayload.Add('totalStackedFloorPairs', RecastAudit.TotalStackedFloorPairs);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if RecastComp <> nil then
      begin
        OutPayload.Add('activeNavVolume', RecastComp.Name);
        OutPayload.Add('polyCount', Length(RecastComp.Polys));
        OutPayload.Add('stackedFloorPairs', RecastComp.CountStackedMultiFloorPairs);
        OutPayload.Add('pathFound', RecastComp.LastPath.Found);
        OutPayload.Add('pathDistanceM', RecastComp.LastPath.TotalDistanceM);
        OutPayload.Add('pathUsedLinks', RecastComp.LastPath.UsedLinkCount);
        OutPayload.Add('summaryBadge', RecastComp.RecastSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  Handled := false;
end;

function TCastleMcpServer.ExecuteMcpToolBatch2(const ToolName: String;
  const ArgsObj: TJSONObject; out IsToolError, Handled: Boolean): TJSONObject;

  function RequireAutonomy(const MinMode: TMcpAutonomyMode;
    out DeniedResult: TJSONObject): Boolean;
  begin
    Result := Ord(FAutonomyMode) >= Ord(MinMode);
    if not Result then
    begin
      IsToolError := true;
      DeniedResult := MakeToolTextResult(Format(
        'Tool "%s" requires autonomy mode "%s", but current mode is "%s".',
        [ToolName, McpAutonomyModeToString(MinMode), McpAutonomyModeToString(FAutonomyMode)]),
        true);
    end;
  end;

var
  DesignRoot, DesignOwner, TargetComp: TComponent;
  DesignUrl, CompName: String;
  DesignModified: Boolean;
  OutPayload: TJSONObject;
  ActionStr: String;
  LandAudit: TLandscapeSceneAudit;
  LandComp: TCastleLandscapeLayerTerrain;
  LandPresetVal: TLandscapeLayerPreset;
  LandLayerStr: String;
  LandVisVal: Boolean;
  LandOpVal: Single;
  BpScsAudit: TBlueprintScsSceneAudit;
  BpScsComp, BpBaseOut, BpChildOut: TCastleBlueprintScsActor;
  BpBoomLen: Single;
  VpAudit: TVertexPaintSceneAudit;
  VpComp: TCastleVertexPaintMesh;
  VpPresetVal: TVertexPaintPreset;
  VpChanStr: String;
  VpMask: TVertexPaintChannelMask;
  VpCol4: TVector4;
  VpRadius, VpStrength: Single;
  VpAffected: Integer;
  TakeAudit: TTakeRecorderSceneAudit;
  TakeComp: TCastleTakeRecorder;
  TakePresetVal: TTakeRecorderPreset;
  TakePosTol: Single;
  IchgAudit: TInterchangeSceneAudit;
  IchgComp: TCastleInterchangePipeline;
  IchgPresetVal: TInterchangePipelinePreset;
  IchgSlotStr, IchgMiUrl: String;
  LmAudit: TLightmassSceneAudit;
  LmComp: TCastleLightmassBaker;
  LmPresetVal: TLightmassBakePreset;
  LmBounces: Integer;
  RcAudit: TRemoteControlSceneAudit;
  RcComp: TCastleRemoteControlPreset;
  RcPresetVal: TRemoteControlPresetKind;
  RcIdStr: String;
  RcVal: Single;
  RcLocked: Boolean;
  WS: TDockableWorkspaceManager;
  WsPresetVal: TWorkspaceLayoutPreset;
  WsStudioId, WsLayoutName, WsPresetStr: String;
  WsPinned: Boolean;
  SubVpRig: TSubEditorPreviewSceneRig;
  SubVpShapeStr, SubVpModeStr: String;
  SubVpEnvDelta: Single;
  SkinScene: TCastleScene;
  SkinRep: TGltfSkinInspectionReport;
  SkinBind: TGltfSkinBindSummary;
  SkinScaleVal: Single;
  MeshBufScene: TCastleScene;
  MeshBufRep: TX3DMeshBufferReport;
  MeshBufBind: TX3DMeshBufferBindSummary;
  GlslHandle: TCompiledGlslEffectHandle;
  GlslSrcStr: String;
  GlslSrcKind: TGlslCodegenSourceKind;
  GlslRep: TGlslCodegenReport;
  PieSess: TPieLiveGraphDebuggerSession;
  PieFilterStr: String;
  PieDtVal: Single;
  PieAttachedCnt: Integer;
  GpuBatchHandle: TGpuInstancedBatchHandle;
  GpuDomStr: String;
  GpuDomain: TGpuBatchSourceDomain;
  GpuWindVal: Single;
  GpuRep: TGpuBatchTelemetryReport;
  GpuNiagHandle: TGpuNiagaraRendererHandle;
  GpuNiagPresetStr, GpuNiagModeStr: String;
  GpuNiagPreset: TNiagaraSystemPreset;
  GpuNiagMode: TGpuNiagaraRenderMode;
  GpuNiagSubUv, GpuNiagWarmup: Integer;
  GpuNiagRep: TNiagaraGpuStreamReport;
  RefViewReg: TAssetReferenceRegistry;
  RefViewSnap: TReferenceViewerSnapshot;
  RefViewRoute: TAssetDoubleClickRouteResult;
  RefFocusStr, RefDataDirStr: String;
  RefDepthVal: Integer;
  RefDoRoute: Boolean;
  RhiSess: TRhiComputeBridgeSession;
  RhiKernelStr: String;
  RhiKernel: TRhiComputeKernelKind;
  RhiSpawnScene: Boolean;
  RhiRep: TRhiComputeDispatchReport;
  MrqQueue: TMovieRenderQueueManager;
  MrqPresetStr: String;
  MrqJobIdx, MrqFrameVal: Integer;
  MrqRep: TMrqExecutionReport;
  VsmMgr: TVirtualShadowMapManager;
  VsmMoveActors: Boolean;
  VsmSunDeg: Single;
  VsmRep: TVsmTelemetryReport;
  BiomeGen: TPcgBiomeCoreGenerator;
  BiomeSeedVal: Integer;
  BiomeEcoScale: Single;
  BiomeEnable4m: Boolean;
  BiomeRep: TPcgBiomeCoreReport;
  CvdRec: TChaosVisualDebuggerRecorder;
  CvdFrameIdx: Integer;
  CvdShowSq: Boolean;
  CvdSum: TCvdTraceSummaryReport;
  MhSolver: TMetaHumanRigLogicSolver;
  MhPresetStr: String;
  MhShowWrinkle: Boolean;
  MhRep: TMetaHumanRigLogicReport;
  ModRigAsm: TModularControlRigAssembler;
  ModRigArchStr: String;
  ModRigFootRoll: Single;
  ModRigRep: TModularControlRigReport;
  GCamEval: TGameplayCameraSystemEvaluator;
  GCamModeStr: String;
  GCamWall: Boolean;
  GCamRep: TGameplayCameraEvalReport;
  ZenProf: TZenDdcIoStoreProfiler;
  ZenModeStr: String;
  ZenDedup: Boolean;
  ZenRep: TZenDdcIoStoreReport;
  PixSess: TPixelStreaming2Session;
  PixProfStr: String;
  PixU, PixV: Single;
  PixRep: TPixelStreaming2Report;
  FuncRunner: TFunctionalTestFrontendRunner;
  FuncInjectReg: Boolean;
  FuncTol: Single;
  FuncRep: TFunctionalTestSuiteReport;
  DfEval: TDataflowFractureEvaluator;
  DfPatStr: String;
  DfStrain, DfExplode: Single;
  DfRep: TDataflowFractureReport;
  ClothTailor: TChaosClothPanelTailor;
  ClothFabStr: String;
  ClothWind: Single;
  ClothRep: TChaosClothTailorReport;
  NanTessEval: TNaniteTessellationEvaluator;
  NanSurfStr: String;
  NanEdgePx, NanMagCm: Single;
  NanTessRep: TNaniteTessellationReport;
  HetMarch: THeterogeneousVolumeMarcher;
  HetPresStr: String;
  HetKelvin: Single;
  HetRep: THeterogeneousVolumeReport;
  MlDefEval: TSkeletalMlDeformerEvaluator;
  MlKernStr: String;
  MlFlexDeg: Single;
  MlDefRep: TSkeletalMlDeformerReport;
  NDispCfg: TNDisplayIcvfxConfigurator;
  NDispYaw: Single;
  NDispChroma: Boolean;
  NDispRep: TNDisplayIcvfxReport;
  DmxPatch: TDmxLightingConsolePatcher;
  DmxCueStr: String;
  DmxDim: Single;
  DmxRep: TDmxUniversePatchReport;
  ZoneSim: TZoneGraphSmartObjectSimulator;
  ZoneModeStr: String;
  ZoneSimT: Single;
  ZoneRep: TZoneGraphSmartObjectReport;
  WpAud: TWorldPartition2dGridAuditor;
  WpLayerStr: String;
  WpPin: Boolean;
  WpRange: Single;
  WpRep: TWp2dGridAuditReport;

  function RequireOpenDesign(const RequiredMode: TMcpAutonomyMode; out ErrRes: TJSONObject): Boolean;
  begin
    if not RequireAutonomy(RequiredMode, ErrRes) then
      Exit(False);
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      ErrRes := MakeToolTextResult('No design is currently open.', true);
      Exit(False);
    end;
    Result := True;
  end;

  procedure MarkDesignModified(const Summary: String);
  begin
    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Summary);
  end;

begin
  Result := nil;
  IsToolError := false;
  Handled := true;

  if ToolName = 'cge_carve_landscape_layer_spline' then
  begin
    ActionStr := 'status';
    CompName := '';
    LandPresetVal := llpAlpinePassSwitchbackRoadAndRiver;
    LandLayerStr := '02_LandscapeSplines';
    LandVisVal := True;
    LandOpVal := 1.0;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      LandLayerStr := Trim(ArgsObj.Get('layerName', '02_LandscapeSplines'));
      LandVisVal := ArgsObj.Get('visible', True);
      LandOpVal := JsonGetFloat(ArgsObj, 'opacity', 1.0);
      if SameText(ArgsObj.Get('preset', ''), 'desert_causeway') then
        LandPresetVal := llpDesertCanyonHighwayCauseway
      else if SameText(ArgsObj.Get('preset', ''), 'citadel_moat') then
        LandPresetVal := llpMedievalMoatAndCastleApproach;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'set_layer_visible') or
       SameText(ActionStr, 'set_layer_opacity') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      LandComp := TLandscapeLayersHelper.SpawnLandscapePresetInDesign(
        DesignRoot, DesignOwner, LandPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Landscape Edit Layers & Splines');
    end else
      LandComp := TLandscapeLayersHelper.FindLandscapeByName(DesignRoot, DesignOwner, CompName);

    if (LandComp <> nil) and SameText(ActionStr, 'set_layer_visible') then
    begin
      LandComp.SetLayerVisible(LandLayerStr, LandVisVal);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Set Landscape Layer Visibility ' + LandLayerStr);
    end else
    if (LandComp <> nil) and SameText(ActionStr, 'set_layer_opacity') then
    begin
      LandComp.SetLayerOpacity(LandLayerStr, LandOpVal);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Set Landscape Layer Opacity ' + LandLayerStr);
    end;

    LandAudit := TLandscapeLayersHelper.AuditLandscapesInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('landscapeCount', LandAudit.LandscapeCount);
      OutPayload.Add('totalEditLayers', LandAudit.TotalEditLayers);
      OutPayload.Add('totalSplines', LandAudit.TotalSplines);
      OutPayload.Add('totalCutVolumeM3', LandAudit.TotalCutVolumeM3);
      OutPayload.Add('totalFillVolumeM3', LandAudit.TotalFillVolumeM3);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if LandComp <> nil then
      begin
        OutPayload.Add('activeLandscape', LandComp.Name);
        OutPayload.Add('activeLayerCount', LandComp.Metrics.ActiveLayerCount);
        OutPayload.Add('cutVolumeM3', LandComp.Metrics.CutExcavatedVolumeM3);
        OutPayload.Add('fillVolumeM3', LandComp.Metrics.FillEmbankmentVolumeM3);
        OutPayload.Add('roadPaintedAreaM2', LandComp.Metrics.RoadPaintedAreaM2);
        OutPayload.Add('riverPaintedAreaM2', LandComp.Metrics.RiverPaintedAreaM2);
        OutPayload.Add('summaryBadge', LandComp.LandscapeSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_assemble_blueprint_components' then
  begin
    ActionStr := 'status';
    CompName := '';
    BpBoomLen := 6.2;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      BpBoomLen := JsonGetFloat(ArgsObj, 'armLength', 6.2);
    end;

    if SameText(ActionStr, 'spawn_showcase') or SameText(ActionStr, 'override_boom') or
       SameText(ActionStr, 'revert_overrides') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_showcase') then
    begin
      TBlueprintScsHelper.SpawnParentAndChildBlueprintShowcaseInDesign(
        DesignRoot, DesignOwner, BpBaseOut, BpChildOut);
      BpScsComp := BpChildOut;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Parent+Child Blueprint SCS Showcase');
    end else
      BpScsComp := TBlueprintScsHelper.FindBlueprintScsByName(DesignRoot, DesignOwner, CompName);

    if (BpScsComp <> nil) and SameText(ActionStr, 'override_boom') then
    begin
      BpScsComp.OverrideInheritedParams('CameraBoom', BpBoomLen, 22.0);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Override Inherited CameraBoom');
    end else
    if (BpScsComp <> nil) and SameText(ActionStr, 'revert_overrides') then
    begin
      BpScsComp.RevertAllInheritedOverrides;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Revert Inherited Blueprint SCS Overrides');
    end;

    BpScsAudit := TBlueprintScsHelper.AuditBlueprintScsInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('blueprintScsCount', BpScsAudit.BlueprintScsCount);
      OutPayload.Add('childInheritedClassCount', BpScsAudit.ChildInheritedClassCount);
      OutPayload.Add('totalAssembledSubobjects', BpScsAudit.TotalAssembledSubobjects);
      OutPayload.Add('totalInheritedSubobjects', BpScsAudit.TotalInheritedSubobjects);
      OutPayload.Add('totalOverriddenSubobjects', BpScsAudit.TotalOverriddenSubobjects);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if BpScsComp <> nil then
      begin
        OutPayload.Add('activeBlueprintClass', BpScsComp.BlueprintClassKey);
        OutPayload.Add('assembledCount', Length(BpScsComp.Assembled));
        OutPayload.Add('inheritedCount', BpScsComp.InheritedComponentCount);
        OutPayload.Add('overriddenCount', BpScsComp.OverriddenInheritedCount);
        OutPayload.Add('summaryBadge', BpScsComp.BlueprintScsSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_paint_mesh_vertices' then
  begin
    ActionStr := 'status';
    CompName := '';
    VpPresetVal := vppCobblestoneWallMossPuddles;
    VpChanStr := 'green';
    VpRadius := 2.5;
    VpStrength := 0.90;
    VpAffected := 0;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      VpChanStr := LowerCase(Trim(ArgsObj.Get('channel', 'green')));
      VpRadius := JsonGetFloat(ArgsObj, 'radius', 2.5);
      VpStrength := JsonGetFloat(ArgsObj, 'strength', 0.90);
      if SameText(ArgsObj.Get('preset', ''), 'bastion_wall') then
        VpPresetVal := vppRuinedArchwaySootWear
      else if SameText(ArgsObj.Get('preset', ''), 'alpine_cliff') then
        VpPresetVal := vppTerrainCliffSnowLichen;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'paint_stroke') or
       SameText(ActionStr, 'smooth_colors') or SameText(ActionStr, 'fill_channels') or
       SameText(ActionStr, 'invert_channels') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    VpMask := [vpcGreen];
    VpCol4 := Vector4(0, 1, 0, 0);
    if SameText(VpChanStr, 'red') then
    begin
      VpMask := [vpcRed];
      VpCol4 := Vector4(1, 0, 0, 0);
    end else
    if SameText(VpChanStr, 'blue') then
    begin
      VpMask := [vpcBlue];
      VpCol4 := Vector4(0, 0, 1, 0);
    end else
    if SameText(VpChanStr, 'alpha') then
    begin
      VpMask := [vpcAlpha];
      VpCol4 := Vector4(0, 0, 0, 1);
    end else
    if SameText(VpChanStr, 'all') then
    begin
      VpMask := TCastleVertexPaintMesh.AllPaintChannels;
      VpCol4 := Vector4(1, 1, 1, 1);
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      VpComp := TVertexPaintHelper.SpawnVertexPaintPresetInDesign(
        DesignRoot, DesignOwner, VpPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Vertex Paint Mesh');
    end else
      VpComp := TVertexPaintHelper.FindVertexPaintMeshByName(DesignRoot, DesignOwner, CompName);

    if (VpComp <> nil) and SameText(ActionStr, 'paint_stroke') then
    begin
      VpAffected := VpComp.ApplyBrushStroke(
        VpComp.Translation, VpRadius, 0.45, VpStrength, VpCol4, VpMask, False);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Paint Mesh Vertex RGBA Stroke');
    end else
    if (VpComp <> nil) and SameText(ActionStr, 'smooth_colors') then
    begin
      VpAffected := VpComp.SmoothVertexColors(
        VpComp.Translation, VpRadius, VpStrength, VpMask, True);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Smooth Mesh Vertex Colors');
    end else
    if (VpComp <> nil) and SameText(ActionStr, 'fill_channels') then
    begin
      VpComp.FillVertices(VpCol4, VpMask);
      VpAffected := VpComp.VertexCount;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Fill Mesh Vertex Channels');
    end else
    if (VpComp <> nil) and SameText(ActionStr, 'invert_channels') then
    begin
      VpComp.InvertChannels(VpMask);
      VpAffected := VpComp.VertexCount;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Invert Mesh Vertex Channels');
    end;

    VpAudit := TVertexPaintHelper.AuditVertexPaintInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('paintedMeshCount', VpAudit.PaintedMeshCount);
      OutPayload.Add('totalVertices', VpAudit.TotalVertices);
      OutPayload.Add('totalPaintedVertices', VpAudit.TotalPaintedVertices);
      OutPayload.Add('affectedVertices', VpAffected);
      OutPayload.Add('avgMossPct', VpAudit.AvgMossPct);
      OutPayload.Add('avgPuddlePct', VpAudit.AvgPuddlePct);
      OutPayload.Add('avgWearPct', VpAudit.AvgWearPct);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if VpComp <> nil then
      begin
        OutPayload.Add('activeMesh', VpComp.Name);
        OutPayload.Add('vertexCount', VpComp.VertexCount);
        OutPayload.Add('triangleCount', VpComp.TriangleCount);
        OutPayload.Add('summaryBadge', VpComp.VertexPaintSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_record_take_livelink' then
  begin
    ActionStr := 'status';
    CompName := '';
    TakePresetVal := trpMocapDuelAndCineCam;
    TakePosTol := 0.015;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      TakePosTol := JsonGetFloat(ArgsObj, 'posToleranceM', 0.015);
      if SameText(ArgsObj.Get('preset', ''), 'vehicle_chase') then
        TakePresetVal := trpVehicleChasePhysicsTake
      else if SameText(ArgsObj.Get('preset', ''), 'arkit_closeup') then
        TakePresetVal := trpFacialArkitAndVCamLiveLink;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'record_new_take') or
       SameText(ActionStr, 'reduce_keys') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      TakeComp := TTakeRecorderHelper.SpawnTakeRecorderPresetInDesign(
        DesignRoot, DesignOwner, TakePresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Take Recorder & LiveLink Hub');
    end else
      TakeComp := TTakeRecorderHelper.FindTakeRecorderByName(DesignRoot, DesignOwner, CompName);

    if (TakeComp <> nil) and SameText(ActionStr, 'record_new_take') then
    begin
      TakeComp.SimulatePresetTakeCapture(4.0);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Record New Take');
    end else
    if (TakeComp <> nil) and SameText(ActionStr, 'reduce_keys') then
    begin
      TakeComp.ReduceAllTracks(TakePosTol, TakeComp.RotReduceToleranceDeg);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP ReduceKeys Douglas-Peucker');
    end;

    TakeAudit := TTakeRecorderHelper.AuditTakeRecordersInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('recorderCount', TakeAudit.RecorderCount);
      OutPayload.Add('totalLiveLinkSubjects', TakeAudit.TotalLiveLinkSubjects);
      OutPayload.Add('activeGreenSubjects', TakeAudit.ActiveGreenSubjects);
      OutPayload.Add('totalRawKeys', TakeAudit.TotalRawKeys);
      OutPayload.Add('totalReducedKeys', TakeAudit.TotalReducedKeys);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if TakeComp <> nil then
      begin
        OutPayload.Add('activeRecorder', TakeComp.Name);
        OutPayload.Add('slateName', TakeComp.SlateName);
        OutPayload.Add('takeNumber', TakeComp.TakeNumber);
        OutPayload.Add('keyReductionPct', TakeComp.KeyReductionPercent);
        OutPayload.Add('summaryBadge', TakeComp.TakeRecorderSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_run_interchange_import' then
  begin
    ActionStr := 'status';
    CompName := '';
    IchgPresetVal := ippModularArchitectureProps;
    IchgSlotStr := 'Slot_PortcullisIron';
    IchgMiUrl := 'castle-data:/materials/MI_RustedDamascusSteel.castle-material';
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      IchgSlotStr := ArgsObj.Get('slotName', 'Slot_PortcullisIron');
      IchgMiUrl := ArgsObj.Get('miUrl', 'castle-data:/materials/MI_RustedDamascusSteel.castle-material');
      if SameText(ArgsObj.Get('preset', ''), 'hero_rig_gltf') then
        IchgPresetVal := ippSkeletalHeroRigAndAnimations
      else if SameText(ArgsObj.Get('preset', ''), 'foliage_canopy') then
        IchgPresetVal := ippFoliageWindAndBillboardLod;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'lock_slot_override') or
       SameText(ActionStr, 'reimport_dcc_update') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      IchgComp := TInterchangeHelper.SpawnInterchangePresetInDesign(
        DesignRoot, DesignOwner, IchgPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Interchange Asset Pipeline');
    end else
      IchgComp := TInterchangeHelper.FindInterchangePipelineByName(DesignRoot, DesignOwner, CompName);

    if (IchgComp <> nil) and SameText(ActionStr, 'lock_slot_override') then
    begin
      IchgComp.SetUserMaterialSlotOverride(IchgSlotStr, IchgMiUrl);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Lock Interchange Material Slot Override');
    end else
    if (IchgComp <> nil) and SameText(ActionStr, 'reimport_dcc_update') then
    begin
      IchgComp.SimulateReimportUpdatedDccSource(420, 'SOCKET_BannerPole');
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP 1-Click Interchange Reimport');
    end;

    IchgAudit := TInterchangeHelper.AuditInterchangeInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('pipelineCount', IchgAudit.PipelineCount);
      OutPayload.Add('totalTranslatedAssets', IchgAudit.TotalTranslatedAssets);
      OutPayload.Add('totalVisualTriangles', IchgAudit.TotalVisualTriangles);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if IchgComp <> nil then
      begin
        OutPayload.Add('activePipeline', IchgComp.Name);
        OutPayload.Add('reimportRevision', IchgComp.ReimportRevision);
        OutPayload.Add('extractedColliders', IchgComp.ExtractedColliderCount);
        OutPayload.Add('extractedSockets', IchgComp.ExtractedSocketCount);
        OutPayload.Add('lockedOverrides', IchgComp.LockedSlotOverrideCount);
        OutPayload.Add('summaryBadge', IchgComp.InterchangeSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_bake_static_lightmaps' then
  begin
    ActionStr := 'status';
    CompName := '';
    LmPresetVal := lbpCornellColorBleedRoom;
    LmBounces := 2;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      LmBounces := ArgsObj.Get('bounces', 2);
      if SameText(ArgsObj.Get('preset', ''), 'sunbeam_cloister') then
        LmPresetVal := lbpArchwaySunbeamCloister
      else if SameText(ArgsObj.Get('preset', ''), 'torch_crypt') then
        LmPresetVal := lbpSubterraneanTorchCrypt;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'bake_lightmaps') or
       SameText(ActionStr, 'invalidate_lighting') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      LmComp := TLightmassBakerHelper.SpawnLightmassPresetInDesign(
        DesignRoot, DesignOwner, LmPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn GPU Lightmass Baker');
    end else
      LmComp := TLightmassBakerHelper.FindLightmassBakerByName(DesignRoot, DesignOwner, CompName);

    if (LmComp <> nil) and SameText(ActionStr, 'invalidate_lighting') then
    begin
      LmComp.InvalidateLighting;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Invalidate Static Lighting');
    end else
    if (LmComp <> nil) and SameText(ActionStr, 'bake_lightmaps') then
    begin
      LmComp.IndirectBounces := LmBounces;
      LmComp.BakeStaticLightmaps;
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Bake GPU Lightmass UV2 Lightmaps');
    end;

    LmAudit := TLightmassBakerHelper.AuditLightmassInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('bakerCount', LmAudit.BakerCount);
      OutPayload.Add('unbuiltVolumeCount', LmAudit.UnbuiltVolumeCount);
      OutPayload.Add('totalInteriorTexels', LmAudit.TotalInteriorTexels);
      OutPayload.Add('totalDilatedTexels', LmAudit.TotalDilatedTexels);
      OutPayload.Add('avgSkyAo01', LmAudit.AvgSkyAo01);
      OutPayload.Add('avgIndirectLum', LmAudit.AvgIndirectLum);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if LmComp <> nil then
      begin
        OutPayload.Add('activeBaker', LmComp.Name);
        OutPayload.Add('chartCount', LmComp.ChartCount);
        OutPayload.Add('undilatedSeamLeaks', LmComp.UndilatedAdjacentGutterCount);
        OutPayload.Add('summaryBadge', LmComp.LightmassSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_expose_remote_control' then
  begin
    ActionStr := 'status';
    CompName := '';
    RcPresetVal := rcpVirtualProductionLedStage;
    RcIdStr := 'KeySun_Intensity';
    RcVal := 5.0;
    RcLocked := True;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      CompName := Trim(ArgsObj.Get('name', ''));
      RcIdStr := ArgsObj.Get('exposedId', 'KeySun_Intensity');
      RcVal := JsonGetFloat(ArgsObj, 'value', 5.0);
      RcLocked := ArgsObj.Get('locked', True);
      if SameText(ArgsObj.Get('preset', ''), 'archviz_lookdev') then
        RcPresetVal := rcpArchVizLookDevLighting
      else if SameText(ArgsObj.Get('preset', ''), 'broadcast_desk') then
        RcPresetVal := rcpBroadcastWeatherAndAudio;
    end;

    if SameText(ActionStr, 'spawn_preset') or SameText(ActionStr, 'set_scalar') or
       SameText(ActionStr, 'lock_field') or SameText(ActionStr, 'reset_defaults') then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
    end else
    begin
      if not RequireAutonomy(mamReadOnly, Result) then Exit;
    end;

    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      Exit(MakeToolTextResult('No design is currently open.', true));
    end;

    if SameText(ActionStr, 'spawn_preset') then
    begin
      RcComp := TRemoteControlHelper.SpawnRemoteControlPresetInDesign(
        DesignRoot, DesignOwner, RcPresetVal, Vector3(0, 0, 0));
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Spawn Remote Control Web Preset');
    end else
      RcComp := TRemoteControlHelper.FindRemoteControlPresetByName(DesignRoot, DesignOwner, CompName);

    if (RcComp <> nil) and SameText(ActionStr, 'set_scalar') then
    begin
      RcComp.SetRemoteScalarValue(RcIdStr, RcVal, DesignRoot);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Set Remote Control Fader');
    end else
    if (RcComp <> nil) and SameText(ActionStr, 'lock_field') then
    begin
      RcComp.SetFieldLocked(RcIdStr, RcLocked);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Lock Remote Control Field');
    end else
    if (RcComp <> nil) and SameText(ActionStr, 'reset_defaults') then
    begin
      RcComp.ResetAllToDefaults(DesignRoot);
      if Assigned(FOnAfterModify) then
        FOnAfterModify('MCP Reset Remote Control Preset Defaults');
    end;

    RcAudit := TRemoteControlHelper.AuditRemoteControlInDesign(DesignRoot);

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('presetCount', RcAudit.PresetCount);
      OutPayload.Add('totalExposedFields', RcAudit.TotalExposedFields);
      OutPayload.Add('totalGroups', RcAudit.TotalGroups);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      if RcComp <> nil then
      begin
        OutPayload.Add('activePreset', RcComp.Name);
        OutPayload.Add('presetSlug', RcComp.PresetSlug);
        OutPayload.Add('exposedFieldCount', RcComp.ExposedFieldCount);
        OutPayload.Add('modifiedFieldCount', RcComp.ModifiedFieldCount);
        OutPayload.Add('lockedFieldCount', RcComp.LockedFieldCount);
        OutPayload.Add('summaryBadge', RcComp.RemoteControlSummaryBadge);
      end;
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_manage_workspace_layout' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ActionStr := 'status';
    WsPresetStr := 'ue5_default';
    WsStudioId := 'blueprint_editor';
    WsLayoutName := 'Custom_Workspace';
    WsPinned := False;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      WsPresetStr := LowerCase(Trim(ArgsObj.Get('preset', 'ue5_default')));
      WsStudioId := Trim(ArgsObj.Get('studioId', 'blueprint_editor'));
      WsLayoutName := Trim(ArgsObj.Get('layoutName', 'Custom_Workspace'));
      WsPinned := ArgsObj.Get('pinned', False);
    end;

    WS := TDockableWorkspaceManager.SharedWorkspace;
    if ActionStr <> 'status' then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
      if ActionStr = 'apply_preset' then
      begin
        if (WsPresetStr = 'ue4_classic') or (WsPresetStr = 'classic') then
          WsPresetVal := wlpUe4ClassicLayout
        else if (WsPresetStr = 'scripting') or (WsPresetStr = 'blueprints') then
          WsPresetVal := wlpScriptingAndBlueprints
        else if (WsPresetStr = 'animation') or (WsPresetStr = 'rigging') then
          WsPresetVal := wlpAnimationAndRigging
        else if (WsPresetStr = 'lookdev') or (WsPresetStr = 'materials') then
          WsPresetVal := wlpMaterialsAndLookDev
        else if (WsPresetStr = 'world_building') or (WsPresetStr = 'pcg') then
          WsPresetVal := wlpWorldBuildingAndPcg
        else
          WsPresetVal := wlpUe5DefaultEditor;
        WS.ApplyLayoutPreset(WsPresetVal);
      end
      else if ActionStr = 'open_tab' then
        WS.OpenOrFocusTab(WsStudioId, wdzCenterTabStack, WsPinned)
      else if ActionStr = 'close_tab' then
        WS.CloseTab(WsStudioId, True)
      else if ActionStr = 'tear_off_tab' then
        WS.TearOffTabToFloatingWindow(WsStudioId, 240, 120, 1280, 740)
      else if ActionStr = 'redock_tab' then
        WS.RedockFloatingTab(WsStudioId, wdzCenterTabStack)
      else if ActionStr = 'toggle_content_drawer' then
        WS.ToggleContentDrawerCtrlSpace
      else if ActionStr = 'save_custom_layout' then
        WS.SaveCustomNamedLayout(WsLayoutName)
      else if ActionStr = 'load_custom_layout' then
        WS.LoadCustomNamedLayout(WsLayoutName);
    end;

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('activeLayoutName', WS.ActiveLayoutName);
      OutPayload.Add('activeTabStudioId', WS.ActiveTabStudioId);
      OutPayload.Add('openTabCount', WS.OpenTabCount);
      OutPayload.Add('pinnedTabCount', WS.PinnedTabCount);
      OutPayload.Add('floatingTabCount', WS.FloatingTabCount);
      OutPayload.Add('contentDrawerOpen', WS.ContentDrawerOpen);
      OutPayload.Add('contentDrawerPinned', WS.ContentDrawerPinnedInLayout);
      OutPayload.Add('customSavedLayoutCount', WS.CustomSavedLayoutCount);
      OutPayload.Add('recommendedContextStudioId', WS.RecommendedContextStudioId);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('summaryBadge', WS.WorkspaceSummaryBadge);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_configure_subeditor_viewport' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    ActionStr := 'status';
    SubVpShapeStr := '';
    SubVpModeStr := '';
    SubVpEnvDelta := 0.0;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'status')));
      SubVpShapeStr := LowerCase(Trim(ArgsObj.Get('shape', '')));
      SubVpModeStr := LowerCase(Trim(ArgsObj.Get('viewMode', '')));
      SubVpEnvDelta := JsonGetFloat(ArgsObj, 'envDeltaYawDeg', 0.0);
    end;

    SubVpRig := TSubEditorPreviewSceneRig.SharedRig;
    if ActionStr <> 'status' then
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
      if ActionStr = 'reset' then
        SubVpRig.ResetToDefaultLookDev
      else if ActionStr = 'focus_bounds' then
        SubVpRig.FocusCameraOnPreviewBounds
      else
      begin
        if SubVpShapeStr = 'cube' then SubVpRig.SetPreviewShape(sepmChamferCube)
        else if SubVpShapeStr = 'quad' then SubVpRig.SetPreviewShape(sepmPlanarQuad)
        else if SubVpShapeStr = 'cylinder' then SubVpRig.SetPreviewShape(sepmCylinderColumn)
        else if SubVpShapeStr = 'mannequin' then SubVpRig.SetPreviewShape(sepmMannequinRig)
        else if SubVpShapeStr = 'sphere' then SubVpRig.SetPreviewShape(sepmShaderSphere);

        if SubVpModeStr = 'unlit' then SubVpRig.SetViewMode(sevmUnlitBaseColor)
        else if SubVpModeStr = 'wireframe' then SubVpRig.SetViewMode(sevmWireframeOnly)
        else if SubVpModeStr = 'lit_wireframe' then SubVpRig.SetViewMode(sevmLitWireframe)
        else if SubVpModeStr = 'clay' then SubVpRig.SetViewMode(sevmClayMatcap)
        else if SubVpModeStr = 'lit' then SubVpRig.SetViewMode(sevmLitPbr);

        if Abs(SubVpEnvDelta) > 0.001 then
          SubVpRig.RotateEnvironmentRig(SubVpEnvDelta);
        if (ArgsObj <> nil) and (ArgsObj.Find('floorGrid') <> nil) then
          SubVpRig.SetShowFloorGrid(ArgsObj.Get('floorGrid', True));
      end;
    end;

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('ok', True);
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('shape', PreviewShapeDisplayName(SubVpRig.PreviewShape));
      OutPayload.Add('viewMode', SubEditorViewModeDisplayName(SubVpRig.ViewMode));
      OutPayload.Add('vertexCount', SubVpRig.LastVertexCount);
      OutPayload.Add('triangleCount', SubVpRig.LastTriangleCount);
      OutPayload.Add('environmentYawDeg', SubVpRig.EnvironmentYawDeg);
      OutPayload.Add('orbitDistanceMeters', SubVpRig.OrbitDistanceMeters);
      OutPayload.Add('floorGrid', SubVpRig.ShowFloorGrid);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      OutPayload.Add('summaryBadge', SubVpRig.ViewportSummaryBadge);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_bind_gltf_skin_skeleton' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;

    ActionStr := 'spawn_and_bind';
    CompName := '';
    SkinScaleVal := 1.0;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'spawn_and_bind')));
      CompName := Trim(ArgsObj.Get('sceneName', ''));
      SkinScaleVal := JsonGetFloat(ArgsObj, 'scaleFactor', 1.0);
    end;

    SkinRep := Default(TGltfSkinInspectionReport);
    SkinBind := Default(TGltfSkinBindSummary);
    SkinScene := nil;
    if CompName <> '' then
    begin
      TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, CompName);
      if TargetComp is TCastleScene then
        SkinScene := TCastleScene(TargetComp);
    end;
    if SkinScene = nil then
      SkinScene := TGltfSkinSceneBinder.FindFirstSkinnedSceneInDesign(DesignRoot);

    if ActionStr = 'inspect' then
    begin
      if SkinScene <> nil then
        TGltfSkinSceneBinder.InspectSceneSkinAndClips(SkinScene, SkinRep);
    end else
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
      if (ActionStr = 'spawn_and_bind') and (SkinScene = nil) then
        SkinScene := TGltfSkinSceneBinder.SpawnFullBoundCharacterPipelineInDesign(
          DesignRoot, DesignOwner, SkinRep, SkinBind, SkinScaleVal)
      else if SkinScene <> nil then
        TGltfSkinSceneBinder.BindSceneSkinAcrossAllStudios(
          SkinScene, DesignRoot, DesignOwner, SkinRep, SkinBind);
      MarkDesignModified('MCP Bind glTF TSkinNode Skeleton');
    end;

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('ok', SkinRep.HasSkinNode);
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('sceneName', SkinRep.SceneName);
      OutPayload.Add('skinNodeName', SkinRep.SkinNodeName);
      OutPayload.Add('jointCount', Length(SkinRep.Joints));
      OutPayload.Add('clipCount', Length(SkinRep.Clips));
      OutPayload.Add('mappedChainCount', SkinRep.MappedChainCount);
      OutPayload.Add('skinnedVertexCount', SkinRep.SkinnedVertexCount);
      OutPayload.Add('validWeightPartitionVertices', SkinRep.ValidWeightPartitionVertices);
      OutPayload.Add('maxInverseBindDriftMm', SkinRep.MaxInverseBindDriftMm);
      OutPayload.Add('animBpSyncedClips', SkinBind.AnimBpSyncedClips);
      OutPayload.Add('animBpLiveJointsDriven', SkinBind.AnimBpLiveJointsDriven);
      OutPayload.Add('ikRetargetMappedChains', SkinBind.IkRetargetMappedChains);
      OutPayload.Add('ikRetargetStrideScale', SkinBind.IkRetargetStrideScale);
      OutPayload.Add('phAtGeneratedBodies', SkinBind.PhAtGeneratedBodies);
      OutPayload.Add('phAtGeneratedConstraints', SkinBind.PhAtGeneratedConstraints);
      OutPayload.Add('meshGeneratedSockets', SkinBind.MeshGeneratedSockets);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_bind_x3d_mesh_buffers' then
  begin
    if not RequireOpenDesign(mamReadOnly, Result) then Exit;

    ActionStr := 'spawn_and_bind';
    CompName := '';
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'spawn_and_bind')));
      CompName := Trim(ArgsObj.Get('sceneName', ''));
    end;

    MeshBufRep := Default(TX3DMeshBufferReport);
    MeshBufBind := Default(TX3DMeshBufferBindSummary);
    MeshBufScene := nil;
    if CompName <> '' then
    begin
      TargetComp := FindComponentInDesign(DesignRoot, DesignOwner, CompName);
      if TargetComp is TCastleScene then
        MeshBufScene := TCastleScene(TargetComp);
    end;
    if MeshBufScene = nil then
      MeshBufScene := TX3DMeshBufferBinder.FindFirstPolygonalSceneInDesign(DesignRoot);

    if ActionStr = 'inspect' then
    begin
      if MeshBufScene <> nil then
        TX3DMeshBufferBinder.InspectSceneMeshBuffers(MeshBufScene, MeshBufRep);
    end else
    begin
      if not RequireAutonomy(mamEditWithUndo, Result) then Exit;
      if (ActionStr = 'spawn_and_bind') and (MeshBufScene = nil) then
        MeshBufScene := TX3DMeshBufferBinder.SpawnFullBoundX3DMeshPipelineInDesign(
          DesignRoot, DesignOwner, MeshBufRep, MeshBufBind)
      else if MeshBufScene <> nil then
        TX3DMeshBufferBinder.BindSceneMeshBuffersAcrossAllStudios(
          MeshBufScene, DesignRoot, DesignOwner, MeshBufRep, MeshBufBind);
      MarkDesignModified('MCP Bind X3D Mesh Buffers');
    end;

    OutPayload := TJSONObject.Create;
    try
      OutPayload.Add('ok', MeshBufRep.ShapeCount > 0);
      OutPayload.Add('action', ActionStr);
      OutPayload.Add('sceneName', MeshBufRep.SceneName);
      OutPayload.Add('shapeCount', MeshBufRep.ShapeCount);
      OutPayload.Add('indexedTriangleSetCount', MeshBufRep.IndexedTriangleSetCount);
      OutPayload.Add('indexedFaceSetCount', MeshBufRep.IndexedFaceSetCount);
      OutPayload.Add('totalVertexCount', MeshBufRep.TotalVertexCount);
      OutPayload.Add('totalTriangleCount', MeshBufRep.TotalTriangleCount);
      OutPayload.Add('uv0VerticesWritten', MeshBufBind.Uv0VerticesWritten);
      OutPayload.Add('uv2LightmapVerticesWritten', MeshBufBind.Uv2LightmapVerticesWritten);
      OutPayload.Add('uv2OverlapPairCount', MeshBufBind.Uv2OverlapPairCount);
      OutPayload.Add('colorRgbaVerticesWritten', MeshBufBind.ColorRgbaVerticesWritten);
      OutPayload.Add('mikkTangentsWritten', MeshBufBind.MikkTangentsWritten);
      OutPayload.Add('convexHullsGenerated', MeshBufBind.ConvexHullsGenerated);
      OutPayload.Add('doorwayWalkableClear', MeshBufBind.DoorwayWalkableClear);
      OutPayload.Add('lightmassAtlasResolution', MeshBufBind.LightmassAtlasResolution);
      OutPayload.Add('lightmassUndilatedGutters', MeshBufBind.LightmassUndilatedGutters);
      OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
      Result := MakeToolTextResult(OutPayload.FormatJSON);
    finally
      FreeAndNil(OutPayload);
    end;
    Exit;
  end;

  if ToolName = 'cge_compile_glsl_effect' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GlslSrcStr := 'material_instance';
    if ArgsObj <> nil then
      GlslSrcStr := LowerCase(Trim(ArgsObj.Get('source', 'material_instance')));

    if GlslSrcStr = 'substrate' then
      GlslSrcKind := gcskSubstrateMultiSlab
    else if (GlslSrcStr = 'material_graph') or (GlslSrcStr = 'graph') then
      GlslSrcKind := gcskMaterialGraphAndMpc
    else
      GlslSrcKind := gcskMaterialInstanceAndMpc;

    GlslHandle := TCompiledGlslEffectHandle.Create;
    try
      TGlslEffectCodegenCompiler.SpawnGlslShaderShowcaseInDesign(
        DesignRoot, DesignOwner, GlslHandle, GlslSrcKind, GlslRep);
      MarkDesignModified('MCP Compile Live GLSL TEffectNode Shader');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', GlslRep.AttachedAppearanceCount > 0);
        OutPayload.Add('targetSceneName', GlslRep.TargetSceneName);
        OutPayload.Add('sourceKind', TGlslEffectCodegenCompiler.SourceKindTitle(GlslRep.SourceKind));
        OutPayload.Add('permutationMaskHex', GlslRep.PermutationMaskHex);
        OutPayload.Add('permutationCompileCount', GlslRep.PermutationCompileCount);
        OutPayload.Add('uniformFastUpdateCount', GlslRep.UniformFastUpdateCount);
        OutPayload.Add('vertexGlslLineCount', GlslRep.VertexGlslLineCount);
        OutPayload.Add('fragmentGlslLineCount', GlslRep.FragmentGlslLineCount);
        OutPayload.Add('attachedAppearanceCount', GlslRep.AttachedAppearanceCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GlslHandle);
    end;
    Exit;
  end;

  if ToolName = 'cge_debug_pie_live_graphs' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ActionStr := 'spawn_sandbox';
    PieFilterStr := '';
    PieDtVal := 1.0 / 30.0;
    if ArgsObj <> nil then
    begin
      ActionStr := LowerCase(Trim(ArgsObj.Get('action', 'spawn_sandbox')));
      PieFilterStr := Trim(ArgsObj.Get('debugFilter', ''));
      PieDtVal := Max(0.001, JsonGetFloat(ArgsObj, 'dtSec', 1.0 / 30.0));
    end;

    PieSess := TPieLiveGraphDebuggerSession.Create;
    try
      if SameText(ActionStr, 'spawn_sandbox') then
      begin
        SpawnMultiGraphPieDebugSandboxInDesign(
          DesignRoot, DesignOwner, PieSess);
        FStandaloneDesignModified := true;
        if Assigned(FOnAfterModify) then
          FOnAfterModify('MCP Spawn 4-Graph PIE Live Debugger Rig');
      end else
      begin
        PieAttachedCnt := PieSess.AttachToDesignRoot(
          DesignRoot, PieFilterStr);
        if (PieAttachedCnt = 0) and (DesignOwner <> nil) then
          SpawnMultiGraphPieDebugSandboxInDesign(
            DesignRoot, DesignOwner, PieSess);

        if SameText(ActionStr, 'step_pie') then
          PieSess.StepPieFrame(PieDtVal)
        else if SameText(ActionStr, 'trigger_overlap') then
          PieSess.TriggerOverlapEventInPie('McpPlayerIntruder')
        else if SameText(ActionStr, 'resume_f5') then
        begin
          PieSess.TriggerOverlapEventInPie('McpPlayerIntruder');
          PieSess.ResumeContinueF5;
        end else
        if SameText(ActionStr, 'toggle_alert') then
          PieSess.TriggerBehaviorTreeAlertStimulus(True);
      end;

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', true);
        OutPayload.Add('action', ActionStr);
        OutPayload.Add('sessionState',
          TPieLiveGraphDebuggerSession.SessionStateDisplayName(PieSess.SessionState));
        OutPayload.Add('pausedAtBreakpoint', PieSess.SessionState <> pdsRunning);
        OutPayload.Add('pauseReason', PieSess.PauseReasonSummary);
        OutPayload.Add('frameIndex', PieSess.FrameIndex);
        OutPayload.Add('glowingWireCount', PieSess.ActiveGlowingWireCount(0.05));
        OutPayload.Add('pinWatchCount', Length(PieSess.PinWatches));
        OutPayload.Add('visLogFrameCount', Length(PieSess.FrameHistory));
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PieSess);
    end;
    Exit;
  end;

  if ToolName = 'cge_build_gpu_instanced_batches' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GpuDomStr := 'foliage';
    GpuWindVal := 1.0;
    if ArgsObj <> nil then
    begin
      GpuDomStr := LowerCase(Trim(ArgsObj.Get('domain', 'foliage')));
      GpuWindVal := Max(0.0, JsonGetFloat(ArgsObj, 'windStrength', 1.0));
    end;

    if (GpuDomStr = 'packed_level') or (GpuDomStr = 'packed') then
      GpuDomain := gbsdPackedLevelActor
    else if GpuDomStr = 'pcg' then
      GpuDomain := gbsdPcgForestSpawner
    else if (GpuDomStr = 'mass_crowd') or (GpuDomStr = 'crowd') then
      GpuDomain := gbsdMassEntityCrowd
    else
      GpuDomain := gbsdFoliageBiome;

    GpuBatchHandle := TGpuInstancedBatchHandle.Create;
    try
      TGpuInstancedBatchBuilder.SpawnGpuInstancedShowcaseInDesign(
        DesignRoot, DesignOwner, GpuDomain, GpuBatchHandle, GpuRep);
      TGpuInstancedBatchBuilder.UpdateInstanceTransformsOnGpu(
        GpuBatchHandle, GpuBatchHandle.Instances, 0.5, GpuWindVal);
      MarkDesignModified('MCP Build GPU Instanced Batch');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', GpuRep.TotalInstanceCount > 0);
        OutPayload.Add('targetSceneName', GpuRep.TargetSceneName);
        OutPayload.Add('domain', TGpuInstancedBatchBuilder.DomainTitle(GpuRep.SourceDomain));
        OutPayload.Add('totalInstanceCount', GpuRep.TotalInstanceCount);
        OutPayload.Add('naiveDrawCalls', GpuRep.NaiveDrawCalls);
        OutPayload.Add('gpuBatchedDrawCalls', GpuRep.GpuBatchedDrawCalls);
        OutPayload.Add('drawCallReductionPercent', GpuRep.DrawCallReductionPercent);
        OutPayload.Add('totalHismClusters', GpuRep.TotalHismClusters);
        OutPayload.Add('instanceBufferBytes', GpuRep.InstanceBufferBytes);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GpuBatchHandle);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_gpu_niagara_vfx' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GpuNiagPresetStr := 'arcane_vortex';
    GpuNiagModeStr := 'ribbons';
    GpuNiagSubUv := 2;
    GpuNiagWarmup := 8;
    if ArgsObj <> nil then
    begin
      GpuNiagPresetStr := LowerCase(Trim(ArgsObj.Get('preset', 'arcane_vortex')));
      GpuNiagModeStr := LowerCase(Trim(ArgsObj.Get('renderMode', 'ribbons')));
      GpuNiagSubUv := EnsureRange(ArgsObj.Get('subUvDim', 2), 1, 4);
      GpuNiagWarmup := EnsureRange(ArgsObj.Get('warmupSteps', 8), 2, 60);
    end;

    if (GpuNiagPresetStr = 'anvil_sparks') or (GpuNiagPresetStr = 'sparks') then
      GpuNiagPreset := nspAnvilSparksCollisionBurst
    else if GpuNiagPresetStr = 'campfire' then
      GpuNiagPreset := nspCampfireEmberColumn
    else
      GpuNiagPreset := nspArcaneVortexPortal;

    if (GpuNiagModeStr = 'billboards') or (GpuNiagModeStr = 'sprites') then
      GpuNiagMode := gnrmCameraFacingSprites
    else if (GpuNiagModeStr = 'sparks') or (GpuNiagModeStr = 'velocity') then
      GpuNiagMode := gnrmVelocityAlignedSparks
    else
      GpuNiagMode := gnrmContinuousTrailRibbons;

    GpuNiagHandle := TGpuNiagaraRendererHandle.Create;
    try
      TGpuNiagaraBatchStreamer.SpawnGpuNiagaraShowcaseInDesign(
        DesignRoot, DesignOwner, GpuNiagPreset, GpuNiagMode,
        GpuNiagSubUv, GpuNiagWarmup, GpuNiagHandle, GpuNiagRep);
      MarkDesignModified('MCP Stream GPU Niagara VFX');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', GpuNiagRep.ActiveParticles > 0);
        OutPayload.Add('systemName', GpuNiagRep.SystemName);
        OutPayload.Add('targetSceneName', GpuNiagRep.TargetSceneName);
        OutPayload.Add('renderMode', TGpuNiagaraBatchStreamer.RenderModeTitle(GpuNiagRep.RenderMode));
        OutPayload.Add('activeParticles', GpuNiagRep.ActiveParticles);
        OutPayload.Add('subSparkParticles', GpuNiagRep.SubSparkParticles);
        OutPayload.Add('ribbonSegmentsEmitted', GpuNiagRep.RibbonSegmentsEmitted);
        OutPayload.Add('verticesStreamed', GpuNiagRep.VerticesStreamed);
        OutPayload.Add('trianglesStreamed', GpuNiagRep.TrianglesStreamed);
        OutPayload.Add('gpuBatchedDrawCalls', GpuNiagRep.GpuBatchedDrawCalls);
        OutPayload.Add('dynamicVboBytes', GpuNiagRep.DynamicVboBytes);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GpuNiagHandle);
    end;
    Exit;
  end;

  if ToolName = 'cge_inspect_asset_references' then
  begin
    if not RequireAutonomy(mamReadOnly, Result) then Exit;
    RefFocusStr := 'Blueprints/BP_HeroKnight.castle-bp';
    RefDepthVal := 2;
    RefDataDirStr := '';
    RefDoRoute := false;
    if ArgsObj <> nil then
    begin
      RefFocusStr := Trim(ArgsObj.Get('focusAsset', 'Blueprints/BP_HeroKnight.castle-bp'));
      RefDepthVal := EnsureRange(ArgsObj.Get('depthLimit', 2), 1, 4);
      RefDataDirStr := Trim(ArgsObj.Get('dataDirPath', ''));
      RefDoRoute := ArgsObj.Get('routeDoubleClick', false);
    end;

    RefViewReg := TAssetReferenceRegistry.Create;
    try
      if (RefDataDirStr <> '') and DirectoryExists(RefDataDirStr) then
      begin
        RefViewReg.ScanDirectoryOnDisk(RefDataDirStr);
        if Length(RefViewReg.Items) = 0 then
          RefViewReg.PopulateShowcaseProject;
      end else
        RefViewReg.PopulateShowcaseProject;

      RefViewSnap := RefViewReg.BuildReferenceViewerSnapshot(RefFocusStr, RefDepthVal);
      RefViewRoute := Default(TAssetDoubleClickRouteResult);
      if RefDoRoute then
        TAssetReferenceRegistry.RouteAssetDoubleClick(
          RefViewSnap.FocusAssetId, TDockableWorkspaceManager.SharedWorkspace, RefViewRoute);

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', RefViewSnap.TotalRegisteredAssets > 0);
        OutPayload.Add('focusAssetId', RefViewSnap.FocusAssetId);
        OutPayload.Add('focusStudioId', RefViewSnap.FocusStudioId);
        OutPayload.Add('totalRegisteredAssets', RefViewSnap.TotalRegisteredAssets);
        OutPayload.Add('directReferencerCount', RefViewSnap.DirectReferencerCount);
        OutPayload.Add('transitiveReferencerCount', RefViewSnap.TransitiveReferencerCount);
        OutPayload.Add('directDependencyCount', RefViewSnap.DirectDependencyCount);
        OutPayload.Add('transitiveDependencyCount', RefViewSnap.TransitiveDependencyCount);
        OutPayload.Add('focusExclusiveBytes', RefViewSnap.FocusExclusiveBytes);
        OutPayload.Add('focusInclusiveBytes', RefViewSnap.FocusInclusiveBytes);
        OutPayload.Add('safeToDelete', RefViewSnap.SafeToDelete);
        OutPayload.Add('routedStudioId', RefViewRoute.TargetStudioId);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(RefViewReg);
    end;
    Exit;
  end;

  if ToolName = 'cge_dispatch_rhi_compute' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    RhiKernelStr := 'lightmass';
    RhiSpawnScene := true;
    if ArgsObj <> nil then
    begin
      RhiKernelStr := LowerCase(Trim(ArgsObj.Get('kernel', 'lightmass')));
      RhiSpawnScene := ArgsObj.Get('spawnPreviewScene', true);
    end;

    if (RhiKernelStr = 'lumen_sh2') or (RhiKernelStr = 'lumen') then
      RhiKernel := rckLumenSurfaceCacheSh2Gi
    else if (RhiKernelStr = 'overdraw') or (RhiKernelStr = 'complexity') then
      RhiKernel := rckQuadOverdrawComplexityHeatmap
    else
      RhiKernel := rckGpuLightmassUv2AtlasBaker;

    RhiSess := TRhiComputeBridgeSession.Create;
    try
      RhiSess.DispatchComputeKernel(RhiKernel, DesignRoot, DesignOwner, RhiRep);
      if RhiSpawnScene then
        RhiSess.SpawnCornellComputeShowcaseScene(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Dispatch RHI Compute Kernel');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', RhiRep.TotalDispatchesRecorded > 0);
        OutPayload.Add('entryPointName', RhiRep.EntryPointName);
        OutPayload.Add('rhiBackendName', RhiRep.RhiBackendName);
        OutPayload.Add('usedIndirectDispatch', RhiRep.UsedIndirectDispatch);
        OutPayload.Add('totalThreadInvocations', RhiRep.TotalThreadInvocations);
        OutPayload.Add('bvhNodeCount', RhiRep.BvhNodeCount);
        OutPayload.Add('hardwareRayQueriesTraced', RhiRep.HardwareRayQueriesTraced);
        OutPayload.Add('ssboAllocatedBytes', RhiRep.SsboAllocatedBytes);
        OutPayload.Add('uavFormatSummary', RhiRep.UavFormatSummary);
        OutPayload.Add('psoCacheHits', RhiRep.PsoCacheHits);
        OutPayload.Add('psoCacheMisses', RhiRep.PsoCacheMisses);
        OutPayload.Add('barrierTransitionsRecorded', RhiRep.BarrierTransitionsRecorded);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(RhiSess);
    end;
    Exit;
  end;

  if ToolName = 'cge_render_movie_queue' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MrqPresetStr := '4k_archviz';
    MrqFrameVal := 48;
    if ArgsObj <> nil then
    begin
      MrqPresetStr := LowerCase(Trim(ArgsObj.Get('preset', '4k_archviz')));
      MrqFrameVal := Max(0, ArgsObj.Get('frame', 48));
    end;

    if (MrqPresetStr = '8k_film') or (MrqPresetStr = '8k') then
      MrqJobIdx := 1
    else if (MrqPresetStr = '1080p_dailies') or (MrqPresetStr = '1080p') then
      MrqJobIdx := 2
    else
      MrqJobIdx := 0;

    MrqQueue := TMovieRenderQueueManager.Create;
    try
      MrqRep := MrqQueue.ExecuteRenderGraphPreviewFrame(MrqJobIdx, MrqFrameVal, 96, 54);
      MrqQueue.SpawnMrqCinematicStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Render Movie Queue Frame');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MrqRep.ActiveAovPassCount = 5);
        OutPayload.Add('shotName', MrqRep.ShotName);
        OutPayload.Add('smpteTimecode', MrqRep.SmpteTimecode);
        OutPayload.Add('effectiveOutputWidth', MrqRep.EffectiveOutputWidth);
        OutPayload.Add('effectiveOutputHeight', MrqRep.EffectiveOutputHeight);
        OutPayload.Add('tileGridDim', MrqRep.TileGridDim);
        OutPayload.Add('totalSamplesPerPixel', MrqRep.TotalRaysOrSamplesPerPixel);
        OutPayload.Add('activeAovPassCount', MrqRep.ActiveAovPassCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MrqQueue);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_virtual_shadow_maps' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    VsmMoveActors := true;
    VsmSunDeg := 0.53;
    if ArgsObj <> nil then
    begin
      VsmMoveActors := ArgsObj.Get('advanceMovable', true);
      VsmSunDeg := EnsureRange(JsonGetFloat(ArgsObj, 'sunAngleDeg', 0.53), 0.1, 10.0);
    end;

    VsmMgr := TVirtualShadowMapManager.Create;
    try
      VsmMgr.SunAngularDiameterDeg := VsmSunDeg;
      { Cold warm-up frame followed by cached static + selective movable frame }
      VsmMgr.StepVsmFrame(Vector3(0, 2.5, 0), false);
      VsmRep := VsmMgr.StepVsmFrame(Vector3(0, 2.5, 0), VsmMoveActors);
      VsmMgr.SpawnVsmCourtyardShowcaseInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Virtual Shadow Maps');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', VsmRep.AllocatedPhysicalPages > 0);
        OutPayload.Add('virtualResolutionTexels', VsmRep.VirtualResolutionTexels);
        OutPayload.Add('allocatedPhysicalPages', VsmRep.AllocatedPhysicalPages);
        OutPayload.Add('cachedCleanPages', VsmRep.CachedCleanPages);
        OutPayload.Add('invalidatedDynamicPages', VsmRep.InvalidatedDynamicPages);
        OutPayload.Add('cacheHitRatePercent', VsmRep.CacheHitRatePercent);
        OutPayload.Add('vramSavingsPercent', VsmRep.VramSavingsPercent);
        OutPayload.Add('sampleContactPenumbraMm', VsmRep.SampleContactPenumbraMm);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(VsmMgr);
    end;
    Exit;
  end;

  if ToolName = 'cge_generate_pcg_biome_core' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    BiomeSeedVal := 2026;
    BiomeEcoScale := 1.0;
    BiomeEnable4m := true;
    if ArgsObj <> nil then
    begin
      BiomeSeedVal := ArgsObj.Get('seed', 2026);
      BiomeEcoScale := EnsureRange(JsonGetFloat(ArgsObj, 'ecotoneScale', 1.0), 0.25, 3.0);
      BiomeEnable4m := ArgsObj.Get('enable4mDetail', true);
    end;

    BiomeGen := TPcgBiomeCoreGenerator.Create;
    try
      BiomeGen.BiomeSeed := BiomeSeedVal;
      BiomeGen.EcotoneWidthScale := BiomeEcoScale;
      BiomeGen.Enable4mGroundcover := BiomeEnable4m;
      BiomeRep := BiomeGen.ExecuteHierarchicalBiomeGraph;
      BiomeGen.SpawnBiomeShowcaseInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Generate PCG Biome Core');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', BiomeRep.TotalPointsSpawned > 0);
        OutPayload.Add('seed', BiomeRep.BiomeSeed);
        OutPayload.Add('ecotoneSampleRatioPercent', BiomeRep.EcotoneSampleRatioPercent);
        OutPayload.Add('totalPointsSpawned', BiomeRep.TotalPointsSpawned);
        OutPayload.Add('grid64mCanopyCount', BiomeRep.Grid64mCanopyCount);
        OutPayload.Add('grid16mUnderstoryCount', BiomeRep.Grid16mUnderstoryCount);
        OutPayload.Add('grid4mGroundcoverCount', BiomeRep.Grid4mGroundcoverCount);
        OutPayload.Add('parentTierPrunedCount', BiomeRep.ParentTierPrunedCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(BiomeGen);
    end;
    Exit;
  end;

  if ToolName = 'cge_inspect_chaos_visual_debugger' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CvdFrameIdx := 15;
    CvdShowSq := true;
    if ArgsObj <> nil then
    begin
      CvdFrameIdx := EnsureRange(ArgsObj.Get('frameIndex', 15), 0, 59);
      CvdShowSq := ArgsObj.Get('showSceneQueries', true);
    end;

    CvdRec := TChaosVisualDebuggerRecorder.Create;
    try
      CvdRec.ShowSceneQueriesOverlay := CvdShowSq;
      CvdSum := CvdRec.InspectFrame(CvdFrameIdx);
      CvdRec.SpawnFrameVisualizerInDesign(CvdFrameIdx, DesignRoot, DesignOwner);
      MarkDesignModified('MCP Inspect Chaos Visual Debugger');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CvdSum.RecordedFrameCount > 0);
        OutPayload.Add('recordedFrameCount', CvdSum.RecordedFrameCount);
        OutPayload.Add('inspectedFrameIndex', CvdSum.InspectedFrameIndex);
        OutPayload.Add('awakeBodyCount', CvdSum.AwakeBodyCount);
        OutPayload.Add('sleepingBodyCount', CvdSum.SleepingBodyCount);
        OutPayload.Add('contactManifoldCount', CvdSum.ContactManifoldCount);
        OutPayload.Add('peakNormalImpulseNs', CvdSum.PeakNormalImpulseNs);
        OutPayload.Add('blockingQueryHitCount', CvdSum.BlockingQueryHitCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CvdRec);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_metahuman_riglogic' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MhPresetStr := 'smile';
    MhShowWrinkle := true;
    if ArgsObj <> nil then
    begin
      MhPresetStr := LowerCase(ArgsObj.Get('preset', 'smile'));
      MhShowWrinkle := ArgsObj.Get('showWrinkleHeat', true);
    end;

    MhSolver := TMetaHumanRigLogicSolver.Create;
    try
      MhSolver.ShowWrinkleHeatOverlay := MhShowWrinkle;
      if MhPresetStr = 'neutral' then
        MhSolver.ApplyExpressionPreset(mhpkNeutralRest)
      else if MhPresetStr = 'snarl' then
        MhSolver.ApplyExpressionPreset(mhpkFierceSnarl)
      else if MhPresetStr = 'astonished' then
        MhSolver.ApplyExpressionPreset(mhpkAstonishedJawOpen)
      else if MhPresetStr = 'viseme_oo' then
        MhSolver.ApplyExpressionPreset(mhpkVisemePhonemeOO)
      else
        MhSolver.ApplyExpressionPreset(mhpkJoyfulSmile);

      MhRep := MhSolver.EvaluateRigLogic;
      MhSolver.SpawnMetaHumanHeadInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate MetaHuman RigLogic');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MhRep.TotalFacsChannelCount = 52);
        OutPayload.Add('totalFacsChannelCount', MhRep.TotalFacsChannelCount);
        OutPayload.Add('activeFacsChannelCount', MhRep.ActiveFacsChannelCount);
        OutPayload.Add('activePsdComboCount', MhRep.ActivePsdComboCount);
        OutPayload.Add('jawPitchDegrees', MhRep.JawPitchDegrees);
        OutPayload.Add('peakFacsName', MhRep.PeakFacsName);
        OutPayload.Add('peakFacsWeight', MhRep.PeakFacsWeight);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MhSolver);
    end;
    Exit;
  end;

  if ToolName = 'cge_assemble_modular_control_rig' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ModRigArchStr := 'humanoid';
    ModRigFootRoll := 18.0;
    if ArgsObj <> nil then
    begin
      ModRigArchStr := LowerCase(ArgsObj.Get('archetype', 'humanoid'));
      ModRigFootRoll := EnsureRange(JsonGetFloat(ArgsObj, 'footRollDeg', 18.0), 0.0, 45.0);
    end;

    ModRigAsm := TModularControlRigAssembler.Create;
    try
      if ModRigArchStr = 'quadruped' then
        ModRigAsm.Archetype := mcraQuadrupedCreature
      else
        ModRigAsm.Archetype := mcraHumanoidBiped;
      ModRigAsm.ReverseFootRollDeg := ModRigFootRoll;
      ModRigRep := ModRigAsm.AssembleModularRig;
      ModRigAsm.SpawnModularRigInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Assemble Modular Control Rig');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', (ModRigRep.UnresolvedConnectorCount = 0) and (not ModRigRep.HasCyclicDependency));
        OutPayload.Add('moduleCount', ModRigRep.ModuleCount);
        OutPayload.Add('resolvedConnectorCount', ModRigRep.ResolvedConnectorCount);
        OutPayload.Add('unresolvedConnectorCount', ModRigRep.UnresolvedConnectorCount);
        OutPayload.Add('totalRigControlCount', ModRigRep.TotalRigControlCount);
        OutPayload.Add('totalSolvedBoneCount', ModRigRep.TotalSolvedBoneCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ModRigAsm);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_gameplay_camera' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GCamModeStr := 'combat';
    GCamWall := true;
    if ArgsObj <> nil then
    begin
      GCamModeStr := LowerCase(ArgsObj.Get('rigMode', 'combat'));
      GCamWall := ArgsObj.Get('wallObstruction', true);
    end;

    GCamEval := TGameplayCameraSystemEvaluator.Create;
    try
      GCamEval.EnableWallObstruction := GCamWall;
      if GCamModeStr = 'exploration' then
        GCamEval.ActiveMode := gcrmExplorationOrbit
      else if GCamModeStr = 'ads' then
      begin
        GCamEval.ActiveMode := gcrmOverShoulderAds;
        GCamEval.CrossfadeAlpha := 1.0;
      end else
      if GCamModeStr = 'sprint' then
      begin
        GCamEval.ActiveMode := gcrmSprintWideChase;
        GCamEval.CrossfadeAlpha := 1.0;
      end else
        GCamEval.ActiveMode := gcrmCombatLockOn;

      GCamRep := GCamEval.EvaluateCameraSystem;
      GCamEval.SpawnCameraStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Gameplay Camera System');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', Abs(GCamRep.BlendWeightSum - 1.0) < 1e-3);
        OutPayload.Add('activeStackLayerCount', GCamRep.ActiveStackLayerCount);
        OutPayload.Add('blendedFieldOfViewDeg', GCamRep.BlendedFieldOfViewDeg);
        OutPayload.Add('effectiveArmLengthM', GCamRep.EffectiveArmLengthM);
        OutPayload.Add('collisionPushActive', GCamRep.CollisionPushActive);
        OutPayload.Add('collisionPushCompressionM', GCamRep.CollisionPushCompressionM);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GCamEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_profile_zen_ddc_iostore' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ZenModeStr := 'warm';
    ZenDedup := true;
    if ArgsObj <> nil then
    begin
      ZenModeStr := LowerCase(ArgsObj.Get('cacheMode', 'warm'));
      ZenDedup := ArgsObj.Get('deduplicateChunks', true);
    end;

    ZenProf := TZenDdcIoStoreProfiler.Create;
    try
      ZenProf.EnableBlockDeduplication := ZenDedup;
      if ZenModeStr = 'cold' then
        ZenProf.CacheMode := ddcmColdFirstCook
      else if ZenModeStr = 'cloud' then
        ZenProf.CacheMode := ddcmSharedCloudStudioSync
      else
        ZenProf.CacheMode := ddcmWarmZenLocalCache;

      ZenRep := ZenProf.ProfileZenDdcAndIoStore;
      ZenProf.SpawnZenStorageRackInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Profile Zen DDC & IoStore');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ZenRep.UniqueUcasChunkCount > 0);
        OutPayload.Add('overallDdcHitRatePercent', ZenRep.OverallDdcHitRatePercent);
        OutPayload.Add('speedupFactorX', ZenRep.SpeedupFactorX);
        OutPayload.Add('uniqueUcasChunkCount', ZenRep.UniqueUcasChunkCount);
        OutPayload.Add('deduplicatedDuplicateChunks', ZenRep.DeduplicatedDuplicateChunks);
        OutPayload.Add('packedUcasContainerMb', ZenRep.PackedUcasContainerMb);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ZenProf);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_pixel_webrtc' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PixProfStr := 'wifi5g';
    PixU := 0.62;
    PixV := 0.44;
    if ArgsObj <> nil then
    begin
      PixProfStr := LowerCase(ArgsObj.Get('networkProfile', 'wifi5g'));
      PixU := EnsureRange(JsonGetFloat(ArgsObj, 'cursorU', 0.62), 0.0, 1.0);
      PixV := EnsureRange(JsonGetFloat(ArgsObj, 'cursorV', 0.44), 0.0, 1.0);
    end;

    PixSess := TPixelStreaming2Session.Create;
    try
      PixSess.NormalizedCursorUV := Vector2(PixU, PixV);
      if PixProfStr = 'fiber' then
        PixSess.NetworkProfile := psnpLanFiber50Mbps
      else if PixProfStr = '4g' then
        PixSess.NetworkProfile := psnpCongested4GLossy
      else if PixProfStr = 'freezeframe' then
        PixSess.NetworkProfile := psnpFreezeFrameSnapshot
      else
        PixSess.NetworkProfile := psnpWifi5G18Mbps;

      PixRep := PixSess.EvaluateWebRtcStream;
      PixSess.SpawnPixelStreamStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Pixel Streaming 2');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PixRep.ConnectedPeerCount > 0);
        OutPayload.Add('streamWidthPx', PixRep.StreamWidthPx);
        OutPayload.Add('streamHeightPx', PixRep.StreamHeightPx);
        OutPayload.Add('targetFps', PixRep.TargetFps);
        OutPayload.Add('targetBitrateMbps', PixRep.TargetBitrateMbps);
        OutPayload.Add('glassToGlassLatencyMs', PixRep.GlassToGlassLatencyMs);
        OutPayload.Add('freezeFrameActive', PixRep.FreezeFrameActive);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PixSess);
    end;
    Exit;
  end;

  if ToolName = 'cge_run_functional_tests' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    FuncInjectReg := false;
    FuncTol := 0.025;
    if ArgsObj <> nil then
    begin
      FuncInjectReg := ArgsObj.Get('injectRegression', false);
      FuncTol := EnsureRange(JsonGetFloat(ArgsObj, 'pixelTolerance', 0.025), 0.002, 0.25);
    end;

    FuncRunner := TFunctionalTestFrontendRunner.Create;
    try
      FuncRunner.InjectShaderRegression := FuncInjectReg;
      FuncRunner.PixelTolerance01 := FuncTol;
      FuncRep := FuncRunner.RunFunctionalTestSuite;
      FuncRunner.SpawnFunctionalTestArenaInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Run Functional Test Suite');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', FuncRep.TotalSpecCount = 8);
        OutPayload.Add('suiteAllGreen', FuncRep.SuiteAllGreen);
        OutPayload.Add('passedSpecCount', FuncRep.PassedSpecCount);
        OutPayload.Add('failedSpecCount', FuncRep.FailedSpecCount);
        OutPayload.Add('imageRmse01', FuncRep.ImageRmse01);
        OutPayload.Add('imagePsnrDb', FuncRep.ImagePsnrDb);
        OutPayload.Add('imageSsim01', FuncRep.ImageSsim01);
        OutPayload.Add('failedPixelRatioPercent', FuncRep.FailedPixelRatioPercent);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(FuncRunner);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_dataflow_fracture' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    DfPatStr := 'voronoi';
    DfStrain := 420.0;
    DfExplode := 0.36;
    if ArgsObj <> nil then
    begin
      DfPatStr := LowerCase(ArgsObj.Get('pattern', 'voronoi'));
      DfStrain := EnsureRange(JsonGetFloat(ArgsObj, 'impactStrainKPa', 420.0), 0.0, 2000.0);
      DfExplode := EnsureRange(JsonGetFloat(ArgsObj, 'explodeFactor', 0.36), 0.0, 1.5);
    end;

    DfEval := TDataflowFractureEvaluator.Create;
    try
      if DfPatStr = 'radial' then
        DfEval.Pattern := dfpRadialImpactSpiderweb
      else if DfPatStr = 'brick' then
        DfEval.Pattern := dfpMasonryBrickCoursed
      else
        DfEval.Pattern := dfpUniformVoronoi;
      DfEval.AppliedImpactStrainKPa := DfStrain;
      DfEval.ExplodedViewFactor := DfExplode;

      DfRep := DfEval.EvaluateDataflowGraph;
      DfEval.SpawnFractureCollectionInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Dataflow Fracture');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', DfRep.Level2LeafShardCount > 0);
        OutPayload.Add('level1ClusterCount', DfRep.Level1ClusterCount);
        OutPayload.Add('level2LeafShardCount', DfRep.Level2LeafShardCount);
        OutPayload.Add('connectivityEdgeCount', DfRep.ConnectivityEdgeCount);
        OutPayload.Add('intactConnectivityEdges', DfRep.IntactConnectivityEdges);
        OutPayload.Add('brokenShardCount', DfRep.BrokenShardCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(DfEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_tailor_chaos_cloth_panels' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ClothFabStr := 'silk';
    ClothWind := 4.2;
    if ArgsObj <> nil then
    begin
      ClothFabStr := LowerCase(ArgsObj.Get('fabricPreset', 'silk'));
      ClothWind := EnsureRange(JsonGetFloat(ArgsObj, 'windMps', 4.2), 0.0, 20.0);
    end;

    ClothTailor := TChaosClothPanelTailor.Create;
    try
      if ClothFabStr = 'wool' then
        ClothTailor.FabricPreset := cfpHeavyWoolSurcoat
      else if ClothFabStr = 'kevlar' then
        ClothTailor.FabricPreset := cfpTacticalBallisticVest
      else
        ClothTailor.FabricPreset := cfpSilkFlowingTunic;
      ClothTailor.WindVelocityMps := ClothWind;

      ClothRep := ClothTailor.TailorAndDrapeGarment;
      ClothTailor.SpawnDrapedMannequinInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Tailor Chaos Cloth Panels');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ClothRep.CapsulePenetrationCount = 0);
        OutPayload.Add('patternPanelCount', ClothRep.PatternPanelCount);
        OutPayload.Add('seamStitchCount', ClothRep.SeamStitchCount);
        OutPayload.Add('maxSeamResidualMm', ClothRep.MaxSeamResidualMm);
        OutPayload.Add('warpStretchStiffness', ClothRep.WarpStretchStiffness);
        OutPayload.Add('drapedHemDropMeters', ClothRep.DrapedHemDropMeters);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ClothTailor);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_nanite_displacement' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NanSurfStr := 'cobblestone';
    NanEdgePx := 2.0;
    NanMagCm := 22.0;
    if ArgsObj <> nil then
    begin
      NanSurfStr := LowerCase(ArgsObj.Get('surface', 'cobblestone'));
      NanEdgePx := EnsureRange(JsonGetFloat(ArgsObj, 'targetEdgePixels', 2.0), 1.0, 16.0);
      NanMagCm := EnsureRange(JsonGetFloat(ArgsObj, 'magnitudeCm', 22.0), 0.0, 80.0);
    end;

    NanTessEval := TNaniteTessellationEvaluator.Create;
    try
      if NanSurfStr = 'basalt' then
        NanTessEval.SurfaceKind := ndsMoltenBasaltFissures
      else if NanSurfStr = 'relief' then
        NanTessEval.SurfaceKind := ndsCarvedCelticRelief
      else
        NanTessEval.SurfaceKind := ndsCobblestoneCourtyard;
      NanTessEval.TargetEdgePixels := NanEdgePx;
      NanTessEval.DisplacementMagnitudeCm := NanMagCm;

      NanTessRep := NanTessEval.EvaluateNaniteTessellation;
      NanTessEval.SpawnTessellatedSurfaceInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Nanite Tessellation');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NanTessRep.SharedEdgeCrackCount = 0);
        OutPayload.Add('microTessellatedTriangleCount', NanTessRep.MicroTessellatedTriangleCount);
        OutPayload.Add('tessellationAmplificationX', NanTessRep.TessellationAmplificationX);
        OutPayload.Add('sharedEdgeCrackCount', NanTessRep.SharedEdgeCrackCount);
        OutPayload.Add('minDisplacedHeightCm', NanTessRep.MinDisplacedHeightCm);
        OutPayload.Add('maxDisplacedHeightCm', NanTessRep.MaxDisplacedHeightCm);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NanTessEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_march_heterogeneous_volumes' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    HetPresStr := 'fireball';
    HetKelvin := 3200.0;
    if ArgsObj <> nil then
    begin
      HetPresStr := LowerCase(ArgsObj.Get('preset', 'fireball'));
      HetKelvin := EnsureRange(JsonGetFloat(ArgsObj, 'blackbodyKelvin', 3200.0), 800.0, 4800.0);
    end;

    HetMarch := THeterogeneousVolumeMarcher.Create;
    try
      if HetPresStr = 'smoke' then
        HetMarch.Preset := hvpDenseIndustrialSmoke
      else if HetPresStr = 'local_fog' then
        HetMarch.Preset := hvpSwampLocalGroundFog
      else
        HetMarch.Preset := hvpPyroclasticFireballPlume;
      HetMarch.BlackbodyScaleKelvin := HetKelvin;

      HetRep := HetMarch.MarchHeterogeneousVolume;
      HetMarch.SpawnVolumetricStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP March Heterogeneous Volumes');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', HetRep.OccupiedSparseBrickCount > 0);
        OutPayload.Add('occupiedSparseBrickCount', HetRep.OccupiedSparseBrickCount);
        OutPayload.Add('emptySpaceSkipPercent', HetRep.EmptySpaceSkipPercent);
        OutPayload.Add('peakTemperatureKelvin', HetRep.PeakTemperatureKelvin);
        OutPayload.Add('analyticLocalFogOpticalDepth', HetRep.AnalyticLocalFogOpticalDepth);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(HetMarch);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_ml_deformer' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MlKernStr := 'neural_morph';
    MlFlexDeg := 112.0;
    if ArgsObj <> nil then
    begin
      MlKernStr := LowerCase(ArgsObj.Get('kernel', 'neural_morph'));
      MlFlexDeg := EnsureRange(JsonGetFloat(ArgsObj, 'elbowFlexionDeg', 112.0), 0.0, 135.0);
    end;

    MlDefEval := TSkeletalMlDeformerEvaluator.Create;
    try
      if MlKernStr = 'lbs' then
        MlDefEval.ActiveKernel := mdkLinearBlendLbs
      else if MlKernStr = 'dqs' then
        MlDefEval.ActiveKernel := mdkDualQuaternionDqs
      else
        MlDefEval.ActiveKernel := mdkNeuralMorphMlDeformer;
      MlDefEval.ElbowFlexionDeg := MlFlexDeg;

      MlDefRep := MlDefEval.EvaluateDeformerGraph;
      MlDefEval.SpawnDeformedLimbInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Skeletal ML Deformer');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MlDefRep.VolumeRetentionPercent > 50.0);
        OutPayload.Add('volumeRetentionPercent', MlDefRep.VolumeRetentionPercent);
        OutPayload.Add('groundTruthFemRmseMm', MlDefRep.GroundTruthFemRmseMm);
        OutPayload.Add('peakNeuralDeltaMm', MlDefRep.PeakNeuralDeltaMm);
        OutPayload.Add('activeMorphBasisCount', MlDefRep.ActiveMorphBasisCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MlDefEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_configure_ndisplay_icvfx' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NDispYaw := 18.0;
    NDispChroma := false;
    if ArgsObj <> nil then
    begin
      NDispYaw := EnsureRange(JsonGetFloat(ArgsObj, 'cameraYawDeg', 18.0), -90.0, 90.0);
      NDispChroma := ArgsObj.Get('chromakey', false);
    end;

    NDispCfg := TNDisplayIcvfxConfigurator.Create;
    try
      NDispCfg.CameraTrackYawDeg := NDispYaw;
      NDispCfg.ChromakeyEnabled := NDispChroma;
      NDispRep := NDispCfg.EvaluateIcvfxStage;
      NDispCfg.SpawnIcvfxVolumeInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Configure nDisplay ICVFX Stage');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NDispRep.AllNodesGenlockSynced);
        OutPayload.Add('totalLedCabinetCount', NDispRep.TotalLedCabinetCount);
        OutPayload.Add('innerFrustumCabinetCount', NDispRep.InnerFrustumCabinetCount);
        OutPayload.Add('chromakeyModeEnabled', NDispRep.ChromakeyModeEnabled);
        OutPayload.Add('maxGenlockDriftMicroseconds', NDispRep.MaxGenlockDriftMicroseconds);
        OutPayload.Add('peakWallLuminanceNits', NDispRep.PeakWallLuminanceNits);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NDispCfg);
    end;
    Exit;
  end;

  if ToolName = 'cge_patch_dmx_sacn_fixtures' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    DmxCueStr := 'neon_fan';
    DmxDim := 0.92;
    if ArgsObj <> nil then
    begin
      DmxCueStr := LowerCase(ArgsObj.Get('cue', 'neon_fan'));
      DmxDim := EnsureRange(JsonGetFloat(ArgsObj, 'masterDimmer', 0.92), 0.0, 1.0);
    end;

    DmxPatch := TDmxLightingConsolePatcher.Create;
    try
      if DmxCueStr = 'gold_cross' then
        DmxPatch.ActiveCue := dscpGoldenEncoreCrossBeam
      else if DmxCueStr = 'emerald_matrix' then
        DmxPatch.ActiveCue := dscpEmeraldLaserMatrix
      else
        DmxPatch.ActiveCue := dscpCyberpunkNeonFan;
      DmxPatch.MasterDimmer01 := DmxDim;

      DmxRep := DmxPatch.EvaluateDmxUniverse;
      DmxPatch.SpawnDmxStageTrussInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Patch DMX sACN Universe');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', DmxRep.AddressConflictCount = 0);
        OutPayload.Add('occupiedDmxChannels', DmxRep.OccupiedDmxChannels);
        OutPayload.Add('addressConflictCount', DmxRep.AddressConflictCount);
        OutPayload.Add('patchedFixtureCount', DmxRep.PatchedFixtureCount);
        OutPayload.Add('pixelMappedCellCount', DmxRep.PixelMappedCellCount);
        OutPayload.Add('meanDimmerPercent', DmxRep.MeanDimmerPercent);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(DmxPatch);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_zonegraph_pedestrians' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ZoneModeStr := 'walk_open';
    ZoneSimT := 4.2;
    if ArgsObj <> nil then
    begin
      ZoneModeStr := LowerCase(ArgsObj.Get('trafficMode', 'walk_open'));
      ZoneSimT := Max(0.0, JsonGetFloat(ArgsObj, 'simTimeSec', 4.2));
    end;

    ZoneSim := TZoneGraphSmartObjectSimulator.Create;
    try
      if ZoneModeStr = 'vehicle_hold' then
        ZoneSim.TrafficMode := ztsVehiclePriorityHold
      else if ZoneModeStr = 'rush_hour' then
        ZoneSim.TrafficMode := ztsRushHourPlazaSurge
      else
        ZoneSim.TrafficMode := ztsWalkCrosswalkOpen;
      ZoneSim.SimTimeSec := ZoneSimT;

      ZoneRep := ZoneSim.SimulateZoneGraphStep;
      ZoneSim.SpawnZoneGraphPlazaInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Simulate ZoneGraph Pedestrians & SmartObjects');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ZoneRep.SlotConflictCount = 0);
        OutPayload.Add('totalBezierLanes', ZoneRep.TotalBezierLanes);
        OutPayload.Add('openCrosswalkLanes', ZoneRep.OpenCrosswalkLanes);
        OutPayload.Add('claimedOrOccupiedSlots', ZoneRep.ClaimedOrOccupiedSlots);
        OutPayload.Add('slotConflictCount', ZoneRep.SlotConflictCount);
        OutPayload.Add('waitingAtRedSignalCount', ZoneRep.WaitingAtRedSignalCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ZoneSim);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_world_partition_grid' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    WpLayerStr := 'combined';
    WpPin := True;
    WpRange := 235.0;
    if ArgsObj <> nil then
    begin
      WpLayerStr := LowerCase(ArgsObj.Get('gridLayer', 'combined'));
      WpPin := ArgsObj.Get('marqueePin', True);
      WpRange := EnsureRange(JsonGetFloat(ArgsObj, 'loadingRangeM', 235.0), 100.0, 450.0);
    end;

    WpAud := TWorldPartition2dGridAuditor.Create;
    try
      if WpLayerStr = 'main_128m' then
        WpAud.ActiveGridLayer := wglpMainGrid128m
      else if WpLayerStr = 'vista_512m' then
        WpAud.ActiveGridLayer := wglpVistaGrid512mHlod
      else
        WpAud.ActiveGridLayer := wglpCombinedMultiGrid;
      WpAud.MarqueePinEnabled := WpPin;
      WpAud.LoadingRangeM := WpRange;

      WpRep := WpAud.EvaluateWorldPartitionGrid;
      WpAud.SpawnWorldPartitionGridInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Audit World Partition 2D Grid');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', WpRep.MemorySavedPercent > 40.0);
        OutPayload.Add('streamingActiveCellCount', WpRep.StreamingActiveCellCount);
        OutPayload.Add('editorPinnedCellCount', WpRep.EditorPinnedCellCount);
        OutPayload.Add('hlodVistaCellCount', WpRep.HlodVistaCellCount);
        OutPayload.Add('unloadedCulledCellCount', WpRep.UnloadedCulledCellCount);
        OutPayload.Add('memorySavedPercent', WpRep.MemorySavedPercent);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(WpAud);
    end;
    Exit;
  end;

  Handled := false;
end;

function TCastleMcpServer.ExecuteMcpToolBatch3(const ToolName: String;
  const ArgsObj: TJSONObject; out IsToolError, Handled: Boolean): TJSONObject;

  function RequireAutonomy(const MinMode: TMcpAutonomyMode;
    out DeniedResult: TJSONObject): Boolean;
  begin
    Result := Ord(FAutonomyMode) >= Ord(MinMode);
    if not Result then
    begin
      IsToolError := true;
      DeniedResult := MakeToolTextResult(Format(
        'Tool "%s" requires autonomy mode "%s", but current mode is "%s".',
        [ToolName, McpAutonomyModeToString(MinMode), McpAutonomyModeToString(FAutonomyMode)]),
        true);
    end;
  end;

var
  DesignRoot, DesignOwner: TComponent;
  DesignUrl: String;
  DesignModified: Boolean;
  OutPayload: TJSONObject;
  HordeOrch: TUnrealHordeUbaOrchestrator;
  HordePresetStr: String;
  HordeWarm: Boolean;
  HordeRep: THordeUbaOrchestrationReport;
  UsdComp: TUsdStageLayerComposer;
  UsdVarStr: String;
  UsdLoadPay: Boolean;
  UsdRep: TUsdStageComposeReport;
  CompShot: TComposurePlateCompositor;
  CompBackStr: String;
  CompDespill: Boolean;
  CompRep: TComposureCompositeReport;
  AvaEval: TMotionDesignClonerEvaluator;
  AvaLayoutStr, AvaEffStr: String;
  AvaRep: TAvaMotionClonerReport;
  ModVehSim: TChaosModularVehicleSimulator;
  ModVehPresetStr: String;
  ModVehRep: TChaosModularClusterReport;
  WaterSim: TWaterBuoyancyPontoonSimulator;
  WaterStateStr: String;
  WaterTimeS: Single;
  WaterRep: TWaterBuoyancyReport;
  Fluid3dSol: TNiagaraFluidsGrid3dSolver;
  Fluid3dTempStr: String;
  Fluid3dIters: Integer;
  Fluid3dRep: TNiagaraFluid3dReport;
  MassAvdEval: TMassAvoidanceLodEvaluator;
  MassAvdScenStr: String;
  MassAvdRep: TMassAvoidanceLodReport;
  MotWarpSol: TMotionWarpingWindowSolver;
  MotWarpTgtStr: String;
  MotWarpSkew: Boolean;
  MotWarpRep: TMotionWarpReport;
  SlateProf: TWidgetReflectorSlateProfiler;
  SlateInv: Boolean;
  SlateDpiStr: String;
  SlateRep: TSlateReflectorReport;
  CotfStrm: TZenCookOnTheFlyStreamer;
  CotfPresetStr: String;
  CotfHotReload: Boolean;
  CotfRep: TZenCookOnTheFlyReport;
  PtInteg: TPathTracerReferenceIntegrator;
  PtSpp, PtBounces: Integer;
  PtOidn: Boolean;
  PtRep: TPathTracerReport;
  GrassBld: TLandscapeGrassWpoBuilder;
  GrassPresetStr: String;
  GrassWpoRad: Single;
  GrassRep: TLandscapeGrassWpoReport;
  RbfSol: TRbfPoseDriverSolver;
  RbfPoseStr, RbfKernelStr: String;
  RbfRep: TRbfPoseDriverReport;
  AudEval: TAudioInsightsModulationEvaluator;
  AudMixStr: String;
  AudMaxPhys: Integer;
  AudRep: TAudioInsightsModulationReport;
  NavInvMgr: TNavMeshInvokerPoolManager;
  NavInvScenStr: String;
  NavInvPoolCap: Integer;
  NavInvRep: TNavInvokerPoolReport;
  ValGate: TDataValidationChangelistGate;
  ValAutoFix: Boolean;
  ValRep: TDataValidationReport;
  PcgGramAsm: TPcgSubdivisionGrammarAssembler;
  PcgGramArchStr: String;
  PcgGramSpan: Single;
  PcgGramFloors: Integer;
  PcgGramRep: TPcgGrammarSubdivisionReport;
  SeqTwEval: TSequencerTimeWarpLayersEvaluator;
  SeqTwPresetStr: String;
  SeqTwAdd: Boolean;
  SeqTwRep: TSequencerTimeWarpReport;
  LumInsp: TLumenCardAtlasInspector;
  LumPresetStr: String;
  LumMaxCards: Integer;
  LumRep: TLumenCardAtlasReport;
  MemTrk: TMemoryInsightsLlmTracker;
  MemQueryStr: String;
  MemRep: TMemoryInsightsLlmReport;
  SvtAud: TSvtVirtualTexturePoolAuditor;
  SvtScenStr: String;
  SvtScale: Double;
  SvtRep: TSvtVirtualTexturePoolReport;
  CchPlr: TChaosCacheCollectionPlayer;
  CchModeStr: String;
  CchRep: TChaosCachePlayerReport;
  NanSkelEv: TNaniteSkeletalSkinningEvaluator;
  NanSkelStr: String;
  NanSkelRep: TNaniteSkeletalSkinningReport;
  PsoAud: TPsoPrecacheBundleAuditor;
  PsoStratStr: String;
  PsoRep: TPsoPrecacheBundleReport;
  BagPkr: TInstancedStructPropertyBagPacker;
  BagModeStr: String;
  BagRep: TInstancedStructBagReport;
  CageBkr: TModelingCageAttributeBaker;
  CagePreStr: String;
  CageRep: TModelingCageBakeReport;
  AnxExec: TAnimNextScheduleExecutor;
  AnxPreStr: String;
  AnxRep: TAnimNextScheduleReport;
  CcrGrd: TColorCorrectRegionsGrader;
  CcrLookStr: String;
  CcrRep: TColorCorrectRegionsReport;
  ExrStrm: TElectraImgMediaExrStreamer;
  ExrPreStr: String;
  ExrRep: TElectraImgMediaReport;
  PakPrt: TAssetAuditPakchunkPartitioner;
  PakModeStr: String;
  PakRep: TAssetAuditPakchunkReport;
  DayVlt: TDaySequenceCelestialVault;
  DayScenStr: String;
  DayRep: TDaySequenceVaultReport;
  MhaSlv: TMetaHumanAnimatorSolver;
  MhaSrcStr: String;
  MhaRep: TMetaHumanAnimatorReport;
  TexBkr: TTextureGraphProceduralBaker;
  TexPreStr: String;
  TexRep: TTextureGraphBakeReport;
  RewTrc: TRewindDebuggerAnimTrace;
  RewBkStr: String;
  RewRep: TRewindDebuggerTraceReport;
  SwbCnc: TSwitchboardMultiUserConcert;
  SwbModeStr: String;
  SwbRep: TSwitchboardConcertReport;

  function RequireOpenDesign(const RequiredMode: TMcpAutonomyMode; out ErrRes: TJSONObject): Boolean;
  begin
    if not RequireAutonomy(RequiredMode, ErrRes) then
      Exit(False);
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      ErrRes := MakeToolTextResult('No design is currently open.', true);
      Exit(False);
    end;
    Result := True;
  end;

  procedure MarkDesignModified(const Summary: String);
  begin
    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Summary);
  end;

begin
  Result := nil;
  IsToolError := false;
  Handled := true;

  if ToolName = 'cge_orchestrate_horde_uba' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    HordePresetStr := 'studio_128';
    HordeWarm := True;
    if ArgsObj <> nil then
    begin
      HordePresetStr := LowerCase(ArgsObj.Get('farmPreset', 'studio_128'));
      HordeWarm := ArgsObj.Get('warmCache', True);
    end;

    HordeOrch := TUnrealHordeUbaOrchestrator.Create;
    try
      if HordePresetStr = 'cloud_256' then
        HordeOrch.FarmPreset := uftpCloudBurst256Core16Nodes
      else if HordePresetStr = 'local_16' then
        HordeOrch.FarmPreset := uftpLocal16CoreOnly
      else
        HordeOrch.FarmPreset := uftpStudioCluster128Core8Nodes;
      HordeOrch.WarmVfsCache := HordeWarm;

      HordeRep := HordeOrch.OrchestrateBuildGraphAndUba;
      HordeOrch.SpawnHordeUbaClusterInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Orchestrate Horde BuildGraph & UBA Farm');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', HordeRep.CyclicDependencyCount = 0);
        OutPayload.Add('cyclicDependencyCount', HordeRep.CyclicDependencyCount);
        OutPayload.Add('remoteAgentCount', HordeRep.RemoteAgentCount);
        OutPayload.Add('totalLogicalCores', HordeRep.TotalLogicalCores);
        OutPayload.Add('speedupFactorX', HordeRep.SpeedupFactorX);
        OutPayload.Add('vfsCasHitRatePercent', HordeRep.VfsCasHitRatePercent);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(HordeOrch);
    end;
    Exit;
  end;

  if ToolName = 'cge_compose_usd_stage' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    UsdVarStr := 'cyberpunk';
    UsdLoadPay := True;
    if ArgsObj <> nil then
    begin
      UsdVarStr := LowerCase(ArgsObj.Get('variant', 'cyberpunk'));
      UsdLoadPay := ArgsObj.Get('loadPayloads', True);
    end;

    UsdComp := TUsdStageLayerComposer.Create;
    try
      if UsdVarStr = 'sandstorm' then
        UsdComp.ActiveVariant := ulvpWeatheredSandstorm
      else if UsdVarStr = 'pristine' then
        UsdComp.ActiveVariant := ulvpPristineArchitectural
      else
        UsdComp.ActiveVariant := ulvpCyberpunkNeonOvercast;
      UsdComp.LoadPayloads := UsdLoadPay;

      UsdRep := UsdComp.ComposeUsdStage;
      UsdComp.SpawnUsdStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Compose OpenUSD Stage');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', UsdRep.SublayerCount = 4);
        OutPayload.Add('activeSublayerCount', UsdRep.ActiveSublayerCount);
        OutPayload.Add('loadedPayloadPrimCount', UsdRep.LoadedPayloadPrimCount);
        OutPayload.Add('unloadedPayloadPrimCount', UsdRep.UnloadedPayloadPrimCount);
        OutPayload.Add('residentStageRamMB', UsdRep.ResidentStageRamMB);
        OutPayload.Add('payloadSavingsPercent', UsdRep.PayloadSavingsPercent);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(UsdComp);
    end;
    Exit;
  end;

  if ToolName = 'cge_composite_composure_plate' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CompBackStr := 'green';
    CompDespill := True;
    if ArgsObj <> nil then
    begin
      CompBackStr := LowerCase(ArgsObj.Get('keyBacking', 'green'));
      CompDespill := ArgsObj.Get('despill', True);
    end;

    CompShot := TComposurePlateCompositor.Create;
    try
      if CompBackStr = 'blue' then
        CompShot.KeyBacking := ckbkCobaltBlueScreen
      else
        CompShot.KeyBacking := ckbkEmeraldGreenScreen;
      CompShot.DespillEnabled := CompDespill;

      CompRep := CompShot.EvaluateComposureShot;
      CompShot.SpawnComposureStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Composite Composure Plate');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CompRep.ForegroundMatteCoveragePct > 5.0);
        OutPayload.Add('foregroundMatteCoveragePct', CompRep.ForegroundMatteCoveragePct);
        OutPayload.Add('residualChromaSpillPct', CompRep.ResidualChromaSpillPct);
        OutPayload.Add('maxLensRegistrationErrPx', CompRep.MaxLensRegistrationErrPx);
        OutPayload.Add('totalCompGpuMs', CompRep.TotalCompGpuMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CompShot);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_ava_motion_cloner' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    AvaLayoutStr := 'honeycomb';
    AvaEffStr := 'push';
    if ArgsObj <> nil then
    begin
      AvaLayoutStr := LowerCase(ArgsObj.Get('layout', 'honeycomb'));
      AvaEffStr := LowerCase(ArgsObj.Get('effectorMode', 'push'));
    end;

    AvaEval := TMotionDesignClonerEvaluator.Create;
    try
      if AvaLayoutStr = 'spiral' then
        AvaEval.LayoutKind := aclkPhyllotaxisGoldenSpiral64
      else if AvaLayoutStr = 'grid' then
        AvaEval.LayoutKind := aclkRectilinearMatrix8x8
      else
        AvaEval.LayoutKind := aclkHoneycombHexGrid64;

      if AvaEffStr = 'step' then
        AvaEval.EffectorMode := aemkDiagonalStepCascade
      else if AvaEffStr = 'ripple' then
        AvaEval.EffectorMode := aemkRadialVortexRipple
      else
        AvaEval.EffectorMode := aemkSphericalPushWave;

      AvaRep := AvaEval.EvaluateClonerAndEffectors;
      AvaEval.SpawnClonerBroadcastStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Motion Design Cloner');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', AvaRep.TotalCloneCount = 64);
        OutPayload.Add('totalCloneCount', AvaRep.TotalCloneCount);
        OutPayload.Add('affectedCloneCount', AvaRep.AffectedCloneCount);
        OutPayload.Add('meanElevationLiftM', AvaRep.MeanElevationLiftM);
        OutPayload.Add('maxCloneScale', AvaRep.MaxCloneScale);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(AvaEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_chaos_modular_cluster' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ModVehPresetStr := 'full_8';
    if ArgsObj <> nil then
      ModVehPresetStr := LowerCase(ArgsObj.Get('preset', 'full_8'));

    ModVehSim := TChaosModularVehicleSimulator.Create;
    try
      if ModVehPresetStr = 'port_damage' then
        ModVehSim.ActivePreset := cmrpPortSideDetachedDamage
      else if ModVehPresetStr = 'jet_scout' then
        ModVehSim.ActivePreset := cmrpLightweightJetScout
      else
        ModVehSim.ActivePreset := cmrpFullArmored8ModuleUnion;

      ModVehRep := ModVehSim.EvaluateClusterUnion;
      ModVehSim.SpawnModularClusterInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Simulate Chaos Modular ClusterUnion');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ModVehRep.AttachedModuleCount >= 5);
        OutPayload.Add('attachedModuleCount', ModVehRep.AttachedModuleCount);
        OutPayload.Add('detachedDebrisCount', ModVehRep.DetachedDebrisCount);
        OutPayload.Add('totalClusterMassKg', ModVehRep.TotalClusterMassKg);
        OutPayload.Add('thrustToWeightRatio', ModVehRep.ThrustToWeightRatio);
        OutPayload.Add('asymmetricYawTorqueNm', ModVehRep.AsymmetricYawTorqueNm);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ModVehSim);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_water_buoyancy_pontoons' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    WaterStateStr := 'gale';
    WaterTimeS := 3.4;
    if ArgsObj <> nil then
    begin
      WaterStateStr := LowerCase(ArgsObj.Get('seaState', 'gale'));
      WaterTimeS := Max(0.0, JsonGetFloat(ArgsObj, 'simTimeSec', 3.4));
    end;

    WaterSim := TWaterBuoyancyPontoonSimulator.Create;
    try
      if WaterStateStr = 'calm' then
        WaterSim.SeaState := wsspCalmHarborSwell
      else if WaterStateStr = 'cargo' then
        WaterSim.SeaState := wsspHeavyCargoBallastTrim
      else
        WaterSim.SeaState := wsspBeaufort7GaleCrossSea;
      WaterSim.SimTimeSec := WaterTimeS;

      WaterRep := WaterSim.EvaluatePontoonBuoyancy;
      WaterSim.SpawnGerstnerHullInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Simulate Water Gerstner Buoyancy');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', WaterRep.SubmergedPontoonCount >= 2);
        OutPayload.Add('submergedPontoonCount', WaterRep.SubmergedPontoonCount);
        OutPayload.Add('totalBuoyancyForceKn', WaterRep.TotalBuoyancyForceKn);
        OutPayload.Add('hullPitchDeg', WaterRep.HullPitchDeg);
        OutPayload.Add('hullRollDeg', WaterRep.HullRollDeg);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(WaterSim);
    end;
    Exit;
  end;

  if ToolName = 'cge_solve_niagara_grid3d_fluids' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    Fluid3dTempStr := 'pyro_gas';
    Fluid3dIters := 24;
    if ArgsObj <> nil then
    begin
      Fluid3dTempStr := LowerCase(ArgsObj.Get('template', 'pyro_gas'));
      Fluid3dIters := EnsureRange(ArgsObj.Get('jacobiIterations', 24), 2, 64);
    end;

    Fluid3dSol := TNiagaraFluidsGrid3dSolver.Create;
    try
      Fluid3dSol.JacobiIterations := Fluid3dIters;
      if Fluid3dTempStr = 'flip_tank' then
        Fluid3dSol.ActiveTemplate := nf3tFlipLiquidSplashTank
      else if Fluid3dTempStr = 'vortex_jet' then
        Fluid3dSol.ActiveTemplate := nf3tVorticityConfinementJet
      else
        Fluid3dSol.ActiveTemplate := nf3tGasBuoyantPyroPlume;

      Fluid3dRep := Fluid3dSol.SolveFluid3dStep;
      Fluid3dSol.SpawnNiagaraFluid3dInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Solve Niagara Grid3D Fluids');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', Fluid3dRep.ActiveFluidCellCount > 50);
        OutPayload.Add('activeFluidCellCount', Fluid3dRep.ActiveFluidCellCount);
        OutPayload.Add('postProjectDivergenceL2', Fluid3dRep.PostProjectDivergenceL2);
        OutPayload.Add('flipParticleCount', Fluid3dRep.FlipParticleCount);
        OutPayload.Add('flipToPicBlendRatio', Fluid3dRep.FlipToPicBlendRatio);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(Fluid3dSol);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_mass_avoidance_forces' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MassAvdScenStr := 'corridor';
    if ArgsObj <> nil then
      MassAvdScenStr := LowerCase(ArgsObj.Get('scenario', 'corridor'));

    MassAvdEval := TMassAvoidanceLodEvaluator.Create;
    try
      if MassAvdScenStr = 'concourse' then
        MassAvdEval.Scenario := mcspFourWayConcourseCross
      else if MassAvdScenStr = 'pillars' then
        MassAvdEval.Scenario := mcspDensePillarBottleneck
      else
        MassAvdEval.Scenario := mcspCounterFlowCorridor32;

      MassAvdRep := MassAvdEval.EvaluateAvoidanceAndLod;
      MassAvdEval.SpawnMassAvoidanceInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate MassAvoidance & MassLOD');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MassAvdRep.CapsuleOverlapCount = 0);
        OutPayload.Add('capsuleOverlapCount', MassAvdRep.CapsuleOverlapCount);
        OutPayload.Add('highLodCount', MassAvdRep.HighLodCount);
        OutPayload.Add('mediumLodCount', MassAvdRep.MediumLodCount);
        OutPayload.Add('lowLodCount', MassAvdRep.LowLodCount);
        OutPayload.Add('offLodCount', MassAvdRep.OffLodCount);
        OutPayload.Add('lodTickCpuSavedPct', MassAvdRep.LodTickCpuSavedPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MassAvdEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_warp_root_motion_sync_points' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MotWarpTgtStr := 'mantle';
    MotWarpSkew := True;
    if ArgsObj <> nil then
    begin
      MotWarpTgtStr := LowerCase(ArgsObj.Get('target', 'mantle'));
      MotWarpSkew := ArgsObj.Get('skewWarp', True);
    end;

    MotWarpSol := TMotionWarpingWindowSolver.Create;
    try
      if MotWarpTgtStr = 'vault' then
        MotWarpSol.TargetPreset := mwtpShortBarricadeVault125m
      else if MotWarpTgtStr = 'rooftop' then
        MotWarpSol.TargetPreset := mwtpHighRooftopLeap360m
      else
        MotWarpSol.TargetPreset := mwtpAngledWallMantle285m;

      if MotWarpSkew then
        MotWarpSol.ModifierKind := mwmkSkewWarpZeroError
      else
        MotWarpSol.ModifierKind := mwmkUnwarpedAuthoredClip;

      MotWarpRep := MotWarpSol.EvaluateMotionWarping;
      MotWarpSol.SpawnMotionWarpArcInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Warp Root-Motion Sync Points');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MotWarpRep.WarpWindowCount = 3);
        OutPayload.Add('warpWindowCount', MotWarpRep.WarpWindowCount);
        OutPayload.Add('apexSyncErrorMm', MotWarpRep.ApexSyncErrorMm);
        OutPayload.Add('landingSyncErrorMm', MotWarpRep.LandingSyncErrorMm);
        OutPayload.Add('warpedArcLengthM', MotWarpRep.WarpedArcLengthM);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MotWarpSol);
    end;
    Exit;
  end;

  if ToolName = 'cge_profile_slate_widget_reflector' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SlateInv := True;
    SlateDpiStr := '1440p';
    if ArgsObj <> nil then
    begin
      SlateInv := ArgsObj.Get('invalidationCache', True);
      SlateDpiStr := LowerCase(ArgsObj.Get('dpi', '1440p'));
    end;

    SlateProf := TWidgetReflectorSlateProfiler.Create;
    try
      SlateProf.InvalidationCacheEnabled := SlateInv;
      if SlateDpiStr = '4k' then
        SlateProf.DpiProfile := sdp4kUhdScale200
      else if SlateDpiStr = '1080p' then
        SlateProf.DpiProfile := sdp1080pScale100
      else
        SlateProf.DpiProfile := sdp1440pScale133;

      SlateRep := SlateProf.ProfileSlateHierarchy;
      SlateProf.SpawnHud3dExplodedLayersInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Profile Slate Widget Reflector');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SlateRep.TotalWidgetNodes = 8);
        OutPayload.Add('cachedStaticWidgetCount', SlateRep.CachedStaticWidgetCount);
        OutPayload.Add('frameRepaintedElements', SlateRep.FrameRepaintedElements);
        OutPayload.Add('paintSavingsPercent', SlateRep.PaintSavingsPercent);
        OutPayload.Add('slatePrepassAndPaintMs', SlateRep.SlatePrepassAndPaintMs);
        OutPayload.Add('hitPickedWidgetName', SlateRep.HitPickedWidgetName);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SlateProf);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_zen_cook_on_the_fly' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CotfPresetStr := 'all_4';
    CotfHotReload := True;
    if ArgsObj <> nil then
    begin
      CotfPresetStr := LowerCase(ArgsObj.Get('preset', 'all_4'));
      CotfHotReload := ArgsObj.Get('hotReload', True);
    end;

    CotfStrm := TZenCookOnTheFlyStreamer.Create;
    try
      CotfStrm.HotReloadEnabled := CotfHotReload;
      if CotfPresetStr = 'android_astc' then
        CotfStrm.ActivePreset := ctppAndroidAstcMobileFocus
      else if CotfPresetStr = 'linux_vulkan' then
        CotfStrm.ActivePreset := ctppLinuxVulkanDeckFocus
      else
        CotfStrm.ActivePreset := ctppMultiDevice4TargetsSimultaneous;

      CotfRep := CotfStrm.EvaluateCookOnTheFlySession;
      CotfStrm.SpawnCotfDeviceHubInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Stream Zen Cook-On-The-Fly');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CotfRep.ConnectedTargetCount >= 1);
        OutPayload.Add('connectedTargetCount', CotfRep.ConnectedTargetCount);
        OutPayload.Add('onDemandPackagesServed', CotfRep.OnDemandPackagesServed);
        OutPayload.Add('iterationBootSpeedupX', CotfRep.IterationBootSpeedupX);
        OutPayload.Add('hotReloadPushLatencyMs', CotfRep.HotReloadPushLatencyMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CotfStrm);
    end;
    Exit;
  end;

  if ToolName = 'cge_render_path_tracer_reference' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PtSpp := 256;
    PtBounces := 12;
    PtOidn := True;
    if ArgsObj <> nil then
    begin
      PtSpp := EnsureRange(ArgsObj.Get('spp', 256), 1, 16384);
      PtBounces := EnsureRange(ArgsObj.Get('maxBounces', 12), 1, 32);
      PtOidn := ArgsObj.Get('oidn', True);
    end;

    PtInteg := TPathTracerReferenceIntegrator.Create;
    try
      PtInteg.SamplesPerPixel := PtSpp;
      PtInteg.MaxBounces := PtBounces;
      PtInteg.DenoiserEnabled := PtOidn;

      PtRep := PtInteg.EvaluatePathTracerFrame;
      PtInteg.SpawnCornellPathSceneInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Render Reference Path Tracer');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PtRep.SamplesPerPixel >= 1);
        OutPayload.Add('samplesPerPixel', PtRep.SamplesPerPixel);
        OutPayload.Add('maxBounces', PtRep.MaxBounces);
        OutPayload.Add('rawMonteCarloRmse', PtRep.RawMonteCarloRmse);
        OutPayload.Add('postOidnDenoisedRmse', PtRep.PostOidnDenoisedRmse);
        OutPayload.Add('varianceReductionPct', PtRep.VarianceReductionPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PtInteg);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_landscape_grass_wpo' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GrassPresetStr := 'meadow';
    GrassWpoRad := 32.0;
    if ArgsObj <> nil then
    begin
      GrassPresetStr := LowerCase(ArgsObj.Get('preset', 'meadow'));
      GrassWpoRad := EnsureRange(JsonGetFloat(ArgsObj, 'wpoDisableRadiusM', 32.0), 10.0, 95.0);
    end;

    GrassBld := TLandscapeGrassWpoBuilder.Create;
    try
      GrassBld.WpoDisableRadiusM := GrassWpoRad;
      if GrassPresetStr = 'alpine' then
        GrassBld.ActivePreset := lgpAlpineHeatherScree
      else if GrassPresetStr = 'savanna' then
        GrassBld.ActivePreset := lgpDenseSavannaTallGrass
      else
        GrassBld.ActivePreset := lgpMeadowWildflowers3Variety;

      GrassRep := GrassBld.EvaluateGrassSubTiles;
      GrassBld.SpawnLandscapeGrassInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate LandscapeGrass WPO');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', GrassRep.TotalGrassInstances > 1000);
        OutPayload.Add('totalGrassInstances', GrassRep.TotalGrassInstances);
        OutPayload.Add('animatedWpoTileCount', GrassRep.AnimatedWpoTileCount);
        OutPayload.Add('staticWpoDisabledTileCount', GrassRep.StaticWpoDisabledTileCount);
        OutPayload.Add('vsmPageInvalidationsSavedPct', GrassRep.VsmPageInvalidationsSavedPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GrassBld);
    end;
    Exit;
  end;

  if ToolName = 'cge_solve_rbf_pose_driver' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    RbfPoseStr := 'overhead';
    RbfKernelStr := 'gaussian';
    if ArgsObj <> nil then
    begin
      RbfPoseStr := LowerCase(ArgsObj.Get('pose', 'overhead'));
      RbfKernelStr := LowerCase(ArgsObj.Get('kernel', 'gaussian'));
    end;

    RbfSol := TRbfPoseDriverSolver.Create;
    try
      if RbfPoseStr = 'forward_reach' then
        RbfSol.PosePreset := djppCrossBodyReachFwd75Deg
      else if RbfPoseStr = 'rest' then
        RbfSol.PosePreset := djppNeutralBindRest0Deg
      else
        RbfSol.PosePreset := djppOverheadAbduction115Deg;

      if RbfKernelStr = 'exponential' then
        RbfSol.KernelFunction := rkfExponentialSharp
      else if RbfKernelStr = 'cubic' then
        RbfSol.KernelFunction := rkfCubicFalloff
      else
        RbfSol.KernelFunction := rkfGaussianSmooth;

      RbfRep := RbfSol.SolvePoseDriverWeights;
      RbfSol.SpawnShoulderRbfRigInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Solve RBF PoseDriver Morphs');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', Abs(RbfRep.WeightSum - 1.0) < 0.001);
        OutPayload.Add('dominantPoseName', RbfRep.DominantPoseName);
        OutPayload.Add('dominantMorphValue', RbfRep.DominantMorphValue);
        OutPayload.Add('weightSum', RbfRep.WeightSum);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(RbfSol);
    end;
    Exit;
  end;

  if ToolName = 'cge_modulate_audio_control_buses' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    AudMixStr := 'concussion';
    AudMaxPhys := 5;
    if ArgsObj <> nil then
    begin
      AudMixStr := LowerCase(ArgsObj.Get('mix', 'concussion'));
      AudMaxPhys := EnsureRange(ArgsObj.Get('maxPhysicalVoices', 5), 2, 8);
    end;

    AudEval := TAudioInsightsModulationEvaluator.Create;
    try
      AudEval.MaxPhysicalVoiceCap := AudMaxPhys;
      if AudMixStr = 'underwater' then
        AudEval.ActiveMix := ammpUnderwaterSubmersionMuffle
      else if AudMixStr = 'exploration' then
        AudEval.ActiveMix := ammpExplorationClearDynamicMix
      else
        AudEval.ActiveMix := ammpCombatConcussionShellshock;

      AudRep := AudEval.EvaluateAudioInsightsFrame;
      AudEval.SpawnAudioEmitterStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Modulate Audio ControlBuses');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', AudRep.TotalPlayingVoices = 8);
        OutPayload.Add('physicalRenderedVoices', AudRep.PhysicalRenderedVoices);
        OutPayload.Add('virtualizedLoopVoices', AudRep.VirtualizedLoopVoices);
        OutPayload.Add('finalMasterLpfCutoffHz', AudRep.FinalMasterLpfCutoffHz);
        OutPayload.Add('integratedLoudnessLufs', AudRep.IntegratedLoudnessLufs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(AudEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_tile_navmesh_invoker_pool' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NavInvScenStr := 'two_squads';
    NavInvPoolCap := 32;
    if ArgsObj <> nil then
    begin
      NavInvScenStr := LowerCase(ArgsObj.Get('scenario', 'two_squads'));
      NavInvPoolCap := EnsureRange(ArgsObj.Get('maxTilePool', 32), 8, 64);
    end;

    NavInvMgr := TNavMeshInvokerPoolManager.Create;
    try
      NavInvMgr.MaxTilePoolSize := NavInvPoolCap;
      if NavInvScenStr = 'tight_pool' then
        NavInvMgr.Scenario := nispSingleHeroTightPoolBudget
      else if NavInvScenStr = 'dirty_breach' then
        NavInvMgr.Scenario := nispDynamicBridgeCollapseDirtyRebuild
      else
        NavInvMgr.Scenario := nispTwoSquadsConvergingOpenWorld;

      NavInvRep := NavInvMgr.EvaluateInvokerTilePool;
      NavInvMgr.SpawnNavInvokerGridInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Tile NavMesh Invoker Pool');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NavInvRep.WorldGridCells64 = 64);
        OutPayload.Add('activeGeneratedTiles', NavInvRep.ActiveGeneratedTiles);
        OutPayload.Add('retainedHysteresisTiles', NavInvRep.RetainedHysteresisTiles);
        OutPayload.Add('dirtyOctreeRebuiltTiles', NavInvRep.DirtyOctreeRebuiltTiles);
        OutPayload.Add('ramSavedVsFullWorldBakePct', NavInvRep.RamSavedVsFullWorldBakePct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NavInvMgr);
    end;
    Exit;
  end;

  if ToolName = 'cge_validate_asset_changelist' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ValAutoFix := False;
    if ArgsObj <> nil then
      ValAutoFix := ArgsObj.Get('autoFix', False);

    ValGate := TDataValidationChangelistGate.Create;
    try
      if ValAutoFix then
        ValGate.ActiveRuleSet := dvrsAutoFixedCleanChangelist
      else
        ValGate.ActiveRuleSet := dvrsPreSubmitStrictGate;

      ValRep := ValGate.ValidateChangelistAssets;
      ValGate.SpawnValidationPillarsInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Validate Asset Changelist');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ValRep.TotalCheckedAssets = 8);
        OutPayload.Add('changelistCanSubmit', ValRep.ChangelistCanSubmit);
        OutPayload.Add('validAssetCount', ValRep.ValidAssetCount);
        OutPayload.Add('invalidErrorCount', ValRep.InvalidErrorCount);
        OutPayload.Add('autoFixedAssetCount', ValRep.AutoFixedAssetCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ValGate);
    end;
    Exit;
  end;

  if ToolName = 'cge_subdivide_pcg_grammar_facade' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PcgGramArchStr := 'haussmann';
    PcgGramSpan := 26.0;
    PcgGramFloors := 4;
    if ArgsObj <> nil then
    begin
      PcgGramArchStr := LowerCase(ArgsObj.Get('archetype', 'haussmann'));
      PcgGramSpan := EnsureRange(JsonGetFloat(ArgsObj, 'spanLengthM', 26.0), 12.0, 48.0);
      PcgGramFloors := EnsureRange(ArgsObj.Get('floors', 4), 2, 7);
    end;

    PcgGramAsm := TPcgSubdivisionGrammarAssembler.Create;
    try
      PcgGramAsm.TargetSpanLengthM := PcgGramSpan;
      PcgGramAsm.FloorStoryCount := PcgGramFloors;
      if PcgGramArchStr = 'viaduct' then
        PcgGramAsm.Archetype := pgaRomanAqueductViaduct
      else if PcgGramArchStr = 'hangar' then
        PcgGramAsm.Archetype := pgaIndustrialSciFiHangarBay
      else
        PcgGramAsm.Archetype := pgaHaussmannBoulevardFacade;

      PcgGramRep := PcgGramAsm.EvaluateGrammarSubdivision;
      PcgGramAsm.SpawnGrammarArchitectureInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Subdivide PCG Grammar Facade');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PcgGramRep.TotalAssembledMeshCount >= 6);
        OutPayload.Add('targetSpanLengthM', PcgGramRep.TargetSpanLengthM);
        OutPayload.Add('totalAssembledMeshCount', PcgGramRep.TotalAssembledMeshCount);
        OutPayload.Add('maxSeamGapErrorMm', PcgGramRep.MaxSeamGapErrorMm);
        OutPayload.Add('meanStretchFactor', PcgGramRep.MeanStretchFactor);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PcgGramAsm);
    end;
    Exit;
  end;

  if ToolName = 'cge_blend_sequencer_anim_timewarp' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SeqTwPresetStr := 'bullet_time';
    SeqTwAdd := True;
    if ArgsObj <> nil then
    begin
      SeqTwPresetStr := LowerCase(ArgsObj.Get('preset', 'bullet_time'));
      SeqTwAdd := ArgsObj.Get('additiveLayer', True);
    end;

    SeqTwEval := TSequencerTimeWarpLayersEvaluator.Create;
    try
      SeqTwEval.AdditiveLayerEnabled := SeqTwAdd;
      if SeqTwPresetStr = 'accelerando' then
        SeqTwEval.TimeWarpPreset := stwpEaseInAccelerandoWhip
      else if SeqTwPresetStr = 'linear' then
        SeqTwEval.TimeWarpPreset := stwpConstantLinear1xPlayRate
      else
        SeqTwEval.TimeWarpPreset := stwpImpactBulletTimeSlowMo;

      SeqTwRep := SeqTwEval.EvaluateSequencerTimeWarp;
      SeqTwEval.SpawnMotionTrailArcInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Blend Sequencer TimeWarp');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SeqTwRep.MotionTrailSampleCount = 25);
        OutPayload.Add('activeLayerCount', SeqTwRep.ActiveLayerCount);
        OutPayload.Add('minPlayRateDilation', SeqTwRep.MinPlayRateDilation);
        OutPayload.Add('maxPlayRateDilation', SeqTwRep.MaxPlayRateDilation);
        OutPayload.Add('peakWristArcHeightM', SeqTwRep.PeakWristArcHeightM);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SeqTwEval);
    end;
    Exit;
  end;

  if ToolName = 'cge_inspect_lumen_surface_cards' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    LumPresetStr := 'modular_clean';
    LumMaxCards := 12;
    if ArgsObj <> nil then
    begin
      LumPresetStr := LowerCase(ArgsObj.Get('preset', 'modular_clean'));
      LumMaxCards := EnsureRange(ArgsObj.Get('maxCards', 12), 6, 12);
    end;

    LumInsp := TLumenCardAtlasInspector.Create;
    try
      LumInsp.MaxLumenMeshCards := LumMaxCards;
      if LumPresetStr = 'kitbash_pink' then
        LumInsp.ActivePreset := lmkpKitbashMergedInteriorPinkGaps
      else if LumPresetStr = 'hero_12' then
        LumInsp.ActivePreset := lmkpTwelveCardHighDetailHero
      else
        LumInsp.ActivePreset := lmkpModularSeparatedWallsClean;

      LumRep := LumInsp.InspectLumenSurfaceCards;
      LumInsp.SpawnLumenCardBoxesInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Inspect Lumen Surface Cards');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', LumRep.GeneratedCardCount >= 6);
        OutPayload.Add('generatedCardCount', LumRep.GeneratedCardCount);
        OutPayload.Add('coveredSurfaceAreaPct', LumRep.CoveredSurfaceAreaPct);
        OutPayload.Add('pinkUncoveredAreaPct', LumRep.PinkUncoveredAreaPct);
        OutPayload.Add('pinkKitbashWarningCount', LumRep.PinkKitbashWarningCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(LumInsp);
    end;
    Exit;
  end;

  if ToolName = 'cge_query_memory_insights_llm' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MemQueryStr := 'leak_hunter';
    if ArgsObj <> nil then
      MemQueryStr := LowerCase(ArgsObj.Get('query', 'leak_hunter'));

    MemTrk := TMemoryInsightsLlmTracker.Create;
    try
      if MemQueryStr = 'peak_spike' then
        MemTrk.QueryMode := miqmPeakCombatSpikeSnapshot
      else if MemQueryStr = 'clean_unload' then
        MemTrk.QueryMode := miqmPostLevelUnloadCleanBaseline
      else
        MemTrk.QueryMode := miqmLeakHunterAllocAtoBNotFreedByC;

      MemRep := MemTrk.EvaluateMemoryInsightsQuery;
      MemTrk.SpawnLlmMemoryTowersInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Query Memory Insights LLM');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MemRep.TotalTrackedRamMB > 100.0);
        OutPayload.Add('totalTrackedRamMB', MemRep.TotalTrackedRamMB);
        OutPayload.Add('unfreedLeakTotalMB', MemRep.UnfreedLeakTotalMB);
        OutPayload.Add('leakCallstackCount', MemRep.LeakCallstackCount);
        OutPayload.Add('overBudgetTagCount', MemRep.OverBudgetTagCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MemTrk);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_svt_virtual_texture_pool' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SvtScenStr := 'closeup_hero';
    SvtScale := 1.0;
    if ArgsObj <> nil then
    begin
      SvtScenStr := LowerCase(ArgsObj.Get('scenario', 'closeup_hero'));
      SvtScale := ArgsObj.Get('poolScale', 1.0);
    end;

    SvtAud := TSvtVirtualTexturePoolAuditor.Create;
    try
      if SvtScenStr = 'wide_shot' then
        SvtAud.Scenario := sfsWideEstablishingMip3to5
      else if SvtScenStr = 'pool_thrash' then
        SvtAud.Scenario := sfsPoolOverflowEvictionThrash
      else
        SvtAud.Scenario := sfsCloseUpHero1001to1004Mip0;
      SvtAud.PoolSizeScale := SvtScale;

      SvtRep := SvtAud.AuditSvtPool;
      SvtAud.SpawnSvtUdimMatrixInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Audit SVT Virtual Texture Pool');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SvtRep.UdimCount = 16);
        OutPayload.Add('activePoolRamMB', SvtRep.ActivePoolRamMB);
        OutPayload.Add('vramSavedPct', SvtRep.VramSavedPct);
        OutPayload.Add('totalResidentTiles', SvtRep.TotalResidentPhysicalTiles);
        OutPayload.Add('mipDropThrashCount', SvtRep.MipDropThrashCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SvtAud);
    end;
    Exit;
  end;

  if ToolName = 'cge_scrub_chaos_cache_collection' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CchModeStr := 'play_mid';
    if ArgsObj <> nil then
      CchModeStr := LowerCase(ArgsObj.Get('mode', 'play_mid'));

    CchPlr := TChaosCacheCollectionPlayer.Create;
    try
      if CchModeStr = 'reverse_rewind' then
        CchPlr.ModePreset := ccmpReverseRewind0650ms
      else if CchModeStr = 'record_settled' then
        CchPlr.ModePreset := ccmpLiveRecordSettled3600ms
      else
        CchPlr.ModePreset := ccmpPlayMidCollapse1400ms;

      CchRep := CchPlr.ScrubChaosCache;
      CchPlr.SpawnCachedDestructionInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Scrub Chaos Cache Collection');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CchRep.ObservedChunkCount = 16);
        OutPayload.Add('scrubTimeSec', CchRep.ScrubTimeSec);
        OutPayload.Add('brokenReleasedCount', CchRep.BrokenReleasedCount);
        OutPayload.Add('triggeredBreakEvents', CchRep.TriggeredBreakEvents);
        OutPayload.Add('physicsCpuSavedPct', CchRep.PhysicsCpuSavedPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CchPlr);
    end;
    Exit;
  end;

  if ToolName = 'cge_skin_nanite_skeletal_clusters' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NanSkelStr := 'hero_wyvern';
    if ArgsObj <> nil then
      NanSkelStr := LowerCase(ArgsObj.Get('preset', 'hero_wyvern'));

    NanSkelEv := TNaniteSkeletalSkinningEvaluator.Create;
    try
      if NanSkelStr = 'animbank_crowd' then
        NanSkelEv.Preset := nsspAnimBankCrowd64Instanced
      else if NanSkelStr = 'rigid_mecha' then
        NanSkelEv.Preset := nsspRigidArmorZeroSkinFastPath
      else
        NanSkelEv.Preset := nsspHeroWyvernUnlimited12Weights;

      NanSkelRep := NanSkelEv.EvaluateNaniteSkinning;
      NanSkelEv.SpawnNaniteSkeletalRigInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Skin Nanite Skeletal Clusters');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NanSkelRep.VisibleRasterizedClusters > 0);
        OutPayload.Add('visibleClusters', NanSkelRep.VisibleRasterizedClusters);
        OutPayload.Add('culledBoneHierarchyPct', NanSkelRep.CulledBoneHierarchyPct);
        OutPayload.Add('rigidFastPathClusters', NanSkelRep.RigidFastPathClusters);
        OutPayload.Add('gpuSkinDispatchMs', NanSkelRep.GpuSkinDispatchMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NanSkelEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_pso_precache_hitches' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PsoStratStr := 'hybrid';
    if ArgsObj <> nil then
      PsoStratStr := LowerCase(ArgsObj.Get('strategy', 'hybrid'));

    PsoAud := TPsoPrecacheBundleAuditor.Create;
    try
      if PsoStratStr = 'async_proxy' then
        PsoAud.Strategy := ppsRuntimeAsyncProxyFallbackOnly
      else if PsoStratStr = 'cold_disabled' then
        PsoAud.Strategy := ppsDisabledColdFirstDrawStalls
      else
        PsoAud.Strategy := ppsHybridBundledPlusAsyncPrecache;

      PsoRep := PsoAud.AuditPsoPrecaching;
      PsoAud.SpawnPsoFrameTimelineInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Audit PSO Precache Hitches');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PsoRep.TotalPsoPermutations > 0);
        OutPayload.Add('precacheCoveragePct', PsoRep.PrecacheCoveragePct);
        OutPayload.Add('coldDriverMissCount', PsoRep.ColdDriverMissCount);
        OutPayload.Add('worstFrameHitchMs', PsoRep.WorstFrameHitchMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PsoAud);
    end;
    Exit;
  end;

  if ToolName = 'cge_pack_instanced_struct_bag' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    BagModeStr := 'inline_stream';
    if ArgsObj <> nil then
      BagModeStr := LowerCase(ArgsObj.Get('mode', 'inline_stream'));

    BagPkr := TInstancedStructPropertyBagPacker.Create;
    try
      if BagModeStr = 'guid_migrate' then
        BagPkr.Mode := ismPropertyBagGuidSchemaMigrate
      else if BagModeStr = 'legacy_uobject' then
        BagPkr.Mode := ismLegacyHeapUObjectComparison
      else
        BagPkr.Mode := ismContiguousInlineStructStream;

      BagRep := BagPkr.PackInstancedStructBag;
      BagPkr.SpawnContiguousStructBlocksInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Pack FInstancedStruct Bag');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', BagRep.DataLossFieldCount = 0);
        OutPayload.Add('contiguousBufferBytes', BagRep.ContiguousBufferBytes);
        OutPayload.Add('cpuCacheLinesTouched', BagRep.CpuCacheLinesTouched);
        OutPayload.Add('gcTrackedUObjectCount', BagRep.GcTrackedUObjectCount);
        OutPayload.Add('speedupX', BagRep.EvalThroughputSpeedupX);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(BagPkr);
    end;
    Exit;
  end;

  if ToolName = 'cge_bake_high_to_low_cage_maps' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CagePreStr := 'optimal_cage';
    if ArgsObj <> nil then
      CagePreStr := LowerCase(ArgsObj.Get('preset', 'optimal_cage'));

    CageBkr := TModelingCageAttributeBaker.Create;
    try
      if CagePreStr = 'tight_miss' then
        CageBkr.Preset := cbpUnderExtrudedTightCage4mm
      else if CagePreStr = 'ultra_4k_bent' then
        CageBkr.Preset := cbpUltra4KBentNormal64Rays
      else
        CageBkr.Preset := cbpOptimalInflatedCage35mm;

      CageRep := CageBkr.BakeHighToLowMaps;
      CageBkr.SpawnCageEnvelopeInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Bake High-to-Low Cage Maps');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CageRep.BakedMapCount = 4);
        OutPayload.Add('cageOffsetMm', CageRep.CageOffsetMm);
        OutPayload.Add('rayMissArtifactPct', CageRep.RayMissArtifactPct);
        OutPayload.Add('totalBakeTimeMs', CageRep.TotalBakeTimeMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CageBkr);
    end;
    Exit;
  end;

  if ToolName = 'cge_execute_animnext_schedule' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    AnxPreStr := 'worker_8core';
    if ArgsObj <> nil then
      AnxPreStr := LowerCase(ArgsObj.Get('preset', 'worker_8core'));

    AnxExec := TAnimNextScheduleExecutor.Create;
    try
      if AnxPreStr = 'lod2_subset' then
        AnxExec.Preset := anspLodBoneSubsetHalfRate
      else if AnxPreStr = 'legacy_mainthread' then
        AnxExec.Preset := anspLegacyMainThreadBottleneck
      else
        AnxExec.Preset := anspWorkerThread8CoreParallel;

      AnxRep := AnxExec.ExecuteAnimNextSchedule;
      AnxExec.SpawnAnimNextWorkerStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Execute AnimNext Schedule');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', AnxRep.EvaluatedRigCount = 48);
        OutPayload.Add('gameThreadOverheadMs', AnxRep.GameThreadOverheadMs);
        OutPayload.Add('parallelWallClockMs', AnxRep.ParallelWallClockMs);
        OutPayload.Add('gameThreadSavedPct', AnxRep.GameThreadSavedPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(AnxExec);
    end;
    Exit;
  end;

  if ToolName = 'cge_grade_color_correct_regions' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CcrLookStr := 'warm_teal';
    if ArgsObj <> nil then
      CcrLookStr := LowerCase(ArgsObj.Get('look', 'warm_teal'));

    CcrGrd := TColorCorrectRegionsGrader.Create;
    try
      if CcrLookStr = 'cyber_neon' then
        CcrGrd.LookPreset := cclpCyberNeonMagentaWindow
      else if CcrLookStr = 'neutral_d65' then
        CcrGrd.LookPreset := cclpNeutralBypassD65
      else
        CcrGrd.LookPreset := cclpTealShadowsWarmKeyCinema;

      CcrRep := CcrGrd.EvaluateColorRegions;
      CcrGrd.SpawnColorRegionsInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Grade ColorCorrectRegions');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CcrRep.ActiveRegionCount = 4);
        OutPayload.Add('activeRegionCount', CcrRep.ActiveRegionCount);
        OutPayload.Add('probeOutR', CcrRep.HeroProbeOutputRgb.X);
        OutPayload.Add('probeOutB', CcrRep.HeroProbeOutputRgb.Z);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CcrGrd);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_imgmedia_exr_mips' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ExrPreStr := 'smart_mips';
    if ArgsObj <> nil then
      ExrPreStr := LowerCase(ArgsObj.Get('preset', 'smart_mips'));

    ExrStrm := TElectraImgMediaExrStreamer.Create;
    try
      if ExrPreStr = 'closeup_hero' then
        ExrStrm.Preset := imspHeroCloseUpMip0FrustumCrop
      else if ExrPreStr = 'naive_4k' then
        ExrStrm.Preset := imspNaiveFull4KUnmipmappedStall
      else
        ExrStrm.Preset := imspSmartCameraDistanceMipTiles;

      ExrRep := ExrStrm.StreamImgMediaSequence;
      ExrStrm.SpawnMediaScreensInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Stream ImgMedia EXR Mips');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ExrRep.ActivePlateCount = 4);
        OutPayload.Add('totalDiskReadMBps', ExrRep.TotalDiskReadMBps);
        OutPayload.Add('bandwidthSavedPct', ExrRep.BandwidthSavedPct);
        OutPayload.Add('droppedExrFrames', ExrRep.DroppedExrFrames);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ExrStrm);
    end;
    Exit;
  end;

  if ToolName = 'cge_partition_asset_pakchunks' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PakModeStr := 'leak_audit';
    if ArgsObj <> nil then
      PakModeStr := LowerCase(ArgsObj.Get('mode', 'leak_audit'));

    PakPrt := TAssetAuditPakchunkPartitioner.Create;
    try
      if PakModeStr = 'clean_softptr' then
        PakPrt.Mode := pamSoftObjectPtrCleanSplit
      else if PakModeStr = 'cdn_delta' then
        PakPrt.Mode := pamChunkDownloaderHttpDelta
      else
        PakPrt.Mode := pamHardRefLeakIntoChunk0;

      PakRep := PakPrt.AuditPakchunkPartition;
      PakPrt.SpawnPakchunkContainersInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Partition Asset Pakchunks');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PakRep.TotalPakchunks = 6);
        OutPayload.Add('initialPlayGoMB', PakRep.InitialPlayGoChunk0MB);
        OutPayload.Add('crossChunkLeakCount', PakRep.CrossChunkLeakCount);
        OutPayload.Add('playGoReductionPct', PakRep.PlayGoReductionPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PakPrt);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_day_sequence_vault' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    DayScenStr := 'midnight_vault';
    if ArgsObj <> nil then
      DayScenStr := LowerCase(ArgsObj.Get('scenario', 'midnight_vault'));

    DayVlt := TDaySequenceCelestialVault.Create;
    try
      if DayScenStr = 'swamp_dusk' then
        DayVlt.Scenario := dssSwampModifierDuskBlend
      else if DayScenStr = 'solar_shrine' then
        DayVlt.Scenario := dssSolarShrineGoldenHour
      else
        DayVlt.Scenario := dssOverworldMidnightVault;

      DayRep := DayVlt.EvaluateVault;
      DayVlt.SpawnCelestialDomeInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Day Sequence Vault');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', DayRep.ActiveModifierCount >= 1);
        OutPayload.Add('evaluatedSolarHour', DayRep.EvaluatedSolarHour);
        OutPayload.Add('directionalSunLux', DayRep.DirectionalSunLux);
        OutPayload.Add('visibleCatalogStars', DayRep.VisibleCatalogStars);
        OutPayload.Add('dominantModifierName', DayRep.DominantModifierName);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(DayVlt);
    end;
    Exit;
  end;

  if ToolName = 'cge_solve_metahuman_animator_capture' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MhaSrcStr := 'stereo_hmc';
    if ArgsObj <> nil then
      MhaSrcStr := LowerCase(ArgsObj.Get('source', 'stereo_hmc'));

    MhaSlv := TMetaHumanAnimatorSolver.Create;
    try
      if MhaSrcStr = 'audio_speech2face' then
        MhaSlv.Source := mhsAudioSpeech2FaceRealtime
      else if MhaSrcStr = 'mono_webcam' then
        MhaSlv.Source := mhsMonoWebcamVideoTrack
      else
        MhaSlv.Source := mhsStereoHmcDepthCapture;

      MhaRep := MhaSlv.SolvePerformance;
      MhaSlv.SpawnCaptureRigInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Solve MetaHuman Animator Capture');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MhaRep.SolvedFrameCount > 0);
        OutPayload.Add('overallLandmarkRmseMm', MhaRep.OverallLandmarkRmseMm);
        OutPayload.Add('solveSpeedRealtimeX', MhaRep.SolveSpeedRealtimeX);
        OutPayload.Add('tongueArticulationPct', MhaRep.TongueArticulationPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MhaSlv);
    end;
    Exit;
  end;

  if ToolName = 'cge_execute_texture_graph_pipeline' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    TexPreStr := 'basalt_2k';
    if ArgsObj <> nil then
      TexPreStr := LowerCase(ArgsObj.Get('preset', 'basalt_2k'));

    TexBkr := TTextureGraphProceduralBaker.Create;
    try
      if TexPreStr = 'gilded_4k' then
        TexBkr.Preset := tgpGildedTempleFiligree
      else if TexPreStr = 'corroded_2k' then
        TexBkr.Preset := tgpCorrodedBulkheadPlate
      else
        TexBkr.Preset := tgpWeatheredBasaltTiles;

      TexRep := TexBkr.ExecuteTextureGraph;
      TexBkr.SpawnTiledSwatchesInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Execute Texture Graph Pipeline');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', TexRep.NodeCount = 6);
        OutPayload.Add('outputResolutionPx', TexRep.OutputResolutionPx);
        OutPayload.Add('totalGpuSynthMs', TexRep.TotalGpuSynthMs);
        OutPayload.Add('packedOrmVramMB', TexRep.PackedOrmVramMB);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(TexBkr);
    end;
    Exit;
  end;

  if ToolName = 'cge_scrub_rewind_debugger_trace' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    RewBkStr := 'inertial_smooth';
    if ArgsObj <> nil then
      RewBkStr := LowerCase(ArgsObj.Get('bookmark', 'inertial_smooth'));

    RewTrc := TRewindDebuggerAnimTrace.Create;
    try
      if RewBkStr = 'pop_anomaly' then
        RewTrc.Bookmark := rsbRawSnapPopAnomalyFrame142
      else if RewBkStr = 'posesearch_pivot' then
        RewTrc.Bookmark := rsbPoseSearchPivotMatchFrame210
      else
        RewTrc.Bookmark := rsbInertializationSmoothBlend;

      RewRep := RewTrc.ScrubTraceFrame;
      RewTrc.SpawnScrubbedPoseInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Scrub Rewind Debugger Trace');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', RewRep.ScrubFrameIndex > 0);
        OutPayload.Add('scrubFrameIndex', RewRep.ScrubFrameIndex);
        OutPayload.Add('maxBoneAngularVelDegFrame', RewRep.MaxBoneAngularVelDegFrame);
        OutPayload.Add('detectedPopAnomalies', RewRep.DetectedPopAnomalies);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(RewTrc);
    end;
    Exit;
  end;

  if ToolName = 'cge_orchestrate_switchboard_concert' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SwbModeStr := 'ptp_locked';
    if ArgsObj <> nil then
      SwbModeStr := LowerCase(ArgsObj.Get('mode', 'ptp_locked'));

    SwbCnc := TSwitchboardMultiUserConcert.Create;
    try
      if SwbModeStr = 'unlocked_drift' then
        SwbCnc.Mode := scmUnlockedRenderDrift
      else if SwbModeStr = 'persist_commit' then
        SwbCnc.Mode := scmConcertPersistSessionCommit
      else
        SwbCnc.Mode := scmPtpQuadroSyncLocked;

      SwbRep := SwbCnc.AuditClusterSync;
      SwbCnc.SpawnClusterStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Orchestrate Switchboard Concert');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SwbRep.ConnectedNodes = 5);
        OutPayload.Add('maxPtpJitterUs', SwbRep.MaxPtpJitterUs);
        OutPayload.Add('frameTearRiskCount', SwbRep.FrameTearRiskCount);
        OutPayload.Add('concertLedgerTransactions', SwbRep.ConcertLedgerTransactions);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SwbCnc);
    end;
    Exit;
  end;

  Handled := false;
end;

function TCastleMcpServer.ExecuteMcpToolBatch4(const ToolName: String;
  const ArgsObj: TJSONObject; out IsToolError, Handled: Boolean): TJSONObject;

  function RequireAutonomy(const MinMode: TMcpAutonomyMode;
    out DeniedResult: TJSONObject): Boolean;
  begin
    Result := Ord(FAutonomyMode) >= Ord(MinMode);
    if not Result then
    begin
      IsToolError := true;
      DeniedResult := MakeToolTextResult(Format(
        'Tool "%s" requires autonomy mode "%s", but current mode is "%s".',
        [ToolName, McpAutonomyModeToString(MinMode), McpAutonomyModeToString(FAutonomyMode)]),
        true);
    end;
  end;

var
  DesignRoot, DesignOwner: TComponent;
  DesignUrl: String;
  DesignModified: Boolean;
  OutPayload: TJSONObject;
  NetPrf: TNetworkInsightsPushModelProfiler;
  NetProStr: String;
  NetRep: TNetworkInsightsTraceReport;
  PixIns: TPixelInspectorGbufferRdg;
  PixPrbStr: String;
  PxInspRep: TPixelInspectorRdgReport;
  PcgGpu: TPcgGpuComputeHlslSpawner;
  PcgBkStr: String;
  PcgRep: TPcgGpuComputeReport;
  MatOpt: TMaterialAnalyzerVgprOptimizer;
  MatModeStr: String;
  MatRep: TMaterialAnalyzerVgprReport;
  PrjMtx: TProjectLauncherDlcMatrix;
  PrjProStr: String;
  PrjRep: TProjectLauncherDlcReport;
  AwLocEv: TAnimationWarpingEvaluator;
  AwModeStr: String;
  AwLocRep: TAnimationWarpingReport;
  SkShrEv: TSkeletalMergeAnimSharingConsolidator;
  SkShrModeStr: String;
  SkShrRep: TSkeletalMergeSharingReport;
  SbGlnEv: TSubstrateGlintLutEvaluator;
  SbGlnPreStr: String;
  SbGlnRep: TSubstrateGlintLutReport;
  SvtVdbSt: TSparseVolumeTexVdbStreamer;
  SvtVdbModeStr: String;
  SvtVdbRep: TSparseVolumeVdbReport;
  FlshMusEv: TChaosFleshMuscleSimulator;
  FlshPoseStr: String;
  FlshMusRep: TChaosFleshMuscleReport;
  MtrSimEv: TAudioMotorSimRpmSynthesizer;
  MtrDriveStr: String;
  MtrSimRep: TAudioMotorSimRpmReport;
  NetPhyEv: TChaosNetworkedPhysicsRewinder;
  NetPhyModeStr: String;
  NetPhyRep: TChaosNetworkedPhysicsReport;
  LnsFizCal: TCameraLensFileFizCalibrator;
  LnsFizModeStr: String;
  LnsFizRep: TCameraLensFileFizReport;
  RvmCmpEv: TRigVmBytecodeAstOptimizer;
  RvmOptStr: String;
  RvmCmpRep: TRigVmBytecodeOptReport;
  CsvPrfGt: TCsvProfilerPerfReportGate;
  CsvRunStr: String;
  CsvPrfRep: TCsvProfilerPerfReport;
  TsrUpsEv: TTemporalSuperResUpscaler;
  TsrPreStr: String;
  TsrUpsRep: TTemporalSuperResReport;
  FstGeoSt: TFastGeoWorldStreamer;
  FstGeoModeStr: String;
  FstGeoRep: TFastGeoStreamingReport;
  LumHwEv: TLumenHwrtHitLightingTracer;
  LumHwModeStr: String;
  LumHwRep: TLumenHwrtHitLightingReport;
  GasPrdEv: TGasPredictionKeyEvaluator;
  GasPrdModeStr: String;
  GasPrdRep: TGasPredictionKeyReport;
  CrPhyEv: TControlRigPhysicsSimulator;
  CrPhyModeStr: String;
  CrPhyRep: TControlRigPhysicsReport;
  CmnLdEv: TCommonLoadingScreenOrchestrator;
  CmnLdModeStr: String;
  CmnLdRep: TCommonLoadingScreenReport;
  MssRepEv: TMassReplicationBubbleReplicator;
  MssRepModeStr: String;
  MssRepRep: TMassReplicationBubbleReport;
  DynMshEv: TDynamicMeshBvhSculptor;
  DynMshModeStr: String;
  DynMshRep: TDynamicMeshBvhSculptReport;
  VehAerEv: TChaosVehicleAeroThermalEvaluator;
  VehAerModeStr: String;
  VehAerRep: TVehicleAeroThermalReport;
  AutDrvEv: TSlateAutomationDriverRunner;
  AutDrvSpecStr: String;
  AutDrvRep: TSlateAutomationDriverReport;
  MrgLayEv: TMovieRenderGraphEvaluator;
  MrgLayModeStr: String;
  MrgLayRep: TMovieRenderGraphReport;
  LlhRtrEv: TLiveLinkHubTimecodeRouter;
  LlhRtrModeStr: String;
  LlhRtrRep: TLiveLinkHubRouterReport;
  ChrTrjEv: TCharacterTrajectoryPredictor;
  ChrTrjModeStr: String;
  ChrTrjRep: TCharacterTrajectoryReport;
  MsBldEv: TMetaSoundBuilderGraphEvaluator;
  MsBldModeStr: String;
  MsBldRep: TMetaSoundBuilderGraphReport;
  LndPtcEv: TLandscapePatchStackEvaluator;
  LndPtcModeStr: String;
  LndPtcRep: TLandscapePatchStackReport;
  VecVmEv: TNiagaraVectorVmSimdOptimizer;
  VecVmModeStr: String;
  VecVmRep: TNiagaraVectorVmReport;
  EnhCmbEv: TEnhancedInputComboAuditor;
  EnhCmbModeStr: String;
  EnhCmbRep: TEnhancedInputComboReport;
  SltPbfEv: TSlatePostBufferCompositor;
  SltPbfModeStr: String;
  SltPbfRep: TSlatePostBufferReport;
  TskSchEv: TTaskGraphSchedulerProfiler;
  TskSchModeStr: String;
  TskSchRep: TTaskGraphSchedulerReport;
  IoOndEv: TIoStoreOnDemandHttpStreamer;
  IoOndModeStr: String;
  IoOndRep: TIoStoreOnDemandReport;

  function RequireOpenDesign(const RequiredMode: TMcpAutonomyMode; out ErrRes: TJSONObject): Boolean;
  begin
    if not RequireAutonomy(RequiredMode, ErrRes) then
      Exit(False);
    ResolveDesignContext(DesignRoot, DesignOwner, DesignUrl, DesignModified);
    if DesignRoot = nil then
    begin
      IsToolError := true;
      ErrRes := MakeToolTextResult('No design is currently open.', true);
      Exit(False);
    end;
    Result := True;
  end;

  procedure MarkDesignModified(const Summary: String);
  begin
    FStandaloneDesignModified := true;
    if Assigned(FOnAfterModify) then
      FOnAfterModify(Summary);
  end;

begin
  Result := nil;
  IsToolError := false;
  Handled := true;

  if ToolName = 'cge_profile_network_insights_trace' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NetProStr := 'push_model';
    if ArgsObj <> nil then
      NetProStr := LowerCase(ArgsObj.Get('profile', 'push_model'));

    NetPrf := TNetworkInsightsPushModelProfiler.Create;
    try
      if NetProStr = 'legacy_polling' then
        NetPrf.Profile := ntpLegacyPollingPropertyCompare
      else if NetProStr = 'rpc_mtu_flood' then
        NetPrf.Profile := ntpRpcBurstMtuSaturation
      else
        NetPrf.Profile := ntpPushModelDirtyBitPacked;

      NetRep := NetPrf.ProfileNetTrace;
      NetPrf.SpawnPacketStreamsInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Profile Network Insights Trace');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NetRep.ConnectedClients > 0);
        OutPayload.Add('serverReplicationCpuMs', NetRep.ServerReplicationCpuMs);
        OutPayload.Add('pushModelCpuSavingsPct', NetRep.PushModelCpuSavingsPct);
        OutPayload.Add('mtuFragmentedPackets', NetRep.MtuFragmentedPackets);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NetPrf);
    end;
    Exit;
  end;

  if ToolName = 'cge_inspect_gbuffer_rdg_resources' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PixPrbStr := 'default_lit';
    if ArgsObj <> nil then
      PixPrbStr := LowerCase(ArgsObj.Get('probe', 'default_lit'));

    PixIns := TPixelInspectorGbufferRdg.Create;
    try
      if PixPrbStr = 'subsurface_profile' then
        PixIns.Probe := pipSubsurfaceJadeSkin
      else if PixPrbStr = 'clear_coat' then
        PixIns.Probe := pipClearCoatCarPaint
      else
        PixIns.Probe := pipDefaultLitBrushedMetal;

      PxInspRep := PixIns.InspectPixelAndRdg;
      PixIns.SpawnGbufferProbesInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Inspect GBuffer & RDG Resources');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PxInspRep.PhysicalTransientHeapMB > 0.0);
        OutPayload.Add('shadingModelName', PxInspRep.ShadingModelName);
        OutPayload.Add('sceneColorHdrLuminanceNit', PxInspRep.SceneColorHdrLuminanceNit);
        OutPayload.Add('rdgAliasingSavedPct', PxInspRep.RdgAliasingSavedPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PixIns);
    end;
    Exit;
  end;

  if ToolName = 'cge_dispatch_pcg_gpu_hlsl_kernel' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PcgBkStr := 'gpu_indirect';
    if ArgsObj <> nil then
      PcgBkStr := LowerCase(ArgsObj.Get('backend', 'gpu_indirect'));

    PcgGpu := TPcgGpuComputeHlslSpawner.Create;
    try
      if PcgBkStr = 'hybrid_readback' then
        PcgGpu.Backend := pcbHybridPartitionedReadback
      else if PcgBkStr = 'legacy_cpu' then
        PcgGpu.Backend := pcbLegacyCpuPointGraph
      else
        PcgGpu.Backend := pcbGpuIndirectZeroReadback;

      PcgRep := PcgGpu.DispatchGpuGraph;
      PcgGpu.SpawnGpuScatterPreviewInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Dispatch PCG GPU HLSL Kernel');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PcgRep.TotalSpawnedInstances > 0);
        OutPayload.Add('totalFrameCostMs', PcgRep.TotalFrameCostMs);
        OutPayload.Add('pcieReadbackMB', PcgRep.PcieReadbackMB);
        OutPayload.Add('speedupVsCpuX', PcgRep.SpeedupVsCpuX);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PcgGpu);
    end;
    Exit;
  end;

  if ToolName = 'cge_analyze_material_vgpr_permutations' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MatModeStr := 'consolidated_uniforms';
    if ArgsObj <> nil then
      MatModeStr := LowerCase(ArgsObj.Get('mode', 'consolidated_uniforms'));

    MatOpt := TMaterialAnalyzerVgprOptimizer.Create;
    try
      if MatModeStr = 'half_float_vgpr' then
        MatOpt.Mode := mamHalfFloatVgprWaveBoost
      else if MatModeStr = 'raw_explosion' then
        MatOpt.Mode := mamUnoptimizedSwitchExplosion
      else
        MatOpt.Mode := mamConsolidatedDynamicUniforms;

      MatRep := MatOpt.AnalyzePermutations;
      MatOpt.SpawnOccupancyTowersInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Analyze Material VGPR Permutations');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MatRep.CompiledPermutations > 0);
        OutPayload.Add('compiledPermutations', MatRep.CompiledPermutations);
        OutPayload.Add('permutationReductionPct', MatRep.PermutationReductionPct);
        OutPayload.Add('meanSimdOccupancyPct', MatRep.MeanSimdOccupancyPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MatOpt);
    end;
    Exit;
  end;

  if ToolName = 'cge_launch_project_dlc_profile' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    PrjProStr := 'patch_v101';
    if ArgsObj <> nil then
      PrjProStr := LowerCase(ArgsObj.Get('profile', 'patch_v101'));

    PrjMtx := TProjectLauncherDlcMatrix.Create;
    try
      if PrjProStr = 'dlc_expansion' then
        PrjMtx.Profile := plpDlcExpansionMountPak
      else if PrjProStr = 'base_v10' then
        PrjMtx.Profile := plpReleaseBaseV10FullCook
      else
        PrjMtx.Profile := plpPatchV101AssetRegistryDelta;

      PrjRep := PrjMtx.ExecuteLaunchProfile;
      PrjMtx.SpawnDeployFarmInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Launch Project DLC Profile');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', PrjRep.AllDevicesDeployedOk);
        OutPayload.Add('totalOutputArchiveMB', PrjRep.TotalOutputArchiveMB);
        OutPayload.Add('patchSizeReductionPct', PrjRep.PatchSizeReductionPct);
        OutPayload.Add('excludedUnchangedPkgs', PrjRep.ExcludedUnchangedPkgs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(PrjMtx);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_animation_warping' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    AwModeStr := 'diagonal_ramp';
    if ArgsObj <> nil then
      AwModeStr := LowerCase(ArgsObj.Get('case', 'diagonal_ramp'));

    AwLocEv := TAnimationWarpingEvaluator.Create;
    try
      if AwModeStr = 'analog_walk' then
        AwLocEv.LocomotionCase := awcSlowWalkStrideScale055
      else if AwModeStr = 'unwarped_skate' then
        AwLocEv.LocomotionCase := awcUnwarpedFootSlideBaseline
      else
        AwLocEv.LocomotionCase := awcDiagonalSprintSlope22Deg;

      AwLocRep := AwLocEv.EvaluateWarpingStack;
      AwLocEv.SpawnSlopeLocomotionInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Animation Warping');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', AwLocRep.StrideScaleFactor > 0.1);
        OutPayload.Add('strideScaleFactor', AwLocRep.StrideScaleFactor);
        OutPayload.Add('pelvisZDropCm', AwLocRep.PelvisZDropCm);
        OutPayload.Add('residualFootSlideCmSec', AwLocRep.ResidualFootSlideCmSec);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(AwLocEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_merge_skeletal_anim_sharing' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SkShrModeStr := 'merged_sharing';
    if ArgsObj <> nil then
      SkShrModeStr := LowerCase(ArgsObj.Get('mode', 'merged_sharing'));

    SkShrEv := TSkeletalMergeAnimSharingConsolidator.Create;
    try
      if SkShrModeStr = 'leader_pose' then
        SkShrEv.Mode := scmLeaderPoseModularParts
      else if SkShrModeStr = 'naive_animbp' then
        SkShrEv.Mode := scmUnmergedPerPawnAnimBp
      else
        SkShrEv.Mode := scmMergedMeshPlusAnimSharing;

      SkShrRep := SkShrEv.ConsolidateCrowd;
      SkShrEv.SpawnMergedCrowdInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Merge Skeletal AnimSharing');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SkShrRep.TotalCrowdPawns = 240);
        OutPayload.Add('skinnedDrawCallsPerFrame', SkShrRep.SkinnedDrawCallsPerFrame);
        OutPayload.Add('evaluatedAnimInstances', SkShrRep.EvaluatedAnimInstances);
        OutPayload.Add('drawCallSavingsPct', SkShrRep.DrawCallSavingsPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SkShrEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_render_substrate_glint_lut' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SbGlnPreStr := 'automotive_flake';
    if ArgsObj <> nil then
      SbGlnPreStr := LowerCase(ArgsObj.Get('preset', 'automotive_flake'));

    SbGlnEv := TSubstrateGlintLutEvaluator.Create;
    try
      if SbGlnPreStr = 'iridescent_beetle' then
        SbGlnEv.Preset := sgpIridescentBeetleCarapace
      else if SbGlnPreStr = 'scalar_schlick' then
        SbGlnEv.Preset := sgpNaiveIsotropicMipBlur
      else
        SbGlnEv.Preset := sgpAutomotiveMetallicFlake;

      SbGlnRep := SbGlnEv.EvaluateGlintSlab;
      SbGlnEv.SpawnGlintOrbInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Render Substrate Glint LUT');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SbGlnRep.SubstrateBytesPerPixel > 0);
        OutPayload.Add('glintsEnabled', SbGlnRep.GlintsEnabled);
        OutPayload.Add('peakGlintContrastRatio', SbGlnRep.PeakGlintContrastRatio);
        OutPayload.Add('temporalFireflyFlickerDb', SbGlnRep.TemporalFireflyFlickerDb);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SbGlnEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_sparse_volume_vdb' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SvtVdbModeStr := 'sparse_mips';
    if ArgsObj <> nil then
      SvtVdbModeStr := LowerCase(ArgsObj.Get('mode', 'sparse_mips'));

    SvtVdbSt := TSparseVolumeTexVdbStreamer.Create;
    try
      if SvtVdbModeStr = 'locked_mip0' then
        SvtVdbSt.Mode := svsResidentMipZeroLocked
      else if SvtVdbModeStr = 'dense_3d' then
        SvtVdbSt.Mode := svsNaiveDense3dVolumeTexture
      else
        SvtVdbSt.Mode := svsSparseBrickMipStreamer;

      SvtVdbRep := SvtVdbSt.StreamVdbSequence;
      SvtVdbSt.SpawnSparseVdbBricksInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Stream Sparse Volume VDB');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SvtVdbRep.SequenceFrames > 0);
        OutPayload.Add('residentVramMb', SvtVdbRep.ResidentVramMb);
        OutPayload.Add('emptyVoxelSavingsPct', SvtVdbRep.EmptyVoxelSavingsPct);
        OutPayload.Add('totalBrickPoolBricks', SvtVdbRep.TotalBrickPoolBricks);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SvtVdbSt);
    end;
    Exit;
  end;

  if ToolName = 'cge_contract_chaos_flesh_muscles' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    FlshPoseStr := 'bicep_flex';
    if ArgsObj <> nil then
      FlshPoseStr := LowerCase(ArgsObj.Get('pose', 'bicep_flex'));

    FlshMusEv := TChaosFleshMuscleSimulator.Create;
    try
      if FlshPoseStr = 'tricep_strike' then
        FlshMusEv.Pose := cfpEccentricTricepExtension
      else if FlshPoseStr = 'naive_lbs' then
        FlshMusEv.Pose := cfpLinearDualQuatCollapseBaseline
      else
        FlshMusEv.Pose := cfpFlexedBicepPeak115Deg;

      FlshMusRep := FlshMusEv.SolveMuscleContraction;
      FlshMusEv.SpawnFleshLimbInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Contract Chaos Flesh Muscles');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', FlshMusRep.TotalTetrahedra > 0);
        OutPayload.Add('peakSurfaceBulgeMm', FlshMusRep.PeakSurfaceBulgeMm);
        OutPayload.Add('meanVolumeDriftPct', FlshMusRep.MeanVolumeDriftPct);
        OutPayload.Add('invertedTetCount', FlshMusRep.InvertedTetCount);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(FlshMusEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_synthesize_audio_motor_rpm' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MtrDriveStr := 'wot_upshift';
    if ArgsObj <> nil then
      MtrDriveStr := LowerCase(ArgsObj.Get('profile', 'wot_upshift'));

    MtrSimEv := TAudioMotorSimRpmSynthesizer.Create;
    try
      if MtrDriveStr = 'downshift_blip' then
        MtrSimEv.Profile := amdHeelToeDownshiftRevBlip
      else if MtrDriveStr = 'static_loop' then
        MtrSimEv.Profile := amdStaticPitchShiftLoopBaseline
      else
        MtrSimEv.Profile := amdFullThrottleUpshiftTurbo;

      MtrSimRep := MtrSimEv.SynthesizeMotorAcousticState;
      MtrSimEv.SpawnDynoExhaustRigInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Synthesize AudioMotorSim RPM');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MtrSimRep.CurrentEngineRpm > 500.0);
        OutPayload.Add('currentEngineRpm', MtrSimRep.CurrentEngineRpm);
        OutPayload.Add('turboBoostPsi', MtrSimRep.TurboBoostPsi);
        OutPayload.Add('revMatchThrottleBlipPct', MtrSimRep.RevMatchThrottleBlipPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MtrSimEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_resimulate_networked_physics' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    NetPhyModeStr := 'island_120hz';
    if ArgsObj <> nil then
      NetPhyModeStr := LowerCase(ArgsObj.Get('mode', 'island_120hz'));

    NetPhyEv := TChaosNetworkedPhysicsRewinder.Create;
    try
      if NetPhyModeStr = 'full_world' then
        NetPhyEv.Mode := nprFullWorldNaiveResim
      else if NetPhyModeStr = 'dead_reckon' then
        NetPhyEv.Mode := nprExtrapolatedRubberbandSnap
      else
        NetPhyEv.Mode := nprIslandScoped120HzResim;

      NetPhyRep := NetPhyEv.EvaluateRewindResimulation;
      NetPhyEv.SpawnRollbackArenaInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Resimulate Networked Physics');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', NetPhyRep.FixedAsyncTickHz = 120);
        OutPayload.Add('resimulatedIslandBodies', NetPhyRep.ResimulatedIslandBodies);
        OutPayload.Add('maxCorrectionSnapCm', NetPhyRep.MaxCorrectionSnapCm);
        OutPayload.Add('totalResimCpuCostMs', NetPhyRep.TotalResimCpuCostMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(NetPhyEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_calibrate_ulensfile_fiz' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    LnsFizModeStr := 'anamorphic_fiz';
    if ArgsObj <> nil then
      LnsFizModeStr := LowerCase(ArgsObj.Get('profile', 'anamorphic_fiz'));

    LnsFizCal := TCameraLensFileFizCalibrator.Create;
    try
      if LnsFizModeStr = 'spherical_prime' then
        LnsFizCal.Profile := clcSphericalPrime24MmWide
      else if LnsFizModeStr = 'uncalibrated_pinhole' then
        LnsFizCal.Profile := clcUncalibratedPinholeParallax
      else
        LnsFizCal.Profile := clcAnamorphic35To105FizLut;

      LnsFizRep := LnsFizCal.CalibrateLensFile;
      LnsFizCal.SpawnCalibrationStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Calibrate ULensFile FIZ');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', LnsFizRep.AnamorphicSqueezeFactor >= 1.0);
        OutPayload.Add('meanReprojectionRmsePx', LnsFizRep.MeanReprojectionRmsePx);
        OutPayload.Add('cgPlateEdgeParallaxPx', LnsFizRep.CgPlateEdgeParallaxPx);
        OutPayload.Add('checkerboardCapturesSolved', LnsFizRep.CheckerboardCapturesSolved);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(LnsFizCal);
    end;
    Exit;
  end;

  if ToolName = 'cge_compile_rigvm_bytecode' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    RvmOptStr := 'full_ast_lazy';
    if ArgsObj <> nil then
      RvmOptStr := LowerCase(ArgsObj.Get('opt', 'full_ast_lazy'));

    RvmCmpEv := TRigVmBytecodeAstOptimizer.Create;
    try
      if RvmOptStr = 'const_fold_only' then
        RvmCmpEv.OptLevel := rvoConstantFoldOnlyNoLazy
      else if RvmOptStr = 'debug_unopt' then
        RvmCmpEv.OptLevel := rvoUnoptimizedDebugBytecode
      else
        RvmCmpEv.OptLevel := rvoFullAstFoldLazyBranch;

      RvmCmpRep := RvmCmpEv.CompileRigVmAst;
      RvmCmpEv.SpawnRigVmAstGraphInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Compile RigVM Bytecode');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', RvmCmpRep.FinalEmittedOpcodes > 0);
        OutPayload.Add('finalEmittedOpcodes', RvmCmpRep.FinalEmittedOpcodes);
        OutPayload.Add('opcodeReductionPct', RvmCmpRep.OpcodeReductionPct);
        OutPayload.Add('perCharacterExecMicroSec', RvmCmpRep.PerCharacterExecMicroSec);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(RvmCmpEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_csvprofile_perfreport' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CsvRunStr := 'cl200_green';
    if ArgsObj <> nil then
      CsvRunStr := LowerCase(ArgsObj.Get('run', 'cl200_green'));

    CsvPrfGt := TCsvProfilerPerfReportGate.Create;
    try
      if CsvRunStr = 'rhi_warning' then
        CsvPrfGt.Run := cprMinorRhiSpikeWarning
      else if CsvRunStr = 'regressed_hitch' then
        CsvPrfGt.Run := cprRegressedPsoHitchBlocked
      else
        CsvPrfGt.Run := cprOptimizedCl200GreenGate;

      CsvPrfRep := CsvPrfGt.AuditCsvPerfCapture;
      CsvPrfGt.SpawnPerfTelemetryBarsInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Audit CSV Profiler PerfReport');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CsvPrfRep.CapturedCsvFrames = 3600);
        OutPayload.Add('gatePassed', CsvPrfRep.GatePassed);
        OutPayload.Add('candidateFrameP99Ms', CsvPrfRep.CandidateFrameP99Ms);
        OutPayload.Add('missedVSyncFrames', CsvPrfRep.MissedVSyncFrames);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CsvPrfGt);
    end;
    Exit;
  end;

  if ToolName = 'cge_upscale_tsr_history' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    TsrPreStr := 'tsr_50_4k';
    if ArgsObj <> nil then
      TsrPreStr := LowerCase(ArgsObj.Get('preset', 'tsr_50_4k'));

    TsrUpsEv := TTemporalSuperResUpscaler.Create;
    try
      if TsrPreStr = 'tsr_67_4k' then
        TsrUpsEv.Preset := tqpCinematic4kFrom1440pQuality
      else if TsrPreStr = 'legacy_taau' then
        TsrUpsEv.Preset := tqpLegacyTaaUpscalesGhosting
      else
        TsrUpsEv.Preset := tqpNative4kFrom1080pPerformance;

      TsrUpsRep := TsrUpsEv.EvaluateTsrUpscale;
      TsrUpsEv.SpawnTsrTestBenchInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Upscale TSR History');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', TsrUpsRep.HistoryScreenPercentage >= 100);
        OutPayload.Add('psnrVsNative4kDb', TsrUpsRep.PsnrVsNative4kDb);
        OutPayload.Add('disocclusionGhostTrailPx', TsrUpsRep.DisocclusionGhostTrailPx);
        OutPayload.Add('thinWireframeRetentionPct', TsrUpsRep.ThinWireframeRetentionPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(TsrUpsEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_fastgeo_containers' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    FstGeoModeStr := 'fastgeo_rhi';
    if ArgsObj <> nil then
      FstGeoModeStr := LowerCase(ArgsObj.Get('mode', 'fastgeo_rhi'));

    FstGeoSt := TFastGeoWorldStreamer.Create;
    try
      if FstGeoModeStr = 'packed_ism' then
        FstGeoSt.Mode := fgsPackedLevelActorIsmHybrid
      else if FstGeoModeStr = 'legacy_actors' then
        FstGeoSt.Mode := fgsLegacyUObjectActorPostLoad
      else
        FstGeoSt.Mode := fgsFastGeoActorlessContainers;

      FstGeoRep := FstGeoSt.EvaluateFastGeoCells;
      FstGeoSt.SpawnFastGeoGridInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Stream FastGeo Containers');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', FstGeoRep.StreamedWorldCells > 0);
        OutPayload.Add('gameThreadStreamInSpikeMs', FstGeoRep.GameThreadStreamInSpikeMs);
        OutPayload.Add('hitchEliminationPct', FstGeoRep.HitchEliminationPct);
        OutPayload.Add('allocatedUObjectHeaders', FstGeoRep.AllocatedUObjectHeaders);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(FstGeoSt);
    end;
    Exit;
  end;

  if ToolName = 'cge_trace_lumen_hwrt_hitlighting' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    LumHwModeStr := 'hybrid_hitlighting';
    if ArgsObj <> nil then
      LumHwModeStr := LowerCase(ArgsObj.Get('mode', 'hybrid_hitlighting'));

    LumHwEv := TLumenHwrtHitLightingTracer.Create;
    try
      if LumHwModeStr = 'full_hitlighting' then
        LumHwEv.Mode := lhmFullHitLightingGiAndReflections
      else if LumHwModeStr = 'software_sdf' then
        LumHwEv.Mode := lhmSoftwareSdfSurfaceCacheFallback
      else
        LumHwEv.Mode := lhmHitLightingReflectionsCacheGi;

      LumHwRep := LumHwEv.EvaluateLumenHwrt;
      LumHwEv.SpawnMirrorCornellStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Trace Lumen HWRT HitLighting');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', LumHwRep.TlasInstanceCount > 0);
        OutPayload.Add('skinnedDynamicReflectionOk', LumHwRep.SkinnedDynamicReflectionOk);
        OutPayload.Add('mirrorReflectionRmseDb', LumHwRep.MirrorReflectionRmseDb);
        OutPayload.Add('totalLumenHwrtGpuMs', LumHwRep.TotalLumenHwrtGpuMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(LumHwEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_predict_gas_ability_window' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    GasPrdModeStr := 'server_confirmed';
    if ArgsObj <> nil then
      GasPrdModeStr := LowerCase(ArgsObj.Get('scenario', 'server_confirmed'));

    GasPrdEv := TGasPredictionKeyEvaluator.Create;
    try
      if GasPrdModeStr = 'server_reject_rollback' then
        GasPrdEv.Scenario := gpsServerRejectedCleanRollback
      else if GasPrdModeStr = 'unpredicted_wait' then
        GasPrdEv.Scenario := gpsUnpredictedServerWaitLag
      else
        GasPrdEv.Scenario := gpsServerConfirmedZeroLag;

      GasPrdRep := GasPrdEv.EvaluatePredictionWindow;
      GasPrdEv.SpawnPredictionTimelineInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Predict GAS Ability Window');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', GasPrdRep.ZeroDesyncVerified);
        OutPayload.Add('perceivedInputLagMs', GasPrdRep.PerceivedInputLagMs);
        OutPayload.Add('rolledBackMontages', GasPrdRep.RolledBackMontages);
        OutPayload.Add('finalReconciledMana', GasPrdRep.FinalReconciledMana);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(GasPrdEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_simulate_controlrig_physics' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CrPhyModeStr := 'world_space';
    if ArgsObj <> nil then
      CrPhyModeStr := LowerCase(ArgsObj.Get('mode', 'world_space'));

    CrPhyEv := TControlRigPhysicsSimulator.Create;
    try
      if CrPhyModeStr = 'component_space' then
        CrPhyEv.Mode := crpComponentSpaceStiffSpring
      else if CrPhyModeStr = 'kinematic_fk' then
        CrPhyEv.Mode := crpUncollidedKinematicClip
      else
        CrPhyEv.Mode := crpWorldSpaceCoriolisDamped;

      CrPhyRep := CrPhyEv.StepRigPhysicsSolver;
      CrPhyEv.SpawnRigPhysicsCharacterInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Simulate ControlRig Physics');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CrPhyRep.TotalPhysicsBodies = 28);
        OutPayload.Add('maxBodyPenetrationMm', CrPhyRep.MaxBodyPenetrationMm);
        OutPayload.Add('centrifugalLagAngleDeg', CrPhyRep.CentrifugalLagAngleDeg);
        OutPayload.Add('totalControlRigPhysMs', CrPhyRep.TotalControlRigPhysMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CrPhyEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_orchestrate_common_loading_screen' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    CmnLdModeStr := 'full_holdout';
    if ArgsObj <> nil then
      CmnLdModeStr := LowerCase(ArgsObj.Get('policy', 'full_holdout'));

    CmnLdEv := TCommonLoadingScreenOrchestrator.Create;
    try
      if CmnLdModeStr = 'skip_warmup' then
        CmnLdEv.Policy := clhSkipShaderAndTextureWarmup
      else if CmnLdModeStr = 'premature_fade' then
        CmnLdEv.Policy := clhPrematureMapLoadCameraPopIn
      else
        CmnLdEv.Policy := clhAllSubsystemsReadyPlusHoldout;

      CmnLdRep := CmnLdEv.OrchestrateLoadingTransition;
      CmnLdEv.SpawnLoadingPortalInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Orchestrate CommonLoadingScreen');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', CmnLdRep.SlateMovieThreadHz = 60);
        OutPayload.Add('unstreamedMipPopInCount', CmnLdRep.UnstreamedMipPopInCount);
        OutPayload.Add('firstFrameHitchAfterFadeMs', CmnLdRep.FirstFrameHitchAfterFadeMs);
        OutPayload.Add('totalTransitionTimeSec', CmnLdRep.TotalTransitionTimeSec);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(CmnLdEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_replicate_mass_client_bubble' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MssRepModeStr := 'quantized_bubble';
    if ArgsObj <> nil then
      MssRepModeStr := LowerCase(ArgsObj.Get('mode', 'quantized_bubble'));

    MssRepEv := TMassReplicationBubbleReplicator.Create;
    try
      if MssRepModeStr = 'float_bubble' then
        MssRepEv.Mode := mrbUnquantizedFullFloatBubble
      else if MssRepModeStr = 'naive_actors' then
        MssRepEv.Mode := mrbNaivePerPawnAActorChannels
      else
        MssRepEv.Mode := mrbQuantizedClientBubbleLod;

      MssRepRep := MssRepEv.EvaluateClientBubble;
      MssRepEv.SpawnMassBubbleRingsInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Replicate Mass Client Bubble');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MssRepRep.TotalCrowdEntities = 1200);
        OutPayload.Add('perClientBandwidthKbSec', MssRepRep.PerClientBandwidthKbSec);
        OutPayload.Add('bandwidthSavingsPct', MssRepRep.BandwidthSavingsPct);
        OutPayload.Add('serverRepGatherCpuMs', MssRepRep.ServerRepGatherCpuMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MssRepEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_sculpt_dynamicmesh_bvh' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    DynMshModeStr := 'incremental_bvh';
    if ArgsObj <> nil then
      DynMshModeStr := LowerCase(ArgsObj.Get('mode', 'incremental_bvh'));

    DynMshEv := TDynamicMeshBvhSculptor.Create;
    try
      if DynMshModeStr = 'full_bvh' then
        DynMshEv.Mode := dmsFullMeshBvhRebuildBoolean
      else if DynMshModeStr = 'legacy_procmesh' then
        DynMshEv.Mode := dmsLegacyProceduralMeshFullCopy
      else
        DynMshEv.Mode := dmsIncrementalAabbSubtreeBoolean;

      DynMshRep := DynMshEv.EvaluateDynamicSculpt;
      DynMshEv.SpawnCrateredWallInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Sculpt DynamicMesh BVH');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', DynMshRep.TotalMeshTriangles > 0);
        OutPayload.Add('nonManifoldEdgesAfterBoolean', DynMshRep.NonManifoldEdgesAfterBoolean);
        OutPayload.Add('runtimeBooleanStepMs', DynMshRep.RuntimeBooleanStepMs);
        OutPayload.Add('gpuSectionPartialUploadKb', DynMshRep.GpuSectionPartialUploadKb);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(DynMshEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_evaluate_vehicle_aero_thermals' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    VehAerModeStr := 'active_aero';
    if ArgsObj <> nil then
      VehAerModeStr := LowerCase(ArgsObj.Get('mode', 'active_aero'));

    VehAerEv := TChaosVehicleAeroThermalEvaluator.Create;
    try
      if VehAerModeStr = 'drs_slipstream' then
        VehAerEv.Mode := vatDrsSlipstreamStraightaway
      else if VehAerModeStr = 'blistered_tires' then
        VehAerEv.Mode := vatOverheatedBlisteredTiresZeroAero
      else
        VehAerEv.Mode := vatActiveAeroHighDownforceWindow;

      VehAerRep := VehAerEv.EvaluateAeroThermals;
      VehAerEv.SpawnAeroTunnelCarInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Evaluate Vehicle Aero & Tire Thermals');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', VehAerRep.SpeedKmh > 0.0);
        OutPayload.Add('optimalThermalGripWindow', VehAerRep.OptimalThermalGripWindow);
        OutPayload.Add('totalDownforceNewtons', VehAerRep.TotalDownforceNewtons);
        OutPayload.Add('totalAeroDragNewtons', VehAerRep.TotalAeroDragNewtons);
        OutPayload.Add('peakCorneringLateralG', VehAerRep.PeakCorneringLateralG);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(VehAerEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_drive_slate_automation_spec' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    AutDrvSpecStr := 'by_id_wcag';
    if ArgsObj <> nil then
      AutDrvSpecStr := LowerCase(ArgsObj.Get('spec', 'by_id_wcag'));

    AutDrvEv := TSlateAutomationDriverRunner.Create;
    try
      if AutDrvSpecStr = 'gamepad_focus' then
        AutDrvEv.Spec := sadGamepadChordFocusCycleAudit
      else if AutDrvSpecStr = 'fragile_pixel' then
        AutDrvEv.Spec := sadFragilePixelCoordAndFocusTrapFail
      else
        AutDrvEv.Spec := sadSemanticByIdAndWcagPass;

      AutDrvRep := AutDrvEv.RunAutomationSpec;
      AutDrvEv.SpawnSlateWidgetAuditTreeInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Drive Slate Automation Spec');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', AutDrvRep.ExecutedSteps > 0);
        OutPayload.Add('suiteGatePassed', AutDrvRep.SuiteGatePassed);
        OutPayload.Add('passedSteps', AutDrvRep.PassedSteps);
        OutPayload.Add('focusTrapViolations', AutDrvRep.FocusTrapViolations);
        OutPayload.Add('minWcagContrastRatio', AutDrvRep.MinWcagContrastRatio);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(AutDrvEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_execute_movie_render_graph' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MrgLayModeStr := 'multilayer_holdout';
    if ArgsObj <> nil then
      MrgLayModeStr := LowerCase(ArgsObj.Get('mode', 'multilayer_holdout'));

    MrgLayEv := TMovieRenderGraphEvaluator.Create;
    try
      if MrgLayModeStr = 'single_beauty' then
        MrgLayEv.Mode := mrgSingleLayerBeautyWithObjectIds
      else if MrgLayModeStr = 'legacy_monolithic' then
        MrgLayEv.Mode := mrgLegacyMonolithicNoHoldoutBleed
      else
        MrgLayEv.Mode := mrgMultiLayerHoldoutCryptomatteExr;

      MrgLayRep := MrgLayEv.EvaluateMovieGraph;
      MrgLayEv.SpawnRenderLayerStageInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Execute Movie Render Graph');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MrgLayRep.ActiveLayerCount > 0);
        OutPayload.Add('frameCompositeClean', MrgLayRep.FrameCompositeClean);
        OutPayload.Add('activeLayerCount', MrgLayRep.ActiveLayerCount);
        OutPayload.Add('cryptomatteUniqueHashes', MrgLayRep.CryptomatteUniqueHashes);
        OutPayload.Add('holdoutEdgeHaloErrorDb', MrgLayRep.HoldoutEdgeHaloErrorDb);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MrgLayEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_route_livelink_hub_subjects' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    LlhRtrModeStr := 'genlock_timecode';
    if ArgsObj <> nil then
      LlhRtrModeStr := LowerCase(ArgsObj.Get('mode', 'genlock_timecode'));

    LlhRtrEv := TLiveLinkHubTimecodeRouter.Create;
    try
      if LlhRtrModeStr = 'latest_frame' then
        LlhRtrEv.Mode := llhLatestFrameLowLatencyBypass
      else if LlhRtrModeStr = 'wallclock_desync' then
        LlhRtrEv.Mode := llhUnsyncedWallClockDriftDesync
      else
        LlhRtrEv.Mode := llhGenlockedTimecodeBufferAligned;

      LlhRtrRep := LlhRtrEv.EvaluateHubRouting;
      LlhRtrEv.SpawnMocapStageHubInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Route Live Link Hub Subjects');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', LlhRtrRep.ActiveSubjectStreams > 0);
        OutPayload.Add('allStreamsTimecodeLocked', LlhRtrRep.AllStreamsTimecodeLocked);
        OutPayload.Add('maxInterStreamSkewMs', LlhRtrRep.MaxInterStreamSkewMs);
        OutPayload.Add('connectedEditorClients', LlhRtrRep.ConnectedEditorClients);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(LlhRtrEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_predict_character_trajectory' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    ChrTrjModeStr := 'spring_damper';
    if ArgsObj <> nil then
      ChrTrjModeStr := LowerCase(ArgsObj.Get('mode', 'spring_damper'));

    ChrTrjEv := TCharacterTrajectoryPredictor.Create;
    try
      if ChrTrjModeStr = 'strafe_lock' then
        ChrTrjEv.Mode := ctpStrafeLockTargetFacing
      else if ChrTrjModeStr = 'linear_overshoot' then
        ChrTrjEv.Mode := ctpLinearExtrapolationOvershoot
      else
        ChrTrjEv.Mode := ctpSpringDamperBankingArc;

      ChrTrjRep := ChrTrjEv.EvaluateTrajectory;
      ChrTrjEv.SpawnTrajectoryRibbonInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Predict Character Trajectory');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', ChrTrjRep.TotalTrajectorySamples > 0);
        OutPayload.Add('trajectoryArcSmooth', ChrTrjRep.TrajectoryArcSmooth);
        OutPayload.Add('apexTurnOvershootCm', ChrTrjRep.ApexTurnOvershootCm);
        OutPayload.Add('totalTrajectorySamples', ChrTrjRep.TotalTrajectorySamples);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(ChrTrjEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_build_metasound_dynamic_graph' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    MsBldModeStr := 'desktop';
    if ArgsObj <> nil then
      MsBldModeStr := LowerCase(ArgsObj.Get('page', 'desktop'));

    MsBldEv := TMetaSoundBuilderGraphEvaluator.Create;
    try
      if MsBldModeStr = 'mobile' then
        MsBldEv.Mode := msbMobileScaledPagePruned
      else if MsBldModeStr = 'legacy_pop' then
        MsBldEv.Mode := msbUnbufferedTopologyPopGlitch
      else
        MsBldEv.Mode := msbDesktopHighFidelityPage;

      MsBldRep := MsBldEv.EvaluateBuilderGraph;
      MsBldEv.SpawnMetaSoundPatchRackInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Build MetaSound Dynamic Graph');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', MsBldRep.GraphNodeCount > 0);
        OutPayload.Add('clickFreeHotSwap', MsBldRep.ClickFreeHotSwap);
        OutPayload.Add('graphNodeCount', MsBldRep.GraphNodeCount);
        OutPayload.Add('totalAudioRenderLoadPct', MsBldRep.TotalAudioRenderLoadPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(MsBldEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_apply_landscape_patch_stack' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    LndPtcModeStr := 'priority_stack';
    if ArgsObj <> nil then
      LndPtcModeStr := LowerCase(ArgsObj.Get('mode', 'priority_stack'));

    LndPtcEv := TLandscapePatchStackEvaluator.Create;
    try
      if LndPtcModeStr = 'circle_pads' then
        LndPtcEv.Mode := lpsCirclePadFlattenOnlyMode
      else if LndPtcModeStr = 'destructive_sculpt' then
        LndPtcEv.Mode := lpsDestructiveBakedHeightSeamTear
      else
        LndPtcEv.Mode := lpsNonDestructivePriorityPatchStack;

      LndPtcRep := LndPtcEv.EvaluatePatchStack;
      LndPtcEv.SpawnPatchedTerrainSettlementInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Apply Landscape Patch Stack');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', LndPtcRep.DirtyHeightmapTiles > 0);
        OutPayload.Add('nonDestructiveReversible', LndPtcRep.NonDestructiveReversible);
        OutPayload.Add('activePatchCount', LndPtcRep.ActivePatchCount);
        OutPayload.Add('foundationGapErrorCm', LndPtcRep.FoundationGapErrorCm);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(LndPtcEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_vectorize_niagara_vectorvm' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    VecVmModeStr := 'fma_coalesced';
    if ArgsObj <> nil then
      VecVmModeStr := LowerCase(ArgsObj.Get('mode', 'fma_coalesced'));

    VecVmEv := TNiagaraVectorVmSimdOptimizer.Create;
    try
      if VecVmModeStr = 'standard_4wide' then
        VecVmEv.Mode := vvmStandard4WideNoFmaFusion
      else if VecVmModeStr = 'legacy_scalar' then
        VecVmEv.Mode := vvmLegacyScalarUnoptimizedSpill
      else
        VecVmEv.Mode := vvmNewExperimental4WideFmaCoalesced;

      VecVmRep := VecVmEv.EvaluateVectorVm;
      VecVmEv.SpawnSimdParticleLanesInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Vectorize Niagara VectorVM');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', VecVmRep.TotalCpuParticles > 0);
        OutPayload.Add('zeroL1RegisterSpill', VecVmRep.ZeroL1RegisterSpill);
        OutPayload.Add('peakTempRegisters', VecVmRep.PeakTempRegisters);
        OutPayload.Add('totalSimStepMs', VecVmRep.TotalSimStepMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(VecVmEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_audit_enhanced_input_combos' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    EnhCmbModeStr := 'clean_chords';
    if ArgsObj <> nil then
      EnhCmbModeStr := LowerCase(ArgsObj.Get('mode', 'clean_chords'));

    EnhCmbEv := TEnhancedInputComboAuditor.Create;
    try
      if EnhCmbModeStr = 'dual_profile' then
        EnhCmbEv.Mode := eicGamepadKbmDualProfileVerified
      else if EnhCmbModeStr = 'unchorded_collision' then
        EnhCmbEv.Mode := eicAmbiguousUnchordedKeyCollision
      else
        EnhCmbEv.Mode := eicCleanChordPrioritiesZeroConflict;

      EnhCmbRep := EnhCmbEv.AuditInputCombos;
      EnhCmbEv.SpawnComboChordDeckInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Audit Enhanced Input Combos');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', EnhCmbRep.TotalComboSteps > 0);
        OutPayload.Add('keymapShipReady', EnhCmbRep.KeymapShipReady);
        OutPayload.Add('detectedBindingCollisions', EnhCmbRep.DetectedBindingCollisions);
        OutPayload.Add('mappableKeySlots', EnhCmbRep.MappableKeySlots);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(EnhCmbEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_composite_slate_postbuffer' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    SltPbfModeStr := 'dual_kawase';
    if ArgsObj <> nil then
      SltPbfModeStr := LowerCase(ArgsObj.Get('mode', 'dual_kawase'));

    SltPbfEv := TSlatePostBufferCompositor.Create;
    try
      if SltPbfModeStr = 'quarter_res' then
        SltPbfEv.Mode := spbQuarterResFastHudFrost
      else if SltPbfModeStr = 'legacy_gaussian' then
        SltPbfEv.Mode := spbLegacyFullResGaussianBoxStall
      else
        SltPbfEv.Mode := spbDualKawasePyramidStencilMasked;

      SltPbfRep := SltPbfEv.EvaluatePostBuffer;
      SltPbfEv.SpawnFrostedHudLayersInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Composite Slate PostBuffer');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', SltPbfRep.ActivePostBuffers > 0);
        OutPayload.Add('zeroBackbufferReadHazard', SltPbfRep.ZeroBackbufferReadHazard);
        OutPayload.Add('totalCompositeGpuMs', SltPbfRep.TotalCompositeGpuMs);
        OutPayload.Add('totalScratchVramMb', SltPbfRep.TotalScratchVramMb);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(SltPbfEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_profile_taskgraph_scheduler' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    TskSchModeStr := 'work_stealing';
    if ArgsObj <> nil then
      TskSchModeStr := LowerCase(ArgsObj.Get('mode', 'work_stealing'));

    TskSchEv := TTaskGraphSchedulerProfiler.Create;
    try
      if TskSchModeStr = 'no_retraction' then
        TskSchEv.Mode := tgsStandardWorkerPoolNoInline
      else if TskSchModeStr = 'legacy_mutex' then
        TskSchEv.Mode := tgsLegacyGlobalQueueMutexContention
      else
        TskSchEv.Mode := tgsLowLevelTasksWorkStealingInline;

      TskSchRep := TskSchEv.EvaluateScheduler;
      TskSchEv.SpawnWorkerGanttDagInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Profile TaskGraph Scheduler');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', TskSchRep.TotalDispatchedTasks > 0);
        OutPayload.Add('busyWaitContentionFree', TskSchRep.BusyWaitContentionFree);
        OutPayload.Add('frameCriticalPathMs', TskSchRep.FrameCriticalPathMs);
        OutPayload.Add('workerUtilizationPct', TskSchRep.WorkerUtilizationPct);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(TskSchEv);
    end;
    Exit;
  end;

  if ToolName = 'cge_stream_iostore_ondemand_chunks' then
  begin
    if not RequireOpenDesign(mamEditWithUndo, Result) then Exit;

    IoOndModeStr := 'http2_lru';
    if ArgsObj <> nil then
      IoOndModeStr := LowerCase(ArgsObj.Get('mode', 'http2_lru'));

    IoOndEv := TIoStoreOnDemandHttpStreamer.Create;
    try
      if IoOndModeStr = 'cold_cdn' then
        IoOndEv.Mode := iodColdCdnNoLocalDiskCache
      else if IoOndModeStr = 'monolithic_install' then
        IoOndEv.Mode := iodMonolithicFullDownloadInstallGate
      else
        IoOndEv.Mode := iodHttp2CoalescedRangeAndHostLru;

      IoOndRep := IoOndEv.EvaluateOnDemandStream;
      IoOndEv.SpawnCdnChunkCacheTowerInDesign(DesignRoot, DesignOwner);
      MarkDesignModified('MCP Stream IoStore On-Demand Chunks');

      OutPayload := TJSONObject.Create;
      try
        OutPayload.Add('ok', IoOndRep.InitialBootDownloadGb > 0.0);
        OutPayload.Add('instantBootPlayable', IoOndRep.InstantBootPlayable);
        OutPayload.Add('installFootprintSavedPct', IoOndRep.InstallFootprintSavedPct);
        OutPayload.Add('p95ChunkDecodeLatencyMs', IoOndRep.P95ChunkDecodeLatencyMs);
        OutPayload.Add('studioCatalogCount', TStudioHubManager.StudioCount);
        Result := MakeToolTextResult(OutPayload.FormatJSON);
      finally
        FreeAndNil(OutPayload);
      end;
    finally
      FreeAndNil(IoOndEv);
    end;
    Exit;
  end;

  Handled := false;
end;

function TCastleMcpServer.ExecuteMcpTool(const ToolName: String;
  const ArgsObj: TJSONObject; out IsToolError: Boolean): TJSONObject;
var
  Handled: Boolean;
begin
  IsToolError := false;
  DoLog('[MCP] Tool call: ' + ToolName);

  Result := ExecuteMcpToolBatch1(ToolName, ArgsObj, IsToolError, Handled);
  if Handled then Exit;
  Result := ExecuteMcpToolBatch2(ToolName, ArgsObj, IsToolError, Handled);
  if Handled then Exit;
  Result := ExecuteMcpToolBatch3(ToolName, ArgsObj, IsToolError, Handled);
  if Handled then Exit;
  Result := ExecuteMcpToolBatch4(ToolName, ArgsObj, IsToolError, Handled);
  if Handled then Exit;

  IsToolError := true;
  Result := MakeToolTextResult('Unknown MCP tool: ' + ToolName, true);
end;

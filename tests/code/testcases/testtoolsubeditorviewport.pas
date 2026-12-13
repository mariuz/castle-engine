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

{ Automated tests for Phase 402 (Horizon 14): Embedded Hardware-Accelerated 3D
  TCastleControl Sub-Editor Viewports (SEditorViewport / FAdvancedPreviewScene
  Parity), 122-Studio Hub & 45th MCP Tool (cge_configure_subeditor_viewport). }
unit TestToolSubEditorViewport;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math, fpjson, jsonparser,
  CastleTester, CastleVectors, CastleUIControls, CastleViewport,
  CastleRenderOptions,
  CastleMaterialInstance, CastleMeshEditor,
  ToolSubEditorViewport, ToolStudioHub, ToolMcpServer;

type
  TTestToolSubEditorViewport = class(TCastleTestCase)
  published
    procedure TestPreviewMeshShapesViewModesFloorGridAndTurntableOnLiveViewport;
    procedure TestEnvironmentRigLDragLightingFocusCameraFramingAndLiveAssetBinding;
    procedure TestUnified122StudioHubAnd45thMcpConfigureSubEditorViewport;
  end;

implementation

procedure TTestToolSubEditorViewport.TestPreviewMeshShapesViewModesFloorGridAndTurntableOnLiveViewport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Rig: TSubEditorPreviewSceneRig;
begin
  OwnerComp := TComponent.Create(nil);
  Rig := TSubEditorPreviewSceneRig.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    Rig.AttachToViewport(VP, OwnerComp);

    { 1. Default Shader Sphere builds real X3D IndexedTriangleSet geometry inside VP }
    AssertTrue(Rig.PreviewAssetScene <> nil);
    AssertFalse(Rig.PreviewAssetScene.BoundingBox.IsEmpty);
    AssertTrue(Rig.LastVertexCount >= 400);
    AssertTrue(Rig.LastTriangleCount >= 800);
    AssertTrue(Rig.FloorGridScene.Exists);

    { 2. Switch across all 5 SEditorViewport preview shapes }
    Rig.SetPreviewShape(sepmChamferCube);
    AssertEquals(12, Rig.LastTriangleCount);
    Rig.SetPreviewShape(sepmPlanarQuad);
    AssertEquals(12, Rig.LastTriangleCount);
    Rig.SetPreviewShape(sepmCylinderColumn);
    AssertTrue(Rig.LastTriangleCount >= 96);
    Rig.SetPreviewShape(sepmMannequinRig);
    AssertEquals(72, Rig.LastTriangleCount);
    AssertFalse(Rig.PreviewAssetScene.BoundingBox.IsEmpty);

    { 3. SEditorViewport view modes drive real TCastleScene.RenderOptions }
    Rig.SetViewMode(sevmWireframeOnly);
    AssertTrue(Rig.PreviewAssetScene.RenderOptions.WireframeEffect = weWireframeOnly);
    AssertFalse(Rig.PreviewAssetScene.RenderOptions.Lighting);

    Rig.SetViewMode(sevmLitWireframe);
    AssertTrue(Rig.PreviewAssetScene.RenderOptions.WireframeEffect = weSolidWireframe);
    AssertTrue(Rig.PreviewAssetScene.RenderOptions.Lighting);

    Rig.SetViewMode(sevmUnlitBaseColor);
    AssertFalse(Rig.PreviewAssetScene.RenderOptions.Lighting);

    Rig.SetViewMode(sevmLitPbr);
    AssertTrue(Rig.PreviewAssetScene.RenderOptions.Lighting);
    AssertTrue(Rig.PreviewAssetScene.RenderOptions.WireframeEffect = weNormal);

    { 4. Floor grid visibility & Turntable rotation }
    Rig.SetShowFloorGrid(False);
    AssertFalse(Rig.FloorGridScene.Exists);
    Rig.SetShowFloorGrid(True);
    AssertTrue(Rig.FloorGridScene.Exists);

    Rig.TurntableEnabled := True;
    Rig.TurntableSpeedDegPerSec := 90.0;
    Rig.StepTurntable(0.5);
    AssertSameValue(45.0, Rig.TurntableAngleDeg, 0.01);
    AssertSameValue(DegToRad(45.0), Rig.PreviewRootTransform.Rotation.W, 0.001);
  finally
    FreeAndNil(Rig);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSubEditorViewport.TestEnvironmentRigLDragLightingFocusCameraFramingAndLiveAssetBinding;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Rig: TSubEditorPreviewSceneRig;
  DirBefore, DirAfter, CamPos, CamDir, CamUp, ToPivot: TVector3;
  DistSmall, DistScaled: Single;
  Mi: TCastleMaterialInstance;
  Mpc: TCastleMaterialParameterCollection;
  MeshAsset: TCastleMeshEditorAsset;
  SavedJson: String;
begin
  OwnerComp := TComponent.Create(nil);
  Rig := TSubEditorPreviewSceneRig.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    Rig.AttachToViewport(VP, OwnerComp);

    { 1. UE5 L+Drag RotateEnvironmentRig(+90 deg) rotates KeySunLight XZ azimuth orthogonally }
    DirBefore := Rig.KeySunLight.Direction;
    Rig.RotateEnvironmentRig(90.0);
    DirAfter := Rig.KeySunLight.Direction;
    AssertSameValue(1.0, DirAfter.Length, 0.001);
    AssertSameValue(0.0,
      DirBefore.X * DirAfter.X + DirBefore.Z * DirAfter.Z, 0.01);

    { 2. F-Key FocusCameraOnPreviewBounds aims camera directly at asset center & scales with size }
    Rig.SetPreviewShape(sepmShaderSphere);
    DistSmall := Rig.FocusCameraOnPreviewBounds;
    VP.Camera.GetWorldView(CamPos, CamDir, CamUp);
    ToPivot := (Rig.OrbitPivot - CamPos).Normalize;
    AssertTrue(TVector3.DotProduct(CamDir, ToPivot) > 0.999);

    Rig.PreviewRootTransform.Scale := Vector3(2.5, 2.5, 2.5);
    DistScaled := Rig.FocusCameraOnPreviewBounds;
    AssertTrue(DistScaled > DistSmall * 2.2);
    Rig.PreviewRootTransform.Scale := Vector3(1.0, 1.0, 1.0);

    { 3. Live Material Instance + MPC Monsoon Rain PBR binding }
    Mpc := TCastleMaterialParameterCollection.Create(OwnerComp);
    Mpc.ApplyPreset(mpcpMonsoonRainStorm);
    Mi := TCastleMaterialInstance.Create(OwnerComp);
    Mi.Name := 'MI_GoldArmor';
    Mi.ApplyPreset(mipSciFiTitaniumTrim);
    Rig.BindMaterialInstance(Mi, Mpc);
    AssertTrue(Pos('MI_GoldArmor', Rig.BoundAssetSummary) > 0);
    AssertTrue(Rig.Roughness < 0.30);

    { 4. Live Mesh Editor V-HACD 3-Hull + Socket 3D Gizmo overlay binding }
    MeshAsset := TCastleMeshEditorAsset.Create(OwnerComp);
    MeshAsset.ApplyPreset(mepGothicArchwayConcave3Hulls);
    Rig.BindMeshEditorAsset(MeshAsset);
    AssertEquals(3, Rig.LastOverlayHullCount);
    AssertTrue(Rig.LastOverlaySocketCount >= 2);
    AssertTrue(Rig.OverlayHullScene.Exists);
    AssertTrue(Rig.OverlaySocketScene.Exists);

    { 5. Lossless JSON config roundtrip }
    SavedJson := Rig.ExportConfigJson;
    Rig.SetViewMode(sevmClayMatcap);
    AssertTrue(Rig.ImportConfigJson(SavedJson));
    AssertTrue(Rig.ViewMode = sevmLitPbr);
  finally
    FreeAndNil(Rig);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolSubEditorViewport.TestUnified122StudioHubAnd45thMcpConfigureSubEditorViewport;
var
  Entry: TStudioCatalogEntry;
  Mcp: TCastleMcpServer;
  OwnerComp, RootUi: TComponent;
  VP: TCastleViewport;
  ListResp, CallResp, MdReport: String;
  ParsedResp, InnerData: TJSONData;
  ToolsArr: TJSONArray;
  FoundTool: Boolean;
  I: Integer;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('subeditor_3d_viewports', Entry));
  AssertEquals(402, Entry.PhaseNumber);

  TSubEditorPreviewSceneRig.SharedRig.ResetToDefaultLookDev;
  OwnerComp := TComponent.Create(nil);
  Mcp := TCastleMcpServer.Create(nil);
  try
    RootUi := TCastleUserInterface.Create(OwnerComp);
    RootUi.Name := 'RootUi';
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'ViewportMain';
    TCastleUserInterface(RootUi).InsertFront(VP);

    Mcp.AutonomyMode := mamFullControl;
    Mcp.StandaloneDesignRoot := RootUi;
    Mcp.StandaloneDesignOwner := OwnerComp;

    ListResp := Mcp.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list"}');
    ParsedResp := GetJSON(ListResp);
    try
      ToolsArr := ParsedResp.FindPath('result.tools') as TJSONArray;
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
      FoundTool := False;
      for I := 0 to ToolsArr.Count - 1 do
        if TJSONObject(ToolsArr.Items[I]).Get('name', '') = 'cge_configure_subeditor_viewport' then
          FoundTool := True;
      AssertTrue(FoundTool);
    finally
      FreeAndNil(ParsedResp);
    end;

    CallResp := Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_configure_subeditor_viewport","arguments":{"action":"configure","shape":"mannequin","viewMode":"lit_wireframe","envDeltaYawDeg":60.0}}}');
    ParsedResp := GetJSON(CallResp);
    try
      InnerData := GetJSON((ParsedResp.FindPath('result.content[0].text')).AsString);
      try
        AssertEquals(72, TJSONObject(InnerData).Get('triangleCount', 0));
        AssertEquals(TStudioHubManager.StudioCount, TJSONObject(InnerData).Get('studioCatalogCount', 0));
      finally
        FreeAndNil(InnerData);
      end;
    finally
      FreeAndNil(ParsedResp);
    end;

    MdReport := TStudioHubManager.BuildExecutiveMarkdownReport(RootUi, OwnerComp);
    AssertTrue(Pos('`220` across `6` domains', MdReport) > 0);
  finally
    FreeAndNil(Mcp);
    FreeAndNil(OwnerComp);
    TSubEditorPreviewSceneRig.SharedRig.ResetToDefaultLookDev;
  end;
end;

initialization
  RegisterTest(TTestToolSubEditorViewport);

end.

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

{ Automated tests for @link(ToolAssetReferenceViewer) (Phase 409 — Content
  Browser Custom Asset Thumbnails, Double-Click Tab Routing & Dependency
  Reference Viewer, `129` UE Studios & `52` MCP Tools). }
unit TestToolAssetReferenceViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolAssetReferenceViewer = class(TCastleTestCase)
  published
    procedure TestProceduralAssetThumbnailsAndDoubleClickTabRouting;
    procedure TestBidirectionalReferenceViewerSizeRollupAndDiskScan;
    procedure TestStudioHub129And52ndMcpInspectAssetReferencesTool;
  end;

implementation

uses
  CastleImages, CastleVectors, CastleViewport,
  ToolDockableWorkspace, ToolAssetReferenceViewer, ToolStudioHub, ToolMcpServer;

procedure TTestToolAssetReferenceViewer.TestProceduralAssetThumbnailsAndDoubleClickTabRouting;
var
  K: TCgeCustomAssetKind;
  Thumb: TRGBAlphaImage;
  Desc: TCgeAssetTypeDescriptor;
  PxBottom: PVector4Byte;
  WS: TDockableWorkspaceManager;
  Route: TAssetDoubleClickRouteResult;
begin
  for K := Low(TCgeCustomAssetKind) to High(TCgeCustomAssetKind) do
  begin
    Desc := TAssetReferenceRegistry.GetDescriptor(K);
    Thumb := TAssetReferenceRegistry.RenderProceduralAssetThumbnail(K, 64, 64);
    try
      AssertEquals(64, Thumb.Width);
      AssertEquals(64, Thumb.Height);
      { Bottom 4px row matches official UE5 class accent RGB }
      PxBottom := Thumb.PixelPtr(32, 1);
      AssertEquals(Desc.AccentRgb.X, PxBottom^.X);
      AssertEquals(Desc.AccentRgb.Y, PxBottom^.Y);
      AssertEquals(Desc.AccentRgb.Z, PxBottom^.Z);
    finally
      FreeAndNil(Thumb);
    end;
  end;

  WS := TDockableWorkspaceManager.Create;
  try
    AssertTrue(TAssetReferenceRegistry.RouteAssetDoubleClick(
      'Actors/BP_HeroKnight.castle-bp', WS, Route));
    AssertTrue(Route.Handled);
    AssertEquals('blueprint_editor', Route.TargetStudioId);
    AssertTrue(Route.OpenedWorkspaceTabIndex >= 0);

    AssertTrue(TAssetReferenceRegistry.RouteAssetDoubleClick(
      'VFX/NS_ArcaneSlash.castle-niagara', WS, Route));
    AssertEquals('gpu_niagara_renderer', Route.TargetStudioId);
  finally
    FreeAndNil(WS);
  end;
end;

procedure TTestToolAssetReferenceViewer.TestBidirectionalReferenceViewerSizeRollupAndDiskScan;
var
  Reg, DiskReg: TAssetReferenceRegistry;
  SnapBp, SnapMpc, SnapLvl, SnapDisk: TReferenceViewerSnapshot;
  TempDir: String;
  SL: TStringList;
begin
  Reg := TAssetReferenceRegistry.Create;
  try
    Reg.PopulateShowcaseProject;
    AssertEquals(12, Length(Reg.Items));

    SnapBp := Reg.BuildReferenceViewerSnapshot('Blueprints/BP_HeroKnight.castle-bp', 2);
    AssertEquals(1, SnapBp.DirectReferencerCount);
    AssertEquals(5, SnapBp.DirectDependencyCount);
    AssertTrue(SnapBp.TransitiveDependencyCount >= 7);
    AssertTrue(SnapBp.FocusInclusiveBytes > SnapBp.FocusExclusiveBytes);
    AssertFalse(SnapBp.SafeToDelete);

    { Shared MPC_WeatherGlobal is referenced by MI, PCG, and Niagara + upstream BP & Level }
    SnapMpc := Reg.BuildReferenceViewerSnapshot('Materials/MPC_WeatherGlobal.castle-mpc', 3);
    AssertEquals(3, SnapMpc.DirectReferencerCount);
    AssertTrue(SnapMpc.TransitiveReferencerCount >= 5);
    AssertFalse(SnapMpc.SafeToDelete);

    { Top-level map has 0 upstream referencers -> SafeToDelete = True }
    SnapLvl := Reg.BuildReferenceViewerSnapshot('Maps/LVL_CitadelCourtyard.castle-transform', 2);
    AssertEquals(0, SnapLvl.DirectReferencerCount);
    AssertTrue(SnapLvl.SafeToDelete);
  finally
    FreeAndNil(Reg);
  end;

  { Verify live disk folder scanning }
  TempDir := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'cge_refview_test_' + IntToStr(GetProcessID);
  ForceDirectories(TempDir);
  DiskReg := TAssetReferenceRegistry.Create;
  SL := TStringList.Create;
  try
    SL.Text := '{"mi": "castle-data:/mat_hero.castle-mi"}';
    SL.SaveToFile(IncludeTrailingPathDelimiter(TempDir) + 'actor_hero.castle-bp');
    SL.Text := '{"mpc": "castle-data:/global_weather.castle-mpc"}';
    SL.SaveToFile(IncludeTrailingPathDelimiter(TempDir) + 'mat_hero.castle-mi');
    SL.Text := '{"wetness": 0.65}';
    SL.SaveToFile(IncludeTrailingPathDelimiter(TempDir) + 'global_weather.castle-mpc');

    DiskReg.ScanDirectoryOnDisk(TempDir);
    AssertEquals(3, Length(DiskReg.Items));
    SnapDisk := DiskReg.BuildReferenceViewerSnapshot('mat_hero.castle-mi', 2);
    AssertEquals(1, SnapDisk.DirectReferencerCount);
    AssertEquals(1, SnapDisk.DirectDependencyCount);
  finally
    DeleteFile(IncludeTrailingPathDelimiter(TempDir) + 'actor_hero.castle-bp');
    DeleteFile(IncludeTrailingPathDelimiter(TempDir) + 'mat_hero.castle-mi');
    DeleteFile(IncludeTrailingPathDelimiter(TempDir) + 'global_weather.castle-mpc');
    RemoveDir(TempDir);
    FreeAndNil(SL);
    FreeAndNil(DiskReg);
  end;
end;

procedure TTestToolAssetReferenceViewer.TestStudioHub129And52ndMcpInspectAssetReferencesTool;
var
  Entry: TStudioCatalogEntry;
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Server: TCastleMcpServer;
  ToolsResp, CallResp: String;
  Parsed, Inner: TJSONData;
  ToolsArr, ContentArr: TJSONArray;
  PayloadObj: TJSONObject;
begin
  AssertTrue(TStudioHubManager.StudioCount >= 220);
  AssertTrue(TStudioHubManager.FindStudioById('asset_reference_viewer', Entry));
  AssertEquals(409, Entry.PhaseNumber);

  OwnerComp := TComponent.Create(nil);
  Server := TCastleMcpServer.Create(nil);
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';
    Server.AutonomyMode := mamFullControl;
    Server.StandaloneDesignRoot := VP;
    Server.StandaloneDesignOwner := OwnerComp;

    ToolsResp := Server.HandleJsonRpcString('{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}');
    Parsed := GetJSON(ToolsResp);
    try
      ToolsArr := TJSONObject(Parsed).Objects['result'].Arrays['tools'];
      AssertTrue(ToolsArr <> nil);
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;
    AssertTrue(Pos('cge_inspect_asset_references', ToolsResp) > 0);

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_inspect_asset_references","arguments":{"focusAsset":"Materials/MPC_WeatherGlobal.castle-mpc","depthLimit":3,"routeDoubleClick":true}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      AssertTrue(ContentArr <> nil);
      Inner := GetJSON(TJSONObject(ContentArr.Items[0]).Get('text', '{}'));
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Get('ok', false));
        AssertEquals(3, PayloadObj.Integers['directReferencerCount']);
        AssertEquals('material_instance', PayloadObj.Get('routedStudioId', ''));
        AssertEquals(TStudioHubManager.StudioCount, PayloadObj.Integers['studioCatalogCount']);
      finally
        FreeAndNil(Inner);
      end;
    finally
      FreeAndNil(Parsed);
    end;
  finally
    FreeAndNil(Server);
    FreeAndNil(OwnerComp);
  end;
end;

initialization
  RegisterTest(TTestToolAssetReferenceViewer);
end.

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

{ Automated tests for @link(ToolProjectLauncherDlc) (Phase 470 — UE 5.5
  `Project Launcher` & DLC Release Matrix Studio, Horizon 20 Finale:
  **190 UE Studios & 113 MCP Tools**). }
unit TestToolProjectLauncherDlc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolProjectLauncherDlc = class(TCastleTestCase)
  published
    procedure TestAssetRegistryPatchSubtraction94PctVsFullBaseReleaseCook;
    procedure TestDeployFarm3dSceneAndMarkdownReport;
    procedure TestStudioHub190MilestoneAnd113thMcpLaunchProjectDlcProfileTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolProjectLauncherDlc, ToolStudioHub, ToolMcpServer;

procedure TTestToolProjectLauncherDlc.TestAssetRegistryPatchSubtraction94PctVsFullBaseReleaseCook;
var
  Mtx: TProjectLauncherDlcMatrix;
  RepFull, RepPatch, RepDlc: TProjectLauncherDlcReport;
begin
  Mtx := TProjectLauncherDlcMatrix.Create;
  try
    Mtx.Profile := plpReleaseBaseV10FullCook;
    RepFull := Mtx.ExecuteLaunchProfile;
    AssertEquals(0, RepFull.ExcludedUnchangedPkgs);

    Mtx.Profile := plpPatchV101AssetRegistryDelta;
    RepPatch := Mtx.ExecuteLaunchProfile;
    AssertTrue(RepPatch.PatchSizeReductionPct > 94.0);
    AssertTrue(RepPatch.ExcludedUnchangedPkgs > 5000);
    AssertTrue(RepPatch.TotalOutputArchiveMB < RepFull.TotalOutputArchiveMB);

    Mtx.Profile := plpDlcExpansionMountPak;
    RepDlc := Mtx.ExecuteLaunchProfile;
    AssertTrue(RepDlc.PatchSizeReductionPct > 80.0);
    AssertTrue(RepDlc.AllDevicesDeployedOk);
  finally
    FreeAndNil(Mtx);
  end;
end;

procedure TTestToolProjectLauncherDlc.TestDeployFarm3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Mtx: TProjectLauncherDlcMatrix;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Mtx := TProjectLauncherDlcMatrix.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Mtx.SpawnDeployFarmInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 48);

    Md := TProjectLauncherDlcMatrix.BuildMarkdownReport(Mtx.LastReport, Mtx);
    AssertTrue(Pos('SProjectLauncher', Md) > 0);
  finally
    FreeAndNil(Mtx);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolProjectLauncherDlc.TestStudioHub190MilestoneAnd113thMcpLaunchProjectDlcProfileTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('project_launcher_dlc_cook_matrix', Entry));
  AssertEquals(470, Entry.PhaseNumber);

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
      AssertTrue(ToolsArr.Count >= 143);
    finally
      FreeAndNil(Parsed);
    end;

    CallResp := Server.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_launch_project_dlc_profile","arguments":{"profile":"patch_v101"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['patchSizeReductionPct'] > 94.0);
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
  RegisterTest(TTestToolProjectLauncherDlc);

end.

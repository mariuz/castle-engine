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

{ Automated tests for @link(ToolCameraLensFileFiz) (Phase 478 — UE 5.5
  `Camera Calibration` & `ULensFile` FIZ / Nodal Offset Studio, 198 UE Studios). }
unit TestToolCameraLensFileFiz;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester;

type
  TTestToolCameraLensFileFiz = class(TCastleTestCase)
  published
    procedure TestSubPixelLensCalibrationAndNodalParallaxElimination;
    procedure TestCalibrationStage3dSceneAndMarkdownReport;
    procedure TestStudioHub198And121stMcpCalibrateULensFileFizTool;
  end;

implementation

uses
  Math, CastleVectors, CastleViewport, CastleScene,
  ToolCameraLensFileFiz, ToolStudioHub, ToolMcpServer;

procedure TTestToolCameraLensFileFiz.TestSubPixelLensCalibrationAndNodalParallaxElimination;
var
  Cal: TCameraLensFileFizCalibrator;
  RepAna, RepPrime, RepPin: TCameraLensFileFizReport;
begin
  Cal := TCameraLensFileFizCalibrator.Create;
  try
    Cal.Profile := clcAnamorphic35To105FizLut;
    RepAna := Cal.CalibrateLensFile;
    AssertTrue(RepAna.MeanReprojectionRmsePx < 0.35);
    AssertTrue(RepAna.CgPlateEdgeParallaxPx < 0.40);
    AssertTrue(Cal.GetFizSample(2).NodalEntranceZOffsetCm > 7.0);

    Cal.Profile := clcSphericalPrime24MmWide;
    RepPrime := Cal.CalibrateLensFile;
    AssertTrue(RepPrime.MeanReprojectionRmsePx < RepAna.MeanReprojectionRmsePx);

    Cal.Profile := clcUncalibratedPinholeParallax;
    RepPin := Cal.CalibrateLensFile;
    AssertTrue(RepPin.CgPlateEdgeParallaxPx > 15.0);
  finally
    FreeAndNil(Cal);
  end;
end;

procedure TTestToolCameraLensFileFiz.TestCalibrationStage3dSceneAndMarkdownReport;
var
  OwnerComp: TComponent;
  VP: TCastleViewport;
  Cal: TCameraLensFileFizCalibrator;
  Scene: TCastleScene;
  Md: String;
begin
  OwnerComp := TComponent.Create(nil);
  Cal := TCameraLensFileFizCalibrator.Create;
  try
    VP := TCastleViewport.Create(OwnerComp);
    VP.Name := 'MainViewport';

    Scene := Cal.SpawnCalibrationStageInDesign(VP, OwnerComp);
    AssertTrue(Scene <> nil);
    AssertTrue(Scene.VerticesCount >= 350);

    Md := TCameraLensFileFizCalibrator.BuildMarkdownReport(Cal.LastReport, Cal);
    AssertTrue(Pos('FNodalPointOffset', Md) > 0);
  finally
    FreeAndNil(Cal);
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolCameraLensFileFiz.TestStudioHub198And121stMcpCalibrateULensFileFizTool;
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
  AssertTrue(TStudioHubManager.FindStudioById('camera_calibration_ulensfile_fiz', Entry));
  AssertEquals(478, Entry.PhaseNumber);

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
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_calibrate_ulensfile_fiz","arguments":{"profile":"anamorphic_fiz"}}}');
    Parsed := GetJSON(CallResp);
    try
      ContentArr := TJSONObject(Parsed).Objects['result'].Arrays['content'];
      Inner := GetJSON(ContentArr.Objects[0].Strings['text']);
      try
        PayloadObj := TJSONObject(Inner);
        AssertTrue(PayloadObj.Booleans['ok']);
        AssertTrue(PayloadObj.Floats['meanReprojectionRmsePx'] < 0.35);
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
  RegisterTest(TTestToolCameraLensFileFiz);

end.

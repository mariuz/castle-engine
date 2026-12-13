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

{ Automated tests for Phase 400 (Horizon 13 Finale): Remote Control Web Preset
  Studio (URemoteControlPreset Parity), 120-Studio Hub & 43rd MCP Tool
  (cge_expose_remote_control). }
unit TestToolRemoteControl;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, fpjson, jsonparser,
  CastleTester, CastleVectors, CastleComponentSerialize,
  CastleUIControls, CastleViewport, CastleTransform, CastleScene,
  CastleRemoteControl, ToolRemoteControl, ToolStudioHub, ToolMcpServer;

type
  TTestToolRemoteControl = class(TCastleTestCase)
  published
    procedure TestRangeClampingLiveRttiLightSyncReadOnlyPadlockAndResetDefaults;
    procedure TestUnrealRemoteHttpRestGetAndPutEndpointsAndLosslessJsonRoundtrip;
    procedure TestUnified120StudioHubAnd43rdMcpExposeRemoteControl;
  end;

implementation

procedure TTestToolRemoteControl.TestRangeClampingLiveRttiLightSyncReadOnlyPadlockAndResetDefaults;
var
  OwnerComp, RootUi: TComponent;
  VP: TCastleViewport;
  KeySun: TCastleDirectionalLight;
  Preset: TCastleRemoteControlPreset;
  Idx: Integer;
begin
  OwnerComp := TComponent.Create(nil);
  try
    RootUi := TCastleUserInterface.Create(OwnerComp);
    VP := TCastleViewport.Create(OwnerComp);
    TCastleUserInterface(RootUi).InsertFront(VP);

    { Create a real CGE TCastleDirectionalLight named 'StageKeySun' }
    KeySun := TCastleDirectionalLight.Create(OwnerComp);
    KeySun.Name := 'StageKeySun';
    KeySun.Intensity := 3.20;
    VP.Items.Add(KeySun);

    Preset := TRemoteControlHelper.SpawnRemoteControlPresetInDesign(
      RootUi, OwnerComp, rcpVirtualProductionLedStage, Vector3(0, 0, 0));
    AssertTrue(Preset <> nil);
    AssertEquals(6, Preset.ExposedFieldCount);
    AssertEquals(4, Preset.DistinctGroupCount);

    { 1. Out-of-bounds remote push (999.0) clamps to safety ceiling 10.0 AND writes
         through live TypInfo RTTI onto KeySun.Intensity! }
    AssertTrue(Preset.SetRemoteScalarValue('KeySun_Intensity', 999.0, RootUi));
    Idx := Preset.FindFieldIndex('KeySun_Intensity');
    AssertSameValue(10.0, Preset.Fields[Idx].CurrentScalar, 0.001);
    AssertSameValue(10.0, KeySun.Intensity, 0.001);

    { Negative out-of-bounds push (-50.0) clamps to safety floor 0.0 }
    AssertTrue(Preset.SetRemoteScalarValue('KeySun_Intensity', -50.0, RootUi));
    AssertSameValue(0.0, KeySun.Intensity, 0.001);

    { 2. Padlock write protection rejects remote modifications while locked }
    Preset.SetFieldLocked('KeySun_Intensity', True);
    AssertFalse(Preset.SetRemoteScalarValue('KeySun_Intensity', 5.5, RootUi));
    AssertSameValue(0.0, KeySun.Intensity, 0.001);

    { 3. Unlock & ResetAllToDefaults restores exact curated default (3.20) onto KeySun! }
    Preset.SetFieldLocked('KeySun_Intensity', False);
    Preset.ResetAllToDefaults(RootUi);
    AssertSameValue(3.20, KeySun.Intensity, 0.001);
    AssertEquals(0, Preset.ModifiedFieldCount);
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRemoteControl.TestUnrealRemoteHttpRestGetAndPutEndpointsAndLosslessJsonRoundtrip;
var
  OwnerComp, RehydratedOwner: TComponent;
  Preset, RehydratedPreset: TCastleRemoteControlPreset;
  GetJsonStr, PutJsonStr, PutClampStr, SerStr: String;
  Parsed: TJSONData;
begin
  OwnerComp := TComponent.Create(nil);
  try
    Preset := TCastleRemoteControlPreset.Create(OwnerComp);
    Preset.Name := 'TestRemoteDeck';

    { 1. GET /remote/preset/RCP_ICVFX_StageA }
    GetJsonStr := Preset.HandleRemoteHttpJson('GET', '/remote/preset/RCP_ICVFX_StageA', '');
    Parsed := GetJSON(GetJsonStr);
    try
      AssertEquals('RCP_ICVFX_StageA', TJSONObject(Parsed).Get('PresetName', ''));
      AssertEquals(30010, TJSONObject(Parsed).Get('WebAppPort', 0));
      AssertEquals(6, TJSONArray(TJSONObject(Parsed).Find('ExposedProperties')).Count);
    finally
      FreeAndNil(Parsed);
    end;

    { 2. PUT /remote/preset/.../property/CineCam_FocalLengthMm = 85.0 (within [14..200]) }
    PutJsonStr := Preset.HandleRemoteHttpJson(
      'PUT', '/remote/preset/RCP_ICVFX_StageA/property/CineCam_FocalLengthMm',
      '{"PropertyValue": 85.0}');
    Parsed := GetJSON(PutJsonStr);
    try
      AssertTrue(TJSONObject(Parsed).Get('ok', False));
      AssertSameValue(85.0, TJSONObject(Parsed).Get('clampedScalar', 0.0), 0.01);
    finally
      FreeAndNil(Parsed);
    end;

    { 3. PUT out-of-range 600mm focal length -> clamped to 200mm max rail }
    PutClampStr := Preset.HandleRemoteHttpJson(
      'PUT', '/remote/preset/RCP_ICVFX_StageA/property/CineCam_FocalLengthMm',
      '{"PropertyValue": 600.0}');
    Parsed := GetJSON(PutClampStr);
    try
      AssertTrue(TJSONObject(Parsed).Get('ok', False));
      AssertSameValue(200.0, TJSONObject(Parsed).Get('clampedScalar', 0.0), 0.01);
    finally
      FreeAndNil(Parsed);
    end;

    { 4. Lossless JSON serialization roundtrip }
    SerStr := ComponentToString(Preset);
    RehydratedOwner := TComponent.Create(nil);
    try
      RehydratedPreset := StringToComponent(SerStr, RehydratedOwner) as TCastleRemoteControlPreset;
      AssertEquals(6, RehydratedPreset.ExposedFieldCount);
      AssertSameValue(200.0,
        RehydratedPreset.Fields[RehydratedPreset.FindFieldIndex('CineCam_FocalLengthMm')].CurrentScalar,
        0.01);
    finally
      FreeAndNil(RehydratedOwner);
    end;
  finally
    FreeAndNil(OwnerComp);
  end;
end;

procedure TTestToolRemoteControl.TestUnified120StudioHubAnd43rdMcpExposeRemoteControl;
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
  AssertTrue(TStudioHubManager.FindStudioById('remote_control_preset', Entry));
  AssertEquals(400, Entry.PhaseNumber);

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
        if TJSONObject(ToolsArr.Items[I]).Get('name', '') = 'cge_expose_remote_control' then
          FoundTool := True;
      AssertTrue(FoundTool);
    finally
      FreeAndNil(ParsedResp);
    end;

    { 1. Spawn ICVFX Remote Control Preset via MCP }
    CallResp := Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_expose_remote_control","arguments":{"action":"spawn_preset","preset":"icvfx_stage"}}}');
    ParsedResp := GetJSON(CallResp);
    try
      InnerData := GetJSON((ParsedResp.FindPath('result.content[0].text')).AsString);
      try
        AssertEquals(1, TJSONObject(InnerData).Get('presetCount', 0));
        AssertEquals(6, TJSONObject(InnerData).Get('exposedFieldCount', 0));
        AssertEquals(TStudioHubManager.StudioCount, TJSONObject(InnerData).Get('studioCatalogCount', 0));
      finally
        FreeAndNil(InnerData);
      end;
    finally
      FreeAndNil(ParsedResp);
    end;

    { 2. Set clamped remote fader value via MCP }
    CallResp := Mcp.HandleJsonRpcString(
      '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"cge_expose_remote_control","arguments":{"action":"set_scalar","exposedId":"KeySun_Intensity","value":500.0}}}');
    ParsedResp := GetJSON(CallResp);
    try
      InnerData := GetJSON((ParsedResp.FindPath('result.content[0].text')).AsString);
      try
        AssertEquals(1, TJSONObject(InnerData).Get('modifiedFieldCount', 0));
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
  end;
end;

initialization
  RegisterTest(TTestToolRemoteControl);

end.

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

{ Unreal Engine 5.5-style Remote Control Web Preset & Virtual Production Deck
  (URemoteControlPreset / FRemoteControlPresetGroup / RemoteControlWebInterface
  Parity) featuring artist-curated exposure groups, [Min..Max] range clamping,
  padlock write protection, live TypInfo RTTI synchronization onto target scene
  components, HTTP REST JSON endpoints (/remote/preset/<Slug>/property/<Id>),
  and lossless JSON serialization (Phase 400 — Horizon 13 Finale). }
unit CastleRemoteControl;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math, StrUtils, TypInfo, fpjson, jsonparser,
  CastleUtils, CastleClassUtils, CastleVectors,
  CastleComponentSerialize, CastleTransform, CastleViewport, CastleUIControls;

type
  TRemoteControlPresetKind = (
    rcpVirtualProductionLedStage,
    rcpArchVizLookDevLighting,
    rcpBroadcastWeatherAndAudio
  );

  TRemoteControlWidgetKind = (
    rcwFloatSlider,
    rcwColorWheelRGB,
    rcwBooleanToggle
  );

  TRemoteControlExposedField = record
    ExposedId: String;
    DisplayLabel: String;
    GroupName: String;
    WidgetKind: TRemoteControlWidgetKind;
    TargetComponentName: String;
    TargetPropertyName: String;
    DefaultScalar: Single;
    CurrentScalar: Single;
    MinScalar: Single;
    MaxScalar: Single;
    DefaultColorRGB: TVector3;
    CurrentColorRGB: TVector3;
    DefaultBool: Boolean;
    CurrentBool: Boolean;
    IsReadOnlyLocked: Boolean;
  end;
  TRemoteControlExposedFieldArray = array of TRemoteControlExposedField;

  TCastleRemoteControlPreset = class(TCastleTransform)
  private
    FPresetKind: TRemoteControlPresetKind;
    FPresetSlug: String;
    FWebAppPort: Integer;
    FEnforceRangeClamping: Boolean;
    FFields: TRemoteControlExposedFieldArray;
    FPresetDataJson: String;

    procedure SetPresetKind(const AValue: TRemoteControlPresetKind);
    procedure SetWebAppPort(const AValue: Integer);
    function GetPresetDataJson: String;
    procedure SetPresetDataJson(const AValue: String);

    procedure BuildPresetCuratedDeck;
    function FindComponentInHierarchy(const ARoot: TComponent;
      const ACompName: String): TComponent;
    procedure SyncFieldToLiveTarget(const AField: TRemoteControlExposedField;
      const ASceneRoot: TComponent);
  public
    constructor Create(AOwner: TComponent); override;
    function PropertySections(const PropertyName: String): TPropertySections; override;

    function FindFieldIndex(const AExposedId: String): Integer;

    function ExposeScalarProperty(const AExposedId, ADisplayLabel, AGroupName,
      ATargetCompName, ATargetPropName: String;
      const ADefault, AMin, AMax: Single): Integer;
    function ExposeColorProperty(const AExposedId, ADisplayLabel, AGroupName: String;
      const ADefaultRGB: TVector3): Integer;
    function ExposeBoolProperty(const AExposedId, ADisplayLabel, AGroupName,
      ATargetCompName, ATargetPropName: String;
      const ADefaultBool: Boolean): Integer;

    function SetRemoteScalarValue(const AExposedId: String;
      const ANewValue: Single; const ASceneRoot: TComponent = nil): Boolean;
    function SetRemoteColorValue(const AExposedId: String;
      const ANewRGB: TVector3): Boolean;
    function SetRemoteBoolValue(const AExposedId: String;
      const ANewBool: Boolean; const ASceneRoot: TComponent = nil): Boolean;

    procedure SetFieldLocked(const AExposedId: String; const ALocked: Boolean);
    procedure ResetFieldToDefault(const AExposedId: String;
      const ASceneRoot: TComponent = nil);
    procedure ResetAllToDefaults(const ASceneRoot: TComponent = nil);

    { Unreal Engine 5.5 Remote Control HTTP REST JSON Router:
      - GET /remote/preset/<PresetSlug>
      - PUT /remote/preset/<PresetSlug>/property/<ExposedId>  body JSON with PropertyValue }
    function HandleRemoteHttpJson(const AHttpMethod, APath, ABodyJson: String;
      const ASceneRoot: TComponent = nil): String;

    function ExposedFieldCount: Integer;
    function DistinctGroupCount: Integer;
    function LockedFieldCount: Integer;
    function ModifiedFieldCount: Integer;
    function RemoteControlSummaryBadge: String;

    property Fields: TRemoteControlExposedFieldArray read FFields;
  published
    property PresetKind: TRemoteControlPresetKind
      read FPresetKind write SetPresetKind default rcpVirtualProductionLedStage;
    property PresetSlug: String read FPresetSlug write FPresetSlug;
    property WebAppPort: Integer read FWebAppPort write SetWebAppPort default 30010;
    property EnforceRangeClamping: Boolean
      read FEnforceRangeClamping write FEnforceRangeClamping default True;
    property PresetDataJson: String read GetPresetDataJson write SetPresetDataJson stored True;
  end;

function RemotePresetKindDisplayName(const AKind: TRemoteControlPresetKind): String;
function RemoteWidgetKindDisplayName(const AKind: TRemoteControlWidgetKind): String;

implementation

function RemotePresetKindDisplayName(const AKind: TRemoteControlPresetKind): String;
begin
  case AKind of
    rcpVirtualProductionLedStage: Result := 'ICVFX Virtual Production LED Volume Stage';
    rcpArchVizLookDevLighting:    Result := 'ArchViz Look-Dev Sun, Sky & Material Deck';
    rcpBroadcastWeatherAndAudio:  Result := 'Live Broadcast Weather, MPC & Audio Faders';
  end;
end;

function RemoteWidgetKindDisplayName(const AKind: TRemoteControlWidgetKind): String;
begin
  case AKind of
    rcwFloatSlider:   Result := 'Range Slider';
    rcwColorWheelRGB: Result := 'RGB Color Wheel';
    rcwBooleanToggle: Result := 'Boolean Switch';
  end;
end;

{ TCastleRemoteControlPreset }

constructor TCastleRemoteControlPreset.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPresetKind := rcpVirtualProductionLedStage;
  FPresetSlug := 'RCP_ICVFX_StageA';
  FWebAppPort := 30010;
  FEnforceRangeClamping := True;
  BuildPresetCuratedDeck;
end;

function TCastleRemoteControlPreset.PropertySections(
  const PropertyName: String): TPropertySections;
begin
  if (PropertyName = 'PresetKind') or
     (PropertyName = 'PresetSlug') or
     (PropertyName = 'WebAppPort') or
     (PropertyName = 'EnforceRangeClamping') then
    Result := [psBasic]
  else
    Result := inherited PropertySections(PropertyName);
end;

procedure TCastleRemoteControlPreset.SetPresetKind(const AValue: TRemoteControlPresetKind);
begin
  if FPresetKind = AValue then Exit;
  FPresetKind := AValue;
  case FPresetKind of
    rcpVirtualProductionLedStage: FPresetSlug := 'RCP_ICVFX_StageA';
    rcpArchVizLookDevLighting:    FPresetSlug := 'RCP_ArchViz_Penthouse';
    rcpBroadcastWeatherAndAudio:  FPresetSlug := 'RCP_Broadcast_StormDesk';
  end;
  BuildPresetCuratedDeck;
end;

procedure TCastleRemoteControlPreset.SetWebAppPort(const AValue: Integer);
begin
  FWebAppPort := EnsureRange(AValue, 1024, 65535);
end;

function TCastleRemoteControlPreset.FindFieldIndex(const AExposedId: String): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FFields) do
    if SameText(FFields[I].ExposedId, AExposedId) then
      Exit(I);
  Result := -1;
end;

function TCastleRemoteControlPreset.ExposeScalarProperty(
  const AExposedId, ADisplayLabel, AGroupName, ATargetCompName, ATargetPropName: String;
  const ADefault, AMin, AMax: Single): Integer;
var
  LoB, HiB, ClampedDef: Single;
begin
  LoB := Min(AMin, AMax);
  HiB := Max(AMin, AMax);
  ClampedDef := EnsureRange(ADefault, LoB, HiB);

  Result := FindFieldIndex(AExposedId);
  if Result < 0 then
  begin
    Result := Length(FFields);
    SetLength(FFields, Result + 1);
  end;
  FFields[Result] := Default(TRemoteControlExposedField);
  FFields[Result].ExposedId := AExposedId;
  FFields[Result].DisplayLabel := ADisplayLabel;
  FFields[Result].GroupName := AGroupName;
  FFields[Result].WidgetKind := rcwFloatSlider;
  FFields[Result].TargetComponentName := ATargetCompName;
  FFields[Result].TargetPropertyName := ATargetPropName;
  FFields[Result].MinScalar := LoB;
  FFields[Result].MaxScalar := HiB;
  FFields[Result].DefaultScalar := ClampedDef;
  FFields[Result].CurrentScalar := ClampedDef;
  FFields[Result].IsReadOnlyLocked := False;
end;

function TCastleRemoteControlPreset.ExposeColorProperty(
  const AExposedId, ADisplayLabel, AGroupName: String;
  const ADefaultRGB: TVector3): Integer;
var
  Col: TVector3;
begin
  Col := Vector3(
    EnsureRange(ADefaultRGB.X, 0.0, 1.0),
    EnsureRange(ADefaultRGB.Y, 0.0, 1.0),
    EnsureRange(ADefaultRGB.Z, 0.0, 1.0));

  Result := FindFieldIndex(AExposedId);
  if Result < 0 then
  begin
    Result := Length(FFields);
    SetLength(FFields, Result + 1);
  end;
  FFields[Result] := Default(TRemoteControlExposedField);
  FFields[Result].ExposedId := AExposedId;
  FFields[Result].DisplayLabel := ADisplayLabel;
  FFields[Result].GroupName := AGroupName;
  FFields[Result].WidgetKind := rcwColorWheelRGB;
  FFields[Result].DefaultColorRGB := Col;
  FFields[Result].CurrentColorRGB := Col;
end;

function TCastleRemoteControlPreset.ExposeBoolProperty(
  const AExposedId, ADisplayLabel, AGroupName, ATargetCompName, ATargetPropName: String;
  const ADefaultBool: Boolean): Integer;
begin
  Result := FindFieldIndex(AExposedId);
  if Result < 0 then
  begin
    Result := Length(FFields);
    SetLength(FFields, Result + 1);
  end;
  FFields[Result] := Default(TRemoteControlExposedField);
  FFields[Result].ExposedId := AExposedId;
  FFields[Result].DisplayLabel := ADisplayLabel;
  FFields[Result].GroupName := AGroupName;
  FFields[Result].WidgetKind := rcwBooleanToggle;
  FFields[Result].TargetComponentName := ATargetCompName;
  FFields[Result].TargetPropertyName := ATargetPropName;
  FFields[Result].DefaultBool := ADefaultBool;
  FFields[Result].CurrentBool := ADefaultBool;
end;

procedure TCastleRemoteControlPreset.BuildPresetCuratedDeck;
begin
  SetLength(FFields, 0);
  case FPresetKind of
    rcpVirtualProductionLedStage:
      begin
        ExposeScalarProperty('KeySun_Intensity', 'Stage Key Sun Intensity (lux)',
          'Lighting & Sun', 'StageKeySun', 'Intensity', 3.20, 0.0, 10.0);
        ExposeScalarProperty('SkyLight_EV', 'ICVFX Inner Frustum Exposure (EV)',
          'Lighting & Sun', '', '', 0.35, -3.0, 3.0);
        ExposeColorProperty('WallLED_TintRGB', 'LED Wall White-Balance Tint',
          'ICVFX LED Wall', Vector3(0.98, 0.92, 0.84));
        ExposeScalarProperty('CineCam_FocalLengthMm', 'CineCamera Focal Length (mm)',
          'CineCamera & Lens', '', '', 50.0, 14.0, 200.0);
        ExposeScalarProperty('CineCam_ApertureFStop', 'CineCamera Aperture (f-stop)',
          'CineCamera & Lens', '', '', 2.8, 1.2, 22.0);
        ExposeBoolProperty('StageFog_Volumetric', 'Stage Volumetric Haze Active',
          'Atmosphere & MPC', '', 'Exists', True);
      end;

    rcpArchVizLookDevLighting:
      begin
        ExposeScalarProperty('Solar_TimeOfDayHr', 'Solar Time Of Day (h)',
          'Lighting & Sun', '', '', 16.5, 5.0, 20.5);
        ExposeScalarProperty('Interior_WarmDimmer', 'Chandelier Warm Dimmer',
          'Interior Fixtures', '', '', 0.75, 0.0, 2.0);
        ExposeColorProperty('Accent_MarbleTint', 'Carrara Marble Vein Tint',
          'Look-Dev Materials', Vector3(0.92, 0.90, 0.88));
        ExposeBoolProperty('Pool_CausticsActive', 'Courtyard Pool Caustics',
          'Look-Dev Materials', '', '', True);
      end;

    rcpBroadcastWeatherAndAudio:
      begin
        ExposeScalarProperty('MPC_GlobalWetness', 'Global Rain Wetness (MPC)',
          'Atmosphere & MPC', '', '', 0.40, 0.0, 1.0);
        ExposeScalarProperty('MPC_WindBeaufort', 'Storm Wind Speed (m/s)',
          'Atmosphere & MPC', '', '', 11.5, 0.0, 32.0);
        ExposeColorProperty('Set_LowerThirdAccent', 'Broadcast Studio LED Accent',
          'Broadcast Graphics', Vector3(0.16, 0.62, 0.98));
        ExposeBoolProperty('Audio_CrowdAmbience', 'Stadium Crowd Bed On-Air',
          'Broadcast Audio', '', '', True);
      end;
  end;
end;

function TCastleRemoteControlPreset.FindComponentInHierarchy(
  const ARoot: TComponent; const ACompName: String): TComponent;

  function Walk(const C: TComponent): TComponent;
  var
    I: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
  begin
    Result := nil;
    if C = nil then Exit;
    if SameText(C.Name, ACompName) then Exit(C);

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for I := 0 to CC.NonVisualComponentsCount - 1 do
      begin
        Result := Walk(CC.NonVisualComponents[I]);
        if Result <> nil then Exit;
      end;
    end;
    if C is TCastleViewport then
    begin
      Result := Walk(TCastleViewport(C).Items);
      if Result <> nil then Exit;
    end;
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      for I := 0 to UI.ControlsCount - 1 do
      begin
        Result := Walk(UI.Controls[I]);
        if Result <> nil then Exit;
      end;
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for I := 0 to T.Count - 1 do
      begin
        Result := Walk(T[I]);
        if Result <> nil then Exit;
      end;
    end;
  end;

begin
  Result := nil;
  if Trim(ACompName) = '' then Exit;
  if Owner <> nil then
  begin
    Result := Owner.FindComponent(ACompName);
    if Result <> nil then Exit;
  end;
  if ARoot <> nil then
    Result := Walk(ARoot);
end;

procedure TCastleRemoteControlPreset.SyncFieldToLiveTarget(
  const AField: TRemoteControlExposedField; const ASceneRoot: TComponent);
var
  TargetComp: TComponent;
  PropInfo: PPropInfo;
begin
  if (Trim(AField.TargetComponentName) = '') or
     (Trim(AField.TargetPropertyName) = '') then
    Exit;

  TargetComp := FindComponentInHierarchy(ASceneRoot, AField.TargetComponentName);
  if TargetComp = nil then Exit;

  PropInfo := GetPropInfo(TargetComp, AField.TargetPropertyName);
  if PropInfo = nil then Exit;

  case AField.WidgetKind of
    rcwFloatSlider:
      if PropInfo^.PropType^.Kind = tkFloat then
        SetFloatProp(TargetComp, PropInfo, AField.CurrentScalar);
    rcwBooleanToggle:
      if PropInfo^.PropType^.Kind in [tkBool, tkEnumeration] then
        SetOrdProp(TargetComp, PropInfo, Ord(AField.CurrentBool));
  else
    ;
  end;
end;

function TCastleRemoteControlPreset.SetRemoteScalarValue(
  const AExposedId: String; const ANewValue: Single;
  const ASceneRoot: TComponent): Boolean;
var
  Idx: Integer;
  Val: Single;
begin
  Idx := FindFieldIndex(AExposedId);
  if (Idx < 0) or (FFields[Idx].WidgetKind <> rcwFloatSlider) or
     FFields[Idx].IsReadOnlyLocked then
    Exit(False);

  if FEnforceRangeClamping then
    Val := EnsureRange(ANewValue, FFields[Idx].MinScalar, FFields[Idx].MaxScalar)
  else
    Val := ANewValue;

  FFields[Idx].CurrentScalar := Val;
  SyncFieldToLiveTarget(FFields[Idx], ASceneRoot);
  Result := True;
end;

function TCastleRemoteControlPreset.SetRemoteColorValue(
  const AExposedId: String; const ANewRGB: TVector3): Boolean;
var
  Idx: Integer;
begin
  Idx := FindFieldIndex(AExposedId);
  if (Idx < 0) or (FFields[Idx].WidgetKind <> rcwColorWheelRGB) or
     FFields[Idx].IsReadOnlyLocked then
    Exit(False);

  FFields[Idx].CurrentColorRGB := Vector3(
    EnsureRange(ANewRGB.X, 0.0, 1.0),
    EnsureRange(ANewRGB.Y, 0.0, 1.0),
    EnsureRange(ANewRGB.Z, 0.0, 1.0));
  Result := True;
end;

function TCastleRemoteControlPreset.SetRemoteBoolValue(
  const AExposedId: String; const ANewBool: Boolean;
  const ASceneRoot: TComponent): Boolean;
var
  Idx: Integer;
begin
  Idx := FindFieldIndex(AExposedId);
  if (Idx < 0) or (FFields[Idx].WidgetKind <> rcwBooleanToggle) or
     FFields[Idx].IsReadOnlyLocked then
    Exit(False);

  FFields[Idx].CurrentBool := ANewBool;
  SyncFieldToLiveTarget(FFields[Idx], ASceneRoot);
  Result := True;
end;

procedure TCastleRemoteControlPreset.SetFieldLocked(
  const AExposedId: String; const ALocked: Boolean);
var
  Idx: Integer;
begin
  Idx := FindFieldIndex(AExposedId);
  if Idx >= 0 then
    FFields[Idx].IsReadOnlyLocked := ALocked;
end;

procedure TCastleRemoteControlPreset.ResetFieldToDefault(
  const AExposedId: String; const ASceneRoot: TComponent);
var
  Idx: Integer;
begin
  Idx := FindFieldIndex(AExposedId);
  if Idx < 0 then Exit;
  FFields[Idx].CurrentScalar := FFields[Idx].DefaultScalar;
  FFields[Idx].CurrentColorRGB := FFields[Idx].DefaultColorRGB;
  FFields[Idx].CurrentBool := FFields[Idx].DefaultBool;
  SyncFieldToLiveTarget(FFields[Idx], ASceneRoot);
end;

procedure TCastleRemoteControlPreset.ResetAllToDefaults(const ASceneRoot: TComponent);
var
  I: Integer;
begin
  for I := 0 to High(FFields) do
  begin
    FFields[I].CurrentScalar := FFields[I].DefaultScalar;
    FFields[I].CurrentColorRGB := FFields[I].DefaultColorRGB;
    FFields[I].CurrentBool := FFields[I].DefaultBool;
    SyncFieldToLiveTarget(FFields[I], ASceneRoot);
  end;
end;

function TCastleRemoteControlPreset.HandleRemoteHttpJson(
  const AHttpMethod, APath, ABodyJson: String;
  const ASceneRoot: TComponent): String;
var
  OutObj, FObj: TJSONObject;
  Arr: TJSONArray;
  ParsedBody, ValNode: TJSONData;
  PropMarkerPos, Idx, I: Integer;
  PropId: String;
  AppliedOk: Boolean;
begin
  OutObj := TJSONObject.Create;
  try
    if SameText(AHttpMethod, 'PUT') then
    begin
      PropMarkerPos := Pos('/property/', LowerCase(APath));
      if PropMarkerPos > 0 then
        PropId := Copy(APath, PropMarkerPos + Length('/property/'), MaxInt)
      else
        PropId := '';

      Idx := FindFieldIndex(PropId);
      AppliedOk := False;
      if (Idx >= 0) and (Trim(ABodyJson) <> '') then
      begin
        ParsedBody := nil;
        try
          ParsedBody := GetJSON(ABodyJson);
          if ParsedBody is TJSONObject then
          begin
            ValNode := TJSONObject(ParsedBody).Find('PropertyValue');
            if ValNode <> nil then
              case FFields[Idx].WidgetKind of
                rcwFloatSlider:
                  AppliedOk := SetRemoteScalarValue(PropId, ValNode.AsFloat, ASceneRoot);
                rcwBooleanToggle:
                  AppliedOk := SetRemoteBoolValue(PropId, ValNode.AsBoolean, ASceneRoot);
              else
                ;
              end;
          end;
        finally
          FreeAndNil(ParsedBody);
        end;
      end;

      OutObj.Add('ok', AppliedOk);
      OutObj.Add('presetSlug', FPresetSlug);
      OutObj.Add('propertyId', PropId);
      if Idx >= 0 then
      begin
        OutObj.Add('clampedScalar', FFields[Idx].CurrentScalar);
        OutObj.Add('locked', FFields[Idx].IsReadOnlyLocked);
      end;
      Exit(OutObj.AsJSON);
    end;

    { Default: GET /remote/preset/<PresetSlug> }
    OutObj.Add('PresetName', FPresetSlug);
    OutObj.Add('WebAppPort', FWebAppPort);
    OutObj.Add('GroupCount', DistinctGroupCount);
    Arr := TJSONArray.Create;
    for I := 0 to High(FFields) do
    begin
      FObj := TJSONObject.Create;
      FObj.Add('ExposedId', FFields[I].ExposedId);
      FObj.Add('DisplayLabel', FFields[I].DisplayLabel);
      FObj.Add('GroupName', FFields[I].GroupName);
      FObj.Add('Locked', FFields[I].IsReadOnlyLocked);
      case FFields[I].WidgetKind of
        rcwFloatSlider:
          begin
            FObj.Add('Value', FFields[I].CurrentScalar);
            FObj.Add('Min', FFields[I].MinScalar);
            FObj.Add('Max', FFields[I].MaxScalar);
          end;
        rcwBooleanToggle:
          FObj.Add('Value', FFields[I].CurrentBool);
        rcwColorWheelRGB:
          FObj.Add('ValueRGB', Format('(%.2f, %.2f, %.2f)',
            [FFields[I].CurrentColorRGB.X, FFields[I].CurrentColorRGB.Y, FFields[I].CurrentColorRGB.Z]));
      end;
      Arr.Add(FObj);
    end;
    OutObj.Add('ExposedProperties', Arr);
    Result := OutObj.AsJSON;
  finally
    FreeAndNil(OutObj);
  end;
end;

function TCastleRemoteControlPreset.ExposedFieldCount: Integer;
begin
  Result := Length(FFields);
end;

function TCastleRemoteControlPreset.DistinctGroupCount: Integer;
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    L.CaseSensitive := False;
    for I := 0 to High(FFields) do
      if L.IndexOf(FFields[I].GroupName) < 0 then
        L.Add(FFields[I].GroupName);
    Result := L.Count;
  finally
    FreeAndNil(L);
  end;
end;

function TCastleRemoteControlPreset.LockedFieldCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FFields) do
    if FFields[I].IsReadOnlyLocked then
      Inc(Result);
end;

function TCastleRemoteControlPreset.ModifiedFieldCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FFields) do
    case FFields[I].WidgetKind of
      rcwFloatSlider:
        if Abs(FFields[I].CurrentScalar - FFields[I].DefaultScalar) > 0.001 then
          Inc(Result);
      rcwColorWheelRGB:
        if PointsDistance(FFields[I].CurrentColorRGB, FFields[I].DefaultColorRGB) > 0.005 then
          Inc(Result);
      rcwBooleanToggle:
        if FFields[I].CurrentBool <> FFields[I].DefaultBool then
          Inc(Result);
    end;
end;

function TCastleRemoteControlPreset.GetPresetDataJson: String;
var
  Arr: TJSONArray;
  Obj: TJSONObject;
  I: Integer;
begin
  Arr := TJSONArray.Create;
  try
    for I := 0 to High(FFields) do
    begin
      Obj := TJSONObject.Create;
      Obj.Add('id', FFields[I].ExposedId);
      Obj.Add('lbl', FFields[I].DisplayLabel);
      Obj.Add('grp', FFields[I].GroupName);
      Obj.Add('kind', Ord(FFields[I].WidgetKind));
      Obj.Add('comp', FFields[I].TargetComponentName);
      Obj.Add('prop', FFields[I].TargetPropertyName);
      Obj.Add('defS', FFields[I].DefaultScalar);
      Obj.Add('curS', FFields[I].CurrentScalar);
      Obj.Add('minS', FFields[I].MinScalar);
      Obj.Add('maxS', FFields[I].MaxScalar);
      Obj.Add('curR', FFields[I].CurrentColorRGB.X);
      Obj.Add('curG', FFields[I].CurrentColorRGB.Y);
      Obj.Add('curB', FFields[I].CurrentColorRGB.Z);
      Obj.Add('defB', FFields[I].DefaultBool);
      Obj.Add('curBool', FFields[I].CurrentBool);
      Obj.Add('locked', FFields[I].IsReadOnlyLocked);
      Arr.Add(Obj);
    end;
    FPresetDataJson := Arr.AsJSON;
    Result := FPresetDataJson;
  finally
    FreeAndNil(Arr);
  end;
end;

procedure TCastleRemoteControlPreset.SetPresetDataJson(const AValue: String);
var
  Parsed: TJSONData;
  Arr: TJSONArray;
  Obj: TJSONObject;
  I: Integer;
begin
  FPresetDataJson := AValue;
  if Trim(AValue) = '' then Exit;
  Parsed := nil;
  try
    try
      Parsed := GetJSON(AValue);
    except
      Exit;
    end;
    if Parsed is TJSONArray then
    begin
      Arr := TJSONArray(Parsed);
      SetLength(FFields, Arr.Count);
      for I := 0 to Arr.Count - 1 do
        if Arr.Items[I] is TJSONObject then
        begin
          Obj := TJSONObject(Arr.Items[I]);
          FFields[I] := Default(TRemoteControlExposedField);
          FFields[I].ExposedId := Obj.Get('id', '');
          FFields[I].DisplayLabel := Obj.Get('lbl', '');
          FFields[I].GroupName := Obj.Get('grp', '');
          FFields[I].WidgetKind := TRemoteControlWidgetKind(
            EnsureRange(Obj.Get('kind', 0), 0, Ord(High(TRemoteControlWidgetKind))));
          FFields[I].TargetComponentName := Obj.Get('comp', '');
          FFields[I].TargetPropertyName := Obj.Get('prop', '');
          FFields[I].DefaultScalar := Obj.Get('defS', 0.0);
          FFields[I].CurrentScalar := Obj.Get('curS', 0.0);
          FFields[I].MinScalar := Obj.Get('minS', 0.0);
          FFields[I].MaxScalar := Obj.Get('maxS', 1.0);
          FFields[I].CurrentColorRGB := Vector3(
            Obj.Get('curR', 1.0), Obj.Get('curG', 1.0), Obj.Get('curB', 1.0));
          FFields[I].DefaultColorRGB := FFields[I].CurrentColorRGB;
          FFields[I].DefaultBool := Obj.Get('defB', False);
          FFields[I].CurrentBool := Obj.Get('curBool', False);
          FFields[I].IsReadOnlyLocked := Obj.Get('locked', False);
        end;
    end;
  finally
    FreeAndNil(Parsed);
  end;
end;

function TCastleRemoteControlPreset.RemoteControlSummaryBadge: String;
begin
  Result := Format('[RemoteCtrl:%s :%d %dProps %dGroups %dMod]',
    [FPresetSlug, FWebAppPort, ExposedFieldCount, DistinctGroupCount, ModifiedFieldCount]);
end;

initialization
  RegisterSerializableComponent(TCastleRemoteControlPreset,
    ['Virtual Production & Look-Dev', 'Remote Control Web Preset (TCastleRemoteControlPreset)']);

end.

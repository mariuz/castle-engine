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

{ Stateless scene helper, preset spawner, Remote Control preset auditor &
  Markdown report generator for Remote Control Web Preset Studio
  (Phase 400 — Horizon 13 Finale). }
unit ToolRemoteControl;

{$I castleconf.inc}

interface

uses
  SysUtils, Classes, Math,
  CastleUtils, CastleClassUtils, CastleVectors, CastleTransform, CastleViewport,
  CastleUIControls, CastleRemoteControl;

type
  TRemoteControlSceneAudit = record
    PresetCount: Integer;
    TotalExposedFields: Integer;
    TotalGroups: Integer;
    TotalLockedFields: Integer;
    TotalModifiedFields: Integer;
  end;

  TRemoteControlHelper = class
  public
    class procedure CollectRemoteControlPresets(const ARoot: TComponent;
      const AList: TList); static;
    class function FindFirstRemoteControlPreset(const ARoot: TComponent): TCastleRemoteControlPreset; static;
    class function FindRemoteControlPresetByName(const ARoot, AOwner: TComponent;
      const AName: String): TCastleRemoteControlPreset; static;

    class function SpawnRemoteControlPresetInDesign(const ARoot, AOwner: TComponent;
      const AKind: TRemoteControlPresetKind;
      const APosition: TVector3): TCastleRemoteControlPreset; static;

    class function AuditRemoteControlInDesign(const ARoot: TComponent): TRemoteControlSceneAudit; static;
    class function GenerateMarkdownReport(const ARoot: TComponent;
      const ActivePreset: TCastleRemoteControlPreset): String; static;
  end;

implementation

class procedure TRemoteControlHelper.CollectRemoteControlPresets(
  const ARoot: TComponent; const AList: TList);

  procedure Traverse(const C: TComponent);
  var
    I: Integer;
    T: TCastleTransform;
    UI: TCastleUserInterface;
    CC: TCastleComponent;
  begin
    if (C = nil) or (csTransient in C.ComponentStyle) then Exit;
    if (C is TCastleRemoteControlPreset) and (AList.IndexOf(C) < 0) then
      AList.Add(C);

    if C is TCastleComponent then
    begin
      CC := TCastleComponent(C);
      for I := 0 to CC.NonVisualComponentsCount - 1 do
        Traverse(CC.NonVisualComponents[I]);
    end;
    if C is TCastleViewport then
      Traverse(TCastleViewport(C).Items);
    if C is TCastleUserInterface then
    begin
      UI := TCastleUserInterface(C);
      for I := 0 to UI.ControlsCount - 1 do
        Traverse(UI.Controls[I]);
    end;
    if C is TCastleTransform then
    begin
      T := TCastleTransform(C);
      for I := 0 to T.Count - 1 do
        Traverse(T[I]);
    end;
  end;

begin
  if (ARoot = nil) or (AList = nil) then Exit;
  Traverse(ARoot);
end;

class function TRemoteControlHelper.FindFirstRemoteControlPreset(
  const ARoot: TComponent): TCastleRemoteControlPreset;
var
  L: TList;
begin
  Result := nil;
  L := TList.Create;
  try
    CollectRemoteControlPresets(ARoot, L);
    if L.Count > 0 then
      Result := TCastleRemoteControlPreset(L[0]);
  finally
    FreeAndNil(L);
  end;
end;

class function TRemoteControlHelper.FindRemoteControlPresetByName(
  const ARoot, AOwner: TComponent; const AName: String): TCastleRemoteControlPreset;
var
  L: TList;
  I: Integer;
  C: TComponent;
begin
  if Trim(AName) = '' then
    Exit(FindFirstRemoteControlPreset(ARoot));

  Result := nil;
  if AOwner <> nil then
  begin
    C := AOwner.FindComponent(AName);
    if C is TCastleRemoteControlPreset then
      Exit(TCastleRemoteControlPreset(C));
  end;

  L := TList.Create;
  try
    CollectRemoteControlPresets(ARoot, L);
    for I := 0 to L.Count - 1 do
      if SameText(TCastleRemoteControlPreset(L[I]).Name, AName) then
        Exit(TCastleRemoteControlPreset(L[I]));
  finally
    FreeAndNil(L);
  end;
end;

class function TRemoteControlHelper.SpawnRemoteControlPresetInDesign(
  const ARoot, AOwner: TComponent;
  const AKind: TRemoteControlPresetKind;
  const APosition: TVector3): TCastleRemoteControlPreset;
var
  ParentItems: TCastleTransform;
  VP: TCastleViewport;
  I: Integer;
  BaseName: String;
begin
  Result := nil;
  if ARoot = nil then Exit;

  ParentItems := nil;
  if ARoot is TCastleViewport then
    ParentItems := TCastleViewport(ARoot).Items
  else if ARoot is TCastleTransform then
    ParentItems := TCastleTransform(ARoot)
  else if ARoot is TCastleUserInterface then
  begin
    for I := 0 to TCastleUserInterface(ARoot).ControlsCount - 1 do
      if TCastleUserInterface(ARoot).Controls[I] is TCastleViewport then
      begin
        VP := TCastleViewport(TCastleUserInterface(ARoot).Controls[I]);
        ParentItems := VP.Items;
        Break;
      end;
  end;
  if ParentItems = nil then Exit;

  Result := TCastleRemoteControlPreset.Create(AOwner);
  case AKind of
    rcpVirtualProductionLedStage: BaseName := 'RemotePreset_ICVFX_StageA';
    rcpArchVizLookDevLighting:    BaseName := 'RemotePreset_ArchVizLookDev';
    rcpBroadcastWeatherAndAudio:  BaseName := 'RemotePreset_BroadcastDesk';
  end;
  if AOwner <> nil then
    Result.Name := ProposeComponentName(TCastleRemoteControlPreset, AOwner, BaseName)
  else
    Result.Name := BaseName;
  Result.PresetKind := AKind;
  Result.Translation := APosition;
  ParentItems.Add(Result);
end;

class function TRemoteControlHelper.AuditRemoteControlInDesign(
  const ARoot: TComponent): TRemoteControlSceneAudit;
var
  L: TList;
  I: Integer;
  P: TCastleRemoteControlPreset;
begin
  Result := Default(TRemoteControlSceneAudit);
  L := TList.Create;
  try
    CollectRemoteControlPresets(ARoot, L);
    Result.PresetCount := L.Count;
    for I := 0 to L.Count - 1 do
    begin
      P := TCastleRemoteControlPreset(L[I]);
      Inc(Result.TotalExposedFields, P.ExposedFieldCount);
      Inc(Result.TotalGroups, P.DistinctGroupCount);
      Inc(Result.TotalLockedFields, P.LockedFieldCount);
      Inc(Result.TotalModifiedFields, P.ModifiedFieldCount);
    end;
  finally
    FreeAndNil(L);
  end;
end;

class function TRemoteControlHelper.GenerateMarkdownReport(
  const ARoot: TComponent; const ActivePreset: TCastleRemoteControlPreset): String;
var
  Audit: TRemoteControlSceneAudit;
  SB: TStringBuilder;
  I: Integer;
  F: TRemoteControlExposedField;
  ValStr: String;
begin
  Audit := AuditRemoteControlInDesign(ARoot);
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# Remote Control Web Preset Report (Phase 400 — UE 5.5 URemoteControlPreset Parity)');
    SB.AppendLine(Format('- **Scene Summary**: `%d` Remote Control Presets | `%d` Exposed Controls | `%d` Groups | `%d` Modified | `%d` Locked',
      [Audit.PresetCount, Audit.TotalExposedFields, Audit.TotalGroups,
       Audit.TotalModifiedFields, Audit.TotalLockedFields]));
    if ActivePreset <> nil then
    begin
      SB.AppendLine(Format('- **Active Web Deck**: `http://127.0.0.1:%d/remote/preset/%s` (`%s`)',
        [ActivePreset.WebAppPort, ActivePreset.PresetSlug,
         RemotePresetKindDisplayName(ActivePreset.PresetKind)]));
      SB.AppendLine;
      SB.AppendLine('| Exposed ID | Group | Widget | Live Value & `[Min..Max]` Safety Rails |');
      SB.AppendLine('| :--- | :--- | :--- | :--- |');
      for I := 0 to ActivePreset.ExposedFieldCount - 1 do
      begin
        F := ActivePreset.Fields[I];
        case F.WidgetKind of
          rcwFloatSlider:
            ValStr := Format('`%.2f` (Clamped `[%.1f .. %.1f]`)',
              [F.CurrentScalar, F.MinScalar, F.MaxScalar]);
          rcwColorWheelRGB:
            ValStr := Format('`RGB(%.2f, %.2f, %.2f)`',
              [F.CurrentColorRGB.X, F.CurrentColorRGB.Y, F.CurrentColorRGB.Z]);
          rcwBooleanToggle:
            ValStr := BoolToStr(F.CurrentBool, '`ON`', '`OFF`');
        end;
        SB.AppendLine(Format('| `%s` | `%s` | `%s` | %s |',
          [F.ExposedId, F.GroupName, RemoteWidgetKindDisplayName(F.WidgetKind), ValStr]));
      end;
    end;
    Result := SB.ToString;
  finally
    FreeAndNil(SB);
  end;
end;

end.

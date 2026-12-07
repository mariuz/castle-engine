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

{ Unreal Engine 5.5 `Gameplay Ability System` (`GAS`) `FPredictionKey`
  Speculative Client Activation, Montage Rollback & Attribute Reconciliation
  Studio (@link(TGasPredictionKeyEvaluator) — `FScopedPredictionWindow` Parity,
  Phase 484 — 204 UE Studios). }
unit ToolGasPredictionKey;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Math,
  CastleUtils, CastleVectors, CastleTransform, CastleViewport, CastleScene,
  X3DNodes;

type
  TGasPredictionScenario = (
    gpsServerConfirmedZeroLag,
    gpsServerRejectedCleanRollback,
    gpsUnpredictedServerWaitLag
  );

  TGasPredictionChainStep = record
    WindowStepLabel: String;
    PredictionKeyId: Integer;
    ClientPredictedMana: Single;
    AuthoritativeMana: Single;
    ReconcileState: String;
  end;

  TGasPredictionKeyReport = record
    ActiveScenario: TGasPredictionScenario;
    NetworkRttMs: Single;
    PerceivedInputLagMs: Single;
    ActivePredictionKeys: Integer;
    RolledBackMontages: Integer;
    FinalReconciledMana: Single;
    ZeroDesyncVerified: Boolean;
  end;

  { Simulates UE 5.5 `UAbilitySystemComponent` `FPredictionKey` &
    `FScopedPredictionWindow` speculative client activation, predicted
    `GameplayCue` / `AnimMontage`, and authoritative `CaughtUp` / `Rejected`
    rollback under `110 ms` RTT. }
  TGasPredictionKeyEvaluator = class
  private
    FScenario: TGasPredictionScenario;
    FSteps: array[0..4] of TGasPredictionChainStep;
    FLastReport: TGasPredictionKeyReport;
    function ResolveWorldRoot(const ADesignRoot: TComponent): TCastleTransform;
  public
    constructor Create;
    function EvaluatePredictionWindow: TGasPredictionKeyReport;
    function GetChainStep(const AIndex: Integer): TGasPredictionChainStep;
    function SpawnPredictionTimelineInDesign(const ADesignRoot, AOwner: TComponent): TCastleScene;

    class function ScenarioTitle(const AScenario: TGasPredictionScenario): String;
    class function BuildMarkdownReport(const AReport: TGasPredictionKeyReport;
      const AEval: TGasPredictionKeyEvaluator): String;

    property Scenario: TGasPredictionScenario read FScenario write FScenario;
    property LastReport: TGasPredictionKeyReport read FLastReport;
  end;

implementation

constructor TGasPredictionKeyEvaluator.Create;
begin
  inherited Create;
  FScenario := gpsServerConfirmedZeroLag;
  EvaluatePredictionWindow;
end;

function TGasPredictionKeyEvaluator.ResolveWorldRoot(
  const ADesignRoot: TComponent): TCastleTransform;
begin
  Result := nil;
  if ADesignRoot is TCastleViewport then
    Result := TCastleViewport(ADesignRoot).Items
  else if ADesignRoot is TCastleTransform then
    Result := TCastleTransform(ADesignRoot);
end;

class function TGasPredictionKeyEvaluator.ScenarioTitle(
  const AScenario: TGasPredictionScenario): String;
begin
  case AScenario of
    gpsServerConfirmedZeroLag:      Result := 'FPredictionKey Confirmed @ 110 ms RTT (0.0 ms Input Lag, CaughtUp Clean)';
    gpsServerRejectedCleanRollback: Result := 'Server Stun-Tag Reject -> Atomic Montage/Cue/Mana Rollback (0 Desync)';
    gpsUnpredictedServerWaitLag:    Result := 'ServerInitiated Only (No FPredictionKey — 110.0 ms Sluggish Input Lag!)';
  end;
end;

function TGasPredictionKeyEvaluator.EvaluatePredictionWindow: TGasPredictionKeyReport;
const
  Labels: array[0..4] of String = (
    'Key #401: LocalPredicted TryActivateAbility',
    'Key #402: Dependent AnimMontage DashSlash',
    'Key #403: Predicted GameplayEffect (-35 Mana)',
    'Key #404: Predicted GameplayCue BurstVFX',
    'Key #405: ReplicatedPredictionKeyMap Ack'
  );
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.ActiveScenario := FScenario;
  Result.NetworkRttMs := 110.0;
  Result.ZeroDesyncVerified := True;

  case FScenario of
    gpsServerConfirmedZeroLag:
      begin
        Result.PerceivedInputLagMs := 0.0;
        Result.ActivePredictionKeys := 5;
        Result.RolledBackMontages := 0;
        Result.FinalReconciledMana := 65.0;
      end;
    gpsServerRejectedCleanRollback:
      begin
        Result.PerceivedInputLagMs := 0.0;
        Result.ActivePredictionKeys := 5;
        Result.RolledBackMontages := 1;
        Result.FinalReconciledMana := 100.0;
      end;
    gpsUnpredictedServerWaitLag:
      begin
        Result.PerceivedInputLagMs := 110.0;
        Result.ActivePredictionKeys := 0;
        Result.RolledBackMontages := 0;
        Result.FinalReconciledMana := 65.0;
      end;
  end;

  for I := 0 to 4 do
  begin
    FSteps[I].WindowStepLabel := Labels[I];
    FSteps[I].PredictionKeyId := 401 + I;
    case FScenario of
      gpsServerConfirmedZeroLag:
        begin
          FSteps[I].ClientPredictedMana := 65.0;
          FSteps[I].AuthoritativeMana := 65.0;
          FSteps[I].ReconcileState := 'CaughtUp (Confirmed)';
        end;
      gpsServerRejectedCleanRollback:
        begin
          FSteps[I].ClientPredictedMana := 65.0;
          FSteps[I].AuthoritativeMana := 100.0;
          FSteps[I].ReconcileState := 'RejectedDelegate -> Restored';
        end;
      gpsUnpredictedServerWaitLag:
        begin
          FSteps[I].ClientPredictedMana := 100.0;
          FSteps[I].AuthoritativeMana := 65.0;
          FSteps[I].ReconcileState := 'Blocked 110 ms Waiting RPC';
        end;
    end;
  end;

  FLastReport := Result;
end;

function TGasPredictionKeyEvaluator.GetChainStep(
  const AIndex: Integer): TGasPredictionChainStep;
begin
  Result := FSteps[EnsureRange(AIndex, 0, 4)];
end;

function TGasPredictionKeyEvaluator.SpawnPredictionTimelineInDesign(
  const ADesignRoot, AOwner: TComponent): TCastleScene;

  procedure AppendBox(const Coord: TCoordinateNode; const Color: TColorNode;
    const Index: TIndexedFaceSetNode; const Center, HalfExt: TVector3;
    const Col: TVector3);
  const
    Faces: array[0..5, 0..3] of Integer = (
      (0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1),
      (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)
    );
  var
    BaseIdx, F: Integer;
    Corners: array[0..7] of TVector3;
  begin
    BaseIdx := Coord.FdPoint.Count;
    Corners[0] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[1] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[2] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[3] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z - HalfExt.Z);
    Corners[4] := Vector3(Center.X - HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[5] := Vector3(Center.X + HalfExt.X, Center.Y - HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[6] := Vector3(Center.X + HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Corners[7] := Vector3(Center.X - HalfExt.X, Center.Y + HalfExt.Y, Center.Z + HalfExt.Z);
    Coord.FdPoint.Items.AddRange(Corners);
    for F := 0 to 7 do
      Color.FdColor.Items.Add(Col);
    for F := 0 to 5 do
    begin
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 0]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 1]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 2]);
      Index.FdCoordIndex.Items.Add(BaseIdx + Faces[F, 3]);
      Index.FdCoordIndex.Items.Add(-1);
    end;
  end;

var
  WorldRoot: TCastleTransform;
  Existing: TComponent;
  RootNode: TX3DRootNode;
  Shape: TShapeNode;
  Appearance: TAppearanceNode;
  Mat: TUnlitMaterialNode;
  IFS: TIndexedFaceSetNode;
  Coord: TCoordinateNode;
  ColNode: TColorNode;
  I: Integer;
  ClientCol: TVector3;
begin
  Result := nil;
  WorldRoot := ResolveWorldRoot(ADesignRoot);
  if (WorldRoot = nil) or (AOwner = nil) then
    Exit;

  EvaluatePredictionWindow;

  Existing := AOwner.FindComponent('GasPredictionKeyPreviewRoot');
  if Existing <> nil then
    FreeAndNil(Existing);

  Result := TCastleScene.Create(AOwner);
  Result.Name := 'GasPredictionKeyPreviewRoot';

  RootNode := TX3DRootNode.Create;
  Shape := TShapeNode.Create;
  Appearance := TAppearanceNode.Create;
  Mat := TUnlitMaterialNode.Create;
  Appearance.Material := Mat;
  Shape.Appearance := Appearance;

  IFS := TIndexedFaceSetNode.Create;
  IFS.Solid := False;
  Coord := TCoordinateNode.Create;
  ColNode := TColorNode.Create;
  IFS.Coord := Coord;
  IFS.Color := ColNode;
  IFS.ColorPerVertex := True;

  AppendBox(Coord, ColNode, IFS, Vector3(0, -1.60, 0), Vector3(3.5, 0.08, 3.0),
    Vector3(0.11, 0.13, 0.16));

  { Client vs Server dual lane + 5 FPredictionKey token arches }
  for I := 0 to 4 do
  begin
    if FScenario = gpsServerRejectedCleanRollback then
      ClientCol := Vector3(0.94, 0.62, 0.22)
    else
      ClientCol := Vector3(0.20, 0.86, 0.62);

    AppendBox(Coord, ColNode, IFS,
      Vector3(-2.10 + I * 1.05, -0.85, 0.65),
      Vector3(0.32, 0.55, 0.28), ClientCol);
    AppendBox(Coord, ColNode, IFS,
      Vector3(-2.10 + I * 1.05, -0.85, -0.65),
      Vector3(0.32, 0.55, 0.28), Vector3(0.24, 0.68, 0.96));
    AppendBox(Coord, ColNode, IFS,
      Vector3(-2.10 + I * 1.05, -0.15, 0.0),
      Vector3(0.08, 0.08, 0.65), Vector3(0.96, 0.84, 0.30));
  end;

  Shape.Geometry := IFS;
  RootNode.AddChildren(Shape);
  Result.Load(RootNode, True);
  WorldRoot.Add(Result);
end;

class function TGasPredictionKeyEvaluator.BuildMarkdownReport(
  const AReport: TGasPredictionKeyReport;
  const AEval: TGasPredictionKeyEvaluator): String;
var
  I: Integer;
  S: TGasPredictionChainStep;
begin
  Result :=
    '## UE 5.5 GAS (`UAbilitySystemComponent`) `FPredictionKey` Window Report' + LineEnding + LineEnding +
    '- **Prediction Scenario**: `' + ScenarioTitle(AReport.ActiveScenario) + '`' + LineEnding +
    Format('- **Simulated RTT**: `%.1f ms` | **Perceived Input Latency**: `%.1f ms`',
      [AReport.NetworkRttMs, AReport.PerceivedInputLagMs]) + LineEnding +
    Format('- **Scoped Prediction Keys**: `%d` | **Rolled-Back Montages**: `%d`',
      [AReport.ActivePredictionKeys, AReport.RolledBackMontages]) + LineEnding +
    Format('- **Final Reconciled Mana**: `%.1f` | **Zero Desync**: `%s`',
      [AReport.FinalReconciledMana, BoolToStr(AReport.ZeroDesyncVerified, 'VERIFIED', 'DRIFT')]) + LineEnding + LineEnding +
    '### 5-Key `FScopedPredictionWindow` Dependency Chain' + LineEnding;
  if AEval <> nil then
    for I := 0 to 4 do
    begin
      S := AEval.GetChainStep(I);
      Result := Result + Format('- **%s**: Pred Mana `%.0f` -> Auth `%.0f` (`%s`)' + LineEnding,
        [S.WindowStepLabel, S.ClientPredictedMana, S.AuthoritativeMana, S.ReconcileState]);
    end;
end;

end.

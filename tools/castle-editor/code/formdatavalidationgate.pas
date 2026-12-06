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

{ Unreal Engine 5.5 `Data Validation` (`UEditorValidatorBase`) Asset Rule
  Auditor & Pre-Submit Changelist Gate Studio
  (@link(TDataValidationGateForm) — Phase 446). }
unit FormDataValidationGate;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Controls, Forms, StdCtrls, ExtCtrls, Graphics, Clipbrd,
  CastleControl, CastleViewport, CastleScene, CastleVectors,
  ToolSubEditorViewport, FormSubEditorViewport, ToolDataValidationGate;

type
  TDataValidationGateModifiedCallback = procedure(const UndoComment: String) of object;

  TDataValidationGateForm = class(TForm)
  private
    FDesignRoot: TComponent;
    FDesignOwner: TComponent;
    FOnModified: TDataValidationGateModifiedCallback;

    FViewportHost: TSubEditor3DViewportHostPanel;
    FGate: TDataValidationChangelistGate;
    FLastReport: TDataValidationReport;

    FLblSummary: TLabel;
    FPaintGate: TPaintBox;
    FMemoReport: TMemo;

    procedure BuildUi;
    procedure RebuildGateScene;
    procedure RefreshView;
    procedure NotifyModified(const AReason: String);
    procedure PaintChangelistCards(Sender: TObject);

    procedure BtnStrictAuditClick(Sender: TObject);
    procedure BtnNamingOnlyClick(Sender: TObject);
    procedure BtnAutoFixAllClick(Sender: TObject);
    procedure BtnCopyReportClick(Sender: TObject);
  public
    constructor CreateStudio(AOwner: TComponent;
      const ADesignRoot, ADesignOwner: TComponent;
      const AOnModified: TDataValidationGateModifiedCallback = nil);
    destructor Destroy; override;
  end;

implementation

constructor TDataValidationGateForm.CreateStudio(AOwner: TComponent;
  const ADesignRoot, ADesignOwner: TComponent;
  const AOnModified: TDataValidationGateModifiedCallback);
begin
  inherited CreateNew(AOwner, 0);
  FDesignRoot := ADesignRoot;
  FDesignOwner := ADesignOwner;
  FOnModified := AOnModified;
  FGate := TDataValidationChangelistGate.Create;

  Caption := 'UE 5.5 Data Validation (UEditorValidatorBase) & Changelist Gate Studio (Phase 446)';
  Width := 1390;
  Height := 810;
  Position := poScreenCenter;
  Color := RGBToColor(20, 20, 22);
  Font.Color := RGBToColor(230, 230, 230);

  BuildUi;
  RebuildGateScene;
  RefreshView;
end;

destructor TDataValidationGateForm.Destroy;
begin
  FreeAndNil(FGate);
  inherited Destroy;
end;

procedure TDataValidationGateForm.NotifyModified(const AReason: String);
begin
  if Assigned(FOnModified) then
    FOnModified(AReason);
end;

procedure TDataValidationGateForm.BuildUi;
var
  PnlToolbar, PnlHeader, PnlBody, PnlCenter: TPanel;
  LblTitle: TLabel;
  BtnClose: TButton;

  procedure AddBtn(const ACaption: String; const AHandler: TNotifyEvent);
  var
    B: TButton;
  begin
    B := TButton.Create(Self);
    B.Parent := PnlToolbar;
    B.Left := 10000 + PnlToolbar.ControlCount * 195;
    B.Align := alLeft;
    B.AutoSize := True;
    B.BorderSpacing.Around := 4;
    B.Caption := ACaption;
    B.OnClick := AHandler;
  end;

begin
  PnlToolbar := TPanel.Create(Self);
  PnlToolbar.Parent := Self;
  PnlToolbar.Align := alTop;
  PnlToolbar.Height := 40;
  PnlToolbar.BevelOuter := bvNone;
  PnlToolbar.Color := RGBToColor(32, 32, 34);

  AddBtn('Strict Pre-Submit Gate', @BtnStrictAuditClick);
  AddBtn('Naming Prefix Pass', @BtnNamingOnlyClick);
  AddBtn('1-Click Auto-Fix Changelist', @BtnAutoFixAllClick);
  AddBtn('Copy Validation Report', @BtnCopyReportClick);

  BtnClose := TButton.Create(Self);
  BtnClose.Parent := PnlToolbar;
  BtnClose.Align := alRight;
  BtnClose.AutoSize := True;
  BtnClose.BorderSpacing.Around := 4;
  BtnClose.Caption := 'Close';
  BtnClose.ModalResult := mrClose;

  PnlHeader := TPanel.Create(Self);
  PnlHeader.Parent := Self;
  PnlHeader.Align := alTop;
  PnlHeader.Height := 50;
  PnlHeader.BevelOuter := bvNone;
  PnlHeader.Color := RGBToColor(20, 20, 22);

  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := PnlHeader;
  LblTitle.Align := alTop;
  LblTitle.ShowAccelChar := False;
  LblTitle.BorderSpacing.Around := 4;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Color := RGBToColor(242, 245, 250);
  LblTitle.Caption :=
    'UE 5.5 Data Validation Subsystem (UEditorValidatorBase) — Asset Naming, Power-of-Two Mips + Changelist Gate';

  FLblSummary := TLabel.Create(Self);
  FLblSummary.Parent := PnlHeader;
  FLblSummary.Align := alClient;
  FLblSummary.ShowAccelChar := False;
  FLblSummary.BorderSpacing.Left := 6;
  FLblSummary.Font.Color := RGBToColor(96, 222, 152);
  FLblSummary.Caption := 'Ready.';

  PnlBody := TPanel.Create(Self);
  PnlBody.Parent := Self;
  PnlBody.Align := alClient;
  PnlBody.BevelOuter := bvNone;
  PnlBody.Color := RGBToColor(16, 16, 18);

  FViewportHost := TSubEditor3DViewportHostPanel.CreateHost(Self, nil);
  FViewportHost.Parent := PnlBody;
  FViewportHost.Left := 0;
  FViewportHost.Align := alLeft;
  FViewportHost.Width := 485;
  FViewportHost.Rig.SetViewMode(sevmLitPbr);
  if FViewportHost.Rig.PreviewAssetScene <> nil then
    FViewportHost.Rig.PreviewAssetScene.Exists := False;

  PnlCenter := TPanel.Create(Self);
  PnlCenter.Parent := PnlBody;
  PnlCenter.Left := 540;
  PnlCenter.Align := alLeft;
  PnlCenter.Width := 495;
  PnlCenter.BevelOuter := bvNone;
  PnlCenter.Color := RGBToColor(18, 20, 24);

  FPaintGate := TPaintBox.Create(Self);
  FPaintGate.Parent := PnlCenter;
  FPaintGate.Align := alClient;
  FPaintGate.OnPaint := @PaintChangelistCards;

  FMemoReport := TMemo.Create(Self);
  FMemoReport.Parent := PnlBody;
  FMemoReport.Align := alClient;
  FMemoReport.ReadOnly := True;
  FMemoReport.ScrollBars := ssAutoBoth;
  FMemoReport.Font.Name := 'Monospace';
  FMemoReport.Font.Size := 9;
  FMemoReport.Color := RGBToColor(16, 16, 18);
  FMemoReport.Font.Color := RGBToColor(218, 224, 234);
end;

procedure TDataValidationGateForm.RebuildGateScene;
begin
  FLastReport := FGate.ValidateChangelistAssets;

  if (FViewportHost <> nil) and (FViewportHost.Viewport <> nil) then
  begin
    FGate.SpawnValidationPillarsInDesign(FViewportHost.Viewport, Self);
    FViewportHost.Viewport.Camera.SetView(
      Vector3(0.0, 2.35, 5.10),
      Vector3(0.0, -0.30, -0.95).Normalize,
      Vector3(0.0, 1.0, 0.0));
  end;

  if (FDesignRoot <> nil) and (FDesignOwner <> nil) then
  begin
    FGate.SpawnValidationPillarsInDesign(FDesignRoot, FDesignOwner);
    NotifyModified('Validate Changelist Assets');
  end;
end;

procedure TDataValidationGateForm.RefreshView;
begin
  FLblSummary.Caption := Format(
    'CL #%d: %s | Valid: %d | Warn: %d | Errors: %d | Auto-Fixed: %d',
    [FLastReport.ChangelistId,
     BoolToStr(FLastReport.ChangelistCanSubmit, 'SUBMIT READY', 'BLOCKED BY ERRORS'),
     FLastReport.ValidAssetCount,
     FLastReport.WarningAssetCount,
     FLastReport.InvalidErrorCount,
     FLastReport.AutoFixedAssetCount]);

  FMemoReport.Lines.Text :=
    TDataValidationChangelistGate.BuildMarkdownReport(FLastReport, FGate);
  FPaintGate.Invalidate;
  if (FViewportHost <> nil) and (FViewportHost.CastleControl <> nil) then
    FViewportHost.CastleControl.Invalidate;
end;

procedure TDataValidationGateForm.PaintChangelistCards(Sender: TObject);
var
  C: TCanvas;
  W, H, I, YCursor: Integer;
  A: TChangelistAssetCheck;
begin
  C := FPaintGate.Canvas;
  W := FPaintGate.Width;
  H := FPaintGate.Height;
  C.Brush.Color := RGBToColor(18, 20, 24);
  C.FillRect(0, 0, W, H);

  YCursor := 12;
  C.Brush.Style := bsClear;
  C.Font.Size := 9;
  C.Font.Style := [fsBold];
  C.Font.Color := RGBToColor(238, 242, 250);
  C.TextOut(18, YCursor, 'MessageLog -> AssetCheck: Changelist #48210 Validation:');
  Inc(YCursor, 26);

  for I := 0 to 7 do
  begin
    A := FGate.GetAssetCheck(I);
    C.Brush.Style := bsSolid;
    case A.ResultState of
      dvrsValidPassed:
        begin
          C.Brush.Color := RGBToColor(22, 42, 32);
          C.Pen.Color := RGBToColor(62, 212, 134);
        end;
      dvrsWarningSoftRule:
        begin
          C.Brush.Color := RGBToColor(48, 38, 20);
          C.Pen.Color := RGBToColor(238, 178, 52);
        end;
      dvrsInvalidBlocksSubmit:
        begin
          C.Brush.Color := RGBToColor(56, 24, 26);
          C.Pen.Color := RGBToColor(248, 78, 76);
        end;
    end;
    C.Rectangle(18, YCursor, W - 18, YCursor + 66);

    C.Brush.Style := bsClear;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := RGBToColor(242, 246, 252);
    C.TextOut(28, YCursor + 6, Format('%s  [%s]', [A.AssetPackagePath, A.AssetClassType]));

    C.Font.Style := [];
    C.Font.Color := RGBToColor(188, 206, 228);
    C.TextOut(28, YCursor + 25, A.ValidatorClassName);

    case A.ResultState of
      dvrsValidPassed:         C.Font.Color := RGBToColor(108, 236, 164);
      dvrsWarningSoftRule:     C.Font.Color := RGBToColor(250, 202, 86);
      dvrsInvalidBlocksSubmit: C.Font.Color := RGBToColor(252, 118, 116);
    end;
    C.TextOut(28, YCursor + 44, Copy(A.DiagnosticMessage, 1, 58));

    Inc(YCursor, 74);
  end;
end;

procedure TDataValidationGateForm.BtnStrictAuditClick(Sender: TObject);
begin
  FGate.ActiveRuleSet := dvrsPreSubmitStrictGate;
  RebuildGateScene;
  RefreshView;
end;

procedure TDataValidationGateForm.BtnNamingOnlyClick(Sender: TObject);
begin
  FGate.ActiveRuleSet := dvrsNamingPrefixAuditOnly;
  RebuildGateScene;
  RefreshView;
end;

procedure TDataValidationGateForm.BtnAutoFixAllClick(Sender: TObject);
begin
  FGate.ActiveRuleSet := dvrsAutoFixedCleanChangelist;
  RebuildGateScene;
  RefreshView;
end;

procedure TDataValidationGateForm.BtnCopyReportClick(Sender: TObject);
begin
  Clipboard.AsText := FMemoReport.Lines.Text;
end;

end.

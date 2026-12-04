{
  Copyright 2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Unreal Engine 5.5 "Starship" Dark Slate Look & Feel Engine for Castle Editor.

  Provides:
  @unorderedList(
    @item(Official UE 5.5 @code(FStarshipCoreStyle) dark charcoal color tokens
      (@code(#111111) recessed chrome, @code(#1F1F1F) panels, @code(#141414)
      Outliner/Details/Log inputs, @code(#2F2F2F) Slate pill buttons,
      @code(#0E70E0) Royal Selection Blue, @code(#2AB85C) PIE Play Emerald,
      and @code(#FF8C1A) Viewport Selection Orange).)
    @item(@link(TUeSlateButton): Owner-drawn rounded-pill Slate button with
      optional vector transport glyphs (@code(Play), @code(Pause), @code(Step),
      @code(Stop), @code(QuickAdd), @code(Folder), @code(Dropdown)) and
      non-destructive @code(TCustomButton) proxy skinning.)
    @item(Custom @code(AnchorDocking) @code('UnrealStarship') tab/dock header
      renderer with @code(2px) royal-blue active focus bar and recessed
      @code(#111111) splitters.)
    @item(Recursive control-tree styling across @code(TProjectForm),
      @code(TDesignFrame), Outliner @code(TTreeView), Details
      @code(TOIPropertyGrid), Content Browser, Output Log, and all 126+
      non-modal Studio windows.)
  ) }
unit EditorUeTheme;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils, Types, Math,
  Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Buttons, Menus,
  ActnList, Spin, AnchorDocking, ObjectInspector;

type
  { Visual accent preset for @link(TUeSlateButton). }
  TUeButtonAccent = (
    ubaDefault,
    ubaPrimaryBlue,
    ubaPlayEmerald,
    ubaStopCrimson,
    ubaWarningAmber
  );

  { Vector glyph drawn on the left side of a @link(TUeSlateButton). }
  TUeButtonGlyph = (
    ubgNone,
    ubgSaveDisk,
    ubgPlusCube,
    ubgPlayTriangle,
    ubgPauseBars,
    ubgStepForward,
    ubgStopSquare,
    ubgRocketBuild,
    ubgFolderDrawer,
    ubgTerminalLog,
    ubgBlueprintNode,
    ubgFilmClapper,
    ubgSparklesFx,
    ubgGridStudios,
    ubgGearSettings
  );

  { Owner-drawn Unreal Engine 5.5 Slate rounded-pill button. }
  TUeSlateButton = class(TCustomControl)
  private
    FAccent: TUeButtonAccent;
    FGlyph: TUeButtonGlyph;
    FShowDropdownArrow: Boolean;
    FChecked: Boolean;
    FHovered: Boolean;
    FPressed: Boolean;
    FLinkedButton: TCustomButton;
    FDropdownMenu: TPopupMenu;
    procedure SetAccent(const AValue: TUeButtonAccent);
    procedure SetGlyph(const AValue: TUeButtonGlyph);
    procedure SetShowDropdownArrow(const AValue: Boolean);
    procedure SetChecked(const AValue: Boolean);
    function EffectiveCaption: String;
    function EffectiveEnabled: Boolean;
    procedure DrawVectorGlyph(const C: TCanvas; const GX, GY, GSize: Integer);
  protected
    procedure Paint; override;
    procedure CalculatePreferredSize(var PreferredWidth, PreferredHeight: Integer;
      WithThemeSpace: Boolean); override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure TextChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;

    property Caption;
    property Hint;
    property ShowHint;
    property Align;
    property Anchors;
    property AutoSize;
    property BorderSpacing;
    property Constraints;
    property Enabled;
    property Visible;
    property OnClick;
    property Accent: TUeButtonAccent read FAccent write SetAccent default ubaDefault;
    property Glyph: TUeButtonGlyph read FGlyph write SetGlyph default ubgNone;
    property ShowDropdownArrow: Boolean read FShowDropdownArrow write SetShowDropdownArrow default False;
    property Checked: Boolean read FChecked write SetChecked default False;
    property LinkedButton: TCustomButton read FLinkedButton write FLinkedButton;
    property DropdownMenu: TPopupMenu read FDropdownMenu write FDropdownMenu;
  end;

{ Official UE 5.5 FStarshipCoreStyle RGB color helpers }
function UeColorAppRecessed: TColor; inline;
function UeColorStatusBarBg: TColor; inline;
function UeColorInputBg: TColor; inline;
function UeColorZebraRowBg: TColor; inline;
function UeColorPanelBg: TColor; inline;
function UeColorToolbarBg: TColor; inline;
function UeColorHeaderBg: TColor; inline;
function UeColorButtonBg: TColor; inline;
function UeColorButtonHover: TColor; inline;
function UeColorButtonBorder: TColor; inline;
function UeColorAccentBlue: TColor; inline;
function UeColorSelectionRow: TColor; inline;
function UeColorSelectionOrange: TColor; inline;
function UeColorPlayEmerald: TColor; inline;
function UeColorStopCrimson: TColor; inline;
function UeColorWarningAmber: TColor; inline;
function UeColorTextPrimary: TColor; inline;
function UeColorTextMuted: TColor; inline;
function UeColorValueCyan: TColor; inline;

{ True when TColor luminance is already dark (< 85/255). }
function IsColorAlreadyDark(const AColor: TColor): Boolean;

{ Register the 'UnrealStarship' AnchorDocking header renderer on DockMaster. }
procedure RegisterUnrealAnchorDockHeaderStyle;

{ Style all active AnchorDocking host sites, headers, tab strips & splitters. }
procedure ApplyUnrealThemeToDockSites;

{ Attach an OnPaint handler to AToolbarPanel so flat TSpeedButtons render
  inside sleek UE5 dark rounded capsules (#2E2E2E idle, #0E70E0 active). }
procedure AttachUeToolbarPillPainter(const AToolbarPanel: TPanel);

{ Recursively apply the UE 5.5 Starship Dark Slate palette across ARoot,
  optionally skinning visible native TButton/TBitBtn controls with TUeSlateButton. }
procedure ApplyUnrealThemeToControlTree(const ARoot: TWinControl;
  const AUpgradeNativeButtons: Boolean = True);

implementation

type
  { Access protected Options on any TCustomTreeView (including TCastleShellTreeView) }
  TTreeViewOptionsAccess = class(TCustomTreeView)
  public
    property Options;
  end;

  { Helper event sink for painting UE5 rounded capsules behind TSpeedButtons }
  TUeToolbarPainterHook = class(TComponent)
  public
    procedure HandlePanelPaint(Sender: TObject);
  end;

var
  GAnchorStyleRegistered: Boolean = False;

function UeColorAppRecessed: TColor;
begin
  Result := RGBToColor(17, 17, 17);
end;

function UeColorStatusBarBg: TColor;
begin
  Result := RGBToColor(20, 20, 20);
end;

function UeColorInputBg: TColor;
begin
  Result := RGBToColor(20, 20, 20);
end;

function UeColorZebraRowBg: TColor;
begin
  Result := RGBToColor(25, 25, 25);
end;

function UeColorPanelBg: TColor;
begin
  Result := RGBToColor(31, 31, 31);
end;

function UeColorToolbarBg: TColor;
begin
  Result := RGBToColor(36, 36, 36);
end;

function UeColorHeaderBg: TColor;
begin
  Result := RGBToColor(42, 42, 42);
end;

function UeColorButtonBg: TColor;
begin
  Result := RGBToColor(48, 48, 48);
end;

function UeColorButtonHover: TColor;
begin
  Result := RGBToColor(64, 64, 64);
end;

function UeColorButtonBorder: TColor;
begin
  Result := RGBToColor(70, 70, 70);
end;

function UeColorAccentBlue: TColor;
begin
  Result := RGBToColor(14, 112, 224);
end;

function UeColorSelectionRow: TColor;
begin
  Result := RGBToColor(22, 68, 124);
end;

function UeColorSelectionOrange: TColor;
begin
  Result := RGBToColor(255, 140, 26);
end;

function UeColorPlayEmerald: TColor;
begin
  Result := RGBToColor(42, 184, 92);
end;

function UeColorStopCrimson: TColor;
begin
  Result := RGBToColor(218, 68, 68);
end;

function UeColorWarningAmber: TColor;
begin
  Result := RGBToColor(245, 174, 46);
end;

function UeColorTextPrimary: TColor;
begin
  Result := RGBToColor(230, 230, 230);
end;

function UeColorTextMuted: TColor;
begin
  Result := RGBToColor(148, 154, 164);
end;

function UeColorValueCyan: TColor;
begin
  Result := RGBToColor(112, 190, 255);
end;

function IsColorAlreadyDark(const AColor: TColor): Boolean;
var
  RGBCol: LongInt;
  R, G, B, Lum: Integer;
begin
  if (AColor = clDefault) or (AColor = clNone) then
    Exit(False);
  RGBCol := ColorToRGB(AColor);
  R := RGBCol and $FF;
  G := (RGBCol shr 8) and $FF;
  B := (RGBCol shr 16) and $FF;
  Lum := (R * 299 + G * 587 + B * 114) div 1000;
  Result := Lum < 90;
end;

{ Custom AnchorDocking Header Style ------------------------------------------ }

procedure DrawUnrealDockHeader(Canvas: TCanvas; Style: TADHeaderStyleDesc;
  R: TRect; Horizontal: Boolean; Focused: Boolean);
var
  I, DotY, DotX: Integer;
begin
  if Focused then
    Canvas.Brush.Color := RGBToColor(32, 42, 56)
  else
    Canvas.Brush.Color := RGBToColor(24, 24, 24);
  Canvas.Brush.Style := bsSolid;
  Canvas.FillRect(R);

  { Bottom separator }
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := RGBToColor(14, 14, 14);
  Canvas.Line(R.Left, R.Bottom - 1, R.Right, R.Bottom - 1);

  { UE5 2px royal-blue active tab accent bar on top }
  if Focused then
  begin
    Canvas.Brush.Color := UeColorAccentBlue;
    if Horizontal then
      Canvas.FillRect(Rect(R.Left, R.Top, R.Right, Min(R.Bottom, R.Top + 2)))
    else
      Canvas.FillRect(Rect(R.Left, R.Top, Min(R.Right, R.Left + 2), R.Bottom));
  end else
  begin
    Canvas.Pen.Color := RGBToColor(44, 44, 44);
    Canvas.Line(R.Left, R.Top, R.Right, R.Top);
  end;

  { Subtle UE5 Slate drag-grip dots on left edge }
  Canvas.Brush.Color := RGBToColor(88, 94, 104);
  if Horizontal and (R.Right - R.Left > 60) then
  begin
    DotY := (R.Top + R.Bottom) div 2 - 3;
    for I := 0 to 2 do
    begin
      Canvas.FillRect(Rect(R.Left + 6, DotY + I * 3, R.Left + 8, DotY + I * 3 + 2));
      Canvas.FillRect(Rect(R.Left + 10, DotY + I * 3, R.Left + 12, DotY + I * 3 + 2));
    end;
  end else
  if (not Horizontal) and (R.Bottom - R.Top > 60) then
  begin
    DotX := (R.Left + R.Right) div 2 - 3;
    for I := 0 to 2 do
      Canvas.FillRect(Rect(DotX + I * 3, R.Bottom - 10, DotX + I * 3 + 2, R.Bottom - 8));
  end;

  { Persist light text color on Canvas for TAnchorDockHeader.Draw TextOut }
  if Focused then
    Canvas.Font.Color := RGBToColor(242, 245, 250)
  else
    Canvas.Font.Color := RGBToColor(176, 182, 192);
end;

procedure RegisterUnrealAnchorDockHeaderStyle;
begin
  if DockMaster = nil then Exit;
  if not GAnchorStyleRegistered then
  begin
    DockMaster.RegisterHeaderStyle('UnrealStarship', @DrawUnrealDockHeader, False, True);
    GAnchorStyleRegistered := True;
  end;
  DockMaster.HeaderStyle := 'UnrealStarship';
  DockMaster.SplitterWidth := 4;
end;

procedure ApplyUnrealThemeToDockSites;
var
  I: Integer;
  Frm: TCustomForm;
begin
  RegisterUnrealAnchorDockHeaderStyle;
  for I := 0 to Screen.CustomFormCount - 1 do
  begin
    Frm := Screen.CustomForms[I];
    if Frm is TAnchorDockHostSite then
    begin
      Frm.Color := UeColorAppRecessed;
      Frm.Font.Color := UeColorTextPrimary;
      ApplyUnrealThemeToControlTree(Frm, False);
    end;
  end;
end;

{ TUeSlateButton ------------------------------------------------------------- }

constructor TUeSlateButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  Width := 96;
  Height := 28;
  Color := UeColorToolbarBg;
  Font.Color := UeColorTextPrimary;
  FAccent := ubaDefault;
  FGlyph := ubgNone;
  TabStop := False;
end;

procedure TUeSlateButton.SetAccent(const AValue: TUeButtonAccent);
begin
  if FAccent = AValue then Exit;
  FAccent := AValue;
  Invalidate;
end;

procedure TUeSlateButton.SetGlyph(const AValue: TUeButtonGlyph);
begin
  if FGlyph = AValue then Exit;
  FGlyph := AValue;
  AdjustSize;
  Invalidate;
end;

procedure TUeSlateButton.SetShowDropdownArrow(const AValue: Boolean);
begin
  if FShowDropdownArrow = AValue then Exit;
  FShowDropdownArrow := AValue;
  AdjustSize;
  Invalidate;
end;

procedure TUeSlateButton.SetChecked(const AValue: Boolean);
begin
  if FChecked = AValue then Exit;
  FChecked := AValue;
  Invalidate;
end;

function TUeSlateButton.EffectiveCaption: String;
begin
  if FLinkedButton <> nil then
    Result := FLinkedButton.Caption
  else
    Result := Caption;
  Result := StringReplace(Result, '&', '', [rfReplaceAll]);
end;

function TUeSlateButton.EffectiveEnabled: Boolean;
begin
  if FLinkedButton <> nil then
    Result := FLinkedButton.Enabled
  else
    Result := Enabled;
end;

procedure TUeSlateButton.TextChanged;
begin
  inherited TextChanged;
  if (Parent <> nil) and AutoSize then
    AdjustSize;
  Invalidate;
end;

procedure TUeSlateButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
  begin
    if AComponent = FLinkedButton then
      FLinkedButton := nil;
    if AComponent = FDropdownMenu then
      FDropdownMenu := nil;
  end;
end;

procedure TUeSlateButton.CalculatePreferredSize(
  var PreferredWidth, PreferredHeight: Integer; WithThemeSpace: Boolean);
var
  Cap: String;
  ExtraW, TextW, TextH: Integer;
begin
  Cap := EffectiveCaption;
  ExtraW := 22;
  if FGlyph <> ubgNone then
    Inc(ExtraW, 18);
  if FShowDropdownArrow then
    Inc(ExtraW, 14);

  if HandleAllocated then
  begin
    Canvas.Font.Assign(Font);
    TextW := Canvas.TextWidth(Cap);
    TextH := Canvas.TextHeight('Wg');
  end else
  begin
    TextW := Length(Cap) * 7;
    TextH := 16;
  end;

  PreferredWidth := Max(34, TextW + ExtraW);
  { When aligned alLeft/alRight inside a fixed-height toolbar panel, let the
    parent toolbar dictate vertical height so AutoSize never fights alLeft/alRight. }
  if Align in [alLeft, alRight] then
    PreferredHeight := 0
  else
    PreferredHeight := Max(26, TextH + 10);
end;

procedure TUeSlateButton.DrawVectorGlyph(const C: TCanvas;
  const GX, GY, GSize: Integer);
var
  MidX, MidY: Integer;
begin
  MidX := GX + GSize div 2;
  MidY := GY + GSize div 2;
  C.Pen.Width := 1;
  C.Pen.Style := psSolid;
  C.Brush.Style := bsSolid;

  case FGlyph of
    ubgPlayTriangle:
      begin
        C.Brush.Color := UeColorPlayEmerald;
        C.Pen.Color := UeColorPlayEmerald;
        C.Polygon([
          Point(GX + 2, GY + 1),
          Point(GX + GSize - 1, MidY),
          Point(GX + 2, GY + GSize - 1)
        ]);
      end;

    ubgPauseBars:
      begin
        C.Brush.Color := UeColorWarningAmber;
        C.Pen.Color := UeColorWarningAmber;
        C.Rectangle(GX + 2, GY + 2, GX + 5, GY + GSize - 2);
        C.Rectangle(GX + GSize - 5, GY + 2, GX + GSize - 2, GY + GSize - 2);
      end;

    ubgStepForward:
      begin
        C.Brush.Color := RGBToColor(115, 200, 255);
        C.Pen.Color := C.Brush.Color;
        C.Polygon([
          Point(GX + 1, GY + 2),
          Point(GX + GSize - 5, MidY),
          Point(GX + 1, GY + GSize - 2)
        ]);
        C.Rectangle(GX + GSize - 4, GY + 2, GX + GSize - 1, GY + GSize - 2);
      end;

    ubgStopSquare:
      begin
        C.Brush.Color := UeColorStopCrimson;
        C.Pen.Color := UeColorStopCrimson;
        C.Rectangle(GX + 2, GY + 2, GX + GSize - 2, GY + GSize - 2);
      end;

    ubgPlusCube:
      begin
        C.Brush.Color := UeColorPlayEmerald;
        C.Pen.Color := UeColorPlayEmerald;
        C.Rectangle(MidX - 1, GY + 1, MidX + 2, GY + GSize - 1);
        C.Rectangle(GX + 1, MidY - 1, GX + GSize - 1, MidY + 2);
      end;

    ubgSaveDisk:
      begin
        C.Brush.Color := RGBToColor(102, 178, 255);
        C.Pen.Color := C.Brush.Color;
        C.Rectangle(GX + 2, GY + 2, GX + GSize - 2, GY + GSize - 2);
        C.Brush.Color := RGBToColor(28, 28, 28);
        C.FillRect(Rect(GX + 4, GY + 2, GX + GSize - 4, GY + 6));
      end;

    ubgRocketBuild:
      begin
        C.Brush.Color := UeColorSelectionOrange;
        C.Pen.Color := UeColorSelectionOrange;
        C.Polygon([
          Point(MidX, GY + 1),
          Point(GX + GSize - 2, GY + GSize - 3),
          Point(GX + 2, GY + GSize - 3)
        ]);
      end;

    ubgFolderDrawer:
      begin
        C.Brush.Color := RGBToColor(235, 180, 68);
        C.Pen.Color := C.Brush.Color;
        C.Rectangle(GX + 1, GY + 4, GX + GSize - 1, GY + GSize - 2);
        C.Rectangle(GX + 1, GY + 2, MidX, GY + 5);
      end;

    ubgTerminalLog:
      begin
        C.Pen.Color := RGBToColor(135, 206, 250);
        C.Pen.Width := 2;
        C.Line(GX + 2, GY + 3, MidX, MidY);
        C.Line(MidX, MidY, GX + 2, GY + GSize - 3);
        C.Line(MidX + 2, GY + GSize - 3, GX + GSize - 2, GY + GSize - 3);
        C.Pen.Width := 1;
      end;

    ubgBlueprintNode:
      begin
        C.Brush.Color := RGBToColor(72, 162, 255);
        C.Pen.Color := C.Brush.Color;
        C.Ellipse(GX + 1, GY + 2, MidX, MidY + 1);
        C.Ellipse(MidX, MidY - 1, GX + GSize - 1, GY + GSize - 2);
        C.Line(MidX - 1, MidY - 1, MidX + 1, MidY + 1);
      end;

    ubgFilmClapper:
      begin
        C.Brush.Color := RGBToColor(196, 132, 255);
        C.Pen.Color := C.Brush.Color;
        C.Rectangle(GX + 1, GY + 3, GX + GSize - 1, GY + GSize - 2);
      end;

    ubgSparklesFx:
      begin
        C.Pen.Color := RGBToColor(92, 224, 196);
        C.Line(MidX, GY + 1, MidX, GY + GSize - 1);
        C.Line(GX + 1, MidY, GX + GSize - 1, MidY);
      end;

    ubgGridStudios:
      begin
        C.Brush.Color := UeColorAccentBlue;
        C.Pen.Color := UeColorAccentBlue;
        C.Rectangle(GX + 1, GY + 1, MidX - 1, MidY - 1);
        C.Rectangle(MidX + 1, GY + 1, GX + GSize - 1, MidY - 1);
        C.Rectangle(GX + 1, MidY + 1, MidX - 1, GY + GSize - 1);
        C.Rectangle(MidX + 1, MidY + 1, GX + GSize - 1, GY + GSize - 1);
      end;

    ubgGearSettings:
      begin
        C.Pen.Color := RGBToColor(186, 192, 202);
        C.Brush.Style := bsClear;
        C.Ellipse(GX + 2, GY + 2, GX + GSize - 2, GY + GSize - 2);
      end;
  end;
end;

procedure TUeSlateButton.Paint;
var
  BgParent, FillCol, BorderCol, TextCol: TColor;
  R: TRect;
  Cap: String;
  IsEn: Boolean;
  CurX, TextY, TH, ChevX, ChevY: Integer;
  EffectiveAcc: TUeButtonAccent;
  LowCap: String;
begin
  if (Parent <> nil) and (Parent.Color <> clDefault) then
    BgParent := ColorToRGB(Parent.Color)
  else
    BgParent := UeColorToolbarBg;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := BgParent;
  Canvas.FillRect(ClientRect);

  R := ClientRect;
  InflateRect(R, -1, -1);
  if (R.Right <= R.Left) or (R.Bottom <= R.Top) then Exit;

  Cap := EffectiveCaption;
  IsEn := EffectiveEnabled;

  EffectiveAcc := FAccent;
  if (EffectiveAcc = ubaDefault) and (FLinkedButton <> nil) then
  begin
    LowCap := LowerCase(Cap);
    if (Pos('spawn', LowCap) > 0) or (Pos('compile', LowCap) > 0) or
       (Pos('build', LowCap) > 0) or (Pos('bind', LowCap) > 0) or
       (Pos('+ ', LowCap) = 1) then
      EffectiveAcc := ubaPrimaryBlue
    else if (Pos('play', LowCap) > 0) or (Pos('continue (f5)', LowCap) > 0) then
      EffectiveAcc := ubaPlayEmerald
    else if (Pos('stop', LowCap) = 1) or (Pos('abort', LowCap) > 0) then
      EffectiveAcc := ubaStopCrimson;
  end;

  case EffectiveAcc of
    ubaPrimaryBlue:
      begin
        FillCol := RGBToColor(20, 88, 172);
        BorderCol := RGBToColor(46, 134, 232);
        if FHovered then FillCol := RGBToColor(28, 108, 206);
      end;
    ubaPlayEmerald:
      begin
        FillCol := RGBToColor(26, 92, 50);
        BorderCol := RGBToColor(52, 168, 92);
        if FHovered then FillCol := RGBToColor(34, 118, 64);
      end;
    ubaStopCrimson:
      begin
        FillCol := RGBToColor(108, 34, 34);
        BorderCol := RGBToColor(204, 72, 72);
        if FHovered then FillCol := RGBToColor(136, 42, 42);
      end;
    ubaWarningAmber:
      begin
        FillCol := RGBToColor(98, 68, 20);
        BorderCol := RGBToColor(214, 152, 42);
        if FHovered then FillCol := RGBToColor(122, 86, 26);
      end;
  else
    begin
      if FChecked or FPressed then
      begin
        FillCol := UeColorAccentBlue;
        BorderCol := RGBToColor(68, 154, 248);
      end else
      if FHovered then
      begin
        FillCol := UeColorButtonHover;
        BorderCol := RGBToColor(96, 102, 112);
      end else
      begin
        FillCol := UeColorButtonBg;
        BorderCol := UeColorButtonBorder;
      end;
    end;
  end;

  if not IsEn then
  begin
    FillCol := RGBToColor(34, 34, 34);
    BorderCol := RGBToColor(50, 50, 50);
    TextCol := RGBToColor(105, 108, 114);
  end else
    TextCol := RGBToColor(238, 240, 244);

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := FillCol;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := BorderCol;
  Canvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, 6, 6);

  Canvas.Font.Assign(Font);
  Canvas.Font.Color := TextCol;
  TH := Canvas.TextHeight('Wg');
  TextY := (Height - TH) div 2;

  CurX := R.Left + 9;
  if FGlyph <> ubgNone then
  begin
    DrawVectorGlyph(Canvas, CurX, (Height - 12) div 2, 12);
    Inc(CurX, 16);
  end else
  begin
    { Center text horizontally when there is no icon or dropdown arrow }
    if not FShowDropdownArrow then
      CurX := Max(R.Left + 6, (Width - Canvas.TextWidth(Cap)) div 2);
  end;

  Canvas.Brush.Style := bsClear;
  if Cap <> '' then
    Canvas.TextOut(CurX, TextY, Cap);

  if FShowDropdownArrow then
  begin
    ChevX := R.Right - 11;
    ChevY := Height div 2 - 1;
    Canvas.Pen.Color := RGBToColor(175, 182, 192);
    Canvas.Line(ChevX, ChevY, ChevX + 3, ChevY + 3);
    Canvas.Line(ChevX + 3, ChevY + 3, ChevX + 6, ChevY);
  end;
end;

procedure TUeSlateButton.MouseEnter;
begin
  inherited MouseEnter;
  FHovered := True;
  Invalidate;
end;

procedure TUeSlateButton.MouseLeave;
begin
  inherited MouseLeave;
  FHovered := False;
  FPressed := False;
  Invalidate;
end;

procedure TUeSlateButton.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and EffectiveEnabled then
  begin
    FPressed := True;
    Invalidate;
  end;
end;

procedure TUeSlateButton.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FPressed then
  begin
    FPressed := False;
    Invalidate;
  end;
end;

procedure TUeSlateButton.Click;
var
  Pt: TPoint;
  ParentFrm: TCustomForm;
begin
  if not EffectiveEnabled then Exit;

  if FDropdownMenu <> nil then
  begin
    Pt := ClientToScreen(Point(0, Height));
    FDropdownMenu.PopUp(Pt.X, Pt.Y);
    Exit;
  end;

  if FLinkedButton <> nil then
  begin
    FLinkedButton.Click;
    if FLinkedButton.ModalResult <> mrNone then
    begin
      ParentFrm := GetParentForm(Self);
      if (ParentFrm <> nil) and (fsModal in ParentFrm.FormState) then
        ParentFrm.ModalResult := FLinkedButton.ModalResult;
    end;
    Invalidate;
    Exit;
  end;

  inherited Click;
end;

{ TUeToolbarPainterHook ------------------------------------------------------ }

procedure TUeToolbarPainterHook.HandlePanelPaint(Sender: TObject);
var
  P: TPanel;
  C: TCanvas;
  I: Integer;
  Ctrl: TControl;
  SB: TSpeedButton;
  R: TRect;
  IsAct: Boolean;
begin
  if not (Sender is TPanel) then Exit;
  P := TPanel(Sender);
  C := P.Canvas;

  { Subtle UE5 bottom divider line }
  C.Pen.Style := psSolid;
  C.Pen.Width := 1;
  C.Pen.Color := RGBToColor(16, 16, 16);
  C.Line(0, P.ClientHeight - 1, P.ClientWidth, P.ClientHeight - 1);

  { Rounded UE5 Slate pills underneath every visible TSpeedButton }
  for I := 0 to P.ControlCount - 1 do
  begin
    Ctrl := P.Controls[I];
    if (Ctrl is TSpeedButton) and Ctrl.Visible then
    begin
      SB := TSpeedButton(Ctrl);
      R := SB.BoundsRect;
      InflateRect(R, -1, -2);
      if (R.Right <= R.Left) or (R.Bottom <= R.Top) then Continue;

      IsAct := SB.Down or
        ((SB.Action is TCustomAction) and TCustomAction(SB.Action).Checked);

      C.Brush.Style := bsSolid;
      if not SB.Enabled then
      begin
        C.Brush.Color := RGBToColor(31, 31, 31);
        C.Pen.Color := RGBToColor(44, 44, 44);
      end else
      if IsAct then
      begin
        C.Brush.Color := UeColorAccentBlue;
        C.Pen.Color := RGBToColor(68, 154, 248);
      end else
      begin
        C.Brush.Color := RGBToColor(47, 47, 47);
        C.Pen.Color := RGBToColor(68, 68, 68);
      end;
      C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, 6, 6);
    end;
  end;
end;

procedure AttachUeToolbarPillPainter(const AToolbarPanel: TPanel);
var
  Hook: TUeToolbarPainterHook;
begin
  if AToolbarPanel = nil then Exit;
  if Assigned(AToolbarPanel.OnPaint) then Exit;
  Hook := TUeToolbarPainterHook.Create(AToolbarPanel);
  AToolbarPanel.OnPaint := @Hook.HandlePanelPaint;
end;

{ Recursive Control-Tree Theme Engine ---------------------------------------- }

procedure SkinNativeButtonWithSlateProxy(const ABtn: TCustomButton);
var
  OwnerComp: TComponent;
  ParentWin: TWinControl;
  OrigIdx, I: Integer;
  Proxy: TUeSlateButton;
  Sib: TControl;
  Side: TAnchorKind;
begin
  if (ABtn = nil) or (not ABtn.Visible) or (ABtn.Parent = nil) then Exit;
  ParentWin := ABtn.Parent;

  { Avoid duplicate proxy creation }
  for I := 0 to ParentWin.ControlCount - 1 do
    if (ParentWin.Controls[I] is TUeSlateButton) and
       (TUeSlateButton(ParentWin.Controls[I]).LinkedButton = ABtn) then
      Exit;

  OwnerComp := ABtn.Owner;
  if OwnerComp = nil then OwnerComp := ParentWin;

  OrigIdx := ParentWin.GetControlIndex(ABtn);
  Proxy := TUeSlateButton.Create(OwnerComp);
  Proxy.LinkedButton := ABtn;
  ABtn.FreeNotification(Proxy);
  Proxy.Caption := ABtn.Caption;
  Proxy.Hint := ABtn.Hint;
  Proxy.ShowHint := ABtn.ShowHint;
  Proxy.Align := ABtn.Align;
  Proxy.BorderSpacing.Assign(ABtn.BorderSpacing);
  Proxy.Constraints.Assign(ABtn.Constraints);
  Proxy.AutoSize := ABtn.AutoSize;
  Proxy.BoundsRect := ABtn.BoundsRect;
  Proxy.Parent := ParentWin;

  for Side := Low(TAnchorKind) to High(TAnchorKind) do
    Proxy.AnchorSide[Side].Assign(ABtn.AnchorSide[Side]);
  Proxy.Anchors := ABtn.Anchors;

  { Redirect any sibling AnchorSide references from ABtn to Proxy }
  for I := 0 to ParentWin.ControlCount - 1 do
  begin
    Sib := ParentWin.Controls[I];
    if (Sib <> ABtn) and (Sib <> Proxy) then
      for Side := Low(TAnchorKind) to High(TAnchorKind) do
        if Sib.AnchorSide[Side].Control = ABtn then
          Sib.AnchorSide[Side].Control := Proxy;
  end;

  for Side := Low(TAnchorKind) to High(TAnchorKind) do
    ABtn.AnchorSide[Side].Control := nil;
  ABtn.Anchors := [akLeft, akTop];
  ABtn.Visible := False;

  if (OrigIdx >= 0) and (OrigIdx < ParentWin.ControlCount) then
    ParentWin.SetControlIndex(Proxy, OrigIdx);
end;

procedure ApplyUnrealThemeToControlTree(const ARoot: TWinControl;
  const AUpgradeNativeButtons: Boolean);
var
  I: Integer;
  Child: TControl;
  HasSpeedBtn: Boolean;
  NativeBtns: array of TCustomButton;
  BtnCount: Integer;
  OI: TOIPropertyGrid;
  LblCol: LongInt;
begin
  if ARoot = nil then Exit;

  if (ARoot is TCustomForm) or (ARoot is TCustomFrame) then
  begin
    if not IsColorAlreadyDark(ARoot.Color) then
      ARoot.Color := UeColorPanelBg;
    ARoot.Font.Color := UeColorTextPrimary;
  end else
  if ARoot is TPanel then
  begin
    TPanel(ARoot).ParentColor := False;
    TPanel(ARoot).BevelOuter := bvNone;
    if not IsColorAlreadyDark(TPanel(ARoot).Color) then
    begin
      if ARoot.Align in [alTop, alBottom] then
        TPanel(ARoot).Color := UeColorToolbarBg
      else
        TPanel(ARoot).Color := UeColorPanelBg;
    end;
    ARoot.Font.Color := UeColorTextPrimary;
  end else
  if (ARoot is TScrollBox) or (ARoot is TCustomGroupBox) or
     (ARoot is TPageControl) or (ARoot is TTabSheet) then
  begin
    if not IsColorAlreadyDark(ARoot.Color) then
      ARoot.Color := UeColorPanelBg;
    ARoot.Font.Color := UeColorTextPrimary;
  end else
  if ARoot is TOIPropertyGrid then
  begin
    OI := TOIPropertyGrid(ARoot);
    OI.BackgroundColor := RGBToColor(23, 23, 23);
    OI.GutterColor := RGBToColor(31, 31, 31);
    OI.GutterEdgeColor := RGBToColor(48, 48, 48);
    OI.HighlightColor := UeColorAccentBlue;
    OI.HighlightFont.Color := clWhite;
    OI.NameFont.Color := RGBToColor(218, 220, 224);
    OI.DefaultValueFont.Color := RGBToColor(156, 166, 180);
    OI.ValueFont.Color := UeColorValueCyan;
    OI.ValueDifferBackgrndColor := RGBToColor(32, 38, 48);
    OI.SubPropertiesColor := RGBToColor(174, 184, 198);
    OI.ReferencesColor := RGBToColor(112, 220, 164);
    OI.ReadOnlyColor := RGBToColor(142, 148, 156);
    Exit;
  end else
  if ARoot is TCustomTreeView then
  begin
    TCustomTreeView(ARoot).BackgroundColor := UeColorInputBg;
    TCustomTreeView(ARoot).Color := UeColorInputBg;
    TCustomTreeView(ARoot).Font.Color := UeColorTextPrimary;
    TCustomTreeView(ARoot).SelectionColor := UeColorSelectionRow;
    TCustomTreeView(ARoot).SelectionFontColor := clWhite;
    TCustomTreeView(ARoot).TreeLineColor := RGBToColor(54, 54, 54);
    TCustomTreeView(ARoot).ExpandSignColor := RGBToColor(168, 174, 184);
    TCustomTreeView(ARoot).SeparatorColor := RGBToColor(34, 34, 34);
    TTreeViewOptionsAccess(ARoot).Options :=
      TTreeViewOptionsAccess(ARoot).Options - [tvoThemedDraw];
  end else
  if (ARoot is TCustomListView) or (ARoot is TCustomListBox) or
     (ARoot is TCustomMemo) or (ARoot is TCustomEdit) or
     (ARoot is TCustomComboBox) or (ARoot is TCustomFloatSpinEdit) then
  begin
    if not IsColorAlreadyDark(ARoot.Color) then
      ARoot.Color := UeColorInputBg;
    ARoot.Font.Color := UeColorTextPrimary;
  end;

  HasSpeedBtn := False;
  BtnCount := 0;
  NativeBtns := nil;
  SetLength(NativeBtns, ARoot.ControlCount);

  for I := 0 to ARoot.ControlCount - 1 do
  begin
    Child := ARoot.Controls[I];

    if Child is TCustomSplitter then
      Child.Color := UeColorAppRecessed
    else if Child is TSpeedButton then
    begin
      TSpeedButton(Child).Flat := True;
      Child.Font.Color := UeColorTextPrimary;
      HasSpeedBtn := True;
    end else
    if Child is TCustomLabel then
    begin
      if Child.Font.Color = clBlue then
        Child.Font.Color := UeColorValueCyan
      else
      begin
        LblCol := ColorToRGB(Child.Font.Color);
        if ((LblCol and $FF) < 85) and
           (((LblCol shr 8) and $FF) < 85) and
           (((LblCol shr 16) and $FF) < 85) then
          Child.Font.Color := UeColorTextPrimary;
      end;
    end else
    if AUpgradeNativeButtons and (Child is TCustomButton) and
       (not (Child is TUeSlateButton)) and Child.Visible then
    begin
      NativeBtns[BtnCount] := TCustomButton(Child);
      Inc(BtnCount);
    end else
    if Child is TWinControl then
      ApplyUnrealThemeToControlTree(TWinControl(Child), AUpgradeNativeButtons);
  end;

  if HasSpeedBtn and (ARoot is TPanel) then
    AttachUeToolbarPillPainter(TPanel(ARoot));

  for I := 0 to BtnCount - 1 do
    SkinNativeButtonWithSlateProxy(NativeBtns[I]);
end;

end.

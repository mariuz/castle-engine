{
  Copyright 2020-2025 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Select, manipulate (move, rotate, scale) and visualize hovering over
  TCastleTransform instances.
  Use this unit to implement 3D editing operations in your application. }
unit CastleTransformManipulate;

{$I castleconf.inc}

interface

uses Classes, SysUtils, Contnrs, Generics.Collections,
  CastleColors, CastleVectors, CastleVectorsInternalSingle, CastleTransform,
  CastleDebugTransform, CastleScene, CastleCameras, CastleTriangles, CastleUtils,
  CastleClassUtils;

type
  { Visualize the TCastleTransform we hover over
    (to visualize what would be selected by clicking). }
  TCastleTransformHover = class(TComponent)
  strict private
    FCurrent: TCastleTransform;
    FCurrentObserver: TFreeNotificationObserver;
    // This entire class is mostly a wrapper around this TDebugTransformBox
    Box: TDebugTransformBox;
    procedure CurrentFreeNotification(const Sender: TFreeNotificationObserver);
    procedure SetCurrent(const AValue: TCastleTransform);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    { Current TCastleTransform instance that "we are hovering over it,
      and clicking will select it". }
    property Current: TCastleTransform read FCurrent write SetCurrent;
  end;

  { Mode of operation for @link(TCastleTransformManipulate.Mode). }
  TManipulateMode = (mmSelect, mmTranslate, mmRotate, mmScale, mmUniversal);

  { Coordinate space used by @link(TCastleTransformManipulate) when translating
    or rotating selected transformations. }
  TManipulateCoordSpace = (
    { Translate and rotate along the transformation's local axes. }
    csLocal,
    { Translate and rotate along the world (parent) axes, ignoring the
      selected transformation's own rotation. }
    csWorld
  );

  { Pivot mode used by @link(TCastleTransformManipulate) when rotating
    multiple selected transformations. }
  TManipulatePivotMode = (
    { Each selected transformation rotates around its own local origin
      (with the gizmo placed at the primary selected transformation). }
    pmPrimarySelected,
    { Selected transformations orbit and rotate around the combined center
      (@link(SelectionWorkingCenter)) of all selected transformations. }
    pmSelectionCenter
  );

  { Alignment reference target for @link(TCastleTransformManipulate.AlignSelected). }
  TAlignTarget = (
    { Align all selected transforms to the primary (first) selected transform's coordinate. }
    atPrimary,
    { Align all selected transforms to the minimum coordinate among the selection. }
    atMin,
    { Align all selected transforms to the midpoint between minimum and maximum coordinates. }
    atCenter,
    { Align all selected transforms to the maximum coordinate among the selection. }
    atMax
  );

const
  { Component.Tag value marking a scattered TCastleTransform instance as
    artist-pinned ([Pinned]) so Erase and Re-Scatter preserve it untouched. }
  ScatterInstancePinnedTag = 7701;

type
  { Parameters controlling interactive PCG / foliage scatter brush stamps,
    erasing, and non-destructive unpinned re-scatter passes. }
  TPCGScatterBrushSettings = record
    Radius: Single;
    MinSpacing: Single;
    CountPerStamp: Integer;
    MaxSlopeDeg: Single;
    UseAltitudeRange: Boolean;
    MinAltitudeY: Single;
    MaxAltitudeY: Single;
    AlignToNormal: Boolean;
    NormalBlend: Single;
    RandomYawDeg: Single;
    ScaleMin: Single;
    ScaleMax: Single;
    Seed: Integer;
    class function Default: TPCGScatterBrushSettings; static;
  end;

  { Allow to select, move, rotate, scale a group of TCastleTransform instances.

    This component implements common 3D editing operations:

    @unorderedList(
      @item(Selection (when @link(Mode) = mmSelect).
        To use this, call @link(SetSelected) with any number of transforms.
        Multiple transform instances can be selected at once.

        This component does never itself change the selected objects.
        It relies on external code to call @link(SetSelected) whenever
        the selection changes.

        This component merely visualizes the selected objects.
      )

      @item(Move, rotate or scale selected transformations.
        To use this, call @link(SetSelected) with one or more transforms.
        And set @link(Mode) to the desired operation, like @link(mmTranslate).

        This component fully implements moving, rotating and scaling,
        including configurable snapping (@link(TranslateSnap), @link(RotateSnap),
        @link(ScaleSnap)), coordinate space selection (@link(CoordSpace)),
        pivot mode selection (@link(PivotMode)), multi-selection manipulation,
        alignment (@link(AlignSelected)), even distribution (@link(DistributeSelected)),
        absolute grid snapping (@link(SnapSelectedToGrid)), and downward surface
        snapping (@link(SnapToFloor)).
        It displays a proper "gizmo" to perform this for user,
        and it modifies the selected transformations when user drags the gizmo.
        Use events like @link(OnTransformModified) and @link(OnTransformModifyEnd)
        to get notified when the transformation is modified.
      )
    )
  }
  TCastleTransformManipulate = class(TComponent)
  strict private
    type
      TGizmoScene = class(TCastleScene)
      strict private
        {.$define DEBUG_GIZMO_PICK}
        {$ifdef DEBUG_GIZMO_PICK}
        VisualizePick: TCastleScene;
        {$endif DEBUG_GIZMO_PICK}
        GizmoDragging: Boolean;
        DraggingCoord: Integer;
        LastPick: TVector3;
        LastPickAngle: Single;
        GizmoScalingAssumeScale: Boolean;
        GizmoScalingAssumeScaleValue: TVector3;
        InsideUpdateSize: Boolean;
        LastIsProjectionOrthographic: Boolean;

        function ManipulateOwner: TCastleTransformManipulate;
        function UseWorldCoordSpace: Boolean;
        procedure GetEffectiveRay(const Pick: TRayCollisionNode;
          out RayOrigin, RayDirection: TVector3);

        { Point on axis closest to given pick.
          Axis may be -1 to indicate we drag on all axes with the same amount
          or -2 to indicate we drag X and Y axes for 2D. }
        function PointOnAxis(out Intersection: TVector3;
          const Pick: TRayCollisionNode; const Axis: Integer): Boolean;

        { Angle in radians on a plane lying at given Coord
          (e.g. plane "Z = 0" when Coord = 2).
          The angle is measured using ArcTan2 on the given plane.
          Angle is in radians, from -Pi to Pi.

          It is not defined here where's the Angle = 0 exactly, as users
          of this routine in practice always want to subtract 2 values of such
          angle, so it doesn't matter "where is Angle = 0". }
        function AngleOnPlane(out Angle: Single;
          const Pick: TRayCollisionNode; const Coord: T3DAxis): Boolean;

        procedure DoTransformModifyBegin;
        procedure DoTransformModified;
        procedure DoTransformModifyEnd;
      protected
        procedure ChangeWorld(const Value: TCastleAbstractRootTransform); override;
        function LocalRayCollision(const RayOrigin, RayDirection: TVector3;
          const TrianglesToIgnoreFunc: TTriangleIgnoreFunc): TRayCollision; override;
      public
        Mode: TManipulateMode;
        ActiveDragMode: TManipulateMode;
        OnTransformModifyBegin: TNotifyEvent;
        OnTransformModified: TNotifyEvent;
        OnTransformModifyEnd: TNotifyEvent;
        constructor Create(AOwner: TComponent); override;
        procedure UpdateSize;
        procedure InternalCameraChanged; override;
        function PointingDevicePress(const Pick: TRayCollisionNode;
          const Distance: Single): Boolean; override;
        function PointingDeviceMove(const Pick: TRayCollisionNode;
          const Distance: Single): Boolean; override;
        function PointingDeviceRelease(const Pick: TRayCollisionNode;
          const Distance: Single; const CancelAction: Boolean): Boolean; override;
        procedure LocalRender(const Params: TRenderParams); override;
      end;

    var
      FMode: TManipulateMode;
      FCoordSpace: TManipulateCoordSpace;
      FPivotMode: TManipulatePivotMode;
      FTranslateSnap: Single;
      FRotateSnap: Single;
      FScaleSnap: Single;
      FGizmoSizeScale: Single;
      FIsDraggingGizmo: Boolean;
      FActiveDragSubMode: TManipulateMode;
      FCumulativeTranslateDelta: TVector3;
      FCumulativeRotateAngleRad: Single;
      FCumulativeRotateAxis: Integer;
      FCumulativeScaleFactor: TVector3;
      FMainSelected: TCastleTransform;
      FMainSelectedObserver: TFreeNotificationObserver;
      FPickable: Boolean;
      Boxes: TDebugTransformBoxList;
      Gizmo: array [TManipulateMode] of TGizmoScene;
      FOnTransformModifyBegin: TNotifyEvent;
      FOnTransformModified: TNotifyEvent;
      FOnTransformModifyEnd: TNotifyEvent;
      { Boxes from 0 to FMaxSelectedCount-1 *may* contain a selected
        TCastleTransform, if Boxes[I].Parent <> nil.
        The other Boxes always have Parent = nil. }
      FMaxSelectedCount: Cardinal;

    procedure SetMode(const AValue: TManipulateMode);
    procedure SetCoordSpace(const AValue: TManipulateCoordSpace);
    procedure SetPivotMode(const AValue: TManipulatePivotMode);
    procedure SetGizmoSizeScale(const AValue: Single);
    procedure SetMainSelected(const AValue: TCastleTransform);
    procedure UpdateMainSelected;
    procedure SetPickable(const Value: Boolean);
    procedure GizmoHasTransformModifyBegin(Sender: TObject);
    procedure GizmoHasTransformModified(Sender: TObject);
    procedure GizmoHasTransformModifyEnd(Sender: TObject);
    procedure MainSelectedFreeNotification(const Sender: TFreeNotificationObserver);
    procedure CreateMoreBoxes;
    function GetSelected(Index: Integer): TCastleTransform;
    function IsDescendantOfAnySelected(const T: TCastleTransform): Boolean;
    function GetTransformWorkingPos(const T: TCastleTransform): TVector3;
    procedure SetTransformWorkingPos(const T: TCastleTransform; const NewWorkingPos: TVector3);
    procedure ApplyTranslateDelta(const DeltaInMainParent: TVector3);
    procedure ApplyRotateDelta(const AxisCoord: Integer; const DiffAngle: Single);
    procedure ApplyScaleMultiplier(const ScaleMultiplier: TVector3);

    { Primary TCastleTransform where the interactive gizmo is attached
      (depending on @link(Mode)).
      @nil when nothing is selected. }
    property MainSelected: TCastleTransform read FMainSelected write SetMainSelected;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    { Called right when the user begins dragging an interactive gizmo handle
      (to move/rotate/scale). Useful e.g. for Alt-drag in-place duplication. }
    property OnTransformModifyBegin: TNotifyEvent
      read FOnTransformModifyBegin write FOnTransformModifyBegin;

    { Called whenever we modify the transformation of selected transformations
      by moving/rotating/scaling.
      Useful e.g. to mark the design as "modified". }
    property OnTransformModified: TNotifyEvent
      read FOnTransformModified write FOnTransformModified;

    { Called when we stop dragging (to move/rotate/scale).
      Useful e.g. to mark new state as "next undo step". }
    property OnTransformModifyEnd: TNotifyEvent
      read FOnTransformModifyEnd write FOnTransformModifyEnd;

    { Modify this property temporarily to influnce ray collisions.
      If your code uses ray collisions (non-physical) using
      e.g. @code(MyViewport.Items.WorldRay) and you don't want to ever
      pick the internal "gizmo" scenes for manipulating, then set this
      temporarily to @false. }
    property Pickable: Boolean read FPickable write SetPickable default true;

    { Current mode of operation. }
    property Mode: TManipulateMode read FMode write SetMode
      default mmSelect;

    { Coordinate space for translation and rotation operations
      (@link(csLocal) or @link(csWorld)). }
    property CoordSpace: TManipulateCoordSpace
      read FCoordSpace write SetCoordSpace default csLocal;

    { Pivot point used when rotating multiple selected transformations
      (@link(pmPrimarySelected) or @link(pmSelectionCenter)). }
    property PivotMode: TManipulatePivotMode
      read FPivotMode write SetPivotMode default pmPrimarySelected;

    { Grid snap step for 3D translation operations.
      When > 0, translation movements are snapped to multiples of this value.
      Set to 0 (default) to disable translation snapping. }
    property TranslateSnap: Single
      read FTranslateSnap write FTranslateSnap {$ifdef FPC}default 0{$endif};

    { Angle snap step (in radians) for 3D rotation operations.
      When > 0, rotation angle increments are snapped to multiples of this value.
      Set to 0 (default) to disable rotation snapping. }
    property RotateSnap: Single
      read FRotateSnap write FRotateSnap {$ifdef FPC}default 0{$endif};

    { Scale increment snap step for 3D scaling operations.
      When > 0, scale changes are snapped to multiples of this value.
      Set to 0 (default) to disable scale snapping. }
    property ScaleSnap: Single
      read FScaleSnap write FScaleSnap {$ifdef FPC}default 0{$endif};

    { Visual and hit-target screen size multiplier for interactive 3D gizmos
      (clamped to @code([0.25 .. 4.0]), default @code(1.0)). }
    property GizmoSizeScale: Single
      read FGizmoSizeScale write SetGizmoSizeScale;

    { @true while the user is actively dragging an interactive 3D gizmo handle. }
    property IsDraggingGizmo: Boolean read FIsDraggingGizmo;

    { Active sub-operation (@link(mmTranslate), @link(mmRotate), or @link(mmScale))
      during an interactive gizmo drag (especially useful when @link(Mode) = @link(mmUniversal)). }
    property ActiveDragSubMode: TManipulateMode read FActiveDragSubMode;

    { Cumulative world-space translation delta accumulated since the start of the
      current interactive gizmo drag. }
    property CurrentDragTranslateDelta: TVector3 read FCumulativeTranslateDelta;

    { Cumulative rotation angle (in radians) accumulated since the start of the
      current interactive gizmo drag. }
    property CurrentDragRotateAngleRad: Single read FCumulativeRotateAngleRad;

    { Cumulative scale multiplier accumulated since the start of the current
      interactive gizmo drag (@code((1, 1, 1)) at drag start). }
    property CurrentDragScaleFactor: TVector3 read FCumulativeScaleFactor;

    { Concise human-readable summary of the active gizmo drag delta
      (e.g. @code('Move: dX=+2.50  dY=+0.00  dZ=-1.00  (|d|=2.69)'),
      @code('Rotate Y: +45.0 deg'), or @code('Scale Uniform: 1.50x (150%)')).
      Returns @code('') when @link(IsDraggingGizmo) is @false. }
    function CurrentDragSummary: String;

    { Pass a list of TCastleTransform instances to visualize them as selected
      and to manipulate them (move/rotate/scale).
      One or multiple transform instances can be selected and manipulated at once.

      The argument NewSelected may be @nil, which is treated just like passing an
      empty list.

      Instances of classes other than TCastleTransform on the NewSelected list
      are allowed, and they are just ignored.

      The list NewSelected does not become owned by this class.
      You can free it whenever you want, even immediately after calling this method,
      we don't keep any reference to it -- we copy the contents. }
    procedure SetSelected(const NewSelected: TComponentList); overload;
    procedure SetSelected(const NewSelected: array of TComponent); overload;

    { Currently selected items, use indexes from 0 to SelectedCount - 1.
      This is equivalent to the contents of last SetSelected call,
      but filtered to contain only TCastleTransform instances that
      can be manipulated, but with freed TCastleTransform instances
      removed. }
    property Selected[Index: Integer]: TCastleTransform read GetSelected;

    { Count of currently selected items.
      @seealso Selected }
    function SelectedCount: Integer;

    { Arithmetic center of all top-level selected transformations in working
      (world or root) coordinates. Returns @link(TVector3.Zero) when nothing is selected. }
    function SelectionWorkingCenter: TVector3;

    { Translate all currently selected transforms by RawDelta along the active
      @link(CoordSpace), applying @link(TranslateSnap) if > 0 and skipping
      selected transforms whose ancestor is also selected. }
    procedure TranslateSelected(const RawDelta: TVector3);

    { Rotate all currently selected transforms around Axis by RawAngleRad
      (in radians) in the active @link(CoordSpace) and @link(PivotMode),
      applying @link(RotateSnap) if > 0 and skipping selected transforms
      whose ancestor is also selected. }
    procedure RotateSelected(const Axis: T3DAxis; const RawAngleRad: Single);

    { Scale all currently selected transforms by adding RawScaleDelta to their
      scale, applying @link(ScaleSnap) if > 0 and skipping selected transforms
      whose ancestor is also selected. }
    procedure ScaleSelected(const RawScaleDelta: TVector3);

    { Translate all currently selected transforms on the 2-axis plane perpendicular
      to @code(PlaneNormalAxis) (@code(0)=YZ plane, @code(1)=XZ plane, @code(2)=XY plane)
      in the active @link(CoordSpace), applying @link(TranslateSnap) when > 0.
      @code(DeltaAxis1) and @code(DeltaAxis2) correspond to the cyclic remaining
      axes (@code(RestOf3DCoordsCycle(PlaneNormalAxis, C1, C2)):
      for YZ (@code(0)) -> (Y, Z); for XZ (@code(1)) -> (Z, X) or use
      @code(PlanarDelta: TVector3) whose @code(PlaneNormalAxis) component is zeroed).
      Returns @true if at least one selected transform was modified. }
    function TranslateSelectedPlanar(const PlaneNormalAxis: T3DAxis;
      const PlanarDelta: TVector3): Boolean;

    { Scale all currently selected transforms uniformly on the 2-axis plane
      perpendicular to @code(PlaneNormalAxis) (@code(0)=YZ, @code(1)=XZ, @code(2)=XY)
      by multiplying the two in-plane scale components by @code(PlanarFactor) while
      keeping the @code(PlaneNormalAxis) scale component unchanged (applying
      @link(ScaleSnap) when > 0).
      Returns @true if at least one selected transform was modified. }
    function ScaleSelectedPlanar(const PlaneNormalAxis: T3DAxis;
      const PlanarFactor: Single): Boolean;

    { Align all top-level selected transforms along @code(Axis) (0=X, 1=Y, 2=Z)
      to the target coordinate specified by @code(Target) (@link(atPrimary),
      @link(atMin), @link(atCenter), or @link(atMax)).
      Requires at least 2 top-level selected transforms. }
    procedure AlignSelected(const Axis: T3DAxis; const Target: TAlignTarget = atPrimary);

    { Distribute all top-level selected transforms at equal intervals along
      @code(Axis) (0=X, 1=Y, 2=Z) between the minimum and maximum coordinates
      of the selection. Requires at least 3 top-level selected transforms. }
    procedure DistributeSelected(const Axis: T3DAxis);

    { Stack all top-level selected transforms flush edge-to-edge along
      @code(Axis) (0=X, 1=Y, 2=Z) using their @code(WorldBoundingBox) extents
      (plus optional @code(Spacing)), keeping the minimum-coordinate transform
      anchored at its current position. Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function StackSelected(const Axis: T3DAxis; const Spacing: Single = 0): Boolean;

    { Snap the absolute @code(Translation) of all top-level selected transforms
      to the nearest multiple of @link(TranslateSnap) on all 3 axes.
      Returns @true if at least one selected transform was modified. }
    function SnapSelectedToGrid: Boolean;

    { Snap all currently selected transforms downward along the world gravity
      vector (@code(-World.GravityUp)) onto the nearest surface below each
      transform's bounding box bottom (or origin when its bounding box is empty).
      When @code(AlignToNormal) is @true, also rotates each transform's local
      +Y up axis to match the hit surface's world normal.
      Returns @true if at least one selected transform was modified. }
    function SnapToFloor(const AlignToNormal: Boolean = false): Boolean;

    { Mirror all top-level selected transforms across the plane perpendicular to
      @code(Axis) (0=X, 1=Y, 2=Z). When multiple transforms are selected (or
      @link(PivotMode) = @link(pmSelectionCenter)), positions are reflected across
      the active pivot coordinate; when a single transform is selected with
      @link(pmPrimarySelected), its position is reflected across 0 along @code(Axis).
      Orientation is reflected across the mirror plane while keeping @code(Scale)
      positive (physics-safe).
      Returns @true if at least one selected transform was modified. }
    function MirrorSelected(const Axis: T3DAxis): Boolean;

    { Rotate all currently selected transforms by an exact 90-degree step
      (@code(+Pi/2) when @code(Clockwise = false), @code(-Pi/2) when @code(Clockwise = true))
      around @code(Axis) in the active @link(CoordSpace) and @link(PivotMode),
      temporarily bypassing @link(RotateSnap).
      Returns @true if at least one selected transform was modified. }
    function RotateSelected90(const Axis: T3DAxis; const Clockwise: Boolean = true): Boolean;

    { Apply random variation to all top-level selected transforms for level
      set-dressing:
      - Random Yaw rotation in @code([-MaxYawRad, +MaxYawRad]) radians around +Y.
      - Uniform random scale multiplier in @code([ScaleMin, ScaleMax]).
      - Horizontal (X, Z) translation jitter in @code([-MaxPositionJitter, +MaxPositionJitter]).
      Returns @true if at least one selected transform was modified. }
    function RandomizeSelected(const MaxYawRad: Single;
      const ScaleMin, ScaleMax: Single;
      const MaxPositionJitter: Single = 0): Boolean;

    { Cast a world-space ray (@code(RayOrigin), @code(RayDirection)) against the
      scene (ignoring currently selected transforms and gizmos) and snap all
      top-level selected transforms to the hit location, preserving relative
      offsets between multiple selected transforms around the active pivot.
      - When @code(SnapToNearestVertex) is @false, snaps to the exact surface
        intersection point.
      - When @code(SnapToNearestVertex) is @true, snaps to the closest vertex
        of the hit mesh triangle in world space (falling back to the surface
        hit point if the hit object has no triangle geometry).
      - When @code(AlignToNormal) is @true, also aligns each selected transform's
        local +Y up axis to the hit surface normal.
      Returns @true if a surface was hit and at least one transform was modified. }
    function SnapSelectedToRay(const RayOrigin, RayDirection: TVector3;
      const SnapToNearestVertex: Boolean = false;
      const AlignToNormal: Boolean = false): Boolean;

    { Measure the world-space vector (@code(WorldDelta = Pos1 - Pos0)) and
      Euclidean distance between the first two selected transforms
      (@code(Selected[0]) and @code(Selected[1])).
      Returns @code(0) (and sets @code(WorldDelta := TVector3.Zero)) when fewer
      than 2 transforms are selected. }
    function MeasureSelectedDistance(out WorldDelta: TVector3): Single;

    { Cast a world-space ray (@code(RayOrigin), @code(RayDirection)) against the
      scene (ignoring gizmos and currently selected transforms) and measure the
      world-space distance and delta vector (@code(WorldDelta = HitWorldPoint - PivotWorldPos))
      from the active selection pivot to the hit surface point (@code(HitWorldPoint)).
      Returns @code(-1) when no surface is hit or nothing is selected. }
    function MeasureRayDistanceFromSelected(const RayOrigin, RayDirection: TVector3;
      out HitWorldPoint, WorldDelta: TVector3): Single;

    { Project each top-level selected transform individually from its current
      world bounding-box center (or origin) along @code(WorldDirection) onto the
      first unselected scene surface hit, placing each transform's leading
      bounding-box face flush against the hit surface.
      When @code(AlignToNormal) is @true, also rotates each transform's local +Y
      up axis to match the hit surface's world normal.
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedAlongDirection(const WorldDirection: TVector3;
      const AlignToNormal: Boolean = false): Boolean;

    { Distribute all top-level selected transforms along @code(Axis) (0=X, 1=Y, 2=Z)
      so that the world-space bounding-box gaps between consecutive transforms
      between the first and last transform are equal.
      Requires at least 3 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function DistributeSelectedGaps(const Axis: T3DAxis): Boolean;

    { Snap the absolute rotation angle (@code(Rotation.W)) of all top-level
      selected transforms to the nearest multiple of @link(RotateSnap) (when > 0)
      and the absolute @code(Scale) components to the nearest positive multiple of
      @link(ScaleSnap) (when > 0).
      Returns @true if at least one selected transform was modified. }
    function SnapSelectedRotationAndScaleToGrid: Boolean;

    { Swap the working (world or root) positions of two top-level selected
      transforms (or reverse the sequence of positions when 3 or more transforms
      are selected). Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function SwapSelectedPositions: Boolean;

    { Scale all secondary top-level selected transforms (@code(Selected[1..N-1]))
      so that their bounding-box dimensions match the primary selected transform
      (@code(Selected[0])).
      - When @code(Axis) is @code(0), @code(1), or @code(2), matches only the X, Y,
        or Z dimension respectively.
      - When @code(Axis) is @code(-1) (default), matches all 3 dimensions (X, Y, Z).
      Requires at least 2 top-level selected transforms with non-empty bounding boxes.
      Returns @true if at least one selected transform was modified. }
    function MatchSelectedSize(const Axis: Integer = -1): Boolean;

    { Rotate all top-level selected transforms so their world forward direction
      (@code(Direction)) points directly toward @code(TargetWorldPos), keeping their
      up vector aligned with @code(World.GravityUp) (or +Y).
      Returns @true if at least one selected transform was modified. }
    function LookAtWorldPoint(const TargetWorldPos: TVector3): Boolean;

    { Rotate all secondary top-level selected transforms (@code(Selected[1..N-1]))
      so their world forward direction (@code(Direction)) aims directly at the
      primary selected transform (@code(Selected[0])).
      Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function AimSelectedAtPrimary: Boolean;

    { Align the world-space bounding-box minimum faces (@code(UseMaxFace = false))
      or maximum faces (@code(UseMaxFace = true)) of all top-level selected
      transforms along @code(Axis) (0=X, 1=Y, 2=Z) to the outer minimum or maximum
      bounding-box face of the selection.
      Requires at least 2 top-level selected transforms with non-empty bounding boxes.
      Returns @true if at least one selected transform was modified. }
    function AlignSelectedBounds(const Axis: T3DAxis;
      const UseMaxFace: Boolean = false): Boolean;

    { Copy the world-space orientation (@code(Direction) and @code(Up)) of the
      primary selected transform (@code(Selected[0])) to all secondary top-level
      selected transforms (@code(Selected[1..N-1])), preserving each transform's
      existing world position and scale.
      Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function MatchSelectedRotation: Boolean;

    { Copy the world-space position (@code(MatchPos)), world-space orientation
      (@code(MatchRot)), and/or scale (@code(MatchScale)) of the primary selected
      transform (@code(Selected[0])) to all secondary top-level selected transforms
      (@code(Selected[1..N-1])).
      Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function MatchSelectedTransform(const MatchPos, MatchRot, MatchScale: Boolean): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) around
      a horizontal (XZ) circle or arc of radius @code(Radius) centered at the active
      selection pivot (@link(SelectionWorkingCenter) when @link(PivotMode) is
      @link(pmSelectionCenter), or @code(Selected[0]) when @link(pmPrimarySelected)).
      - When @code(Radius <= 0), automatically uses the average horizontal distance
        of the selected transforms from the center (or @code(5.0) if all coincide).
      - When @code(OrientToCenter) is @true, rotates each transform so its world
        forward direction (@code(-Z)) faces the circle center.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCircle(const Radius: Single;
      const TotalAngleDeg: Single = 360.0;
      const OrientToCenter: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) into
      a 2D (XZ) or 3D (XYZ) grid without duplicating them.
      - When @code(ColumnsX <= 0), automatically uses @code(Ceil(Sqrt(Count))).
      - When @code(RowsZ <= 0), automatically uses @code(Ceil(Count / ColumnsX)).
      - When any component of @code(Spacing) is @code(<= 0), automatically computes
        that axis spacing as @code(1.25 * MaxBoundingBoxExtent) across the selection
        (or @code(2.0) when bounding boxes are empty).
      - When @code(CenterGrid) is @true, centers the grid around @link(SelectionWorkingCenter);
        otherwise starts the grid at @code(Selected[0])'s world origin.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInGrid(const ColumnsX, RowsZ: Integer;
      const Spacing: TVector3; const CenterGrid: Boolean = true): Boolean;

    { Push or pull the world-space positions of all top-level selected transforms
      (@code(SelectedCount >= 2)) away from or toward the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) by @code(Factor), without
      modifying any transform's @code(Scale) or @code(Rotation).
      Returns @true if at least one selected transform was modified. }
    function ScaleSelectedPositionsFromPivot(const Factor: TVector3): Boolean;

    { Reset local @code(Translation) to @code((0, 0, 0)), @code(Rotation) to
      @code((0, 1, 0, 0)), and/or @code(Scale) to @code((1, 1, 1)) on all selected
      transforms.
      Returns @true if at least one selected transform was modified. }
    function ResetSelectedTransform(
      const ResetTrans, ResetRot, ResetScale: Boolean): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      straight 3D line segment between @code(StartWorldPos) and @code(EndWorldPos)
      at evenly spaced intervals ($t = i / (N - 1)$).
      When @code(OrientAlongLine) is @true, rotates each transform so its world
      forward direction faces along the line segment direction.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedAlongLine(const StartWorldPos, EndWorldPos: TVector3;
      const OrientAlongLine: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      straight 3D line segment between the first selected transform
      (@code(Selected[0])) and the last selected transform (@code(Selected[N-1]))
      at evenly spaced intervals.
      When @code(OrientAlongLine) is @true, rotates each transform so its world
      forward direction faces from @code(Selected[0]) toward @code(Selected[N-1]).
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedBetweenEndpoints(
      const OrientAlongLine: Boolean = false): Boolean;

    { Iteratively separate overlapping top-level selected transforms
      (@code(SelectedCount >= 2)) by pushing apart any pair whose world-space
      axis-aligned bounding boxes intersect (including @code(MinPadding) clearance)
      along their minimum penetration axis.
      When @code(HorizontalOnly) is @true (default), resolves overlaps only on the
      horizontal XZ plane so objects remain at their current Y elevation.
      Returns @true if at least one selected transform was moved. }
    function SeparateOverlappingSelected(const MinPadding: Single = 0.0;
      const HorizontalOnly: Boolean = true;
      const MaxIterations: Integer = 16): Boolean;

    { Apply a linear gradient of @code(Scale) from @code(StartScale) (on the first
      top-level selected transform) to @code(EndScale) (on the last top-level
      selected transform), and/or a cumulative rotation step of @code(StepAngleRad)
      around @code(Axis) (@code(I * StepAngleRad) for item @code(I)).
      Requires at least 2 top-level selected transforms.
      Returns @true if at least one selected transform was modified. }
    function ApplyProgressiveTransformSelected(
      const StartScale, EndScale: TVector3; const ApplyScaleGradient: Boolean;
      const Axis: T3DAxis = 1; const StepAngleRad: Single = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      multi-point 3D polyline defined by @code(Waypoints) (@code(Length(Waypoints) >= 2))
      at equal arc-length intervals along the path.
      When @code(OrientAlongPath) is @true, rotates each transform so its world
      forward direction faces along the local segment tangent.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedAlongWaypoints(const Waypoints: array of TVector3;
      const OrientAlongPath: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D cylindrical or conical helix/spiral around the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)).
      - @code(StartRadius) and @code(EndRadius) define the horizontal XZ radius at the
        first and last item (if @code(StartRadius <= 0), auto-detects the average XZ
        distance from the center; if @code(EndRadius < 0), uses @code(StartRadius)).
      - @code(HeightSpan) defines the total vertical Y change from the first item to
        the last item.
      - @code(Turns) defines the number of full 360-degree revolutions (default @code(1.0)).
      - When @code(OrientToCenter) is @true, rotates each transform horizontally so its
        world forward direction faces toward the central helix axis.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInHelix(const StartRadius, EndRadius, HeightSpan: Single;
      const Turns: Single = 1.0; const OrientToCenter: Boolean = false): Boolean;

    { Shift the origin (@code(Translation)) of each selected parent transform that has
      at least one direct @link(TCastleTransform) child to the combined world-space
      bounding box center of its direct children (or bottom-center when
      @code(UseBottomCenter) is @true), while inversely offsetting all direct
      children so their world-space positions remain completely unchanged.
      Returns @true if at least one parent transform was modified. }
    function CenterSelectedOriginOnChildren(
      const UseBottomCenter: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      smooth 3D quadratic Bezier curve or parabolic arch between @code(StartWorldPos)
      and @code(EndWorldPos) with middle control point @code(ControlWorldPos):
      $$B(t) = (1 - t)^2 P_0 + 2(1 - t)t P_1 + t^2 P_2, \quad t = i / (N - 1)$$
      When @code(OrientAlongCurve) is @true, rotates each transform so its world
      forward direction faces along the instantaneous curve tangent
      $B'(t) = 2(1 - t)(P_1 - P_0) + 2t(P_2 - P_1)$.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInBezierArch(
      const StartWorldPos, ControlWorldPos, EndWorldPos: TVector3;
      const OrientAlongCurve: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      smooth 3D parabolic arch between the first selected transform (@code(Selected[0]))
      and the last selected transform (@code(Selected[N-1])) whose apex at $t = 0.5$
      rises by @code(ApexHeightOffset) along the world Y axis above the midpoint.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInParabolicArchBetweenEndpoints(
      const ApexHeightOffset: Single;
      const OrientAlongCurve: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) over a
      3D sphere or dome of @code(Radius) around the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) using a Fibonacci golden-angle
      spiral lattice so points are nearly equidistant across the spherical cap.
      - When @code(Radius <= 0), auto-detects the average 3D distance from the pivot.
      - @code(MinElevationDeg) ($-90^\circ$ for a full sphere, $0^\circ$ for an upper
        hemisphere/dome) and @code(MaxElevationDeg) ($+90^\circ$ for the top pole)
        define the latitude band.
      - When @code(OrientOutward) is @true, rotates each transform so its world
        forward direction points radially outward from the sphere center.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnSphere(const Radius: Single;
      const MinElevationDeg: Single = 0.0; const MaxElevationDeg: Single = 90.0;
      const OrientOutward: Boolean = false): Boolean;

    { Scale all top-level selected transforms (@code(SelectedCount >= 1)) as a cohesive
      3D group around the active selection pivot (@link(SelectionWorkingCenter) when
      @link(PivotMode) is @link(pmSelectionCenter), or @code(Selected[0]) when
      @link(pmPrimarySelected)) by @code(Factor):
      - Multiplies each transform's world-space offset from the pivot by @code(Factor)
        (when @code(Count >= 2)).
      - Multiplies each transform's local @code(Scale) by @code(Factor) (when
        @code(ScaleSizes) is @true).
      Returns @true if at least one selected transform was modified. }
    function ScaleSelectedGroupAroundPivot(const Factor: TVector3;
      const ScaleSizes: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D sinusoidal wave between @code(StartWorldPos) and @code(EndWorldPos):
      $$P(t) = (1 - t) P_0 + t P_1 + A \sin(2\pi \cdot C \cdot t), \quad t = i / (N - 1)$$
      When @code(OrientAlongWave) is @true, rotates each transform so its world
      forward direction faces along the instantaneous wave tangent $P'(t)$.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSineWave(const StartWorldPos, EndWorldPos: TVector3;
      const Amplitude: Single; const Cycles: Single = 1.0;
      const WaveAxis: T3DAxis = 1;
      const OrientAlongWave: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D sinusoidal wave between the first selected transform (@code(Selected[0]))
      and the last selected transform (@code(Selected[N-1])).
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSineWaveBetweenEndpoints(
      const Amplitude: Single; const Cycles: Single = 1.0;
      const WaveAxis: T3DAxis = 1;
      const OrientAlongWave: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) evenly
      around a horizontal XZ ellipse centered at the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) with semi-axes @code(RadiusX)
      and @code(RadiusZ) (auto-detected from average XZ distance when @code(<= 0)).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the ellipse center
      - @code(2): orient horizontally along the ellipse tangent direction
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInEllipse(const RadiusX, RadiusZ: Single;
      const OrientMode: Integer = 0): Boolean;

    { Reverse the order of world-space positions (and optionally rotations and scales)
      across all top-level selected transforms (@code(SelectedCount >= 2)), swapping
      item @code(0) with @code(N - 1), item @code(1) with @code(N - 2), etc.
      Returns @true if at least one selected transform was modified. }
    function ReverseSelectedPositions(const ReverseRotations: Boolean = false;
      const ReverseScales: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) across a
      horizontal XZ disk of @code(OuterRadius) around the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) using Vogel's golden-angle
      phyllotaxis spiral ($r_i = R \sqrt(i / (N - 1)), \; \theta_i = i \cdot \phi$)
      for uniform areal density without concentric ring artifacts.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the disk center
      - @code(2): orient horizontally outward away from the disk center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInPhyllotaxisDisk(const OuterRadius: Single;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) as a
      3D staircase / stepped ramp between @code(StartWorldPos) and @code(EndWorldPos):
      - Horizontal XZ coordinates interpolate linearly ($t = i / (N - 1)$).
      - Vertical Y elevation follows $y(t) = y_0 + (y_1 - y_0) \cdot t^E$ where
        @code(CurveExponent) $E > 0$ (@code(1.0) = uniform steps, @code(< 1.0) = steep
        initial rise, @code(> 1.0) = gentle initial rise / grand concave stairs).
      - When @code(OrientHorizontallyAlongRun) is @true, rotates each step horizontally
        (yaw only, keeping steps level with @code(GravityUp)) to face along the XZ run.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInStaircase(const StartWorldPos, EndWorldPos: TVector3;
      const CurveExponent: Single = 1.0;
      const OrientHorizontallyAlongRun: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) as a
      3D staircase / stepped ramp between the first selected transform (@code(Selected[0]))
      and the last selected transform (@code(Selected[N-1])).
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInStaircaseBetweenEndpoints(
      const CurveExponent: Single = 1.0;
      const OrientHorizontallyAlongRun: Boolean = false): Boolean;

    { Scale only the horizontal XZ radial distance of all top-level selected transforms
      (@code(SelectedCount >= 2)) from the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) by @code(RadialFactor),
      preserving each transform's exact Y elevation and local @code(Scale).
      Returns @true if at least one selected transform was modified. }
    function ScaleSelectedRadialDistanceXZ(const RadialFactor: Single): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) around a
      3D torus or helical torus coil centered at the active selection pivot
      (@link(SelectionWorkingCenter) when @link(PivotMode) is @link(pmSelectionCenter),
      or @code(Selected[0]) when @link(pmPrimarySelected)) with major ring radius
      @code(MajorRadius), minor tube radius @code(MinorRadius), and @code(MinorTurns)
      revolutions around the tube cross-section per full major ring revolution:
      $$x(\theta, \phi) = (R + r \cos\phi) \cos\theta, \quad y(\theta, \phi) = r \sin\phi, \quad z(\theta, \phi) = (R + r \cos\phi) \sin\theta$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient outward along the torus tube surface normal
      - @code(2): orient forward along the helical torus tangent vector
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnTorus(const MajorRadius, MinorRadius: Single;
      const MinorTurns: Single = 1.0; const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) in an
      alternating 3D zigzag / staggered corridor pattern between @code(StartWorldPos)
      and @code(EndWorldPos), offsetting each item $i$ perpendicular to the line
      in the horizontal plane by $(-1)^i \cdot \text(LateralOffset)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the main corridor line direction
      - @code(2): orient inward toward the central corridor line
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInZigzag(const StartWorldPos, EndWorldPos: TVector3;
      const LateralOffset: Single; const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) in an
      alternating 3D zigzag / staggered corridor pattern between the first selected
      transform (@code(Selected[0])) and the last selected transform (@code(Selected[N-1])).
      When @code(LateralOffset <= 0), auto-computes a lateral offset from the average
      bounding-box extent (or @code(2.0) when bounding boxes are empty).
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInZigzagBetweenEndpoints(
      const LateralOffset: Single = 0.0; const OrientMode: Integer = 0): Boolean;

    { Equalize / normalize the world-space bounding-box dimensions of all top-level
      selected transforms (@code(SelectedCount >= 2)) that have non-empty bounding
      boxes to their shared arithmetic mean:
      - When @code(PreserveAspectRatio) is @true (default), uniformly scales each
        selected transform's @code(Scale) so its world bounding-box diagonal length
        equals the average diagonal length across the selection.
      - When @code(PreserveAspectRatio) is @false, scales each transform's X, Y, and Z
        @code(Scale) components independently so every selected transform's world
        bounding-box size matches the average $(S_X, S_Y, S_Z)$ across the selection.
      Returns @true if at least one selected transform was modified. }
    function NormalizeSelectedSizes(
      const PreserveAspectRatio: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D Lissajous / figure-8 / lemniscate curve around the current selection pivot
      in the XZ horizontal plane with optional Y-axis harmonic wave oscillation:
      $x(\theta) = C_x + R_x \sin(\omega_x \theta)$,
      $y(\theta) = C_y + H_y \cos(\omega_x \theta)$,
      $z(\theta) = C_z + R_z \sin(\omega_z \theta)$
      for $\theta_i = \frac(2\pi i)(N)$.
      With default @code(FreqX = 1.0) and @code(FreqZ = 2.0), this forms a classic
      figure-8 / Gerono lemniscate loop; other frequency ratios produce general
      3D Lissajous knots and harmonic orbits.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the curve center
      - @code(2): orient forward along the 3D Lissajous curve tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInLissajous(
      const RadiusX, RadiusZ: Single;
      const FreqX: Single = 1.0; const FreqZ: Single = 2.0;
      const VerticalAmplitude: Single = 0.0;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D catenary / hanging cable / suspension chain curve between @code(StartWorldPos)
      and @code(EndWorldPos), sagging along the world $-Y$ axis by @code(SagDepth) at
      the midpoint using a normalized hyperbolic cosine profile:
      $S(u) = \frac(\cosh(k) - \cosh(k u))(\cosh(k) - 1)$ for $u = 2t - 1 \in [-1, 1]$
      and $k = 1.5$, so the endpoints match @code(StartWorldPos) and @code(EndWorldPos)
      exactly while the midpoint ($t = 0.5, u = 0$) drops by @code(SagDepth).
      When @code(OrientAlongCurve) is @true, each transform is oriented along the
      instantaneous 3D catenary tangent vector.
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCatenary(
      const StartWorldPos, EndWorldPos: TVector3;
      const SagDepth: Single;
      const OrientAlongCurve: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D catenary / hanging cable curve between the first selected transform
      (@code(Selected[0])) and the last selected transform (@code(Selected[N-1])).
      When @code(SagDepth = 0), auto-computes a natural sag equal to $25\%$ of the
      chord distance between endpoints (or @code(2.0) when endpoints coincide).
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCatenaryBetweenEndpoints(
      const SagDepth: Single = 0.0;
      const OrientAlongCurve: Boolean = false): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 1))
      orthogonally onto the 3D line connecting @code(LineStartWorldPos) and
      @code(LineEndWorldPos):
      $P'_i = P_0 + t_i (P_1 - P_0)$ where
      $t_i = \frac((P_i - P_0) \cdot (P_1 - P_0))(\|P_1 - P_0\|^2)$.
      Unlike @link(ArrangeSelectedOnLine) which spaces items uniformly along the
      chord, orthogonal projection preserves each object's existing longitudinal
      spacing along the axis while eliminating lateral and vertical drift.
      When @code(ClampToSegment) is @true, $t_i$ is clamped to $[0, 1]$ so no
      transform is projected outside the segment endpoints.
      When @code(OrientAlongLine) is @true, each transform is also oriented to look
      along the line direction from @code(LineStartWorldPos) toward @code(LineEndWorldPos).
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoLine(
      const LineStartWorldPos, LineEndWorldPos: TVector3;
      const ClampToSegment: Boolean = false;
      const OrientAlongLine: Boolean = false): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 3), or
      @code(SelectedCount >= 2) when @code(OrientAlongLine) is @true) orthogonally
      onto the 3D line connecting the first selected transform (@code(Selected[0]))
      and the last selected transform (@code(Selected[N-1])).
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoLineBetweenEndpoints(
      const ClampToSegment: Boolean = false;
      const OrientAlongLine: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along the
      perimeter edges of a regular $M$-sided polygon (@code(InnerRadius <= 0)) or an
      alternating $2M$-vertex star polygon (@code(InnerRadius > 0)) in the horizontal
      XZ plane around the active selection pivot.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the polygon center
      - @code(2): orient forward along the active polygon edge direction
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInPolygon(
      const Sides: Integer;
      const OuterRadius: Single;
      const InnerRadius: Single = 0.0;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      multi-turn 3D logarithmic / equiangular spiral vortex (@code(Logarithmic = true):
      $r(t) = R_(\text(start)) \cdot (R_(\text(end)) / R_(\text(start)))^t$) or
      Archimedean spiral (@code(Logarithmic = false):
      $r(t) = R_(\text(start)) + (R_(\text(end)) - R_(\text(start))) \cdot t$) around
      the active selection pivot over @code(Turns) revolutions and @code(HeightSpan)
      vertical rise.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the vortex center
      - @code(2): orient forward along the 3D spiral tangent vector
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSpiralVortex(
      const StartRadius, EndRadius: Single;
      const Turns: Single = 2.0;
      const HeightSpan: Single = 0.0;
      const Logarithmic: Boolean = true;
      const OrientMode: Integer = 0): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 1))
      orthogonally onto the 3D plane passing through @code(PlanePoint) with unit
      normal @code(PlaneNormal):
      $P'_i = P_i - ((P_i - P_0) \cdot \hat(n)) \hat(n)$.
      When @code(AlignUpToNormal) is @true, each transform's world $+Y$ Up axis is
      also aligned to @code(PlaneNormal) while preserving its forward direction
      projected onto the plane.
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoPlane(
      const PlanePoint, PlaneNormal: TVector3;
      const AlignUpToNormal: Boolean = false): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 3))
      orthogonally onto the 3D plane defined by the first (@code(Selected[0])),
      middle (@code(Selected[N div 2])), and last (@code(Selected[N-1])) selected
      transforms (falling back to the horizontal XZ plane at @code(Selected[0]) when
      the three reference points are collinear or @code(SelectedCount = 2)).
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoPlaneThreePoints(
      const AlignUpToNormal: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      parametric 3D (p, q) torus knot (such as the (2, 3) trefoil knot or (3, 2)
      cinquefoil knot) around the active selection pivot:
      $r(\theta) = R + r_(tube) \cos(q \theta)$,
      $x(\theta) = C_x + r(\theta) \cos(p \theta)$,
      $y(\theta) = C_y + r_(tube) \sin(q \theta)$,
      $z(\theta) = C_z + r(\theta) \sin(p \theta)$
      for $\theta_i = 2\pi i / N$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient outward along the torus tube normal from the core ring
      - @code(2): orient forward along the 3D torus knot tangent vector
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInTorusKnot(
      const MajorRadius, TubeRadius: Single;
      const KnotP: Integer = 2; const KnotQ: Integer = 3;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) into
      concentric circular amphitheater / stadium rings around the active selection
      pivot, where ring $k \ge 0$ has radius $R_k = R_0 + k \cdot \Delta R$,
      elevation $Y_k = C_y + k \cdot \Delta Y$, and capacity
      $M_k = \max(1, \text(BaseRingCount) \cdot (k + 1))$ (distributing the final
      partial ring evenly around the full $2\pi$ circumference).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the amphitheater center
      - @code(2): orient horizontally outward from the amphitheater center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInConcentricRings(
      const FirstRingRadius, RingSpacing, RingRiseY: Single;
      const BaseRingCount: Integer = 6;
      const OrientMode: Integer = 0): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 2))
      radially from the active selection pivot onto a 3D sphere of @code(Radius)
      (auto-computing the average 3D distance from the pivot when @code(Radius <= 0))
      while preserving each transform's existing angular direction from the pivot.
      When @code(OrientOutward) is @true, each transform is also oriented radially
      outward from the sphere center.
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoSphere(
      const Radius: Single = 0.0;
      const OrientOutward: Boolean = false): Boolean;

    { Project all top-level selected transforms (@code(SelectedCount >= 2))
      horizontally from the active selection pivot onto a vertical cylinder of
      @code(Radius) (auto-computing the average horizontal XZ distance from the
      pivot when @code(Radius <= 0)) while preserving each transform's existing
      horizontal azimuth angle and world Y elevation.
      When @code(OrientOutward) is @true, each transform is also oriented
      horizontally outward from the cylinder axis.
      Returns @true if at least one selected transform was modified. }
    function ProjectSelectedOntoCylinder(
      const Radius: Single = 0.0;
      const OrientOutward: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) evenly
      over a 3D vertical cylindrical shell / tower wall around the active selection
      pivot using a 2D cylindrical Fibonacci golden-angle lattice:
      $\theta_i = i \cdot \phi_(golden)$,
      $y_i = C_y + (i / (N - 1) - 0.5) \cdot \text(HeightSpan)$,
      $x_i = C_x + R \cos(\theta_i), \quad z_i = C_z + R \sin(\theta_i)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the central cylinder axis
      - @code(2): orient horizontally outward away from the cylinder wall
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnCylinder(
      const Radius: Single;
      const HeightSpan: Single = 10.0;
      const OrientMode: Integer = 2): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) into a
      stepped 3D square pyramid / ziggurat centered horizontally at the active
      selection pivot, where tier $L \ge 0$ (from top apex $L = 0$ down to base
      $L = K - 1$) forms an $(L + 1) \times (L + 1)$ horizontal grid with cell
      spacing @code(BaseSpacingXZ) and vertical elevation
      $Y_L = C_y + (K - 1 - L) \cdot \text(LayerRiseY)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally outward from the pyramid center
      - @code(2): orient horizontally inward toward the pyramid center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInPyramid(
      const BaseSpacingXZ, LayerRiseY: Single;
      const OrientMode: Integer = 0): Boolean;

    { Clamp all top-level selected transforms (@code(SelectedCount >= 1)) so their
      world positions (@code(UseObjectBounds = false)) or their entire world-space
      axis-aligned bounding boxes (@code(UseObjectBounds = true)) lie within
      the 3D axis-aligned box defined by @code(BoxMin) and @code(BoxMax).
      Returns @true if at least one selected transform was modified. }
    function ClampSelectedToBox(const BoxMin, BoxMax: TVector3;
      const UseObjectBounds: Boolean = true): Boolean;

    { Clamp all secondary top-level selected transforms (@code(Selected[1..N-1]))
      so their world positions (@code(UseObjectBounds = false)) or their entire
      world-space bounding boxes (@code(UseObjectBounds = true)) lie within the
      world bounding box of the primary selected transform (@code(Selected[0])).
      Returns @true if at least one selected transform was modified. }
    function ClampSelectedToPrimaryBounds(
      const UseObjectBounds: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) evenly
      over a 3D conical or frustum/funnel shell around the active selection pivot
      using a conical Fibonacci golden-angle spiral lattice:
      $t_i = i / (N - 1)$,
      $r_i = R_(\text(base)) + (R_(\text(top)) - R_(\text(base))) \cdot t_i$,
      $\theta_i = i \cdot \phi_(golden)$,
      $x_i = C_x + r_i \cos(\theta_i), \quad y_i = C_y + (t_i - 0.5) \cdot \text(HeightSpan), \quad z_i = C_z + r_i \sin(\theta_i)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the cone axis
      - @code(2): orient outward along the 3D conical surface normal
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnCone(
      const BaseRadius: Single;
      const TopRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) in a
      2D pointy-top hexagonal / honeycomb lattice on the horizontal XZ plane
      centered at the active selection pivot, where every adjacent cell neighbor
      in all 6 hexagonal directions is equidistant at $\sqrt(3) \cdot \text(CellRadius)$
      ($\Delta X = \sqrt(3) R$, $\Delta Z = 1.5 R$, odd rows staggered by $+0.5 \Delta X$).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): cycle 6-fold hexagonal symmetry yaw ($60^\circ \cdot (i \bmod 6)$)
      - @code(2): orient horizontally outward from the honeycomb center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInHexGrid(
      const Columns: Integer = 0;
      const CellRadius: Single = 0.0;
      const OrientMode: Integer = 0): Boolean;

    { Push all top-level selected transforms (@code(SelectedCount >= 1)) whose
      world positions (@code(UseObjectBounds = false)) or world-space bounding
      boxes (@code(UseObjectBounds = true)) penetrate the 3D axis-aligned box
      @code([BoxMin, BoxMax]) outward to the nearest face of the exclusion box
      along the minimum-penetration axis.
      Returns @true if at least one selected transform was modified. }
    function PushSelectedOutsideBox(const BoxMin, BoxMax: TVector3;
      const UseObjectBounds: Boolean = true): Boolean;

    { Push all secondary top-level selected transforms (@code(Selected[1..N-1]))
      whose world positions (@code(UseObjectBounds = false)) or world-space
      bounding boxes (@code(UseObjectBounds = true)) penetrate the world bounding
      box of the primary selected transform (@code(Selected[0])) outward to the
      nearest face of the primary bounding box.
      Returns @true if at least one selected transform was modified. }
    function PushSelectedOutsidePrimaryBounds(
      const UseObjectBounds: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along the
      12 outer wireframe edges and 8 corner vertices of a 3D box with half-extents
      @code(HalfExtents) around the active selection pivot (@code(ShellMode = false)),
      or over the outer 6 boundary faces of a hollow cubic lattice (@code(ShellMode = true)).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient outward from the cube center
      - @code(2): orient inward toward the cube center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnCubeFrame(
      const HalfExtents: TVector3;
      const ShellMode: Boolean = false;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) in a
      3D paraboloid dish / bowl / crater using a sunflower golden-angle Phyllotaxis
      spiral centered at the active selection pivot:
      $u_i = (i + 0.5) / N$,
      $r_i = R \sqrt(u_i)$,
      $\theta_i = i \cdot \phi_(golden)$,
      $x_i = C_x + r_i \cos(\theta_i), \quad y_i = C_y + D_y (u_i - 0.5), \quad z_i = C_z + r_i \sin(\theta_i)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient along the 3D paraboloid surface normal (concave inward when $D_y > 0$)
      - @code(2): orient horizontally inward toward the central vertical axis
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInParaboloidBowl(
      const RimRadius: Single = 0.0;
      const DepthY: Single = 5.0;
      const OrientMode: Integer = 0): Boolean;

    { Snap / project all top-level selected transforms (@code(SelectedCount >= 1))
      onto the nearest of the 6 outer faces ($\pm X, \pm Y, \pm Z$) of the 3D
      axis-aligned box @code([BoxMin, BoxMax]).
      Each transform's two tangential coordinates are clamped to the box face bounds,
      while its normal coordinate is snapped to the nearest face (offset outward by
      the transform's own half-extent along that face normal when @code(FlushOutside = true)).
      When @code(OrientOutward = true), each transform is also rotated to face along
      the snapped box face's outward normal.
      Returns @true if at least one selected transform was modified. }
    function SnapSelectedToBoxSurface(const BoxMin, BoxMax: TVector3;
      const FlushOutside: Boolean = true;
      const OrientOutward: Boolean = false): Boolean;

    { Snap / project all secondary top-level selected transforms (@code(Selected[1..N-1]))
      onto the nearest of the 6 outer faces of the primary selected transform's
      (@code(Selected[0])) world bounding box.
      Returns @true if at least one selected transform was modified. }
    function SnapSelectedToPrimaryBoundsSurface(
      const FlushOutside: Boolean = true;
      const OrientOutward: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) along a
      3D polar Rose / Rhodonea petal curve centered at the active selection pivot:
      $\theta_i = \frac(2\pi i)(N), \quad r(\theta_i) = R \cos(k \theta_i)$,
      $x_i = C_x + r(\theta_i)\cos(\theta_i), \quad y_i = C_y + H_y \sin(k \theta_i), \quad z_i = C_z + r(\theta_i)\sin(\theta_i)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the rose center
      - @code(2): orient forward along the 3D rose petal tangent vector
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInRoseCurve(
      const OuterRadius: Single = 0.0;
      const PetalsK: Single = 2.0;
      const VerticalWaveY: Single = 0.0;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2)) over a
      triaxial 3D ellipsoid or dome with semi-axes @code(Radii) $(R_x, R_y, R_z)$
      centered at the active selection pivot using a Fibonacci golden-angle
      spherical lattice scaled to $(R_x, R_y, R_z)$.
      When @code(UpperHemisphereOnly = true), places items over the upper dome ($y \ge C_y$).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient outward along the analytic 3D ellipsoid surface normal
        $\mathbf(N)_i \propto (s_(ix)/R_x, s_(iy)/R_y, s_(iz)/R_z)$
      - @code(2): orient inward toward the ellipsoid center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnEllipsoid(
      const Radii: TVector3;
      const UpperHemisphereOnly: Boolean = false;
      const OrientMode: Integer = 0): Boolean;

    { Apply a linear 3D spatial shear / skew transformation across all top-level
      selected transforms (@code(SelectedCount >= 2)) relative to the active
      selection pivot $\mathbf(C)$:
      $P'_(\text(ShearAxis)) = P_(\text(ShearAxis)) + \text(ShearFactor) \cdot (P_(\text(ReferenceAxis)) - C_(\text(ReferenceAxis)))$.
      When @code(TiltOrientation = true), also tilts each selected transform's
      orientation by $\arctan(\text(ShearFactor))$ from @code(ReferenceAxis)
      toward @code(ShearAxis).
      Returns @true if at least one selected transform was modified. }
    function ShearSelected(
      const ShearAxis, ReferenceAxis: T3DAxis;
      const ShearFactor: Single;
      const TiltOrientation: Boolean = false): Boolean;

    { Apply a 3D helical twist deformation around @code(TwistAxis) passing
      through the active selection pivot $\mathbf(C)$ across all top-level
      selected transforms (@code(SelectedCount >= 2)).
      Each transform is rotated around @code(TwistAxis) by an angle linearly
      interpolated from $-\text(TotalAngleRad)/2$ at the minimum coordinate
      along @code(TwistAxis) to $+\text(TotalAngleRad)/2$ at the maximum
      coordinate along @code(TwistAxis) (or by selection index if all items
      share the same coordinate along @code(TwistAxis)).
      When @code(RotateOrientations = true), also twists each transform's
      orientation around @code(TwistAxis) by the same angle.
      Returns @true if at least one selected transform was modified. }
    function TwistSelected(
      const TwistAxis: T3DAxis;
      const TotalAngleRad: Single;
      const RotateOrientations: Boolean = true): Boolean;

    { Apply a linear 3D spatial taper (pinch / flare) deformation along
      @code(TaperAxis) across all top-level selected transforms
      (@code(SelectedCount >= 2)) relative to the active selection pivot $\mathbf(C)$.
      For each transform with normalized position $t_i \in [0, 1]$ from the
      minimum to maximum coordinate along @code(TaperAxis), scales its two
      perpendicular world offsets from $\mathbf(C)$ by
      $s_i = \operatorname(Lerp)(t_i, 1.0, \text(TopScaleFactor))$.
      When @code(ScaleObjects = true), also scales each transform's local
      @code(Scale) along the two perpendicular axes by $s_i$.
      Returns @true if at least one selected transform was modified. }
    function TaperSelected(
      const TaperAxis: T3DAxis;
      const TopScaleFactor: Single;
      const ScaleObjects: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a continuous 3D pole-to-pole spherical spiral curve on a sphere
      of radius @code(Radius) centered at the active selection pivot $\mathbf(C)$
      with @code(Turns) full revolutions from bottom pole ($y = -R$) to top
      pole ($y = +R$).
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient radially outward from the sphere center
      - @code(2): orient along the analytical 3D spherical spiral tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSphericalSpiral(
      const Radius, Turns: Single;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      around a 3D Superellipse (Lamé curve / Squircle / Astroid star) on the
      horizontal XZ plane centered at the active selection pivot $\mathbf(C)$:
      $x(\theta) = C_x + R_x \operatorname(sgn)(\cos\theta)|\cos\theta|^(2/n)$,
      $z(\theta) = C_z + R_z \operatorname(sgn)(\sin\theta)|\sin\theta|^(2/n)$.
      - @code(ExponentN = 0.6667) ($p = 3$): 4-cusped Astroid star
      - @code(ExponentN = 1.0) ($p = 2$): diamond / rhombus
      - @code(ExponentN = 2.0) ($p = 1$): standard ellipse
      - @code(ExponentN = 4.0) ($p = 0.5$): rounded squircle stadium
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the center
      - @code(2): orient horizontally outward from the center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSuperellipse(
      const RadiusX, RadiusZ, ExponentN: Single;
      const OrientMode: Integer = 0): Boolean;

    { Apply a 3D circular arc bend deformation across all top-level selected
      transforms (@code(SelectedCount >= 2)) along @code(SpineAxis) toward
      @code(BendDirAxis) by a total arc angle of @code(TotalAngleRad) radians
      centered at the active selection pivot $\mathbf(C)$:
      - Radius of curvature $R = \text(Span) / \text(TotalAngleRad)$
      - Bend angle $\theta_i = ((P_(i,\text(Spine)) - C_(\text(Spine))) / \text(Span)) \cdot \text(TotalAngleRad)$
      - Effective radial distance $r_i = R - (P_(i,\text(BendDir)) - C_(\text(BendDir)))$
      - $P'_(i,\text(Spine)) = C_(\text(Spine)) + r_i \sin(\theta_i)$
      - $P'_(i,\text(BendDir)) = C_(\text(BendDir)) + R - r_i \cos(\theta_i)$
      When @code(RotateOrientations = true), also rotates each transform's
      orientation by $\theta_i$ from @code(SpineAxis) toward @code(BendDirAxis).
      Returns @true if at least one selected transform was modified. }
    function BendSelected(
      const SpineAxis, BendDirAxis: T3DAxis;
      const TotalAngleRad: Single;
      const RotateOrientations: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Viviani's curve (spherical figure-8 window formed by the
      intersection of a sphere of radius @code(Radius) and a tangent cylinder)
      centered at the active selection pivot $\mathbf(C)$:
      $\theta_i = \frac(2\pi i)(N)$,
      $x(\theta_i) = C_x + R \cos^2(\theta_i)$,
      $y(\theta_i) = C_y + R \sin(\theta_i)$,
      $z(\theta_i) = C_z + R \sin(\theta_i)\cos(\theta_i)$.
      Every placed point lies on the sphere of radius $R$ centered at $\mathbf(C)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient radially outward along the sphere surface normal
      - @code(2): orient forward along the analytical 3D Viviani curve tangent
        $\mathbf(T)(\theta_i) \propto (-\sin(2\theta_i), \cos(\theta_i), \cos(2\theta_i))$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInVivianiCurve(
      const Radius: Single = 0.0;
      const OrientMode: Integer = 0): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Hypotrochoid (@code(Epitrochoid = false)) or Epitrochoid
      (@code(Epitrochoid = true)) Spirograph gear curve on the horizontal XZ
      plane centered at the active selection pivot $\mathbf(C)$:
      - Hypotrochoid:
        $x(\theta) = C_x + (R - r)\cos\theta + d\cos\left(\frac(R - r)(r)\theta\right)$,
        $z(\theta) = C_z + (R - r)\sin\theta - d\sin\left(\frac(R - r)(r)\theta\right)$
      - Epitrochoid:
        $x(\theta) = C_x + (R + r)\cos\theta - d\cos\left(\frac(R + r)(r)\theta\right)$,
        $z(\theta) = C_z + (R + r)\sin\theta - d\sin\left(\frac(R + r)(r)\theta\right)$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward the spirograph center
      - @code(2): orient forward along the analytical spirograph tangent vector
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInSpirograph(
      const FixedRadiusR, RollingRadiusSmallR, PenOffsetD: Single;
      const Epitrochoid: Boolean = false;
      const OrientMode: Integer = 0): Boolean;

    { Morph / deform all top-level selected transforms (@code(SelectedCount >= 2))
      toward or away from a 3D sphere of radius @code(TargetRadius) centered at the
      active selection pivot $\mathbf(C)$ by blending factor @code(StrengthFactor):
      - When @code(TargetRadius <= 0), auto-computes the average 3D distance $R$
        from $\mathbf(C)$ across the selected transforms.
      - Each transform at distance $d_i = \|\mathbf(P)_i - \mathbf(C)\|$ is moved to
        radial distance $d'_i = \operatorname(Lerp)(\text(StrengthFactor), d_i, R)$
        along its radial direction from $\mathbf(C)$:
        - @code(StrengthFactor = 0.0): no change
        - @code(StrengthFactor = 0.5): 50% spherical bulge / roundness
        - @code(StrengthFactor = 1.0): 100% spherical projection onto radius $R$
        - @code(StrengthFactor < 0.0): pinch / exaggerate non-spherical corners
      - When @code(OrientRadially = true), also rotates each transform to face
        radially outward from $\mathbf(C)$.
      Returns @true if at least one selected transform was modified. }
    function SpherifySelected(
      const TargetRadius: Single;
      const StrengthFactor: Single = 0.5;
      const OrientRadially: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Möbius Strip / Twisted Ribbon of major radius @code(MajorRadius)
      and half-width @code(StripHalfWidth) with @code(HalfTwists) half-twists
      (default @code(1) for a classic single-sided Möbius strip, @code(2) for a
      full-twist ribbon) centered at the active selection pivot $\mathbf(C)$:
      $u_i = \frac(2\pi i)(N), \quad \alpha_i = \text(HalfTwists) \cdot \frac(u_i)(2), \quad v_i = (-1)^i W$,
      $x_i = C_x + (R + v_i \cos\alpha_i)\cos u_i$,
      $y_i = C_y + v_i \sin\alpha_i$,
      $z_i = C_z + (R + v_i \cos\alpha_i)\sin u_i$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient Up along the local twisted Möbius strip normal and
        forward along the ribbon centerline tangent
      - @code(2): orient horizontally inward toward the central axis
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInMobiusStrip(
      const MajorRadius, StripHalfWidth: Single;
      const HalfTwists: Integer = 1;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Parametric Heart Curve (@code(HeartShape = true)) or Cardioid
      Curve (@code(HeartShape = false)) on the horizontal XZ plane centered at
      the active selection pivot $\mathbf(C)$ with optional vertical wave
      elevation @code(VerticalWave):
      - Heart (@code(HeartShape = true)):
        $x(t) = C_x + S \sin^3 t$,
        $z(t) = C_z - S \cdot \frac(13\cos t - 5\cos 2t - 2\cos 3t - \cos 4t)(16)$
      - Cardioid (@code(HeartShape = false)):
        $r(t) = 0.5 S (1 - \sin t), \quad x(t) = C_x + r(t)\cos t, \quad z(t) = C_z + r(t)\sin t$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward $\mathbf(C)$
      - @code(2): orient horizontally outward away from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCardioidOrHeart(
      const SizeScale: Single;
      const HeartShape: Boolean = true;
      const VerticalWave: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Apply a concentric 3D radial ripple / water-drop wave deformation across all
      top-level selected transforms (@code(SelectedCount >= 2)) around the active
      selection pivot $\mathbf(C)$:
      - Horizontal radial distance $r_i = \sqrt((P_(i,x) - C_x)^2 + (P_(i,z) - C_z)^2)$
      - Wave number $k = 2\pi / \max(0.01, \text(Wavelength))$
      - Vertical wave displacement:
        $\Delta y_i = \text(Amplitude) \cdot e^(-\max(0, \text(DecayRate)) \cdot r_i) \cdot \cos(k r_i + \text(PhaseRad))$
      - When @code(TiltNormals = true), tilts each transform's world $+Y$ Up axis
        to match the analytical ripple surface normal
        $\mathbf(N)_i = \operatorname(Normalize)(-\frac(\partial y)(\partial r)\frac(\Delta x_i)(r_i), 1, -\frac(\partial y)(\partial r)\frac(\Delta z_i)(r_i))$.
      Returns @true if at least one selected transform was modified. }
    function RippleSelected(
      const Amplitude, Wavelength: Single;
      const PhaseRad: Single = 0.0;
      const DecayRate: Single = 0.0;
      const TiltNormals: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Lemniscate of Bernoulli (classic $\infty$ infinity loop /
      figure-8 overpass track) centered at the active selection pivot $\mathbf(C)$:
      $t_i = \frac(2\pi i)(N)$,
      $x(t_i) = C_x + \frac(a \cos t_i)(1 + \sin^2 t_i)$,
      $z(t_i) = C_z + \frac(a \sin t_i \cos t_i)(1 + \sin^2 t_i)$,
      $y(t_i) = C_y + H \sin t_i$,
      where $a = \text(HalfWidthA)$ (auto-computed when $\le 0$) is the half-width
      of the infinity lobes and $H = \text(VerticalBridgeLift)$ optionally lifts
      one crossing pass over the other at the central origin.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D lemniscate curve tangent
      - @code(2): orient horizontally inward toward $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInLemniscate(
      const HalfWidthA: Single = 0.0;
      const VerticalBridgeLift: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a continuous 3D Toroidal Solenoid / Helical Coil winding
      @code(CoilWindings) times around a torus of major radius @code(MajorRadius)
      and minor tube radius @code(MinorRadius) centered at the active selection
      pivot $\mathbf(C)$:
      $u_i = \frac(2\pi i)(N), \quad v_i = \text(CoilWindings) \cdot u_i$,
      $x_i = C_x + (R + r\cos v_i)\cos u_i$,
      $y_i = C_y + r\sin v_i$,
      $z_i = C_z + (R + r\cos v_i)\sin u_i$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D solenoid coil tangent
        with outward tube normal as Up
      - @code(2): orient radially outward from the torus tube centerline
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInTorusHelix(
      const MajorRadius: Single = 0.0;
      const MinorRadius: Single = 0.0;
      const CoilWindings: Single = 6.0;
      const OrientMode: Integer = 1): Boolean;

    { Apply a volume-preserving 3D squash & stretch deformation along @code(Axis)
      across all top-level selected transforms (@code(SelectedCount >= 1))
      by @code(StretchFactor) ($> 0$, clamped to $\ge 0.05$):
      - Longitudinal scale factor along @code(Axis): $s_\parallel = \text(StretchFactor)$
      - Cross-sectional scale factor along the two perpendicular axes:
        $s_\perp = \frac(1)(\sqrt(\text(StretchFactor)))$ so $s_\parallel \cdot s_\perp^2 = 1$.
      - When @code(AnchorAtBase = true) and 2+ transforms are selected, anchors
        the longitudinal stretch/squash at the minimum coordinate along @code(Axis)
        so grounded props remain planted at their base; otherwise anchors at the
        active selection pivot $\mathbf(C)$.
      - When @code(ScaleObjects = true), also multiplies each transform's local
        @code(Scale) by the volume-preserving factors $(s_\parallel, s_\perp, s_\perp)$.
      Returns @true if at least one selected transform was modified. }
    function VolumeSquashStretchSelected(
      const Axis: T3DAxis;
      const StretchFactor: Single;
      const AnchorAtBase: Boolean = true;
      const ScaleObjects: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Temple H. Fay's 3D Parametric Butterfly Curve centered at the active
      selection pivot $\mathbf(C)$:
      $t_i = \frac(2\pi i)(N)$,
      $r(t_i) = e^(\sin t_i) - 2\cos(4 t_i) + \sin^5\!\left(\frac(2 t_i - \pi)(24)\right)$,
      $x(t_i) = C_x + S \cdot r(t_i)\cos t_i$,
      $z(t_i) = C_z + S \cdot r(t_i)\sin t_i$,
      $y(t_i) = C_y + \text(WingFlapHeight) \cdot |\cos t_i|$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient horizontally inward toward $\mathbf(C)$
      - @code(2): orient horizontally outward away from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInButterflyCurve(
      const SizeScale: Single = 0.0;
      const WingFlapHeight: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Clélie Curve (spherical rosette / polar satellite orbit on a
      sphere of radius @code(Radius) where latitude $\phi = m \theta$) centered
      at the active selection pivot $\mathbf(C)$:
      $\theta_i = \frac(2\pi i)(N), \quad \phi_i = m \theta_i$,
      $x_i = C_x + R \cos\phi_i \cos\theta_i$,
      $y_i = C_y + R \sin\phi_i$,
      $z_i = C_z + R \cos\phi_i \sin\theta_i$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward radially outward along the sphere surface normal
        with analytical Clélie tangent as Up
      - @code(2): orient forward along the analytical 3D Clélie curve tangent
        with outward sphere surface normal as Up
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInClelieCurve(
      const Radius: Single = 0.0;
      const PetalRatioM: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Apply a 3D radial vortex / swirl deformation around @code(Axis) passing
      through the active selection pivot $\mathbf(C)$ across all top-level
      selected transforms (@code(SelectedCount >= 2)).
      Each transform at radial distance $r_i$ from the swirl axis is rotated
      around @code(Axis) by a radially decaying angle:
      $$\theta_i = \text(MaxCenterAngleRad) \cdot \max\left(0, 1 - \frac(r_i)(R_(\text(falloff)))\right)$$
      so objects near the center ($r_i \to 0$) twist by the full @code(MaxCenterAngleRad)
      while objects at or beyond $R_(\text(falloff))$ remain stationary.
      When @code(FalloffRadius <= 0), automatically sets $R_(\text(falloff)) = 1.25 \max_i(r_i)$.
      When @code(RotateOrientations = true), also rotates each transform's world
      orientation around @code(Axis) by $\theta_i$.
      Returns @true if at least one selected transform was modified. }
    function SwirlSelected(
      const Axis: T3DAxis = 1;
      const MaxCenterAngleRad: Single = Pi;
      const FalloffRadius: Single = 0.0;
      const RotateOrientations: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Trefoil Knot ($3_1$, @code(FigureEightKnot = false)) or
      Figure-Eight / Listing's Knot ($4_1$, @code(FigureEightKnot = true))
      of outer horizontal radius @code(Radius) centered at the active selection
      pivot $\mathbf(C)$:
      - Trefoil Knot (@code(FigureEightKnot = false)):
        $x(t) = C_x + \frac(R)(3)(\sin t + 2\sin 2t)$,
        $y(t) = C_y - \frac(R)(3)\sin 3t$,
        $z(t) = C_z + \frac(R)(3)(\cos t - 2\cos 2t)$
      - Figure-Eight Knot (@code(FigureEightKnot = true)):
        $x(t) = C_x + \frac(R)(3)(2 + \cos 2t)\cos 3t$,
        $y(t) = C_y + \frac(R)(3)\sin 4t$,
        $z(t) = C_z + \frac(R)(3)(2 + \cos 2t)\sin 3t$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D knot curve tangent
      - @code(2): orient horizontally outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInKnotCurve(
      const Radius: Single = 0.0;
      const FigureEightKnot: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across concentric horizontal latitude rings of a 3D Geodesic / Upper-Hemisphere
      Dome of radius @code(Radius) ($y \in [C_y, C_y + R]$) centered at the active
      selection pivot $\mathbf(C)$:
      - Places @code(Selected[0]) at the dome apex $(C_x, C_y + R, C_z)$ and
        distributes the remaining items across @code(RingsCount) latitude tiers
        (auto-computed when @code(RingsCount <= 0)) with ring capacity proportional
        to $\sin\phi_r$ and half-step azimuth stagger on alternating rings.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): align each transform's $+Y$ Up axis with the outward dome normal
      - @code(2): orient forward radially inward toward the dome center $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInGeodesicDome(
      const Radius: Single = 0.0;
      const RingsCount: Integer = 0;
      const OrientMode: Integer = 1): Boolean;

    { Apply a 3D radial implode / explode / gravity-well displacement with
      Gaussian distance falloff around the active selection pivot $\mathbf(C)$
      across all top-level selected transforms (@code(SelectedCount >= 2)).
      Each transform at radial distance $d_i = \|\mathbf(P)_i - \mathbf(C)\|$ is
      radially displaced along $\hat(\mathbf(u))_i = (\mathbf(P)_i - \mathbf(C)) / d_i$
      to a new radial distance:
      $$d'_i = \max\left(0, d_i + \text(Strength) \cdot \exp\left(-\left(\frac(d_i)(R_(\text(falloff)))\right)^2\right)\right)$$
      where positive @code(Strength > 0) pushes objects outward (explode / shockwave)
      and negative @code(Strength < 0) pulls objects inward toward $\mathbf(C)$
      (gravity well / implode, clamped at $d'_i \ge 0$).
      When @code(FalloffRadius <= 0), automatically sets $R_(\text(falloff))$ to the
      average distance from $\mathbf(C)$ (fallback $5.0$).
      When @code(ScaleWithDisplacement = true), also uniformly scales each transform
      proportionally to the local radial falloff intensity.
      Returns @true if at least one selected transform was modified. }
    function RadialFalloffSelected(
      const Strength: Single = 3.0;
      const FalloffRadius: Single = 0.0;
      const ScaleWithDisplacement: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D $k$-cusped Hypocycloid (@code(Epicycloid = false), e.g. Deltoid
      $k=3$, Astroid $k=4$) or Epicycloid (@code(Epicycloid = true), e.g. Nephroid
      $k=2$, Ranunculoid $k=5$) of outer radius @code(Radius) in the horizontal
      XZ plane centered at the active selection pivot $\mathbf(C)$:
      - Hypocycloid (@code(Epicycloid = false)):
        $x(t) = C_x + \frac(R)(k)((k - 1)\cos t + \cos((k - 1)t))$,
        $z(t) = C_z + \frac(R)(k)((k - 1)\sin t - \sin((k - 1)t))$
      - Epicycloid (@code(Epicycloid = true)):
        $x(t) = C_x + \frac(R)(k + 2)((k + 1)\cos t - \cos((k + 1)t))$,
        $z(t) = C_z + \frac(R)(k + 2)((k + 1)\sin t - \sin((k + 1)t))$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical cycloid curve tangent
      - @code(2): orient horizontally outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCycloid(
      const Radius: Single = 0.0;
      const Cusps: Integer = 4;
      const Epicycloid: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across a 3D Hyperboloid of One Sheet (doubly-ruled cooling-tower / hourglass
      shell) centered at the active selection pivot $\mathbf(C)$ with waist radius
      @code(WaistRadius), vertical span @code(HeightSpan), and rim flare factor
      @code(FlareFactor):
      $$u_i = -1 + \frac(2i)(N - 1), \quad y_i = C_y + \frac(H)(2) u_i, \quad
        r_i = R_(\text(waist))\sqrt(1 + (\text(FlareFactor) \cdot u_i)^2)$$
      $$x_i = C_x + r_i \cos(i \cdot \phi_(\text(golden))), \quad
        z_i = C_z + r_i \sin(i \cdot \phi_(\text(golden)))$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the outward hyperboloid surface normal
      - @code(2): orient forward along the straight-line hyperboloid ruling generator
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnHyperboloid(
      const WaistRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const FlareFactor: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      toward a vertical 3D Cylinder (`CapsuleHemispheres = false`) or 3D Capsule /
      Pill shell with hemispherical end-caps (`CapsuleHemispheres = true`) of radius
      @code(TargetRadius) centered at the active selection pivot $\mathbf(C)$,
      blending each transform's world position from its original position toward
      the cylinder/capsule shell by @code(StrengthFactor) ($\in [0, 1]$).
      When @code(OrientRadially) is @true, each transform is also rotated to face
      outward along the cylinder or capsule surface normal.
      Returns @true if at least one selected transform was modified. }
    function CylindrifySelected(
      const TargetRadius: Single = 0.0;
      const StrengthFactor: Single = 1.0;
      const CapsuleHemispheres: Boolean = false;
      const OrientRadially: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Cassini Oval (pinched peanut / biconcave red-blood-cell / stadium loop)
      in the horizontal XZ plane around the active selection pivot $\mathbf(C)$:
      $$r(\theta) = a\sqrt(\max(0, \cos(2\theta) + \sqrt(\max(0, c^4 - \sin^2(2\theta))))), \quad
        c = \max(1.0001, \text(ShapeRatioBOverA))$$
      $$x(\theta) = C_x + r(\theta)\cos\theta, \quad
        z(\theta) = C_z + r(\theta)\sin\theta, \quad
        y(\theta) = C_y + \text(VerticalRimWave)\cos(2\theta)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D Cassini oval tangent
      - @code(2): orient forward inward toward the oval center $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCassiniOval(
      const FocusHalfDistA: Single = 0.0;
      const ShapeRatioBOverA: Single = 1.11803399;
      const VerticalRimWave: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across a 3D Catenoid Minimal Surface (soap-film waist / hyperbolic-cosine shell)
      centered at the active selection pivot $\mathbf(C)$ with waist radius
      @code(WaistRadius), vertical span @code(HeightSpan), and neck curvature
      @code(NeckCurvature):
      $$u_i = -1 + \frac(2i)(N - 1), \quad y_i = C_y + \frac(H)(2)u_i, \quad
        r_i = R_(\text(waist))\cosh(\kappa u_i), \quad
        \theta_i = i \cdot \phi_(\text(golden))$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the outward catenoid minimal-surface normal
      - @code(2): orient forward along the catenary meridian profile tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnCatenoid(
      const WaistRadius: Single = 0.0;
      const HeightSpan: Single = 8.0;
      const NeckCurvature: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      radially perpendicular to @code(Axis) ($0 = X, 1 = Y, 2 = Z$) around the
      active selection pivot $\mathbf(C)$ using a quadratic Barrel bulge
      (@code(BulgeFactor > 0)) or Pincushion / Corset waist pinch
      (@code(BulgeFactor < 0)):
      $$u_i = \text(Clamped)\left(\frac(P_(\text(axis),i) - C_(\text(axis)))(H_(\text(half))), -1, 1\right), \quad
        s(u_i) = \max\left(0.05, \; 1.0 + \text(BulgeFactor) \cdot (1.0 - u_i^2)\right)$$
      When @code(ScaleObjects) is @true, each transform's local @code(Scale)
      perpendicular to @code(Axis) is also multiplied by $s(u_i)$.
      Returns @true if at least one selected transform was modified. }
    function BarrelPincushionSelected(
      const Axis: Integer = 1;
      const BulgeFactor: Single = 0.5;
      const ScaleObjects: Boolean = false): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Spherical Hippopede (Eudoxus Kampyle / Horse-Fetter curve on a
      sphere of radius @code(Radius) centered at the active selection pivot $\mathbf(C)$):
      $$r_(xz)(t) = R\sqrt(\max(0, 1 - \lambda\sin^2 t)), \quad \lambda = \text(Clamped)(\text(PinchLambda), 0, 1)$$
      $$x(t) = C_x + r_(xz)(t)\cos t, \quad y(t) = C_y + R\sqrt(\lambda)\sin t, \quad z(t) = C_z + r_(xz)(t)\sin t$$
      Every point lies identically on the sphere $(x - C_x)^2 + (y - C_y)^2 + (z - C_z)^2 = R^2$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the outward sphere normal
      - @code(2): orient forward along the 3D Hippopede curve tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInHippopede(
      const Radius: Single = 0.0;
      const PinchLambda: Single = 0.64;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across a 3D Ruled Helicoid Minimal Surface (Archimedes screw / spiral ramp shell)
      centered at the active selection pivot $\mathbf(C)$ with outer blade radius
      @code(OuterRadius), vertical span @code(HeightSpan), and @code(Turns) revolutions:
      $$u_i = -1 + \frac(2i)(N - 1), \quad y_i = C_y + \frac(H)(2)u_i, \quad
        \theta_i = \pi \cdot \text(Turns) \cdot u_i, \quad s_i = (-1)^i R_(\text(outer))$$
      $$x_i = C_x + s_i \cos\theta_i, \quad z_i = C_z + s_i \sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical Helicoid minimal-surface normal $(c\sin\theta_i, R, -c\cos\theta_i)$
      - @code(2): orient forward along the straight horizontal Helicoid ruling $(\cos\theta_i, 0, \sin\theta_i)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnHelicoid(
      const OuterRadius: Single = 0.0;
      const HeightSpan: Single = 10.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      along @code(DisplaceAxis) ($0 = X, 1 = Y, 2 = Z$) as a sinusoidal wave
      function of their signed coordinate along @code(WaveAxis) ($0 = X, 1 = Y, 2 = Z$)
      relative to the active selection pivot $\mathbf(C)$:
      $$\phi_i = \frac(2\pi)(\lambda)(P_(\text(WaveAxis),i) - C_(\text(WaveAxis))) + \text(PhaseRad), \quad
        \Delta d_i = \text(Amplitude) \cdot \sin(\phi_i)$$
      When @code(OrientNormals) is @true, each transform's orientation is tilted
      to match the analytical wave tangent and normal vectors.
      Returns @true if at least one selected transform was modified. }
    function WaveDeformSelected(
      const WaveAxis: Integer = 0;
      const DisplaceAxis: Integer = 1;
      const Amplitude: Single = 2.0;
      const Wavelength: Single = 10.0;
      const PhaseRad: Single = 0.0;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across a 3D Enneper Minimal Surface saddle shell of order @code(OrderK) ($\ge 1$)
      centered at the active selection pivot $\mathbf(C)$:
      $$u_i = \frac(i)(N - 1), \quad r_i = R_(\max)\sqrt(u_i), \quad \theta_i = 2\pi u_i$$
      $$x_i = C_x + S\left(r_i\cos\theta_i - \frac(r_i^(2k+1))(2k+1)\cos((2k+1)\theta_i)\right)$$
      $$y_i = C_y + S\left(\frac(2)(k+1)r_i^(k+1)\cos((k+1)\theta_i)\right)$$
      $$z_i = C_z + S\left(-r_i\sin\theta_i - \frac(r_i^(2k+1))(2k+1)\sin((2k+1)\theta_i)\right)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact Gauss-map Enneper minimal-surface normal
      - @code(2): orient forward along the Enneper azimuthal surface tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnEnneperSurface(
      const ScaleRadius: Single = 0.0;
      const MaxR: Single = 1.15;
      const OrderK: Integer = 1;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      around a horizontal 3D Gear-Tooth / Castle Battlement Crenellation / Sawtooth
      Starburst ring centered at the active selection pivot $\mathbf(C)$ with
      pitch radius @code(PitchRadius), radial tooth modulation @code(ToothDepth),
      and @code(TeethCount) teeth:
      - When @code(SharpSawtooth) is @false (harmonic gear / crenellation profile):
        $r(\theta_i) = \max(0.05, R_(\text(pitch)) + D\cos(M\theta_i))$
      - When @code(SharpSawtooth) is @true (ratchet sawtooth starburst profile):
        $r(\theta_i) = \max(0.05, R_(\text(pitch)) + D(2\tau_i - 1))$ where $\tau_i = \text(Frac)(M i / N)$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the outward gear profile normal
      - @code(2): orient forward along the analytical gear rim tangent
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInGearWheel(
      const PitchRadius: Single = 0.0;
      const ToothDepth: Single = 2.0;
      const TeethCount: Integer = 6;
      const SharpSawtooth: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      using a 3D Hyperbolic Paraboloid / Pringle Saddle / Parabolic Dome
      curvature deformer along @code(DisplaceAxis) (@code(0)=X, @code(1)=Y, @code(2)=Z)
      across the two orthogonal span axes $(U, V)$ relative to the active selection pivot $\mathbf(C)$:
      $$\Delta d_i = K_u u_i^2 + K_v v_i^2, \quad u_i = \text(Clamped)\left(\frac(P_i[U] - C[U])(R_u), -1, 1\right), \quad v_i = \text(Clamped)\left(\frac(P_i[V] - C[V])(R_v), -1, 1\right)$$
      When $K_u \cdot K_v < 0$, produces a hyperbolic paraboloid (Pringle saddle roof);
      when $K_u, K_v < 0$, produces a parabolic dome; when $K_u, K_v > 0$, produces a parabolic dish/bowl;
      when $K_v = 0$, produces a parabolic barrel vault.
      When @code(OrientNormals) is @true, orients each transform using the analytical
      paraboloid surface tangent and normal vectors.
      Returns @true if at least one selected transform was modified. }
    function SaddleDomeDeformSelected(
      const DisplaceAxis: Integer = 1;
      const CurvatureU: Single = 3.0;
      const CurvatureV: Single = -3.0;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Figure-8 Klein Bottle Immersion Shell centered at the active
      selection pivot $\mathbf(C)$ with major radius @code(MajorRadius) ($R$),
      figure-8 lobe amplitude @code(LobeRadius) ($A$), and @code(Turns) ($W$)
      twist revolutions:
      $$u_i = \frac(2\pi i)(N), \quad v_i = \frac(2\pi W i)(N), \quad \rho_i = R + A\left(\cos\frac(u_i)(2)\sin v_i - \sin\frac(u_i)(2)\sin(2v_i)\right)$$
      $$x_i = C_x + \rho_i \cos u_i, \quad y_i = C_y + A\left(\sin\frac(u_i)(2)\sin v_i + \cos\frac(u_i)(2)\sin(2v_i)\right), \quad z_i = C_z + \rho_i \sin u_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical immersion curve tangent
      - @code(2): orient forward radially outward from the central $Y$ axis
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnKleinBottle(
      const MajorRadius: Single = 0.0;
      const LobeRadius: Single = 2.5;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Parabolic Fermat Spiral / Dual-Arm Barred Galaxy Pinwheel
      centered at the active selection pivot $\mathbf(C)$ with outer radius
      @code(OuterRadius) ($R_(\max)$), @code(Turns) ($W$) revolutions, and
      vertical rise @code(VerticalRise) ($H$):
      $$r_i = R_(\max)\sqrt(u_i), \quad \theta_i = 2\pi W u_i + \phi_i$$
      When @code(DualArmPinwheel) is @true, odd-indexed items receive phase
      offset $\phi_i = \pi$ to form a symmetric two-arm barred spiral galaxy.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical Fermat spiral tangent
      - @code(2): orient forward radially outward from the spiral center
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInFermatSpiral(
      const OuterRadius: Single = 0.0;
      const Turns: Single = 2.0;
      const VerticalRise: Single = 0.0;
      const DualArmPinwheel: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Project / blend all top-level selected transforms (@code(SelectedCount >= 2))
      onto a 3D Generalized $\ell_p$-Norm Octahedral Diamond / Superquadric Shell
      centered at the active selection pivot $\mathbf(C)$ with shell radius
      @code(Radius) ($R$) and norm exponent @code(ExponentP) ($p > 0$):
      $$\|\mathbf(d)_i\|_p = \left(|d_x|^p + |d_y|^p + |d_z|^p\right)^(1/p), \quad
        \mathbf(P)^(\text(target))_i = \mathbf(C) + \frac(R)(\|\mathbf(d)_i\|_p)\mathbf(d)_i$$
      - $p = 1.0$: 3D Octahedron / Diamond shell ($|x| + |y| + |z| = R$)
      - $p = 0.5$: 3D Astroidal Star-Octahedron shell
      - $p = 4.0$: 3D Rounded Cube Superquadric shell
      Blends each transform's world position by @code(Strength) $\in [0, 1]$.
      When @code(OrientNormals) is @true, orients each transform's forward axis
      along the analytical outward $\ell_p$ surface normal
      $\nabla \|\mathbf(d)\|_p^p \propto (\text(sgn)(d_x)|d_x|^(p-1), \text(sgn)(d_y)|d_y|^(p-1), \text(sgn)(d_z)|d_z|^(p-1))$.
      Returns @true if at least one selected transform was modified. }
    function OctahedralDeformSelected(
      const Radius: Single = 0.0;
      const ExponentP: Single = 1.0;
      const Strength: Single = 1.0;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across a 3D Ulisse Dini Pseudospherical Twisted Horn Surface centered at
      the active selection pivot $\mathbf(C)$ with radial scale @code(RadiusA) ($a$),
      helical pitch @code(PitchB) ($b$), and @code(Turns) ($W$) revolutions:
      $$t_i = \frac(i)(N - 1), \quad u_i = 2\pi W t_i, \quad v_i = \frac(\pi)(6) + \frac(\pi)(3)t_i$$
      $$x_i = C_x + a\cos u_i \sin v_i, \quad z_i = C_z + a\sin u_i \sin v_i, \quad
        y_i = C_y + a\left(\cos v_i + \ln\tan\frac(v_i)(2)\right) + b u_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D Dini spiral curve tangent
      - @code(2): orient forward horizontally outward from the central $Y$ axis
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnDiniSurface(
      const RadiusA: Single = 0.0;
      const PitchB: Single = 1.2;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Euler / Cornu Clothoid S-Curve Spiral centered at the active
      selection pivot $\mathbf(C)$ with scale length @code(ScaleLength) ($L$),
      maximum Fresnel parameter @code(MaxParamT) ($T_(\max)$), and vertical span
      @code(HeightSpan) ($H$):
      $$s_i = T_(\max)\left(\frac(2i)(N - 1) - 1\right), \quad
        C(s_i) = \int_0^(s_i)\cos\left(\frac(\pi)(2)\tau^2\right)d\tau, \quad
        S(s_i) = \int_0^(s_i)\sin\left(\frac(\pi)(2)\tau^2\right)d\tau$$
      $$x_i = C_x + L \cdot C(s_i), \quad y_i = C_y + H\left(\frac(i)(N - 1) - 0.5\right), \quad z_i = C_z + L \cdot S(s_i)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical Cornu tangent $(L\cos(\frac(\pi)(2)s_i^2), \frac(H)(2T_(\max)), L\sin(\frac(\pi)(2)s_i^2))$
      - @code(2): orient forward along the horizontal principal normal $(-\sin(\frac(\pi)(2)s_i^2), 0, \cos(\frac(\pi)(2)s_i^2))$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCornuSpiral(
      const ScaleLength: Single = 0.0;
      const MaxParamT: Single = 1.6;
      const HeightSpan: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      along the analytical gradient of a 3D Triply Periodic Minimal Surface
      (Schoen Gyroid when @code(SchwarzPMode = false), or Schwarz P Primitive
      Cubic Minimal Surface when @code(SchwarzPMode = true)) centered at the
      active selection pivot $\mathbf(C)$ with spatial period @code(Wavelength) ($\lambda$)
      and displacement @code(Amplitude) ($A$):
      - Schoen Gyroid (@code(SchwarzPMode = false)):
        $F(\mathbf(d)) = \sin(kx)\cos(ky) + \sin(ky)\cos(kz) + \sin(kz)\cos(kx)$
      - Schwarz P (@code(SchwarzPMode = true)):
        $F(\mathbf(d)) = \cos(kx) + \cos(ky) + \cos(kz)$
      where $k = 2\pi / \lambda$, displacing each transform by $A \cdot F(\mathbf(d)) \cdot \hat(\mathbf(g))$
      along the normalized spatial gradient $\hat(\mathbf(g)) = \nabla F / \|\nabla F\|$
      and optionally orienting its forward axis along $\hat(\mathbf(g))$ (@code(OrientNormals = true)).
      Returns @true if at least one selected transform was modified. }
    function GyroidDeformSelected(
      const Wavelength: Single = 0.0;
      const Amplitude: Single = 2.0;
      const SchwarzPMode: Boolean = false;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across Jakob Steiner's 3D Roman Projective Surface centered at the active
      selection pivot $\mathbf(C)$ with outer radius @code(Radius) ($R$) and
      azimuthal winding @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad u_i = \pi W t_i, \quad v_i = -\frac(\pi)(4) + \frac(\pi)(2)t_i$$
      $$x_i = C_x + \frac(R)(2)\sin(2u_i)\cos^2 v_i, \quad
        y_i = C_y + \frac(R)(2)\sin u_i \sin(2v_i), \quad
        z_i = C_z + \frac(R)(2)\cos u_i \sin(2v_i)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical Roman surface curve tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnRomanSurface(
      const Radius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Cochleoid Snail-Shell Spiral ($r(\theta) = A\frac(\sin\theta)(\theta)$)
      centered at the active selection pivot $\mathbf(C)$ with scale radius
      @code(ScaleRadius) ($A$), angular span @code(MaxAngleTurns) ($\Theta_(\max) = \pi W$),
      and vertical rise @code(HeightSpan) ($H$):
      - When @code(SymmetricDualLobe) is @false: $\theta_i = \Theta_(\max) t_i \in [0, \Theta_(\max)]$
      - When @code(SymmetricDualLobe) is @true: $\theta_i = \Theta_(\max)(2t_i - 1) \in [-\Theta_(\max), +\Theta_(\max)]$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical 3D Cochleoid tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCochleoid(
      const ScaleRadius: Single = 0.0;
      const MaxAngleTurns: Single = 2.0;
      const HeightSpan: Single = 0.0;
      const SymmetricDualLobe: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      vertically along +Y using Heinrich Scherk's doubly-periodic minimal surface
      centered at the active selection pivot $\mathbf(C)$ with spatial period
      @code(Wavelength) ($\lambda$) and vertical displacement @code(Amplitude) ($A$):
      - Scherk First Doubly-Periodic Saddle (@code(SaddleTowerMode = false)):
        $F(d_x, d_z) = \frac(1)(\ln 9)\ln\left(\frac(1 + 0.8\cos(kd_z))(1 + 0.8\cos(kd_x))\right) \in [-1, +1]$
      - Scherk Second Checkerboard Saddle Tower (@code(SaddleTowerMode = true)):
        $F(d_x, d_z) = \sin(kd_x)\sin(kd_z) \in [-1, +1]$
      where $k = 2\pi / \lambda$, displacing $Y_i \leftarrow Y_i + A \cdot F(d_x, d_z)$
      and optionally orienting each transform's forward axis along the exact
      analytical surface normal $\mathbf(N) = \text(Normalize)(-\partial_x Y, 1, -\partial_z Y)$
      (@code(OrientNormals = true)).
      Returns @true if at least one selected transform was modified. }
    function ScherkDeformSelected(
      const Wavelength: Single = 0.0;
      const Amplitude: Single = 2.0;
      const SaddleTowerMode: Boolean = false;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across Werner Boy's 3-Fold Projective Immersion Surface ($\mathbb(RP)^2$ in $\mathbb(R)^3$)
      centered at the active selection pivot $\mathbf(C)$ with outer scale radius
      @code(Radius) ($R$) and azimuthal winding @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad u_i = \pi W t_i, \quad v_i = \frac(\pi)(2)t_i, \quad D_i = 2 - \sqrt(2)\sin(3u_i)\sin(2v_i)$$
      $$x_i = C_x + R\frac(\sqrt(2)\cos^2 v_i \cos(2u_i) + \cos u_i \sin(2v_i))(D_i)$$
      $$y_i = C_y + R\left(\frac(3\cos^2 v_i)(D_i) - \frac(3)(4)\right), \quad
        z_i = C_z + R\frac(\sqrt(2)\cos^2 v_i \sin(2u_i) - \sin u_i \sin(2v_i))(D_i)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Boy surface trajectory tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnBoysSurface(
      const Radius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Sylvester Bicorn (Cocked-Hat) or De Sluse Piriform Teardrop
      quartic algebraic curve centered at the active selection pivot $\mathbf(C)$
      with scale radius @code(ScaleRadius) ($A$) and vertical crest modulation
      @code(CrestHeight) ($H$):
      - Sylvester Bicorn (@code(PiriformTeardrop = false)):
        $x_i = C_x + A\sin\theta_i, \; y_i = C_y + H\cos(2\theta_i), \; z_i = C_z + A\frac(\cos^2\theta_i(2 + \cos\theta_i))(3 + \sin^2\theta_i)$
      - Piriform Teardrop (@code(PiriformTeardrop = true)):
        $x_i = C_x + A\cos\theta_i, \; y_i = C_y + H\sin\theta_i, \; z_i = C_z + \frac(A)(2)\sin\theta_i(1 + \cos\theta_i)$
      where $\theta_i = 2\pi i / N$.
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the curve tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInBicornCurve(
      const ScaleRadius: Single = 0.0;
      const CrestHeight: Single = 0.0;
      const PiriformTeardrop: Boolean = false;
      const OrientMode: Integer = 1): Boolean;

    { Deform all top-level selected transforms (@code(SelectedCount >= 2))
      via 3D Inverse Stereographic Conformal Sphere Projection (Riemann Sphere
      Mapping) centered at the active selection pivot $\mathbf(C)$ with sphere
      radius @code(Radius) ($R$) and conformal blend factor @code(Strength)
      ($\alpha \in [0, 1]$):
      $$u_i = \frac(x_i - C_x)(R), \quad w_i = \frac(z_i - C_z)(R), \quad r^2 = u_i^2 + w_i^2$$
      - South-Pole Tangent Projection (@code(NorthPoleProjection = false)):
        $$X_(\text(sphere)) = C_x + R\frac(2u_i)(r^2 + 1), \quad Y_(\text(sphere)) = C_y + R\frac(r^2 - 1)(r^2 + 1), \quad Z_(\text(sphere)) = C_z + R\frac(2w_i)(r^2 + 1)$$
      - North-Pole Dome Projection (@code(NorthPoleProjection = true)):
        $$X_(\text(sphere)) = C_x + R\frac(2u_i)(r^2 + 1), \quad Y_(\text(sphere)) = C_y + R\frac(1 - r^2)(r^2 + 1), \quad Z_(\text(sphere)) = C_z + R\frac(2w_i)(r^2 + 1)$$
      Interpolates $\mathbf(P)_i' = \text(Lerp)(\mathbf(P)_i, \mathbf(P)_(\text(sphere)) + (0, y_i - C_y, 0), \alpha)$
      and optionally orients each transform's forward axis along the exact
      spherical outward normal (@code(OrientNormals = true)).
      Returns @true if at least one selected transform was modified. }
    function StereographicDeformSelected(
      const Radius: Single = 0.0;
      const Strength: Single = 1.0;
      const NorthPoleProjection: Boolean = false;
      const OrientNormals: Boolean = true): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Eugène Charles Catalan's 1855 Minimal Surface (a periodic minimal
      surface whose planar parameter lines are cycloids and parabolas) centered
      at the active selection pivot $\mathbf(C)$ with scale radius
      @code(ScaleRadius) ($A$), longitudinal cycloid turns @code(TurnsU) ($W$),
      and transverse hyperbolic span @code(WidthV) ($V_(\max)$):
      $$t_i = \frac(i)(N - 1), \quad u_i = 2\pi W (t_i - 0.5), \quad v_i = V_(\max)\sin(2\pi t_i)$$
      $$x_i = C_x + A\left(u_i - \sin u_i \cosh v_i\right), \quad
        y_i = C_y + 4A\sin\left(\frac(u_i)(2)\right)\sinh\left(\frac(v_i)(2)\right), \quad
        z_i = C_z + A\left(1 - \cos u_i \cosh v_i\right)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Catalan trajectory tangent
      - @code(2): orient forward along the analytical Catalan minimal surface normal
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnCatalanSurface(
      const ScaleRadius: Single = 0.0;
      const TurnsU: Single = 1.0;
      const WidthV: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Cylindrical Harmonic / Crown Standing-Wave Ring centered at the
      active selection pivot $\mathbf(C)$ with base radius @code(BaseRadius) ($R$),
      radial harmonic amplitude @code(RadialAmp) ($A_r$), vertical crown wave
      amplitude @code(VerticalAmp) ($A_y$), radial petal frequency
      @code(RadialFreqM) ($m$), and vertical crown frequency @code(VerticalFreqN) ($n$):
      $$\theta_i = \frac(2\pi i)(N), \quad r(\theta_i) = R + A_r\cos(m\theta_i)$$
      $$x_i = C_x + r(\theta_i)\cos\theta_i, \quad
        y_i = C_y + A_y\sin(n\theta_i), \quad
        z_i = C_z + r(\theta_i)\sin(theta_i)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical cylindrical harmonic tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInCylindricalHarmonic(
      const BaseRadius: Single = 0.0;
      const RadialAmp: Single = 0.0;
      const VerticalAmp: Single = 2.0;
      const RadialFreqM: Integer = 3;
      const VerticalFreqN: Integer = 3;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Dupin Cyclide / Asymmetric Horn Torus surface trajectory
      centered at the active selection pivot $\mathbf(C)$ with major radius
      @code(MajorRadiusA) ($A$), minor radius @code(MinorRadiusB) ($B$),
      focal eccentricity $c = \sqrt(\max(0, A^2 - B^2))$, tube parameter
      @code(TubeRadiusD) ($D$), and poloidal winding @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad u_i = 2\pi t_i, \quad v_i = 2\pi W t_i, \quad
        \Delta = A - c\cos u_i \cos v_i$$
      $$x_i = C_x + \frac(D(c - A\cos u_i \cos v_i) + B^2\cos u_i)(\Delta), \quad
        y_i = C_y + \frac(B\sin v_i (c\cos u_i - D))(\Delta), \quad
        z_i = C_z + \frac(B\sin u_i (A - D\cos v_i))(\Delta)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Dupin cyclide curve tangent
      - @code(2): orient forward along the Dupin cyclide surface normal $\mathbf(P)_u \times \mathbf(P)_v$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnDupinCyclide(
      const MajorRadiusA: Single = 0.0;
      const MinorRadiusB: Single = 0.0;
      const TubeRadiusD: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Edmond Bour's 1862 algebraic minimal surface in polar
      Weierstrass-Enneper coordinates $(r, \theta)$ centered at the active
      selection pivot $\mathbf(C)$ with scale radius @code(ScaleRadius) ($S$)
      and angular turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad r_i = 0.25 + 0.75 t_i, \quad \theta_i = 2\pi W t_i$$
      $$x_i = C_x + S\left(r_i\cos\theta_i - \frac(1)(2)r_i^2\cos(2\theta_i)\right), \quad
        y_i = C_y + S\left(\frac(4)(3)r_i^(3/2)\cos\left(\frac(3\theta_i)(2)\right)\right), \quad
        z_i = C_z + S\left(-r_i\sin\theta_i - \frac(1)(2)r_i^2\sin(2\theta_i)\right)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Bour minimal surface trajectory tangent
      - @code(2): orient forward along the exact Weierstrass-Enneper Gauss-map normal
        $\mathbf(N)(r_i, \theta_i) = \frac(1)(1 + r_i)\left(2\sqrt(r_i)\cos\frac(\theta_i)(2), \; r_i - 1, \; -2\sqrt(r_i)\sin\frac(\theta_i)(2)\right)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnBourSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Pascal Limacon / Trisectrix Inner-Loop Curve
      $r(\theta) = B + A\cos\theta$ centered at the active selection pivot
      $\mathbf(C)$ with loop cosine amplitude @code(LoopRadiusA) ($A$), radial
      offset @code(OffsetB) ($B$, defaulting to $0.5 A$ for the Trisectrix
      inner-loop limacon when $\le 0$), and vertical crest height @code(CrestHeight) ($H$):
      $$\theta_i = \frac(2\pi i)(N), \quad r_i = B + A\cos\theta_i$$
      $$x_i = C_x + r_i\cos\theta_i, \quad y_i = C_y + H\sin(2\theta_i), \quad z_i = C_z + r_i\sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the analytical limacon curve tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInLimaconCurve(
      const LoopRadiusA: Single = 0.0;
      const OffsetB: Single = 0.0;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Lebrecht Henneberg's 1875 algebraic non-orientable minimal surface
      centered at the active selection pivot $\mathbf(C)$ with scale radius
      @code(ScaleRadius) ($S$) and azimuthal turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad u_i = 0.8 t_i, \quad v_i = 2\pi W t_i$$
      $$x_i = C_x + S\left(2\sinh u_i \cos v_i - \frac(2)(3)\sinh(3u_i)\cos(3v_i)\right)$$
      $$y_i = C_y + 2S\cosh(2u_i)\cos(2v_i)$$
      $$z_i = C_z + S\left(2\sinh u_i \sin v_i + \frac(2)(3)\sinh(3u_i)\sin(3v_i)\right)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Henneberg surface trajectory tangent
      - @code(2): orient forward along the Henneberg surface normal $\mathbf(P)_v \times \mathbf(P)_u$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnHennebergSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Spherical Epicycloid / Cam-Follower Seam Curve on a sphere of
      radius @code(Radius) ($R$) centered at the active selection pivot $\mathbf(C)$
      with @code(CuspsK) ($k$) lobes and maximum latitude cone angle
      @code(ConeAngleDeg) ($\omega$ in degrees):
      $$\theta_i = \frac(2\pi i)(N), \quad \phi_i = \omega\cos(k\theta_i)$$
      $$x_i = C_x + R\cos\phi_i\cos\theta_i, \quad
        y_i = C_y + R\sin\phi_i, \quad
        z_i = C_z + R\cos\phi_i\sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical spherical seam tangent
      - @code(2): orient forward along the outward unit sphere normal
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnSphericalEpicycloid(
      const Radius: Single = 0.0;
      const CuspsK: Integer = 2;
      const ConeAngleDeg: Single = 45.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Henry Fox Talbot's 1874 Negative Pedal Curve of an Ellipse
      (Talbot's Curve) centered at the active selection pivot $\mathbf(C)$
      with scale radius @code(MajorRadiusA) ($A$), eccentricity parameter
      @code(EccentricityF) ($F$), and vertical wave height @code(CrestHeight) ($H$):
      $$\theta_i = \frac(2\pi i)(N)$$
      $$x_i = C_x + A\left(1 + F\sin^2\theta_i\right)\cos\theta_i, \quad
        y_i = C_y + H\sin(2\theta_i), \quad
        z_i = C_z + A\left(1 - F\cos^2\theta_i\right)\sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical Talbot curve tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInTalbotCurve(
      const MajorRadiusA: Single = 0.0;
      const EccentricityF: Single = 0.5;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Theodor Kuen's 1884 constant-negative-curvature pseudospherical
      surface centered at the active selection pivot $\mathbf(C)$ with scale
      radius @code(ScaleRadius) ($S$) and loop turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad u_i = 2\pi W (t_i - 0.5), \quad v_i = -1.5 + 3.0 t_i$$
      $$\Delta = \cosh^2 v_i + u_i^2\sinh^2 v_i$$
      $$x_i = C_x + \frac(2S\cosh v_i (\cos u_i + u_i\sin u_i))(\Delta), \quad
        y_i = C_y + S\left(v_i - \frac(\sinh(2v_i))(\Delta)\right), \quad
        z_i = C_z + \frac(2S\cosh v_i (\sin u_i - u_i\cos u_i))(\Delta)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Kuen surface trajectory tangent
      - @code(2): orient forward along the Kuen surface normal $\mathbf(P)_v \times \mathbf(P)_u$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnKuenSurface(
      const ScaleRadius: Single = 0.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Herbert William Richmond's 1904 planar-end minimal surface in
      polar coordinates $(r, \theta)$ centered at the active selection pivot
      $\mathbf(C)$ with scale radius @code(ScaleRadius) ($S$), integer order
      @code(OrderM) ($m \ge 1$), and angular turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad r_i = 0.6 + 0.4 t_i, \quad \theta_i = 2\pi W t_i$$
      $$x_i = C_x + S\left(-\frac(\cos\theta_i)(2r_i) - \frac(r_i^(2m+1))(4m+2)\cos((2m+1)\theta_i)\right)$$
      $$y_i = C_y + S\left(\frac(r_i^m)(m)\cos(m\theta_i)\right)$$
      $$z_i = C_z + S\left(-\frac(\sin\theta_i)(2r_i) + \frac(r_i^(2m+1))(4m+2)\sin((2m+1)\theta_i)\right)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Richmond minimal surface trajectory tangent
      - @code(2): orient forward along the exact Weierstrass-Enneper Gauss-map normal
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnRichmondSurface(
      const ScaleRadius: Single = 0.0;
      const OrderM: Integer = 2;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along a 3D Devil's Curve / Maltese Cross 4-Lobe Lemniscate centered at
      the active selection pivot $\mathbf(C)$ with scale radius @code(ScaleRadius) ($A$),
      4-lobe modulation @code(LobeRatioK) ($K \in [0, 0.98]$), and vertical wave
      amplitude @code(CrestHeight) ($H$):
      $$\theta_i = \frac(2\pi i)(N), \quad r(\theta_i) = A\sqrt(1 + K\cos(4\theta_i))$$
      $$x_i = C_x + r(\theta_i)\cos\theta_i, \quad
        y_i = C_y + H\sin(2\theta_i), \quad
        z_i = C_z + r(\theta_i)\sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical curve tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInDevilsCurve(
      const ScaleRadius: Single = 0.0;
      const LobeRatioK: Single = 0.8;
      const CrestHeight: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Julius Plucker's 1865 ruled conoid surface centered at the active
      selection pivot $\mathbf(C)$ with scale radius @code(ScaleRadius) ($R$),
      fold symmetry order @code(FoldsN) ($n \in [1..8]$), fold height
      @code(FoldHeight) ($H$), and azimuthal turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad r_i = R(0.25 + 0.75 t_i), \quad \theta_i = 2\pi W t_i$$
      $$x_i = C_x + r_i\cos\theta_i, \quad
        y_i = C_y + H\sin(n\theta_i), \quad
        z_i = C_z + r_i\sin\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the Plucker conoid trajectory tangent
      - @code(2): orient forward along the exact ruled conoid surface normal $\mathbf(P)_\theta \times \mathbf(P)_r$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnPluckerConoid(
      const ScaleRadius: Single = 0.0;
      const FoldsN: Integer = 2;
      const FoldHeight: Single = 3.0;
      const Turns: Single = 1.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      across Alan H. Barr's 1981 parametric 3D Superellipsoid centered at the
      active selection pivot $\mathbf(C)$ with semi-axes @code(Radii)
      $\mathbf(R) = (R_x, R_y, R_z)$, East-West exponent @code(EastWestExp) ($e_1$),
      North-South exponent @code(NorthSouthExp) ($e_2$), and azimuthal spiral
      turns @code(Turns) ($W$):
      $$t_i = \frac(i)(N - 1), \quad \phi_i = \pi(t_i - 0.5), \quad \theta_i = 2\pi W t_i$$
      $$C(\alpha, p) = \operatorname(sgn)(\cos\alpha)|\cos\alpha|^p, \quad
        S(\alpha, p) = \operatorname(sgn)(\sin\alpha)|\sin\alpha|^p$$
      $$x_i = C_x + R_x C(\phi_i, e_2) C(\theta_i, e_1), \quad
        y_i = C_y + R_y S(\phi_i, e_2), \quad
        z_i = C_z + R_z C(\phi_i, e_2) S(\theta_i, e_1)$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact Barr dual-superellipsoid outward normal
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedOnSuperellipsoid(
      const Radii: TVector3;
      const EastWestExp: Single = 0.5;
      const NorthSouthExp: Single = 0.5;
      const Turns: Single = 2.0;
      const OrientMode: Integer = 1): Boolean;

    { Arrange all top-level selected transforms (@code(SelectedCount >= 2))
      along Camillo-Christophe Gerono's 1854 Figure-Eight Lemniscate / Besace
      Saddle Space Curve centered at the active selection pivot $\mathbf(C)$
      with lobe radius @code(LobeRadiusA) ($A$), figure-eight width
      @code(LobeWidthB) ($B$), and parabolic saddle height @code(SaddleHeight) ($H$):
      $$\theta_i = \frac(2\pi i)(N)$$
      $$x_i = C_x + A\cos\theta_i, \quad
        y_i = C_y + H\cos(2\theta_i), \quad
        z_i = C_z + B\sin\theta_i\cos\theta_i$$
      @code(OrientMode):
      - @code(0): keep current rotation
      - @code(1): orient forward along the exact analytical Gerono/Besace tangent
      - @code(2): orient forward radially outward from $\mathbf(C)$
      Returns @true if at least one selected transform was modified. }
    function ArrangeSelectedInGeronoLemniscate(
      const LobeRadiusA: Single = 0.0;
      const LobeWidthB: Single = 0.0;
      const SaddleHeight: Single = 0.0;
      const OrientMode: Integer = 1): Boolean;

    { Return @true if @code(T) is marked as a manually pinned scatter override
      (@code(T.Tag = ScatterInstancePinnedTag) or @code('_Pinned') name suffix). }
    class function IsScatterInstancePinned(const T: TCastleTransform): Boolean; static;

    { Mark or unmark @code(T) as an artist-pinned scatter instance (@code([Pinned])).
      Pinned instances are preserved untouched by @link(ScatterEraseStamp) and
      @link(RegenerateUnpinnedScatter), and act as Poisson spacing obstacles for
      subsequent scatter passes. }
    class procedure SetScatterInstancePinned(const T: TCastleTransform;
      const APinned: Boolean; const UpdateNameSuffix: Boolean = true); static;

    { Cast a world-space ray onto scene/terrain geometry in @code(WorldRoot),
      ignoring gizmos, @code(IgnoreContainer) (the scatter group), and
      @code(IgnorePrototype), returning @code(HitWorldPoint) and outward
      @code(HitWorldNormal). }
    function RayCastScatterSurface(
      const WorldRoot: TCastleAbstractRootTransform;
      const IgnoreContainer, IgnorePrototype: TCastleTransform;
      const RayOrigin, RayDirection: TVector3;
      out HitWorldPoint, HitWorldNormal: TVector3): Boolean;

    { Paint a stamp of scattered clones of @code(Prototype) into @code(TargetContainer)
      around @code(BrushCenterWorld) enforcing Poisson @code(Settings.MinSpacing),
      surface @code(Settings.MaxSlopeDeg), optional altitude bounds, surface-normal
      alignment, and random yaw/scale jitter. Returns the number of spawned instances. }
    function ScatterPaintStamp(
      const WorldRoot: TCastleAbstractRootTransform;
      const Prototype, TargetContainer: TCastleTransform;
      const OwnerForClones: TComponent;
      const BrushCenterWorld: TVector3;
      const Settings: TPCGScatterBrushSettings): Integer;

    { Erase scattered child transforms inside @code(TargetContainer) within horizontal
      radius @code(Radius) of @code(BrushCenterWorld). When @code(RespectPinned = true),
      artist-pinned (@link(IsScatterInstancePinned)) instances are preserved untouched.
      Returns the number of erased instances. }
    function ScatterEraseStamp(
      const TargetContainer: TCastleTransform;
      const BrushCenterWorld: TVector3;
      const Radius: Single;
      const RespectPinned: Boolean = true): Integer;

    { Remove all unpinned child transforms in @code(TargetContainer) while keeping
      every @code([Pinned]) artist-overridden child intact, then re-scatter fresh
      clones of @code(Prototype) around @code(AreaCenterWorld) respecting Poisson
      @code(MinSpacing) clearance from the preserved @code([Pinned]) instances.
      Returns the number of newly spawned instances. }
    function RegenerateUnpinnedScatter(
      const WorldRoot: TCastleAbstractRootTransform;
      const Prototype, TargetContainer: TCastleTransform;
      const OwnerForClones: TComponent;
      const AreaCenterWorld: TVector3;
      const Settings: TPCGScatterBrushSettings): Integer;
  end;

var
  { Hover and selection colors.
    They have reasonable defaults, but you can change them if you want. }
  ColorHover, ColorSelected: TCastleColor;

implementation

uses Math,
  CastleLog, CastleShapes, CastleViewport, CastleProjection, CastleBoxes,
  CastleQuaternions, X3DNodes, CastleGLUtils, CastleRenderContext,
  CastleKeysMouse, CastleRenderOptions,
  CastleComponentSerialize, CastleStringUtils,
  CastleInternalTransformData;

{ TCastleTransformHover ------------------------------------------------------ }

constructor TCastleTransformHover.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  FCurrentObserver := TFreeNotificationObserver.Create(Self);
  FCurrentObserver.OnFreeNotification := {$ifdef FPC}@{$endif} CurrentFreeNotification;

  Box := TDebugTransformBox.Create(Self);
  Box.BoxColor := ColorOpacity(ColorHover, 0.25);
  Box.Exists := true;
end;

destructor TCastleTransformHover.Destroy;
begin
  inherited;
end;

procedure TCastleTransformHover.SetCurrent(const AValue: TCastleTransform);
begin
  if FCurrent = AValue then Exit;

  FCurrent := AValue;
  FCurrentObserver.Observed := AValue;
  Box.Parent := FCurrent;
end;

procedure TCastleTransformHover.CurrentFreeNotification(const Sender: TFreeNotificationObserver);
begin
  Current := nil;
end;

{ TCastleTransformManipulate.TGizmoScene -------------------------------------------- }

function TCastleTransformManipulate.TGizmoScene.ManipulateOwner: TCastleTransformManipulate;
begin
  if Owner is TCastleTransformManipulate then
    Result := TCastleTransformManipulate(Owner)
  else
    Result := nil;
end;

function TCastleTransformManipulate.TGizmoScene.UseWorldCoordSpace: Boolean;
var
  Manip: TCastleTransformManipulate;
begin
  Manip := ManipulateOwner;
  Result := (Manip <> nil) and (Manip.CoordSpace = csWorld) and
    (Mode in [mmTranslate, mmRotate, mmUniversal]) and
    (not (GizmoDragging and (ActiveDragMode = mmScale))) and
    (Parent <> nil);
end;

procedure TCastleTransformManipulate.TGizmoScene.GetEffectiveRay(
  const Pick: TRayCollisionNode; out RayOrigin, RayDirection: TVector3);
begin
  if UseWorldCoordSpace then
  begin
    if GizmoScalingAssumeScale then
    begin
      RayOrigin := RotatePointAroundAxis(Parent.Rotation, Pick.RayOrigin * GizmoScalingAssumeScaleValue);
      RayDirection := RotatePointAroundAxis(Parent.Rotation, Pick.RayDirection * GizmoScalingAssumeScaleValue);
    end else
    begin
      RayOrigin := RotatePointAroundAxis(Parent.Rotation, Pick.RayOrigin * Parent.Scale);
      RayDirection := RotatePointAroundAxis(Parent.Rotation, Pick.RayDirection * Parent.Scale);
    end;
  end else
  begin
    RayOrigin := Pick.RayOrigin;
    RayDirection := Pick.RayDirection;
  end;
end;

function TCastleTransformManipulate.TGizmoScene.PointOnAxis(
  out Intersection: TVector3; const Pick: TRayCollisionNode;
  const Axis: Integer): Boolean;
const
  DragCoordPlaneXY = -10;
  DragCoordPlaneYZ = -12;
var
  IntersectionScalar, PlanarDist: Single;
  IntersectionOneAxis, RayOrigin, RayDirection: TVector3;
  PlaneNormalCoord, C1, C2: T3DAxis;
begin
  GetEffectiveRay(Pick, RayOrigin, RayDirection);

  if Axis = -1 then
  begin
    Result := true;
    IntersectionScalar := Sqrt(PointToLineDistanceSqr(TVector3.Zero, RayOrigin, RayDirection));
    Intersection := Vector3(IntersectionScalar, IntersectionScalar, IntersectionScalar);
  end else
  if (Axis >= DragCoordPlaneYZ) and (Axis <= DragCoordPlaneXY) then
  begin
    { 2-axis planar handle:
      -10 -> XY plane (normal Z = 2)
      -11 -> XZ plane (normal Y = 1)
      -12 -> YZ plane (normal X = 0) }
    PlaneNormalCoord := T3DAxis(-10 - Axis);
    if RayDirection.IsZero or
       (Abs(RayDirection.Normalize[PlaneNormalCoord]) < 1e-3) then
      Exit(false);
    if not TrySimplePlaneRayIntersection(Intersection, PlaneNormalCoord, 0,
      RayOrigin, RayDirection) then
      Exit(false);
    Intersection.Data[PlaneNormalCoord] := 0;
    if ActiveDragMode = mmScale then
    begin
      RestOf3DCoordsCycle(PlaneNormalCoord, C1, C2);
      PlanarDist := Hypot(Intersection[C1], Intersection[C2]);
      if IsZero(PlanarDist) then
        Exit(false);
      Intersection.Data[C1] := PlanarDist;
      Intersection.Data[C2] := PlanarDist;
      Intersection.Data[PlaneNormalCoord] := 0;
    end;
    Result := true;
  end else
  if Axis = -2 then
  begin
    Intersection := Vector3(0, 0, 0);
    Result := false;
    if PointOnLineClosestToLine(IntersectionOneAxis,
       TVector3.Zero, TVector3.One[0],
       RayOrigin, RayDirection) then
    begin
      Intersection := IntersectionOneAxis;
      Result := true;
    end;

    if PointOnLineClosestToLine(IntersectionOneAxis,
       TVector3.Zero, TVector3.One[1],
       RayOrigin, RayDirection) then
    begin
      Intersection := Intersection + IntersectionOneAxis;
      Result := true;
    end;
  end else
  begin
    Result := PointOnLineClosestToLine(Intersection,
      TVector3.Zero, TVector3.One[Axis],
      RayOrigin, RayDirection);

    {$ifdef DEBUG_GIZMO_PICK}
    VisualizePick.Exists := Result;
    if Result then
    begin
      // Intersection is in MainSelected coordinate space, i.e. ignores our gizmo scale
      VisualizePick.Translation := OutsideToLocal(Intersection);
      WritelnLog('VisualizePick with %s', [Intersection.ToString]);
      WritelnLog('Line 1: %s %s, line 2 %s %s', [
        TVector3.Zero.ToString,
        TVector3.One[Axis].ToString,
        RayOrigin.ToString,
        RayDirection.ToString
      ]);
    end;
    {$endif DEBUG_GIZMO_PICK}
  end;
end;

function TCastleTransformManipulate.TGizmoScene.AngleOnPlane(out Angle: Single;
  const Pick: TRayCollisionNode; const Coord: T3DAxis): Boolean;
var
  C1, C2: T3DAxis;
  PointProjected: TVector2;
  Intersection, RayOrigin, RayDirection: TVector3;
begin
  GetEffectiveRay(Pick, RayOrigin, RayDirection);
  if not TrySimplePlaneRayIntersection(Intersection, Coord, 0, RayOrigin, RayDirection) then
    Exit(false);
  { Use RestOf3DCoordsCycle, in the lopping order X-Y-Z.
    This results in consistent ArcTan2 results, that makes rotating around
    any coord in TCastleTransformManipulate.TGizmoScene.PointingDeviceMove
    have the same behavior (no need to invert angle sign for Y coord,
    as with RestOf3DCoords). }
  RestOf3DCoordsCycle(Coord, C1, C2);
  PointProjected.X := Intersection[C1];
  PointProjected.Y := Intersection[C2];
  Angle := ArcTan2(PointProjected.Y, PointProjected.X);
  Result := true;
end;

procedure TCastleTransformManipulate.TGizmoScene.DoTransformModifyBegin;
begin
  if Assigned(OnTransformModifyBegin) then
    OnTransformModifyBegin(Self);
end;

procedure TCastleTransformManipulate.TGizmoScene.DoTransformModified;
begin
  if Assigned(OnTransformModified) then
    OnTransformModified(Self);
end;

procedure TCastleTransformManipulate.TGizmoScene.DoTransformModifyEnd;
begin
  if Assigned(OnTransformModifyEnd) then
    OnTransformModifyEnd(Self);
end;

procedure TCastleTransformManipulate.TGizmoScene.ChangeWorld(
  const Value: TCastleAbstractRootTransform);
begin
  if Value <> World then
  begin
    inherited;
    GizmoDragging := false;
  end;
end;

constructor TCastleTransformManipulate.TGizmoScene.Create(AOwner: TComponent);
{$ifdef DEBUG_GIZMO_PICK}
var
  SphereGeometry: TSphereNode;
  SphereShape: TShapeNode;
  SphereMat: TMaterialNode;
  SphereAppearance: TAppearanceNode;
  SphereRoot: TX3DRootNode;
{$endif DEBUG_GIZMO_PICK}
begin
  inherited Create(AOwner);
  InternalExistsOnlyInMeaningfulParents := true;
  RenderLayer := rlFront;

  {$ifdef DEBUG_GIZMO_PICK}
  VisualizePick := TCastleScene.Create(Self);

  SphereGeometry := TSphereNode.CreateWithShape(SphereShape);
  SphereGeometry.Radius := 0.1;

  SphereMat := TMaterialNode.Create;
  SphereMat.DiffuseColor := RedRGB;

  SphereAppearance := TAppearanceNode.Create;
  SphereAppearance.Material := SphereMat;

  SphereShape.Appearance := SphereAppearance;

  SphereRoot := TX3DRootNode.Create;
  SphereRoot.AddChildren(SphereShape);

  VisualizePick.Load(SphereRoot, true);
  VisualizePick.Exists := false;
  Add(VisualizePick);
  {$endif DEBUG_GIZMO_PICK}
end;

procedure TCastleTransformManipulate.TGizmoScene.InternalCameraChanged;
begin
  inherited;
  UpdateSize;
end;

procedure TCastleTransformManipulate.TGizmoScene.UpdateSize;

  function Projected(const V, X, Y: TVector3): TVector2;
  begin
    Result.X := TVector3.DotProduct(V, X);
    Result.Y := TVector3.DotProduct(V, Y);
  end;

var
  OldScale: TVector3;

  { Surround calls to WorldTransform in this, to account for
    GizmoScalingAssumeScale[Value]. }
  procedure BeginWorldTransform;
  begin
    if GizmoScalingAssumeScale then
    begin
      OldScale := Parent.Scale;
      Parent.Scale := GizmoScalingAssumeScaleValue;
    end;
  end;

  procedure EndWorldTransform;
  begin
    if GizmoScalingAssumeScale then
      Parent.Scale := OldScale;
  end;

  function GetPerspectiveGizmoScale(const Camera: TCastleCamera; const BaseGizmoScale: Single): Single;
  const
    AssumeNear = 1.0;
  var
    ZeroProjected, OneProjected: TVector2;
    OneDistance: Single;
    CameraPos, CameraDir, CameraUp: TVector3; //< camera vectors in world-coordinates
    ZeroWorld, OneWorld, OneProjected3, ZeroProjected3, CameraSide: TVector3;
    CameraNearPlane: TVector4;
    SceneSizeMultiplier: Single;
  begin
    { In theory, any value of SceneSizeMultiplier is OK,
      and it could be always 1.0.
      But on large scenes, this makes huge precision problems with calculation
      below, as OneWorld will be very close to ZeroWorld and then OneDistance is tiny.
      So we use to calculate in larger coordinates, and then scale it back to achieve the same.
      Testcase: gizmo_flickering_bug . }
    SceneSizeMultiplier := World.BoundingBox.AverageSize(false, 1.0);

    Camera.GetWorldView(CameraPos, CameraDir, CameraUp);

    BeginWorldTransform;

    { Map two points from gizmo local transformation,
      to determine correct gizmo scale.
      These points reflect the parent translation and scale.

      Note that we know that gizmo itself has never any translation,
      but it may have a scale.
    }
    Scale := Vector3(1, 1, 1); // assume gizmo scale = 1, will be changed later
    ZeroWorld := LocalToWorld(TVector3.Zero);
    { Note: We use CameraUp, not Camera.GravityUp, to work sensibly even
      when looking at world at a direction similar to +Y. }
    OneWorld := LocalToWorld(WorldToLocalDirection(CameraUp).AdjustToLength(SceneSizeMultiplier));

    EndWorldTransform;

    CameraNearPlane := Vector4(
      CameraDir,
      { plane equation should yield 0 when used with point in front of camera }
      - TVector3.DotProduct(
          CameraPos + CameraDir * AssumeNear * SceneSizeMultiplier,
          CameraDir
        )
    );
    if not TryPlaneLineIntersection(OneProjected3, CameraNearPlane, CameraPos, OneWorld - CameraPos) then
      Exit(1.0); // no valid value can be calculated
    if not TryPlaneLineIntersection(ZeroProjected3, CameraNearPlane, CameraPos, ZeroWorld - CameraPos) then
      Exit(1.0); // no valid value can be calculated

    CameraSide := TVector3.CrossProduct(CameraDir, CameraUp);
    ZeroProjected := Projected(ZeroProjected3, CameraSide, CameraUp);
    OneProjected := Projected(OneProjected3, CameraSide, CameraUp);

    // get the distance, on screen in pixels, of a 1 unit in 3D around gizmo
    OneDistance := PointsDistance(ZeroProjected, OneProjected);

    if IsZero(OneDistance) then
      Result := SceneSizeMultiplier
    else
      { Multiply by SceneSizeMultiplier 2x because
        1. it increases OneWorld
        2. it increases camera near (at AssumeNear) }
      Result := Sqr(SceneSizeMultiplier) * BaseGizmoScale / OneDistance;
  end;

const
  BaseGizmoScaleOrtho = 0.3 * 0.5;
  BaseGizmoScalePerspective = 0.25 * 0.5;
var
  Camera: TCastleCamera;
  GizmoScale, ScaleUniform, UserSizeFactor, OrthoHeight: Single;
  Manip: TCastleTransformManipulate;
begin
  { UpdateSize changes our transformation, and ChangedTransform in turn
    calls InternalCameraChanged, which means we can get into infinite
    recursion. Use InsideUpdateSize to prevent it. }
  if InsideUpdateSize then Exit;
  InsideUpdateSize := true;
  try
    { Orient gizmo in World or Local coordinate space. }
    if UseWorldCoordSpace then
      Rotation := Vector4(Parent.Rotation.XYZ, -Parent.Rotation.W)
    else
      Rotation := Vector4(0, 1, 0, 0);

    { Adjust scale to take the same space on screen. }
    if HasWorldTransform and
       (World <> nil) and
       (World.MainCamera <> nil) then
    begin
      Camera := World.MainCamera;
      Manip := ManipulateOwner;
      if Manip <> nil then
        UserSizeFactor := Manip.GizmoSizeScale
      else
        UserSizeFactor := 1.0;

      if Camera.ProjectionType = ptOrthographic then
      begin
        OrthoHeight := Camera.Orthographic.EffectiveRect.Height;
        if OrthoHeight <= 0 then
          OrthoHeight := Camera.Orthographic.Height;
        if OrthoHeight <= 0 then
          OrthoHeight := Camera.Orthographic.Width;
        if OrthoHeight <= 0 then
          OrthoHeight := 10.0;
        { We just want gizmo is about 15% of effective height }
        GizmoScale := BaseGizmoScaleOrtho * UserSizeFactor * OrthoHeight;
        ScaleUniform := Parent.WorldToLocalDistance(GizmoScale);
      end else
      begin
        GizmoScale := BaseGizmoScalePerspective * UserSizeFactor {TODO:* Camera.Perspective.EffectiveFieldOfViewVertical};
        ScaleUniform := GetPerspectiveGizmoScale(Camera, GizmoScale);
      end;

      Scale := Vector3(ScaleUniform, ScaleUniform, ScaleUniform);
    end;
  finally
    InsideUpdateSize := false;
  end;
end;

function TCastleTransformManipulate.TGizmoScene.PointingDevicePress(
  const Pick: TRayCollisionNode; const Distance: Single): Boolean;
const
  DragCoordPlaneXY = -10;
  DragCoordPlaneXZ = -11;
  DragCoordPlaneYZ = -12;
var
  AppearanceName: String;
  CanDrag: Boolean;

  function IsOrthographicTranslation: Boolean;
  begin
    Result := (
      (Mode in [mmTranslate, mmUniversal]) and
      HasWorldTransform and
      (World <> nil) and
      (World.MainCamera <> nil) and
      (World.MainCamera.ProjectionType = ptOrthographic) and
      // TODO: should check world-space direction
      (TVector3.Equals(World.MainCamera.Direction, Vector3(0, 0, -1)))
    );
  end;

  function DefaultAxisSubMode: TManipulateMode;
  begin
    if Mode = mmUniversal then
      Result := mmTranslate
    else
      Result := Mode;
  end;

begin
  Result := inherited;
  if Result then Exit;

  { When importing glTF, Blender material name -> X3D Appearance name. }
  if (Pick.Triangle <> nil) and
     (Pick.Triangle^.ShapeNode <> nil) and
     (Pick.Triangle^.ShapeNode.Appearance <> nil) then
  begin
    AppearanceName := Pick.Triangle^.ShapeNode.Appearance.X3DName;
    if AppearanceName = 'MaterialX' then
    begin
      ActiveDragMode := DefaultAxisSubMode;
      DraggingCoord := 0;
    end else
    if AppearanceName = 'MaterialY' then
    begin
      ActiveDragMode := DefaultAxisSubMode;
      DraggingCoord := 1;
    end else
    if AppearanceName = 'MaterialZ' then
    begin
      ActiveDragMode := DefaultAxisSubMode;
      { In 2D mode dragging Z axis means translate in X and Y. }
      if IsOrthographicTranslation then
        DraggingCoord := -2
      else
        DraggingCoord := 2;
    end else
    if AppearanceName = 'MaterialPlaneXY' then
    begin
      if Mode = mmScale then ActiveDragMode := mmScale else ActiveDragMode := mmTranslate;
      DraggingCoord := DragCoordPlaneXY;
    end else
    if AppearanceName = 'MaterialPlaneXZ' then
    begin
      if Mode = mmScale then ActiveDragMode := mmScale else ActiveDragMode := mmTranslate;
      DraggingCoord := DragCoordPlaneXZ;
    end else
    if AppearanceName = 'MaterialPlaneYZ' then
    begin
      if Mode = mmScale then ActiveDragMode := mmScale else ActiveDragMode := mmTranslate;
      DraggingCoord := DragCoordPlaneYZ;
    end else
    if AppearanceName = 'MaterialRotateX' then
    begin
      ActiveDragMode := mmRotate;
      DraggingCoord := 0;
    end else
    if AppearanceName = 'MaterialRotateY' then
    begin
      ActiveDragMode := mmRotate;
      DraggingCoord := 1;
    end else
    if AppearanceName = 'MaterialRotateZ' then
    begin
      ActiveDragMode := mmRotate;
      DraggingCoord := 2;
    end else
    if AppearanceName = 'MaterialScaleX' then
    begin
      ActiveDragMode := mmScale;
      DraggingCoord := 0;
    end else
    if AppearanceName = 'MaterialScaleY' then
    begin
      ActiveDragMode := mmScale;
      DraggingCoord := 1;
    end else
    if AppearanceName = 'MaterialScaleZ' then
    begin
      ActiveDragMode := mmScale;
      DraggingCoord := 2;
    end else
    if (AppearanceName = 'MaterialCenter') or
       (AppearanceName = 'MaterialScaleCenter') then
    begin
      { In 2D mode dragging center square means translate in X and Y. }
      if IsOrthographicTranslation and (AppearanceName = 'MaterialCenter') then
      begin
        ActiveDragMode := mmTranslate;
        DraggingCoord := -2;
      end else
      if Mode in [mmScale, mmUniversal] then
      begin
        ActiveDragMode := mmScale;
        DraggingCoord := -1;
      end else
        Exit;
    end else
      Exit; // ignore dragging on other material names

    if ActiveDragMode = mmRotate then
      CanDrag := AngleOnPlane(LastPickAngle, Pick, DraggingCoord)
    else
      CanDrag := PointOnAxis(LastPick, Pick, DraggingCoord);

    if CanDrag then
    begin
      if ManipulateOwner <> nil then
      begin
        ManipulateOwner.FActiveDragSubMode := ActiveDragMode;
        if ActiveDragMode = mmRotate then
          ManipulateOwner.FCumulativeRotateAxis := DraggingCoord;
      end;
      DoTransformModifyBegin;
      if ActiveDragMode = mmScale then
      begin
        { In CameraChanged, we adjust gizmo scale to make it fit within
          the screen nicely. This way, we actually "nullify" the effect
          of parent's scale on gizmo size.

          But this has to be disabled within the dragging when scaling,
          to enable scaling gizmo get smaller/larger as we drag.

          During a single drag, we behave like Scale is constant.
          Gizmo will be correctly scaled when you release. }
        GizmoScalingAssumeScale := true;
        GizmoScalingAssumeScaleValue := Parent.Scale;
      end;
      GizmoDragging := true;
      // keep tracking pointing device events, by TCastleViewport.CapturePointingDevice mechanism
      Result := true;
    end;
  end;
end;

function TCastleTransformManipulate.TGizmoScene.PointingDeviceMove(
  const Pick: TRayCollisionNode; const Distance: Single): Boolean;
var
  NewPick, Diff: TVector3;
  NewPickAngle, DiffAngle, TargetScale, SnappedScale: Single;
  I: Integer;
  DragSuccess, WorldCoord: Boolean;
  Manip: TCastleTransformManipulate;
begin
  Result := inherited;
  if Result then Exit;

  if GizmoDragging then
  begin
    if ActiveDragMode = mmRotate then
      DragSuccess := AngleOnPlane(NewPickAngle, Pick, DraggingCoord)
    else
      DragSuccess := PointOnAxis(NewPick, Pick, DraggingCoord);
    if DragSuccess then
    begin
      Manip := ManipulateOwner;
      WorldCoord := UseWorldCoordSpace;

      {$ifdef DEBUG_GIZMO_PICK}
      if TCastleControl.MainControl.Pressed[keyShift] then
      {$endif DEBUG_GIZMO_PICK}
      case ActiveDragMode of
        mmTranslate:
          begin
            Diff := NewPick - LastPick;
            if not WorldCoord then
            begin
              if DraggingCoord >= 0 then
                { We need to apply only scale in 1 axis,
                  https://forum.castle-engine.io/t/creating-a-non-linear-strategic-adventure/403/22 }
                Diff := Diff * Parent.Scale[DraggingCoord]
              else
                Diff := Diff * Parent.Scale;
            end;

            if (Manip <> nil) and (Manip.TranslateSnap > 0) then
            begin
              for I := 0 to 2 do
                Diff.Data[I] := Round(Diff.Data[I] / Manip.TranslateSnap) * Manip.TranslateSnap;
            end;

            if Diff.IsPerfectlyZero then
              Exit;

            if not WorldCoord then
            begin
              { Our gizmo display and interaction is affected by existing
                Parent.Rotation although the Parent.Translation
                is applied before rotation technically.
                So we need to manually multiply Diff by current rotation. }
              Diff := RotatePointAroundAxis(Parent.Rotation, Diff);
            end;

            if Manip <> nil then
              Manip.ApplyTranslateDelta(Diff)
            else
              Parent.Translation := Parent.Translation + Diff;
          end;
        mmRotate:
          begin
            DiffAngle := NewPickAngle - LastPickAngle;
            while DiffAngle > Pi do DiffAngle := DiffAngle - 2 * Pi;
            while DiffAngle < -Pi do DiffAngle := DiffAngle + 2 * Pi;

            if (Manip <> nil) and (Manip.RotateSnap > 0) then
              DiffAngle := Round(DiffAngle / Manip.RotateSnap) * Manip.RotateSnap;

            if IsZero(DiffAngle) then
              Exit;

            if WorldCoord then
              LastPickAngle := LastPickAngle + DiffAngle;

            if Manip <> nil then
              Manip.ApplyRotateDelta(DraggingCoord, DiffAngle)
            else
              Parent.Rotation := (
                QuatFromAxisAngle(Parent.Rotation) *
                QuatFromAxisAngle(TVector3.One[DraggingCoord], DiffAngle)).
                ToAxisAngle;
          end;
        mmScale:
          begin
            for I := 0 to 2 do
              if IsZero(LastPick[I]) then
                Diff.Data[I] := 1
              else
              begin
                if (Manip <> nil) and (Manip.ScaleSnap > 0) and (not IsZero(Parent.Scale[I])) then
                begin
                  TargetScale := Parent.Scale[I] * (NewPick[I] / LastPick[I]);
                  SnappedScale := GizmoScalingAssumeScaleValue[I] +
                    Round((TargetScale - GizmoScalingAssumeScaleValue[I]) / Manip.ScaleSnap) * Manip.ScaleSnap;
                  if Abs(SnappedScale) < 1e-4 then
                    Diff.Data[I] := 1
                  else
                    Diff.Data[I] := SnappedScale / Parent.Scale[I];
                end else
                  Diff.Data[I] := NewPick[I] / LastPick[I];
              end;

            if TVector3.Equals(Diff, Vector3(1, 1, 1)) then
              Exit;

            if Manip <> nil then
              Manip.ApplyScaleMultiplier(Diff)
            else
              Parent.Scale := Parent.Scale * Diff;
          end;
        mmSelect, mmUniversal:
          raise EInternalError.Create('TGizmoScene ActiveDragMode shall be mmTranslate, mmRotate, or mmScale');
      end;

      // update our gizmo size and rotation, as we moved/rotated ourselves
      UpdateSize;
      DoTransformModified;
    end;
  end;
end;

function TCastleTransformManipulate.TGizmoScene.PointingDeviceRelease(
  const Pick: TRayCollisionNode; const Distance: Single;
  const CancelAction: Boolean): Boolean;
var
  WasDragging: Boolean;
begin
  Result := inherited;
  if Result then Exit;

  WasDragging := GizmoDragging;
  GizmoDragging := false;

  if GizmoScalingAssumeScale then
  begin
    GizmoScalingAssumeScale := false;
    UpdateSize;
  end;
  if WasDragging then
    DoTransformModifyEnd;
end;

procedure TCastleTransformManipulate.TGizmoScene.LocalRender(const Params: TRenderParams);
var
  GizmoRendered: Boolean;
begin
  { Similar to TInternalCastleEditorGizmo.LocalRender, do not render when gizmo
    is over the rendering camera (happens when moving/rotating/scaling
    the camera that is aligned to view). }
  LastIsProjectionOrthographic :=
    (Params.RenderingCamera.Camera <> nil) and
    (Params.RenderingCamera.Camera.ProjectionType = ptOrthographic);
  GizmoRendered := TInternalCastleEditorGizmo.ShouldGizmoBeRendered(
    LastIsProjectionOrthographic,
    Params.Transformation^.Transform.MultPoint(TVector3.Zero),
    Params.RenderingCamera.View.Translation
  );
  if not GizmoRendered then
    Exit; // do not show gizmo
  inherited;
end;

function TCastleTransformManipulate.TGizmoScene.LocalRayCollision(
  const RayOrigin, RayDirection: TVector3;
  const TrianglesToIgnoreFunc: TTriangleIgnoreFunc): TRayCollision;
var
  GizmoRendered: Boolean;
begin
  { Similar to TInternalCastleEditorGizmo.LocalRayCollision, do not collide
    when gizmo is also hidden. }
  GizmoRendered := TInternalCastleEditorGizmo.ShouldGizmoBeRendered(
    LastIsProjectionOrthographic,
    TVector3.Zero, RayOrigin);
  if not GizmoRendered then
    Exit(nil); // do not pick with gizmo with raycast

  Result := inherited;

  { Hack to make picking of the gizmo work even when gizmo is obscured
    by other TCastleTransform (including bbox of Parent, which is what
    we actually want to transform).
    Hacking Distance to be smallest possible means that it "wins"
    when TCastleTransform.LocalRayCollision desides which collision
    is first along the ray. }
  if Result <> nil then
    Result.Distance := 0;
end;

{ TCastleTransformManipulate ------------------------------------------------------ }

constructor TCastleTransformManipulate.Create(AOwner: TComponent);

  function CreateGizmoScene: TGizmoScene;
  begin
    Result := TGizmoScene.Create(Self);
    Result.Collides := false;
    Result.Pickable := FPickable;
    Result.CastShadows := false;
    Result.InternalExcludeFromParentBoundingVolume := true;
    Result.PreciseCollisions := true;
    Result.SetTransient;
    Result.OnTransformModifyBegin := {$ifdef FPC}@{$endif} GizmoHasTransformModifyBegin;
    Result.OnTransformModified := {$ifdef FPC}@{$endif} GizmoHasTransformModified;
    Result.OnTransformModifyEnd := {$ifdef FPC}@{$endif} GizmoHasTransformModifyEnd;
  end;

  function CreateUnlitAppearance(const MaterialName: String;
    const EmissiveRGB: TVector3; const AlphaTransparency: Single): TAppearanceNode;
  var
    Mat: TUnlitMaterialNode;
  begin
    Result := TAppearanceNode.Create;
    Result.X3DName := MaterialName;
    Mat := TUnlitMaterialNode.Create;
    Mat.EmissiveColor := EmissiveRGB;
    Mat.Transparency := AlphaTransparency;
    Result.Material := Mat;
  end;

  function CreatePlanarQuadShape(const MaterialName: String;
    const P0, P1, P2, P3, ColorRGB: TVector3): TShapeNode;
  var
    IFS: TIndexedFaceSetNode;
    Coord: TCoordinateNode;
  begin
    Coord := TCoordinateNode.Create;
    Coord.SetPoint([P0, P1, P2, P3]);
    IFS := TIndexedFaceSetNode.Create;
    IFS.Coord := Coord;
    IFS.Solid := false;
    IFS.SetCoordIndex([0, 1, 2, 3, -1]);
    Result := TShapeNode.Create;
    Result.Appearance := CreateUnlitAppearance(MaterialName, ColorRGB, 0.30);
    Result.Geometry := IFS;
  end;

  procedure AppendPlanarGizmoHandles(const Scene: TGizmoScene;
    const InnerOffset, OuterOffset: Single);
  var
    Group: TGroupNode;
  begin
    if (Scene = nil) or (Scene.RootNode = nil) then Exit;
    Group := TGroupNode.Create;
    { XY plane (normal Z): Blue accent }
    Group.AddChildren(CreatePlanarQuadShape('MaterialPlaneXY',
      Vector3(InnerOffset, InnerOffset, 0),
      Vector3(OuterOffset, InnerOffset, 0),
      Vector3(OuterOffset, OuterOffset, 0),
      Vector3(InnerOffset, OuterOffset, 0),
      Vector3(0.25, 0.55, 1.00)));
    { XZ plane (normal Y): Green accent }
    Group.AddChildren(CreatePlanarQuadShape('MaterialPlaneXZ',
      Vector3(InnerOffset, 0, InnerOffset),
      Vector3(OuterOffset, 0, InnerOffset),
      Vector3(OuterOffset, 0, OuterOffset),
      Vector3(InnerOffset, 0, OuterOffset),
      Vector3(0.25, 0.90, 0.35)));
    { YZ plane (normal X): Red accent }
    Group.AddChildren(CreatePlanarQuadShape('MaterialPlaneYZ',
      Vector3(0, InnerOffset, InnerOffset),
      Vector3(0, OuterOffset, InnerOffset),
      Vector3(0, OuterOffset, OuterOffset),
      Vector3(0, InnerOffset, OuterOffset),
      Vector3(1.00, 0.30, 0.30)));
    Scene.RootNode.AddChildren(Group);
    Scene.ChangedAll;
  end;

  function CreateRotateArcTubeShape(const MaterialName: String;
    const AxisCoord: T3DAxis; const MajorR, TubeHalfWidth: Single;
    const ColorRGB: TVector3): TShapeNode;
  const
    SegCount = 10;
  var
    C1, C2: T3DAxis;
    Points: array of TVector3;
    Indices: array of Int32;
    S, K, Base, NextBase, IdxPos: Integer;
    Theta, ThetaStart, ThetaEnd: Single;
    RadDir, NormDir, RingCenter: TVector3;
    IFS: TIndexedFaceSetNode;
    Coord: TCoordinateNode;
  begin
    RestOf3DCoordsCycle(AxisCoord, C1, C2);
    ThetaStart := DegToRad(14.0);
    ThetaEnd := DegToRad(76.0);
    SetLength(Points, (SegCount + 1) * 4);
    NormDir := TVector3.Zero;
    NormDir.Data[AxisCoord] := 1.0;

    for S := 0 to SegCount do
    begin
      Theta := ThetaStart + (ThetaEnd - ThetaStart) * (Single(S) / Single(SegCount));
      RadDir := TVector3.Zero;
      RadDir.Data[C1] := Cos(Theta);
      RadDir.Data[C2] := Sin(Theta);
      RingCenter := RadDir * MajorR;
      Base := S * 4;
      Points[Base + 0] := RingCenter - RadDir * TubeHalfWidth - NormDir * TubeHalfWidth;
      Points[Base + 1] := RingCenter + RadDir * TubeHalfWidth - NormDir * TubeHalfWidth;
      Points[Base + 2] := RingCenter + RadDir * TubeHalfWidth + NormDir * TubeHalfWidth;
      Points[Base + 3] := RingCenter - RadDir * TubeHalfWidth + NormDir * TubeHalfWidth;
    end;

    { 4 side quads per segment (5 ints each) + 2 end-cap quads (5 ints each) }
    SetLength(Indices, SegCount * 4 * 5 + 2 * 5);
    IdxPos := 0;
    for S := 0 to SegCount - 1 do
    begin
      Base := S * 4;
      NextBase := (S + 1) * 4;
      for K := 0 to 3 do
      begin
        Indices[IdxPos + 0] := Base + K;
        Indices[IdxPos + 1] := Base + ((K + 1) mod 4);
        Indices[IdxPos + 2] := NextBase + ((K + 1) mod 4);
        Indices[IdxPos + 3] := NextBase + K;
        Indices[IdxPos + 4] := -1;
        Inc(IdxPos, 5);
      end;
    end;
    { Start cap }
    Indices[IdxPos + 0] := 0;
    Indices[IdxPos + 1] := 3;
    Indices[IdxPos + 2] := 2;
    Indices[IdxPos + 3] := 1;
    Indices[IdxPos + 4] := -1;
    Inc(IdxPos, 5);
    { End cap }
    Base := SegCount * 4;
    Indices[IdxPos + 0] := Base + 0;
    Indices[IdxPos + 1] := Base + 1;
    Indices[IdxPos + 2] := Base + 2;
    Indices[IdxPos + 3] := Base + 3;
    Indices[IdxPos + 4] := -1;

    Coord := TCoordinateNode.Create;
    Coord.SetPoint(Points);
    IFS := TIndexedFaceSetNode.Create;
    IFS.Coord := Coord;
    IFS.Solid := false;
    IFS.SetCoordIndex(Indices);

    Result := TShapeNode.Create;
    Result.Appearance := CreateUnlitAppearance(MaterialName, ColorRGB, 0.05);
    Result.Geometry := IFS;
  end;

  function CreateScaleBoxTransform(const MaterialName: String;
    const CenterPos: TVector3; const BoxEdge: Single;
    const ColorRGB: TVector3): TTransformNode;
  var
    BoxGeom: TBoxNode;
    Shape: TShapeNode;
  begin
    BoxGeom := TBoxNode.CreateWithShape(Shape);
    BoxGeom.Size := Vector3(BoxEdge, BoxEdge, BoxEdge);
    Shape.Appearance := CreateUnlitAppearance(MaterialName, ColorRGB, 0.0);
    Result := TTransformNode.Create;
    Result.Translation := CenterPos;
    Result.AddChildren(Shape);
  end;

  procedure AppendUniversalRotateAndScaleHandles(const Scene: TGizmoScene;
    const AxisLen: Single);
  var
    Group: TGroupNode;
  begin
    if (Scene = nil) or (Scene.RootNode = nil) then Exit;
    Group := TGroupNode.Create;
    { Quarter-circle 3D rotation arc tubes around X, Y, Z }
    Group.AddChildren(CreateRotateArcTubeShape('MaterialRotateX', 0,
      0.64 * AxisLen, 0.032 * AxisLen, Vector3(1.00, 0.25, 0.25)));
    Group.AddChildren(CreateRotateArcTubeShape('MaterialRotateY', 1,
      0.64 * AxisLen, 0.032 * AxisLen, Vector3(0.25, 0.92, 0.32)));
    Group.AddChildren(CreateRotateArcTubeShape('MaterialRotateZ', 2,
      0.64 * AxisLen, 0.032 * AxisLen, Vector3(0.25, 0.52, 1.00)));
    { Axis scale cube tips beyond translate arrow tips + uniform center cube }
    Group.AddChildren(CreateScaleBoxTransform('MaterialScaleX',
      Vector3(1.16 * AxisLen, 0, 0), 0.16 * AxisLen, Vector3(1.00, 0.45, 0.25)));
    Group.AddChildren(CreateScaleBoxTransform('MaterialScaleY',
      Vector3(0, 1.16 * AxisLen, 0), 0.16 * AxisLen, Vector3(0.40, 1.00, 0.35)));
    Group.AddChildren(CreateScaleBoxTransform('MaterialScaleZ',
      Vector3(0, 0, 1.16 * AxisLen), 0.16 * AxisLen, Vector3(0.35, 0.68, 1.00)));
    Group.AddChildren(CreateScaleBoxTransform('MaterialScaleCenter',
      TVector3.Zero, 0.22 * AxisLen, Vector3(0.96, 0.92, 0.72)));
    Scene.RootNode.AddChildren(Group);
    Scene.ChangedAll;
  end;

var
  AxisLen: Single;
begin
  inherited;
  FPickable := true;
  FCoordSpace := csLocal;
  FGizmoSizeScale := 1.0;
  FCumulativeScaleFactor := Vector3(1, 1, 1);

  FMainSelectedObserver := TFreeNotificationObserver.Create(Self);
  FMainSelectedObserver.OnFreeNotification := {$ifdef FPC}@{$endif} MainSelectedFreeNotification;

  Boxes := TDebugTransformBoxList.Create(true);
  CreateMoreBoxes;

  RegisterTransformManipulateData;

  // Gizmo[mmSelect] remains nil
  Gizmo[mmTranslate] := CreateGizmoScene;
  Gizmo[mmTranslate].Load('castle-internal-embedded-data:/translate_final.x3dv');
  Gizmo[mmTranslate].Mode := mmTranslate;
  if not Gizmo[mmTranslate].LocalBoundingBox.IsEmpty then
    AxisLen := Max(0.5, Gizmo[mmTranslate].LocalBoundingBox.Max.Max)
  else
    AxisLen := 1.0;
  AppendPlanarGizmoHandles(Gizmo[mmTranslate], 0.22 * AxisLen, 0.44 * AxisLen);

  Gizmo[mmRotate] := CreateGizmoScene;
  Gizmo[mmRotate].Load('castle-internal-embedded-data:/rotate_final.x3dv');
  Gizmo[mmRotate].Mode := mmRotate;

  Gizmo[mmScale] := CreateGizmoScene;
  Gizmo[mmScale].Load('castle-internal-embedded-data:/scale_final.x3dv');
  Gizmo[mmScale].Mode := mmScale;
  AppendPlanarGizmoHandles(Gizmo[mmScale], 0.22 * AxisLen, 0.44 * AxisLen);

  Gizmo[mmUniversal] := CreateGizmoScene;
  Gizmo[mmUniversal].Load('castle-internal-embedded-data:/translate_final.x3dv');
  Gizmo[mmUniversal].Mode := mmUniversal;
  AppendPlanarGizmoHandles(Gizmo[mmUniversal], 0.22 * AxisLen, 0.40 * AxisLen);
  AppendUniversalRotateAndScaleHandles(Gizmo[mmUniversal], AxisLen);
end;

destructor TCastleTransformManipulate.Destroy;
begin
  FreeAndNil(Boxes);
  inherited;
end;

procedure TCastleTransformManipulate.CreateMoreBoxes;
const
  IncreaseBoxes = 8;
var
  C, I: Integer;
begin
  C := Boxes.Count;
  Boxes.Count := Boxes.Count + IncreaseBoxes;
  for I := C to Boxes.Count - 1 do
  begin
    Boxes[I] := TDebugTransformBox.Create(Self);
    Boxes[I].BoxColor := ColorOpacity(ColorSelected, 0.5);
    Boxes[I].Exists := true;
  end;
end;

procedure TCastleTransformManipulate.SetSelected(const NewSelected: array of TComponent);
var
  List: TComponentList;
  C: TComponent;
begin
  List := TComponentList.Create(false);
  try
    for C in NewSelected do
      List.Add(C);
    SetSelected(List);
  finally FreeAndNil(List) end;
end;

procedure TCastleTransformManipulate.SetSelected(const NewSelected: TComponentList);
var
  I, NewSelectedCount: Integer;
begin
  NewSelectedCount := 0;
  if NewSelected <> nil then
    for I := 0 to NewSelected.Count - 1 do
      if (NewSelected[I] is TCastleTransform) and
         { Disallow editing TCastleAbstractRootTransform transformation.
           See InspectorFilter in CGE editor for explanation, in short:
           editing TCastleAbstractRootTransform transformation is very
           unintuitive, as you transform both objects and the camera...
           so actually nothing visible happens. }
         (not (NewSelected[I] is TCastleAbstractRootTransform)) then
      begin
        if NewSelectedCount >= Boxes.Count then
          CreateMoreBoxes;
        Assert(NewSelectedCount < Boxes.Count);
        Boxes[NewSelectedCount].Parent := TCastleTransform(NewSelected[I]);
        Inc(NewSelectedCount);
      end;

  { Note: each TDebugTransformBox already observes its Parent,
    and sets own Parent=nil if the parent is freed.
    So there's no need to worry about it here anymore. }

  { Detach remaining Boxes from any parent, to not show them }
  for I := NewSelectedCount to Boxes.Count - 1 do
    Boxes[I].Parent := nil;

  FMaxSelectedCount := NewSelectedCount;

  UpdateMainSelected;
end;

procedure TCastleTransformManipulate.UpdateMainSelected;
begin
  if SelectedCount >= 1 then
    MainSelected := Selected[0]
  else
    MainSelected := nil;
end;

procedure TCastleTransformManipulate.SetMainSelected(const AValue: TCastleTransform);
begin
  if FMainSelected = AValue then Exit;

  if FMainSelected <> nil then
  begin
    if Gizmo[Mode] <> nil then
      FMainSelected.Remove(Gizmo[Mode]);
  end;

  FMainSelected := AValue;
  FMainSelectedObserver.Observed := AValue;

  if FMainSelected <> nil then
  begin
    if Gizmo[Mode] <> nil then
    begin
      FMainSelected.Add(Gizmo[Mode]);
      Gizmo[Mode].UpdateSize;
    end;
  end;
end;

procedure TCastleTransformManipulate.MainSelectedFreeNotification(const Sender: TFreeNotificationObserver);
var
  I: Integer;
begin
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent = FMainSelected then
      Boxes[I].Parent := nil;
  UpdateMainSelected;
end;

procedure TCastleTransformManipulate.SetPickable(const Value: Boolean);
var
  M: TManipulateMode;
begin
  if FPickable <> Value then
  begin
    FPickable := Value;
    for M := Low(TManipulateMode) to High(TManipulateMode) do
      if Gizmo[M] <> nil then // Gizmo[mmSelect] is nil now, nothing to show
        Gizmo[M].Pickable := Value;
  end;
end;

procedure TCastleTransformManipulate.GizmoHasTransformModifyBegin(Sender: TObject);
begin
  FIsDraggingGizmo := true;
  if (Sender is TGizmoScene) and (TGizmoScene(Sender).ActiveDragMode <> mmSelect) then
    FActiveDragSubMode := TGizmoScene(Sender).ActiveDragMode
  else
  if FMode = mmUniversal then
    FActiveDragSubMode := mmTranslate
  else
    FActiveDragSubMode := FMode;
  FCumulativeTranslateDelta := TVector3.Zero;
  FCumulativeRotateAngleRad := 0;
  FCumulativeScaleFactor := Vector3(1, 1, 1);
  if Assigned(OnTransformModifyBegin) then
    OnTransformModifyBegin(Self);
end;

procedure TCastleTransformManipulate.GizmoHasTransformModified(Sender: TObject);
begin
  if Assigned(OnTransformModified) then
    OnTransformModified(Self);
end;

procedure TCastleTransformManipulate.GizmoHasTransformModifyEnd(Sender: TObject);
begin
  FIsDraggingGizmo := false;
  if Assigned(OnTransformModifyEnd) then
    OnTransformModifyEnd(Self);
end;

procedure TCastleTransformManipulate.SetGizmoSizeScale(const AValue: Single);
var
  ClampedVal: Single;
begin
  ClampedVal := Clamped(AValue, 0.25, 4.0);
  if SameValue(FGizmoSizeScale, ClampedVal, 1e-5) then Exit;
  FGizmoSizeScale := ClampedVal;
  if (FMainSelected <> nil) and (Gizmo[Mode] <> nil) then
    Gizmo[Mode].UpdateSize;
end;

function TCastleTransformManipulate.CurrentDragSummary: String;
const
  AxisNames: array [0..2] of String = ('X', 'Y', 'Z');
var
  AxisLabel: String;
begin
  if not FIsDraggingGizmo then
    Exit('');
  case FActiveDragSubMode of
    mmTranslate:
      Result := Format('Move: dX=%+.2f  dY=%+.2f  dZ=%+.2f  (|d|=%.2f)', [
        FCumulativeTranslateDelta.X,
        FCumulativeTranslateDelta.Y,
        FCumulativeTranslateDelta.Z,
        FCumulativeTranslateDelta.Length]);
    mmRotate:
      begin
        if (FCumulativeRotateAxis >= 0) and (FCumulativeRotateAxis <= 2) then
          AxisLabel := AxisNames[FCumulativeRotateAxis]
        else
          AxisLabel := '';
        Result := Format('Rotate %s: %+.1f deg', [
          AxisLabel, RadToDeg(FCumulativeRotateAngleRad)]);
      end;
    mmScale:
      begin
        if SameValue(FCumulativeScaleFactor.X, FCumulativeScaleFactor.Y, 1e-3) and
           SameValue(FCumulativeScaleFactor.Y, FCumulativeScaleFactor.Z, 1e-3) then
          Result := Format('Scale Uniform: %.2fx (%.0f%%)', [
            FCumulativeScaleFactor.X, FCumulativeScaleFactor.X * 100.0])
        else
          Result := Format('Scale: X=%.2fx  Y=%.2fx  Z=%.2fx', [
            FCumulativeScaleFactor.X,
            FCumulativeScaleFactor.Y,
            FCumulativeScaleFactor.Z]);
      end;
    else
      Result := '';
  end;
end;

procedure TCastleTransformManipulate.SetMode(const AValue: TManipulateMode);
begin
  if FMode = AValue then Exit;

  if (FMainSelected <> nil) and (Gizmo[Mode] <> nil) then
    FMainSelected.Remove(Gizmo[Mode]);

  FMode := AValue;

  if (FMainSelected <> nil) and (Gizmo[Mode] <> nil) then
  begin
    FMainSelected.Add(Gizmo[Mode]);
    Gizmo[Mode].UpdateSize;
  end;
end;

procedure TCastleTransformManipulate.SetCoordSpace(const AValue: TManipulateCoordSpace);
begin
  if FCoordSpace = AValue then Exit;
  FCoordSpace := AValue;
  if (FMainSelected <> nil) and (Gizmo[Mode] <> nil) then
    Gizmo[Mode].UpdateSize;
end;

procedure TCastleTransformManipulate.SetPivotMode(const AValue: TManipulatePivotMode);
begin
  if FPivotMode = AValue then Exit;
  FPivotMode := AValue;
  if (FMainSelected <> nil) and (Gizmo[Mode] <> nil) then
    Gizmo[Mode].UpdateSize;
end;

function TCastleTransformManipulate.IsDescendantOfAnySelected(const T: TCastleTransform): Boolean;
var
  P: TCastleTransform;
  I: Integer;
begin
  P := T.Parent;
  while P <> nil do
  begin
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if Boxes[I].Parent = P then
        Exit(true);
    P := P.Parent;
  end;
  Result := false;
end;

function TCastleTransformManipulate.GetTransformWorkingPos(const T: TCastleTransform): TVector3;
begin
  if (T <> nil) and T.HasWorldTransform then
    Result := T.LocalToWorld(TVector3.Zero)
  else
  if T <> nil then
    Result := T.Translation
  else
    Result := TVector3.Zero;
end;

procedure TCastleTransformManipulate.SetTransformWorkingPos(
  const T: TCastleTransform; const NewWorkingPos: TVector3);
var
  WorldDelta, LocalDelta: TVector3;
begin
  if T = nil then Exit;
  if T.HasWorldTransform then
  begin
    WorldDelta := NewWorkingPos - T.LocalToWorld(TVector3.Zero);
    if not WorldDelta.IsZero then
    begin
      if (T.Parent <> nil) and T.Parent.HasWorldTransform then
        LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta)
      else
        LocalDelta := WorldDelta;
      T.Translation := T.Translation + LocalDelta;
    end;
  end else
    T.Translation := NewWorkingPos;
end;

function TCastleTransformManipulate.SelectionWorkingCenter: TVector3;
var
  I, Count: Integer;
  T: TCastleTransform;
  Sum: TVector3;
begin
  Sum := TVector3.Zero;
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Sum := Sum + GetTransformWorkingPos(T);
      Inc(Count);
    end;
  end;
  if Count > 0 then
    Result := Sum / Single(Count)
  else
    Result := TVector3.Zero;
end;

procedure TCastleTransformManipulate.ApplyTranslateDelta(const DeltaInMainParent: TVector3);
var
  I: Integer;
  T: TCastleTransform;
  WorldDelta, ItemDelta: TVector3;
  HasWorldDelta: Boolean;
begin
  HasWorldDelta := (FMainSelected <> nil) and (FMainSelected.Parent <> nil) and
    FMainSelected.Parent.HasWorldTransform;
  if HasWorldDelta then
    WorldDelta := FMainSelected.Parent.LocalToWorldDirection(DeltaInMainParent)
  else
    WorldDelta := DeltaInMainParent;
  FCumulativeTranslateDelta := FCumulativeTranslateDelta + WorldDelta;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if (FMainSelected = nil) or (T.Parent = FMainSelected.Parent) then
        ItemDelta := DeltaInMainParent
      else
      if HasWorldDelta and (T.Parent <> nil) and T.Parent.HasWorldTransform then
        ItemDelta := T.Parent.WorldToLocalDirection(WorldDelta)
      else
        ItemDelta := DeltaInMainParent;

      T.Translation := T.Translation + ItemDelta;
    end;
  end;
end;

procedure TCastleTransformManipulate.ApplyRotateDelta(const AxisCoord: Integer; const DiffAngle: Single);
var
  I, TopLevelCount: Integer;
  T: TCastleTransform;
  AxisVec, OrbitAxisVec, PivotPos, RelPos: TVector3;
begin
  FCumulativeRotateAxis := AxisCoord;
  FCumulativeRotateAngleRad := FCumulativeRotateAngleRad + DiffAngle;
  AxisVec := TVector3.One[AxisCoord];

  TopLevelCount := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
      Inc(TopLevelCount);
  end;

  if (FPivotMode = pmSelectionCenter) and (TopLevelCount > 1) then
  begin
    PivotPos := SelectionWorkingCenter;
    if (FCoordSpace = csLocal) and (FMainSelected <> nil) then
      OrbitAxisVec := RotatePointAroundAxis(FMainSelected.Rotation, AxisVec)
    else
      OrbitAxisVec := AxisVec;
  end else
  begin
    PivotPos := TVector3.Zero;
    OrbitAxisVec := AxisVec;
  end;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if (FPivotMode = pmSelectionCenter) and (TopLevelCount > 1) then
      begin
        RelPos := GetTransformWorkingPos(T) - PivotPos;
        if not RelPos.IsZero then
          SetTransformWorkingPos(T, PivotPos + RotatePointAroundAxisRad(DiffAngle, RelPos, OrbitAxisVec));
      end;

      if FCoordSpace = csWorld then
        T.Rotation := (
          QuatFromAxisAngle(AxisVec, DiffAngle) *
          QuatFromAxisAngle(T.Rotation)).
          ToAxisAngle
      else
        T.Rotation := (
          QuatFromAxisAngle(T.Rotation) *
          QuatFromAxisAngle(AxisVec, DiffAngle)).
          ToAxisAngle;
    end;
  end;
end;

procedure TCastleTransformManipulate.ApplyScaleMultiplier(const ScaleMultiplier: TVector3);
var
  I: Integer;
  T: TCastleTransform;
begin
  FCumulativeScaleFactor := FCumulativeScaleFactor * ScaleMultiplier;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
      T.Scale := T.Scale * ScaleMultiplier;
  end;
end;

procedure TCastleTransformManipulate.TranslateSelected(const RawDelta: TVector3);
var
  Delta: TVector3;
  I: Integer;
begin
  if FMainSelected = nil then Exit;

  Delta := RawDelta;
  if FTranslateSnap > 0 then
    for I := 0 to 2 do
      Delta.Data[I] := Round(Delta.Data[I] / FTranslateSnap) * FTranslateSnap;

  if Delta.IsPerfectlyZero then Exit;

  if FCoordSpace = csLocal then
    Delta := RotatePointAroundAxis(FMainSelected.Rotation, Delta);

  ApplyTranslateDelta(Delta);
  if Gizmo[Mode] <> nil then
    Gizmo[Mode].UpdateSize;
  GizmoHasTransformModified(Self);
end;

procedure TCastleTransformManipulate.RotateSelected(const Axis: T3DAxis; const RawAngleRad: Single);
var
  Angle: Single;
begin
  if FMainSelected = nil then Exit;

  Angle := RawAngleRad;
  if FRotateSnap > 0 then
    Angle := Round(Angle / FRotateSnap) * FRotateSnap;

  if IsZero(Angle) then Exit;

  ApplyRotateDelta(Axis, Angle);
  if Gizmo[Mode] <> nil then
    Gizmo[Mode].UpdateSize;
  GizmoHasTransformModified(Self);
end;

procedure TCastleTransformManipulate.ScaleSelected(const RawScaleDelta: TVector3);
var
  Delta, NewScale: TVector3;
  I: Integer;
  T: TCastleTransform;
  ModifiedAny: Boolean;
begin
  if FMainSelected = nil then Exit;

  Delta := RawScaleDelta;
  if FScaleSnap > 0 then
    for I := 0 to 2 do
      Delta.Data[I] := Round(Delta.Data[I] / FScaleSnap) * FScaleSnap;

  if Delta.IsPerfectlyZero then Exit;

  ModifiedAny := false;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      NewScale := T.Scale + Delta;
      if (Abs(NewScale.X) >= 1e-4) and
         (Abs(NewScale.Y) >= 1e-4) and
         (Abs(NewScale.Z) >= 1e-4) then
      begin
        T.Scale := NewScale;
        ModifiedAny := true;
      end;
    end;
  end;

  if ModifiedAny then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
  end;
end;

function TCastleTransformManipulate.TranslateSelectedPlanar(
  const PlaneNormalAxis: T3DAxis; const PlanarDelta: TVector3): Boolean;
var
  Delta: TVector3;
  I: Integer;
begin
  Result := false;
  if FMainSelected = nil then Exit;

  Delta := PlanarDelta;
  Delta.Data[PlaneNormalAxis] := 0;
  if FTranslateSnap > 0 then
    for I := 0 to 2 do
      if I <> PlaneNormalAxis then
        Delta.Data[I] := Round(Delta.Data[I] / FTranslateSnap) * FTranslateSnap;

  if Delta.IsPerfectlyZero then Exit;

  if FCoordSpace = csLocal then
    Delta := RotatePointAroundAxis(FMainSelected.Rotation, Delta);

  ApplyTranslateDelta(Delta);
  if Gizmo[Mode] <> nil then
    Gizmo[Mode].UpdateSize;
  GizmoHasTransformModified(Self);
  Result := true;
end;

function TCastleTransformManipulate.ScaleSelectedPlanar(
  const PlaneNormalAxis: T3DAxis; const PlanarFactor: Single): Boolean;
var
  I: Integer;
  C1, C2: T3DAxis;
  T: TCastleTransform;
  NewScale: TVector3;
begin
  Result := false;
  if (FMainSelected = nil) or (Abs(PlanarFactor) < 1e-4) or
     SameValue(PlanarFactor, 1.0, 1e-5) then
    Exit;

  RestOf3DCoordsCycle(PlaneNormalAxis, C1, C2);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      NewScale := T.Scale;
      NewScale.Data[C1] := NewScale.Data[C1] * PlanarFactor;
      NewScale.Data[C2] := NewScale.Data[C2] * PlanarFactor;
      if FScaleSnap > 0 then
      begin
        NewScale.Data[C1] := Round(NewScale.Data[C1] / FScaleSnap) * FScaleSnap;
        NewScale.Data[C2] := Round(NewScale.Data[C2] / FScaleSnap) * FScaleSnap;
      end;
      if (Abs(NewScale.X) >= 1e-4) and
         (Abs(NewScale.Y) >= 1e-4) and
         (Abs(NewScale.Z) >= 1e-4) and
         (not TVector3.Equals(NewScale, T.Scale)) then
      begin
        T.Scale := NewScale;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
  end;
end;

procedure TCastleTransformManipulate.AlignSelected(const Axis: T3DAxis; const Target: TAlignTarget);
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  Pos: TVector3;
  MinCoord, MaxCoord, TargetCoord: Single;
  ModifiedAny: Boolean;
begin
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  MinCoord := GetTransformWorkingPos(Items[0])[Axis];
  MaxCoord := MinCoord;
  for I := 1 to Count - 1 do
  begin
    Pos := GetTransformWorkingPos(Items[I]);
    if Pos[Axis] < MinCoord then MinCoord := Pos[Axis];
    if Pos[Axis] > MaxCoord then MaxCoord := Pos[Axis];
  end;

  case Target of
    atPrimary:
      if FMainSelected <> nil then
        TargetCoord := GetTransformWorkingPos(FMainSelected)[Axis]
      else
        TargetCoord := GetTransformWorkingPos(Items[0])[Axis];
    atMin: TargetCoord := MinCoord;
    atCenter: TargetCoord := 0.5 * (MinCoord + MaxCoord);
    atMax: TargetCoord := MaxCoord;
  end;

  ModifiedAny := false;
  for I := 0 to Count - 1 do
  begin
    Pos := GetTransformWorkingPos(Items[I]);
    if not SameValue(Pos[Axis], TargetCoord) then
    begin
      Pos.Data[Axis] := TargetCoord;
      SetTransformWorkingPos(Items[I], Pos);
      ModifiedAny := true;
    end;
  end;

  if ModifiedAny then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

procedure TCastleTransformManipulate.DistributeSelected(const Axis: T3DAxis);
var
  Items: array of TCastleTransform;
  Coords: array of Single;
  I, J, Count: Integer;
  T, TempT: TCastleTransform;
  TempCoord, MinCoord, MaxCoord, Step, TargetCoord: Single;
  Pos: TVector3;
  ModifiedAny: Boolean;
begin
  SetLength(Items, FMaxSelectedCount);
  SetLength(Coords, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Coords[Count] := GetTransformWorkingPos(T)[Axis];
      Inc(Count);
    end;
  end;
  if Count < 3 then Exit;

  { Sort transforms by ascending coordinate along Axis. }
  for I := 0 to Count - 2 do
    for J := I + 1 to Count - 1 do
      if Coords[J] < Coords[I] then
      begin
        TempCoord := Coords[I];
        Coords[I] := Coords[J];
        Coords[J] := TempCoord;

        TempT := Items[I];
        Items[I] := Items[J];
        Items[J] := TempT;
      end;

  MinCoord := Coords[0];
  MaxCoord := Coords[Count - 1];
  Step := (MaxCoord - MinCoord) / Single(Count - 1);

  ModifiedAny := false;
  for I := 1 to Count - 2 do
  begin
    TargetCoord := MinCoord + Step * Single(I);
    Pos := GetTransformWorkingPos(Items[I]);
    if not SameValue(Pos[Axis], TargetCoord) then
    begin
      Pos.Data[Axis] := TargetCoord;
      SetTransformWorkingPos(Items[I], Pos);
      ModifiedAny := true;
    end;
  end;

  if ModifiedAny then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.StackSelected(
  const Axis: T3DAxis; const Spacing: Single): Boolean;
var
  Items: array of TCastleTransform;
  Coords: array of Single;
  Count, I, J: Integer;
  T, TempT: TCastleTransform;
  TempCoord, PrevMax, CurMin, CurMax, DeltaAxis: Single;
  BBox: TBox3D;
  Pos: TVector3;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  SetLength(Coords, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Coords[Count] := GetTransformWorkingPos(T)[Axis];
      Inc(Count);
    end;
  end;
  if Count < 2 then Exit;

  { Sort transforms by ascending coordinate along Axis. }
  for I := 0 to Count - 2 do
    for J := I + 1 to Count - 1 do
      if Coords[J] < Coords[I] then
      begin
        TempCoord := Coords[I];
        Coords[I] := Coords[J];
        Coords[J] := TempCoord;

        TempT := Items[I];
        Items[I] := Items[J];
        Items[J] := TempT;
      end;

  if Items[0].HasWorldTransform then
    BBox := Items[0].WorldBoundingBox
  else
    BBox := Items[0].BoundingBox;

  if not BBox.IsEmpty then
    PrevMax := BBox.Max[Axis]
  else
    PrevMax := GetTransformWorkingPos(Items[0])[Axis];

  for I := 1 to Count - 1 do
  begin
    Pos := GetTransformWorkingPos(Items[I]);
    if Items[I].HasWorldTransform then
      BBox := Items[I].WorldBoundingBox
    else
      BBox := Items[I].BoundingBox;

    if not BBox.IsEmpty then
    begin
      CurMin := BBox.Min[Axis];
      CurMax := BBox.Max[Axis];
    end else
    begin
      CurMin := Pos[Axis];
      CurMax := Pos[Axis];
    end;

    DeltaAxis := (PrevMax + Spacing) - CurMin;
    if not SameValue(DeltaAxis, 0) then
    begin
      Pos.Data[Axis] := Pos[Axis] + DeltaAxis;
      SetTransformWorkingPos(Items[I], Pos);
      Result := true;
    end;

    PrevMax := (PrevMax + Spacing) + (CurMax - CurMin);
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapSelectedToGrid: Boolean;
var
  I, C: Integer;
  T: TCastleTransform;
  Snapped: TVector3;
begin
  Result := false;
  if (SelectedCount = 0) or (FTranslateSnap <= 0) then Exit;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Snapped := T.Translation;
      for C := 0 to 2 do
        Snapped.Data[C] := Round(Snapped.Data[C] / FTranslateSnap) * FTranslateSnap;
      if not TVector3.Equals(Snapped, T.Translation) then
      begin
        T.Translation := Snapped;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapToFloor(const AlignToNormal: Boolean): Boolean;
var
  I: Integer;
  T: TCastleTransform;
  SavedPickable: array of Boolean;
  SavedGizmoPickable: Boolean;
  GravityUp, DownDir, RayOrigin, WorldDelta, LocalDelta: TVector3;
  WorldNormal, TargetUpInParent, CurrentUpInParent, RotAxis: TVector3;
  BBox: TBox3D;
  HalfHeight, HitDistance, RotAngle: Single;
  RayHit: TRayCollision;
begin
  Result := false;
  if SelectedCount = 0 then Exit;

  SavedGizmoPickable := Pickable;
  SetLength(SavedPickable, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent <> nil then
    begin
      SavedPickable[I] := Boxes[I].Parent.Pickable;
      Boxes[I].Parent.Pickable := false;
    end;
  Pickable := false;
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
    begin
      T := Boxes[I].Parent;
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) and
         (T.World <> nil) and T.HasWorldTransform then
      begin
        GravityUp := T.World.GravityUp;
        if GravityUp.IsZero then
          GravityUp := Vector3(0, 1, 0)
        else
          GravityUp := GravityUp.Normalize;
        DownDir := -GravityUp;

        BBox := T.WorldBoundingBox;
        if not BBox.IsEmpty then
        begin
          RayOrigin := BBox.Center;
          HalfHeight := 0.5 * (
            Abs(GravityUp.X) * BBox.SizeX +
            Abs(GravityUp.Y) * BBox.SizeY +
            Abs(GravityUp.Z) * BBox.SizeZ);
        end else
        begin
          RayOrigin := T.LocalToWorld(TVector3.Zero);
          HalfHeight := 0;
        end;

        RayHit := T.World.WorldRay(RayOrigin, DownDir);
        if RayHit <> nil then
        try
          if RayHit.Transform <> nil then
          begin
            HitDistance := RayHit.Distance;

            if AlignToNormal then
            begin
              if (RayHit.Count > 0) and (RayHit.First.Triangle <> nil) and
                 (RayHit.First.Item <> nil) and RayHit.First.Item.HasWorldTransform then
                WorldNormal := RayHit.First.Item.LocalToWorldDirection(RayHit.First.Triangle^.SceneSpace.Normal)
              else
              if (RayHit.Count > 0) and (RayHit.First.Item <> nil) and
                 RayHit.First.Item.HasWorldTransform then
                WorldNormal := RayHit.First.Item.LocalToWorldDirection(Vector3(0, 1, 0))
              else
                WorldNormal := GravityUp;

              if not WorldNormal.IsZero then
              begin
                WorldNormal := WorldNormal.Normalize;
                if TVector3.DotProduct(WorldNormal, DownDir) > 0 then
                  WorldNormal := -WorldNormal;

                if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                  TargetUpInParent := T.Parent.WorldToLocalDirection(WorldNormal).Normalize
                else
                  TargetUpInParent := WorldNormal;

                CurrentUpInParent := RotatePointAroundAxis(T.Rotation, Vector3(0, 1, 0)).Normalize;
                RotAngle := RotationAngleRadBetweenVectors(CurrentUpInParent, TargetUpInParent);
                if Abs(RotAngle) > 1e-4 then
                begin
                  RotAxis := TVector3.CrossProduct(CurrentUpInParent, TargetUpInParent);
                  if RotAxis.IsZero then
                    RotAxis := AnyOrthogonalVector(CurrentUpInParent);
                  T.Rotation := (QuatFromAxisAngle(RotAxis, RotAngle, true) *
                    QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle;
                  Result := true;
                end;
              end;
            end;

            WorldDelta := DownDir * (HitDistance - HalfHeight);
            if not WorldDelta.IsZero then
            begin
              if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta)
              else
                LocalDelta := WorldDelta;

              T.Translation := T.Translation + LocalDelta;
              Result := true;
            end;
          end;
        finally
          FreeAndNil(RayHit);
        end;
      end;
    end;
  finally
    Pickable := SavedGizmoPickable;
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if Boxes[I].Parent <> nil then
        Boxes[I].Parent.Pickable := SavedPickable[I];
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.MirrorSelected(const Axis: T3DAxis): Boolean;
var
  Items: array of TCastleTransform;
  I, C, Count: Integer;
  T: TCastleTransform;
  PivotCoord, NewCoord: Single;
  Pos: TVector3;
  Rot: TVector4;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;
  if Count = 0 then Exit;

  if (Count > 1) and (FPivotMode = pmSelectionCenter) then
    PivotCoord := SelectionWorkingCenter[Axis]
  else
  if (Count > 1) and (FMainSelected <> nil) then
    PivotCoord := GetTransformWorkingPos(FMainSelected)[Axis]
  else
    PivotCoord := 0;

  for I := 0 to Count - 1 do
  begin
    T := Items[I];
    Pos := GetTransformWorkingPos(T);
    NewCoord := 2 * PivotCoord - Pos[Axis];
    if not SameValue(Pos[Axis], NewCoord) then
    begin
      Pos.Data[Axis] := NewCoord;
      SetTransformWorkingPos(T, Pos);
      Result := true;
    end;

    Rot := T.Rotation;
    if not SameValue(Rot.W, 0) then
    begin
      for C := 0 to 2 do
        if C <> Axis then
          Rot.Data[C] := -Rot.Data[C];
      if not TVector4.Equals(Rot, T.Rotation) then
      begin
        T.Rotation := Rot;
        Result := true;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.RotateSelected90(
  const Axis: T3DAxis; const Clockwise: Boolean): Boolean;
var
  SavedSnap, StepAngle: Single;
begin
  Result := false;
  if (SelectedCount = 0) or (FMainSelected = nil) then Exit;

  SavedSnap := FRotateSnap;
  FRotateSnap := 0;
  try
    if Clockwise then
      StepAngle := -0.5 * Pi
    else
      StepAngle := 0.5 * Pi;
    RotateSelected(Axis, StepAngle);
    GizmoHasTransformModifyEnd(Self);
    Result := true;
  finally
    FRotateSnap := SavedSnap;
  end;
end;

function TCastleTransformManipulate.RandomizeSelected(
  const MaxYawRad: Single; const ScaleMin, ScaleMax: Single;
  const MaxPositionJitter: Single): Boolean;
var
  I: Integer;
  T: TCastleTransform;
  YawAngle, ScaleFactor: Single;
  Jitter: TVector3;
begin
  Result := false;
  if SelectedCount = 0 then Exit;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if MaxYawRad > 0 then
      begin
        YawAngle := (Random * 2.0 - 1.0) * MaxYawRad;
        if Abs(YawAngle) > 1e-6 then
        begin
          T.Rotation := (QuatFromAxisAngle(Vector3(0, 1, 0), YawAngle, true) *
            QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle;
          Result := true;
        end;
      end;

      if (ScaleMin > 0) and (ScaleMax >= ScaleMin) and
         ((not SameValue(ScaleMin, 1.0)) or (not SameValue(ScaleMax, 1.0))) then
      begin
        ScaleFactor := ScaleMin + Random * (ScaleMax - ScaleMin);
        if Abs(ScaleFactor) >= 1e-4 then
        begin
          T.Scale := T.Scale * ScaleFactor;
          Result := true;
        end;
      end;

      if MaxPositionJitter > 0 then
      begin
        Jitter := Vector3(
          (Random * 2.0 - 1.0) * MaxPositionJitter,
          0,
          (Random * 2.0 - 1.0) * MaxPositionJitter);
        if not Jitter.IsZero then
        begin
          T.Translation := T.Translation + Jitter;
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapSelectedToRay(
  const RayOrigin, RayDirection: TVector3;
  const SnapToNearestVertex: Boolean;
  const AlignToNormal: Boolean): Boolean;
var
  I, K: Integer;
  T: TCastleTransform;
  SavedPickable: array of Boolean;
  SavedGizmoPickable: Boolean;
  NormDir, HitWorldPoint, TargetWorldPoint, VWorld, BestVertexWorld: TVector3;
  PivotWorldPos, WorldDelta, LocalDelta: TVector3;
  WorldNormal, TargetUpInParent, CurrentUpInParent, RotAxis: TVector3;
  DistSqr, BestDistSqr, RotAngle: Single;
  Corners: TBoxCorners;
  RayHit: TRayCollision;
begin
  Result := false;
  if (SelectedCount = 0) or (FMainSelected = nil) or
     (FMainSelected.World = nil) or RayDirection.IsZero then
    Exit;

  NormDir := RayDirection.Normalize;
  SavedGizmoPickable := Pickable;
  SetLength(SavedPickable, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent <> nil then
    begin
      SavedPickable[I] := Boxes[I].Parent.Pickable;
      Boxes[I].Parent.Pickable := false;
    end;
  Pickable := false;
  try
    RayHit := FMainSelected.World.WorldRay(RayOrigin, NormDir);
    if RayHit <> nil then
    try
      if RayHit.Transform <> nil then
      begin
        HitWorldPoint := RayOrigin + NormDir * RayHit.Distance;
        TargetWorldPoint := HitWorldPoint;

        if SnapToNearestVertex and (RayHit.Count > 0) and
           (RayHit.First.Item <> nil) and RayHit.First.Item.HasWorldTransform then
        begin
          if RayHit.First.Triangle <> nil then
          begin
            BestVertexWorld := RayHit.First.Item.LocalToWorld(
              RayHit.First.Triangle^.SceneSpace.Triangle.Data[0]);
            BestDistSqr := PointsDistanceSqr(BestVertexWorld, HitWorldPoint);
            for K := 1 to 2 do
            begin
              VWorld := RayHit.First.Item.LocalToWorld(
                RayHit.First.Triangle^.SceneSpace.Triangle.Data[K]);
              DistSqr := PointsDistanceSqr(VWorld, HitWorldPoint);
              if DistSqr < BestDistSqr then
              begin
                BestDistSqr := DistSqr;
                BestVertexWorld := VWorld;
              end;
            end;
            TargetWorldPoint := BestVertexWorld;
          end else
          if not RayHit.First.Item.BoundingBox.IsEmpty then
          begin
            RayHit.First.Item.BoundingBox.Corners(Corners);
            BestVertexWorld := RayHit.First.Item.LocalToWorld(Corners[0]);
            BestDistSqr := PointsDistanceSqr(BestVertexWorld, HitWorldPoint);
            for K := 1 to 7 do
            begin
              VWorld := RayHit.First.Item.LocalToWorld(Corners[K]);
              DistSqr := PointsDistanceSqr(VWorld, HitWorldPoint);
              if DistSqr < BestDistSqr then
              begin
                BestDistSqr := DistSqr;
                BestVertexWorld := VWorld;
              end;
            end;
            TargetWorldPoint := BestVertexWorld;
          end;
        end;

        if (SelectedCount > 1) and (FPivotMode = pmSelectionCenter) then
          PivotWorldPos := SelectionWorkingCenter
        else
        if FMainSelected.HasWorldTransform then
          PivotWorldPos := FMainSelected.LocalToWorld(TVector3.Zero)
        else
          PivotWorldPos := GetTransformWorkingPos(FMainSelected);

        WorldDelta := TargetWorldPoint - PivotWorldPos;

        WorldNormal := TVector3.Zero;
        if AlignToNormal then
        begin
          if (RayHit.Count > 0) and (RayHit.First.Triangle <> nil) and
             (RayHit.First.Item <> nil) and RayHit.First.Item.HasWorldTransform then
            WorldNormal := RayHit.First.Item.LocalToWorldDirection(RayHit.First.Triangle^.SceneSpace.Normal)
          else
          if (RayHit.Count > 0) and (RayHit.First.Item <> nil) and
             RayHit.First.Item.HasWorldTransform then
            WorldNormal := RayHit.First.Item.LocalToWorldDirection(Vector3(0, 1, 0))
          else
            WorldNormal := FMainSelected.World.GravityUp;

          if not WorldNormal.IsZero then
          begin
            WorldNormal := WorldNormal.Normalize;
            if TVector3.DotProduct(WorldNormal, NormDir) > 0 then
              WorldNormal := -WorldNormal;
          end;
        end;

        for I := 0 to Integer(FMaxSelectedCount) - 1 do
        begin
          T := Boxes[I].Parent;
          if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
          begin
            if AlignToNormal and (not WorldNormal.IsZero) then
            begin
              if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                TargetUpInParent := T.Parent.WorldToLocalDirection(WorldNormal).Normalize
              else
                TargetUpInParent := WorldNormal;

              CurrentUpInParent := RotatePointAroundAxis(T.Rotation, Vector3(0, 1, 0)).Normalize;
              RotAngle := RotationAngleRadBetweenVectors(CurrentUpInParent, TargetUpInParent);
              if Abs(RotAngle) > 1e-4 then
              begin
                RotAxis := TVector3.CrossProduct(CurrentUpInParent, TargetUpInParent);
                if RotAxis.IsZero then
                  RotAxis := AnyOrthogonalVector(CurrentUpInParent);
                T.Rotation := (QuatFromAxisAngle(RotAxis, RotAngle, true) *
                  QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle;
                Result := true;
              end;
            end;

            if not WorldDelta.IsZero then
            begin
              if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta)
              else
                LocalDelta := WorldDelta;

              T.Translation := T.Translation + LocalDelta;
              Result := true;
            end;
          end;
        end;
      end;
    finally
      FreeAndNil(RayHit);
    end;
  finally
    Pickable := SavedGizmoPickable;
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if Boxes[I].Parent <> nil then
        Boxes[I].Parent.Pickable := SavedPickable[I];
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.MeasureSelectedDistance(
  out WorldDelta: TVector3): Single;
var
  T0, T1: TCastleTransform;
  Pos0, Pos1: TVector3;
begin
  WorldDelta := TVector3.Zero;
  Result := -1;
  if SelectedCount < 2 then
    Exit;

  T0 := Selected[0];
  T1 := Selected[1];
  if T0.HasWorldTransform then
    Pos0 := T0.LocalToWorld(TVector3.Zero)
  else
    Pos0 := GetTransformWorkingPos(T0);

  if T1.HasWorldTransform then
    Pos1 := T1.LocalToWorld(TVector3.Zero)
  else
    Pos1 := GetTransformWorkingPos(T1);

  WorldDelta := Pos1 - Pos0;
  Result := WorldDelta.Length;
end;

function TCastleTransformManipulate.MeasureRayDistanceFromSelected(
  const RayOrigin, RayDirection: TVector3;
  out HitWorldPoint, WorldDelta: TVector3): Single;
var
  I: Integer;
  SavedPickable: array of Boolean;
  SavedGizmoPickable: Boolean;
  NormDir, PivotWorldPos: TVector3;
  RayHit: TRayCollision;
begin
  HitWorldPoint := TVector3.Zero;
  WorldDelta := TVector3.Zero;
  Result := -1;
  if (SelectedCount = 0) or (FMainSelected = nil) or
     (FMainSelected.World = nil) or RayDirection.IsZero then
    Exit;

  NormDir := RayDirection.Normalize;
  SavedGizmoPickable := Pickable;
  SetLength(SavedPickable, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent <> nil then
    begin
      SavedPickable[I] := Boxes[I].Parent.Pickable;
      Boxes[I].Parent.Pickable := false;
    end;
  Pickable := false;
  try
    RayHit := FMainSelected.World.WorldRay(RayOrigin, NormDir);
    if RayHit <> nil then
    try
      if RayHit.Transform <> nil then
      begin
        HitWorldPoint := RayOrigin + NormDir * RayHit.Distance;
        if (SelectedCount > 1) and (FPivotMode = pmSelectionCenter) then
          PivotWorldPos := SelectionWorkingCenter
        else
        if FMainSelected.HasWorldTransform then
          PivotWorldPos := FMainSelected.LocalToWorld(TVector3.Zero)
        else
          PivotWorldPos := GetTransformWorkingPos(FMainSelected);

        WorldDelta := HitWorldPoint - PivotWorldPos;
        Result := WorldDelta.Length;
      end;
    finally
      FreeAndNil(RayHit);
    end;
  finally
    Pickable := SavedGizmoPickable;
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if Boxes[I].Parent <> nil then
        Boxes[I].Parent.Pickable := SavedPickable[I];
  end;
end;

function TCastleTransformManipulate.ProjectSelectedAlongDirection(
  const WorldDirection: TVector3; const AlignToNormal: Boolean): Boolean;
var
  I: Integer;
  T: TCastleTransform;
  SavedPickable: array of Boolean;
  SavedGizmoPickable: Boolean;
  NormDir, RayOrigin, WorldDelta, LocalDelta: TVector3;
  WorldNormal, TargetUpInParent, CurrentUpInParent, RotAxis: TVector3;
  BBox: TBox3D;
  HalfExtent, HitDistance, RotAngle: Single;
  RayHit: TRayCollision;
begin
  Result := false;
  if (SelectedCount = 0) or WorldDirection.IsZero then Exit;

  NormDir := WorldDirection.Normalize;
  SavedGizmoPickable := Pickable;
  SetLength(SavedPickable, FMaxSelectedCount);
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
    if Boxes[I].Parent <> nil then
    begin
      SavedPickable[I] := Boxes[I].Parent.Pickable;
      Boxes[I].Parent.Pickable := false;
    end;
  Pickable := false;
  try
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
    begin
      T := Boxes[I].Parent;
      if (T <> nil) and (not IsDescendantOfAnySelected(T)) and
         (T.World <> nil) and T.HasWorldTransform then
      begin
        BBox := T.WorldBoundingBox;
        if not BBox.IsEmpty then
        begin
          RayOrigin := BBox.Center;
          HalfExtent := 0.5 * (
            Abs(NormDir.X) * BBox.SizeX +
            Abs(NormDir.Y) * BBox.SizeY +
            Abs(NormDir.Z) * BBox.SizeZ);
        end else
        begin
          RayOrigin := T.LocalToWorld(TVector3.Zero);
          HalfExtent := 0;
        end;

        RayHit := T.World.WorldRay(RayOrigin, NormDir);
        if RayHit <> nil then
        try
          if RayHit.Transform <> nil then
          begin
            HitDistance := RayHit.Distance;

            if AlignToNormal then
            begin
              if (RayHit.Count > 0) and (RayHit.First.Triangle <> nil) and
                 (RayHit.First.Item <> nil) and RayHit.First.Item.HasWorldTransform then
                WorldNormal := RayHit.First.Item.LocalToWorldDirection(RayHit.First.Triangle^.SceneSpace.Normal)
              else
              if (RayHit.Count > 0) and (RayHit.First.Item <> nil) and
                 RayHit.First.Item.HasWorldTransform then
                WorldNormal := RayHit.First.Item.LocalToWorldDirection(Vector3(0, 1, 0))
              else
                WorldNormal := -NormDir;

              if not WorldNormal.IsZero then
              begin
                WorldNormal := WorldNormal.Normalize;
                if TVector3.DotProduct(WorldNormal, NormDir) > 0 then
                  WorldNormal := -WorldNormal;

                if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                  TargetUpInParent := T.Parent.WorldToLocalDirection(WorldNormal).Normalize
                else
                  TargetUpInParent := WorldNormal;

                CurrentUpInParent := RotatePointAroundAxis(T.Rotation, Vector3(0, 1, 0)).Normalize;
                RotAngle := RotationAngleRadBetweenVectors(CurrentUpInParent, TargetUpInParent);
                if Abs(RotAngle) > 1e-4 then
                begin
                  RotAxis := TVector3.CrossProduct(CurrentUpInParent, TargetUpInParent);
                  if RotAxis.IsZero then
                    RotAxis := AnyOrthogonalVector(CurrentUpInParent);
                  T.Rotation := (QuatFromAxisAngle(RotAxis, RotAngle, true) *
                    QuatFromAxisAngle(T.Rotation, true)).ToAxisAngle;
                  Result := true;
                end;
              end;
            end;

            WorldDelta := NormDir * (HitDistance - HalfExtent);
            if not WorldDelta.IsZero then
            begin
              if (T.Parent <> nil) and T.Parent.HasWorldTransform then
                LocalDelta := T.Parent.WorldToLocalDirection(WorldDelta)
              else
                LocalDelta := WorldDelta;

              T.Translation := T.Translation + LocalDelta;
              Result := true;
            end;
          end;
        finally
          FreeAndNil(RayHit);
        end;
      end;
    end;
  finally
    Pickable := SavedGizmoPickable;
    for I := 0 to Integer(FMaxSelectedCount) - 1 do
      if Boxes[I].Parent <> nil then
        Boxes[I].Parent.Pickable := SavedPickable[I];
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.DistributeSelectedGaps(const Axis: T3DAxis): Boolean;
var
  Items: array of TCastleTransform;
  ItemMin, ItemMax: array of Single;
  Count, I, J: Integer;
  T, TempT: TCastleTransform;
  BBox: TBox3D;
  Pos: TVector3;
  TempVal, TotalExtent, OverallSpan, Gap, PrevMax, DeltaAxis: Single;
begin
  Result := false;
  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 3 then Exit;

  for I := 0 to Count - 2 do
    for J := I + 1 to Count - 1 do
      if GetTransformWorkingPos(Items[J])[Axis] < GetTransformWorkingPos(Items[I])[Axis] then
      begin
        TempT := Items[I];
        Items[I] := Items[J];
        Items[J] := TempT;
      end;

  SetLength(ItemMin, Count);
  SetLength(ItemMax, Count);
  TotalExtent := 0;
  for I := 0 to Count - 1 do
  begin
    Pos := GetTransformWorkingPos(Items[I]);
    if Items[I].HasWorldTransform then
      BBox := Items[I].WorldBoundingBox
    else
      BBox := Items[I].BoundingBox;

    if not BBox.IsEmpty then
    begin
      ItemMin[I] := BBox.Min[Axis];
      ItemMax[I] := BBox.Max[Axis];
    end else
    begin
      ItemMin[I] := Pos[Axis];
      ItemMax[I] := Pos[Axis];
    end;
    TotalExtent := TotalExtent + (ItemMax[I] - ItemMin[I]);
  end;

  OverallSpan := ItemMax[Count - 1] - ItemMin[0];
  Gap := (OverallSpan - TotalExtent) / (Count - 1);
  PrevMax := ItemMax[0];

  for I := 1 to Count - 2 do
  begin
    Pos := GetTransformWorkingPos(Items[I]);
    DeltaAxis := (PrevMax + Gap) - ItemMin[I];
    if not SameValue(DeltaAxis, 0, 1e-5) then
    begin
      Pos.Data[Axis] := Pos[Axis] + DeltaAxis;
      SetTransformWorkingPos(Items[I], Pos);
      Result := true;
    end;
    TempVal := ItemMax[I] - ItemMin[I];
    PrevMax := (PrevMax + Gap) + TempVal;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SnapSelectedRotationAndScaleToGrid: Boolean;
var
  I, C: Integer;
  T: TCastleTransform;
  Rot: TVector4;
  Scl: TVector3;
  SnappedAngle, SnappedScale: Single;
begin
  Result := false;
  if (SelectedCount = 0) or ((FRotateSnap <= 0) and (FScaleSnap <= 0)) then
    Exit;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if FRotateSnap > 0 then
      begin
        Rot := T.Rotation;
        SnappedAngle := Round(Rot.W / FRotateSnap) * FRotateSnap;
        if not SameValue(Rot.W, SnappedAngle, 1e-5) then
        begin
          Rot.W := SnappedAngle;
          T.Rotation := Rot;
          Result := true;
        end;
      end;

      if FScaleSnap > 0 then
      begin
        Scl := T.Scale;
        for C := 0 to 2 do
        begin
          SnappedScale := Round(Scl.Data[C] / FScaleSnap) * FScaleSnap;
          if SameValue(SnappedScale, 0, 1e-5) then
            SnappedScale := FScaleSnap;
          Scl.Data[C] := SnappedScale;
        end;
        if not TVector3.Equals(Scl, T.Scale) then
        begin
          T.Scale := Scl;
          Result := true;
        end;
      end;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.SwapSelectedPositions: Boolean;
var
  Items: array of TCastleTransform;
  OrigPos: array of TVector3;
  I, Count: Integer;
  T: TCastleTransform;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  SetLength(OrigPos, Count);
  for I := 0 to Count - 1 do
    OrigPos[I] := GetTransformWorkingPos(Items[I]);

  for I := 0 to Count - 1 do
    if not TVector3.Equals(OrigPos[I], OrigPos[(I + 1) mod Count]) then
    begin
      SetTransformWorkingPos(Items[I], OrigPos[(I + 1) mod Count]);
      Result := true;
    end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.MatchSelectedSize(const Axis: Integer): Boolean;
var
  Items: array of TCastleTransform;
  I, A, Count: Integer;
  T: TCastleTransform;
  RefBox, CurBox: TBox3D;
  RefSizes, CurSizes, NewScale: TVector3;
begin
  Result := false;
  if (Axis > 2) or (SelectedCount < 2) then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  if Items[0].HasWorldTransform then
    RefBox := Items[0].WorldBoundingBox
  else
    RefBox := Items[0].BoundingBox;
  if RefBox.IsEmpty then Exit;
  RefSizes := RefBox.Size;

  for I := 1 to Count - 1 do
  begin
    if Items[I].HasWorldTransform then
      CurBox := Items[I].WorldBoundingBox
    else
      CurBox := Items[I].BoundingBox;
    if CurBox.IsEmpty then Continue;

    CurSizes := CurBox.Size;
    NewScale := Items[I].Scale;

    if Axis >= 0 then
    begin
      if (RefSizes[Axis] > 1e-5) and (CurSizes[Axis] > 1e-5) then
        NewScale.Data[Axis] := NewScale.Data[Axis] * (RefSizes[Axis] / CurSizes[Axis]);
    end else
    begin
      for A := 0 to 2 do
        if (RefSizes[A] > 1e-5) and (CurSizes[A] > 1e-5) then
          NewScale.Data[A] := NewScale.Data[A] * (RefSizes[A] / CurSizes[A]);
    end;

    if not TVector3.Equals(NewScale, Items[I].Scale) then
    begin
      Items[I].Scale := NewScale;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.LookAtWorldPoint(
  const TargetWorldPos: TVector3): Boolean;

  function OrientTransformTowards(const T: TCastleTransform;
    const TargetPos: TVector3): Boolean;
  var
    CurPos, CurDir, CurUp, NewDir, NewUp, GravityUp, Side: TVector3;
  begin
    Result := false;
    if T.HasWorldTransform then
      T.GetWorldView(CurPos, CurDir, CurUp)
    else
    begin
      CurPos := T.Translation;
      CurDir := T.Direction;
      CurUp := T.Up;
    end;

    NewDir := TargetPos - CurPos;
    if NewDir.IsZero(1e-5) then Exit;
    NewDir := NewDir.Normalize;

    if T.World <> nil then
      GravityUp := T.World.GravityUp
    else
      GravityUp := Vector3(0, 1, 0);

    Side := TVector3.CrossProduct(NewDir, GravityUp);
    if Side.IsZero(1e-4) then
      Side := TVector3.CrossProduct(NewDir, CurUp);
    if Side.IsZero(1e-4) then
      Side := TVector3.CrossProduct(NewDir, Vector3(0, 0, 1));
    if Side.IsZero(1e-4) then
      Side := Vector3(1, 0, 0);
    NewUp := TVector3.CrossProduct(Side, NewDir).Normalize;

    if (not TVector3.Equals(NewDir, CurDir)) or
       (not TVector3.Equals(NewUp, CurUp)) then
    begin
      if T.HasWorldTransform then
        T.SetWorldView(CurPos, NewDir, NewUp)
      else
        T.SetView(CurPos, NewDir, NewUp);
      Result := true;
    end;
  end;

var
  I: Integer;
  T: TCastleTransform;
begin
  Result := false;
  if SelectedCount = 0 then Exit;

  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
      if OrientTransformTowards(T, TargetWorldPos) then
        Result := true;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.AimSelectedAtPrimary: Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T: TCastleTransform;
  TargetPos, CurPos, CurDir, CurUp, NewDir, NewUp, GravityUp, Side: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  TargetPos := GetTransformWorkingPos(Items[0]);

  for I := 1 to Count - 1 do
  begin
    T := Items[I];
    if T.HasWorldTransform then
      T.GetWorldView(CurPos, CurDir, CurUp)
    else
    begin
      CurPos := T.Translation;
      CurDir := T.Direction;
      CurUp := T.Up;
    end;

    NewDir := TargetPos - CurPos;
    if NewDir.IsZero(1e-5) then Continue;
    NewDir := NewDir.Normalize;

    if T.World <> nil then
      GravityUp := T.World.GravityUp
    else
      GravityUp := Vector3(0, 1, 0);

    Side := TVector3.CrossProduct(NewDir, GravityUp);
    if Side.IsZero(1e-4) then
      Side := TVector3.CrossProduct(NewDir, CurUp);
    if Side.IsZero(1e-4) then
      Side := TVector3.CrossProduct(NewDir, Vector3(0, 0, 1));
    if Side.IsZero(1e-4) then
      Side := Vector3(1, 0, 0);
    NewUp := TVector3.CrossProduct(Side, NewDir).Normalize;

    if (not TVector3.Equals(NewDir, CurDir)) or
       (not TVector3.Equals(NewUp, CurUp)) then
    begin
      if T.HasWorldTransform then
        T.SetWorldView(CurPos, NewDir, NewUp)
      else
        T.SetView(CurPos, NewDir, NewUp);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.AlignSelectedBounds(
  const Axis: T3DAxis; const UseMaxFace: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  ItemBoxes: array of TBox3D;
  I, Count: Integer;
  T: TCastleTransform;
  BBox: TBox3D;
  TargetEdge, CurFace, Delta: Single;
  Pos: TVector3;
begin
  Result := false;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  SetLength(ItemBoxes, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      if T.HasWorldTransform then
        BBox := T.WorldBoundingBox
      else
        BBox := T.BoundingBox;
      if not BBox.IsEmpty then
      begin
        Items[Count] := T;
        ItemBoxes[Count] := BBox;
        Inc(Count);
      end;
    end;
  end;

  if Count < 2 then Exit;

  if UseMaxFace then
  begin
    TargetEdge := ItemBoxes[0].Data[1][Axis];
    for I := 1 to Count - 1 do
      if ItemBoxes[I].Data[1][Axis] > TargetEdge then
        TargetEdge := ItemBoxes[I].Data[1][Axis];
  end else
  begin
    TargetEdge := ItemBoxes[0].Data[0][Axis];
    for I := 1 to Count - 1 do
      if ItemBoxes[I].Data[0][Axis] < TargetEdge then
        TargetEdge := ItemBoxes[I].Data[0][Axis];
  end;

  for I := 0 to Count - 1 do
  begin
    if UseMaxFace then
      CurFace := ItemBoxes[I].Data[1][Axis]
    else
      CurFace := ItemBoxes[I].Data[0][Axis];

    Delta := TargetEdge - CurFace;
    if not SameValue(Delta, 0.0, 1e-5) then
    begin
      Pos := GetTransformWorkingPos(Items[I]);
      Pos.Data[Axis] := Pos.Data[Axis] + Delta;
      SetTransformWorkingPos(Items[I], Pos);
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;

function TCastleTransformManipulate.MatchSelectedRotation: Boolean;
begin
  Result := MatchSelectedTransform(false, true, false);
end;

function TCastleTransformManipulate.MatchSelectedTransform(
  const MatchPos, MatchRot, MatchScale: Boolean): Boolean;
var
  Items: array of TCastleTransform;
  I, Count: Integer;
  T, Primary: TCastleTransform;
  PrimaryPos, PrimaryDir, PrimaryUp, PrimaryScale: TVector3;
  CurPos, CurDir, CurUp, NewPos, NewDir, NewUp: TVector3;
begin
  Result := false;
  if (not MatchPos) and (not MatchRot) and (not MatchScale) then Exit;
  if SelectedCount < 2 then Exit;

  SetLength(Items, FMaxSelectedCount);
  Count := 0;
  for I := 0 to Integer(FMaxSelectedCount) - 1 do
  begin
    T := Boxes[I].Parent;
    if (T <> nil) and (not IsDescendantOfAnySelected(T)) then
    begin
      Items[Count] := T;
      Inc(Count);
    end;
  end;

  if Count < 2 then Exit;

  Primary := Items[0];
  if Primary.HasWorldTransform then
    Primary.GetWorldView(PrimaryPos, PrimaryDir, PrimaryUp)
  else
  begin
    PrimaryPos := Primary.Translation;
    PrimaryDir := Primary.Direction;
    PrimaryUp := Primary.Up;
  end;
  PrimaryScale := Primary.Scale;

  for I := 1 to Count - 1 do
  begin
    T := Items[I];
    if MatchPos or MatchRot then
    begin
      if T.HasWorldTransform then
        T.GetWorldView(CurPos, CurDir, CurUp)
      else
      begin
        CurPos := T.Translation;
        CurDir := T.Direction;
        CurUp := T.Up;
      end;

      if MatchPos then
        NewPos := PrimaryPos
      else
        NewPos := CurPos;

      if MatchRot then
      begin
        NewDir := PrimaryDir;
        NewUp := PrimaryUp;
      end else
      begin
        NewDir := CurDir;
        NewUp := CurUp;
      end;

      if (not TVector3.Equals(NewPos, CurPos)) or
         (not TVector3.Equals(NewDir, CurDir)) or
         (not TVector3.Equals(NewUp, CurUp)) then
      begin
        if MatchRot then
        begin
          if T.HasWorldTransform then
            T.SetWorldView(NewPos, NewDir, NewUp)
          else
            T.SetView(NewPos, NewDir, NewUp);
        end else
          SetTransformWorkingPos(T, NewPos);
        Result := true;
      end;
    end;

    if MatchScale and (not TVector3.Equals(T.Scale, PrimaryScale)) then
    begin
      T.Scale := PrimaryScale;
      Result := true;
    end;
  end;

  if Result then
  begin
    if Gizmo[Mode] <> nil then
      Gizmo[Mode].UpdateSize;
    GizmoHasTransformModified(Self);
    GizmoHasTransformModifyEnd(Self);
  end;
end;


{$I castletransformmanipulate_parametric.inc}

function TCastleTransformManipulate.ScatterPaintStamp(
  const WorldRoot: TCastleAbstractRootTransform;
  const Prototype, TargetContainer: TCastleTransform;
  const OwnerForClones: TComponent;
  const BrushCenterWorld: TVector3;
  const Settings: TPCGScatterBrushSettings): Integer;
var
  RngState: Cardinal;

  {$PUSH}{$Q-}{$R-}
  function NextFloat01: Single;
  begin
    RngState := RngState xor (RngState shl 13);
    RngState := RngState xor (RngState shr 17);
    RngState := RngState xor (RngState shl 5);
    if RngState = 0 then
      RngState := 2463534242;
    Result := (RngState and $00FFFFFF) / 16777216.0;
  end;
  {$POP}

var
  EffectiveOwner: TComponent;
  ProtoJson, BaseProtoName: String;
  ExistingPts: array of TVector3;
  ExistingCount, I, J, Attempts, MaxAttempts, TargetCount: Integer;
  ChildT, Clone: TCastleTransform;
  ProtoLocalBBox: TBox3D;
  BaseBottomOffset, MinSpacingSqr, ActualScaleMin, ActualScaleMax: Single;
  Angle, Dist, S, C, CastHeight, SlopeDeg, ScaleFactor, YawRad, RotAngle: Single;
  RayOrig, HitPt, HitNormal, BlendedWorldUp, TargetUpInParent, CurrentUpInParent, RotAxis, FinalWorldPos: TVector3;
  TooClose: Boolean;
  Q: TQuaternion;
begin
  Result := 0;
  if (WorldRoot = nil) or (Prototype = nil) or (TargetContainer = nil) or
     (Settings.CountPerStamp <= 0) then
    Exit;

  if OwnerForClones <> nil then
    EffectiveOwner := OwnerForClones
  else
    EffectiveOwner := TargetContainer.Owner;

  if Settings.Seed <> 0 then
    RngState := Cardinal(Settings.Seed)
  else
  begin
    RngState := Cardinal(Random(MaxInt)) xor $9E3779B9;
    if RngState = 0 then
      RngState := 1337;
  end;

  BaseProtoName := Prototype.Name;
  if IsSuffix('_Pinned', BaseProtoName, true) then
    BaseProtoName := Copy(BaseProtoName, 1, Length(BaseProtoName) - Length('_Pinned'));
  if BaseProtoName = '' then
    BaseProtoName := 'ScatterItem';

  ProtoLocalBBox := Prototype.LocalBoundingBox;
  if (not ProtoLocalBBox.IsEmpty) and (ProtoLocalBBox.Data[0].Y < -1e-3) then
    BaseBottomOffset := -ProtoLocalBBox.Data[0].Y
  else
    BaseBottomOffset := 0.0;

  ProtoJson := ComponentToString(Prototype);

  ExistingCount := 0;
  SetLength(ExistingPts, TargetContainer.Count + Settings.CountPerStamp + 4);
  for I := 0 to TargetContainer.Count - 1 do
  begin
    ChildT := TargetContainer[I];
    if not (csTransient in ChildT.ComponentStyle) then
    begin
      if TargetContainer.HasWorldTransform then
        ExistingPts[ExistingCount] := TargetContainer.LocalToWorld(ChildT.Translation)
      else
        ExistingPts[ExistingCount] := ChildT.Translation;
      Inc(ExistingCount);
    end;
  end;

  MinSpacingSqr := Sqr(Max(0.0, Settings.MinSpacing));
  ActualScaleMin := Max(0.01, Min(Settings.ScaleMin, Settings.ScaleMax));
  ActualScaleMax := Max(ActualScaleMin, Max(Settings.ScaleMin, Settings.ScaleMax));
  CastHeight := Max(Max(Settings.Radius * 3.0, 50.0), 10.0);
  TargetCount := Settings.CountPerStamp;
  MaxAttempts := Max(TargetCount * 10, 24);
  Attempts := 0;

  while (Result < TargetCount) and (Attempts < MaxAttempts) do
  begin
    Inc(Attempts);
    if Settings.Radius > 0 then
    begin
      Angle := NextFloat01 * 2.0 * Pi;
      Dist := Sqrt(NextFloat01) * Settings.Radius;
      SinCos(Angle, S, C);
      RayOrig := Vector3(
        BrushCenterWorld.X + C * Dist,
        BrushCenterWorld.Y + CastHeight,
        BrushCenterWorld.Z + S * Dist);
    end else
      RayOrig := Vector3(BrushCenterWorld.X, BrushCenterWorld.Y + CastHeight, BrushCenterWorld.Z);

    if not RayCastScatterSurface(WorldRoot, TargetContainer, Prototype,
         RayOrig, Vector3(0, -1, 0), HitPt, HitNormal) then
      Continue;

    if Settings.UseAltitudeRange and
       ((HitPt.Y < Settings.MinAltitudeY) or (HitPt.Y > Settings.MaxAltitudeY)) then
      Continue;

    if Settings.MaxSlopeDeg < 89.99 then
    begin
      SlopeDeg := RadToDeg(ArcCos(Clamped(HitNormal.Y, -1.0, 1.0)));
      if SlopeDeg > Max(0.0, Settings.MaxSlopeDeg) then
        Continue;
    end;

    if MinSpacingSqr > 0 then
    begin
      TooClose := false;
      for J := 0 to ExistingCount - 1 do
        if (Abs(HitPt.Y - ExistingPts[J].Y) <= Max(Settings.MinSpacing * 3.0, 10.0)) and
           ((Sqr(HitPt.X - ExistingPts[J].X) + Sqr(HitPt.Z - ExistingPts[J].Z)) < MinSpacingSqr) then
        begin
          TooClose := true;
          Break;
        end;
      if TooClose then
        Continue;
    end;

    Clone := StringToComponent(ProtoJson, EffectiveOwner) as TCastleTransform;
    Clone.Tag := 0;
    Clone.Name := MakeUniqueScatterCompName(EffectiveOwner, BaseProtoName);

    if not SameValue(ActualScaleMin, ActualScaleMax) then
      ScaleFactor := Lerp(NextFloat01, ActualScaleMin, ActualScaleMax)
    else
      ScaleFactor := ActualScaleMin;
    Clone.Scale := Prototype.Scale * ScaleFactor;

    Clone.Rotation := Prototype.Rotation;
    if Settings.RandomYawDeg > 0 then
    begin
      YawRad := (NextFloat01 * 2.0 - 1.0) * DegToRad(Settings.RandomYawDeg);
      Q := QuatFromAxisAngle(Vector4(0, 1, 0, YawRad)) *
           QuatFromAxisAngle(Clone.Rotation);
      Clone.Rotation := Q.ToAxisAngle;
    end;

    BlendedWorldUp := Vector3(0, 1, 0);
    if Settings.AlignToNormal then
    begin
      BlendedWorldUp := Lerp(Clamped(Settings.NormalBlend, 0.0, 1.0),
        Vector3(0, 1, 0), HitNormal);
      if BlendedWorldUp.IsZero then
        BlendedWorldUp := Vector3(0, 1, 0)
      else
        BlendedWorldUp := BlendedWorldUp.Normalize;

      if TargetContainer.HasWorldTransform then
        TargetUpInParent := TargetContainer.WorldToLocalDirection(BlendedWorldUp).Normalize
      else
        TargetUpInParent := BlendedWorldUp;

      CurrentUpInParent := RotatePointAroundAxis(Clone.Rotation, Vector3(0, 1, 0)).Normalize;
      RotAngle := RotationAngleRadBetweenVectors(CurrentUpInParent, TargetUpInParent);
      if Abs(RotAngle) > 1e-4 then
      begin
        RotAxis := TVector3.CrossProduct(CurrentUpInParent, TargetUpInParent);
        if RotAxis.IsZero then
          RotAxis := AnyOrthogonalVector(CurrentUpInParent);
        Clone.Rotation := (QuatFromAxisAngle(RotAxis, RotAngle, true) *
          QuatFromAxisAngle(Clone.Rotation, true)).ToAxisAngle;
      end;
    end;

    FinalWorldPos := HitPt + BlendedWorldUp * (BaseBottomOffset * ScaleFactor);
    if TargetContainer.HasWorldTransform then
      Clone.Translation := TargetContainer.WorldToLocal(FinalWorldPos)
    else
      Clone.Translation := FinalWorldPos;

    TargetContainer.Add(Clone);

    if ExistingCount >= Length(ExistingPts) then
      SetLength(ExistingPts, Length(ExistingPts) * 2 + 8);
    ExistingPts[ExistingCount] := HitPt;
    Inc(ExistingCount);
    Inc(Result);
  end;
end;

function TCastleTransformManipulate.ScatterEraseStamp(
  const TargetContainer: TCastleTransform;
  const BrushCenterWorld: TVector3;
  const Radius: Single;
  const RespectPinned: Boolean): Integer;
var
  I: Integer;
  ChildT: TCastleTransform;
  WorldPos: TVector3;
  HorizDistSqr, RadSqr, MaxVertSpan: Single;
begin
  Result := 0;
  if (TargetContainer = nil) or (Radius <= 0) then
    Exit;

  RadSqr := Sqr(Radius);
  MaxVertSpan := Max(Radius * 3.0, 25.0);
  for I := TargetContainer.Count - 1 downto 0 do
  begin
    ChildT := TargetContainer[I];
    if csTransient in ChildT.ComponentStyle then
      Continue;
    if RespectPinned and IsScatterInstancePinned(ChildT) then
      Continue;

    if TargetContainer.HasWorldTransform then
      WorldPos := TargetContainer.LocalToWorld(ChildT.Translation)
    else
      WorldPos := ChildT.Translation;

    HorizDistSqr := Sqr(WorldPos.X - BrushCenterWorld.X) +
                    Sqr(WorldPos.Z - BrushCenterWorld.Z);
    if (HorizDistSqr <= RadSqr) and
       (Abs(WorldPos.Y - BrushCenterWorld.Y) <= MaxVertSpan) then
    begin
      TargetContainer.Remove(ChildT);
      FreeAndNil(ChildT);
      Inc(Result);
    end;
  end;
end;

function TCastleTransformManipulate.RegenerateUnpinnedScatter(
  const WorldRoot: TCastleAbstractRootTransform;
  const Prototype, TargetContainer: TCastleTransform;
  const OwnerForClones: TComponent;
  const AreaCenterWorld: TVector3;
  const Settings: TPCGScatterBrushSettings): Integer;
var
  I: Integer;
  ChildT: TCastleTransform;
begin
  Result := 0;
  if (WorldRoot = nil) or (Prototype = nil) or (TargetContainer = nil) then
    Exit;

  for I := TargetContainer.Count - 1 downto 0 do
  begin
    ChildT := TargetContainer[I];
    if csTransient in ChildT.ComponentStyle then
      Continue;
    if IsScatterInstancePinned(ChildT) then
      Continue;
    TargetContainer.Remove(ChildT);
    FreeAndNil(ChildT);
  end;

  Result := ScatterPaintStamp(WorldRoot, Prototype, TargetContainer,
    OwnerForClones, AreaCenterWorld, Settings);
end;

initialization
  ColorHover := HexToColor('fffba0'); // desaturated yellow
  ColorSelected := White;
end.

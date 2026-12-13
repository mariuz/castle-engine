{
  Copyright 2026-2026 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Unified Editor Studio Hub Catalog, Multi-Keyword Search Palette & Cross-Studio
  World Integration Readiness Auditor (@link(TStudioHubManager),
  @link(TStudioWorldHealthReport))
  (Phases 316 & 326 — UE 6.0+ Unified 46-Studio Editor Hub & World QA Parity). }
unit ToolStudioHub;

{$I castleconf.inc}

interface

uses
  Classes, SysUtils,
  CastleClassUtils;

type
  { Six high-level domain categories organizing all Horizon 2–5 studios. }
  TStudioHubCategory = (
    shcWorldEnvironment,
    shcMaterialsVfxLighting,
    shcArchitecturePcg,
    shcCharactersAiGas,
    shcCinematicsAudioInput,
    shcPerformanceQaDeploy
  );

  { Metadata card for a single specialized studio or interactive viewport mode. }
  TStudioCatalogEntry = record
    StudioId: String;
    Title: String;
    ShortBadge: String;
    Category: TStudioHubCategory;
    PhaseNumber: Integer;
    Keywords: String;
    Summary: String;
  end;
  TStudioCatalogEntryArray = array of TStudioCatalogEntry;

  { Cross-studio integration warning with a 1-click recommended target StudioId. }
  TStudioIntegrationIssue = record
    SeverityPoints: Integer;
    RecommendedStudioId: String;
    MessageText: String;
  end;

  { Holistic world-readiness & multi-studio inventory report. }
  TStudioWorldHealthReport = class
  public
    ReadinessScore: Integer;
    ReadinessGrade: String;
    TotalTransforms: Integer;
    TotalUserInterfaces: Integer;
    TotalModernSubsystems: Integer;
    CategorySubsystemCounts: array [TStudioHubCategory] of Integer;
    Issues: array of TStudioIntegrationIssue;
    Warnings: TStringList;

    constructor Create;
    destructor Destroy; override;
    procedure AddIssue(const APenalty: Integer; const AStudioId, AMessage: String);
  end;

  { Stateless catalog manager, multi-token studio search engine & cross-studio
    integration auditor consolidating all 46 Horizon 2–6 editor studios. }
  TStudioHubManager = class
  public
    class function CategoryDisplayName(const ACat: TStudioHubCategory): String; static;
    class function CategoryShortLabel(const ACat: TStudioHubCategory): String; static;

    class function AllStudios: TStudioCatalogEntryArray; static;
    class function StudioCount: Integer; static;
    class function FindStudioById(const AStudioId: String;
      out OutEntry: TStudioCatalogEntry): Boolean; static;

    { Filter studios by @code(ACategoryFilter) (@code(-1) = All, @code(0..5) =
      @code(Ord(TStudioHubCategory))) and case-insensitive multi-token @code(ASearchQuery). }
    class procedure FilterStudios(const ACategoryFilter: Integer;
      const ASearchQuery: String;
      out OutEntries: TStudioCatalogEntryArray); static;

    { Perform a cross-studio world integration & readiness audit across
      @code(RootComp) and @code(DesignOwner). }
    class function AuditEntireDesign(
      const RootComp, DesignOwner: TComponent): TStudioWorldHealthReport; static;

    class function BuildExecutiveMarkdownReport(
      const RootComp, DesignOwner: TComponent): String; static;
  end;

implementation

uses
  Math, StrUtils,
  CastleUtils, CastleTransform, CastleViewport, CastleUIControls,
  CastleNprShader, CastleDesignAnnotations, CastlePrefabOverrides,
  CastleStreamingZone, CastleSequencer, CastleStateGraph, CastleParticles,
  CastleNavNetwork, CastleAudioMixer, CastlePostProcessVolume,
  CastleLocalizationTable, CastleVariantSet, CastleSplinePath,
  CastleDecalProjector, CastleTimeOfDayWeather, CastleDataTable,
  CastleModularSnap, CastleDialogueQuest, CastleFoliageBiome, CastleIkRig,
  CastleDestructible, CastleScalability, CastleMaterialGraph,
  CastleWaterSystem, CastleCsgModeler, CastleGameplayAbility,
  CastleEnhancedInput, CastleVirtualCamera, CastleClothRope,
  CastleUtilityAi, CastleSaveReplay,
  CastleVehicleSystem, CastleBlendMontage, CastleEqsTactical,
  CastleInventoryCraft, CastleNetcodeIris, CastleMetaSound,
  CastleTilemap2DPlus, CastleVolumetrics, CastleGeometryScript,
  CastleMotionMatching, CastleMassEntity, CastleVoxelTerrain,
  CastleShallowFluid, CastleRagdollHit, CastleCommonUiMvvm,
  CastleHlodBaker, CastleRibbonTrail, CastlePcgSettlement,
  CastleStateTree, CastleControlRig, CastleSpringArm, CastleErosionBaker,
  CastleMegaLights, CastleGameplayCue, CastleDataLayers, CastleJiggleBone,
  CastleSoundscape,
  CastleChooserTable, CastleGroomHair, CastleTraversalParkour, CastleRuntimeVt,
  CastleMover2, CastleCameraRigRail, CastleMeshletCluster, CastleTetSoftBody,
  CastleMassTraffic,
  CastleSurfaceGi, CastleContextualAnim, CastleTargetingSystem,
  CastleMutableCharacter, CastleRiverSpline, CastleOccluderFader,
  CastleGameplayDebugger, CastleWindField, CastleAssetPreloader,
  CastleSubstrateMaterial, CastleFireGrid2D, CastleGameplayMessenger,
  CastleOctahedralImpostor, CastlePoseSnapshot, CastleGravityField,
  CastleCloudShadows, CastleBallisticSolver, CastleAcousticSpace,
  CastleBlueprint, CastlePcgGraph, CastleAnimBlueprint, CastleBehaviorTree,
  CastleNiagaraStack, CastleWidgetAnim, CastleIkRetargeter, CastlePhysicsAsset,
  CastleUvEditor, CastleLevelInstance, CastleMaterialInstance, CastleMeshEditor,
  CastleRecastNavMesh, CastleLandscapeLayers, CastleBlueprintScs, CastleVertexPaint,
  CastleTakeRecorder, CastleInterchange, CastleLightmassBaker, CastleRemoteControl;

{ TStudioWorldHealthReport --------------------------------------------------- }

constructor TStudioWorldHealthReport.Create;
var
  C: TStudioHubCategory;
begin
  inherited Create;
  ReadinessScore := 100;
  ReadinessGrade := 'A+ Ship-Ready';
  Warnings := TStringList.Create;
  for C in TStudioHubCategory do
    CategorySubsystemCounts[C] := 0;
end;

destructor TStudioWorldHealthReport.Destroy;
begin
  FreeAndNil(Warnings);
  inherited;
end;

procedure TStudioWorldHealthReport.AddIssue(
  const APenalty: Integer; const AStudioId, AMessage: String);
var
  N: Integer;
begin
  N := Length(Issues);
  SetLength(Issues, N + 1);
  Issues[N].SeverityPoints := APenalty;
  Issues[N].RecommendedStudioId := AStudioId;
  Issues[N].MessageText := AMessage;
  Warnings.Add(Format('[Fix -> %s] %s', [AStudioId, AMessage]));
end;

{ TStudioHubManager ---------------------------------------------------------- }

class function TStudioHubManager.CategoryDisplayName(const ACat: TStudioHubCategory): String;
begin
  case ACat of
    shcWorldEnvironment:     Result := 'World, Terrain, Water & Atmosphere';
    shcMaterialsVfxLighting: Result := 'Materials, Shaders, VFX & PostFX';
    shcArchitecturePcg:      Result := 'Architecture, CSG, Splines & Soft-Body';
    shcCharactersAiGas:      Result := 'Characters, IK, AI, GAS & Narrative';
    shcCinematicsAudioInput: Result := 'Cinematics, Virtual Cameras, Audio & Input';
    shcPerformanceQaDeploy:  Result := 'Performance, Save/Replay, L10n & QA';
  end;
end;

class function TStudioHubManager.CategoryShortLabel(const ACat: TStudioHubCategory): String;
begin
  case ACat of
    shcWorldEnvironment:     Result := 'World & Env';
    shcMaterialsVfxLighting: Result := 'Mat & VFX';
    shcArchitecturePcg:      Result := 'Arch & PCG';
    shcCharactersAiGas:      Result := 'AI, GAS & IK';
    shcCinematicsAudioInput: Result := 'Cine & Input';
    shcPerformanceQaDeploy:  Result := 'Perf & QA';
  end;
end;

class function TStudioHubManager.AllStudios: TStudioCatalogEntryArray;
var
  CountAdded: Integer;

  procedure Reg(const AId, ATitle, ABadge: String; const ACat: TStudioHubCategory;
    const APhase: Integer; const AKeywords, ASummary: String);
  begin
    SetLength(Result, CountAdded + 1);
    Result[CountAdded].StudioId := AId;
    Result[CountAdded].Title := ATitle;
    Result[CountAdded].ShortBadge := ABadge;
    Result[CountAdded].Category := ACat;
    Result[CountAdded].PhaseNumber := APhase;
    Result[CountAdded].Keywords := AKeywords;
    Result[CountAdded].Summary := ASummary;
    Inc(CountAdded);
  end;

begin
  Result := nil;
  CountAdded := 0;

  { 1. World, Terrain, Water & Atmosphere (6 studios) }
  Reg('terrain_brush', 'Terrain Sculpting & Splatmap Paint Brush Mode', 'Terrain',
    shcWorldEnvironment, 280, 'terrain heightmap sculpt splatmap raise lower smooth flatten',
    'Interactive 3D viewport terrain raise/lower/smooth/flatten & 4-layer splatmap brush.');
  Reg('scatter_brush', 'PCG / Foliage Poisson Scatter Brush Mode', 'Scatter',
    shcWorldEnvironment, 281, 'pcg scatter foliage poisson slope pin instances brush',
    'Poisson-disk surface scatter brush with slope filtering and artist [Pinned] locks.');
  Reg('world_minimap', 'World Partition 2D Minimap & Streaming Zones', 'Minimap',
    shcWorldEnvironment, 286, 'world partition minimap streaming zone load unload radius',
    'Top-down 2D world minimap with hysteresis streaming zones and behavior cards.');
  Reg('time_of_day', 'Solar Time-of-Day, Sky Atmosphere & Weather Studio', 'Sky/ToD',
    shcWorldEnvironment, 299, 'sun moon sky fog weather rain storm snow time of day ephemeris',
    '24-hour solar/lunar ephemeris, sky/fog atmosphere curves, and storm wind presets.');
  Reg('foliage_biome', 'Procedural Biome Foliage Volume & Hysteresis LOD Studio', 'Biomes',
    shcWorldEnvironment, 303, 'biome foliage altitude slope road exclusion lod proxy halton',
    'Altitude/slope-filtered biome volumes with road clearings and hysteresis LOD proxies.');
  Reg('water_studio', 'Gerstner Ocean / River Water & 4-Pontoon Buoyancy Studio', 'Water',
    shcWorldEnvironment, 308, 'ocean river water gerstner wave foam pontoon buoyancy float',
    '4-octave Gerstner wave spectrum, river drift currents, and Archimedes hull buoyancy.');
  Reg('volumetric_studio', 'Volumetric Height Fog, God-Rays & Box-Parallax Probe Studio', 'VolFog',
    shcWorldEnvironment, 324, 'volumetric height fog god ray light shaft henyey greenstein reflection probe parallax',
    'Closed-form altitude optical depth, Henyey-Greenstein sun shafts, and box-parallax probes.');
  Reg('tilemap_studio', '2D / 2.5D Bitmask Auto-Tilemap, Greedy Collider & Flipbook Studio', 'Tile2D',
    shcWorldEnvironment, 323, 'tilemap 2d autotile wang blob bitmask greedy collider paper2d flipbook sprite',
    '4-bit/8-bit Wang auto-tiles, greedy rectangle 3D colliders, and Paper2D sprite flipbooks.');

  { 2. Materials, Shaders, VFX & PostFX (6 studios) }
  Reg('material_graph', 'Node-Based PBR Material & X3D Shader Effect Graph Studio', 'MatGraph',
    shcMaterialsVfxLighting, 307, 'material shader graph node pbr glsl plugsubstrate voronoi fresnel',
    'Visual DAG shader graph compiling topological GLSL into CGE X3D TEffectNode.');
  Reg('npr_shader', 'Stylized / NPR Shader Studio & Light Shadow Budget Audit', 'NPR/Lights',
    shcMaterialsVfxLighting, 282, 'npr toon cel outline rim hatching light shadow budget',
    'Toon/cel/outline/hatching X3D shaders and multi-light shadow overlap auditing.');
  Reg('particle_studio', 'Real-Time 3D VFX Particle Emitter & Preset Studio', 'Particles',
    shcMaterialsVfxLighting, 289, 'vfx particle emitter fire smoke sparks magic rain snow',
    'Real-time 3D particle emitters with 6 VFX presets and over-budget diagnostics.');
  Reg('post_process', 'Priority-Blended Post-Process Volumes & Look-Dev Studio', 'PostFX',
    shcMaterialsVfxLighting, 293, 'post process bloom exposure vignette color grade screen effect',
    'Global and bounded Hermite-blended post-process volumes with GLSL screen effects.');
  Reg('decal_studio', '3D Surface Decal Projector & Normal-Cutoff Stamp Studio', 'Decals',
    shcMaterialsVfxLighting, 298, 'decal projector puddle blood rune scorch normal cutoff stamp',
    'Conformal 3D mesh decal projection with grazing-angle rejection and PBR presets.');
  Reg('variant_manager', 'Variant Sets & Atomic Scene Configuration Studio', 'Variants',
    shcMaterialsVfxLighting, 296, 'variant set configuration preset lighting props switcher',
    'UE Variant Manager-style atomic multi-component property configuration sets.');

  { 3. Architecture, CSG, Splines & Soft-Body (6 studios) }
  Reg('csg_studio', 'CSG / Boolean Greybox Architecture & Mesh Modeler Studio', 'CSG',
    shcArchitecturePcg, 309, 'csg boolean union subtract intersect room arch stairwell greybox',
    'Exact 3D BSP boolean brush stack with triplanar UVs and triangle octree colliders.');
  Reg('modular_snap', 'Modular Architecture Socket Snap & Seeded Dungeon Studio', 'Modular',
    shcArchitecturePcg, 301, 'modular socket snap doorway corridor room seeded dungeon layout',
    'Opposing doorway/pipe socket snapping and zero-overlap seeded dungeon generation.');
  Reg('spline_studio', '3D Catmull-Rom Spline Road/Cable Extruder & Scatter Studio', 'Splines',
    shcArchitecturePcg, 297, 'spline catmull rom road river cable ribbon extrude follower',
    'Arc-length LUT Catmull-Rom splines with banked road/cable meshes and followers.');
  Reg('prefab_overrides', 'Non-Destructive Prefab Property Overrides Studio', 'Prefabs',
    shcArchitecturePcg, 285, 'prefab instance override revert apply castletransformdesign',
    'Per-instance child property overrides on TCastleTransformDesign and TCastleDesign.');
  Reg('destructible', '3D Voronoi Fracture & Destructible Debris Physics Studio', 'Fracture',
    shcArchitecturePcg, 305, 'voronoi fracture destructible shatter blast debris impulse',
    'Exact 3D convex Voronoi cell fracture with radial blast waves and timed debris.');
  Reg('cloth_studio', 'Verlet Cloth / Cape / Banner & Catenary Rope Wind Studio', 'Cloth',
    shcArchitecturePcg, 313, 'verlet cloth cape banner flag catenary rope wind sphere collider',
    'Pinned Verlet soft-body cloth grids and catenary/pendulum ropes with wind & colliders.');
  Reg('geometry_script', 'Geometry Script Procedural Mesh Stack & 3D L-System Botanical Studio', 'GeoMesh',
    shcArchitecturePcg, 325, 'geometry script procedural mesh subdivide twist solidify displace lsystem tree botanical',
    'Non-destructive Subdivide/Twist/Displace/Solidify stacks and 3D turtle L-System trees.');

  { 4. Characters, IK, AI, GAS & Narrative (11 studios) }
  Reg('ability_studio', 'Gameplay Ability, Cooldown, Buff/Debuff & Attribute (GAS) Studio', 'Abilities',
    shcCharactersAiGas, 310, 'gas gameplay ability attribute mana cooldown dot hot buff immunity',
    'Derived attributes, mana/cooldown abilities, stacking DoT/HoTs & tag immunities.');
  Reg('vehicle_studio', 'Chaos Wheeled Vehicle, Suspension, Ackermann & Pacejka Drivetrain Studio', 'Vehicle',
    shcCharactersAiGas, 317, 'chaos wheeled vehicle raycast suspension ackermann steering pacejka tire drift torque gear',
    '4-wheel WorldRay suspension, exact Ackermann steering, 6-speed gears & Pacejka drift.');
  Reg('blend_montage', '2D Locomotion Blend Space, Motion Warping & Anim Montage Studio', 'Blend2D',
    shcCharactersAiGas, 318, 'blendspace 2d gradient band locomotion anim montage combo notify motion warp root',
    '2D Gradient Band locomotion pads, combo-window Anim Montages, and Hermite motion warping.');
  Reg('eqs_studio', 'Environment Query System (EQS) Tactical Cover & Flank Scoring Studio', 'EQS',
    shcCharactersAiGas, 319, 'eqs environment query tactical cover line of sight sniper flank ring grid ai',
    'Concentric ring/grid EQS candidates with WorldRay LoS cover, elevation & flank scoring.');
  Reg('inventory_studio', 'RPG Inventory Grid, Paperdoll GAS Modifiers, Crafting & Loot Studio', 'Items',
    shcCharactersAiGas, 320, 'inventory bag stack weight paperdoll equipment crafting recipe loot table rarity pity',
    'Weight/slot-capped bags, 5-slot GAS paperdolls, atomic crafting & pity-protected loot.');
  Reg('utility_ai', 'Smart Objects, RVO Crowd Separation & Utility AI Studio', 'UtilAI',
    shcCharactersAiGas, 314, 'smart object slot utility ai response curve crowd rvo separation',
    'Claimable world interaction stations, need urgency curves, and crowd separation.');
  Reg('nav_network', 'AI Waypoint Patrol, A* NavGrid & Sight/Hearing Studio', 'NavAI',
    shcCharactersAiGas, 290, 'navgrid astar pathfinding waypoint patrol sight cone hearing',
    'Octile A* obstacle navigation grids, patrol loops, and FOV/hearing perception.');
  Reg('state_graph', 'Visual State Machine & Blackboard Behavior Graph Studio', 'States',
    shcCharactersAiGas, 288, 'state machine graph transition blackboard patrol chase mermaid',
    'Blackboard-driven finite state machines with Any-State interrupts and Mermaid export.');
  Reg('ik_rig', 'Two-Bone Limb IK, Ground Foot-Plant & Look-At Rig Studio', 'IK Rig',
    shcCharactersAiGas, 304, 'ik two bone knee elbow pole foot plant look at head aim',
    'Analytical law-of-cosines limb IK, raycast foot planting, and cone-clamped Look-At.');
  Reg('dialogue_quest', 'Branching Dialogue Trees, Quest Tracker & XP Studio', 'Quests',
    shcCharactersAiGas, 302, 'dialogue conversation choice quest objective xp narrative csv',
    'Condition-gated dialogue graphs, multi-objective quests, and CSV L10n export.');
  Reg('data_table', 'Structured DataTables, Gameplay Tags & Balance Curve Studio', 'Tables',
    shcCharactersAiGas, 300, 'datatable csv schema gameplay tag progression curve rtti',
    'Typed schema DataTables, dot-boundary Gameplay Tag queries, and stat curves.');

  { 5. Cinematics, Virtual Cameras, Audio & Input (4 studios) }
  Reg('sequencer', 'Non-Linear Cinematic Sequencer & Multi-Track Timeline Studio', 'Sequencer',
    shcCinematicsAudioInput, 287, 'sequencer timeline keyframe camera cut animation cue cinematic',
    'Multi-track property interpolation, camera cuts, easing curves, and cue events.');
  Reg('virtual_camera', 'Virtual Camera Priority Blending, Dolly Rail & Shake Studio', 'VCam',
    shcCinematicsAudioInput, 312, 'virtual camera cinemachine priority blend dolly deadzone trauma shake',
    'Priority-blended virtual cameras, spline dolly rails, deadzones, and Perlin shake.');
  Reg('audio_mixer', 'Spatial Audio Bus Mixer, Sidechain Ducking & Reverb Studio', 'Audio',
    shcCinematicsAudioInput, 291, 'audio sound bus mixer solo mute sidechain ducking reverb zone',
    '5-bus gain/solo/mute routing, Voice->Music sidechain ducking, and 3D audio zones.');
  Reg('input_studio', 'Enhanced Input Action Contexts, Chords & Rebinding Studio', 'Input',
    shcCinematicsAudioInput, 311, 'enhanced input context tap hold chord deadzone key rebind',
    'Priority input contexts, Tap/Hold/Chord triggers, radial deadzones & user rebinds.');
  Reg('metasound_studio', 'MetaSound Procedural PCM Synth, Surface Footsteps & Quartz Music Studio', 'MetaSnd',
    shcCinematicsAudioInput, 322, 'metasound procedural pcm wav synth biquad adsr footstep surface quartz music stem bpm',
    '16-bit RIFF/WAVE synth, downward-raycast footsteps, and BPM bar/beat music stems.');

  { 6. Performance, Save/Replay, L10n & QA (9 studios) }
  Reg('frame_profiler', 'Frame Budget Profiler & 1-Click Scalability Tier Studio', 'Profiler',
    shcPerformanceQaDeploy, 306, 'frame budget profiler scalability low medium high epic mobile fps',
    '60/90/120 Hz draw/triangle/light budget auditing and reversible scalability tiers.');
  Reg('playtest_gauntlet', 'Gauntlet Automated Playtest Bot Runner, Smoke Assertions & CI Export', 'Gauntlet',
    shcPerformanceQaDeploy, 326, 'gauntlet playtest automation bot smoke test killz nan junit xml ci qa',
    'Deterministic multi-system smoke-test bot, Kill-Z/NaN guards, world restore & JUnit XML.');
  Reg('netcode_studio', 'Iris Netcode Replication, Spatial Relevancy & Hitbox Rewind Studio', 'NetIris',
    shcPerformanceQaDeploy, 321, 'iris netcode replication relevancy priority bandwidth sLerp lag compensation hitbox rewind',
    'Spatial relevancy culling, priority bandwidth budgets, client SLerp & server hitbox rewind.');
  Reg('save_replay', 'SaveGame Slot Manager, World Checkpoints & Replay Studio', 'Replay',
    shcPerformanceQaDeploy, 315, 'savegame slot checkpoint schema migration replay scrub slerp',
    'Schema-versioned multi-system world snapshots and deterministic replay scrubbing.');
  Reg('review_pins', 'Spatial 3D/2D Review Pins ("Canvas Pins") & Bookmarks', 'Pins',
    shcPerformanceQaDeploy, 283, 'review pin annotation bug todo camera bookmark qa checklist',
    'Zero-runtime-cost 3D & 2D spatial QA pins with saved camera viewpoint bookmarks.');
  Reg('sandboxes_diff', 'Design Sandboxes, Visual Diff & Selective Property Merge', 'Diff',
    shcPerformanceQaDeploy, 279, 'sandbox branch diff merge revert snapshot comparison',
    'Non-destructive design sandboxes with component/property diff and selective revert.');
  Reg('asset_graph', 'Bidirectional Asset Reference Graph & Broken-URL Auto-Repair', 'Assets',
    shcPerformanceQaDeploy, 292, 'asset dependency reference orphan trash broken url repair',
    'Multi-hop dependency indexing, broken castle-data:/ repair, and orphan quarantine.');
  Reg('localization', 'Localization (i18n) String Extractor & Pseudo-L10n Auditor', 'L10n',
    shcPerformanceQaDeploy, 294, 'localization i18n l10n locale csv translate pseudo overflow',
    'UI & 3D string extraction, live locale switching, pseudo-L10n, and overflow checks.');
  Reg('responsive_sim', 'Responsive UI Safe-Area, Notch & Touch-Target Simulator', 'SafeArea',
    shcPerformanceQaDeploy, 295, 'responsive ui aspect ratio mobile notch safe area touch target',
    '16:9 / 21:9 / Mobile Notch / Tablet safe-area & 44px touch-target layout auditor.');

  { Horizon 7 (Phases 327-336 — UE 6.0+ Next-Gen Runtime & Telemetry Parity, +10 -> 56 studios) }
  Reg('motion_matching', 'Motion Matching, Pose Search Trajectory & Inertialization Studio', 'MotMatch',
    shcCharactersAiGas, 327, 'motion matching pose search trajectory inertialization stride warp locomotion',
    'Closed-form spring trajectory k-NN Pose Search, Holden Inertialization, and Stride Warping.');
  Reg('mass_entity', 'MassEntity Data-Oriented SoA Crowd, Spatial Hash & Flow-Field Studio', 'MassECS',
    shcCharactersAiGas, 328, 'masseCS massentity soa crowd boids dijkstra flowfield spatialhash',
    '1,000+ entity SoA crowds with O(1) spatial hash separation, Dijkstra flow fields & 4-tier LODs.');
  Reg('voxel_studio', '3D Voxel SDF Cave, Overhang & Marching-Tetrahedra Studio', 'Voxel3D',
    shcWorldEnvironment, 329, 'voxel sdf marching tetrahedra cubes cave overhang arch sky island',
    'Non-destructive 3D SDF brush stacks extracting watertight Marching-Tetrahedra cave meshes.');
  Reg('fluid_studio', '2.5D Shallow-Water Pipe-Model Fluid, Waterfall & Foam Studio', 'Fluid2D',
    shcWorldEnvironment, 330, 'shallowfluid pipe hydrostatic waterfall dam break foam wetness spring',
    'Mass-conserving Virtual-Pipe shallow water solver with springs, WorldRay bed bake & foam.');
  Reg('ragdoll_studio', 'Physical Animation Hit-Reaction & Articulated Ragdoll Studio', 'PhysAnim',
    shcCharactersAiGas, 331, 'physanim hit reaction impulse pd motor ragdoll collapse recovery',
    '11-bone humanoid hit-reaction impulses, critically-damped PD motors & PBD ragdoll recovery.');
  Reg('commonui_mvvm', 'CommonUI Gamepad Focus Router, Prompt Glyphs & MVVM Studio', 'CommonUI',
    shcCinematicsAudioInput, 332, 'commonui gamepad dpad spatial focus modal glyph mvvm viewmodel',
    '2D D-Pad cone navigation, modal focus stacks, 5-device glyph swap & two-way MVVM bindings.');
  Reg('hlod_studio', 'World Partition HLOD Spatial Cluster & Draw-Call Merger Studio', 'HLOD',
    shcWorldEnvironment, 333, 'hlod hierarchical lod spatial cluster cell proxy draw call hysteresis',
    'Spatial XZ grid prop clustering, single-draw-call merged cell proxies & camera hysteresis.');
  Reg('ribbon_studio', 'Niagara Sword-Slash Ribbon Trail & Arc Lightning VFX Studio', 'RibbonVFX',
    shcMaterialsVfxLighting, 334, 'niagara ribbon sword slash blade trail catmull lightning bolt beam',
    'Dual-socket weapon slash arcs, Catmull-Rom subdivided ribbons & midpoint-displaced lightning.');
  Reg('settlement_studio', 'PCG Biome Settlement, Road Graph & Building Lot Studio', 'Village',
    shcArchitecturePcg, 335, 'settlement village crossroads town building parcel lot gabled fence',
    'Road-intersection graphs, zero-overlap setback building lots, gabled houses & palisade fences.');
  Reg('telemetry_insights', 'Unreal Insights Live Telemetry Ring-Buffer & Flame-Graph Studio', 'Insights',
    shcPerformanceQaDeploy, 336, 'unreal insights telemetry ringbuffer flamegraph p50 p95 p99 chrometrace perfetto',
    '120-frame ring-buffer flame-graph profiler, P50/P95/P99 hitch detector & Perfetto JSON export.');

  { Horizon 8 (Phases 337-346 — UE 6.0+ StateTree, Control Rig, MegaLights, Erosion, Data Layers & Golden QA Parity, +10 -> 66 studios) }
  Reg('state_tree', 'StateTree Hierarchical AI Decision Tree, Evaluators & Task Studio', 'StateTree',
    shcCharactersAiGas, 337, 'statetree hierarchical ai selector enter condition evaluator preemption mermaid',
    'Hierarchical selector trees, spatial evaluators, ancestor transition preemption & Mermaid export.');
  Reg('control_rig', 'Control Rig Procedural Multi-Bone FABRIK & Twist Distribution Studio', 'CtrlRig',
    shcCharactersAiGas, 338, 'control rig procedural multi bone fabrik ik solver twist roll tail tentacle',
    'Arbitrary N-joint FABRIK solver, anti-candy-wrapper twist roll & sinusoidal tail waves.');
  Reg('spring_arm', 'Spring-Arm Camera Collision Whisker Probe & Lagged Boom Studio', 'SpringArm',
    shcCinematicsAudioInput, 339, 'spring arm camera boom whisker ray collision pull in lag shoulder',
    '5-whisker WorldRay camera occlusion pull-in, asymmetric ease-out recovery & chase lag.');
  Reg('erosion_studio', 'Landscape Thermal Talus & Droplet Hydraulic Erosion Baker Studio', 'Erosion',
    shcWorldEnvironment, 340, 'terrain landscape thermal talus hydraulic raindrop erosion sediment splatmap',
    'Mass-conserving Olsen thermal repose slumping, Beyer hydraulic gullies & RGBA splatmaps.');
  Reg('mega_lights', 'MegaLights Clustered 3D Light-Grid Culler, Gobo Cookie & Flicker Studio', 'MegaLight',
    shcMaterialsVfxLighting, 341, 'megalights clustered tile light grid culler gobo cookie venetian caustic flicker',
    '16x8x16 clustered 3D light-grid hotspot culler, procedural gobo cookies & torch flicker.');
  Reg('gameplay_cue', 'Gameplay Cue Combat Feedback, Hit-Stop & Floating Damage-Number Studio', 'GameCue',
    shcCharactersAiGas, 342, 'gameplay cue combat hit stop freeze timescale camera punch floating damage crit pool',
    'Tag-routed combat cues, 0.05x hit-stop freezes, camera punch & zero-alloc damage popups.');
  Reg('data_layers', 'World Partition Runtime Data Layers & Sub-Layer Inheritance Studio', 'DataLayer',
    shcWorldEnvironment, 343, 'world partition runtime data layer unloaded hidden activated scenario inheritance',
    'Hierarchical Unloaded/LoadedHidden/Activated Data Layers and 1-click scenario presets.');
  Reg('jiggle_bone', 'Secondary-Motion Jiggle Bone Springs & Spherical Limit Cone Studio', 'Jiggle',
    shcCharactersAiGas, 344, 'jiggle bone spring secondary motion inertia damping gravity spherical cone ear pouch',
    'Sub-stepped inertial world-space tip springs, gravity sag & spherical limit-cone clamping.');
  Reg('soundscape_studio', 'Ambient Soundscape Biome Director & Acoustic Ray Occlusion Studio', 'SndScape',
    shcCinematicsAudioInput, 345, 'soundscape ambient biome birds crickets wind cavern ray acoustic occlusion lpf',
    'Context-reactive biome palettes, 3D hemisphere call scatter & WorldRay wall muffling.');
  Reg('regression_harness', 'Deterministic Golden-Snapshot State Hasher & Drift Auditor Studio', 'Regress',
    shcPerformanceQaDeploy, 346, 'determinism golden snapshot fnv1a hash replay drift regression qa audit',
    '64-bit FNV-1a world-state hasher, dual-run seeded replay verifier & per-actor drift diff.');

  { Horizon 9 (Phases 347-356 — UE 6.0+ Choosers, Groom, Parkour, RVT, Mover 2.0, Camera Rail, Meshlets, Tet Flesh, MassTraffic & Live Cook Parity, +10 -> 76 studios) }
  Reg('chooser_table', 'Chooser Tables Context-Driven Multi-Column Asset Selector Studio', 'Chooser',
    shcCharactersAiGas, 347, 'chooser table context tag prefix range priority weighted asset montage bark',
    'Hierarchical GameplayTag prefix columns, numeric ranges, priority tiers & weighted tie-breaking.');
  Reg('groom_studio', 'Groom Strand Hair / Fur Clump Cards & Inertial Wind Studio', 'Groom',
    shcMaterialsVfxLighting, 348, 'groom strand hair fur clump card curl frizz scalp collision verlet wind',
    'Fibonacci scalp guides, progressive root-to-tip lock clumping, scalp anti-clip & Verlet wind.');
  Reg('traversal_studio', 'Parkour Traversal Vault, Mantle, Ledge Scanner & Warp Studio', 'Parkour',
    shcCharactersAiGas, 349, 'parkour traversal vault mantle step climb worldray obstacle bezier motion warp gasp',
    'Multi-height WorldRay obstacle classifier (Step/Vault/Mantle/Climb) & Bezier root-motion warp.');
  Reg('rvt_studio', 'Runtime Virtual Texture (RVT) LRU Tile Cache & Snow/Mud Trail Studio', 'RVT/Snow',
    shcWorldEnvironment, 350, 'rvt runtime virtual texture lru page tile snow mud sand footprint rut berm',
    'LRU virtual page residency table, deformable snow/mud sinkage + berms & heightmap PNG export.');
  Reg('mover_studio', 'Chaos Mover 2.0 Rollback-Ready Kinematic Character Modes Studio', 'Mover2',
    shcCharactersAiGas, 351, 'chaos mover 2 rollback syncstate walk slide wallrun swim grapple rewind netcode',
    'Stateless InputCmd + SyncState locomotion across 6 modes with 128-tick rollback resimulation.');
  Reg('camera_rail', 'Camera Rig Rail Closest-Point Auto-Dolly & Co-Op Framing Studio', 'CamRail',
    shcCinematicsAudioInput, 352, 'camera rig rail catmull auto dolly look ahead deadzone coop split merge fov',
    'Closest-point Catmull-Rom auto-dolly, velocity look-ahead, deadzone aim & 2P split hysteresis.');
  Reg('meshlet_studio', 'Nanite-Style Meshlet Cluster Builder & Normal-Cone Culler Studio', 'Meshlet',
    shcMaterialsVfxLighting, 353, 'nanite meshlet cluster 64v 124t bounding sphere normal cone backface cull pixel error lod',
    'Greedy 64v/124t spatial meshlets, perspective normal-cone backface rejection & pixel-error LOD.');
  Reg('tet_softbody', 'Chaos Flesh Tetrahedral Volume-Preserving XPBD Soft-Body Studio', 'TetFlesh',
    shcArchitecturePcg, 354, 'chaos flesh tetrahedral xpbd softbody signed volume 6v inversion free tendon',
    '5-tet-per-cell 3D deformable lattices with exact signed-volume 6V XPBD & 0 tet inversions.');
  Reg('mass_traffic', 'MassTraffic Multi-Lane Road Network, Signal Phases & IDM Studio', 'Traffic',
    shcCharactersAiGas, 355, 'masstraffic road lane intersection signal nema red green yellow idm headway car',
    '8-lane urban crossroads, conflict-free NEMA 4-way signal interlocks & IDM safe car-following.');
  Reg('live_cook_auditor', 'Live Coding RTTI State Broker & Release Package Cook Auditor Studio', 'CookLive',
    shcPerformanceQaDeploy, 356, 'live coding rtti hot reload snapshot rehydrate coreredirect alias package cook audit',
    'Live RTTI snapshot/rehydrate with field-rename aliases & Release Package Cook readiness gate.');

  { Horizon 10 (Phases 357-366 — UE 6.0+ Surface GI SH2, Contextual Anim, Targeting Presets, Mutable Customizer, River Spline, Camera Cutaway, GameplayDebugger, Wind/Shockwave, Async Preloader & Collaborative Presence, +10 -> 86 studios) }
  Reg('surface_gi', 'Lumen-Style Surface Cache SH2 GI Probes & Sky-Occlusion Studio', 'GI-SH2',
    shcMaterialsVfxLighting, 357, 'lumen surface cache sh2 spherical harmonics gi irradiance probe sky occlusion color bleed',
    '3D SH2 irradiance probe volume with WorldRay sky-occlusion baking & trilinear color bleed.');
  Reg('contextual_anim', 'Contextual Anim Paired Finisher, Takedown & Co-Op Lift Studio', 'CtxAnim',
    shcCharactersAiGas, 358, 'contextual animation paired finisher stealth takedown parry coop boost ik warp dock',
    '2-actor relative docking slots, approach-cone & WorldRay wall gates, Hermite warp & IK sync.');
  Reg('targeting_studio', 'Targeting System Preset Lock-On Cone, Magnetism & Threat Studio', 'LockOn',
    shcCharactersAiGas, 359, 'targeting system preset lock on cone aim assist magnetism line of sight threat stick flick',
    'Multi-stage Gather/Filter/Score lock-on pipeline, right-stick target flick & aim magnetism.');
  Reg('mutable_studio', 'Mutable Modular Character Customizer, Morphs & Recipe Studio', 'Mutable',
    shcCharactersAiGas, 360, 'mutable character customizer modular armor hair helm clip morph slider swatch recipe',
    'Modular equipment slots, closed-helm hair exclusion, stature/bulk morphs & MUT1 recipe codes.');
  Reg('river_studio', 'Spline Water River / Rapids Flow, Width/Depth & Drift Studio', 'River',
    shcWorldEnvironment, 361, 'river spline water rapids waterfall gorge width depth continuity foam kayak drift',
    'Catmull-Rom variable-width river splines, Q = A * v gorge speedup, whitewater foam & drift.');
  Reg('occluder_fader', 'Smart Camera Occluder Cutaway / Dither Fade & Foliage Parting Studio', 'Cutaway',
    shcCinematicsAudioInput, 362, 'camera occluder cutaway roof wall fade dither alpha foliage grass parting arpg',
    '5-ray WorldRay wall/roof cutaway opacity fader & length-preserving radial tall-grass parting.');
  Reg('gameplay_debugger', 'GameplayDebugger Live 3D HUD & Numpad 0..5 Channels Studio', 'GDebug',
    shcPerformanceQaDeploy, 363, 'gameplay debugger hud numpad channel ai statetree targeting gas mover traffic gi snapshot',
    'Toggleable Numpad 0..5 3D diagnostic overlay & JSON snapshot across AI, LockOn, GAS, Mover & GI.');
  Reg('wind_studio', 'Procedural Foliage Wind Gust Field & Radial Shockwave Studio', 'WindFX',
    shcWorldEnvironment, 364, 'wind directional gust beaufort pivot painter trunk branch leaf sway radial shockwave blast',
    'Beaufort harmonic gusts, finite-speed radial blast shockwave rings & 3-tier trunk/branch sway.');
  Reg('preload_studio', 'Async Asset Preloader, Frame-Budgeted Warmup & VRAM Studio', 'Preload',
    shcPerformanceQaDeploy, 365, 'async asset preloader streamable warmup priority frame budget hitch free vram lru pinned',
    'Priority warmup queue with strict ms/frame hitch prevention & pinned-aware LRU VRAM eviction.');
  Reg('collab_presence', 'Multi-User Collaborative Presence Locks & Sub-Scene Conflict Studio', 'Collab',
    shcPerformanceQaDeploy, 366, 'multi user collaborative presence subtree lock conflict ancestor descendant lease heartbeat',
    'Hierarchical ancestor/descendant subtree reservation locks, lease heartbeats & 86-Studio Hub.');

  { Horizon 11 (Phases 367-380 — UE 5.x Substrate, Niagara Grid2D, GameplayMessageBus, ImpostorBaker, FPoseSnapshot, Custom Gravity, Cloud Shadows, Projectile Ballistics, Project Acoustics & Editor Optimization/Diff/Macro Tools -> 100 UE Studios & 23 MCP Tools) }
  Reg('substrate_studio', 'Substrate Multi-Slab Layered Material Mixer & Energy Studio', 'Substr',
    shcMaterialsVfxLighting, 367, 'substrate multi slab layered material clear coat dust water transmittance fresnel energy conservation',
    'Multi-slab vertical Fresnel/Beer-Lambert material mixer with strict energy conservation.');
  Reg('fire_grid_2d', 'Niagara Grid2D Cellular Fire Spread, Wind Front & Rain Studio', 'Fire2D',
    shcMaterialsVfxLighting, 368, 'niagara grid2d fire spread combustion cellular downwind flame stone firebreak rain douse ash',
    '2D fuel/temperature cellular fire propagation with wind advection, firebreaks & rain douse.');
  Reg('gameplay_messenger', 'Gameplay Message Bus & Squad Bark Priority Preemption Studio', 'MsgBus',
    shcCharactersAiGas, 369, 'gameplay message bus pub sub hierarchical tag squad radio bark priority preemption antispam',
    'Dot-boundary GameplayTag pub/sub router & squad voice bark arbiter with emergency preemption.');
  Reg('octahedral_impostor', 'Octahedral Billboard Impostor Atlas & 3-View Blend Studio', 'Impostor',
    shcMaterialsVfxLighting, 370, 'octahedral billboard impostor hemi uv atlas 3 view barycentric simplex lod card',
    'Bijective upper-hemisphere octahedral UV projection & 3-tile barycentric LOD card blending.');
  Reg('pose_snapshot', 'Skeletal Pose Snapshot, Dash Ghost Trail & Statue Freeze Studio', 'PoseSnap',
    shcCharactersAiGas, 371, 'pose snapshot skeletal dash ghost afterimage trail ring buffer alpha decay petrified statue',
    'Zero-allocation ring-buffer dash ghost silhouettes, spectral decay & petrified statue freeze.');
  Reg('macro_recorder', 'Editor Action Macro Recorder & 19th MCP Tool Studio', 'Macro',
    shcPerformanceQaDeploy, 372, 'editor action macro recorder batch transform replay parameterized json studio hub mcp',
    'Multi-step filtered transform macro recording, JSON export/import, replay & 19th MCP tool.');
  Reg('gravity_field', 'UE 5.4 Custom Directional & Planetary Gravity Studio', 'Gravity',
    shcWorldEnvironment, 373, 'dynamic custom gravity direction spherical planet walk hollow cylinder up vector slerp priority',
    'Custom directional & spherical gravity volumes with priority zones and antipodal-safe Up slerp.');
  Reg('cloud_shadows', 'Volumetric Cloud Shadow & Crepuscular Light-Shaft Studio', 'Clouds',
    shcMaterialsVfxLighting, 374, 'atmospheric volumetric cloud shadow scroller wind dual octave solar offset mie crepuscular god ray',
    'Solar-offset wind-advected dual-octave cloud transmittance & Henyey-Greenstein light shafts.');
  Reg('prefab_diff_merge', 'Three-Way Scene & Prefab Diff/Merge & 20th MCP Tool', 'Merge3',
    shcPerformanceQaDeploy, 375, 'three way scene prefab diff merge ancestor ours theirs conflict resolution studio hub',
    'Structural 3-way Ancestor/Ours/Theirs JSON merge, conflict policies & 20th MCP tool.');
  Reg('ballistic_studio', 'Projectile Movement, Drag, Magnus Drift & Lead Solver Studio', 'Ballistic',
    shcCharactersAiGas, 376, 'projectile movement ballistic trajectory quadratic drag crosswind magnus spin grazing ricochet penetration lead',
    'Sub-stepped drag + wind + Magnus flight, WorldRay grazing ricochets, cover penetration & lead.');
  Reg('acoustic_space', 'Project Acoustics Raytraced Reverb (RT60) & Diffraction Studio', 'Acoustic',
    shcCinematicsAudioInput, 377, 'project acoustics raytraced reverb sabine eyring rt60 predelay sky leak doorway portal diffraction lpf',
    'Fibonacci-sphere WorldRay room volume/absorption RT60 & Kurze-Anderson doorway diffraction LPF.');
  Reg('budget_treemap', 'Asset Size Map Squarified Budget Treemap & 21st MCP Tool', 'Treemap',
    shcPerformanceQaDeploy, 378, 'size map squarified scene memory triangle budget treemap bruls huizing van wijk outlier studio hub',
    'Bruls-Huizing-van Wijk squarified scene memory/triangle treemap, outlier hints & 21st MCP tool.');
  Reg('lod_instancing', 'Automated LOD Chain & GPU Instancing Optimizer (22nd MCP)', 'AutoLOD',
    shcPerformanceQaDeploy, 379, 'actor merging automated lod chain qem hysteresis gpu draw call instancing batch optimizer studio hub',
    'GPU draw-call instancing batch clustering, 4-tier hysteresis LOD chains & 22nd MCP tool.');
  Reg('shader_complexity', 'Viewport Overdraw & Shader ALU Complexity Auditor (23rd MCP)', 'Overdraw',
    shcPerformanceQaDeploy, 380, 'viewport quad overdraw transparency alpha stacking early z fragment shader alu hotspot studio hub',
    '32x18 screen-tile translucent overdraw & fragment ALU auditor, cutout hints & 23rd MCP tool.');

  { Horizon 12 (Phases 381–390 — Core Unreal Engine 5.5 Sub-Editors -> 110 UE Studios & 33 MCP Tools) }
  Reg('blueprint_editor', 'Blueprint Visual Scripting Editor (EventGraph, Construction & Nativizer)', 'Blueprint',
    shcCharactersAiGas, 381, 'blueprint ublueprint kismet visual scripting eventgraph construction script exec pin variable branch forloop delay timeline breakpoint pascal codegen mcp',
    'EventGraph + Construction Script node VM, Exec/Data pins, latent Delay/Timeline, breakpoints & Pascal nativizer (24th MCP).');
  Reg('pcg_graph', 'PCG Visual Node Graph Editor (Point-Cloud DAG, Difference & Self-Pruning)', 'PCGGraph',
    shcWorldEnvironment, 382, 'pcg upcggraph procedural content generation point cloud surface spline sampler density slope filter difference union self pruning spawner inspect mcp',
    'Directed point-cloud node graph with Surface/Spline samplers, Difference, Self-Pruning, Inspect & 25th MCP tool.');
  Reg('anim_blueprint', 'Animation Blueprint Editor (AnimGraph Pose Pipeline & AnimNotify Tracks)', 'AnimBP',
    shcCharactersAiGas, 383, 'animation blueprint uanimblueprint animgraph state machine layered blend per bone cached pose slot two bone ik animnotify animnotifystate mcp',
    'Visual AnimGraph pose pipeline (StateMachine, LayeredBlendPerBone, CachedPose, Slot, IK) & AnimNotify tracks (26th MCP).');
  Reg('behavior_tree', 'Behavior Tree & Blackboard Editor (Observer Aborts, Services & Parallel)', 'BehavTree',
    shcCharactersAiGas, 384, 'behavior tree ubehaviortree blackboard selector sequence simple parallel decorator observer aborts lower priority self service moveto mcp',
    'Composites (Selector/Sequence/SimpleParallel), Blackboard Decorators with Observer Aborts, Services & 27th MCP tool.');
  Reg('niagara_stack', 'Niagara Modular Emitter Stack & Curve Editor (4-Stage VFX & Collisions)', 'Niagara',
    shcMaterialsVfxLighting, 385, 'niagara uniagarasystem modular emitter stack spawn update curl noise point attractor drag size curve collision bounce spark mcp',
    'Reorderable 4-stage Niagara module stack, Curl Noise, Point Attractor, Size/Color curves, collision sub-sparks & 28th MCP.');
  Reg('umg_widget_anim', 'UMG Widget Animation Timeline & Anchor Slot Designer (UWidgetBlueprint)', 'UMGAnim',
    shcCinematicsAudioInput, 386, 'umg widget animation timeline uwidgetblueprint uwidgetanimation anchor flower slot opacity scale bounce overshoot forward reverse hover mcp',
    'Multi-track 2D UI keyframe timeline (Opacity/Trans/Scale/Color), Bounce/Overshoot easing, 9-point Anchor Flower & 29th MCP.');
  Reg('ik_retargeter', 'Skeletal IK Retargeter (UIKRetargeter, T/A-Pose Delta & 7-Chain FK/IK)', 'IKRetarget',
    shcCharactersAiGas, 387, 'skeletal ik retargeter uikretargeter uikrigdefinition bone chain spine arm leg t pose a pose stride scale foot ik mcp',
    'Cross-skeleton 7-chain FK/IK retargeter with T/A-pose reference delta compensation, pelvis stride scaling & 30th MCP.');
  Reg('physics_asset_phat', 'Physics Asset Editor (PhAT — Capsules, Joint Cones & Ragdoll Poke)', 'PhAT',
    shcCharactersAiGas, 388, 'physics asset editor phat uphysicsasset uskeletalbodysetup capsule sphere box swing1 swing2 twist cone collision disable ragdoll poke mcp',
    'Per-bone Capsule/Sphere/Box fitting, Swing1/Swing2/Twist cones, collision disable matrix, ragdoll poke & 31st MCP.');
  Reg('uv_editor', 'Modeling Mode UV Editor & Texel-Density Studio (Unwrap, Pack & Overlap Audit)', 'UVEditor',
    shcArchitecturePcg, 389, 'modeling mode uv editor xatlas unwrap box triplanar cylindrical seam conformal shelf pack overlap texel density mcp',
    'Planar/Box/Cylindrical/Conformal UV unwrap, rectilinear Shelf island packing, overlap audit, Texel Density & 32nd MCP.');
  Reg('level_instance_ofpa', 'Level Instances, Packed Level Actors & One-File-Per-Actor (OFPA)', 'LevelInst',
    shcWorldEnvironment, 390, 'level instance alevelinstance apackedlevelactor packed ism one file per actor ofpa externalactors git merge world partition mcp',
    'In-place Level Instance Edit/Commit/Discard/Break, Packed ISM batching & OFPA conflict-free per-actor Git merge (33rd MCP).');

  { Horizon 13 (Phases 391–400 — Remaining Production Unreal Engine 5.5 Sub-Editors) }
  Reg('material_instance', 'Material Instance Editor & Material Parameter Collections (MPC)', 'MatInst',
    shcMaterialsVfxLighting, 391, 'material instance umaterialinstanceconstant umaterialparametercollection mpc parent child override scalar vector texture static switch wetness snow mcp',
    'Multi-level Parent->Child Material Instance overrides, zero-recompile tuning, Static Switches & Global MPC broadcast (34th MCP).');
  Reg('static_skeletal_mesh_editor', 'Static & Skeletal Mesh Editor (Sockets, V-HACD Hulls & LODs)', 'MeshEd',
    shcArchitecturePcg, 392, 'static mesh editor skeletal mesh editor ustaticmesheditor uskeletalmesheditor socket manager vhacd kdop auto convex collision lod screen size mikk tangent mcp',
    'Bone/Mesh Socket Manager, V-HACD / K-DOP Auto-Convex Collision decomposition, 4-tier LODs & MikkTSpace tangents (35th MCP).');
  Reg('recast_navmesh', '3D Polygonal Recast NavMesh Volume & NavLinkProxy Studio', 'Recast3D',
    shcCharactersAiGas, 393, 'recast navmesh anavmeshboundsvolume arecastnavmesh anavlinkproxy multi floor 3d polygon slope step height agent radius headroom off mesh jump drop funnel astar mcp',
    'Multi-floor 3D headroom-aware polygonal NavMesh, directional ANavLinkProxy jump/drop links & portal-smoothed A* (36th MCP).');
  Reg('landscape_layers_splines', 'Landscape Edit Layers & Terrain-Carving Splines Studio', 'LandSpline',
    shcWorldEnvironment, 394, 'landscape edit layers ulandscapesplinescomponent non destructive additive alpha blend spline corridor road riverbed cut fill embankment splatmap mcp',
    'Non-destructive Additive/AlphaBlend Landscape Edit Layers, spline Cut/Fill embankment carving & 4-channel splatmap (37th MCP).');
  Reg('blueprint_scs_viewport', 'Blueprint Components Viewport & Inherited Subobject Tree (SCS)', 'BPComp',
    shcCharactersAiGas, 395, 'blueprint components viewport usimpleconstructionscript uscs_node uinheritablecomponenthandler inherited subobject tree capsule springarm camera delta override mcp',
    'Parent->Child Blueprint USCS_Node component inheritance, [Inherited] delta overrides & SpringArm->Camera assembly (38th MCP).');
  Reg('mesh_vertex_paint', 'Viewport Mesh Vertex Paint Mode & Multi-Layer Blend Studio', 'VPaint',
    shcMaterialsVfxLighting, 396, 'mesh vertex paint umeshpaintmode fmeshpaintparameters rgba channel mask radial falloff heightlerp moss puddle wear snow laplacian smooth mcp',
    '3D radial falloff RGBA vertex painting, channel masks, 1-ring Laplacian smooth & 4-layer HeightLerp blend (39th MCP).');
  Reg('take_recorder_livelink', 'Take Recorder & Live Link Real-Time Streaming Studio', 'TakeRec',
    shcCinematicsAudioInput, 397, 'take recorder livelink utakerecorder ilivelinkclient smpte timecode slate take douglas peucker reducekeys mocap vcam camera dejitter buffer mcp',
    'PIE gameplay-to-Sequencer clip capture, Douglas-Peucker ReduceKeys compression & LiveLink subject hub (40th MCP).');
  Reg('interchange_pipeline', 'Interchange Asset Import Pipeline & Reimport Rules Studio', 'Interchg',
    shcArchitecturePcg, 398, 'interchange asset import pipeline uinterchangemanager uinterchangepipelinestack fbx gltf zup yup cm ucx ubx usp socket srgb linear orm normal reimport override mcp',
    'DCC Z-Up/cm conversion, UCX_/SOCKET_ extraction, sRGB/Linear ORM rules & override-preserving 1-click Reimport (41st MCP).');
  Reg('lightmass_baker', 'Static Lightmap & Ambient Occlusion Atlas Baker (GPU Lightmass)', 'Lightmass',
    shcMaterialsVfxLighting, 399, 'gpu lightmass static lightmap ambient occlusion ao baker uv2 chart packing seam dilation radiosity color bleeding indirect bounces unbuilt lighting mcp',
    'Hemisphere ray-cast Sky AO + multi-bounce diffuse radiosity UV2 lightmap baking with 2px gutter seam dilation (42nd MCP).');
  Reg('remote_control_preset', 'Remote Control Web Preset Studio (URemoteControlPreset)', 'RemoteWeb',
    shcCinematicsAudioInput, 400, 'remote control web preset uremotecontrolpreset icvfx virtual production lookdev fader range clamp rtti padlock rest http 30010 mcp',
    'Artist-curated virtual-production Web fader groups, [Min..Max] clamping, live TypInfo RTTI sync & HTTP /remote REST (43rd MCP).');

  { Horizon 14 (Phases 401-410 — Deep Unreal-Grade Architectural Unification: Non-Modal Docking, Live 3D Viewports, glTF/X3D Buffers & GPU Shaders) }
  Reg('dockable_workspace', 'Non-Modal Multi-Tab Workspace & Layout Studio (FTabManager)', 'Workspace',
    shcPerformanceQaDeploy, 401, 'dockable workspace ftabmanager flayoutsaverestore non modal studio tabs layout preset ctrl space content drawer tear off floating window selection sync mcp',
    'Non-modal multi-tab studio docking, Ctrl+Space Content Drawer, floating tear-off & 6 UE5 Layout Presets (44th MCP).');
  Reg('subeditor_3d_viewports', 'Embedded 3D TCastleControl Sub-Editor Viewport Studio (SEditorViewport)', '3DSubVP',
    shcMaterialsVfxLighting, 402, 'embedded 3d tcastlecontrol tcastleviewport seditorviewport fadvancedpreviewscene orbit camera l drag environment light rig wireframe lit unlit mannequin shader ball mcp',
    'Hardware-accelerated OpenGL/Vulkan TCastleControl sub-editor viewports, L+Drag HDR lighting rig & F-key framing (45th MCP).');
  Reg('gltf_skin_binding', 'glTF / X3D TSkinNode & USkeleton Live Scene Binding Studio (Persona)', 'GltfSkin',
    shcCharactersAiGas, 403, 'gltf x3d tskinnode uskeleton persona bone hierarchy skinweights0 inversebindmatrices timesensor animation clips animblueprint ikretargeter phat mesh sockets live scene binding mcp',
    'Direct glTF/X3D TSkinNode bone tree, SkinWeights0 audit & TTimeSensorNode clip binding across AnimBP, IKRetargeter, PhAT & Mesh Sockets (46th MCP).');
  Reg('x3d_mesh_buffer_binding', 'X3D IndexedFaceSet / IndexedTriangleSet Mesh, RGBA, Hull & UV1/UV2 Buffer Studio', 'X3DBuf',
    shcArchitecturePcg, 404, 'x3d indexedfaceset indexedtriangleset fmeshdescription coordinate multitexturecoordinate uv0 uv2 lightmap colorrgba vertex paint mikktspace tangent vhacd convex collision pixeltexture live buffer binding mcp',
    'Direct TIndexedTriangleSetNode & TIndexedFaceSetNode UV0/UV2_LIGHTMAP, ColorRGBA, MikkTSpace Tangent, V-HACD & Lightmass PixelTexture binding (47th MCP).');
  Reg('glsl_effect_codegen', 'Live GLSL TEffectNode Composable Shader Codegen Studio (FHLSLMaterialTranslator)', 'GLSLGen',
    shcMaterialsVfxLighting, 405, 'glsl teffectnode teffectpartnode plug_main_texture_apply plug_material_metallic_roughness plug_lighting_apply fhlslmaterialtranslator fmaterialshadermap static switch permutation zero recompile uniforms mpc substrate material graph mcp',
    'Live GLSL TEffectNode & AddCustomField zero-recompile uniform codegen for MaterialInstance, MPC, Substrate & MaterialGraph (48th MCP).');
  Reg('pie_live_graph_debugger', 'PIE Bi-Directional Blueprint, Behavior Tree, StateTree & AnimBP Live Wire Debugger', 'PIEDebug',
    shcCharactersAiGas, 406, 'play in editor pie live wire debugger fkismetdebugutilities fgameplaydebugger visual logger vislog f9 breakpoint continue f5 step over f10 pin watch blackboard observer abort statetree animblueprint pose heat mcp',
    'Synchronized 4-graph Play-In-Editor live wire heat pulses, F9/Data breakpoints, F5/F10 stepping & 240-frame VisLog scrubber (49th MCP).');
  Reg('gpu_instanced_batches', 'Hardware-Instanced GPU Transform-Matrix Batch Studio (ISM / HISM & FInstanceSceneData)', 'GPUISM',
    shcPerformanceQaDeploy, 407, 'gpu instanced static mesh ism hism uinstancedstaticmeshcomponent uhierarchicalinstancedstaticmeshcomponent finstancescenedata 64b vbo cluster frustum cull lod packed level actor pcg foliage mass crowd mcp',
    'Single-draw 64B FInstanceSceneData GPU VBO batching, zero-recompile crowd/wind updates & 4x4 HISM cluster frustum/LOD culling (50th MCP).');
  Reg('gpu_niagara_renderer', 'GPU Niagara Sprite, Velocity-Spark & Trail-Ribbon Streamer (UNiagaraRendererProperties)', 'GPUNiag',
    shcMaterialsVfxLighting, 408, 'gpu niagara sprite ribbon renderer uniagaraspriterendererproperties uniagararibbonrendererproperties billboard velocity spark trail strip subuv flipbook dynamic vbo glsl soft particle mcp',
    'Single-draw dynamic GPU VBO billboard, velocity-aligned spark & mitered ribbon trail streamer with SubUV flipbook & soft-glow GLSL (51st MCP).');
  Reg('asset_reference_viewer', 'Content Browser Custom Asset Thumbnails, Tab Router & Reference Viewer (EdGraph_ReferenceViewer)', 'RefView',
    shcArchitecturePcg, 409, 'content browser custom asset thumbnails sassetthumbnail fassetregistrymodule edgraph reference viewer referencers dependencies size map delete safety double click studio tab routing castle-bp castle-mi castle-mpc castle-niagara mcp',
    '12 native UE5/CGE custom asset procedural RGBA thumbnails, double-click Studio tab router & bidirectional Reference Viewer (52nd MCP).');
  Reg('rhi_compute_bridge', 'Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query Bridge Studio (FRDGBuilder)', 'RHIComp',
    shcPerformanceQaDeploy, 410, 'vulkan 1.3 opengl 4.6 rhi compute shader spirv 1.5 vk_khr_ray_query gl_ext_ray_query frdgbuilder ssbo rgba16f uav dispatchindirect pso cache sync2 barrier lumen sh2 gi gpu lightmass quad overdraw mcp',
    'Vulkan 1.3 SPIR-V 1.5 RayQueryKHR & OpenGL 4.6 SSBO compute dispatches bridging Lumen SH2 GI, GPU Lightmass & Overdraw (53rd MCP).');

  { Horizon 15 (Phases 411-420 — UE 5.5 Movie Render Queue, Virtual Shadow Maps, PCG Biome Core, Chaos Visual Debugger, MetaHuman RigLogic, Modular Control Rig, Gameplay Camera System, Zen DDC, Pixel Streaming 2 & Functional Tests) }
  Reg('movie_render_queue', 'Movie Render Queue & Multi-Pass AOV Render Graph Studio (UMovieGraphConfig)', 'MovieRQ',
    shcCinematicsAudioInput, 411, 'movie render queue mrq umoviepipelinequeue umoviegraphconfig halton spatial temporal anti aliasing shutter angle motion blur high res cosine feathered tiles beauty depth normal cryptomatte smpte burn in mcp',
    'Halton(2,3) spatial/temporal AA, shutter motion blur, cosine-feathered 4K/8K tiles, 5-pass AOVs & SMPTE Burn-In (54th MCP).');
  Reg('virtual_shadow_maps', 'Virtual Shadow Maps (VSM) Clipmap & 16K Page Cache Visualizer (FVirtualShadowMapArray)', 'VSM16K',
    shcMaterialsVfxLighting, 412, 'virtual shadow maps vsm fvirtualshadowmaparray fvirtualshadowmapclipmap 16k page table cached static page movable invalidation wpo toroidal scroll smrt soft penumbra mcp',
    '16Kx16K virtual shadow paging, 6 directional clipmaps (0.98mm/tx), static green cache vs movable red invalidation & SMRT (55th MCP).');
  Reg('pcg_biome_core', 'PCG Biome Core & Hierarchical Ecotone Grid Studio (UPCGBiomeCore)', 'PCGBiome',
    shcWorldEnvironment, 413, 'pcg biome core upcgbiomecore ubiomedefinition biometexture ecotone blend priority redwood alpine peatbog volcanic hierarchical grid 64m 16m 4m self pruning mcp',
    'Priority-blended 4-biome ecotone transitions (Sum=1.0) & Unbounded->64m->16m->4m hierarchical self-pruning grids (56th MCP).');
  Reg('chaos_visual_debugger', 'Chaos Visual Debugger (CVD) Frame Scrubber, Manifolds & SQ Studio (FChaosVDRuntimeModule)', 'ChaosCVD',
    shcPerformanceQaDeploy, 414, 'chaos visual debugger cvd fchaosvdruntimemodule pbdrigids evolution timeline awake sleeping islands contact manifold impulse joint lambda raycast sweep overlap scene query mcp',
    '60-frame Chaos PBDRigids timeline scrubber, awake/sleeping islands, contact normal/friction impulses & SQ traces (57th MCP).');
  Reg('metahuman_riglogic', 'MetaHuman Facial ControlBoard & RigLogic 52-FACS Studio (FRigLogic / .dna)', 'MetaHuman',
    shcCharactersAiGas, 415, 'metahuman facial controlboard ctrl_expressions riglogic dna 52 arkit facs action units psd corrective blendshapes wrinkle maps viseme lip sync mcp',
    'CTRL_expressions 2D facial rig board driving 52 ARKit/FACS channels, quadratic PSD combos & 3-zone wrinkle masks (58th MCP).');
  Reg('modular_control_rig', 'Modular Control Rig Socket Connector & Multi-Limb Studio (UModularRig)', 'ModRig',
    shcCharactersAiGas, 416, 'modular control rig umodularrig frigmoduleconnector socket connector spine arm leg reverse foot digitigrade quadruped spline tail 2bone ik mcp',
    'Typed FRigModuleConnector socket assembly across Humanoid & Quadruped rigs with 2-Bone IK & Reverse-Foot pivots (59th MCP).');
  Reg('gameplay_camera_system', 'Gameplay Camera System Node Evaluator & BlendStack Studio (UCameraAsset)', 'GameCam',
    shcCinematicsAudioInput, 417, 'gameplay camera system ucameraasset ucamerarigasset fcamerablendstack ucameradirector boom arm framing deadzone critical spring damper whisker collision push fov ads mcp',
    '6-node UCameraRigAsset pipeline (BoomArm, CriticalDamper, Whisker CollisionPush, FOV) & Priority BlendStack (60th MCP).');
  Reg('zen_ddc_iostore', 'Zen Server, Derived Data Cache (DDC) & .utoc/.ucas IoStore Studio (FIoStoreWriter)', 'ZenDDC',
    shcPerformanceQaDeploy, 418, 'zen storage server derived data cache ddc fderiveddatacacheinterface iostore fiostorewriter utoc ucas content addressable chunk deduplication oodle nvme cloud cache mcp',
    '4-tier Zen DDC cache profiler (RAM->NVMe->Cloud->Cook) & content-addressed .utoc/.ucas chunk deduplication (61st MCP).');
  Reg('pixel_streaming_2', 'Pixel Streaming 2 WebRTC ABR & Browser Input Studio (UPixelStreaming2Plugin)', 'PixStrm2',
    shcCinematicsAudioInput, 419, 'pixel streaming 2 upixelstreaming2plugin webrtc abr av1 nvenc h264 sfu multi peer freezeframe datachannel browser touch mouse uv backprojection mcp',
    'AV1/H.264 WebRTC GCC adaptive bitrate, multi-peer SFU telemetry, FreezeFrame & browser UV back-projection (62nd MCP).');
  Reg('functional_test_frontend', 'Session Frontend Functional Tests & Ground-Truth Image Diff Studio (AFunctionalTest)', 'FuncTest',
    shcPerformanceQaDeploy, 420, 'session frontend functional tests afunctionaltest fscreenshotfunctionaltest latent automation bdd describe it ground truth rmse psnr ssim image diff heatmap mcp',
    'Latent AFunctionalTest & BDD runner with Ground-Truth RMSE/PSNR/SSIM pixel-tolerance diff heatmaps (63rd MCP).');

  { Horizon 16 (Phases 421-430 — UE 5.5 Chaos Dataflow Fracture, Cloth Panel Tailor, Nanite Tessellation, Heterogeneous Volumes, ML Deformer, nDisplay ICVFX, DMX Console, ZoneGraph SmartObjects, World Partition 2D Grid & Horde/UBA) }
  Reg('dataflow_fracture_graph', 'Chaos Fracture & UDataflow Geometry Collection Studio (UGeometryCollection)', 'Dataflow',
    shcArchitecturePcg, 421, 'chaos fracture mode udataflow ugeometrycollection non destructive voronoi radial spiderweb masonry brick level cluster proximity connectivity strain threshold exploded view mcp',
    '7-node UDataflow fracture DAG (Voronoi/Radial/Brick), Level 1..2 strain clusters & exploded view (64th MCP).');
  Reg('chaos_cloth_panel_dataflow', 'Chaos Cloth 2D Sewing Pattern Tailor & 3D Garment Draping Studio (UChaosClothAsset)', 'Cloth2D',
    shcArchitecturePcg, 422, 'chaos cloth asset uchaosclothasset fclothpatterntodynamicmesh 2d sewing pattern bodice sleeve pleated skirt seam stitch weld warp weft xpbd garment drape mcp',
    '6-panel 2D garment sewing pattern sheet, 10 welded seam stitch pairs & XPBD 3D mannequin draping (65th MCP).');
  Reg('nanite_tessellation_displacement', 'Nanite Adaptive Tessellation & Micro-Displacement Studio (FNaniteTessellation)', 'NanTess',
    shcMaterialsVfxLighting, 423, 'nanite adaptive tessellation micro polygon displacement fnanitetessellation r.nanite.tessellation barycentric dice center magnitude cobblestone basalt relief zero crack mcp',
    'Screen-space 2px barycentric micro-polygon tessellation & crack-free Center/Magnitude height displacement (66th MCP).');
  Reg('local_fog_heterogeneous_volumes', 'Local Fog Volumes & Sparse VDB Heterogeneous Volumes Studio (UHeterogeneousVolumeComponent)', 'HetVol',
    shcMaterialsVfxLighting, 424, 'local fog volume ulocalfogvolumecomponent heterogeneous volume uheterogeneousvolumecomponent sparse openvdb nanovdb brick beer lambert blackbody kelvin fireball smoke raymarch mcp',
    'Analytic ULocalFogVolumeComponent + sparse 8x8x8 NanoVDB Beer-Lambert & Planckian blackbody raymarcher (67th MCP).');
  Reg('skeletal_deformer_ml_nni', 'Optimus Deformer Graph & Neural Morph ML Deformer Studio (UMLDeformerAsset)', 'MLDeform',
    shcCharactersAiGas, 425, 'optimus mesh deformer umeshdeformer ml deformer umldeformerasset uneuralmorphmodel nni mlp lbs dual quaternion dqs bicep muscle bulge fem rmse mcp',
    'Optimus LBS vs Dual-Quaternion vs UNeuralMorphModel MLP pose-space muscle bulge & crease correction (68th MCP).');
  Reg('ndisplay_icvfx_stage', 'nDisplay Curved LED Volume, Inner Frustum & OCIO Studio (ADisplayClusterRootActor)', 'nDisplay',
    shcCinematicsAudioInput, 426, 'ndisplay icvfx virtual production adisplayclusterrootactor curved led wall inner frustum overscan chromakey markers opencolorio ocio acescg pq st2084 genlock mcp',
    '250-deg curved LED volume, off-axis Inner Frustum overscan, 24Hz Genlock cluster & OCIO PQ calibration (69th MCP).');
  Reg('dmx_lighting_console', 'DMX (sACN / Art-Net) Universe Patcher, Pixel Mapper & Truss Studio (UDMXLibrary)', 'DMX512',
    shcCinematicsAudioInput, 427, 'dmx dmx512 sacn e1.31 artnet udmxlibrary dmxpixelmapping universe patcher 16bit pan tilt dimmer gobo moving head concert truss pixel mapper mcp',
    'Conflict-free 512-ch DMX Universe patcher, 16-bit Pan/Tilt moving-heads, 2D Pixel Mapper & sACN 44Hz (70th MCP).');
  Reg('mass_smartobject_zonegraph', 'ZoneGraph Pedestrian Bezier Lanes & MassSmartObject Slot Studio (AZoneShape)', 'ZoneSO',
    shcCharactersAiGas, 428, 'zonegraph azoneshape fzonegraphstorage masssmartobject umasssmartobjecthandler usmartobjectdefinition pedestrian cubic bezier sidewalk crosswalk slot claim mcp',
    'Cubic Bezier sidewalk/crosswalk AZoneShape lanes, tag-gated intersections & atomic SmartObject slot claims (71st MCP).');
  Reg('world_partition_2d_grid', 'World Partition 2D Editor Map, Region Loader & Multi-Grid Studio (SWorldPartitionEditorGrid2D)', 'WPGrid2D',
    shcWorldEnvironment, 429, 'world partition 2d editor grid sworldpartitioneditorgrid2d uworldpartitionruntimespatialhash marquee load region hlod1 streaming source velocity capsule mcp',
    'Interactive 8x8 World Partition 2D cell map, marquee Load Region, 128m/512m multi-grid & velocity capsule (72nd MCP).');
  Reg('unreal_horde_uba_ci', 'Horde BuildGraph DAG & Unreal Build Accelerator (UBA) Farm Studio (UbaVisualizer)', 'HordeUBA',
    shcPerformanceQaDeploy, 430, 'horde buildgraph ci cd unreal build accelerator uba ubavisualizer remote cpu detour vfs cas shadercompileworker iostore 150 studios mcp',
    'Topological 6-stage BuildGraph CI DAG + 128/256-core UBA TCP-detoured C++ & Shader farm (150th Studio / 73rd MCP).');

  { Horizon 17 (Phases 431-440 — OpenUSD Stage, Composure VFX, Motion Design Avalanche, Chaos Cluster Union, Water Buoyancy, Niagara Fluids 3D, MassAvoidance, Motion Warping, Widget Reflector & Zen Cook-On-The-Fly) }
  Reg('usd_stage_layer_composer', 'OpenUSD Stage LIVRPS Sublayer Composer, VariantSets & Payload Studio (AUsdStageActor)', 'USDStage',
    shcArchitecturePcg, 431, 'openusd usd stage editor ausdstageactor susdstage livrps sublayer sessionlayer variantset reference payload deferred usda usdc mcp',
    'OpenUSD LIVRPS 4-sublayer stack, EditTarget SessionLayer, VariantSets & deferred Payload RAM gate (74th MCP).');
  Reg('composure_cg_plate_compositor', 'Composure Real-Time Media Plate, Despill Chromakey & CG Holdout Studio (ACompositingElement)', 'Composr',
    shcCinematicsAudioInput, 432, 'composure acompositingelement amediaplatecompelement acglayercompelement chromakeyer green blue screen luma despill brown conrady lens stmap shadow catcher holdout mcp',
    '4-layer Composure SDI MediaPlate ChromaKeyer, luma despill, Brown-Conrady STMap & CG holdout (75th MCP).');
  Reg('motion_design_cloner_effectors', 'Motion Design (Project Avalanche) 3D Cloner & Effector Studio (UCEClonerComponent)', 'AvaClone',
    shcCinematicsAudioInput, 433, 'motion design project avalanche uceclonercomponent aceeffectoractor honeycomb hex phyllotaxis golden spiral cloner spherical push step ripple effector broadcast mograph mcp',
    '64-instance Honeycomb / Phyllotaxis / 8x8 Motion Design Cloner + Hermite falloff Push/Step/Ripple Effectors (76th MCP).');
  Reg('chaos_modular_vehicle_sim', 'Chaos Modular Vehicle & UClusterUnionComponent Mass-Inertia Studio', 'ModVeh',
    shcCharactersAiGas, 434, 'chaos modular vehicle uchaosmodularvehiclecomponent uclusterunioncomponent constructible weld detach breakoff parallel axis steiner inertia tensor center of mass thruster yaw mcp',
    '8-module UClusterUnionComponent constructible chassis, Steiner inertia tensor & breakoff yaw torque (77th MCP).');
  Reg('water_zone_jonswap_swell', 'WaterZone RG16F WaterInfoTexture & JONSWAP Capillary Swell Studio (AWaterZone)', 'WaterZn',
    shcWorldEnvironment, 435, 'waterzone awaterzone waterinfotexture rg16f jonswap beaufort dispersion swell pontoon hydrostatics heave pitch roll mcp',
    'AWaterZone RG16F WaterInfoTexture baker + 6-band JONSWAP dispersion swell & 4-pontoon hydrostatics (78th MCP).');
  Reg('niagara_fluids_flip_grid3d', 'Niagara Fluids Grid3D Pressure-Jacobi Plume & FLIP Splash Tank Studio', 'Fluid3D',
    shcMaterialsVfxLighting, 436, 'niagara fluids grid3d uniagaradatainterfacegrid3dcollection mac staggered pressure jacobi divergence free gas pyro plume flip pic splash tank vorticity mcp',
    '8x12x8 Niagara Fluids MAC Pressure-Jacobi gas plume + 95% FLIP / 5% PIC splash tank solver (79th MCP).');
  Reg('mass_avoidance_navmesh_lanes', 'MassAvoidance Predictive TTC Steering & 4-Bucket MassLOD Studio', 'MassAvd',
    shcCharactersAiGas, 437, 'massavoidance umassmovingavoidanceprocessor umassstandingavoidanceprocessor umasssimulationlodprocessor predictive ttc steering force standing obstacle high medium low off lod mcp',
    'Predictive TTC capsule steering + standing obstacle deflection & 60/20/5/0Hz MassLOD buckets (80th MCP).');
  Reg('retargeted_root_motion_warping', 'Motion Warping Multi-Window SkewWarp Sync-Point Studio (UMotionWarpingComponent)', 'MotWarp',
    shcCharactersAiGas, 438, 'motion warping umotionwarpingcomponent uanimnotifystate_motionwarping urootmotionmodifier_skewwarp sync point mantle vault landing zero error root motion mcp',
    '3-window AnimNotifyState_MotionWarping SkewWarp transforming root-motion onto dynamic ledges with 0.0mm error (81st MCP).');
  Reg('widget_reflector_slate_insights', 'Widget Reflector Hit-Test Picker & Slate Insights Paint Studio (SWidgetReflector)', 'SlateRef',
    shcPerformanceQaDeploy, 439, 'widget reflector swidgetreflector slate insights sinvalidationpanel uinvalidationbox uretainerbox hit test picker selfhittestinvisible volatile dpi scale mcp',
    'SWidgetReflector hit-test ray picker, SInvalidationPanel static green vs volatile red cache & DPI profiler (82nd MCP).');
  Reg('zen_cook_on_the_fly_streaming', 'Zen Cook-On-The-Fly Live Target-Device Streamer Studio (ICookOnTheFlyNetworkServer)', 'ZenCOTF',
    shcPerformanceQaDeploy, 440, 'zen cook on the fly cotf icookontheflynetworkserver live target device shader astc spirv metal hot reload network streamer 160 milestone mcp',
    'ICookOnTheFlyNetworkServer 4-target on-demand shader/texture network streaming & sub-50ms hot-reload (83rd MCP — 160th Studio).');

  { Horizon 18 (Phases 441-450 — Reference Path Tracer, Landscape Grass WPO, RBF Pose Driver, Audio Insights & Modulation, NavMesh Invokers, Data Validation, PCG Subdivision Grammar, Sequencer TimeWarp Layers, Lumen Mesh Cards & Memory Insights -> 170 UE Studios & 93 MCP Tools) }
  Reg('path_tracer_reference_aov', 'Reference Path Tracer Progressive MIS & OIDN Denoiser Studio (FPathTracingRenderer)', 'PathTrc',
    shcMaterialsVfxLighting, 441, 'reference path tracer fpathtracingrenderer progressive monte carlo mis russian roulette maxpathintensity firefly clamp openimagedenoise oidn albedo normal aov mcp',
    'Unbiased Reference Path Tracer progressive MIS integrator, MaxPathIntensity firefly clamp & OIDN AOV denoiser (84th MCP).');
  Reg('landscape_grass_nanite_wpo', 'ULandscapeGrassType Sub-Tiles & Nanite WPO Cutoff Studio (FLandscapeGrassMapsBuilder)', 'GrassWPO',
    shcWorldEnvironment, 442, 'ulandscapegrasstype fgrassvariety flandscapegrassmapsbuilder nanite foliage worldpositionoffsetdisabledistance wpo cutoff vsm page invalidation guard async weightmap subtile mcp',
    'Async 8x8 ULandscapeGrassType weightmap sub-tiles & Nanite WPO distance auto-disable VSM cache guard (85th MCP).');
  Reg('skeleton_curve_morph_pose_driver', 'UPoseAsset & RBF AnimNode_PoseDriver Corrective Morph Studio (FRBFParams)', 'RBFMorph',
    shcCharactersAiGas, 443, 'uposeasset fanimnode_posedriver frbfparams radial basis function gaussian exponential cubic swing cone clavicle deltoid corrective umorphtarget partition of unity mcp',
    'Swing-space RBF PoseDriver (Gaussian/Exp/Cubic) driving 5 corrective shoulder morph curves with Sum(w)=1.0 (86th MCP).');
  Reg('audio_insights_modulation_matrix', 'Audio Insights & Audio Modulation ControlBus Matrix Studio (USoundControlBusMix)', 'AudioMod',
    shcCinematicsAudioInput, 444, 'audio insights faudioinsightsmodule audio modulation usoundcontrolbus usoundcontrolbusmix envelope follower lfo lpf hpf loudness lufs physical virtualized loop voice mcp',
    'Audio Insights physical/virtualized loop voice profiler, EBU R128 LUFS & USoundControlBusMix matrix (87th MCP).');
  Reg('smart_navmesh_invoker_octree', 'UNavigationInvokerComponent Tile Pool & FNavigationOctree Studio', 'NavInvk',
    shcCharactersAiGas, 445, 'unavigationinvokercomponent fnavigationoctree dynamic navmesh tile pool generation radius removal radius hysteresis dirty bounds rebuild open world mcp',
    'Dynamic UNavigationInvokerComponent generation/removal radii, FixedTilePoolSize & FNavigationOctree dirty rebuild (88th MCP).');
  Reg('data_validation_changelist_gate', 'Data Validation (UEditorValidatorBase) & Changelist Gate Studio', 'DataVal',
    shcPerformanceQaDeploy, 446, 'data validation udatavalidationsubsystem ueditorvalidatorbase pre submit changelist gate naming prefix sm_ mi_ power of two mip auto fix mcp',
    'UEditorValidatorBase naming/power-of-two/shader rules, 1-click Auto-Fixer & Pre-Submit Changelist Gate (89th MCP).');
  Reg('pcg_surface_grammar_subdivision', 'PCG Subdivision Grammar Shape-Grammar Facade & Viaduct Studio (PCGGrammar)', 'PCGGram',
    shcArchitecturePcg, 447, 'pcg subdivision grammar upcgsubdivisionsubmodule pcggrammar shape grammar facade viaduct quoin baywindow portal elastic stretch zero seam gap mcp',
    'UE 5.5 PCG Subdivision Grammar ([Corner] [Bay]* [Portal] [Bay]* [Corner]) zero-gap facade & viaduct builder (90th MCP).');
  Reg('sequencer_anim_layer_timewarp', 'Sequencer Time Warp, Additive Anim Layers & 3D Motion Trail Studio', 'TimeWrp',
    shcCinematicsAudioInput, 448, 'sequencer time warp umoviescenetimewarpgetter non destructive additive override animation edit layers 3d motion trail arc bullet time slow mo mcp',
    'UMovieSceneTimeWarpGetter play-rate curve, Additive/Override Anim Layers & 3D Motion Trail arcs (91st MCP).');
  Reg('lumen_card_capture_radiosity_inspector', 'Lumen OBB Mesh Cards & Surface Cache Coverage Studio (FLumenCardBuildData)', 'LumCard',
    shcMaterialsVfxLighting, 449, 'lumen mesh cards flumencardbuilddata maxlumenmeshcards 4096 surface cache atlas orthographic obb projection pink magenta missing card coverage kitbash audit mcp',
    'FLumenCardBuildData 6..12 OBB Mesh Cards, 4096x4096 Surface Cache atlas & pink missing-card coverage audit (92nd MCP).');
  Reg('memory_insights_llm_alloc_tracker', 'Memory Insights A..B Leak Hunter & LLM Tag Budget Studio (FLowLevelMemTracker)', 'MemLLM',
    shcPerformanceQaDeploy, 450, 'memory insights fmemoryinsightsmodule flowlevelmemtracker ellmtag llm tag budget time range a b c unfreed leak hunter callstack diff 170 milestone mcp',
    'Memory Insights A..B unfreed callstack leak diff & 8-tag FLowLevelMemTracker budget profiler (93rd MCP — 170th Studio).');

  { Horizon 19 (Phases 451-460 — Streaming Virtual Texturing, Chaos Caching, Nanite Skeletal Skinning, PSO Precaching, InstancedStruct PropertyBag, Modeling Cage Baker, AnimNext Parallel Schedule, Color Correct Regions, Electra ImgMedia EXR & Asset Audit Pakchunk -> 180 UE Studios & 103 MCP Tools) }
  Reg('virtual_texture_streaming_mip_pool', 'Streaming Virtual Texturing (SVT) & UDIM Tile Pool Studio (UVirtualTexture2D)', 'SVTPool',
    shcMaterialsVfxLighting, 451, 'streaming virtual texture svt uvirtualtexture2d fvirtualtexturesystem udim 1001 1034 gpu feedback buffer 136x136 4px border bc7 bc5 bc4 poolsizescale mip drop mcp',
    'UVirtualTexture2D 4x4 UDIM GPU feedback mips, 136x136 border physical BC7/BC5/BC4 pools & VRAM savings (94th MCP).');
  Reg('chaos_destruction_cache_player', 'Chaos Caching Record & Deterministic Scrub Studio (AChaosCacheManager)', 'ChaosCch',
    shcArchitecturePcg, 452, 'chaos caching achaoscachemanager uchaoscachecollection ecachemode play record fobservedcomponent hermite bone transform track fbreakingeventdata kinematic scrub mcp',
    'AChaosCacheManager Hermite-compressed UGeometryCollection bone tracks, FBreakingEventData & 0.09ms scrub (95th MCP).');
  Reg('nanite_skeletal_mesh_skinning', 'Nanite Skeletal Mesh & Bone-Cluster Skinning Studio (FNaniteSkinningSceneExtension)', 'NanSkel',
    shcCharactersAiGas, 453, 'nanite skeletal mesh fnaniteskinningsceneextension fskeletalmeshnanitesettings bone hierarchy cluster culling unlimited 12 weight skinning rigid 1bone fastpath animbank instancing mcp',
    'UE 5.5 Nanite Skeletal Mesh bone-cluster culling, 12-weight micro-skinning & 64x AnimBank instancing (96th MCP).');
  Reg('pso_precache_shader_bundling', 'Automated PSO Precaching & .upipelinecache Hitch Eliminator Studio (FPSOPrecacheManager)', 'PSOPrec',
    shcPerformanceQaDeploy, 454, 'pso precache fpsoprecachemanager upipelinefilecachemanager upipelinecache r.psoprecache vertexfactory materialshadermap first draw shader compilation stutter hitch proxy fallback mcp',
    'FPSOPrecacheManager async VertexFactory x ShaderMap PSO warmup, proxy fallback & .upipelinecache zero-hitch bundler (97th MCP).');
  Reg('instanced_struct_property_bag', 'CoreUObject FInstancedStruct & FInstancedPropertyBag Studio (UPropertyBag)', 'InstBag',
    shcCharactersAiGas, 455, 'finstancedstruct finstancedpropertybag upropertybag coreuobject structutils 16b aligned inline polymorphic struct buffer guid schema migration coercion zero gc mcp',
    '16B-aligned FInstancedStruct contiguous polymorphic buffer & GUID lossless FInstancedPropertyBag migration (98th MCP).');
  Reg('modeling_cage_attribute_baker', 'Modeling Mode High-to-Low Cage Map Baker Studio (UBakeMeshAttributeMapsTool)', 'CageBake',
    shcArchitecturePcg, 456, 'modeling mode ubakemeshattributemapstool fmeshmapbaker high to low poly cage raycast baker mikktspace normal curvature subsurface thickness bent normal gutter dilation mcp',
    '2.4M-to-4.8K cage raycast Normal, Curvature, SSS Thickness & 64-ray BentNormal baker (99th MCP).');
  Reg('animnext_parallel_pose_schedule', 'AnimNext Worker-Thread FDecorator Pose Schedule Studio (UAnimNextModule)', 'AnimNxt',
    shcCharactersAiGas, 457, 'animnext uanimnextmodule uanimnextworkspace fanimnextschedule fdecorator trait stack flodposestack worker thread taskgraph zero copy parallel animation 100 mcp milestone',
    'UE 5.5 AnimNext 8-worker FDecorator pose DAG offloading 98.6% GameThread cost (100th MCP Tool!).');
  Reg('color_correct_regions_cdl', 'Color Correct Regions 3D ASC-CDL & Kelvin Studio (AColorCorrectRegion)', 'CCReg',
    shcCinematicsAudioInput, 458, 'color correct regions acolorcorrectregion acolorcorrectwindow asc cdl slope offset power shadows midtones highlights color wheels kelvin stencil mask mcp',
    'Priority-sorted 3D AColorCorrectRegion/Window volumes with ASC-CDL Slope/Offset/Power & Kelvin wheels (101st MCP).');
  Reg('electra_imgmedia_exr_streamer', 'Electra & ImgMedia Tiled OpenEXR Mip Streamer Studio (UImgMediaSource)', 'ImgEXR',
    shcCinematicsAudioInput, 459, 'electra media player imgmedia uimgmediasource umediaplatecomponent tiled openexr exr mip camera distance frustum tile culling pts lip sync ring buffer mcp',
    'Camera-distance UImgMediaSource tiled OpenEXR mip/tile culling & Electra PTS A/V sync (102nd MCP).');
  Reg('asset_audit_pakchunk_partitioner', 'Asset Audit & UPrimaryAssetLabel Pakchunk Partitioner Studio (UAssetManager)', 'PakChnk',
    shcPerformanceQaDeploy, 460, 'asset audit uassetmanager uprimaryassetlabel pakchunk0 pakchunk playgo progressive install chunkdownloader cdn delta hard reference leak tsoftobjectptr 180 milestone mcp',
    'UPrimaryAssetLabel pakchunk0..5 PlayGo partitioner, hard-reference leak auditor & ChunkDownloader delta (103rd MCP — 180th Studio).');

  { Horizon 20 (Phases 461-470 — Day Sequence CelestialVault, MetaHuman Animator, Texture Graph, Rewind Debugger, Switchboard Concert, Network Insights PushModel, Pixel Inspector RDG, PCG GPU Compute HLSL, Material Analyzer VGPR & Project Launcher DLC -> 190 UE Studios & 113 MCP Tools) }
  Reg('day_sequence_celestial_vault', 'Day Sequence & CelestialVault Ephemeris Studio (ADaySequenceActor)', 'DaySeq',
    shcWorldEnvironment, 461, 'day sequence adaysequenceactor udaysequencemodifiercomponent celestialvault acelestialvaultdaysequenceactor hip star catalog lunar phase ephemeris spatial volume priority curve mcp',
    'ADaySequenceActor diurnal curves, spatial UDaySequenceModifierComponent volumes & CelestialVault HIP star dome (104th MCP).');
  Reg('metahuman_animator_depth_solve', 'MetaHuman Animator Depth & Audio Speech2Face Studio (UMetaHumanPerformance)', 'MHAAnim',
    shcCharactersAiGas, 462, 'metahuman animator umetahumanperformance umetahumanidentity stereo hmc rgbd depth conformal fit speech2face audio facial tongue solver riglogic dna mcp',
    'Stereo HMC RGB-D conformal landmark solver & UE 5.5 Audio-Driven Speech2Face + tongue tracker (105th MCP).');
  Reg('texture_graph_procedural_baker', 'Texture Graph Procedural Synthesis & ORM Packer Studio (UTextureGraph)', 'TexGrph',
    shcMaterialsVfxLighting, 463, 'texture graph utexturegraph procedural texture synthesis worley cellular sobel normal curvature mask bc7 bc5 orm channel packer toroidal seamless mcp',
    'UTextureGraph 6-stage GPU procedural noise, Sobel normal & BC7 ORM channel packer (106th MCP).');
  Reg('rewind_debugger_anim_trace', 'Rewind Debugger Multi-Track Animation & PoseSearch Studio (SRewindDebugger)', 'RewindD',
    shcCharactersAiGas, 464, 'rewind debugger srewinddebugger irewinddebugger traceservices animinstance montage inertialization posesearch cost foot placement notify scrub pop anomaly mcp',
    'Frame-accurate SRewindDebugger AnimInstance, Inertialization & PoseSearch trace scrubber (107th MCP).');
  Reg('switchboard_multiuser_concert', 'Switchboard & Multi-User ConcertSync Cluster Studio (SwitchboardListener)', 'SwBoard',
    shcCinematicsAudioInput, 465, 'switchboard switchboardlistener multi user editing concertsyncserver ptp ieee 1588 quadro sync genlock transaction ledger persist session slate take mcp',
    'SwitchboardListener 5-node IEEE 1588 PTP house-sync lock & ConcertSync transaction ledger (108th MCP).');
  Reg('network_insights_pushmodel_trace', 'Network Insights & PushModel Bitstream Studio (FNetworkingInsightsModule)', 'NetInsg',
    shcPerformanceQaDeploy, 466, 'network insights fnetworkinginsightsmodule unettrace packet content view bit bunch pushmodel mark_property_dirty fastarrayserializer rpc mtu split mcp',
    'UNetTrace bit-level packet bunch analyzer & PushModel dirty-property server CPU profiler (109th MCP).');
  Reg('pixel_inspector_gbuffer_rdg', 'Pixel Inspector & Render Resource Viewer RDG Studio (FPixelInspectorModule)', 'PixInsp',
    shcMaterialsVfxLighting, 467, 'pixel inspector fpixelinspectormodule spixelinspector render resource viewer srenderresourceviewer gbuffera gbufferb gbufferc shadingmodelid preexposure frdgbuilder transientrdgheap aliasing mcp',
    'GBufferA..E per-pixel ShadingModelID decoder & FRDGBuilder TransientRDGHeap memory aliasing studio (110th MCP).');
  Reg('pcg_gpu_compute_hlsl_spawner', 'PCG GPU Compute & Custom HLSL Spawner Studio (UPCGCustomHLSLSettings)', 'PCGGPU',
    shcWorldEnvironment, 468, 'pcg gpu compute upcgcustomhlslsettings bexecuteongpu hlsl compute kernel indirect ism drawindexedindirect zero cpu pcie readback spatial hash self prune mcp',
    'UPCGCustomHLSLSettings bExecuteOnGPU 5-stage HLSL compute spawner with 0.0 MB PCIe readback (111th MCP).');
  Reg('material_analyzer_vgpr_occupancy', 'Material Analyzer & Shader VGPR Wave Occupancy Studio (SMaterialAnalyzer)', 'MatAnlz',
    shcMaterialsVfxLighting, 469, 'material analyzer smaterialanalyzer shader statistics sshaderstatistics static switch permutation consolidation min16float vgpr sgpr simd wave occupancy rdna3 ada mcp',
    'SMaterialAnalyzer StaticSwitch permutation consolidation & VGPR SIMD wave occupancy optimizer (112th MCP).');
  Reg('project_launcher_dlc_cook_matrix', 'Project Launcher & DLC Release Matrix Studio (SProjectLauncher)', 'PrjLnch',
    shcPerformanceQaDeploy, 470, 'project launcher sprojectlauncher unrealfrontend custom launch profile release version assetregistry patch delta dlc plugin cook stage deploy device manager 190 milestone mcp',
    'SProjectLauncher Release Version AssetRegistry subtraction, 94.4% smaller patch .utoc & 4-platform deploy (113th MCP — 190th Studio).');

  { Horizon 21 (Phases 471-480 — Animation Warping, Skeletal Merge & AnimSharing, Substrate Glints & Specular LUT, Sparse Volume Textures VDB, Chaos Flesh Muscles, AudioMotorSim, Networked Physics Rewind, Camera Calibration ULensFile, RigVM Bytecode Optimizer & CSV Profiler PerfReport -> HISTORIC 200 UE Studios & 123 MCP Tools!) }
  Reg('animation_warping_stride_slope', 'Animation Warping Orientation, Stride & Slope Studio (AnimationWarping)', 'AnimWrp',
    shcCharactersAiGas, 471, 'animation warping fanimnode_orientationwarping fanimnode_stridewarping fanimnode_slopewarping fanimnode_footplacement spine counter twist stride scale ramp pelvis drop zero foot slide mcp',
    'Procedural OrientationWarping, StrideWarping, SlopeWarping & FootPlacement zero-skate locomotion (114th MCP).');
  Reg('skeletal_mesh_merge_anim_sharing', 'Skeletal Merging & Animation Sharing Crowd Studio (UAnimationSharingManager)', 'SkelShr',
    shcCharactersAiGas, 472, 'skeletal merging fskeletalmeshmerge uskeletalmerginglibrary animation sharing uanimationsharingmanager master pose crowd buckets modular uv repack mcp',
    'FSkeletalMeshMerge 8->1 modular UV repack & 12-master UAnimationSharingManager 240-crowd consolidator (115th MCP).');
  Reg('substrate_glint_specular_lut', 'Substrate Stochastic Glints & USpecularProfile LUT Studio (r.Substrate.Glints)', 'SubGlnt',
    shcMaterialsVfxLighting, 473, 'substrate glints stochastic microfacet beckmann ndf uspecularprofile 2d fresnel lut nov nol automotive metallic flake iridescent carapace mcp',
    'Substrate stochastic Beckmann microfacet Glints (18.6x sparkle, -41.2 dB anti-firefly) & 2D USpecularProfile LUT (116th MCP).');
  Reg('sparse_volume_texture_vdb_streamer', 'Sparse Volume Textures OpenVDB Page-Table Streamer Studio (UAnimatedSparseVolumeTexture)', 'SVTVDB',
    shcMaterialsVfxLighting, 474, 'sparse volume textures uanimatedsparsevolumetexture fstreamingmanagersvt openvdb vdb 16x16x16 brick pool page table empty space skip mip streamer mcp',
    'UAnimatedSparseVolumeTexture & FStreamingManagerSVT 16^3 brick OpenVDB mip streamer with 91.6% empty-air VRAM savings (117th MCP).');
  Reg('chaos_flesh_muscle_fiber_dmm', 'Chaos Flesh Muscle-Fiber Contraction & Bulge Studio (UFleshAsset)', 'FleshM',
    shcCharactersAiGas, 475, 'chaos flesh ufleshasset ufleshcomponent tetrahedral fem xpbd hill muscle fiber contraction volume preserving radial bulge fascia skinning mcp',
    'UFleshAsset 27.4K-tet Hill muscle-fiber contraction, 1/sqrt(Lambda) radial bulge & 0.08% det(F)=1 volume preservation (118th MCP).');
  Reg('audio_motor_sim_granular_rpm', 'AudioMotorSim & MetaSound 6-Speed RPM Synth Studio (UAudioMotorModelComponent)', 'MotorSm',
    shcCinematicsAudioInput, 476, 'audiomotorsim uaudiomotormodelcomponent fmotorsimentry metasound granular rpm crossfade 6 speed gearbox rev match downshift blip turbo wastegate exhaust crackle mcp',
    'UAudioMotorModelComponent 6-speed RPM curve, +68% heel-toe rev-match blip & 8-band MetaSound granular synth (119th MCP).');
  Reg('chaos_async_networked_physics', 'Chaos Networked Physics & 120Hz Async Rewind Studio (UNetworkPhysicsComponent)', 'NetPhys',
    shcPerformanceQaDeploy, 477, 'chaos networked physics async physics tick 120hz uasyncphysicsinputcomponent unetworkphysicscomponent inputhistory statehistory rewind resimulation island rollback deterministic netcode 120 mcp',
    '120Hz fixed Async Physics Tick, 64-frame InputHistory/StateHistory rollback & 14-body island-scoped resimulation (120th MCP Milestone).');
  Reg('camera_calibration_ulensfile_fiz', 'Camera Calibration & ULensFile FIZ / Nodal Offset Studio (ULensFile)', 'LensFIZ',
    shcCinematicsAudioInput, 478, 'camera calibration ulensfile brown conrady k1 k2 k3 p1 p2 checkerboard intrinsics fiz focus iris zoom encoder lut stmap nodal point offset cinecamera mcp',
    'ULensFile Brown-Conrady 0.21 px checkerboard calibration, 2D (Focus x Zoom) FIZ LUT & FNodalPointOffset zero-parallax studio (121st MCP).');
  Reg('rigvm_bytecode_ast_optimizer', 'RigVM Bytecode & AST Lazy-Branch Optimizer Studio (URigVMCompiler)', 'RigVM',
    shcCharactersAiGas, 479, 'rigvm urigvmcompiler frigvmbytecode urigvmast constant folding jumptobranchop lazy pin evaluation register coalescing executeop copyop 500 tests mcp',
    'URigVMCompiler AST constant-folding, JumpToBranchOp lazy pins & zero-copy register coalescing (69.3% opcode cut — 122nd MCP).');
  Reg('csv_profiler_perfreport_gate', 'CSV Profiler & PerfReportTool Regression Gate Studio (FCsvProfiler)', 'CsvPerf',
    shcPerformanceQaDeploy, 480, 'csv profiler fcsvprofiler csvprofile perfreporttool frame time p50 p95 p99 percentile missed vsync hitch regression gate ci 200 studios milestone 123 mcp',
    'FCsvProfiler 3,600-frame P50/P95/P99 & Missed-VSync PerfReportTool regression gate (123rd MCP — HISTORIC 200th UE Studio!).');

  { Horizon 22 (Phases 481-490 — Temporal Super Resolution TSR, FastGeo World Partition Streaming, Lumen Hardware RT Hit Lighting, GAS Client Prediction Key, Control Rig Physics, CommonLoadingScreen, MassReplication Bubbles, DynamicMesh BVH Sculpt, Chaos Vehicle Aerodynamics & Automation Driver Slate UI -> 210 UE Studios & 133 MCP Tools!) }
  Reg('temporal_super_resolution_tsr', 'Temporal Super Resolution (TSR 1080p -> 4K) Upscaler Studio (r.TSR)', 'TSR4K',
    shcMaterialsVfxLighting, 481, 'temporal super resolution tsr itemporalupscaler r.tsr 200 history resurrection disocclusion anti ghosting halton subpixel jitter 1080p 4k upscaler mcp',
    'ITemporalUpscaler 200% 4K history resurrection, 41.8 dB PSNR & 0.14 px anti-ghosting 1080p->4K upscaler (124th MCP).');
  Reg('fastgeo_streaming_world_partition', 'FastGeo Actorless World Partition Streaming Studio (FFastGeoContainer)', 'FastGeo',
    shcWorldEnvironment, 482, 'fastgeo fastgeostreaming ffastgeocontainer ufastgeoworldsubsystem world partition static geometry actorless componentless postload registercomponent zero hitch cell stream mcp',
    'FFastGeoContainer actorless World Partition RHI streaming cutting GameThread cell hitches by 98.7% (0.19 ms — 125th MCP).');
  Reg('lumen_hardware_rt_hit_lighting', 'Lumen Hardware Ray Tracing Hit Lighting Studio (r.Lumen.HardwareRayTracing)', 'LumHWRT',
    shcMaterialsVfxLighting, 483, 'lumen hardware ray tracing hwrt r.lumen.hardwareraytracing hit lighting surface cache fallback inline rayquery bvh tlas blas mirror reflection gi mcp',
    'FLumenHardwareRayTracing TLAS/BLAS Hit Lighting reflections + Surface Cache GI (-43.2 dB mirror RMSE — 126th MCP).');
  Reg('gameplay_ability_prediction_key', 'GAS FPredictionKey Speculative Activation & Rollback Studio (UAbilitySystemComponent)', 'GASPred',
    shcCharactersAiGas, 484, 'gameplay ability system fpredictionkey fscopedpredictionwindow uabilitysystemcomponent speculative client activation montage cue rollback attribute reconciliation rtt mcp',
    'FScopedPredictionWindow 0.0 ms client activation @ 110 ms RTT & atomic server-reject montage/mana rollback (127th MCP).');
  Reg('control_rig_physics_rigidbody_anim', 'Control Rig Physics In-Rig World-Space RBAN Studio (URigPhysicsSolverComponent)', 'RigPhys',
    shcCharactersAiGas, 485, 'control rig physics urigphysicssolvercomponent frigunit_hierarchyaddphysicsbody frigunit_stepworldsimulation rban world space kinematic simulated chain cape scabbard lantern collision mcp',
    'URigPhysicsSolverComponent 28-body world-space cloak/scabbard RBAN chains with 0.0 mm capsule penetration (128th MCP).');
  Reg('common_loading_screen_shader_pipelining', 'CommonLoadingScreen & Slate Movie-Thread Holdout Studio (ULoadingScreenManager)', 'LoadScr',
    shcCinematicsAudioInput, 486, 'commonloadingscreen uloadingscreenmanager iloadingprocessinterface igamemovieplayer slate movie thread async level transition holdout pso warmup camera popin guard mcp',
    'ULoadingScreenManager 5-subsystem readiness gate & 60Hz IGameMoviePlayer holdout preventing mip/PSO pop-in (129th MCP).');
  Reg('mass_replication_iris_bubble', 'MassReplication Quantized Client Bubble Studio (AMassClientBubbleInfoBase)', 'MassNet',
    shcPerformanceQaDeploy, 487, 'massreplication amassclientbubbleinfobase fmassfastarrayitem umassreplicationprocessor networked crowd quantized bubble lod frequency grid bandwidth 130 mcp',
    'AMassClientBubbleInfoBase 7B quantized 4-ring LOD replicating 1,200 entities in 18.4 KB/s (130th MCP Milestone).');
  Reg('dynamic_mesh_bvh_boolean_sculpt', 'GeometryCore FDynamicMesh3 & AABBTree Boolean Sculpt Studio (UDynamicMeshComponent)', 'DynMesh',
    shcArchitecturePcg, 488, 'geometrycore fdynamicmesh3 udynamicmeshcomponent fdynamicmeshaabbtree3 bvh fast winding number runtime boolean crater sculpt local remesh octree mcp',
    'FDynamicMesh3 incremental AABBTree refit & FastWinding watertight 0.62 ms runtime boolean crater sculpt (131st MCP).');
  Reg('chaos_vehicles_aerodynamics_downforce', 'Chaos Vehicles Aerofoil Downforce, DRS & Tire Thermal Studio (FVehicleAerofoilConfig)', 'VehAero',
    shcCharactersAiGas, 489, 'chaosvehicles fvehicleaerofoilconfig uchaosvehiclemovementcomponent downforce splitter diffuser rear wing drs drag reduction slipstream draft wake tire core carcass surface thermal grip mcp',
    'FVehicleAerofoilConfig 9,420 N splitter/diffuser downforce, DRS -28% drag & 94 C 3-layer tire grip window (132nd MCP).');
  Reg('unreal_automation_driver_slate_uitest', 'Automation Driver Slate UI Locator & WCAG Crawler Studio (IAutomationDriver)', 'AutoDrv',
    shcPerformanceQaDeploy, 490, 'automationdriver iautomationdriver fautomationdrivermodule by::id by::path by::cursor slate headless ui locator chord sequence focus trap wcag contrast accessibility crawler 210 studios 133 mcp',
    'IAutomationDriver By::Id headless Slate locator, gamepad focus-trap detector & WCAG 2.1 AA 7.8:1 gate (210 UE Studios Milestone — 133rd MCP).');
  Reg('movie_render_graph_layers_cryptomatte', 'Movie Render Graph Layers & Cryptomatte EXR Studio (UMovieGraphConfig)', 'MovGrph',
    shcCinematicsAudioInput, 491, 'movie render graph mrg umoviegraphconfig umoviegraphcollectionnode bholdout indirect gi matte cryptomatte murmur3 rank6 dwaa multipart exr aov nuke comp mcp',
    'UMovieGraphConfig 5-layer collections, bHoldout GI alpha mattes & rank-6 Cryptomatte EXR (-48.4 dB halo — 134th MCP).');
  Reg('live_link_hub_timecode_router', 'Live Link Hub Timecode Subject Router Studio (FLiveLinkHubModule)', 'LLHub',
    shcCinematicsAudioInput, 492, 'livelinkhub flivelinkhubmodule ulivelinkvirtualsubject smpte fqualifiedframetime genlock timecode buffer optitrack hmc freed fiz unicast udp fanout mcp',
    'FLiveLinkHubModule 120/60Hz SMPTE timecode ring-buffer & VirtualSubject router (0.12 ms skew -> 4 UE clients — 135th MCP).');
  Reg('motion_trajectory_character_predictor', 'Character Trajectory Past/Future Predictor Studio (UCharacterTrajectoryComponent)', 'MotTraj',
    shcCharactersAiGas, 493, 'motiontrajectory ucharactertrajectorycomponent fposesearchquerytrajectory past history future spring damper velocity yaw facing arc plant pivot predictor mcp',
    'UCharacterTrajectoryComponent -1.0s..+1.2s critically-damped spring-damper velocity/facing predictor (1.4 cm apex error — 136th MCP).');
  Reg('metasound_builder_dynamic_patch', 'MetaSound Builder Dynamic Graph & Page Preset Studio (UMetaSoundBuilderSubsystem)', 'MSBuild',
    shcCinematicsAudioInput, 494, 'metasoundbuilder umetasoundbuildersubsystem umetasoundsourcebuilder fdynamicoperatortransactor dynamic audio topology hotpatch page preset mobile audition zero click mcp',
    'UMetaSoundBuilderSubsystem lock-free 42 us live audio graph mutation & Mobile Target Page scaling (-96 dBFS click-free — 137th MCP).');
  Reg('landscape_patch_nondestructive_stack', 'Landscape Patch Non-Destructive Blueprint Stack Studio (ULandscapePatchManager)', 'LndPtch',
    shcWorldEnvironment, 495, 'landscapepatch ulandscapepatchmanager ulandscapetexturepatch ulandscapecircleheightpatch nondestructive actor attached heightmap weightmap falloff blend priority stack mcp',
    'ULandscapePatchManager actor-attached height/weightmap superposition stack (0.38 ms GPU, 0.0 cm foundation gap — 138th MCP).');
  Reg('niagara_vectorvm_simd_optimizer', 'Niagara VectorVM 4-Wide SIMD Optimizer Studio (FVectorVMOptimizeContext)', 'VecVM',
    shcMaterialsVfxLighting, 496, 'vectorvm fvectorvmoptimizecontext niagara cpu emitter bytecode 4wide sse avx neon simd fma fuse temp register liveness coalescing mcp',
    'FVectorVMOptimizeContext 4-wide SSE/AVX/NEON FMA fusion & L1 register coloring (32,768 pts in 0.28 ms, 18 regs — 139th MCP).');
  Reg('enhanced_input_combo_keybind_auditor', 'Enhanced Input Combo & Keybind Conflict Auditor Studio (UInputTriggerCombo)', 'InpComb',
    shcCinematicsAudioInput, 497, 'enhancedinput uinputtriggercombo uinputtriggerchordaction uplayermappablekeysettings uenhancedinputusersettings combo step cancel window keybind conflict auditor 140 mcp',
    'UInputTriggerCombo 5-step chord/cancel windows & UEnhancedInputUserSettings 48-slot collision gate (140th MCP Milestone).');
  Reg('slate_postbuffer_ui_blur_mask', 'Slate PostBuffer Backbuffer Blur & UI Mask Studio (USlateFXSubsystem)', 'SltBlur',
    shcCinematicsAudioInput, 498, 'slatepostbuffer uslatefxsubsystem uslatepostbufferblur fslatepostprocessor dual kawase downsample frosted glass hud backbuffer hdr lut stencil ui mask mcp',
    'USlateFXSubsystem ESlatePostRT_0..4 Dual-Kawase frosted-glass HUD & stencil mask (0.24 ms, 6.2 MB RDG — 141st MCP).');
  Reg('taskgraph_lowlevel_scheduler_insights', 'TaskGraph & LowLevelTasks Critical-Path Profiler Studio (FScheduler)', 'TskGrph',
    shcPerformanceQaDeploy, 499, 'taskgraph lowleveltasks fscheduler uetasks ftaskevent critical path dag work stealing local deque busy wait oversubscription insights profiler mcp',
    'LowLevelTasks::FScheduler LIFO/FIFO work-stealing & BusyWait inline task retraction (2.14 ms critical path, 94.6% util — 142nd MCP).');
  Reg('iostore_ondemand_http_chunk_streamer', 'IoStore On-Demand HTTP Chunk Streamer Studio (UIoStoreOnDemandSubsystem)', 'IoHttp',
    shcPerformanceQaDeploy, 500, 'iostoreondemand uiostoreondemandsubsystem fiostoreondemandchunkloader utoc ucas cdn http range byte request oodle kraken host disk lru cache 500 phases 220 studios 143 mcp',
    'UIoStoreOnDemandSubsystem HTTP/2 .iochunktoc range streamer & NVMe LRU cutting initial install by 82.6% (Historic Phase 500 — 220 Studios / 143rd MCP).');
end;

class function TStudioHubManager.StudioCount: Integer;
begin
  Result := Length(AllStudios);
end;

class function TStudioHubManager.FindStudioById(const AStudioId: String;
  out OutEntry: TStudioCatalogEntry): Boolean;
var
  Catalog: TStudioCatalogEntryArray;
  I: Integer;
begin
  Catalog := AllStudios;
  for I := 0 to High(Catalog) do
    if SameText(Catalog[I].StudioId, AStudioId) then
    begin
      OutEntry := Catalog[I];
      Exit(True);
    end;
  Result := False;
end;

class procedure TStudioHubManager.FilterStudios(const ACategoryFilter: Integer;
  const ASearchQuery: String;
  out OutEntries: TStudioCatalogEntryArray);
var
  Catalog: TStudioCatalogEntryArray;
  Tokens: TStringList;
  Haystack, Tok: String;
  I, TIdx, OutCount: Integer;
  MatchesAll: Boolean;
begin
  Catalog := AllStudios;
  OutEntries := nil;
  OutCount := 0;

  Tokens := TStringList.Create;
  try
    ExtractStrings([' ', #9], [], PChar(LowerCase(Trim(ASearchQuery))), Tokens);

    for I := 0 to High(Catalog) do
    begin
      if (ACategoryFilter >= 0) and (Ord(Catalog[I].Category) <> ACategoryFilter) then
        Continue;

      MatchesAll := True;
      if Tokens.Count > 0 then
      begin
        Haystack := LowerCase(
          Catalog[I].StudioId + ' ' +
          Catalog[I].Title + ' ' +
          Catalog[I].ShortBadge + ' ' +
          Catalog[I].Keywords + ' ' +
          Catalog[I].Summary + ' ' +
          CategoryDisplayName(Catalog[I].Category) + ' ' +
          'phase ' + IntToStr(Catalog[I].PhaseNumber) + ' ' +
          IntToStr(Catalog[I].PhaseNumber));

        for TIdx := 0 to Tokens.Count - 1 do
        begin
          Tok := Trim(Tokens[TIdx]);
          if (Tok <> '') and (Pos(Tok, Haystack) = 0) then
          begin
            MatchesAll := False;
            Break;
          end;
        end;
      end;

      if MatchesAll then
      begin
        SetLength(OutEntries, OutCount + 1);
        OutEntries[OutCount] := Catalog[I];
        Inc(OutCount);
      end;
    end;
  finally
    FreeAndNil(Tokens);
  end;
end;

class function TStudioHubManager.AuditEntireDesign(
  const RootComp, DesignOwner: TComponent): TStudioWorldHealthReport;
var
  Visited: Classes.TList;
  VCamCount, VCamBrainCount: Integer;
  WeatherRigCount, ClothWeatherSyncCount: Integer;
  WaterVolCount, BuoyancyCount: Integer;
  SmartObjCount, UtilAgentCount: Integer;
  NetMgrCount, ReplicatedCount, UnboundEqsCount: Integer;
  OpenBugPinCount: Integer;
  InputConflicts: TStringList;

  procedure BumpSub(const ACat: TStudioHubCategory);
  begin
    Inc(Result.CategorySubsystemCounts[ACat]);
    Inc(Result.TotalModernSubsystems);
  end;

  procedure InspectSingle(const C: TComponent);
  begin
    if (C = nil) or (Visited.IndexOf(C) >= 0) then
      Exit;
    Visited.Add(C);

    if (C is TCastleTransform) and (not (C is TCastleAbstractRootTransform)) and
       (not (csTransient in C.ComponentStyle)) then
      Inc(Result.TotalTransforms);
    if (C is TCastleUserInterface) and (not (csTransient in C.ComponentStyle)) then
      Inc(Result.TotalUserInterfaces);

    { World & Environment }
    if C is TCastleStreamingZone then BumpSub(shcWorldEnvironment);
    if C is TCastleTimeOfDayWeather then
    begin
      Inc(WeatherRigCount);
      BumpSub(shcWorldEnvironment);
    end;
    if (C is TCastleFoliageBiomeVolume) or (C is TCastleLodProxyBehavior) then
      BumpSub(shcWorldEnvironment);
    if C is TCastleWaterVolume then
    begin
      Inc(WaterVolCount);
      BumpSub(shcWorldEnvironment);
    end;
    if C is TCastleBuoyancyBehavior then
    begin
      Inc(BuoyancyCount);
      BumpSub(shcWorldEnvironment);
    end;
    if (C is TCastleVolumetricAtmosphere) or (C is TCastleReflectionProbe) or
       (C is TCastleAutoTilemap) or (C is TCastleFlipbook2D) or
       (C is TCastleVoxelVolume) or (C is TCastleShallowFluidSurface) or
       (C is TCastleHlodClusterManager) then
      BumpSub(shcWorldEnvironment);

    { Materials, Shaders, VFX & PostFX }
    if (C is TCastleMaterialGraph) or (C is TCastleMaterialGraphBehavior) then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleStylizedShaderBehavior then BumpSub(shcMaterialsVfxLighting);
    if C is TCastleParticleEmitter then BumpSub(shcMaterialsVfxLighting);
    if (C is TCastlePostProcessVolume) or (C is TCastlePostProcessStack) then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleDecalProjector then BumpSub(shcMaterialsVfxLighting);
    if C is TCastleVariantSetManager then BumpSub(shcMaterialsVfxLighting);
    if (C is TCastleRibbonTrail) or (C is TCastleLightningBeam) then BumpSub(shcMaterialsVfxLighting);
    if C is TCastlePcgSettlement then BumpSub(shcArchitecturePcg);
    if (C is TCastlePoseSearchDatabase) or (C is TCastleMotionMatchingBehavior) or
       (C is TCastleMassEntityManager) or (C is TCastlePhysicalHitRagdollBehavior) then
      BumpSub(shcCharactersAiGas);
    if (C is TCastleCommonUiRouter) or (C is TCastleMvvmBinder) or
       (C is TCastleSpringArm) or (C is TCastleSoundscapeDirector) then
      BumpSub(shcCinematicsAudioInput);
    if (C is TCastleTerrainErosionBaker) or (C is TCastleDataLayerManager) or
       (C is TCastleDataLayerTagBehavior) then
      BumpSub(shcWorldEnvironment);
    if (C is TCastleMegaLightsManager) or (C is TCastleLightFunctionBehavior) then
      BumpSub(shcMaterialsVfxLighting);
    if (C is TCastleStateTreeBehavior) or (C is TCastleControlRigBehavior) or
       (C is TCastleGameplayCueDirector) or (C is TCastleJiggleBoneBehavior) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleRuntimeVirtualTexture then
      BumpSub(shcWorldEnvironment);
    if (C is TCastleGroomComponent) or (C is TCastleMeshletClusterer) then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleTetSoftBody then
      BumpSub(shcArchitecturePcg);
    if C is TCastleCameraRigRail then
      BumpSub(shcCinematicsAudioInput);
    if (C is TCastleChooserTable) or (C is TCastleTraversalBehavior) or
       (C is TCastleMoverBehavior) or (C is TCastleMassTrafficManager) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleSurfaceGiGrid then
      BumpSub(shcMaterialsVfxLighting);
    if (C is TCastleContextualAnimScene) or (C is TCastleTargetingBehavior) or
       (C is TCastleMutableCharacter) then
      BumpSub(shcCharactersAiGas);
    if (C is TCastleRiverSpline) or (C is TCastleWindFieldDirector) then
      BumpSub(shcWorldEnvironment);
    if C is TCastleCameraOccluderFader then
      BumpSub(shcCinematicsAudioInput);
    if (C is TCastleGameplayDebugger) or (C is TCastleAssetPreloadQueue) then
      BumpSub(shcPerformanceQaDeploy);
    if C is TCastleBlueprint then
      BumpSub(shcCharactersAiGas);
    if C is TCastlePcgGraph then
      BumpSub(shcWorldEnvironment);
    if C is TCastleAnimBlueprint then
      BumpSub(shcCharactersAiGas);
    if C is TCastleBehaviorTree then
      BumpSub(shcCharactersAiGas);
    if C is TCastleNiagaraSystem then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleWidgetAnimator then
      BumpSub(shcCinematicsAudioInput);
    if C is TCastleIkRetargeter then
      BumpSub(shcCharactersAiGas);
    if C is TCastlePhysicsAsset then
      BumpSub(shcCharactersAiGas);
    if C is TCastleUvEditorMesh then
      BumpSub(shcArchitecturePcg);
    if C is TCastleLevelInstance then
      BumpSub(shcWorldEnvironment);
    if (C is TCastleMaterialInstance) or (C is TCastleMaterialParameterCollection) then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleMeshEditorAsset then
      BumpSub(shcArchitecturePcg);
    if C is TCastleRecastNavMesh then
      BumpSub(shcCharactersAiGas);
    if C is TCastleLandscapeLayerTerrain then
      BumpSub(shcWorldEnvironment);
    if C is TCastleBlueprintScsActor then
      BumpSub(shcCharactersAiGas);
    if C is TCastleVertexPaintMesh then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleTakeRecorder then
      BumpSub(shcCinematicsAudioInput);
    if C is TCastleInterchangePipeline then
      BumpSub(shcArchitecturePcg);
    if C is TCastleLightmassBaker then
      BumpSub(shcMaterialsVfxLighting);
    if C is TCastleRemoteControlPreset then
      BumpSub(shcCinematicsAudioInput);

    { Architecture, CSG, Splines & Soft-Body }
    if C is TCastleCsgModeler then BumpSub(shcArchitecturePcg);
    if (C is TCastleModularPieceBehavior) or (C is TCastleSnapSocket) then
      BumpSub(shcArchitecturePcg);
    if (C is TCastleSplinePath) or (C is TCastleSplineFollowerBehavior) then
      BumpSub(shcArchitecturePcg);
    if C is TCastlePrefabOverride then
      BumpSub(shcArchitecturePcg);
    if C is TCastleDestructibleBehavior then BumpSub(shcArchitecturePcg);
    if C is TCastleClothSurface then
    begin
      BumpSub(shcArchitecturePcg);
      if TCastleClothSurface(C).SyncWithWeather and
         (TCastleClothSurface(C).WeatherController = nil) then
        Inc(ClothWeatherSyncCount);
    end;
    if C is TCastleVerletRope then BumpSub(shcArchitecturePcg);
    if (C is TCastleGeometryScriptMesh) or (C is TCastleLSystemBotanical) then
      BumpSub(shcArchitecturePcg);

    { Characters, IK, AI, GAS & Narrative }
    if C is TCastleAbilitySystemBehavior then BumpSub(shcCharactersAiGas);
    if (C is TCastleWheeledVehicle) or (C is TCastleBlendSpace2DBehavior) or
       (C is TCastleAnimMontageBehavior) or (C is TCastleInventoryBehavior) or
       (C is TCastleLootTable) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleEqsQueryBehavior then
    begin
      BumpSub(shcCharactersAiGas);
      if (TCastleEqsQueryBehavior(C).ThreatTransform = nil) and
         (TCastleEqsQueryBehavior(C).Preset in [epTakeCoverFromThreat, epSniperLineOfSightVantage, epFlankRearSurround]) then
        Inc(UnboundEqsCount);
    end;
    if C is TCastleSmartObject then
    begin
      Inc(SmartObjCount);
      BumpSub(shcCharactersAiGas);
    end;
    if C is TCastleUtilityAiBehavior then
    begin
      Inc(UtilAgentCount);
      BumpSub(shcCharactersAiGas);
    end;
    if (C is TCastleNavGrid) or (C is TCastleWaypointNode) or (C is TCastlePatrolAgentBehavior) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleStateGraphBehavior then BumpSub(shcCharactersAiGas);
    if (C is TCastleTwoBoneIkBehavior) or (C is TCastleLookAtConstraintBehavior) then
      BumpSub(shcCharactersAiGas);
    if (C is TCastleDialogueTree) or (C is TCastleQuestTracker) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleDataTable then BumpSub(shcCharactersAiGas);

    { Cinematics, Virtual Cameras, Audio & Input }
    if C is TCastleSequencePlayer then BumpSub(shcCinematicsAudioInput);
    if C is TCastleVirtualCamera then
    begin
      Inc(VCamCount);
      BumpSub(shcCinematicsAudioInput);
    end;
    if C is TCastleVirtualCameraBrain then
    begin
      Inc(VCamBrainCount);
      BumpSub(shcCinematicsAudioInput);
    end;
    if (C is TCastleAudioBusMixer) or (C is TCastleAudioZone) or
       (C is TCastleMetaSoundSynth) or (C is TCastleFootstepSurfaceBehavior) or
       (C is TCastleMusicStemDirector) then
      BumpSub(shcCinematicsAudioInput);
    if C is TCastleInputMapManager then
    begin
      BumpSub(shcCinematicsAudioInput);
      TCastleInputMapManager(C).DetectBindingConflicts(InputConflicts);
    end;

    { Performance, Save/Replay, L10n & QA }
    if C is TCastleScalabilityManager then BumpSub(shcPerformanceQaDeploy);
    if C is TCastleNetReplicationManager then
    begin
      Inc(NetMgrCount);
      BumpSub(shcPerformanceQaDeploy);
    end;
    if C is TCastleReplicatedBehavior then
    begin
      Inc(ReplicatedCount);
      BumpSub(shcPerformanceQaDeploy);
    end;
    if (C is TCastleSaveSlotManager) or (C is TCastleReplayRecorder) then
      BumpSub(shcPerformanceQaDeploy);
    if C is TCastleLocalizationManager then BumpSub(shcPerformanceQaDeploy);
    if C is TCastleDesignAnnotation then
    begin
      BumpSub(shcPerformanceQaDeploy);
      if (TCastleDesignAnnotation(C).Category = dacBug) and
         (TCastleDesignAnnotation(C).Status <> dasResolved) then
        Inc(OpenBugPinCount);
    end;
    if C is TCastleDesignAnnotationUi then
    begin
      BumpSub(shcPerformanceQaDeploy);
      if (TCastleDesignAnnotationUi(C).Category = dacBug) and
         (TCastleDesignAnnotationUi(C).Status <> dasResolved) then
        Inc(OpenBugPinCount);
    end;

    { Horizon 11 UE 5.x Subsystems }
    if (C is TCastleSubstrateMaterial) or (C is TCastleFireSpreadGrid) or
       (C is TCastleOctahedralImpostor) or (C is TCastleCloudShadowProjector) then
      BumpSub(shcMaterialsVfxLighting);
    if (C is TCastleGameplayMessenger) or (C is TCastlePoseSnapshotTrail) or
       (C is TCastleBallisticLauncher) then
      BumpSub(shcCharactersAiGas);
    if C is TCastleGravityField then
      BumpSub(shcWorldEnvironment);
    if C is TCastleAcousticProbe then
      BumpSub(shcCinematicsAudioInput);
  end;

  procedure Traverse(const C: TComponent);
  var
    I: Integer;
    CC: TCastleComponent;
    UI: TCastleUserInterface;
    T: TCastleTransform;
  begin
    if C = nil then
      Exit;
    InspectSingle(C);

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
      if not (csTransient in T.ComponentStyle) then
      begin
        for I := 0 to T.BehaviorsCount - 1 do
          Traverse(T.Behaviors[I]);
        for I := 0 to T.Count - 1 do
          Traverse(T[I]);
      end;
    end;
  end;

var
  I, TotalPenalty: Integer;
begin
  Result := TStudioWorldHealthReport.Create;
  Visited := Classes.TList.Create;
  InputConflicts := TStringList.Create;
  try
    VCamCount := 0;
    VCamBrainCount := 0;
    WeatherRigCount := 0;
    ClothWeatherSyncCount := 0;
    WaterVolCount := 0;
    BuoyancyCount := 0;
    SmartObjCount := 0;
    UtilAgentCount := 0;
    NetMgrCount := 0;
    ReplicatedCount := 0;
    UnboundEqsCount := 0;
    OpenBugPinCount := 0;

    Traverse(RootComp);
    if DesignOwner <> nil then
      for I := 0 to DesignOwner.ComponentCount - 1 do
        Traverse(DesignOwner.Components[I]);

    { Cross-Studio Integration Checks }
    if (VCamCount > 0) and (VCamBrainCount = 0) then
      Result.AddIssue(15, 'virtual_camera',
        Format('%d TCastleVirtualCamera rig(s) exist without a TCastleVirtualCameraBrain director on the viewport camera.',
          [VCamCount]));

    if (ClothWeatherSyncCount > 0) and (WeatherRigCount = 0) then
      Result.AddIssue(15, 'time_of_day',
        Format('%d TCastleClothSurface component(s) have SyncWithWeather=True without any TCastleTimeOfDayWeather controller.',
          [ClothWeatherSyncCount]));

    if (BuoyancyCount > 0) and (WaterVolCount = 0) then
      Result.AddIssue(15, 'water_studio',
        Format('%d TCastleBuoyancyBehavior hull(s) exist without any TCastleWaterVolume ocean/river body.',
          [BuoyancyCount]));

    if (UtilAgentCount > 0) and (SmartObjCount = 0) then
      Result.AddIssue(15, 'utility_ai',
        Format('%d TCastleUtilityAiBehavior NPC(s) exist without any TCastleSmartObject stations.',
          [UtilAgentCount]));

    if InputConflicts.Count > 0 then
      Result.AddIssue(15, 'input_studio',
        Format('%d Enhanced Input key-binding conflict(s) detected (%s).',
          [InputConflicts.Count, InputConflicts[0]]));

    if OpenBugPinCount > 0 then
      Result.AddIssue(Min(25, OpenBugPinCount * 15), 'review_pins',
        Format('%d unresolved Bug/Blocker spatial review pin(s) remain open before release.',
          [OpenBugPinCount]));

    if (ReplicatedCount > 0) and (NetMgrCount = 0) then
      Result.AddIssue(15, 'netcode_studio',
        Format('%d TCastleReplicatedBehavior actor(s) exist without a TCastleNetReplicationManager in the design.',
          [ReplicatedCount]));

    if UnboundEqsCount > 0 then
      Result.AddIssue(10, 'eqs_studio',
        Format('%d TCastleEqsQueryBehavior agent(s) have ThreatTransform=nil for tactical LoS/Flank scoring.',
          [UnboundEqsCount]));

    TotalPenalty := 0;
    for I := 0 to High(Result.Issues) do
      Inc(TotalPenalty, Result.Issues[I].SeverityPoints);

    Result.ReadinessScore := Clamped(100 - TotalPenalty, 0, 100);
    if Result.ReadinessScore = 100 then
      Result.ReadinessGrade := 'A+ Ship-Ready'
    else if Result.ReadinessScore >= 90 then
      Result.ReadinessGrade := 'A Ready'
    else if Result.ReadinessScore >= 75 then
      Result.ReadinessGrade := 'B Minor Warnings'
    else if Result.ReadinessScore >= 55 then
      Result.ReadinessGrade := 'C Integration Fixes Needed'
    else
      Result.ReadinessGrade := 'D Action Required';
  finally
    FreeAndNil(InputConflicts);
    FreeAndNil(Visited);
  end;
end;

class function TStudioHubManager.BuildExecutiveMarkdownReport(
  const RootComp, DesignOwner: TComponent): String;
var
  Report: TStudioWorldHealthReport;
  SB: TStringBuilder;
  Cat: TStudioHubCategory;
  I: Integer;
begin
  Report := AuditEntireDesign(RootComp, DesignOwner);
  SB := TStringBuilder.Create;
  try
    SB.AppendLine('# Castle Game Engine — Unified Studio Hub & World Readiness Executive Report');
    SB.AppendLine;
    SB.AppendLine(Format('- **World Readiness Score**: **%d / 100** (`%s`)',
      [Report.ReadinessScore, Report.ReadinessGrade]));
    SB.AppendLine(Format('- **Cataloged Editor Studios**: `%d` across `6` domains',
      [StudioCount]));
    SB.AppendLine(Format('- **Active Hierarchy**: `%d` 3D Transforms | `%d` 2D UI Controls | `%d` Active Studio Subsystems',
      [Report.TotalTransforms, Report.TotalUserInterfaces, Report.TotalModernSubsystems]));
    SB.AppendLine;

    SB.AppendLine('## Domain Subsystem Footprint');
    SB.AppendLine('| Studio Domain | Active Components / Behaviors |');
    SB.AppendLine('| :--- | :--- |');
    for Cat in TStudioHubCategory do
      SB.AppendLine(Format('| %s | %d |',
        [CategoryDisplayName(Cat), Report.CategorySubsystemCounts[Cat]]));
    SB.AppendLine;

    SB.AppendLine('## Cross-Studio Integration Audit');
    if Length(Report.Issues) = 0 then
      SB.AppendLine('- **0 issues detected** — all active studio subsystems are properly wired and ship-ready.')
    else
      for I := 0 to High(Report.Issues) do
        SB.AppendLine(Format('- **[-%d pts | Open `%s`]**: %s',
          [Report.Issues[I].SeverityPoints,
           Report.Issues[I].RecommendedStudioId,
           Report.Issues[I].MessageText]));

    Result := SB.ToString;
  finally
    FreeAndNil(SB);
    FreeAndNil(Report);
  end;
end;

end.

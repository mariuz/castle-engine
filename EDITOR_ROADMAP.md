# Castle Game Engine — Editor Modernization Roadmap

This roadmap tracks the modernization of **`castle-editor`** (`tools/castle-editor`) and supporting Castle Game Engine runtime/editor subsystems toward **Unreal Engine 5.5** workflows.

- **Current Status**: **Horizons 1–23 Complete (`Phases 1–500`)**
- **Editor Studios**: **`220` Specialized Non-Modal Studios** indexed across 6 domains in `TStudioHubManager` (`tools/common-code/toolstudiohub.pas`)
- **AI / Automation Bridge**: **`143` JSON-RPC 2.0 MCP Tools** served by `TCastleMcpServer` (`tools/common-code/toolmcpserver.pas`, `http://127.0.0.1:8765/mcp`)
- **Automated Verification**: **`564 / 564` `*TestTool*` Unit Tests** (`0` unfreed memory blocks under `-gh` `heaptrc`)
- **Detailed Workflow & API Reference**: [`docs/EDITOR_MODERNIZATION_GUIDE.md`](docs/EDITOR_MODERNIZATION_GUIDE.md)

---

## 1. Core Editor Pillars (Castle Game Engine vs. Unreal Engine 5.5)

| Pillar | Unreal Engine 5.5 Benchmark | Castle Game Engine Implementation | Key Units |
| :--- | :--- | :--- | :--- |
| **1. 3D Viewport Gizmos, Snapping & Deformers** | Translate/Rotate/Scale/Universal gizmos (`W`/`E`/`R`), `Local`/`World` toggle (`Ctrl+~`), multi-actor selection & center pivot, marquee box select, surface/vertex snap (`V`), snap to floor/normal/grid (`End`/`Alt+End`/`Ctrl+End`), array/radial/grid/scatter duplication, spatial deformers | Remainder-preserving `TranslateSnap` / `RotateSnap` / `ScaleSnap`, `CoordSpace` (`csLocal`/`csWorld`), `PivotMode` (`pmPrimarySelected`/`pmSelectionCenter`), multi-selection gizmo, marquee selection, `SnapSelectedToRay` (`V`), `SnapToFloor`, align/distribute/stack/mirror, array/scatter duplicators, and 60+ parametric curves & deformers | `src/scene/castletransformmanipulate.pas`<br>`tools/castle-editor/code/framedesign.pas` |
| **2. World Outliner (Hierarchy Tree)** | Live search (`Name`, `+Class`), visibility (`H`), isolate (`Shift+H`), selection lock (`L`), group/ungroup (`Ctrl+G`/`Ctrl+Shift+G`), multi-replace (`Ctrl+Shift+R`), categorized context menus | Permanent `EditFindInHierarchy` with `+ClassName` filtering & match highlighting, `[Hidden]` & `[Locked]` badges, `IsolateSelected`, `GroupSelectedTransforms`, `ReplaceSelectedComponents`, and categorized context submenus including data-driven `Unreal Studios (220)` | `tools/castle-editor/code/framedesign.pas` |
| **3. Details Panel & 2D UI Designers** | Live property search, one-click Reset to Default, Copy/Paste/Reset Transform, UMG anchors, layout containers, and HUD/widget builders | `EditPropertyFilter` across all inspector tabs, `ButtonResetProperty`, multi-selection `Copy`/`Paste`/`Reset` Transform, 30+ 2D UI layout operators, and 25+ interactive HUD/dialog/inventory/widget generators | `tools/castle-editor/code/framedesign.pas` |
| **4. Viewport Shading, Bookmarks & PIE** | `Lit`/`Unlit`/`Wireframe` modes, camera bookmarks (`Ctrl+0..9`/`0..9`), fly speed (`[`/`]`), Move Actor to View, single-step simulation & Keep Simulation Changes | `InternalForceUnlit` & `Ctrl+T` mode cycling, 10 animated camera bookmarks, `[` / `]` dynamic camera speed + Stats/Ruler HUD, `ViewportAlignTransformToView`, physics `SimulationSingleStep`, and Undo-able `KeepSimulationChanges` | `src/base/castlerenderoptions_globals.inc`<br>`tools/castle-editor/code/framedesign.pas` |
| **5. Content Drawer & Quick-Add** | Category filter pills, instant search, grid-snapped 3D drag-and-drop, Quick-Add palette, batch rename & prefab extraction | 6 category filter pills (`All`, `3D/Scenes`, `Designs`, `Images`, `Audio`, `Code`) + `EditFileFilter`, grid-snapped 3D drop, `Ctrl+P` `ShowQuickAddPalette`, Batch Rename (`F2`), Prefab extraction, and Design Readiness Auditor | `tools/castle-editor/code/formproject.pas`<br>`tools/castle-editor/code/framedesign.pas` |
| **6. UE 5.5 Starship Dark Slate UI** | Dark Slate chrome, Level Editor mode/quick-add/cinematics/PIE toolbar, dockable non-modal tabs, `Ctrl+Space` Content Drawer, bottom `Cmd` console | `EditorUeTheme` dark styling across editor & non-modal studio forms, `TUeSlateButton` Level Editor toolbar, `TDockableWorkspaceManager` tab/floating routing, and bottom `Cmd` console + MCP status bar | `tools/castle-editor/code/editoruetheme.pas`<br>`tools/common-code/tooldockableworkspace.pas` |
| **7. Unified 6-Domain Studio Hub** | Centralized searchable tool catalog and cross-subsystem world health validation | Data-driven `TStudioHubManager` indexing all **`220` studios** into 6 categories, powering the `Studios Hub` (`Ctrl+Shift+P`), `Design -> Unreal Studios` menu, Outliner context menu, and `AuditEntireDesign` health report | `tools/common-code/toolstudiohub.pas`<br>`tools/castle-editor/code/formstudiohub.pas` |
| **8. Embedded MCP JSON-RPC 2.0 Server** | Headless & live-editor automation for AI coding agents and CI pipelines | `TCastleMcpServer` & `TEditorMcpBridge` exposing **`143` typed JSON-RPC 2.0 tools** (`tools/list`, `tools/call`) with `ReadOnly`, `SceneEdit`, and `FullControl` autonomy gates | `tools/common-code/toolmcpserver.pas`<br>`tools/castle-editor/code/editormcpserver.pas` |

---

## 2. Completed Modernization Horizons (`Phases 1–500`)

| Horizon | Phases | Scope & Key Systems | Cumulative Milestone |
| :--- | :--- | :--- | :--- |
| **Horizon 1** | `1–276` | Core 3D gizmos & snapping, World Outliner search/lock/isolate/group, Details search & transform clipboard, Unlit/Stats/Bookmarks/PIE, Content Drawer filter pills, Quick-Add (`Ctrl+P`), 60+ 3D curves/deformers, 3D rig & 2D UI builders, MCP bridge, Terrain/Scatter brushes, NPR shaders & Prefab overrides | Core Editor + Early MCP |
| **Horizon 2** | `277–286` | World Partition 2D minimap, Cinematic Sequencer, StateTree graph, Particle VFX, NavGrid AI, Spatial Audio Mixer, Asset Reference Graph, Post-Process Volumes, Localization & Responsive UI Simulator | `16` Studios |
| **Horizon 3** | `287–296` | Variant Manager, Spline Mesh/Path Architect, Decal Projectors, Time-of-Day & Weather, DataTables, Modular Grid Snap, Dialogue/Quest Graph, Foliage Biome Painter, Two-Bone IK Rig & Voronoi Destructibles | `26` Studios |
| **Horizon 4** | `297–306` | Scalability & Frame Profiler, PBR Material Node Graph, Gerstner Water & Buoyancy, CSG Boolean Modeler, Gameplay Ability System (GAS), Enhanced Input Mapper, Virtual Cameras, Verlet Cloth, Utility AI & Save/Replay | `36` Studios |
| **Horizon 5–6** | `307–326` | Unified Studio Hub (`TStudioHubManager`), Chaos Vehicles, 2D BlendSpaces & Montages, EQS Tactical AI, Inventory/Crafting, Iris Netcode, MetaSounds, Auto-Tilemaps, Volumetric Fog/Clouds, Geometry Script & Gauntlet QA | `46` Studios / `14` MCP |
| **Horizon 7** | `327–336` | Motion Matching Pose Search, MassEntity ECS Crowds, Voxel Caves, Shallow-Water Fluids, Physical Hit-Reaction Ragdolls, CommonUI/MVVM, HLOD Baker, Ribbon Trail VFX, PCG Settlements & Telemetry Insights | `56` Studios / `15` MCP |
| **Horizon 8** | `337–346` | Hierarchical StateTree Preemption, Multi-Bone FABRIK Control Rig, Spring-Arm Whiskers, Thermal/Hydraulic Erosion, MegaLights & Gobos, Gameplay Cues, Runtime Data Layers, Jiggle Bones, Soundscapes & FNV-1a Determinism Harness | `66` Studios / `16` MCP |
| **Horizon 9** | `347–356` | Chooser Tables, Groom Strand Hair/Fur, GASP Parkour Traversal, Runtime Virtual Textures & Snow Trails, Mover 2.0 Rollback Modes, Camera Rig Rails, Nanite Meshlets, Tetrahedral XPBD Soft-Bodies, MassTraffic & Live Coding/Cook Auditor | `76` Studios / `17` MCP |
| **Horizon 10** | `357–366` | Surface Cache SH2 GI, Contextual Paired Animation, Targeting Presets, Mutable Character Customizer, River Spline Rapids, Camera Occluder Cutaway, GameplayDebugger, Wind/Shockwave Fields, Async Preloader & Collaborative Presence | `86` Studios / `18` MCP |
| **Horizon 11** | `367–380` | Substrate Multi-Slab Materials, Grid2D Fire Spread, Gameplay Message Router, Octahedral Impostors, Pose Snapshots, Macro Recorder, Directional Gravity, Cloud Shadows, 3-Way Prefab Merge, Ballistics, Acoustics, Budget Treemap, Auto-ISM LOD & Shader Complexity | `100` Studios / `23` MCP |
| **Horizon 12** | `381–390` | Blueprint Visual Scripting (`EventGraph` & Nativizer), PCG Node Graph, Animation Blueprint (`AnimGraph`), Behavior Tree & Blackboard, Niagara Emitter Stack, UMG Widget Timeline, IK Retargeter, Physics Asset (`PhAT`), UV Editor & Level Instances (`OFPA`) | `110` Studios / `33` MCP |
| **Horizon 13** | `391–400` | Material Instances & `MPC`, Static/Skeletal Mesh Editor (`V-HACD` & Sockets), 3D Recast NavMesh & NavLinks, Landscape Edit Layers & Splines, Blueprint `SCS` Viewport, Mesh Vertex Paint, Take Recorder & Live Link, Interchange Pipeline, GPU Lightmass & Remote Control | `120` Studios / `43` MCP |
| **Horizon 14** | `401–410` | Non-Modal Dockable Workspace (`FTabManager`), Embedded 3D `SEditorViewport`, glTF/X3D `TSkinNode` Binding, X3D Mesh/UV2/RGBA Buffer Binding, Live GLSL `TEffectNode` Codegen, UE 5.5 Starship Dark Slate UI, PIE Live Wire Debugger, GPU `ISM`/`HISM` VBOs, GPU Niagara & Reference Viewer | `129` Studios / `52` MCP |
| **Horizon 15** | `411–420` | Vulkan/GL RHI Compute & Ray-Query Bridge, Movie Render Queue, Virtual Shadow Maps (`VSM`), PCG Biome Core, Chaos Visual Debugger (`CVD`), MetaHuman RigLogic `52`-FACS, Modular Control Rig, Gameplay Camera System, Zen DDC/IoStore & Pixel Streaming 2 + Functional Tests | `140` Studios / `63` MCP |
| **Horizon 16** | `421–430` | Chaos Dataflow Fracture, Chaos Cloth 2D Pattern Tailor, Nanite Adaptive Tessellation, Heterogeneous VDB Volumes, ML Deformer (`NNI`), nDisplay ICVFX LED Stage, DMX (`sACN`/Art-Net) Console, ZoneGraph SmartObjects, World Partition 2D Grid & Horde/UBA Distributed CI | `150` Studios / `73` MCP |
| **Horizon 17** | `431–440` | OpenUSD Stage `LIVRPS` Composer, Composure Chromakey Plate, Motion Design (`Avalanche`) Cloners, Chaos Modular Cluster Vehicles, Gerstner 4-Pontoon Buoyancy, Niagara `Grid3D` FLIP/Pyro Fluids, MassAvoidance & LOD, Multi-Window Motion Warping, Slate Widget Reflector & Zen Cook-On-The-Fly | `160` Studios / `83` MCP |
| **Horizon 18** | `441–450` | Reference Path Tracer & `OIDN`, Landscape Grass & Nanite WPO Cutoff, RBF PoseDriver Morphs, Audio Insights & ControlBus Matrix, NavMesh Invoker Tile Pool, Data Validation Changelist Gate, PCG Subdivision Grammar, Sequencer Time Warp, Lumen Mesh Cards & Memory Insights (`LLM`) | `170` Studios / `93` MCP |
| **Horizon 19** | `451–460` | Streaming Virtual Texturing (`SVT`/`UDIM`), Chaos Destruction Cache Player, Nanite Skeletal 12-Weight Skinning, Automated PSO Precache Bundler, `FInstancedStruct` & PropertyBag, High-to-Low Cage Map Baker, AnimNext Parallel Schedule, Color Correct Regions, ImgMedia EXR & Pakchunk Audit | `180` Studios / `103` MCP |
| **Horizon 20** | `461–470` | Day Sequence & CelestialVault, MetaHuman Animator Depth/Speech2Face, Texture Graph Procedural Baker, Rewind Debugger Trace, Switchboard & Multi-User ConcertSync, Network Insights & PushModel, Pixel Inspector & RDG Heap, PCG GPU HLSL Compute, Material VGPR Analyzer & Project Launcher DLC | `190` Studios / `113` MCP |
| **Horizon 21** | `471–480` | Animation Warping (Orientation/Stride/Slope), Skeletal Merge & Crowd AnimSharing, Substrate Stochastic Glints & Specular LUT, Sparse Volume Texture OpenVDB Streamer, Chaos Flesh Muscle Fibers, AudioMotorSim 6-Speed RPM, Chaos 120Hz Networked Physics, Camera `ULensFile` FIZ, RigVM AST Optimizer & CSV Profiler | `200` Studios / `123` MCP |
| **Horizon 22** | `481–490` | Temporal Super Resolution (`TSR`), FastGeo Actorless Streaming, Lumen Hardware RT Hit Lighting, GAS `FPredictionKey` Speculative Rollback, Control Rig Physics (`RBAN`), CommonLoadingScreen & Shader Pipelining, MassReplication Client Bubble, DynamicMesh BVH Sculpt, Chaos Vehicle Aerofoils & Slate Automation Driver | `210` Studios / `133` MCP |
| **Horizon 23** | `491–500` | Movie Render Graph Layers & Cryptomatte EXR, Live Link Hub Timecode Router, Motion Trajectory Predictor, MetaSound Builder Dynamic Patch, Landscape Patch Non-Destructive Stack, Niagara VectorVM 4-Wide SIMD, Enhanced Input Combo Auditor, Slate PostBuffer UI Blur, TaskGraph `FScheduler` & IoStore On-Demand HTTP/2 | **`220` Studios / `143` MCP** |

---

## 3. Six-Domain Studio Catalog Architecture

All `220` studios are registered once in `TStudioHubManager.AllStudios` (`tools/common-code/toolstudiohub.pas`), which automatically populates:
1. **`Studios Hub` (`Ctrl+Shift+P`)**: Instant multi-token fuzzy search and cross-studio World Readiness auditing.
2. **`Design -> Unreal Studios (220)`**: Top-bar categorized submenus in `TProjectForm` (`tools/castle-editor/code/formproject.pas`).
3. **`World Outliner -> Unreal Studios (220)`**: Categorized right-click hierarchy submenus in `TDesignFrame` (`tools/castle-editor/code/framedesign.pas`).
4. **`Cmd` Status Console**: Bottom command bar (`LaunchStudioById`) and `TCastleMcpServer` (`http://127.0.0.1:8765/mcp`).

The six `TStudioHubCategory` domains are:
- **`shcWorldEnvironment`** — *World & Environment*: Landscape layers/patches/splines, World Partition, FastGeo, water/rivers, foliage/PCG biomes, day sequence, and OpenUSD stages.
- **`shcMaterialsVfxLighting`** — *Materials, VFX & Lighting*: Material Graph/Instances/Substrate, live GLSL `TEffectNode` codegen, Niagara Emitter/GPU/Fluids/VectorVM, Lumen, VSM, GPU Lightmass, Path Tracer, and TSR.
- **`shcArchitecturePcg`** — *Architecture & PCG*: PCG Node Graph/Biome/Grammar/GPU HLSL, Level Instances & `OFPA`, CSG & DynamicMesh BVH booleans, UV/Cage bakers, and Motion Design cloners.
- **`shcCharactersAiGas`** — *Characters, AI & GAS*: Blueprints, AnimBP, AnimNext, IK Retargeter, Modular Control Rig & RBAN, MetaHuman RigLogic/Animator, Motion Matching/Trajectory/Warping, Behavior Trees, StateTree, MassEntity/Traffic/Replication, and GAS.
- **`shcCinematicsAudioInput`** — *Cinematics, Audio & Input*: Sequencer, Movie Render Queue/Graph, Take Recorder & Live Link Hub, nDisplay/DMX/Composure/LensFile, Gameplay Cameras, MetaSounds/Audio Insights, CommonUI/Slate PostBuffer, and Enhanced Input.
- **`shcPerformanceQaDeploy`** — *Performance, QA & Deploy*: TaskGraph/CSV/Memory/Network/Pixel Insights, Chaos Visual Debugger & Rewind Debugger, PSO Precaching, Zen DDC/Cook-On-The-Fly, IoStore On-Demand HTTP/2, Horde/UBA, Data Validation, Functional Tests, and Slate Automation Driver.

---

## 4. Next Engineering Priorities

1. **Modularize `framedesign.pas`**: Extract self-contained editor subsystems (parametric 3D curve/surface deformers, 2D UI layout & HUD generators, quick 3D rig builders, and non-modal studio window management) from `tools/castle-editor/code/framedesign.pas` into focused `editor*.pas` units.
2. **Table-Driven Studio Form Registration**: Attach a form-factory callback directly to `TStudioCatalogEntry` so launching any studio by ID dispatches through a registry table rather than `TDesignFrame.LaunchStudioById`'s conditional chain.
3. **Deepen Runtime & GPU Execution Paths**: Expand live X3D / `TEffectNode` GLSL shader binding, glTF skinning, and `TCastleViewport` GPU buffer integration across rendering, material, and simulation studios.
4. **Maintain Zero-Leak Automated Verification**: Keep `CastleTester` (`-gh` `heaptrc` with `0` unfreed memory blocks) and `tools/internal/check_packages` green on every change, asserting global catalog counts solely in `testtoolstudiohub.pas` and `testtoolmcpserver.pas`.

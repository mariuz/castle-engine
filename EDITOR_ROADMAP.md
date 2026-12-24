# Castle Game Engine — Editor Modernization Roadmap

Modernizes **`castle-editor`** (`tools/castle-editor`) and supporting runtime helpers toward **Unreal Engine 5.5** workflows.
See [`docs/EDITOR_MODERNIZATION_GUIDE.md`](docs/EDITOR_MODERNIZATION_GUIDE.md) for keyboard shortcuts, MCP usage, and codebase layout.

## 1. Shipped Capabilities

| Area | Status | Key Units |
| :--- | :--- | :--- |
| **3D Viewport & Gizmos** | `Local`/`World` space (`Ctrl+~`), grid/angle/scale snapping, multi-selection & center pivot, marquee select, surface/vertex snap (`V`), floor/normal snap (`End`/`Alt+End`), align/distribute/mirror/arrays | `src/scene/castletransformmanipulate.pas`<br>`tools/castle-editor/code/framedesign.pas` |
| **Outliner, Details & Content** | Live `+ClassName` hierarchy search, `[Hidden]`/`[Locked]` badges (`H`/`L`), property search & reset, transform clipboard, Content Drawer filter pills, Quick-Add (`Ctrl+P`) | `tools/castle-editor/code/framedesign.pas`<br>`tools/castle-editor/code/formproject.pas` |
| **Starship Dark UI & PIE** | UE 5.5 dark Slate theme, Level Editor toolbar, non-modal dockable studio tabs, `Lit`/`Unlit`/`Wire` (`Ctrl+T`), camera bookmarks (`Ctrl+0..9`), physics single-step & `Keep Sim` | `tools/castle-editor/code/editoruetheme.pas`<br>`tools/common-code/tooldockableworkspace.pas` |
| **Unified Studio Hub** | **`220` studios** across 6 domains in a single catalog driving `Studios Hub` (`Ctrl+Shift+P`), `Design -> Unreal Studios`, Outliner menus, and World Readiness audits | `tools/common-code/toolstudiohub.pas`<br>`tools/castle-editor/code/formstudiohub.pas` |
| **MCP Automation Server** | **`143` JSON-RPC 2.0 tools** (`http://127.0.0.1:8765/mcp`) with `ReadOnly`, `EditWithUndo`, and `FullControl` autonomy gates | `tools/common-code/toolmcpserver.pas`<br>`tools/castle-editor/code/editormcpserver.pas` |
| **Automated Test Suite** | **`564` `*TestTool*` unit tests** + `52` gizmo/transform tests verified with `-gh` (`0` memory leaks) and `check_packages` | `tests/code/testcases/` |

## 2. Studio Hub Domains (`220` Studios)

- **World & Environment** — Landscape layers/patches/splines, World Partition, FastGeo, water/rivers, biomes, day sequence, OpenUSD.
- **Materials, VFX & Lighting** — Material Graph/Instances/Substrate, live GLSL `TEffectNode`, Niagara/Fluids/VectorVM, Lumen, VSM, Lightmass, Path Tracer, TSR.
- **Architecture & PCG** — PCG graphs/biomes/grammar/GPU HLSL, Level Instances & `OFPA`, CSG & DynamicMesh BVH, UV/cage bakers, Motion Design cloners.
- **Characters, AI & GAS** — Blueprints, AnimBP, AnimNext, IK Retargeter, Control Rig & RBAN, MetaHuman, Motion Matching/Warping, Behavior Trees, StateTree, Mass, GAS.
- **Cinematics, Audio & Input** — Sequencer, Movie Render Graph, Take Recorder & Live Link Hub, nDisplay/DMX/Composure, Gameplay Cameras, MetaSounds, CommonUI/Slate, Enhanced Input.
- **Performance, QA & Deploy** — TaskGraph/CSV/Memory/Network/Pixel Insights, Chaos Visual Debugger, PSO Precache, Zen DDC, IoStore On-Demand, Horde/UBA, Functional & Slate UI Tests.

## 3. Next Milestones

- [x] **Data-Driven Studio Menus & Test Decoupling** — Populate `Design` and Outliner studio menus from `TStudioHubManager.AllStudios`; centralize global count assertions in `testtoolstudiohub.pas` and `testtoolmcpserver.pas`.
- [x] **Modularize `framedesign.pas`, `castletransformmanipulate.pas` & `toolmcpserver.pas`** — Extract 212 studio launchers & `Form*` dependencies into standalone `EditorStudioLauncher`, split parametric deformers into `castletransformmanipulate_parametric.inc`, partition MCP tool execution into batch handlers, and eliminate deprecated `Container.Width`/`Height` warnings.
- [ ] **Promote Remaining Subsystems to Standalone Units** — Extract parametric transform dialogs, 2D UI layout operators, and quick rig builders from `framedesign_*.inc` into stateless `editor*.pas` units.
- [ ] **Expand Live Runtime & Shader Execution** — Connect remaining material, post-process, lighting, and VFX studios directly to live `TEffectNode` GLSL shaders, X3D nodes, and GPU buffers.
- [ ] **Workspace & Upstream Packaging Polish** — Refine multi-monitor dock layout persistence, HiDPI scaling across custom canvases, and clean PR slicing for upstream review.

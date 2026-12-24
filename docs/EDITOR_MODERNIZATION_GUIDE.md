# Castle Game Engine — Editor Modernization Guide

Practical reference for the Unreal Engine 5.5 workflow improvements, Studio Hub, MCP JSON-RPC 2.0 server, and modular editor architecture in `tools/castle-editor`.
For project status and upcoming milestones, see [`EDITOR_ROADMAP.md`](../EDITOR_ROADMAP.md).

---

## 1. Viewport & Outliner Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `W` / `E` / `R` | Translate / Rotate / Scale 3D gizmo modes |
| `Ctrl+~` | Toggle `Local` vs. `World` gizmo coordinate space |
| `Alt` + Gizmo Drag | Duplicate selected 3D transform(s) in place before dragging |
| `V` / `Shift+V` | Snap selection to hovered mesh surface / triangle vertex (`Alt` aligns `+Y` to surface normal) |
| `End` / `Alt+End` | Snap selection to floor / snap to floor + align to surface normal |
| `Ctrl+End` | Quantize selected transform translation, rotation, and scale to active 3D snap steps |
| `Ctrl+Shift+D` / `Ctrl+Alt+D` | Linear Array / Radial Array duplication dialog |
| `Ctrl+Alt+G` / `Ctrl+Alt+S` | 2D/3D Grid Array / Ground-aware Scatter duplication dialog |
| `Ctrl+T` | Cycle viewport shading (`Lit` -> `Unlit` -> `Wireframe` -> `Solid Wireframe`) |
| `[` / `]` | Decrease / increase viewport camera fly speed |
| `Ctrl+0..9` / `0..9` | Save / smoothly recall 3D viewport camera bookmark `0..9` |
| `M` | Measure 3D world distance from primary selection (or camera) to cursor hit |
| `F` / Double-Click Node | Frame active 3D viewport camera on selected `TCastleTransform` |
| `H` / `Shift+H` / `Alt+H` | Toggle visibility (`Exists`) / Isolate selected branch / Show all hidden |
| `L` / `Alt+L` | Lock or unlock selection (`[Locked]` badge) / Unlock all |
| `Ctrl+G` / `Ctrl+Shift+G` | Group selected transforms under new parent / Ungroup preserving world transforms |
| `Ctrl+P` | Open Quick-Add searchable component palette |
| `Ctrl+Shift+P` | Open Unified **Studios Hub** (`220` studios & World Readiness Auditor) |
| `Ctrl+Space` | Focus Content Drawer / Asset Browser |
| `F2` / `Ctrl+F2` | Rename selected component / Batch Rename dialog |

---

## 2. Core Editor Workflows

- **World Outliner (`ControlsTree`)**: Type any substring or `+ClassName` (for example `+Scene` or `+Light`) in `Search Outliner` to filter and highlight matching nodes. Right-click any node for categorized submenus (`3D Level, Scene & Physics Tools`, `2D UI, HUD & Screen Generators`, `Batch, Prefab & Asset Utilities`, `Duplicate, Group & Array`, `Select & Scene Audit Filters`, and `Unreal Studios`).
- **Details Panel (Object Inspector)**: Use `Search Properties...` to filter rows across `Details`, `Layout`, `Events`, and `All` tabs, or click `Reset Prop` to revert a property to its default value. Use `Copy Transform`, `Paste Transform`, and `Reset` across single or multi-object selections.
- **Content Drawer (`PanelFilesTop`)**: Filter project assets with category pills (`All`, `3D/Scenes`, `Designs`, `Images`, `Audio`, `Code`) combined with live substring search. Dropping 3D assets onto the viewport snaps placement to `TranslateSnap` when 3D snapping is active.
- **Physics Play-In-Editor (`Step` & `Keep Sim`)**: Pause active physics simulation to step single `1/60 s` frames via `Step`, or click `Keep Sim` to persist settled rigid-body transforms back into the design as a single Undo step.
- **Bottom `Cmd` Console**: Run quick commands (`stat fps`, `wireframe`, `hub`, `blueprint`, `niagara`, `pie`) or enter any `StudioId` directly to open or focus that studio tab.

---

## 3. Embedded MCP JSON-RPC 2.0 Server

When `castle-editor` is running (or when `TCastleMcpServer` is hosted headlessly), the MCP HTTP endpoint listens on `http://127.0.0.1:8765/mcp` (`Tools -> AI & MCP Server` controls port, Bearer token, client config export, and autonomy mode):

- **Autonomy Modes (`TMcpAutonomyMode`)**:
  - `mamReadOnly` — Hierarchy, property inspection, studio catalog, and read-only diagnostics.
  - `mamEditWithUndo` — Scene/UI mutation and studio evaluation tools recorded through `UndoSystem`.
  - `mamFullControl` — Enables saving designs to disk and triggering project builds.

```bash
# List all 143 registered MCP tools
curl -s http://127.0.0.1:8765/mcp \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'

# Inspect active scene hierarchy
curl -s http://127.0.0.1:8765/mcp \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"cge_get_hierarchy","arguments":{}}}'
```

---

## 4. Modular Codebase Map

| File / Module | Responsibility |
| :--- | :--- |
| `src/scene/castletransformmanipulate.pas` | Core 3D gizmos (`5.7K` lines), `Local`/`World` coordinate spaces, snapping, raycast surface/vertex snap, multi-selection pivot & alignment (`castletransformmanipulate_parametric.inc` holds the 60+ parametric curves/surfaces/deformers) |
| `tools/castle-editor/code/editoruetheme.pas` | Unreal Engine 5.5 Starship dark Slate color palette, recursive LCL control styling (`ApplyUnrealThemeToControlTree`) & custom `TUeSlateButton` |
| `tools/castle-editor/code/editorstudiolauncher.pas` | Standalone table-driven launcher (`LaunchEditorStudioById`) decoupling 212 studio form units from `TDesignFrame` |
| `tools/castle-editor/code/formproject.pas` | Project window, Content Drawer filter pills, MCP menu bridge & data-driven `Design -> Unreal Studios` menu (`CreateUnrealStudiosMenu`) |
| `tools/castle-editor/code/framedesign.pas` | Core design frame, `TDesignerLayer` 3D/2D viewport, Outliner, Object Inspector, Undo/Redo, PIE simulation & UE 5.5 Level Editor bars |
| `tools/castle-editor/code/framedesign_transform_tools.inc` | 3D transform alignment, stacking, mirroring, `ShowParametricArrangePresetDialog` & spatial deformer actions |
| `tools/castle-editor/code/framedesign_ui_tools.inc` | 2D `TCastleUserInterface` alignment, distribution, grid/stack & split-screen layout actions |
| `tools/castle-editor/code/framedesign_outliner_audit.inc` | Outliner lock/isolate/group/replace, array/grid/scatter duplicators, audit filters & batch asset/property tools |
| `tools/castle-editor/code/framedesign_quick_rigs.inc` | Quick 3D lighting/environment/physics/navigation rig builders, 2D HUD generators, context submenus & Design Readiness Auditor |
| `tools/common-code/toolstudiohub.pas` | Single source of truth for all `220` `TStudioCatalogEntry` records, multi-token search (`FilterStudios`) & `AuditEntireDesign` |
| `tools/common-code/toolmcpserver.pas` | Core HTTP/1.1 & JSON-RPC 2.0 MCP server, autonomy gates & RTTI inspector (`toolmcpserver_schemas.inc` + 4-batch `toolmcpserver_dispatch.inc`) |

---

## 5. Verification Commands

```bash
# 1. Compile and run all *TestTool* unit tests with HeapTrc (-gh) leak checking
castle-engine compile --project tests/
./tests/castle-tester --console --filter='*TestTool*'

# 2. Build castle-editor
castle-engine compile --project tools/castle-editor/

# 3. Validate Lazarus, Delphi, and fpmake package file lists
castle-engine compile --project tools/internal/check_packages/
./tools/internal/check_packages/check_packages .
```

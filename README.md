Castle Game Engine
==================

["Castle Game Engine"](https://castle-engine.io/) is a cross-platform (desktop, mobile, console) 3D and 2D game engine.

![Castle Game Engine - editor with terrain](https://castle-engine.io/images/not_resized_original/combined_cge_logo_game.png)

We feature:

* Powerful visual editor to design 3D and 2D games.

* A lot of components to design viewport contents (3D and 2D world, using scenes, cameras, navigation, primitives, lights...) and user inteface (buttons, images, labels...).

* Support for glTF, X3D, Spine and more formats.

* Composable shader effects, shadows, mirrors, physically based rendering, bump mapping, gamma correction...

* Fast clean code using modern Pascal.

* We are free and open-source.

See https://castle-engine.io/features for the complete list of engine features.

Unreal Engine 5.5 Editor Modernization
--------------------------------------

This branch modernizes `castle-editor` (`tools/castle-editor`) toward **Unreal Engine 5.5** workflows across **500 completed phases** (Horizons 1–23):

![Castle Game Engine — Unreal Engine 5.5 Starship Dark Slate Editor Workspace](docs/images/ue5_starship_editor_workspace.png)

* **Core Level Editor & Starship Dark Slate UI**: Multi-selection 3D gizmos with `Local`/`World` coordinate space (`Ctrl+~`), grid/angle/scale snapping, marquee box selection, surface & vertex snapping (`V`), live World Outliner `+ClassName` filtering with `[Hidden]`/`[Locked]` badges, Details property search & transform clipboard, `Lit`/`Unlit`/`Wireframe` modes, camera bookmarks (`Ctrl+0..9`), physics single-step & `Keep Sim`, Content Drawer category filter pills, and non-modal dockable tabs.
* **Unified 220-Studio Hub (`Ctrl+Shift+P` / `Design -> Unreal Studios`)**: Data-driven catalog (`tools/common-code/toolstudiohub.pas`) organizing **220 non-modal studios** across 6 domains (*World & Environment*, *Materials, VFX & Lighting*, *Architecture & PCG*, *Characters, AI & GAS*, *Cinematics, Audio & Input*, and *Performance, QA & Deploy*) with live 3D `TCastleControl` OpenGL viewports and cross-studio World Readiness auditing.
* **Embedded 143-Tool MCP JSON-RPC 2.0 Server (`http://127.0.0.1:8765/mcp`)**: Allows AI coding assistants and automation pipelines to inspect scenes, run visual scripting/PCG/animation/lighting/cook pipelines, and audit world health under `ReadOnly`, `SceneEdit`, or `FullControl` autonomy gates (`tools/common-code/toolmcpserver.pas`).
* **Roadmap & Reference Guide**: See [`EDITOR_ROADMAP.md`](EDITOR_ROADMAP.md) and [`docs/EDITOR_MODERNIZATION_GUIDE.md`](docs/EDITOR_MODERNIZATION_GUIDE.md).

<details>
<summary><strong>Representative Studio Screenshots (6 Domains)</strong></summary>

![Blueprint Visual Scripting Editor](docs/images/blueprint_editor.png)

![PCG Visual Node Graph Editor](docs/images/pcg_graph_editor.png)

![Animation Blueprint Editor](docs/images/anim_blueprint_editor.png)

![Niagara Modular Emitter Stack & Curve Editor](docs/images/niagara_stack_editor.png)

![Movie Render Graph Layers & Cryptomatte EXR Studio](docs/images/movie_render_graph_layers_cryptomatte_editor.png)

![IoStore On-Demand HTTP/2 Chunk Streamer Studio](docs/images/iostore_ondemand_http_chunk_streamer_editor.png)

</details>

Installation and building your first application
---------

See the [Installation](https://castle-engine.io/install) manual page.

We recommend you download the engine from [our downloads](https://castle-engine.io/download), unpack the release and then run `bin/castle-editor` executable inside.

If you got the source code straight from our [GitHub repository](https://github.com/castle-engine/castle-engine/) then read first [Compiling from source](https://castle-engine.io/compiling_from_source.php).

Usage in short:

- Our [editor](https://castle-engine.io/editor) is used to design and build your applications.

- Our [build tool](https://castle-engine.io/build_tool) is used to build your applications from the command-line.

    Both the build tool and editor use the project settings
    from the [CastleEngineManifest.xml](https://castle-engine.io/project_manifest)
    file.

- You can also use [Visual Studio Code](https://castle-engine.io/vscode).

    We have a [Castle Game Engine extension for VS Code](https://marketplace.visualstudio.com/items?itemName=castle-engine-team.castle-engine), that enables comfortable Pascal code editing (with completion, syntax highighting) and integration with CGE projects (so you can build, debug, run the projects straight from VS Code).

- You can also use [Lazarus](https://www.lazarus-ide.org/).

    Make sure to [register in Lazarus our packages](https://castle-engine.io/lazarus). It's easiest to do this using the button _"Register Lazarus Packages"_ in CGE editor _"Preferences -> FPC and Lazarus"_.

    You can install the `castle_engine_lcl.lpk` package in Lazarus, to have LCL component `TCastleControl` (see https://castle-engine.io/control_on_form ).

    You can build the most important CGE packages and tools (editor, build tool) using Lazarus [project group](https://wiki.freepascal.org/Project_Groups) called `most_important_lazarus_packages_and_tools.lpg`.

- You can also use [Delphi](https://www.embarcadero.com/products/Delphi).

    We recommend to install [our Delphi packages](https://castle-engine.io/delphi_packages) in Delphi. This will give you a comfortable menu in Delphi IDE _"Tools → Castle Game Engine"_, with useful commands like _"Set Engine Path..."_ and _"Configure Delphi to Use Engine"_.

- You can also use [C++ Builder](https://www.embarcadero.com/products/cbuilder). The complete engine API is available as C++ classes. See [C++ Builder documentation](https://castle-engine.io/cpp_builder).

Documentation
-------

- [Manual](https://castle-engine.io/manual) is the most recommended way to learn the engine.

- [API reference](https://castle-engine.io/apidoc/html/index.html).

    It is also available offline in the engine archive (if you downloaded the binary engine release), just open the file `doc/reference/index.html` in your WWW browser.

- Numerous examples are provided in the `examples/` subdirectory.

- [Guide to creating game data](https://castle-engine.io/creating_data_intro.php).

Support
-------

Questions? Talk to us on [forum or Discord chat](https://castle-engine.io/talk.php).

[Support us on Patreon](https://www.patreon.com/castleengine).

License
-------

The engine is available on the terms of LGPL >= 2 license with "static linking exception". This is the same license as used by FPC RTL and Lazarus LCL. In short, you *can* make commercial and closed-source games using the engine, you only have to share your modifications to the engine core.

See [license](https://castle-engine.io/license) for details.

Have fun!

Authors
-------

This is the life project of _Michalis Kamburelis_.

Thank you to [all the contributors and supporters](https://castle-engine.io/credits) for making the engine with me throughout the years. Keep it going please :)

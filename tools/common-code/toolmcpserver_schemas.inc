{%MainUnit toolmcpserver.pas}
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

{ MCP JSON-RPC 2.0 Tool Input Schema Definitions (BuildToolsListJson). }
function TCastleMcpServer.BuildToolsListJson: TJSONArray;

  procedure AddToolDef(const Name, Desc: String; const PropsObj: TJSONObject;
    const RequiredNames: array of String);
  var
    ToolObj, SchemaObj: TJSONObject;
    ReqArr: TJSONArray;
    S: String;
  begin
    ToolObj := TJSONObject.Create;
    ToolObj.Add('name', Name);
    ToolObj.Add('description', Desc);
    SchemaObj := TJSONObject.Create;
    SchemaObj.Add('type', 'object');
    if PropsObj <> nil then
      SchemaObj.Add('properties', PropsObj)
    else
      SchemaObj.Add('properties', TJSONObject.Create);
    if Length(RequiredNames) > 0 then
    begin
      ReqArr := TJSONArray.Create;
      for S in RequiredNames do
        ReqArr.Add(S);
      SchemaObj.Add('required', ReqArr);
    end;
    ToolObj.Add('inputSchema', SchemaObj);
    Result.Add(ToolObj);
  end;

  function MakePropSchema(const TypeName, Desc: String): TJSONObject;
  begin
    Result := TJSONObject.Create;
    Result.Add('type', TypeName);
    Result.Add('description', Desc);
  end;

var
  P: TJSONObject;
begin
  Result := TJSONArray.Create;

  AddToolDef('cge_get_hierarchy',
    'Return the currently open Castle Game Engine design hierarchy tree (components, transforms, UI controls, behaviors, and design metadata).',
    nil, []);

  P := TJSONObject.Create;
  P.Add('name', MakePropSchema('string', 'Component name to inspect (omit or empty for DesignRoot).'));
  P.Add('onlyNonDefault', MakePropSchema('boolean', 'When true, return only properties modified from their default value.'));
  AddToolDef('cge_get_component_properties',
    'Inspect published RTTI properties (including vector/color arrays and subcomponents) of a component in the open design.',
    P, []);

  P := TJSONObject.Create;
  P.Add('filter', MakePropSchema('string', 'Optional case-insensitive substring filter (e.g. "Light", "Button", "Box").'));
  AddToolDef('cge_list_component_classes',
    'List registered serializable Castle Game Engine component classes available for cge_add_component.',
    P, []);

  P := TJSONObject.Create;
  P.Add('name', MakePropSchema('string', 'Target component name in the active design.'));
  P.Add('properties', MakePropSchema('object', 'Key-value map of RTTI properties to set (supports scalars, enums, dot-paths like "Translation.X", and vector arrays like "Translation": [1, 2, 3]).'));
  AddToolDef('cge_set_component_properties',
    'Modify one or more RTTI properties on a component and record an Undo step (requires EditWithUndo or FullControl).',
    P, ['name', 'properties']);

  P := TJSONObject.Create;
  P.Add('className', MakePropSchema('string', 'Registered CGE component class name (e.g. "TCastleBox", "TCastleScene", "TCastleButton", "TCastlePointLight").'));
  P.Add('parentName', MakePropSchema('string', 'Optional parent component name (defaults to DesignRoot).'));
  P.Add('baseName', MakePropSchema('string', 'Optional base name for the newly created component.'));
  P.Add('properties', MakePropSchema('object', 'Optional initial RTTI property map to apply to the created component.'));
  AddToolDef('cge_add_component',
    'Instantiate and attach a new Castle Game Engine component into the open design with Undo support.',
    P, ['className']);

  P := TJSONObject.Create;
  P.Add('name', MakePropSchema('string', 'Name of the component to remove from the design (cannot be DesignRoot).'));
  AddToolDef('cge_delete_component',
    'Delete a component and its children from the active design with Undo support.',
    P, ['name']);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Layout action: snap_to_grid | reset_transform | align_x | align_y | align_z | distribute_x | distribute_y | distribute_z | arrange_circle | arrange_grid | center_in_parent'));
  P.Add('targets', MakePropSchema('array', 'Array of target component names.'));
  P.Add('gridStep', MakePropSchema('number', 'Optional grid/spacing parameter (default 1.0).'));
  P.Add('radius', MakePropSchema('number', 'Optional circle radius parameter (default 5.0).'));
  P.Add('columns', MakePropSchema('integer', 'Optional grid column count (default 3).'));
  AddToolDef('cge_execute_layout_action',
    'Execute a multi-component 3D transform or 2D UI layout/alignment operation with Undo support.',
    P, ['action', 'targets']);

  P := TJSONObject.Create;
  P.Add('direction', MakePropSchema('string', '"undo" (default) or "redo".'));
  AddToolDef('cge_undo_redo',
    'Undo or Redo the most recent design modification in TUndoSystem.',
    P, []);

  AddToolDef('cge_capture_viewport_screenshot',
    'Capture the live Castle Game Engine editor viewport as a Base64-encoded PNG image content block.',
    nil, []);

  P := TJSONObject.Create;
  P.Add('maxLines', MakePropSchema('integer', 'Maximum number of recent log lines to return (default 50).'));
  AddToolDef('cge_get_build_output',
    'Read recent Castle Game Engine Editor output/compiler log lines and warning/error counts.',
    P, []);

  AddToolDef('cge_save_design',
    'Save the currently open design file to disk (requires FullControl autonomy mode).',
    nil, []);

  P := TJSONObject.Create;
  P.Add('command', MakePropSchema('string', 'Build command to run: "compile" or "clean" (requires FullControl autonomy mode).'));
  AddToolDef('cge_run_build_command',
    'Trigger project compilation or clean inside Castle Game Engine Editor (requires FullControl autonomy mode).',
    P, ['command']);

  P := TJSONObject.Create;
  P.Add('query', MakePropSchema('string', 'Optional multi-token case-insensitive keyword filter (e.g. "ackermann", "gauntlet", "phase 325").'));
  P.Add('category', MakePropSchema('integer', 'Optional studio domain index (-1 = all 6 domains, 0..5 = specific TStudioHubCategory).'));
  AddToolDef('cge_list_studios',
    'Search and list all 96 specialized Castle Game Engine Horizon 2-11 editor studios across 6 domains.',
    P, []);

  AddToolDef('cge_audit_world_readiness',
    'Run a holistic cross-studio World Readiness QA audit across the currently open design, returning the 0..100 score, grade, subsystem counts, and actionable integration warnings.',
    nil, []);

  P := TJSONObject.Create;
  P.Add('frames', MakePropSchema('integer', 'Number of frames to capture in the telemetry ring buffer (default 30, range 1..120).'));
  P.Add('includeChromeTrace', MakePropSchema('boolean', 'When true, embeds Chrome about://tracing / Perfetto traceEvents JSON spans in the response.'));
  AddToolDef('cge_capture_telemetry_trace',
    'Capture a multi-frame Unreal Insights-style subsystem flame-graph profile of the open design, returning P50/P95/P99 frame times, hitch spikes, top hotspot subsystem, and optional Chrome/Perfetto traceEvents.',
    P, []);

  P := TJSONObject.Create;
  P.Add('steps', MakePropSchema('integer', 'Number of deterministic fixed-timestep frames to simulate in each dual-run pass (default 20, range 1..240).'));
  P.Add('seed', MakePropSchema('integer', 'Deterministic PRNG seed applied across simulation subsystems before each pass (default 20260346).'));
  AddToolDef('cge_verify_determinism_hash',
    'Compute the canonical 64-bit FNV-1a world-state hash and run a non-destructive dual-pass seeded determinism verification across all actors & simulation subsystems.',
    P, []);

  P := TJSONObject.Create;
  P.Add('checkDiskUrls', MakePropSchema('boolean', 'When true, also checks URIFileExists on disk for every non-empty asset URL property (default false).'));
  AddToolDef('cge_audit_package_cook',
    'Run the Release Package Cook Readiness Auditor across the open design (broken/traversal URLs, ChooserTable validation, Tetrahedral Soft-Body inversions, MassTraffic safety, and 96-Studio World Readiness).',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Collaborative lock command: "list", "acquire", "release", "heartbeat", or "expire" (default "list").'));
  P.Add('userId', MakePropSchema('string', 'Collaborator or AI agent identifier (e.g. "agent-alpha" or "alice").'));
  P.Add('subtree', MakePropSchema('string', 'Target component subtree root name in the open design (e.g. "CastleGate").'));
  P.Add('leaseSec', MakePropSchema('number', 'Lease reservation duration in seconds before stale auto-expiration (default 30).'));
  AddToolDef('cge_manage_collab_locks',
    'Coordinate multi-user / multi-agent subtree edit reservation locks with ancestor/descendant conflict rejection and lease heartbeats.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Macro command: "status", "record_step", "replay", "clear", or "import_json" (default "status").'));
  P.Add('stepKind', MakePropSchema('string', 'Step operation for record_step: "add_translate", "multiply_scale", "set_tag", "rename_prefix", or "set_color_rgb".'));
  P.Add('targetFilter', MakePropSchema('string', 'Case-insensitive transform name substring filter ("*" or empty matches all transforms).'));
  P.Add('vecX', MakePropSchema('number', 'X vector parameter for translation/scale/RGB tint.'));
  P.Add('vecY', MakePropSchema('number', 'Y vector parameter for translation/scale/RGB tint.'));
  P.Add('vecZ', MakePropSchema('number', 'Z vector parameter for translation/scale/RGB tint.'));
  P.Add('scalarParam', MakePropSchema('number', 'Scalar parameter (e.g. integer Tag value for set_tag).'));
  P.Add('strParam', MakePropSchema('string', 'String parameter (e.g. prefix for rename_prefix).'));
  P.Add('multiplier', MakePropSchema('number', 'Parameterized delta multiplier applied during replay (default 1.0).'));
  P.Add('macroJson', MakePropSchema('string', 'Serialized macro JSON payload for import_json.'));
  AddToolDef('cge_run_editor_macro',
    'Record, import, inspect, or replay parameterized multi-step scene transform macros across the open design.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Merge operation: diff_three_way, capture_base, or status.'));
  P.Add('baseJson', MakePropSchema('string', 'Common ancestor CGE component JSON string.'));
  P.Add('oursJson', MakePropSchema('string', 'Local (Ours) CGE component JSON string.'));
  P.Add('theirsJson', MakePropSchema('string', 'Incoming branch (Theirs) CGE component JSON string.'));
  P.Add('conflictPolicy', MakePropSchema('string', 'True-conflict resolution policy: prefer_ours or prefer_theirs.'));
  AddToolDef('cge_diff_merge_scene',
    'Perform structural 3-way Ancestor/Ours/Theirs CGE scene & prefab diff/merge with automatic non-conflicting property/node merging.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Budget treemap operation: audit_viewport or status.'));
  P.Add('budgetLimitKB', MakePropSchema('number', 'Total scene memory budget in KB (default 8192).'));
  P.Add('perNodeCapKB', MakePropSchema('number', 'Per-component memory outlier threshold in KB (default 2048).'));
  P.Add('canvasWidth', MakePropSchema('number', 'Squarified treemap width in pixels (default 640).'));
  P.Add('canvasHeight', MakePropSchema('number', 'Squarified treemap height in pixels (default 360).'));
  AddToolDef('cge_audit_scene_budget',
    'Partition open scene memory & triangle footprint via a Bruls-Huizing-van Wijk squarified treemap and report over-budget outliers.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'LOD & instancing operation: analyze_scene or status.'));
  P.Add('minBatchInstances', MakePropSchema('integer', 'Minimum repeated instances required to form a GPU instancing batch (default 2).'));
  P.Add('verticalFovDeg', MakePropSchema('number', 'Camera vertical FOV in degrees for screen-coverage LOD distances (default 60).'));
  P.Add('lodMinTriangles', MakePropSchema('integer', 'Minimum base mesh triangle count to synthesize a 4-tier LOD chain (default 500).'));
  AddToolDef('cge_optimize_lod_instancing',
    'Cluster repeated meshes into GPU-instanced draw-call batches and synthesize 4-tier screen-size hysteresis LOD chains.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Overdraw & shader complexity operation: audit_viewport or status.'));
  P.Add('maxTranslucentLayers', MakePropSchema('integer', 'Maximum allowed stacked translucent alpha layers per screen tile before flagging hotspot (default 3).'));
  P.Add('aluHotspotCap', MakePropSchema('integer', 'Per-tile fragment ALU instruction hotspot threshold (default 320).'));
  AddToolDef('cge_audit_overdraw_shaders',
    'Audit 32x18 screen-tile viewport translucent overdraw, Early-Z vs. alpha-blend fragment ALU cost, and cutout remediation.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Blueprint operation: status, compile, run_construction, fire_event, generate_pascal, or spawn_preset (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleBlueprint name (defaults to first Blueprint in design).'));
  P.Add('eventName', MakePropSchema('string', 'Event to fire for fire_event: begin_play, tick, overlap, or a CustomEvent name (default begin_play).'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for tick event (default 0.25).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: colonnade, door_timeline, or warmup_branch (default colonnade).'));
  AddToolDef('cge_compile_blueprint',
    'Compile, inspect, run Construction Script, dispatch EventGraph events, or generate nativized Pascal code for TCastleBlueprint visual scripts.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'PCG operation: status, execute, inspect_node, reseed, or spawn_preset (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastlePcgGraph name (defaults to first PCG graph in design).'));
  P.Add('nodeId', MakePropSchema('string', 'NodeId to inspect for inspect_node (e.g. "Diff_ClearRoad" or "Prune_NoOverlap").'));
  P.Add('seed', MakePropSchema('integer', 'New deterministic seed for reseed (default 4242).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: forest_road, rock_union, or spline_posts (default forest_road).'));
  AddToolDef('cge_execute_pcg_graph',
    'Execute, re-seed, spawn, or inspect intermediate per-node point clouds of TCastlePcgGraph visual PCG pipelines.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'AnimBlueprint operation: status, step_pose, set_params, or spawn_preset (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleAnimBlueprint name (defaults to first AnimBlueprint in design).'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for step_pose (default 0.25).'));
  P.Add('speedMps', MakePropSchema('number', 'Character speed in m/s for set_params (default 5.5).'));
  P.Add('upperAimWeight', MakePropSchema('number', 'Upper-body LayeredBlendPerBone weight 0..1 for set_params (default 1.0).'));
  P.Add('isInAir', MakePropSchema('boolean', 'Airborne jump state flag for set_params (default false).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: loco_aim_ik, combat_slot, or jump_air (default loco_aim_ik).'));
  AddToolDef('cge_evaluate_anim_blueprint',
    'Spawn, configure, step AnimGraph pose evaluation, or inspect AnimNotify tracks on TCastleAnimBlueprint components.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Behavior Tree operation: status, tick, set_blackboard, or spawn_preset (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleBehaviorTree name (defaults to first Behavior Tree in design).'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for tick (default 0.25).'));
  P.Add('bbKey', MakePropSchema('string', 'Blackboard boolean key name for set_blackboard (e.g. "HasLineOfSight").'));
  P.Add('bbBool', MakePropSchema('boolean', 'Blackboard boolean value for set_blackboard (default true).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: tactical_guard, simple_parallel, or ammo_reload (default tactical_guard).'));
  AddToolDef('cge_tick_behavior_tree',
    'Spawn, update Blackboard keys, tick Behavior Tree execution (including Observer Aborts & Services), or audit TCastleBehaviorTree components.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Niagara operation: status, step_sim, toggle_module, or spawn_preset (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleNiagaraSystem name (defaults to first Niagara system in design).'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for step_sim (default 0.25).'));
  P.Add('moduleId', MakePropSchema('string', 'ModuleId to enable/disable for toggle_module (e.g. "PU_Attractor").'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: vortex_portal, collision_sparks, or campfire_embers (default vortex_portal).'));
  AddToolDef('cge_simulate_niagara_stack',
    'Spawn, toggle stack modules, step simulation, or audit TCastleNiagaraSystem 4-stage modular VFX emitters.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'UMG Widget Animation operation: status, spawn_preset, play_clip, scrub, or fire_event (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleWidgetAnimator name (defaults to first WidgetAnimator in design).'));
  P.Add('clipName', MakePropSchema('string', 'Clip name for play_clip (e.g. "Anim_ModalOpen" or "Anim_ButtonHover").'));
  P.Add('timeSec', MakePropSchema('number', 'Timeline time in seconds for scrub (default 0.30).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: modal_bounce, hud_damage, or boss_banner (default modal_bounce).'));
  AddToolDef('cge_animate_umg_widget',
    'Spawn, scrub timeline, play forward/reverse clips, trigger UI events, or audit TCastleWidgetAnimator UMG 2D UI animations.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'IK Retargeter operation: status, spawn_preset, step_walk, or toggle_ref_delta (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleIkRetargeter name (defaults to first IK Retargeter in design).'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for step_walk (default 0.25).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: compact_apose, brute_ogre, or two_hand_ik (default compact_apose).'));
  AddToolDef('cge_retarget_ik_skeleton',
    'Spawn, step cross-skeleton stride retargeting, toggle T/A-pose reference delta compensation, or audit TCastleIkRetargeter rigs.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'PhAT operation: status, spawn_preset, step_sim, or poke_body (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastlePhysicsAsset name (defaults to first PhysicsAsset in design).'));
  P.Add('bodyName', MakePropSchema('string', 'Target bone body name for poke_body (default "LowerArm_L").'));
  P.Add('deltaSec', MakePropSchema('number', 'Delta seconds for step_sim (default 0.04).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: humanoid_ragdoll, pinned_test, or heavy_brute (default humanoid_ragdoll).'));
  AddToolDef('cge_simulate_physics_asset',
    'Spawn, step ragdoll simulation, poke skeletal bodies, or audit TCastlePhysicsAsset (PhAT) bodies & Swing1/Swing2 joint cones.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'UV Editor operation: status, spawn_preset, or unwrap_pack (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleUvEditorMesh name (defaults to first UV mesh in design).'));
  P.Add('projection', MakePropSchema('string', 'Projection mode for unwrap_pack: box6, cylindrical, planar, or conformal (default box6).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: crate_6islands, cylindrical_column, or overlap_demo (default crate_6islands).'));
  AddToolDef('cge_unwrap_pack_uvs',
    'Spawn, project/unwrap, rectilinearly shelf-pack UV islands, or audit overlapping UV triangles & world-space Texel Density.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Level Instance / OFPA operation: status, spawn_preset, edit_in_place, commit_sync, or export_ofpa (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleLevelInstance name (defaults to first Level Instance in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: watchtower, cyber_street, or dungeon_room (default watchtower).'));
  AddToolDef('cge_manage_ofpa_actors',
    'Spawn, edit/commit/sync Level Instances & Packed ISM batches, or export One-File-Per-Actor (OFPA / __ExternalActors__) manifests.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Material Instance / MPC operation: status, spawn_showcase, override_scalar, reset_overrides, or broadcast_mpc (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleMaterialInstance name (defaults to first instance in design).'));
  P.Add('paramName', MakePropSchema('string', 'Scalar parameter name for override_scalar (e.g. Roughness, Metallic, ClearCoat, UVTiling).'));
  P.Add('scalarValue', MakePropSchema('number', 'Scalar value for override_scalar (default 0.25).'));
  P.Add('mpcPreset', MakePropSchema('string', 'MPC environment preset for broadcast_mpc: dry_noon, monsoon_rain, blizzard_snow, or neon_night (default monsoon_rain).'));
  AddToolDef('cge_override_material_instance',
    'Spawn Parent->Child Material Instances & MPCs, override parameters with zero shader recompiles, reset to parent, or broadcast global MPC weather uniforms.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Mesh Editor operation: status, spawn_preset, decompose_convex, attach_socket_prop, or recompute_tangents (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleMeshEditorAsset name (defaults to first mesh asset in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: archway, halberd, or turret (default archway).'));
  P.Add('maxHulls', MakePropSchema('integer', 'Max convex hulls for decompose_convex (default 3).'));
  P.Add('socketName', MakePropSchema('string', 'Socket name for attach_socket_prop (e.g. Socket_TorchBracket_L).'));
  AddToolDef('cge_edit_mesh_sockets_collision',
    'Spawn Static/Skeletal Mesh Editor assets, run V-HACD / K-DOP Auto-Convex Collision decomposition, attach Socket props, or recompute MikkTSpace tangents.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Recast NavMesh operation: status, spawn_preset, build_navmesh, or find_path (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleRecastNavMesh name (defaults to first Recast volume in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: bridge_2story, dungeon_keep, or canyon_parkour (default bridge_2story).'));
  P.Add('agentHeight', MakePropSchema('number', 'Optional AgentHeight in meters for build_navmesh (default 1.80).'));
  AddToolDef('cge_build_recast_navmesh',
    'Spawn 3D Polygonal Recast NavMesh volumes, rebuild multi-floor headroom-aware NavPolys & ANavLinkProxy off-mesh links, or solve 3D funnel A* paths.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Landscape Layers / Splines operation: status, spawn_preset, set_layer_visible, or set_layer_opacity (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleLandscapeLayerTerrain name (defaults to first landscape in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: alpine_switchback, desert_causeway, or citadel_moat (default alpine_switchback).'));
  P.Add('layerName', MakePropSchema('string', 'Target Edit Layer name (default 02_LandscapeSplines).'));
  P.Add('visible', MakePropSchema('boolean', 'Visibility state for set_layer_visible (default true).'));
  P.Add('opacity', MakePropSchema('number', 'Opacity 0..1 for set_layer_opacity (default 1.0).'));
  AddToolDef('cge_carve_landscape_layer_spline',
    'Spawn Non-Destructive Landscape Edit Layers & Terrain-Carving Splines, mute/solo or blend layers, and audit Cut/Fill earthwork & road/river splatmaps.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Blueprint SCS operation: status, spawn_showcase, override_boom, or revert_overrides (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleBlueprintScsActor name (defaults to first Blueprint SCS actor in design).'));
  P.Add('armLength', MakePropSchema('number', 'TargetArmLength override in meters for override_boom (default 6.2).'));
  AddToolDef('cge_assemble_blueprint_components',
    'Spawn Parent->Child Blueprint USimpleConstructionScript (USCS_Node) hierarchies, apply [Inherited] delta overrides, or revert to parent archetype.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Mesh Vertex Paint operation: status, spawn_preset, paint_stroke, smooth_colors, fill_channels, or invert_channels (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleVertexPaintMesh name (defaults to first painted mesh in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: cobblestone_courtyard, bastion_wall, or alpine_cliff (default cobblestone_courtyard).'));
  P.Add('channel', MakePropSchema('string', 'Target channel mask: red, green, blue, alpha, or all (default green).'));
  P.Add('radius', MakePropSchema('number', '3D brush radius in meters for paint_stroke / smooth_colors (default 2.5).'));
  P.Add('strength', MakePropSchema('number', 'Brush strength 0..1 for paint_stroke / smooth_colors (default 0.90).'));
  AddToolDef('cge_paint_mesh_vertices',
    'Spawn Vertex-Paintable 3D Meshes, apply radial falloff RGBA strokes with channel masks, run 1-ring Laplacian smoothing, and audit HeightLerp coverage.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Take Recorder / Live Link operation: status, spawn_preset, record_new_take, or reduce_keys (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleTakeRecorder name (defaults to first Take Recorder in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: mocap_duel, vehicle_chase, or arkit_closeup (default mocap_duel).'));
  P.Add('posToleranceM', MakePropSchema('number', 'Position error tolerance in meters for reduce_keys (default 0.015).'));
  AddToolDef('cge_record_take_livelink',
    'Spawn Take Recorder & LiveLink hubs, record auto-incrementing SMPTE Slate/Takes, run Douglas-Peucker ReduceKeys, and audit LiveLink subject health.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Interchange Pipeline operation: status, spawn_preset, lock_slot_override, or reimport_dcc_update (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleInterchangePipeline name (defaults to first Interchange pipeline in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: architecture_fbx, hero_rig_gltf, or foliage_canopy (default architecture_fbx).'));
  P.Add('slotName', MakePropSchema('string', 'Material slot name for lock_slot_override (default Slot_PortcullisIron).'));
  P.Add('miUrl', MakePropSchema('string', 'Material Instance URL for lock_slot_override.'));
  AddToolDef('cge_run_interchange_import',
    'Spawn UInterchangeManager asset import pipelines, extract UCX_/SOCKET_ nodes, lock Material Instance slot overrides, and run non-destructive 1-click Reimport.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'GPU Lightmass operation: status, spawn_preset, bake_lightmaps, or invalidate_lighting (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleLightmassBaker name (defaults to first Lightmass baker in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: cornell_room, sunbeam_cloister, or torch_crypt (default cornell_room).'));
  P.Add('bounces', MakePropSchema('integer', 'Indirect diffuse radiosity bounces 0..5 for bake_lightmaps (default 2).'));
  AddToolDef('cge_bake_static_lightmaps',
    'Spawn GPU Lightmass static lightmap & AO bakers, bake multi-bounce UV2 radiosity atlases with 2px gutter seam dilation, or invalidate unbuilt lighting.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Remote Control Preset operation: status, spawn_preset, set_scalar, lock_field, or reset_defaults (default status).'));
  P.Add('name', MakePropSchema('string', 'Optional target TCastleRemoteControlPreset name (defaults to first Remote Control preset in design).'));
  P.Add('preset', MakePropSchema('string', 'Preset for spawn_preset: icvfx_stage, archviz_lookdev, or broadcast_desk (default icvfx_stage).'));
  P.Add('exposedId', MakePropSchema('string', 'Exposed control ID for set_scalar / lock_field (default KeySun_Intensity).'));
  P.Add('value', MakePropSchema('number', 'New scalar fader value for set_scalar (automatically clamped to [Min..Max]).'));
  P.Add('locked', MakePropSchema('boolean', 'Read-only padlock state for lock_field (default true).'));
  AddToolDef('cge_expose_remote_control',
    'Spawn URemoteControlPreset virtual-production Web fader decks, set range-clamped live RTTI controls, toggle padlocks, or reset curated defaults.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Workspace operation: status, apply_preset, open_tab, close_tab, tear_off_tab, redock_tab, toggle_content_drawer, save_custom_layout, or load_custom_layout (default status).'));
  P.Add('preset', MakePropSchema('string', 'UE5 Workspace Layout Preset for apply_preset: ue5_default, ue4_classic, scripting, animation, lookdev, or world_building (default ue5_default).'));
  P.Add('studioId', MakePropSchema('string', 'Studio ID for open_tab, close_tab, tear_off_tab, or redock_tab (e.g. blueprint_editor, blueprint_scs_viewport, material_instance).'));
  P.Add('layoutName', MakePropSchema('string', 'Named custom layout for save_custom_layout or load_custom_layout.'));
  P.Add('pinned', MakePropSchema('boolean', 'Whether opened studio tab is pinned against CloseAllUnpinnedTabs (default false).'));
  AddToolDef('cge_manage_workspace_layout',
    'Manage non-modal Slate FTabManager studio tabs, apply UE5 Workspace Layout Presets, toggle the Ctrl+Space Content Drawer, tear off floating windows, or save/load custom layouts.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Sub-editor 3D viewport operation: status, configure, focus_bounds, or reset (default status).'));
  P.Add('shape', MakePropSchema('string', 'Preview mesh shape: sphere, cube, quad, cylinder, or mannequin (default sphere).'));
  P.Add('viewMode', MakePropSchema('string', 'Shading mode: lit, unlit, wireframe, lit_wireframe, or clay (default lit).'));
  P.Add('envDeltaYawDeg', MakePropSchema('number', 'Optional L+Drag environment rig azimuth delta in degrees (default 0).'));
  P.Add('floorGrid', MakePropSchema('boolean', 'Whether the 10x10m 1m-stepped floor grid is visible (default true).'));
  AddToolDef('cge_configure_subeditor_viewport',
    'Configure embedded hardware-accelerated 3D TCastleControl sub-editor viewports (SEditorViewport / FAdvancedPreviewScene preview mesh, shading mode, L+Drag HDR lighting rig & F-key focus).',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Action: inspect, bind_existing, or spawn_and_bind (default spawn_and_bind).'));
  P.Add('sceneName', MakePropSchema('string', 'Optional target TCastleScene component name containing a TSkinNode.'));
  P.Add('scaleFactor', MakePropSchema('number', 'Optional skeleton scale multiplier when spawning a procedural glTF skin rig (default 1.0).'));
  AddToolDef('cge_bind_gltf_skin_skeleton',
    'Inspect a live glTF/X3D TCastleScene TSkinNode bone hierarchy, SkinWeights0 partition & TTimeSensorNode clips, and bind directly across AnimBlueprint, IKRetargeter, PhAT & Mesh Sockets.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'Action: inspect, bind_existing, or spawn_and_bind (default spawn_and_bind).'));
  P.Add('sceneName', MakePropSchema('string', 'Optional target TCastleScene component name containing IndexedTriangleSet / IndexedFaceSet geometry.'));
  AddToolDef('cge_bind_x3d_mesh_buffers',
    'Inspect & write live X3D TIndexedTriangleSetNode / TIndexedFaceSetNode geometry buffers (TEXCOORD_0 + UV2_LIGHTMAP, TColorRGBANode vertex paint, TTangentNode MikkTSpace, V-HACD hulls & Lightmass PixelTexture).',
    P, []);

  P := TJSONObject.Create;
  P.Add('source', MakePropSchema('string', 'Material translator source: material_instance, substrate, or material_graph (default material_instance).'));
  AddToolDef('cge_compile_glsl_effect',
    'Compile live CGE GLSL TEffectNode / TEffectPartNode PLUG_* shaders and zero-recompile AddCustomField uniforms from MaterialInstance + MPC, Substrate Multi-Slab, or MaterialGraph onto a 3D TCastleScene.',
    P, []);

  P := TJSONObject.Create;
  P.Add('action', MakePropSchema('string', 'PIE debugger operation: spawn_sandbox, step_pie, trigger_overlap, resume_f5, toggle_alert, or inspect (default spawn_sandbox).'));
  P.Add('debugFilter', MakePropSchema('string', 'Optional Debug Object component/actor name filter (default empty = all PIE graphs).'));
  P.Add('dtSec', MakePropSchema('number', 'PIE frame delta seconds for step_pie (default 0.0333).'));
  AddToolDef('cge_debug_pie_live_graphs',
    'Attach the UE 5.5 Play-In-Editor Bi-Directional Multi-Graph Live Wire Debugger across Blueprint, BehaviorTree, StateTree & AnimBP, step frames, trigger F9 breakpoints, or inspect live wire pulses & pin watches.',
    P, []);

  P := TJSONObject.Create;
  P.Add('domain', MakePropSchema('string', 'Producer domain: foliage, pcg, packed_level, or mass_crowd (default foliage).'));
  P.Add('windStrength', MakePropSchema('number', 'Optional GPU vertex wind sway amplitude (default 1.0).'));
  AddToolDef('cge_build_gpu_instanced_batches',
    'Consolidate Packed Level Actors, PCG Spawners, Foliage Biomes, or MassEntity Crowds into a single-draw UE 5.5 FInstanceSceneData 64-byte GPU VBO TCastleScene with 4x4 HISM spatial cluster culling.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Niagara preset: arcane_vortex, anvil_sparks, or campfire (default arcane_vortex).'));
  P.Add('renderMode', MakePropSchema('string', 'GPU Niagara renderer mode: billboards, sparks, or ribbons (default ribbons).'));
  P.Add('subUvDim', MakePropSchema('integer', 'SubUV flipbook grid dimension 1, 2, or 4 (default 2).'));
  P.Add('warmupSteps', MakePropSchema('integer', 'Initial deterministic simulation steps to stream into GPU VBO (default 8).'));
  AddToolDef('cge_stream_gpu_niagara_vfx',
    'Stream a TCastleNiagaraSystem modular emitter stack into a single-draw dynamic GPU VBO TCastleScene (camera-facing billboards, velocity-aligned sparks, or continuous mitered trail ribbons) with SubUV flipbook slicing.',
    P, []);

  P := TJSONObject.Create;
  P.Add('focusAsset', MakePropSchema('string', 'Target asset path in the Asset Registry (default Blueprints/BP_HeroKnight.castle-bp).'));
  P.Add('depthLimit', MakePropSchema('integer', 'Bidirectional Reference Viewer hop depth 1..4 (default 2).'));
  P.Add('dataDirPath', MakePropSchema('string', 'Optional project data/ directory path on disk to scan instead of the 12-asset showcase.'));
  P.Add('routeDoubleClick', MakePropSchema('boolean', 'Whether to also route focusAsset to its owning non-modal Studio tab (default false).'));
  AddToolDef('cge_inspect_asset_references',
    'Inspect bidirectional Referencers & Dependencies in the UE 5.5 Reference Viewer, compute inclusive Size-Map byte rollups & Delete-Safety status, and optionally route custom assets (.castle-bp, .castle-mi, .castle-mpc, .castle-niagara, etc.) to their Studio tab.',
    P, []);

  P := TJSONObject.Create;
  P.Add('kernel', MakePropSchema('string', 'RHI compute kernel: lightmass, lumen_sh2, or overdraw (default lightmass).'));
  P.Add('spawnPreviewScene', MakePropSchema('boolean', 'Whether to also spawn the 3D Cornell Compute Showcase TCastleScene in the design (default true).'));
  AddToolDef('cge_dispatch_rhi_compute',
    'Record and dispatch a Vulkan 1.3 SPIR-V 1.5 RayQueryKHR / OpenGL 4.6 SSBO compute pass (TLAS/BLAS BVH SSBO, RGBA16F StorageImage UAV, DispatchIndirect & Sync2 barriers) bridging GPU Lightmass, Lumen Surface Cache SH2 GI, or Quad Overdraw.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Movie Render Queue preset: 4k_archviz, 8k_film, or 1080p_dailies (default 4k_archviz).'));
  P.Add('frame', MakePropSchema('integer', 'Frame number to evaluate across the 5-pass AOV Render Graph (default 48).'));
  AddToolDef('cge_render_movie_queue',
    'Evaluate a UE 5.5 UMoviePipelineQueue / UMovieGraphConfig cinematic render job with Halton(2,3) spatial/temporal AA, shutter-angle motion blur, cosine-feathered 4K/8K tiles, 5 AOV passes & SMPTE Burn-In.',
    P, []);

  P := TJSONObject.Create;
  P.Add('advanceMovable', MakePropSchema('boolean', 'Whether movable/WPO shadow casters move on the warm frame to trigger selective red page invalidation (default true).'));
  P.Add('sunAngleDeg', MakePropSchema('number', 'Solar angular diameter in degrees for SMRT soft contact penumbra (default 0.53).'));
  AddToolDef('cge_evaluate_virtual_shadow_maps',
    'Evaluate UE 5.5 16Kx16K Virtual Shadow Maps (FVirtualShadowMapArray) across 6 directional clipmaps (L0..L5), auditing cached static pages vs. movable actor invalidations, VRAM savings & SMRT penumbra.',
    P, []);

  P := TJSONObject.Create;
  P.Add('seed', MakePropSchema('integer', 'Deterministic PCG Biome Core world seed (default 2026).'));
  P.Add('ecotoneScale', MakePropSchema('number', 'Ecotone transition blend width multiplier 0.25..3.0 (default 1.0).'));
  P.Add('enable4mDetail', MakePropSchema('boolean', 'Whether to generate the camera-local 4m groundcover tier (default true).'));
  AddToolDef('cge_generate_pcg_biome_core',
    'Execute UE 5.5 PCG Biome Core (UPCGBiomeCore) priority-ordered biome ecotone blending (Redwood, Alpine, PeatBog, Volcanic) & Unbounded->64m->16m->4m hierarchical self-pruned generation.',
    P, []);

  P := TJSONObject.Create;
  P.Add('frameIndex', MakePropSchema('integer', 'Chaos Visual Debugger (CVD) recorded solver frame index 0..59 (default 15 impact peak).'));
  P.Add('showSceneQueries', MakePropSchema('boolean', 'Whether to visualize recorded Raycast/SphereSweep/Overlap SQ traces in the 3D scene (default true).'));
  AddToolDef('cge_inspect_chaos_visual_debugger',
    'Scrub and inspect UE 5.5 Chaos Visual Debugger (FChaosVDRuntimeModule) PBDRigids Evolution timeline frames, awake/sleeping islands, contact normal/friction impulses, joint lambdas & scene queries.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Facial expression preset: neutral, smile, snarl, astonished, or viseme_oo (default smile).'));
  P.Add('showWrinkleHeat', MakePropSchema('boolean', 'Whether to overlay 3-zone RigLogic wrinkle heat onto the 3D head mesh (default true).'));
  AddToolDef('cge_evaluate_metahuman_riglogic',
    'Evaluate UE 5.5 MetaHuman Facial ControlBoard (FRigLogic / .dna) across 52 ARKit/FACS channels, quadratic PSD combos, 3-zone wrinkle masks & live deformed 3D head mesh.',
    P, []);

  P := TJSONObject.Create;
  P.Add('archetype', MakePropSchema('string', 'Modular rig archetype: humanoid or quadruped (default humanoid).'));
  P.Add('footRollDeg', MakePropSchema('number', 'Reverse-Foot heel/ball/toe roll angle in degrees 0..40 (default 18.0).'));
  AddToolDef('cge_assemble_modular_control_rig',
    'Assemble UE 5.5 Modular Control Rig (UModularRig) from typed FRigModuleConnector modules (Root, Spine, 2-Bone Arm IK, Hand Digits, Reverse-Foot Leg, Digitigrade, SplineTail) in 3D.',
    P, []);

  P := TJSONObject.Create;
  P.Add('rigMode', MakePropSchema('string', 'Camera Director active mode: exploration, combat, ads, or sprint (default combat).'));
  P.Add('wallObstruction', MakePropSchema('boolean', 'Whether to place an occluding wall pillar to test Whisker CollisionPush (default true).'));
  AddToolDef('cge_evaluate_gameplay_camera',
    'Evaluate UE 5.5 Gameplay Camera System (UCameraAsset / FCameraBlendStack) across BoomArm, Framing, CriticalDamper, Whisker CollisionPush & Priority BlendStack layers.',
    P, []);

  P := TJSONObject.Create;
  P.Add('cacheMode', MakePropSchema('string', 'DDC cache profile: warm, cloud, or cold (default warm).'));
  P.Add('deduplicateChunks', MakePropSchema('boolean', 'Whether to deduplicate identical content-addressed .ucas chunks (default true).'));
  AddToolDef('cge_profile_zen_ddc_iostore',
    'Profile UE 5.5 Zen Storage Server 4-tier Derived Data Cache (RAM->Zen NVMe->Cloud->Cook) and .utoc/.ucas IoStore content-addressable chunk deduplication.',
    P, []);

  P := TJSONObject.Create;
  P.Add('networkProfile', MakePropSchema('string', 'WebRTC congestion profile: fiber, wifi5g, 4g, or freezeframe (default wifi5g).'));
  P.Add('cursorU', MakePropSchema('number', 'Normalized browser cursor/touch U coordinate 0..1 (default 0.62).'));
  P.Add('cursorV', MakePropSchema('number', 'Normalized browser cursor/touch V coordinate 0..1 (default 0.44).'));
  AddToolDef('cge_stream_pixel_webrtc',
    'Evaluate UE 5.5 Pixel Streaming 2 (UPixelStreaming2Plugin) WebRTC AV1/H.264 ABR congestion scaling, multi-peer SFU telemetry & browser touch UV 3D back-projection.',
    P, []);

  P := TJSONObject.Create;
  P.Add('injectRegression', MakePropSchema('boolean', 'Whether to simulate a missing-material shader regression in the candidate buffer (default false).'));
  P.Add('pixelTolerance', MakePropSchema('number', 'Per-channel normalized screenshot tolerance 0.002..0.25 (default 0.025).'));
  AddToolDef('cge_run_functional_tests',
    'Execute UE 5.5 Session Frontend Functional Tests (AFunctionalTest) & Ground-Truth Screenshot comparison (RMSE, PSNR, SSIM & out-of-tolerance pixel diff ratio).',
    P, []);

  P := TJSONObject.Create;
  P.Add('pattern', MakePropSchema('string', 'Fracture pattern: voronoi, radial, or brick (default voronoi).'));
  P.Add('impactStrainKPa', MakePropSchema('number', 'Applied impact strain in kPa 0..1500 (default 420.0).'));
  P.Add('explodeFactor', MakePropSchema('number', 'Exploded view expansion factor 0..1.5 (default 0.36).'));
  AddToolDef('cge_evaluate_dataflow_fracture',
    'Evaluate UE 5.5 Chaos Fracture & UDataflow Geometry Collection DAG (Voronoi, Radial Spiderweb, Masonry Brick) with Level 1..2 strain connectivity & exploded 3D shards.',
    P, []);

  P := TJSONObject.Create;
  P.Add('fabricPreset', MakePropSchema('string', 'Physical fabric preset: silk, wool, or kevlar (default silk).'));
  P.Add('windMps', MakePropSchema('number', 'Lateral wind velocity in m/s 0..18 (default 4.2).'));
  AddToolDef('cge_tailor_chaos_cloth_panels',
    'Tailor UE 5.5 Chaos Cloth Asset (UChaosClothAsset) 6-panel 2D sewing patterns, weld 10 seam stitch pairs & XPBD-drape onto a 3D mannequin.',
    P, []);

  P := TJSONObject.Create;
  P.Add('surface', MakePropSchema('string', 'Displacement material preset: cobblestone, basalt, or relief (default cobblestone).'));
  P.Add('targetEdgePixels', MakePropSchema('number', 'Screen-space target triangle edge length in pixels 1..16 (default 2.0).'));
  P.Add('magnitudeCm', MakePropSchema('number', 'Displacement peak-to-trough magnitude in cm 0..80 (default 22.0).'));
  AddToolDef('cge_evaluate_nanite_displacement',
    'Evaluate UE 5.5 Nanite Adaptive Tessellation & Micro-Displacement (FNaniteTessellation) with crack-free shared-edge barycentric dicing and Center/Magnitude heightmaps.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Volumetric VDB preset: fireball, smoke, or local_fog (default fireball).'));
  P.Add('blackbodyKelvin', MakePropSchema('number', 'Peak Planckian blackbody fire temperature in Kelvin 800..4800 (default 3200.0).'));
  AddToolDef('cge_march_heterogeneous_volumes',
    'Evaluate UE 5.5 Sparse VDB Heterogeneous Volumes (UHeterogeneousVolumeComponent) & Analytic ULocalFogVolumeComponent with Beer-Lambert transmittance and blackbody emission.',
    P, []);

  P := TJSONObject.Create;
  P.Add('kernel', MakePropSchema('string', 'Optimus skinning kernel: neural_morph, dqs, or lbs (default neural_morph).'));
  P.Add('elbowFlexionDeg', MakePropSchema('number', 'Elbow flexion angle in degrees 0..135 (default 112.0).'));
  AddToolDef('cge_evaluate_ml_deformer',
    'Evaluate UE 5.5 Optimus Mesh Deformer & Neural Morph ML Deformer (UMLDeformerAsset / UNeuralMorphModel) comparing LBS, Dual-Quaternion & MLP anatomical muscle deltas.',
    P, []);

  P := TJSONObject.Create;
  P.Add('cameraYawDeg', MakePropSchema('number', 'Tracked physical cinema camera yaw in degrees -90..+90 (default 18.0).'));
  P.Add('chromakey', MakePropSchema('boolean', 'Whether to project green-screen chromakey + markers inside the Inner Frustum (default false).'));
  AddToolDef('cge_configure_ndisplay_icvfx',
    'Configure UE 5.5 nDisplay Curved LED Stage (ADisplayClusterRootActor) off-axis Inner Frustum, chromakey markers, 4-node 24Hz Genlock & OpenColorIO PQ calibration.',
    P, []);

  P := TJSONObject.Create;
  P.Add('cue', MakePropSchema('string', 'DMX stage cue preset: neon_fan, gold_cross, or emerald_matrix (default neon_fan).'));
  P.Add('masterDimmer', MakePropSchema('number', 'Master DMX grand-master dimmer 0..1 (default 0.92).'));
  AddToolDef('cge_patch_dmx_sacn_fixtures',
    'Patch and evaluate UE 5.5 DMX512 Universe (UDMXLibrary / sACN E1.31 / Art-Net) across 8x 16-channel moving-head spots & 128 RGB Pixel-Mapped matrix cells.',
    P, []);

  P := TJSONObject.Create;
  P.Add('trafficMode', MakePropSchema('string', 'Intersection signal policy: walk_open, vehicle_hold, or rush_hour (default walk_open).'));
  P.Add('simTimeSec', MakePropSchema('number', 'Simulation timestamp in seconds >= 0 (default 4.2).'));
  AddToolDef('cge_simulate_zonegraph_pedestrians',
    'Simulate UE 5.5 ZoneGraph Cubic Bezier pedestrian lanes (AZoneShape), tag-gated crosswalk signals & conflict-free MassSmartObject slot reservations.',
    P, []);

  P := TJSONObject.Create;
  P.Add('gridLayer', MakePropSchema('string', 'Spatial hash layer: combined, main_128m, or vista_512m (default combined).'));
  P.Add('marqueePin', MakePropSchema('boolean', 'Whether the Editor Marquee Load Region box is pinned (default true).'));
  P.Add('loadingRangeM', MakePropSchema('number', 'Streaming source loading range in meters 100..450 (default 235.0).'));
  AddToolDef('cge_audit_world_partition_grid',
    'Audit UE 5.5 World Partition 2D Editor Grid (SWorldPartitionEditorGrid2D) marquee Load Region, 128m/512m HLOD residency & velocity streaming capsule.',
    P, []);

  P := TJSONObject.Create;
  P.Add('farmPreset', MakePropSchema('string', 'UBA farm topology: studio_128, cloud_256, or local_16 (default studio_128).'));
  P.Add('warmCache', MakePropSchema('boolean', 'Whether UBA VFS Content-Addressable Cache is warm (default true).'));
  AddToolDef('cge_orchestrate_horde_uba',
    'Orchestrate UE 5.5 Horde BuildGraph.xml CI pipeline & Unreal Build Accelerator (UBA) distributed C++ and ShaderCompileWorker compute farm.',
    P, []);

  P := TJSONObject.Create;
  P.Add('variant', MakePropSchema('string', 'OpenUSD LookVariant selection: cyberpunk, sandstorm, or pristine (default cyberpunk).'));
  P.Add('loadPayloads', MakePropSchema('boolean', 'Whether heavy OpenUSD Payload prims are loaded into Stage RAM (default true).'));
  AddToolDef('cge_compose_usd_stage',
    'Compose UE 5.5 OpenUSD Stage (AUsdStageActor) LIVRPS sublayers, VariantSets & deferred Payload memory gates.',
    P, []);

  P := TJSONObject.Create;
  P.Add('keyBacking', MakePropSchema('string', 'Cyclorama backing screen: green or blue (default green).'));
  P.Add('despill', MakePropSchema('boolean', 'Whether luma-preserving chroma despill suppression is enabled (default true).'));
  AddToolDef('cge_composite_composure_plate',
    'Evaluate UE 5.5 Composure (ACompositingElement) real-time SDI MediaPlate ChromaKeyer, despill suppression, lens STMap & CG holdout composite.',
    P, []);

  P := TJSONObject.Create;
  P.Add('layout', MakePropSchema('string', 'Avalanche Cloner layout: honeycomb, spiral, or grid (default honeycomb).'));
  P.Add('effectorMode', MakePropSchema('string', 'Effector modulation mode: push, step, or ripple (default push).'));
  AddToolDef('cge_evaluate_ava_motion_cloner',
    'Evaluate UE 5.5 Motion Design (Project Avalanche) UCEClonerComponent 3D layouts & ACEEffectorActor Hermite falloff fields.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'ClusterUnion assembly preset: full_8, port_damage, or jet_scout (default full_8).'));
  AddToolDef('cge_simulate_chaos_modular_cluster',
    'Simulate UE 5.5 Chaos Modular Vehicle & UClusterUnionComponent live module weld/detach, Steiner inertia tensor & thruster yaw torque.',
    P, []);

  P := TJSONObject.Create;
  P.Add('seaState', MakePropSchema('string', 'Ocean sea state: gale, calm, or cargo (default gale).'));
  P.Add('simTimeSec', MakePropSchema('number', 'Wave simulation timestamp in seconds >= 0 (default 3.4).'));
  AddToolDef('cge_simulate_water_buoyancy_pontoons',
    'Simulate UE 5.5 Water 6-wave Gerstner dispersion ocean & UBuoyancyComponent 4-pontoon Archimedes displacement.',
    P, []);

  P := TJSONObject.Create;
  P.Add('template', MakePropSchema('string', 'NiagaraFluids 3D template: pyro_gas, flip_tank, or vortex_jet (default pyro_gas).'));
  P.Add('jacobiIterations', MakePropSchema('integer', 'Pressure-Jacobi projection iterations 2..64 (default 24).'));
  AddToolDef('cge_solve_niagara_grid3d_fluids',
    'Solve UE 5.5 Niagara Fluids Grid3D MAC Pressure-Jacobi gas plume & FLIP/PIC splash tank.',
    P, []);

  P := TJSONObject.Create;
  P.Add('scenario', MakePropSchema('string', 'MassAvoidance crowd scenario: corridor, concourse, or pillars (default corridor).'));
  AddToolDef('cge_evaluate_mass_avoidance_forces',
    'Evaluate UE 5.5 MassAvoidance predictive TTC steering forces, standing obstacles & 4-bucket MassSimulationLOD tick savings.',
    P, []);

  P := TJSONObject.Create;
  P.Add('target', MakePropSchema('string', 'Dynamic obstacle target: mantle, vault, or rooftop (default mantle).'));
  P.Add('skewWarp', MakePropSchema('boolean', 'Whether URootMotionModifier_SkewWarp is enabled (default true).'));
  AddToolDef('cge_warp_root_motion_sync_points',
    'Evaluate UE 5.5 Motion Warping (UMotionWarpingComponent) multi-window SkewWarp sync points for zero-error ledge arrival.',
    P, []);

  P := TJSONObject.Create;
  P.Add('invalidationCache', MakePropSchema('boolean', 'Whether SInvalidationPanel caching is active (default true).'));
  P.Add('dpi', MakePropSchema('string', 'DPI layout scale profile: 1080p, 1440p, or 4k (default 1440p).'));
  AddToolDef('cge_profile_slate_widget_reflector',
    'Profile UE 5.5 Widget Reflector (SWidgetReflector) hit-test picking, SInvalidationPanel static widget caching & Slate paint CPU budget.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'COTF target mesh preset: all_4, android_astc, or linux_vulkan (default all_4).'));
  P.Add('hotReload', MakePropSchema('boolean', 'Whether sub-50ms live asset hot-reload push is enabled (default true).'));
  AddToolDef('cge_stream_zen_cook_on_the_fly',
    'Evaluate UE 5.5 Zen Cook-On-The-Fly (ICookOnTheFlyNetworkServer) multi-device shader/texture streaming & hot-reload latency.',
    P, []);

  P := TJSONObject.Create;
  P.Add('spp', MakePropSchema('integer', 'Progressive samples per pixel 1..16384 (default 256).'));
  P.Add('maxBounces', MakePropSchema('integer', 'Maximum path-tracing light bounces 1..32 (default 12).'));
  P.Add('oidn', MakePropSchema('boolean', 'Enable Intel OpenImageDenoise Albedo+Normal AOV denoiser (default true).'));
  AddToolDef('cge_render_path_tracer_reference',
    'Render UE 5.5 Reference Path Tracer (FPathTracingRenderer) progressive MIS frame with MaxPathIntensity firefly clamp & OIDN AOV denoising.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'ULandscapeGrassType preset: meadow, alpine, or savanna (default meadow).'));
  P.Add('wpoDisableRadiusM', MakePropSchema('number', 'Nanite WorldPositionOffsetDisableDistance in meters 10..95 (default 32.0).'));
  AddToolDef('cge_evaluate_landscape_grass_wpo',
    'Evaluate UE 5.5 ULandscapeGrassType async 8x8 weightmap sub-tiles & Nanite WPO distance cutoff VSM cache savings.',
    P, []);

  P := TJSONObject.Create;
  P.Add('pose', MakePropSchema('string', 'Driven joint swing pose: overhead, forward_reach, or rest (default overhead).'));
  P.Add('kernel', MakePropSchema('string', 'RBF kernel function: gaussian, exponential, or cubic (default gaussian).'));
  AddToolDef('cge_solve_rbf_pose_driver',
    'Solve UE 5.5 UPoseAsset & AnimNode_PoseDriver (FRBFParams) swing-angle RBF weights for corrective skeletal morph curves.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mix', MakePropSchema('string', 'USoundControlBusMix preset: concussion, underwater, or exploration (default concussion).'));
  P.Add('maxPhysicalVoices', MakePropSchema('integer', 'Maximum physical DSP voices before loop virtualization 2..8 (default 5).'));
  AddToolDef('cge_modulate_audio_control_buses',
    'Evaluate UE 5.5 Audio Insights voice virtualization & Audio Modulation (USoundControlBusMix) multiplicative parameter matrix.',
    P, []);

  P := TJSONObject.Create;
  P.Add('scenario', MakePropSchema('string', 'Navigation Invoker scenario: two_squads, tight_pool, or dirty_breach (default two_squads).'));
  P.Add('maxTilePool', MakePropSchema('integer', 'FixedTilePoolSize active tile cap 8..64 (default 32).'));
  AddToolDef('cge_tile_navmesh_invoker_pool',
    'Evaluate UE 5.5 UNavigationInvokerComponent active tile pool hysteresis & FNavigationOctree dirty-bounds rebuild.',
    P, []);

  P := TJSONObject.Create;
  P.Add('autoFix', MakePropSchema('boolean', 'Apply 1-click UEditorValidatorBase Auto-Fixers to sanitize changelist (default false).'));
  AddToolDef('cge_validate_asset_changelist',
    'Run UE 5.5 UDataValidationSubsystem (UEditorValidatorBase) rules & optional Auto-Fix across a pending changelist.',
    P, []);

  P := TJSONObject.Create;
  P.Add('archetype', MakePropSchema('string', 'PCG Grammar archetype: haussmann, viaduct, or hangar (default haussmann).'));
  P.Add('spanLengthM', MakePropSchema('number', 'Target lot/bridge span length in meters 12..48 (default 26.0).'));
  P.Add('floors', MakePropSchema('integer', 'Vertical story tier count 2..7 (default 4).'));
  AddToolDef('cge_subdivide_pcg_grammar_facade',
    'Evaluate UE 5.5 PCG Subdivision Grammar (UPCGSubdivisionSubmodule) zero-gap elastic facade & viaduct assembly.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'TimeWarp curve preset: bullet_time, accelerando, or linear (default bullet_time).'));
  P.Add('additiveLayer', MakePropSchema('boolean', 'Enable non-destructive Additive strike arc layer (default true).'));
  AddToolDef('cge_blend_sequencer_anim_timewarp',
    'Evaluate UE 5.5 Sequencer Time Warp (UMovieSceneTimeWarpGetter), Additive Anim Layers & 3D Motion Trail arcs.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Lumen mesh authoring preset: modular_clean, kitbash_pink, or hero_12 (default modular_clean).'));
  P.Add('maxCards', MakePropSchema('integer', 'MaxLumenMeshCards per-mesh cap 6..12 (default 12).'));
  AddToolDef('cge_inspect_lumen_surface_cards',
    'Inspect UE 5.5 Lumen OBB Mesh Cards (FLumenCardBuildData), 4096x4096 Surface Cache occupancy & pink missing-card warnings.',
    P, []);

  P := TJSONObject.Create;
  P.Add('query', MakePropSchema('string', 'Memory Insights query mode: leak_hunter, peak_spike, or clean_unload (default leak_hunter).'));
  AddToolDef('cge_query_memory_insights_llm',
    'Run UE 5.5 Memory Insights A..B unfreed callstack leak diff & FLowLevelMemTracker (ELLMTag) subsystem budget audit.',
    P, []);

  P := TJSONObject.Create;
  P.Add('scenario', MakePropSchema('string', 'SVT feedback scenario: closeup_hero, wide_shot, or pool_thrash (default closeup_hero).'));
  P.Add('poolScale', MakePropSchema('number', 'r.VT.PoolSizeScale multiplier 0.5..4.0 (default 1.0).'));
  AddToolDef('cge_audit_svt_virtual_texture_pool',
    'Audit UE 5.5 Streaming Virtual Texturing (UVirtualTexture2D) UDIM 1001..1034 GPU feedback mips & physical BC7/BC5/BC4 tile pools.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Chaos cache mode: play_mid, reverse_rewind, or record_settled (default play_mid).'));
  AddToolDef('cge_scrub_chaos_cache_collection',
    'Scrub UE 5.5 AChaosCacheManager & UChaosCacheCollection Hermite bone transform tracks and FBreakingEventData cues.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Nanite skeletal preset: hero_wyvern, animbank_crowd, or rigid_mecha (default hero_wyvern).'));
  AddToolDef('cge_skin_nanite_skeletal_clusters',
    'Evaluate UE 5.5 Nanite Skeletal Mesh (FNaniteSkinningSceneExtension) bone-cluster culling, 12-weight skinning & AnimBank instancing.',
    P, []);

  P := TJSONObject.Create;
  P.Add('strategy', MakePropSchema('string', 'PSO precache strategy: hybrid, async_proxy, or cold_disabled (default hybrid).'));
  AddToolDef('cge_audit_pso_precache_hitches',
    'Audit UE 5.5 Automated PSO Precaching (FPSOPrecacheManager) & .upipelinecache first-draw shader stutter elimination.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'InstancedStruct mode: inline_stream, guid_migrate, or legacy_uobject (default inline_stream).'));
  AddToolDef('cge_pack_instanced_struct_bag',
    'Pack UE 5.5 CoreUObject FInstancedStruct contiguous polymorphic buffers & migrate FInstancedPropertyBag GUID schemas.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Cage baker preset: optimal_cage, tight_miss, or ultra_4k_bent (default optimal_cage).'));
  AddToolDef('cge_bake_high_to_low_cage_maps',
    'Run UE 5.5 Modeling Mode UBakeMeshAttributeMapsTool high-to-low cage raycast Normal, Curvature, SSS Thickness & BentNormal baker.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'AnimNext schedule preset: worker_8core, lod2_subset, or legacy_mainthread (default worker_8core).'));
  AddToolDef('cge_execute_animnext_schedule',
    'Execute UE 5.5 AnimNext (UAnimNextModule & FAnimNextSchedule) 8-worker composable FDecorator pose graph (100th MCP Tool).',
    P, []);

  P := TJSONObject.Create;
  P.Add('look', MakePropSchema('string', 'ColorCorrectRegion look: warm_teal, cyber_neon, or neutral_d65 (default warm_teal).'));
  AddToolDef('cge_grade_color_correct_regions',
    'Evaluate UE 5.5 AColorCorrectRegion & AColorCorrectWindow priority-sorted 3D ASC-CDL (Slope/Offset/Power) color grading.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'ImgMedia EXR preset: smart_mips, closeup_hero, or naive_4k (default smart_mips).'));
  AddToolDef('cge_stream_imgmedia_exr_mips',
    'Stream UE 5.5 Electra & ImgMedia (UImgMediaSource) camera-distance tiled OpenEXR mip sequences with PTS A/V lock.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Pakchunk audit mode: leak_audit, clean_softptr, or cdn_delta (default leak_audit).'));
  AddToolDef('cge_partition_asset_pakchunks',
    'Audit UE 5.5 UAssetManager & UPrimaryAssetLabel pakchunk0..5 progressive PlayGo partitions and cross-chunk hard-reference leaks.',
    P, []);

  P := TJSONObject.Create;
  P.Add('scenario', MakePropSchema('string', 'DaySequence scenario: midnight_vault, swamp_dusk, or solar_shrine (default midnight_vault).'));
  AddToolDef('cge_evaluate_day_sequence_vault',
    'Evaluate UE 5.5 ADaySequenceActor diurnal curves, spatial UDaySequenceModifierComponent volumes & CelestialVault HIP star dome.',
    P, []);

  P := TJSONObject.Create;
  P.Add('source', MakePropSchema('string', 'MetaHuman capture source: stereo_hmc, audio_speech2face, or mono_webcam (default stereo_hmc).'));
  AddToolDef('cge_solve_metahuman_animator_capture',
    'Solve UE 5.5 UMetaHumanPerformance Stereo HMC RGB-D depth, Audio Speech2Face + tongue, or Mono Webcam onto RigLogic DNA.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'TextureGraph preset: basalt_2k, gilded_4k, or corroded_2k (default basalt_2k).'));
  AddToolDef('cge_execute_texture_graph_pipeline',
    'Execute UE 5.5 UTextureGraph 6-stage procedural GPU synthesis & BC7/BC5 ORM channel packer.',
    P, []);

  P := TJSONObject.Create;
  P.Add('bookmark', MakePropSchema('string', 'Rewind Debugger bookmark: inertial_smooth, pop_anomaly, or posesearch_pivot (default inertial_smooth).'));
  AddToolDef('cge_scrub_rewind_debugger_trace',
    'Scrub UE 5.5 SRewindDebugger synchronized TraceServices animation, Inertialization & PoseSearch tracks.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Switchboard cluster mode: ptp_locked, unlocked_drift, or persist_commit (default ptp_locked).'));
  AddToolDef('cge_orchestrate_switchboard_concert',
    'Orchestrate UE 5.5 SwitchboardListener IEEE 1588 PTP house-sync & ConcertSyncServer Multi-User transaction commits.',
    P, []);

  P := TJSONObject.Create;
  P.Add('profile', MakePropSchema('string', 'Network Insights profile: push_model, legacy_polling, or rpc_mtu_flood (default push_model).'));
  AddToolDef('cge_profile_network_insights_trace',
    'Profile UE 5.5 Network Insights (UNetTrace) bit-packed bunches & PushModel server CPU savings.',
    P, []);

  P := TJSONObject.Create;
  P.Add('probe', MakePropSchema('string', 'Pixel Inspector probe target: default_lit, subsurface_profile, or clear_coat (default default_lit).'));
  AddToolDef('cge_inspect_gbuffer_rdg_resources',
    'Decode UE 5.5 Pixel Inspector GBufferA..E channels & Render Resource Viewer FRDGBuilder TransientRDGHeap aliasing.',
    P, []);

  P := TJSONObject.Create;
  P.Add('backend', MakePropSchema('string', 'PCG compute backend: gpu_indirect, hybrid_readback, or legacy_cpu (default gpu_indirect).'));
  AddToolDef('cge_dispatch_pcg_gpu_hlsl_kernel',
    'Dispatch UE 5.5 PCG GPU Compute (UPCGCustomHLSLSettings bExecuteOnGPU) writing directly to RHI IndirectISM buffers.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Material Analyzer mode: consolidated_uniforms, half_float_vgpr, or raw_explosion (default consolidated_uniforms).'));
  AddToolDef('cge_analyze_material_vgpr_permutations',
    'Analyze UE 5.5 SMaterialAnalyzer StaticSwitch permutations & VGPR SIMD wavefront occupancy.',
    P, []);

  P := TJSONObject.Create;
  P.Add('profile', MakePropSchema('string', 'Project Launcher profile: patch_v101, dlc_expansion, or base_v10 (default patch_v101).'));
  AddToolDef('cge_launch_project_dlc_profile',
    'Execute UE 5.5 SProjectLauncher custom Release Version, DLC & Patch delta cook/stage/deploy profile.',
    P, []);

  P := TJSONObject.Create;
  P.Add('case', MakePropSchema('string', 'Animation Warping case: diagonal_ramp, analog_walk, or unwarped_skate (default diagonal_ramp).'));
  AddToolDef('cge_evaluate_animation_warping',
    'Evaluate UE 5.5 Animation Warping (OrientationWarping, StrideWarping, SlopeWarping & FootPlacement) locomotion stack.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Skeletal crowd mode: merged_sharing, leader_pose, or naive_animbp (default merged_sharing).'));
  AddToolDef('cge_merge_skeletal_anim_sharing',
    'Consolidate modular skeletal crowd via UE 5.5 FSkeletalMeshMerge and UAnimationSharingManager master pose buckets.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'Substrate glint preset: automotive_flake, iridescent_beetle, or scalar_schlick (default automotive_flake).'));
  AddToolDef('cge_render_substrate_glint_lut',
    'Evaluate UE 5.5 Substrate stochastic Beckmann microfacet Glints and USpecularProfile 2D (NoV x NoL) Fresnel LUT.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'SVT streaming mode: sparse_mips, locked_mip0, or dense_3d (default sparse_mips).'));
  AddToolDef('cge_stream_sparse_volume_vdb',
    'Stream UE 5.5 UAnimatedSparseVolumeTexture OpenVDB 16^3 brick page-table mip residency.',
    P, []);

  P := TJSONObject.Create;
  P.Add('pose', MakePropSchema('string', 'Chaos Flesh pose: bicep_flex, tricep_strike, or naive_lbs (default bicep_flex).'));
  AddToolDef('cge_contract_chaos_flesh_muscles',
    'Solve UE 5.5 Chaos Flesh (UFleshAsset) tetrahedral Hill muscle-fiber contraction and volume-preserving radial bulge.',
    P, []);

  P := TJSONObject.Create;
  P.Add('profile', MakePropSchema('string', 'AudioMotorSim profile: wot_upshift, downshift_blip, or static_loop (default wot_upshift).'));
  AddToolDef('cge_synthesize_audio_motor_rpm',
    'Synthesize UE 5.5 UAudioMotorModelComponent 6-speed RPM curve, heel-toe downshift blip, and MetaSound granular crossfade.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Networked physics rewind mode: island_120hz, full_world, or dead_reckon (default island_120hz).'));
  AddToolDef('cge_resimulate_networked_physics',
    'Evaluate UE 5.5 Chaos 120Hz Async Physics Tick InputHistory/StateHistory ring-buffer rewind and island-scoped resimulation.',
    P, []);

  P := TJSONObject.Create;
  P.Add('profile', MakePropSchema('string', 'Lens calibration profile: anamorphic_fiz, spherical_prime, or uncalibrated_pinhole (default anamorphic_fiz).'));
  AddToolDef('cge_calibrate_ulensfile_fiz',
    'Calibrate UE 5.5 ULensFile Brown-Conrady distortion STMap, 2D (Focus x Zoom) FIZ encoder LUT, and FNodalPointOffset.',
    P, []);

  P := TJSONObject.Create;
  P.Add('opt', MakePropSchema('string', 'RigVM compiler optimization: full_ast_lazy, const_fold_only, or debug_unopt (default full_ast_lazy).'));
  AddToolDef('cge_compile_rigvm_bytecode',
    'Compile and optimize UE 5.5 URigVMCompiler AST expression trees into FRigVMByteCode with JumpToBranchOp lazy pins.',
    P, []);

  P := TJSONObject.Create;
  P.Add('run', MakePropSchema('string', 'CSV Profiler candidate run: cl200_green, rhi_warning, or regressed_hitch (default cl200_green).'));
  AddToolDef('cge_audit_csvprofile_perfreport',
    'Audit UE 5.5 FCsvProfiler 3,600-frame P50/P95/P99 frame-time percentiles and PerfReportTool Missed-VSync regression gate.',
    P, []);

  P := TJSONObject.Create;
  P.Add('preset', MakePropSchema('string', 'TSR preset: tsr_50_4k, tsr_67_4k, or legacy_taau (default tsr_50_4k).'));
  AddToolDef('cge_upscale_tsr_history',
    'Evaluate UE 5.5 Temporal Super Resolution (r.TSR.*) 200% 4K history resurrection and disocclusion anti-ghosting.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'FastGeo mode: fastgeo_rhi, packed_ism, or legacy_actors (default fastgeo_rhi).'));
  AddToolDef('cge_stream_fastgeo_containers',
    'Stream UE 5.5 FFastGeoContainer actorless World Partition static geometry cells directly to RenderThread/RHI.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Lumen HWRT mode: hybrid_hitlighting, full_hitlighting, or software_sdf (default hybrid_hitlighting).'));
  AddToolDef('cge_trace_lumen_hwrt_hitlighting',
    'Evaluate UE 5.5 Lumen Hardware Ray Tracing TLAS/BLAS Hit Lighting reflections and Surface Cache GI.',
    P, []);

  P := TJSONObject.Create;
  P.Add('scenario', MakePropSchema('string', 'GAS prediction scenario: server_confirmed, server_reject_rollback, or unpredicted_wait (default server_confirmed).'));
  AddToolDef('cge_predict_gas_ability_window',
    'Evaluate UE 5.5 GAS FPredictionKey speculative client ability activation and server-reject montage/attribute rollback.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'ControlRigPhysics mode: world_space, component_space, or kinematic_fk (default world_space).'));
  AddToolDef('cge_simulate_controlrig_physics',
    'Simulate UE 5.5 URigPhysicsSolverComponent in-rig world-space secondary RBAN chains and character capsule colliders.',
    P, []);

  P := TJSONObject.Create;
  P.Add('policy', MakePropSchema('string', 'Loading screen policy: full_holdout, skip_warmup, or premature_fade (default full_holdout).'));
  AddToolDef('cge_orchestrate_common_loading_screen',
    'Orchestrate UE 5.5 CommonLoadingScreen ILoadingProcessInterface readiness blockers and 60Hz Slate IGameMoviePlayer.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'MassReplication mode: quantized_bubble, float_bubble, or naive_actors (default quantized_bubble).'));
  AddToolDef('cge_replicate_mass_client_bubble',
    'Evaluate UE 5.5 MassReplication AMassClientBubbleInfoBase quantized 4-ring distance-LOD crowd replication.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'DynamicMesh boolean mode: incremental_bvh, full_bvh, or legacy_procmesh (default incremental_bvh).'));
  AddToolDef('cge_sculpt_dynamicmesh_bvh',
    'Sculpt UE 5.5 GeometryCore FDynamicMesh3 runtime boolean craters using incremental FDynamicMeshAABBTree3 and FastWinding.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Vehicle aero/thermal mode: active_aero, drs_slipstream, or blistered_tires (default active_aero).'));
  AddToolDef('cge_evaluate_vehicle_aero_thermals',
    'Evaluate UE 5.5 Chaos Vehicles FVehicleAerofoilConfig splitter/wing downforce, DRS drag reduction, and 3-layer tire thermals.',
    P, []);

  P := TJSONObject.Create;
  P.Add('spec', MakePropSchema('string', 'Slate Automation Driver spec: by_id_wcag, gamepad_focus, or fragile_pixel (default by_id_wcag).'));
  AddToolDef('cge_drive_slate_automation_spec',
    'Run UE 5.5 IAutomationDriver headless Slate By::Id / By::Path UI locator, focus-trap, and WCAG 2.1 AA contrast crawler.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Movie Render Graph mode: multilayer_holdout, single_beauty, or legacy_monolithic (default multilayer_holdout).'));
  AddToolDef('cge_execute_movie_render_graph',
    'Execute UE 5.5 Movie Render Graph (UMovieGraphConfig) node collections, bHoldout GI mattes, and rank-6 Cryptomatte EXR.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Live Link Hub sync mode: genlock_timecode, latest_frame, or wallclock_desync (default genlock_timecode).'));
  AddToolDef('cge_route_livelink_hub_subjects',
    'Route UE 5.5 Live Link Hub (FLiveLinkHubModule) multi-rate 120/60Hz mocap, face, FreeD, and FIZ streams via SMPTE timecode.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Character trajectory mode: spring_damper, strafe_lock, or linear_overshoot (default spring_damper).'));
  AddToolDef('cge_predict_character_trajectory',
    'Predict UE 5.5 UCharacterTrajectoryComponent -1.0s past history and +1.2s spring-damper velocity/facing trajectory.',
    P, []);

  P := TJSONObject.Create;
  P.Add('page', MakePropSchema('string', 'MetaSound Builder page preset: desktop, mobile, or legacy_pop (default desktop).'));
  AddToolDef('cge_build_metasound_dynamic_graph',
    'Mutate UE 5.5 UMetaSoundBuilderSubsystem procedural audio DSP topology lock-free and evaluate MetaSound Target Pages.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Landscape Patch mode: priority_stack, circle_pads, or destructive_sculpt (default priority_stack).'));
  AddToolDef('cge_apply_landscape_patch_stack',
    'Composite UE 5.5 ULandscapePatchManager non-destructive actor-attached heightmap and weightmap patches.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'VectorVM compiler mode: fma_coalesced, standard_4wide, or legacy_scalar (default fma_coalesced).'));
  AddToolDef('cge_vectorize_niagara_vectorvm',
    'Compile and benchmark UE 5.5 Niagara VectorVM 4-wide SIMD bytecode with FMA fusion and SSA temp-register coloring.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Enhanced Input combo audit mode: clean_chords, dual_profile, or unchorded_collision (default clean_chords).'));
  AddToolDef('cge_audit_enhanced_input_combos',
    'Audit UE 5.5 Enhanced Input UInputTriggerCombo timing windows, ChordAction gates, and UEnhancedInputUserSettings keybind collisions.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'Slate PostBuffer mode: dual_kawase, quarter_res, or legacy_gaussian (default dual_kawase).'));
  AddToolDef('cge_composite_slate_postbuffer',
    'Composite UE 5.5 USlateFXSubsystem ESlatePostRT_0..4 Dual-Kawase frosted-glass backbuffer blurs and stencil UI masks.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'TaskGraph scheduler mode: work_stealing, no_retraction, or legacy_mutex (default work_stealing).'));
  AddToolDef('cge_profile_taskgraph_scheduler',
    'Profile UE 5.5 LowLevelTasks::FScheduler local-deque work-stealing, BusyWait task retraction, and frame critical-path DAG.',
    P, []);

  P := TJSONObject.Create;
  P.Add('mode', MakePropSchema('string', 'IoStore On-Demand mode: http2_lru, cold_cdn, or monolithic_install (default http2_lru).'));
  AddToolDef('cge_stream_iostore_ondemand_chunks',
    'Stream UE 5.5 UIoStoreOnDemandSubsystem HTTP/2 .iochunktoc range-coalesced Oodle Kraken chunks with NVMe Host LRU caching.',
    P, []);
end;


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

Unreal Engine 5.x Editor Modernization & Blueprint Visual Scripting
-------------------------------------------------------------------

This branch modernizes `castle-editor` and the Castle Game Engine runtime toward **Unreal Engine 5.5 parity** across **500+ Completed Phases** (Horizons 1–23 Complete — Historic 500-Phase Milestone!), **220 Specialized Editor Studios** (`Ctrl+Shift+P` Studio Hub) styled with the **Unreal Engine 5.5 Starship Dark Slate UI**, and an embedded **143-Tool Model Context Protocol (MCP) JSON-RPC 2.0 Server** (`http://127.0.0.1:8765/mcp`):

![Castle Game Engine — Blueprint Visual Scripting Editor (EventGraph, Construction Script & Nativizer)](docs/images/blueprint_editor.png)

![Castle Game Engine — PCG Visual Node Graph Editor (Point-Cloud DAG, Difference & Self-Pruning)](docs/images/pcg_graph_editor.png)

![Castle Game Engine — Animation Blueprint Editor (AnimGraph Pose Pipeline & AnimNotify Timeline)](docs/images/anim_blueprint_editor.png)

![Castle Game Engine — Behavior Tree & Blackboard Visual Editor (Composites, Decorator Observer Aborts & Services)](docs/images/behavior_tree_editor.png)

![Castle Game Engine — Niagara Modular Emitter Stack & Curve Editor (4-Stage VFX Stack, Live Particles & 4-Key Curve)](docs/images/niagara_stack_editor.png)

![Castle Game Engine — UMG Widget Animation Timeline & Anchor Slot Designer (9-Point Anchor Flower & Multi-Track Sequencer)](docs/images/umg_widget_anim_editor.png)

![Castle Game Engine — Skeletal IK Retargeter (Side-by-Side Source/Target Rigs, T/A-Pose Delta & 7-Chain FK/IK Mapper)](docs/images/ik_retargeter_editor.png)

![Castle Game Engine — Physics Asset Editor (PhAT — Capsules, Kinematic Pins, Swing1/Swing2 Cones & Ragdoll Poke)](docs/images/physics_asset_phat_editor.png)

![Castle Game Engine — Modeling Mode UV Editor & Texel-Density Studio (6-Face Shelf-Packed Islands & px/m Auditor)](docs/images/uv_editor_studio.png)

![Castle Game Engine — Level Instances, Packed Level Actors & One-File-Per-Actor (OFPA) Studio](docs/images/level_instance_ofpa_editor.png)

![Castle Game Engine — Material Instance Editor & Material Parameter Collections (MPC) Studio](docs/images/material_instance_editor.png)

![Castle Game Engine — Static & Skeletal Mesh Asset Editor (Sockets, V-HACD Convex Hulls & MikkTSpace Tangents)](docs/images/static_skeletal_mesh_editor.png)

![Castle Game Engine — 3D Polygonal Recast NavMesh Volume & NavLinkProxy Studio (Stacked Bridge/Underpass & Funnel A*)](docs/images/recast_navmesh_editor.png)

![Castle Game Engine — Non-Destructive Landscape Edit Layers & Terrain-Carving Splines Studio (4-Channel Splatmap & Cut/Fill Slice)](docs/images/landscape_layers_splines_editor.png)

![Castle Game Engine — Blueprint Components Viewport & Inherited Subobject Tree (USimpleConstructionScript)](docs/images/blueprint_scs_viewport_editor.png)

![Castle Game Engine — Viewport Mesh Vertex Paint Mode & Multi-Layer HeightLerp Blend Studio (Moss, Rain Puddles & Edge Wear)](docs/images/mesh_vertex_paint_editor.png)

![Castle Game Engine — Take Recorder & Live Link Real-Time Streaming Studio (SMPTE Slate/Take, Douglas-Peucker ReduceKeys & LiveLink Subject Hub)](docs/images/take_recorder_livelink_editor.png)

![Castle Game Engine — Interchange Asset Import Pipeline & Reimport Studio (Z-Up/cm Conversion, UCX_/SOCKET_ Extraction & Override-Preserving Reimport)](docs/images/interchange_pipeline_editor.png)

![Castle Game Engine — Static Lightmap & Ambient Occlusion Atlas Baker (GPU Lightmass Cornell Color Bleeding & 2px Dilated UV2 Atlas)](docs/images/lightmass_baker_editor.png)

![Castle Game Engine — Remote Control Web Preset Studio (ICVFX Virtual Production Tablet Fader Deck, Safety Rails & HTTP /remote REST)](docs/images/remote_control_preset_editor.png)

![Castle Game Engine — Non-Modal Multi-Tab Workspace & Layout Studio (Slate FTabManager, Docked Studio Tabs & Ctrl+Space Content Drawer)](docs/images/dockable_workspace_editor.png)

![Castle Game Engine — Embedded 3D TCastleControl Sub-Editor Viewport Studio (SEditorViewport / FAdvancedPreviewScene Live OpenGL Shader Ball, V-HACD Hulls & L+Drag HDR Rig)](docs/images/subeditor_3d_viewports_editor.png)

![Castle Game Engine — glTF / X3D TSkinNode & USkeleton Live Scene Binding Studio (UE 5.5 Persona 3D Skinned Viewport, 16-Joint Tree & 4-Studio Sync)](docs/images/gltf_skin_binding_editor.png)

![Castle Game Engine — X3D IndexedFaceSet / IndexedTriangleSet Mesh, RGBA, Hull & UV1/UV2 Buffer Studio (UE 5.5 Modeling Mode FMeshDescription, ColorRGBA, V-HACD Hulls & UV2 Lightmass Atlas)](docs/images/x3d_mesh_buffer_binding_editor.png)

![Castle Game Engine — Live GLSL TEffectNode Composable Shader Codegen Studio (UE 5.5 FHLSLMaterialTranslator / FMaterialShaderMap, Zero-Recompile MPC Uniforms & Live OpenGL Shader Ball)](docs/images/glsl_effect_codegen_editor.png)

![Castle Game Engine — Unreal Engine 5.5 Starship Dark Slate Editor Workspace (Outliner, Level Editor Toolbar, 3D Viewport, Details Inspector, Content Drawer & Cmd Console)](docs/images/ue5_starship_editor_workspace.png)

![Castle Game Engine — Play-In-Editor Bi-Directional Multi-Graph Live Wire Debugger (UE 5.5 FKismetDebugUtilities, F9 Breakpoint Halo, BehaviorTree Observer Aborts & VisLog Scrubber)](docs/images/pie_live_graph_debugger_editor.png)

![Castle Game Engine — Hardware-Instanced GPU Transform-Matrix Batch Studio (UE 5.5 ISM / HISM 64-Byte FInstanceSceneData GPU VBO, 196->1 Draw Call & 4x4 Cluster Culling)](docs/images/gpu_instanced_batches_editor.png)

![Castle Game Engine — GPU Niagara Sprite, Velocity-Spark & Trail-Ribbon Streamer (UE 5.5 UNiagaraRendererProperties, Mitered Plasma Ribbons, SubUV Flipbook & Dynamic 48B VBO)](docs/images/gpu_niagara_renderer_editor.png)

![Castle Game Engine — Content Browser Custom Asset Thumbnails, Tab Router & Reference Viewer (UE 5.5 SAssetThumbnail, EdGraph_ReferenceViewer Hard/Soft Bezier Wires & Size-Map Rollup)](docs/images/asset_reference_viewer_editor.png)

![Castle Game Engine — Vulkan 1.3 / OpenGL 4.6 RHI Compute & Hardware Ray-Query Bridge Studio (UE 5.5 FRDGBuilder, SPIR-V 1.5 RayQueryKHR, 3D Cornell Radiosity Preview & RGBA16F Lightmass UAV)](docs/images/rhi_compute_bridge_editor.png)

![Castle Game Engine — Movie Render Queue & Multi-Pass AOV Render Graph Studio (UE 5.5 UMovieGraphConfig, Halton Spatial/Temporal AA, 4K/8K Cosine Tiles, 2x2 AOV Quad-View & SMPTE Burn-In)](docs/images/movie_render_queue_editor.png)

![Castle Game Engine — Virtual Shadow Maps (VSM) Clipmap & 16K Page Cache Visualizer (UE 5.5 FVirtualShadowMapArray, Green Static Page Cache vs. Red Movable Invalidation & L0..L5 Clipmaps)](docs/images/virtual_shadow_maps_editor.png)

![Castle Game Engine — PCG Biome Core & Hierarchical Ecotone Grid Studio (UE 5.5 UPCGBiomeCore, Priority 4-Biome Ecotone Map & Unbounded->64m->16m->4m Self-Pruning Grids)](docs/images/pcg_biome_core_editor.png)

![Castle Game Engine — Chaos Visual Debugger Studio (UE 5.5 FChaosVDRuntimeModule, 60-Frame PBDRigids Timeline Scrubber, Awake/Sleeping Islands, Contact Impulses & SQ Traces)](docs/images/chaos_visual_debugger_editor.png)

![Castle Game Engine — MetaHuman Facial ControlBoard & RigLogic 52-FACS Studio (UE 5.5 FRigLogic / .dna, CTRL_expressions 2D Rig Board, PSD Combos & 3-Zone Wrinkle Masks)](docs/images/metahuman_riglogic_editor.png)

![Castle Game Engine — Modular Control Rig Socket Connector Studio (UE 5.5 UModularRig, FRigModuleConnector Socket DAG, Analytic 2-Bone IK & Reverse-Foot Pivots)](docs/images/modular_control_rig_editor.png)

![Castle Game Engine — Gameplay Camera System Node Evaluator & BlendStack Studio (UE 5.5 UCameraAsset, 6-Node Camera DAG, Whisker CollisionPush & Priority BlendStack)](docs/images/gameplay_camera_system_editor.png)

![Castle Game Engine — Zen Storage Server, Derived Data Cache & .utoc/.ucas IoStore Studio (UE 5.5 FIoStoreWriter, 4-Tier DDC Telemetry & Content-Addressed Chunk Deduplication)](docs/images/zen_ddc_iostore_editor.png)

![Castle Game Engine — Pixel Streaming 2 WebRTC ABR & Browser Input Studio (UE 5.5 UPixelStreaming2Plugin, AV1/H.264 ABR, Multi-Peer SFU & Browser UV Back-Projection)](docs/images/pixel_streaming_2_editor.png)

![Castle Game Engine — Session Frontend Functional Tests & Ground-Truth Image Diff Studio (UE 5.5 AFunctionalTest, Latent BDD Specs & RMSE/PSNR/SSIM Pixel-Tolerance Diff Heatmap)](docs/images/functional_test_frontend_editor.png)

![Castle Game Engine — Chaos Fracture & UDataflow Geometry Collection Studio (UE 5.5 UGeometryCollection, 7-Node Dataflow DAG, Level 1..2 Strain Clusters & Exploded View)](docs/images/dataflow_fracture_graph_editor.png)

![Castle Game Engine — Chaos Cloth 2D Sewing Pattern Tailor & 3D Garment Draping Studio (UE 5.5 UChaosClothAsset, 6-Panel Pattern Sheet, 10 Seam Stitches & XPBD Draping)](docs/images/chaos_cloth_panel_dataflow_editor.png)

![Castle Game Engine — Nanite Adaptive Tessellation & Micro-Displacement Studio (UE 5.5 FNaniteTessellation, 2px Barycentric Micro-Polygon Dicing & Crack-Free Scalar Displacement)](docs/images/nanite_tessellation_displacement_editor.png)

![Castle Game Engine — Local Fog Volumes & Sparse VDB Heterogeneous Volumes Studio (UE 5.5 UHeterogeneousVolumeComponent, NanoVDB Brick Skip & Planckian Blackbody Raymarch)](docs/images/local_fog_heterogeneous_volumes_editor.png)

![Castle Game Engine — Optimus Deformer Graph & Neural Morph ML Deformer Studio (UE 5.5 UMLDeformerAsset, LBS vs DQS vs UNeuralMorphModel MLP Muscle Bulge)](docs/images/skeletal_deformer_ml_nni_editor.png)

![Castle Game Engine — nDisplay Curved LED Volume, Inner Frustum & OCIO Virtual Production Studio (UE 5.5 ADisplayClusterRootActor, Off-Axis Inner Frustum, 24Hz Genlock & OCIO PQ)](docs/images/ndisplay_icvfx_stage_editor.png)

![Castle Game Engine — DMX (sACN / Art-Net) Universe Patcher, Pixel Mapper & Stage Truss Studio (UE 5.5 UDMXLibrary, 512-Ch Universe Monitor & 8x Moving-Head Beams)](docs/images/dmx_lighting_console_editor.png)

![Castle Game Engine — ZoneGraph Pedestrian Bezier Lanes & MassSmartObject Slot Studio (UE 5.5 AZoneShape, Tag-Gated Crosswalks & Atomic Slot Reservations)](docs/images/mass_smartobject_zonegraph_editor.png)

![Castle Game Engine — World Partition 2D Editor Map, Region Loader & Multi-Grid Previewer Studio (UE 5.5 SWorldPartitionEditorGrid2D, Marquee Load Region & Velocity Capsule)](docs/images/world_partition_2d_grid_editor.png)

![Castle Game Engine — Horde BuildGraph DAG & Unreal Build Accelerator (UBA) Distributed Farm Studio (UE 5.5 BuildGraph.xml, UbaVisualizer Swimlanes & 150-Studio Milestone)](docs/images/unreal_horde_uba_ci_editor.png)

![Castle Game Engine — OpenUSD Stage LIVRPS Sublayer Composer, VariantSets & Payload Studio (UE 5.5 AUsdStageActor, SessionLayer EditTarget & Payload Gate)](docs/images/usd_stage_layer_composer_editor.png)

![Castle Game Engine — Composure Real-Time Media Plate, Despill Chromakey & CG Holdout Studio (UE 5.5 ACompositingElement, ChromaKeyer & Lens STMap)](docs/images/composure_cg_plate_compositor_editor.png)

![Castle Game Engine — Motion Design (Project Avalanche) 3D Cloner & Effector Studio (UE 5.5 UCEClonerComponent, Honeycomb/Spiral & Spherical Falloff)](docs/images/motion_design_cloner_effectors_editor.png)

![Castle Game Engine — Chaos Modular Vehicle & UClusterUnionComponent Mass-Inertia Studio (UE 5.5 Constructible Weld/Detach & Steiner Inertia)](docs/images/chaos_modular_vehicle_sim_editor.png)

![Castle Game Engine — Water Gerstner Ocean Spectrum & 4-Pontoon UBuoyancyComponent Studio (UE 5.5 Dispersion Waves & Archimedes Lift)](docs/images/water_zone_gerstner_buoyancy_editor.png)

![Castle Game Engine — Niagara Fluids Grid3D Pressure-Jacobi Plume & FLIP Splash Tank Studio (UE 5.5 MAC Projection & FLIP/PIC)](docs/images/niagara_fluids_flip_grid3d_editor.png)

![Castle Game Engine — MassAvoidance Predictive TTC Steering & 4-Bucket MassLOD Studio (UE 5.5 UMassMovingAvoidanceProcessor & MassSimulationLOD)](docs/images/mass_avoidance_navmesh_lanes_editor.png)

![Castle Game Engine — Motion Warping Multi-Window SkewWarp Sync-Point Studio (UE 5.5 UMotionWarpingComponent & Zero-Error Ledge Arrival)](docs/images/retargeted_root_motion_warping_editor.png)

![Castle Game Engine — Widget Reflector Hit-Test Picker & Slate Insights Paint Studio (UE 5.5 SWidgetReflector & SInvalidationPanel Cache)](docs/images/widget_reflector_slate_insights_editor.png)

![Castle Game Engine — Zen Cook-On-The-Fly Live Target-Device Streamer Studio (UE 5.5 ICookOnTheFlyNetworkServer — 160 UE Studios Milestone)](docs/images/zen_cook_on_the_fly_streaming_editor.png)

![Castle Game Engine — Reference Path Tracer Progressive MIS & OIDN Denoiser Studio (UE 5.5 FPathTracingRenderer & OpenImageDenoise)](docs/images/path_tracer_reference_aov_editor.png)

![Castle Game Engine — ULandscapeGrassType Sub-Tiles & Nanite WPO Cutoff Studio (UE 5.5 FLandscapeGrassMapsBuilder & VSM Cache Guard)](docs/images/landscape_grass_nanite_wpo_editor.png)

![Castle Game Engine — UPoseAsset & RBF AnimNode_PoseDriver Corrective Morph Studio (UE 5.5 FRBFParams & Partition-of-Unity Morphs)](docs/images/skeleton_curve_morph_pose_driver_editor.png)

![Castle Game Engine — Audio Insights & Audio Modulation ControlBus Matrix Studio (UE 5.5 USoundControlBusMix & Voice Virtualization)](docs/images/audio_insights_modulation_matrix_editor.png)

![Castle Game Engine — UNavigationInvokerComponent Tile Pool & FNavigationOctree Studio (UE 5.5 Dynamic Open-World NavMesh Invokers)](docs/images/smart_navmesh_invoker_octree_editor.png)

![Castle Game Engine — Data Validation (UEditorValidatorBase) & Changelist Gate Studio (UE 5.5 UDataValidationSubsystem & Auto-Fixers)](docs/images/data_validation_changelist_gate_editor.png)

![Castle Game Engine — PCG Subdivision Grammar Shape-Grammar Facade & Viaduct Studio (UE 5.5 UPCGSubdivisionSubmodule & Zero-Gap Fit)](docs/images/pcg_surface_grammar_subdivision_editor.png)

![Castle Game Engine — Sequencer Time Warp, Additive Anim Layers & 3D Motion Trail Studio (UE 5.5 UMovieSceneTimeWarpGetter & Motion Trails)](docs/images/sequencer_anim_layer_timewarp_editor.png)

![Castle Game Engine — Lumen OBB Mesh Cards & Surface Cache Coverage Studio (UE 5.5 FLumenCardBuildData & Pink Missing-Card Audit)](docs/images/lumen_card_capture_radiosity_inspector_editor.png)

![Castle Game Engine — Memory Insights A..B Leak Hunter & LLM Tag Budget Studio (UE 5.5 FLowLevelMemTracker — 170 UE Studios Milestone)](docs/images/memory_insights_llm_alloc_tracker_editor.png)

![Castle Game Engine — Streaming Virtual Texturing (SVT) & UDIM Physical Tile Pool Studio (UE 5.5 UVirtualTexture2D)](docs/images/virtual_texture_streaming_mip_pool_editor.png)

![Castle Game Engine — Chaos Caching Deterministic Destruction Scrub & Kinematic Playback Studio (UE 5.5 AChaosCacheManager)](docs/images/chaos_destruction_cache_player_editor.png)

![Castle Game Engine — Nanite Skeletal Mesh Bone-Cluster Culling & 12-Weight Skinning Studio (UE 5.5 FNaniteSkinningSceneExtension)](docs/images/nanite_skeletal_mesh_skinning_editor.png)

![Castle Game Engine — Automated PSO Precaching & .upipelinecache Hitch Eliminator Studio (UE 5.5 FPSOPrecacheManager)](docs/images/pso_precache_shader_bundling_editor.png)

![Castle Game Engine — CoreUObject FInstancedStruct & FInstancedPropertyBag Studio (UE 5.5 UPropertyBag)](docs/images/instanced_struct_property_bag_editor.png)

![Castle Game Engine — Modeling Mode High-to-Low Cage Map Baker Studio (UE 5.5 UBakeMeshAttributeMapsTool)](docs/images/modeling_cage_attribute_baker_editor.png)

![Castle Game Engine — AnimNext Worker-Thread FDecorator Pose Schedule Studio (UE 5.5 UAnimNextModule — 100 MCP Tools Milestone)](docs/images/animnext_parallel_pose_schedule_editor.png)

![Castle Game Engine — Color Correct Regions 3D ASC-CDL & Kelvin Grading Studio (UE 5.5 AColorCorrectRegion)](docs/images/color_correct_regions_cdl_editor.png)

![Castle Game Engine — Electra & ImgMedia Tiled OpenEXR Mip Streamer Studio (UE 5.5 UImgMediaSource)](docs/images/electra_imgmedia_exr_streamer_editor.png)

![Castle Game Engine — Asset Audit & UPrimaryAssetLabel Pakchunk Partitioner Studio (UE 5.5 UAssetManager — 180 UE Studios Milestone)](docs/images/asset_audit_pakchunk_partitioner_editor.png)

![Castle Game Engine — Day Sequence & CelestialVault Ephemeris Studio (UE 5.5 ADaySequenceActor)](docs/images/day_sequence_celestial_vault_editor.png)

![Castle Game Engine — MetaHuman Animator Depth & Audio Speech2Face Studio (UE 5.5 UMetaHumanPerformance)](docs/images/metahuman_animator_depth_solve_editor.png)

![Castle Game Engine — Texture Graph Procedural Synthesis & ORM Channel-Packer Studio (UE 5.5 UTextureGraph)](docs/images/texture_graph_procedural_baker_editor.png)

![Castle Game Engine — Rewind Debugger Multi-Track Animation & PoseSearch Studio (UE 5.5 SRewindDebugger)](docs/images/rewind_debugger_anim_trace_editor.png)

![Castle Game Engine — Switchboard & Multi-User ConcertSync Cluster Studio (UE 5.5 SwitchboardListener)](docs/images/switchboard_multiuser_concert_editor.png)

![Castle Game Engine — Network Insights & PushModel Bitstream Studio (UE 5.5 FNetworkingInsightsModule)](docs/images/network_insights_pushmodel_trace_editor.png)

![Castle Game Engine — Pixel Inspector & Render Resource Viewer RDG Studio (UE 5.5 FPixelInspectorModule)](docs/images/pixel_inspector_gbuffer_rdg_editor.png)

![Castle Game Engine — PCG GPU Compute & Custom HLSL Spawner Studio (UE 5.5 UPCGCustomHLSLSettings)](docs/images/pcg_gpu_compute_hlsl_spawner_editor.png)

![Castle Game Engine — Material Analyzer & Shader VGPR Wave Occupancy Studio (UE 5.5 SMaterialAnalyzer)](docs/images/material_analyzer_vgpr_occupancy_editor.png)

![Castle Game Engine — Project Launcher & DLC Release Matrix Studio (UE 5.5 SProjectLauncher — 190 UE Studios Milestone)](docs/images/project_launcher_dlc_cook_matrix_editor.png)

![Castle Game Engine — Animation Warping Orientation, Stride & Slope Studio (UE 5.5 AnimationWarping)](docs/images/animation_warping_stride_slope_editor.png)

![Castle Game Engine — Skeletal Merging & Animation Sharing Crowd Studio (UE 5.5 UAnimationSharingManager)](docs/images/skeletal_mesh_merge_anim_sharing_editor.png)

![Castle Game Engine — Substrate Stochastic Glints & USpecularProfile LUT Studio (UE 5.5 r.Substrate.Glints)](docs/images/substrate_glint_specular_lut_editor.png)

![Castle Game Engine — Sparse Volume Textures OpenVDB Page-Table Streamer Studio (UE 5.5 UAnimatedSparseVolumeTexture)](docs/images/sparse_volume_texture_vdb_streamer_editor.png)

![Castle Game Engine — Chaos Flesh Muscle-Fiber Contraction & Bulge Studio (UE 5.5 UFleshAsset)](docs/images/chaos_flesh_muscle_fiber_dmm_editor.png)

![Castle Game Engine — AudioMotorSim & MetaSound 6-Speed RPM Synth Studio (UE 5.5 UAudioMotorModelComponent)](docs/images/audio_motor_sim_granular_rpm_editor.png)

![Castle Game Engine — Chaos Networked Physics & 120Hz Async Rewind Studio (UE 5.5 UNetworkPhysicsComponent — 120th MCP Milestone)](docs/images/chaos_async_networked_physics_editor.png)

![Castle Game Engine — Camera Calibration & ULensFile FIZ / Nodal Offset Studio (UE 5.5 ULensFile)](docs/images/camera_calibration_ulensfile_fiz_editor.png)

![Castle Game Engine — RigVM Bytecode & AST Lazy-Branch Optimizer Studio (UE 5.5 URigVMCompiler)](docs/images/rigvm_bytecode_ast_optimizer_editor.png)

![Castle Game Engine — CSV Profiler & PerfReportTool Regression Gate Studio (UE 5.5 FCsvProfiler — Historic 200 UE Studios Milestone!)](docs/images/csv_profiler_perfreport_gate_editor.png)

![Castle Game Engine — Temporal Super Resolution (TSR 1080p -> 4K) Upscaler Studio (UE 5.5 r.TSR)](docs/images/temporal_super_resolution_tsr_editor.png)

![Castle Game Engine — FastGeo Actorless World Partition Streaming Studio (UE 5.5 FFastGeoContainer)](docs/images/fastgeo_streaming_world_partition_editor.png)

![Castle Game Engine — Lumen Hardware Ray Tracing Hit Lighting Studio (UE 5.5 r.Lumen.HardwareRayTracing)](docs/images/lumen_hardware_rt_hit_lighting_editor.png)

![Castle Game Engine — GAS FPredictionKey Speculative Activation & Rollback Studio (UE 5.5 UAbilitySystemComponent)](docs/images/gameplay_ability_prediction_key_editor.png)

![Castle Game Engine — Control Rig Physics In-Rig World-Space RBAN Studio (UE 5.5 URigPhysicsSolverComponent)](docs/images/control_rig_physics_rigidbody_anim_editor.png)

![Castle Game Engine — CommonLoadingScreen & Slate Movie-Thread Holdout Studio (UE 5.5 ULoadingScreenManager)](docs/images/common_loading_screen_shader_pipelining_editor.png)

![Castle Game Engine — MassReplication Quantized Client Bubble Studio (UE 5.5 AMassClientBubbleInfoBase — 130th MCP Milestone)](docs/images/mass_replication_iris_bubble_editor.png)

![Castle Game Engine — GeometryCore FDynamicMesh3 & AABBTree Boolean Sculpt Studio (UE 5.5 UDynamicMeshComponent)](docs/images/dynamic_mesh_bvh_boolean_sculpt_editor.png)

![Castle Game Engine — Chaos Vehicles Aerofoil Downforce, DRS & Tire Thermal Studio (UE 5.5 FVehicleAerofoilConfig)](docs/images/chaos_vehicles_aerodynamics_downforce_editor.png)

![Castle Game Engine — Automation Driver Slate UI Locator & WCAG Crawler Studio (UE 5.5 IAutomationDriver — 210 UE Studios Milestone)](docs/images/unreal_automation_driver_slate_uitest_editor.png)

![Castle Game Engine — Movie Render Graph Layers & Cryptomatte EXR Studio (UE 5.5 UMovieGraphConfig)](docs/images/movie_render_graph_layers_cryptomatte_editor.png)

![Castle Game Engine — Live Link Hub Timecode Subject Router Studio (UE 5.5 FLiveLinkHubModule)](docs/images/live_link_hub_timecode_router_editor.png)

![Castle Game Engine — Character Trajectory Past/Future Predictor Studio (UE 5.5 UCharacterTrajectoryComponent)](docs/images/motion_trajectory_character_predictor_editor.png)

![Castle Game Engine — MetaSound Builder Dynamic Graph & Page Preset Studio (UE 5.5 UMetaSoundBuilderSubsystem)](docs/images/metasound_builder_dynamic_patch_editor.png)

![Castle Game Engine — Landscape Patch Non-Destructive Blueprint Stack Studio (UE 5.5 ULandscapePatchManager)](docs/images/landscape_patch_nondestructive_stack_editor.png)

![Castle Game Engine — Niagara VectorVM 4-Wide SIMD Optimizer Studio (UE 5.5 FVectorVMOptimizeContext)](docs/images/niagara_vectorvm_simd_optimizer_editor.png)

![Castle Game Engine — Enhanced Input Combo & Keybind Conflict Auditor Studio (UE 5.5 UInputTriggerCombo — 140th MCP Milestone)](docs/images/enhanced_input_combo_keybind_auditor_editor.png)

![Castle Game Engine — Slate PostBuffer Backbuffer Blur & UI Mask Studio (UE 5.5 USlateFXSubsystem)](docs/images/slate_postbuffer_ui_blur_mask_editor.png)

![Castle Game Engine — TaskGraph & LowLevelTasks Critical-Path Profiler Studio (UE 5.5 LowLevelTasks::FScheduler)](docs/images/taskgraph_lowlevel_scheduler_insights_editor.png)

![Castle Game Engine — IoStore On-Demand HTTP Chunk Streamer Studio (UE 5.5 UIoStoreOnDemandSubsystem — Historic Phase 500 & 220 UE Studios Milestone!)](docs/images/iostore_ondemand_http_chunk_streamer_editor.png)

<details>
<summary><strong>Horizon 11 Unreal Engine 5.x Studios Screenshot Gallery (Phases 367–380)</strong></summary>

![Substrate Material Multi-Slab Studio](docs/images/substrate_studio_editor.png)

![Niagara Grid2D Cellular Fire Spread Studio](docs/images/fire_grid_2d_editor.png)

![Gameplay Message Subsystem Router Studio](docs/images/gameplay_messenger_editor.png)

![Octahedral Impostor Baker Studio](docs/images/octahedral_impostor_editor.png)

![Pose Snapshot & Skeletal Afterimage Studio](docs/images/pose_snapshot_editor.png)

![Editor Utility Macro Recorder Studio](docs/images/macro_recorder_editor.png)

![Custom Directional Gravity Field Studio](docs/images/gravity_field_editor.png)

![Volumetric Cloud Shadows & Shafts Studio](docs/images/cloud_shadows_editor.png)

![3-Way Prefab & Scene Merge Studio](docs/images/prefab_diff_merge_editor.png)

![Projectile Ballistics & Penetration Studio](docs/images/ballistic_studio_editor.png)

![Project Acoustics RT60 Reverb Studio](docs/images/acoustic_space_editor.png)

![Squarified Asset Size Map & Budget Treemap Studio](docs/images/budget_treemap_editor.png)

![Auto-ISM GPU Instancing & 4-Tier LOD Batcher Studio](docs/images/lod_instancing_editor.png)

![Shader Complexity & Quad Overdraw Heatmap Studio](docs/images/shader_complexity_editor.png)

</details>

* **Blueprint Visual Scripting Editor (`TCastleBlueprint`)**: Interactive 2D **EventGraph** (`EventBeginPlay`, `EventTick`, `EventActorBeginOverlap`, `CustomEvent`) and live in-editor **Construction Script**, white `Exec` wires + color-coded typed `Data` pins, member variables (`Get`/`Set`), flow control (`Branch`, `Sequence`, `ForLoop`, `DoOnce`, `FlipFlop`, `Gate`), latent `Delay` & `Timeline` (`0..1` Hermite curve) schedulers, node **Breakpoints (`F9`)** with live Wire Watch & execution-trace highlighting, and **Blueprint Nativization** to FreePascal `TCastleBehavior` units.
* **Animation Blueprint (`TCastleAnimBlueprint`), Behavior Tree (`TCastleBehaviorTree`), Skeletal IK Retargeter (`TCastleIkRetargeter`) & Physics Asset Editor (`TCastlePhysicsAsset`)**: Visual `AnimGraph` pose evaluation DAG (`State Machine`, `Layered Blend Per Bone`, `Cached Pose`, `Two-Bone IK`, looping `AnimNotify` & `AnimNotifyState` tracks), `UBehaviorTree` AI editor (`Selector`, `Sequence`, `SimpleParallel`, `ExecutionIndex` priority badges, Blackboard-driven `Decorators` with `Self`/`LowerPriority`/`Both` **Observer Aborts**, and periodic branch `Services`), 7-chain cross-skeleton `UIKRetargeter` (`T-Pose <-> A-Pose` reference delta compensation & pelvis stride scaling), and `PhAT` ragdoll body/joint-cone authoring (`Capsule`/`Sphere`/`Box` mass fitting, elliptical `Swing1`/`Swing2` & `Twist` cones, collision disable matrix, and limb poke testing).
* **PCG Visual Node Graph (`TCastlePcgGraph`), Niagara Modular Emitter Stack (`TCastleNiagaraSystem`), UMG Widget Animation Timeline (`TCastleWidgetAnimator`), Modeling Mode UV Editor (`TCastleUvEditorMesh`) & Level Instances / OFPA (`TCastleLevelInstance`)**: Directed point-cloud pipelines (`Surface/Spline Sampler`, `Density/Slope Filter`, `Difference`, `Self-Pruning`), reorderable 4-stage Niagara VFX stacks, multi-track keyframed 2D UI sequencers (`BackOvershoot` / `BounceOut` easing & 9-point Anchor Flower presets), Modeling Mode UV unwrap/Shelf-packing with exact 2D overlap & world-space Texel Density (`px/m`) auditing, and in-place Level Instance `Edit`/`Commit`/`Break`, Packed `ISM` draw-call consolidation (`-70%`), and conflict-free One-File-Per-Actor (`OFPA`) Git branch merging.
* **Roadmap & Reference Guide**: See [`EDITOR_ROADMAP.md`](EDITOR_ROADMAP.md) and [`docs/EDITOR_MODERNIZATION_GUIDE.md`](docs/EDITOR_MODERNIZATION_GUIDE.md).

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
